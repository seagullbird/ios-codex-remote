#!/bin/sh
# Start the embedded Codex App Server and request a one-time remote pairing link.
# No external packages, subprocess daemon, or additional device required by this script.
# Experimental: the iOS host and background connection are not yet verified.
# Run: dash codex_pair.sh
# Stop the server: Ctrl-C

WAIT_SECONDS=${CODEX_PAIR_WAIT_SECONDS:-20}
KEEP_SECONDS=${CODEX_PAIR_KEEP_SECONDS:-3600}

printf '%s\n' '=== Codex Remote pairing ==='   'Starting App Server; please stay in a-Shell until the pairing link appears.'   "Waiting about $WAIT_SECONDS seconds for cloud enrollment."   'Press Ctrl-C to stop.'

(
    printf '%s\n' '{"id":1,"method":"initialize","params":{"clientInfo":{"name":"ashell-pair","version":"1.0"},"capabilities":{"experimentalApi":true}}}'
    sleep 2
    printf '%s\n' '{"method":"initialized"}'
    sleep "$WAIT_SECONDS"
    printf '%s\n' '{"id":2,"method":"remoteControl/status/read"}'
    sleep 2
    printf '%s\n' '{"id":3,"method":"remoteControl/pairing/start","params":{"manualCode":true}}'
    # Keep stdin open so App Server does not exit after handling the requests.
    sleep "$KEEP_SECONDS"
) | codex app-server --remote-control --listen stdio:// | python3 -u -c '
import json
import sys
from urllib.parse import urlencode

last_status = None
for line in sys.stdin:
    try:
        message = json.loads(line)
    except ValueError:
        continue
    if not isinstance(message, dict):
        continue
    result = message.get("result") or message.get("params") or {}
    if not isinstance(result, dict):
        result = {}
    request_id = message.get("id")
    if request_id == 1 and "result" in message:
        print("App Server ready.")
    status = result.get("status")
    if status and status != last_status:
        print("Remote status:", status)
        last_status = status
    if "error" in message:
        error = message["error"]
        print("RPC error:", error.get("message", "Unknown error"))
        if request_id == 3:
            print("Pairing did not complete. Record the status and error; press Ctrl-C to stop.")
    if request_id == 3 and result.get("pairingCode"):
        link = "https://chatgpt.com/codex/pair?" + urlencode({"pairing_code": result["pairingCode"]})
        print("\nPAIRING LINK READY")
        print("Tap this link to open ChatGPT on this same device:")
        print(link)
        if result.get("manualPairingCode"):
            print("Manual code:", result["manualPairingCode"])
        print("Keep a-Shell running. Do not share the link or code.")
'
printf '%s\n' 'Pairing session ended.'
