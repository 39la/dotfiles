#!/usr/bin/env python3
"""Cloudflare Workers -> VictoriaLogs poller (via Alloy).

Polls the account-level Workers Observability telemetry query API
(POST /accounts/{id}/workers/observability/telemetry/query, dataset
"cloudflare-workers") with a dedicated read-only API token
(permission group: Workers Observability Read). Every Worker's
invocation events are picked up account-wide; no per-Worker setting
is involved.

Each event's raw JSON, exactly as returned by the API, becomes the
log record's message; searchable fields extracted from the event are
attached as derived data. Records are pushed to Alloy's
loki.source.api endpoint, which forwards them to the local
VictoriaLogs only (never to the external fan-out). The same raw
events are also appended to a per-day JSONL archive under /data/raw.

Idempotency: a state file holds the watermark (end of the last fully
processed window) and the set of already-ingested event ids inside
the overlap horizon. Every cycle re-reads [watermark - OVERLAP, now)
in chunks and drops ids that were already ingested, so restarts and
late-arriving events are both safe.
"""

import datetime as dt
import json
import os
import sys
import time
import urllib.error
import urllib.request

ACCOUNT_ID = os.environ["CF_ACCOUNT_ID"]
API_TOKEN = os.environ["CF_WORKERS_API_TOKEN"]
PUSH_URL = os.environ.get(
    "ALLOY_PUSH_URL", "http://alloy:3501/loki/api/v1/push"
)
STATE_PATH = os.environ.get("STATE_PATH", "/data/state.json")
RAW_DIR = os.environ.get("RAW_DIR", "/data/raw")
POLL_INTERVAL = int(os.environ.get("POLL_INTERVAL_SECONDS", "300"))
BACKFILL_SECONDS = int(os.environ.get("BACKFILL_SECONDS", "3600"))
OVERLAP_SECONDS = int(os.environ.get("OVERLAP_SECONDS", "600"))
SEEN_RETENTION_SECONDS = int(os.environ.get("SEEN_RETENTION_SECONDS", "7200"))
CHUNK_SECONDS = int(os.environ.get("CHUNK_SECONDS", "600"))
QUERY_LIMIT = int(os.environ.get("QUERY_LIMIT", "500"))
MIN_WINDOW_MS = 60_000
DRY_RUN = os.environ.get("DRY_RUN", "") == "1"
RUN_ONCE = os.environ.get("RUN_ONCE", "") == "1"

API_URL = (
    "https://api.cloudflare.com/client/v4/accounts/{}/workers/"
    "observability/telemetry/query".format(ACCOUNT_ID)
)


def log(msg):
    print("[cf-workers-poller] {}".format(msg), flush=True)


def fmt_ms(ms):
    t = dt.datetime.fromtimestamp(ms / 1000, tz=dt.timezone.utc)
    return t.strftime("%Y-%m-%dT%H:%M:%S.") + "{:03d}Z".format(ms % 1000)


def parse_ms(s):
    t = dt.datetime.strptime(s, "%Y-%m-%dT%H:%M:%S.%fZ").replace(
        tzinfo=dt.timezone.utc
    )
    return int(t.timestamp() * 1000)


def load_state():
    try:
        with open(STATE_PATH) as fh:
            st = json.load(fh)
        return parse_ms(st["watermark"]), dict(st.get("seen", {}))
    except (OSError, ValueError, KeyError):
        return None, {}


def save_state(watermark_ms, seen):
    tmp = STATE_PATH + ".tmp"
    with open(tmp, "w") as fh:
        json.dump({"watermark": fmt_ms(watermark_ms), "seen": seen}, fh)
    os.replace(tmp, STATE_PATH)


