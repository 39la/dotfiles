#!/usr/bin/env python3
"""OCI Audit -> VictoriaLogs poller.

Fetches OCI Audit events with the Audit API (ListEvents), authenticated
only by the host instance principal (dynamic-group compose-runtime).
Each event's raw JSON, exactly as returned by the API, becomes the
VictoriaLogs message; searchable fields extracted from the event are
attached as derived data. The same raw events are also appended to a
per-day JSONL archive under /data/raw.

Idempotency: a state file holds the watermark (end of the last fully
processed window) and the set of already-ingested event ids inside the
overlap horizon. Every cycle re-reads [watermark - OVERLAP, now) in
chunks and drops ids that were already ingested, so restarts and
late-arriving events are both safe.
"""

import datetime as dt
import json
import os
import sys
import time
import urllib.parse

import urllib3
from oci.auth.signers import InstancePrincipalsSecurityTokenSigner

TENANCY_ID = os.environ["OCI_TENANCY_ID"]
REGION = os.environ.get("OCI_REGION", "ap-osaka-1")
VL_URL = os.environ.get(
    "VL_INSERT_URL", "http://victorialogs:9428/insert/jsonline"
)
STATE_PATH = os.environ.get("STATE_PATH", "/data/state.json")
RAW_DIR = os.environ.get("RAW_DIR", "/data/raw")
POLL_INTERVAL = int(os.environ.get("POLL_INTERVAL_SECONDS", "600"))
BACKFILL_DAYS = int(os.environ.get("BACKFILL_DAYS", "7"))
OVERLAP_SECONDS = int(os.environ.get("OVERLAP_SECONDS", "3600"))
SEEN_RETENTION_SECONDS = int(os.environ.get("SEEN_RETENTION_SECONDS", "7200"))
CHUNK_SECONDS = int(os.environ.get("CHUNK_SECONDS", "21600"))  # 6h
PAGE_LIMIT = 1000
DRY_RUN = os.environ.get("DRY_RUN", "") == "1"

AUDIT_ENDPOINT = "https://audit.{}.oraclecloud.com/20190901/auditEvents".format(
    REGION
)


def log(msg):
    print("[oci-audit-poller] {}".format(msg), flush=True)


