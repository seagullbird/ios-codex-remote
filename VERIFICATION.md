# Verification record — 2026-12-30

## Goal

Use the native ChatGPT iOS app as the interface to a local Codex execution host on the same iPhone. The original use case was Wi-Fi ADB troubleshooting of a Sony Google TV, but the core milestone is the ChatGPT-to-local-Codex channel.

## Experiment sequence

1. The embedded Codex CLI in a-Shell could already run Python and shell tools. The standard remote-control wrapper failed to start a daemon or foreground subprocess (missing complete local package / operation not permitted).
2. Starting the embedded App Server directly with the experimental remote-control flag worked. A local JSON-RPC initialization and status read verified the transport.
3. The real device returned `HTTP 403 Forbidden` with the reason `Multi-factor authentication required`. After MFA was enabled, enrollment returned `connected` and the pairing-start RPC returned a valid one-time credential. The credential itself has been deliberately omitted from this record.
4. Opening the pairing link on the same device made the host appear in ChatGPT. Initially the host became unavailable after app switching, consistent with the background lifecycle problem. This status alone did not prove why.
5. An a-Shell **Execute Long Command** Shortcut was attempted. Launching the raw App Server directly produced a timeout. A simple echo succeeded. A bounded script was written to report real progress, and the first invocation with a relative script path exited with status 127. The explicit `~/Documents/codex_long.sh` path resolved that problem.
6. The Shortcut showed `Check 1/30: connected`. With ChatGPT in the foreground, the Live Activity later showed `Check 9/30: connected` (30%).
7. The ChatGPT conversation on the selected host returned the local command results below. This established a successful end-to-end local execution and response path while the host ran under the Shortcut.
8. The existing Python ADB script was found locally, but its TCP connection to the TV timed out. No TV configuration was changed in this experiment.

## Sanitized device evidence

The following is an excerpt from the observed ChatGPT response and Live Activity. The full sandbox path, device-specific identifiers, network addresses, and pairing credentials have been omitted.

```text
Live Activity: Check 9/30: connected

$ pwd
/private/var/mobile/Containers/Data/Application/[redacted]/...

$ uname -a
Darwin localhost 27.2.0 Darwin Kernel Version ...

$ python3 -c 'print("REMOTE_TEST_OK")'
REMOTE_TEST_OK

$ ls
codex_long.log
codex_long.sh
codex_pair.sh
[other local files omitted]
```

The local file list and Darwin/iOS sandbox path distinguish this from ordinary cloud execution. The returned Python marker demonstrates bidirectional execution/result delivery.

## Evidence boundaries

| Claim | Status |
| --- | --- |
| Local embedded Codex CLI starts on iPhone | Device verified |
| Direct App Server JSON-RPC | Device verified |
| Cloud enrollment and same-device pairing | Device verified |
| Host remains connected in the background while ChatGPT is foreground | Device verified during bounded test |
| Native ChatGPT executes local Shell and Python and reads local files | Device verified |
| ADB request reaches the Sony TV | Not verified; TCP timed out |
| Five-minute test runs to completion | Not independently recorded |
| Long or indefinite background session | Not verified |
| Auto-start on ChatGPT app launch and singleton management | Not implemented |
| iPad compatibility | Not tested |
| Official support for iOS hosts | Not claimed |

The scripts were also syntax-checked, exercised with a mock App Server, and the long-running script's RPC sequence was exercised against a real Linux Codex CLI App Server without real enrollment credentials. Fake server responses were not treated as device evidence.

The source scripts in this repository are the original working versions used in the experiment. Known caveats include the pairing script labeling some non-remote status events as remote status, and the background script being a bounded diagnostic runner rather than a persistent daemon. The experimental RPC and deep-link behavior may change.