def extract_raw_events(body_text, parsed_events):
    """Yield the exact JSON substring of every event in
    result.events.events, in order. Falls back to re-serialising the
    parsed objects if the array cannot be located in the raw text."""
    dec = json.JSONDecoder()
    i = body_text.find('"events"')
    j = body_text.find('"events"', i + 1) if i >= 0 else -1
    idx = body_text.find("[", j) if j >= 0 else -1
    if idx < 0:
        for ev in parsed_events:
            yield json.dumps(ev, ensure_ascii=False)
        return
    idx += 1
    n = len(body_text)
    count = 0
    while True:
        while idx < n and body_text[idx] in " \t\r\n,":
            idx += 1
        if idx >= n or body_text[idx] == "]":
            break
        obj, end = dec.raw_decode(body_text, idx)
        yield body_text[idx:end]
        idx = end
        count += 1
    if count != len(parsed_events):
        # Scanner drifted (unexpected payload shape); stay correct by
        # re-serialising rather than pairing raw text with wrong events.
        for ev in parsed_events:
            yield json.dumps(ev, ensure_ascii=False)


def api_query(from_ms, to_ms):
    body = {
        "queryId": "adhoc",
        "view": "events",
        "limit": QUERY_LIMIT,
        "timeframe": {"from": from_ms, "to": to_ms},
        "parameters": {"datasets": ["cloudflare-workers"]},
    }
    req = urllib.request.Request(
        API_URL,
        method="POST",
        data=json.dumps(body).encode(),
        headers={
            "Authorization": "Bearer " + API_TOKEN,
            "Content-Type": "application/json",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            text = resp.read().decode("utf-8")
    except urllib.error.HTTPError as e:
        detail = e.read().decode("utf-8", "replace")[:300]
        raise RuntimeError("telemetry API {}: {}".format(e.code, detail))
    parsed = json.loads(text)
    if not parsed.get("success"):
        raise RuntimeError(
            "telemetry API errors: {}".format(
                json.dumps(parsed.get("errors"))[:300]
            )
        )
    events = parsed["result"]["events"]["events"]
    raws = list(extract_raw_events(text, events))
    if len(raws) != len(events):
        raws = [json.dumps(ev, ensure_ascii=False) for ev in events]
    return list(zip(raws, events))


def fetch_window(from_ms, to_ms):
    """All (raw, event) pairs in [from_ms, to_ms). The API returns
    newest-first with a hard limit and no cursor, so a full window is
    split in half recursively until each half fits under the limit."""
    out = api_query(from_ms, to_ms)
    if len(out) >= QUERY_LIMIT and (to_ms - from_ms) > MIN_WINDOW_MS:
        mid = (from_ms + to_ms) // 2
        log(
            "window [{}, {}) hit limit {}; splitting".format(
                fmt_ms(from_ms), fmt_ms(to_ms), QUERY_LIMIT
            )
        )
        return fetch_window(from_ms, mid) + fetch_window(mid, to_ms)
    return out


def event_fields(ev):
    md = ev.get("$metadata") or {}
    wk = ev.get("$workers") or {}
    evt = wk.get("event") or {}
    req = evt.get("request") or {}
    resp = evt.get("response") or {}
    cf = req.get("cf") or {}
    fields = {
        "source_type": "cloudflare-workers",
        "service": md.get("service", "") or wk.get("scriptName", ""),
        "script_name": wk.get("scriptName", ""),
        "event_id": md.get("id", ""),
        "record_type": md.get("type", ""),
        "level": md.get("level", ""),
        "origin": md.get("origin", ""),
        "trigger": md.get("trigger", ""),
        "event_type": wk.get("eventType", ""),
        "outcome": wk.get("outcome", ""),
        "status_code": str(resp.get("status", "") or ""),
        "method": req.get("method", ""),
        "url": req.get("url", ""),
        "path": evt.get("path", ""),
        "ray_id": md.get("rayId", ""),
        "request_id": md.get("requestId", ""),
        "trace_id": md.get("traceId", ""),
        "wall_time_ms": str(wk.get("wallTimeMs", "") or ""),
        "cpu_time_ms": str(wk.get("cpuTimeMs", "") or ""),
        "colo": cf.get("colo", ""),
        "country": cf.get("country", ""),
    }
    return {k: v for k, v in fields.items() if v or k == "source_type"}


def push(streams):
    body = json.dumps({"streams": streams}, ensure_ascii=False).encode()
    req = urllib.request.Request(
        PUSH_URL,
        method="POST",
        data=body,
        headers={"Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            status = resp.status
    except urllib.error.HTTPError as e:
        detail = e.read().decode("utf-8", "replace")[:300]
        raise RuntimeError("alloy push {}: {}".format(e.code, detail))
    if status >= 300:
        raise RuntimeError("alloy push status {}".format(status))


def append_raw(raw_events):
    day = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%d")
    os.makedirs(RAW_DIR, exist_ok=True)
    with open(os.path.join(RAW_DIR, day + ".jsonl"), "a") as fh:
        for raw in raw_events:
            fh.write(raw + "\n")


def run_cycle():
    watermark, seen = load_state()
    now_ms = int(time.time() * 1000)
    if watermark is None:
        start = now_ms - BACKFILL_SECONDS * 1000
        log(
            "no state; backfilling {}s from {}".format(
                BACKFILL_SECONDS, fmt_ms(start)
            )
        )
    else:
        start = watermark - OVERLAP_SECONDS * 1000
    total_new = 0
    cursor = start
    while cursor < now_ms:
        chunk_end = min(cursor + CHUNK_SECONDS * 1000, now_ms)
        events = fetch_window(cursor, chunk_end)
        fresh = []
        for raw, ev in events:
            md = ev.get("$metadata") or {}
            eid = md.get("id")
            ts = ev.get("timestamp")
            if not eid or not ts:
                continue
            if eid in seen:
                continue
            seen[eid] = ts
            fresh.append((raw, ev))
        if fresh:
            if DRY_RUN:
                log(
                    "dry-run: {} new events in [{}, {})".format(
                        len(fresh), fmt_ms(cursor), fmt_ms(chunk_end)
                    )
                )
            else:
                by_service = {}
                for raw, ev in fresh:
                    fields = event_fields(ev)
                    service = fields.get("service") or "unknown"
                    md = ev.get("$metadata") or {}
                    ts_ns = md.get("timestampNs") or str(
                        ev["timestamp"] * 1_000_000
                    )
                    rec = {"_time": fmt_ms(ev["timestamp"]), "_msg": raw}
                    rec.update(fields)
                    line = json.dumps(rec, ensure_ascii=False)
                    by_service.setdefault(service, []).append([ts_ns, line])
                streams = [
                    {
                        "stream": {
                            "service": service,
                            "source_type": "cloudflare-workers",
                        },
                        "values": values,
                    }
                    for service, values in sorted(by_service.items())
                ]
                push(streams)
                append_raw([raw for raw, _ in fresh])
            total_new += len(fresh)
        watermark = chunk_end
        horizon = watermark - SEEN_RETENTION_SECONDS * 1000
        seen = {k: v for k, v in seen.items() if v >= horizon}
        if not DRY_RUN:
            save_state(watermark, seen)
        cursor = chunk_end
    log(
        "cycle done: {} new events, watermark={}".format(
            total_new, fmt_ms(watermark)
        )
    )


def main():
    log(
        "starting: account={} interval={}s window={}s dry_run={}".format(
            ACCOUNT_ID, POLL_INTERVAL, CHUNK_SECONDS, DRY_RUN
        )
    )
    while True:
        try:
            run_cycle()
        except Exception as exc:  # noqa: BLE001 - keep the loop alive
            log("cycle failed: {!r}".format(exc))
        if DRY_RUN or RUN_ONCE:
            return
        time.sleep(POLL_INTERVAL)


if __name__ == "__main__":
    sys.exit(main())
