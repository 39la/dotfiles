#!/usr/local/bin/python3
"""Docker events -> VictoriaLogs (observability expansion #8, 2026-11-24).

Streams container events from docker-socket-proxy (EVENTS=1) and inserts
each event into VictoriaLogs. Raw-first: the full event JSON is preserved
verbatim as the log message; searchable fields are derived alongside.
Stateless: events missed while this container is down are lost (Docker
keeps no event history beyond its in-memory buffer).
"""
import json
import os
import sys
import time
import urllib.request
import urllib.parse

PROXY = os.environ.get("DOCKER_PROXY_URL", "http://docker-socket-proxy:2375")
VL = os.environ.get("VL_INSERT_URL", "http://victorialogs:9428/insert/jsonline")
ACTIONS = {"create", "start", "restart", "die", "oom", "kill", "destroy"}


def post_vl(record: dict) -> None:
    qs = urllib.parse.urlencode(
        {"_stream_fields": "service_name,source_type,action,container_name"})
    data = (json.dumps(record) + "\n").encode()
    req = urllib.request.Request(
        f"{VL}?{qs}", data=data,
        headers={"Content-Type": "application/stream+json"})
    with urllib.request.urlopen(req, timeout=10) as resp:
        resp.read()


def emit(raw_line: str) -> None:
    try:
        ev = json.loads(raw_line)
    except json.JSONDecodeError:
        return
    action = ev.get("Action") or ev.get("action") or ""
    if ev.get("Type") != "container" or action not in ACTIONS:
        return
    attrs = (ev.get("Actor") or {}).get("Attributes") or {}
    ts = ev.get("time", int(time.time()))
    record = {
        "_msg": raw_line,
        "_time": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(ts)),
        "service_name": "docker-events",
        "source_type": "docker-events",
        "source_platform": "host",
        "action": action,
        "container_name": attrs.get("name", ""),
        "image": attrs.get("image", ""),
        "compose_service": attrs.get("com.docker.compose.service", ""),
        "compose_project": attrs.get("com.docker.compose.project", ""),
    }
    if attrs.get("exitCode") is not None:
        record["exit_code"] = str(attrs["exitCode"])
    post_vl(record)
    print(f"event action={action} container={record['container_name']}",
          flush=True)


def main() -> None:
    filt = urllib.parse.quote(json.dumps({"type": ["container"]}))
    url = f"{PROXY}/events?filters={filt}"
    backoff = 2
    while True:
        try:
            print(f"connecting {url}", flush=True)
            req = urllib.request.Request(url)
            with urllib.request.urlopen(req, timeout=None) as resp:
                backoff = 2
                for raw in resp:
                    line = raw.decode("utf-8", "replace").strip()
                    if line:
                        try:
                            emit(line)
                        except Exception as e:  # keep streaming
                            print(f"emit failed: {e}", file=sys.stderr,
                                  flush=True)
        except Exception as e:
            print(f"stream error: {e}; retry in {backoff}s",
                  file=sys.stderr, flush=True)
            time.sleep(backoff)
            backoff = min(backoff * 2, 60)


if __name__ == "__main__":
    main()
