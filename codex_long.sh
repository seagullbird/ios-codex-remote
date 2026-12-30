#!/bin/sh
# Use from a-Shell mini's Execute Long Command shortcut, after initial pairing.
# Default: 30 real status checks, about 5 minutes. No new pairing code.
# Usage: dash codex_long.sh [checks] [interval_seconds]
# The paired host is not revoked at the end; the current server is disabled
# ephemerally. Cancel this Shortcut earlier if needed.
CHECKS=${1:-30}
INTERVAL=${2:-10}
case "$CHECKS" in ''|*[!0-9]*) echo 'Invalid check count'; exit 2;; esac
case "$INTERVAL" in ''|*[!0-9]*) echo 'Invalid interval'; exit 2;; esac
if [ "$CHECKS" -lt 1 ] || [ "$CHECKS" -gt 360 ] || [ "$INTERVAL" -gt 60 ]; then
    echo 'Use 1-360 checks and a 0-60 second interval.'
    exit 2
fi
cd "$(dirname "$0")" || exit 1
LOG="$PWD/codex_long.log"
export LOG CHECKS
export RUST_LOG=warn
umask 077
printf 'Started: %s\nChecks: %s every %s sec\n' "$(date)" "$CHECKS" "$INTERVAL" > "$LOG"
printf 'Codex Remote test: %s checks, about %s seconds. See codex_long.log.\n' "$CHECKS" "$((CHECKS * INTERVAL))"
if ! progress "0/$CHECKS" "Starting Codex" >> "$LOG" 2>&1; then
    printf 'Initial progress command failed.\n' >> "$LOG"
fi

(
    printf '%s\n' '{"id":1,"method":"initialize","params":{"clientInfo":{"name":"ashell-pair","version":"1.0"},"capabilities":{"experimentalApi":true}}}'
    sleep 2
    printf '%s\n' '{"method":"initialized"}'
    i=1
    while [ "$i" -le "$CHECKS" ]; do
        printf '{"id":%s,"method":"remoteControl/status/read"}\n' "$((100+i))"
        sleep "$INTERVAL"
        i=$((i+1))
    done
    # End just this test instance without revoking the existing device pairing.
    printf '%s\n' '{"id":3,"method":"remoteControl/disable","params":{"ephemeral":true}}'
    sleep 2
) | codex app-server --remote-control --listen stdio:// 2>&1 | python3 -u -c '
import datetime
import json
import os
import re
import shlex
import sys

total = int(os.environ["CHECKS"])
path = os.environ["LOG"]
progress_failed = False
seen = set()

def log(s):
    stamp = datetime.datetime.now().strftime("%H:%M:%S")
    entry = stamp + "  " + s
    print(entry, flush=True)
    with open(path, "a", encoding="utf-8") as f:
        f.write(entry + "\n")

def safe_error(s):
    # Redact bearer credentials, long opaque values and URL query strings.
    s = re.sub(r"(?i)bearer\s+[^\s,]+", "Bearer [redacted]", str(s))
    s = re.sub(r"(?i)(https?://[^\s?]+)\?[^\s]+", r"\1?[redacted]", s)
    s = re.sub(r"\b[A-Za-z0-9_\-]{32,}\b", "[redacted]", s)
    return s[:1200]

def report(n, status):
    global progress_failed
    # Each increment represents a real status-check response, even if offline.
    label = "Check {}/{}: {}".format(n, total, status)
    try:
        rc = os.system(shlex.join(["progress", "{}/{}".format(n, total), label]) + " >/dev/null 2>&1")
    except Exception:
        rc = 1
    if rc and not progress_failed:
        progress_failed = True
        log("WARNING: progress command failed in the Python session.")

for line in sys.stdin:
    try:
        d = json.loads(line)
    except ValueError:
        if any(w in line.lower() for w in ("warn", "error", "failed", "timeout", "denied")):
            log("Server diagnostic: " + safe_error(line.strip()))
        continue
    if not isinstance(d, dict):
        continue
    ident = d.get("id")
    method = d.get("method")
    result = d.get("result") or d.get("params") or {}
    if not isinstance(result, dict):
        result = {}
    if ident == 1 and "result" in d:
        log("App Server ready.")
    if method == "remoteControl/status/changed":
        status = result.get("status")
        if isinstance(status, str):
            log("Remote status changed: " + status)
    elif method in ("thread/status/changed", "turn/started", "turn/completed"):
        # Log event name only, not conversation text or identifiers.
        log("Session event: " + method)
    if "error" in d:
        e = d.get("error") or {}
        log("RPC error: " + safe_error(e.get("message", "Unknown error")))
    if isinstance(ident, int) and 101 <= ident <= 100+total and ident not in seen:
        seen.add(ident)
        status = result.get("status", "error" if "error" in d else "unknown")
        if not isinstance(status, str):
            status = "unknown"
        log("Check {}/{}: {}".format(len(seen), total, status))
        report(len(seen), status)
    if ident == 3 and "result" in d:
        log("Test window complete; current remote session disabled, pairing retained.")
log("App Server output ended. Checks completed: {}/{}.".format(len(seen), total))
'
printf '%s\n' 'Test finished. Diagnostic log: codex_long.log'