def fmt(t):
    return t.astimezone(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.000Z")


def parse_time(s):
    for f in ("%Y-%m-%dT%H:%M:%S.%fZ", "%Y-%m-%dT%H:%M:%SZ"):
        try:
            return dt.datetime.strptime(s, f).replace(tzinfo=dt.timezone.utc)
        except ValueError:
            continue
    return dt.datetime.fromisoformat(s.replace("Z", "+00:00"))


def load_state():
    try:
        with open(STATE_PATH) as fh:
            st = json.load(fh)
        return parse_time(st["watermark"]), dict(st.get("seen", {}))
    except (OSError, ValueError, KeyError):
        return None, {}


def save_state(watermark, seen):
    tmp = STATE_PATH + ".tmp"
    with open(tmp, "w") as fh:
        json.dump({"watermark": fmt(watermark), "seen": seen}, fh)
    os.replace(tmp, STATE_PATH)


def extract_raw_items(body_text):
    """Yield (raw_json_substring, parsed_event) per item, preserving the
    exact bytes of every event object as returned by the API."""
    dec = json.JSONDecoder()
    # ListEvents returns a bare JSON array; other list APIs wrap items in
    # an "items" member. Handle both shapes.
    stripped = body_text.lstrip()
    if stripped.startswith("["):
        idx = len(body_text) - len(stripped) + 1
    else:
        idx = body_text.find('"items"')
        if idx < 0:
            return
        idx = body_text.find("[", idx)
        if idx < 0:
            return
        idx += 1
    n = len(body_text)
    while True:
        while idx < n and body_text[idx] in " \t\r\n,":
            idx += 1
        if idx >= n or body_text[idx] == "]":
            return
        obj, end = dec.raw_decode(body_text, idx)
        yield body_text[idx:end], obj
        idx = end


class ShimRequest:
    """Minimal request object the OCI signer can sign (it only touches
    method / url / path_url / headers / body). Transport is urllib3, so
    the raw response body stays available for byte-exact storage."""

    def __init__(self, method, url):
        self.method = method
        self.url = url
        parsed = urllib.parse.urlparse(url)
        self.path_url = parsed.path
        if parsed.query:
            self.path_url += "?" + parsed.query
        self.headers = {}
        self.body = None


def fetch_window(http, signer, start, end):
    """All (raw, event) pairs in [start, end), following pagination."""
    out = []
    page = None
    while True:
        params = {
            "compartmentId": TENANCY_ID,
            "startTime": fmt(start),
            "endTime": fmt(end),
            "limit": str(PAGE_LIMIT),
        }
        if page:
            params["page"] = page
        url = AUDIT_ENDPOINT + "?" + urllib.parse.urlencode(params)
        req = ShimRequest("GET", url)
        signer(req)
        resp = http.request(
            "GET",
            url,
            headers=req.headers,
            timeout=urllib3.Timeout(connect=10, read=120),
        )
        text = resp.data.decode("utf-8")
        if resp.status != 200:
            raise RuntimeError(
                "audit API {}: {}".format(resp.status, text[:300])
            )
        out.extend(extract_raw_items(text))
        page = resp.headers.get("opc-next-page")
        if not page:
            return out


def event_fields(ev):
    # The Audit API returns camelCase keys (the OCI CLI renders them
    # kebab-case for display, which is misleading when writing code).
    data = ev.get("data") or {}
    ident = data.get("identity") or {}
    req = data.get("request") or {}
    resp = data.get("response") or {}
    fields = {
        "source": "oci-audit",
        "event_id": ev.get("eventId", ""),
        "event_type": ev.get("eventType", ""),
        "event_source": ev.get("source", ""),
        "event_name": data.get("eventName", ""),
        "compartment_id": data.get("compartmentId", ""),
        "compartment_name": data.get("compartmentName", ""),
        "resource_id": data.get("resourceId", ""),
        "resource_name": data.get("resourceName", ""),
        "principal_id": ident.get("principalId", ""),
        "principal_name": ident.get("principalName", ""),
        "principal_type": ident.get("principalType", ""),
        "auth_type": ident.get("authType", ""),
        "caller_name": ident.get("callerName", ""),
        "ip_address": ident.get("ipAddress", ""),
        "user_agent": ident.get("userAgent", ""),
        "request_action": req.get("action", ""),
        "response_status": str(resp.get("status", "") or ""),
        "availability_domain": data.get("availabilityDomain", ""),
    }
    return {k: v for k, v in fields.items() if v or k == "source"}


def push(http, lines):
    body = ("\n".join(lines) + "\n").encode("utf-8")
    url = VL_URL + "?" + urllib.parse.urlencode({"_stream_fields": "source"})
    resp = http.request(
        "POST",
        url,
        body=body,
        headers={"Content-Type": "application/x-ndjson"},
        timeout=urllib3.Timeout(connect=10, read=120),
    )
    if resp.status != 200:
        raise RuntimeError(
            "victorialogs insert {}: {}".format(
                resp.status, resp.data.decode("utf-8", "replace")[:300]
            )
        )


def append_raw(raw_events):
    day = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%d")
    os.makedirs(RAW_DIR, exist_ok=True)
    with open(os.path.join(RAW_DIR, day + ".jsonl"), "a") as fh:
        for raw in raw_events:
            fh.write(raw + "\n")


def run_cycle(http, signer):
    watermark, seen = load_state()
    now = dt.datetime.now(dt.timezone.utc)
    if watermark is None:
        start = now - dt.timedelta(days=BACKFILL_DAYS)
        log("no state; backfilling {}d from {}".format(BACKFILL_DAYS, fmt(start)))
    else:
        start = watermark - dt.timedelta(seconds=OVERLAP_SECONDS)
    total_new = 0
    cursor = start
    while cursor < now:
        chunk_end = min(cursor + dt.timedelta(seconds=CHUNK_SECONDS), now)
        events = fetch_window(http, signer, cursor, chunk_end)
        fresh = []
        for raw, ev in events:
            eid = ev.get("eventId")
            etime = ev.get("eventTime")
            if not eid or not etime:
                continue
            if eid in seen:
                continue
            seen[eid] = etime
            fresh.append((raw, ev))
        if fresh:
            if DRY_RUN:
                log(
                    "dry-run: {} new events in [{}, {})".format(
                        len(fresh), fmt(cursor), fmt(chunk_end)
                    )
                )
            else:
                lines = []
                for raw, ev in fresh:
                    rec = {"_time": ev["eventTime"], "_msg": raw}
                    rec.update(event_fields(ev))
                    lines.append(json.dumps(rec, ensure_ascii=False))
                push(http, lines)
                append_raw([raw for raw, _ in fresh])
            total_new += len(fresh)
        watermark = chunk_end
        horizon = fmt(watermark - dt.timedelta(seconds=SEEN_RETENTION_SECONDS))
        seen = {k: v for k, v in seen.items() if v >= horizon}
        if not DRY_RUN:
            save_state(watermark, seen)
        cursor = chunk_end
    log(
        "cycle done: {} new events, watermark={}".format(
            total_new, fmt(watermark)
        )
    )


def main():
    signer = InstancePrincipalsSecurityTokenSigner()
    http = urllib3.PoolManager()
    log(
        "starting: region={} interval={}s backfill={}d dry_run={}".format(
            REGION, POLL_INTERVAL, BACKFILL_DAYS, DRY_RUN
        )
    )
    while True:
        try:
            run_cycle(http, signer)
        except Exception as exc:  # noqa: BLE001 - keep the loop alive
            log("cycle failed: {!r}".format(exc))
        if DRY_RUN:
            return
        time.sleep(POLL_INTERVAL)


if __name__ == "__main__":
    sys.exit(main())
