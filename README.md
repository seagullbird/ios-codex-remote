# iOS Codex Remote

Run Codex locally in a-Shell mini on an iPhone, and interact with that local host from the **native ChatGPT iOS app on the very same iPhone**. No Mac, PC, second phone, jailbreak, or self-hosted relay is required for the demonstrated workflow.

**Device-tested proof of concept — December 30, 2026.** This is an independent experimental integration, not an official OpenAI or a-Shell project. The iOS host setup is not a documented supported Codex Remote configuration. Future app or protocol changes may break it.

[中文说明](README.zh-CN.md) · [Verification and troubleshooting](VERIFICATION.md)

## Architecture

```mermaid
flowchart TD
    A["Native ChatGPT iOS app"] <-->|Authenticated Remote Control relay| B["OpenAI cloud"]
    B <-->|Secure connection| C["a-Shell mini embedded Codex App Server"]
    D["iOS Shortcuts: Execute Long Command"] -->|LongRunningIntent| C
    C --> E["Local Python, Shell and accessible files"]
```

The client and host run on the same iPhone. Traffic uses OpenAI's authenticated Remote Control relay; it is not a direct localhost connection. Shortcuts extends the host's background runtime so switching to ChatGPT does not immediately stop it.

## What was verified on a real device

- The embedded Codex CLI enrolled with the official Remote Control service and generated a pairing link.
- The native ChatGPT app recognized the paired host.
- A long-running Shortcut kept the a-Shell host connected while ChatGPT was in the foreground.
- ChatGPT executed `pwd`, `uname -a`, and a local Python command; it returned `REMOTE_TEST_OK` and listed files that existed in a-Shell.
- The attempt to connect to a Sony Google TV via an existing Python ADB script timed out. TV access is **not** a verified result of this project.

Indefinite background execution, an automatic startup trigger, and duplicate-instance management remain future work. Only the iPhone experiment is documented as tested.

## Prerequisites

- iPhone running an iOS version supporting **LongRunningIntent** (the tested device was on the iOS 27.2.x release family).
- A current a-Shell mini build with its embedded `codex` command, Python 3, and the **Execute Long Command** Shortcuts action.
- ChatGPT account with Codex and Remote Control access; the CLI and mobile app must use the same account/workspace.
- Multi-factor authentication (MFA) enabled for the ChatGPT account.
- Internet access.

Check that `codex --version` runs on your device before proceeding. Codex support varies by a-Shell version.

## One-time pairing

1. Save `codex_pair.sh` and `codex_long.sh` from this repository to the a-Shell mini Documents folder using the Files app.
2. Sign into Codex in a-Shell using your ChatGPT account. If you need to reauthenticate, use the official `codex login --device-auth` flow when available.
3. Remain in a-Shell and run:

   ```sh
   RUST_LOG=warn dash ~/Documents/codex_pair.sh
   ```

4. Wait for `Remote status: connected` and `PAIRING LINK READY`.
5. Tap the displayed pairing link **on that same device** and complete the ChatGPT pairing flow. Alternatively, use the manual code if the app offers that option.

   **Do not share the pairing link or manual code.** Both are short-lived authentication credentials. Do not commit them, screenshots containing them, or `~/.codex/auth.json` to GitHub.

6. Return to a-Shell and stop the pairing script (Ctrl+C) before starting another App Server. If necessary, close the app to stop that running instance; then reopen it.

Pairing is separate from keeping the host online. The initial server may become unavailable when you switch apps. That is what the next step addresses.

## Start a background session

1. Open Apple's Shortcuts app, create a Shortcut and add a-Shell mini's **Execute Long Command** action (not the ordinary Execute Command action).
2. Enter the following command. The explicit Documents path matters because Shortcuts may start in a different directory.

   ```sh
   dash ~/Documents/codex_long.sh
   ```

3. Run the Shortcut. A Live Activity should show progress including `Check 1/30: connected`.
4. Leave the Shortcut running and switch back to ChatGPT.
5. Select the paired remote host (observed as `localhost`) in the environment picker. Start a chat on that host.
6. Ask ChatGPT to actually run a harmless command:

   ```text
   Execute pwd, uname -a, and python3 -c 'print("REMOTE_TEST_OK")'
   on the connected local host. Return the real output, not a simulation.
   ```

The default session monitors the host for roughly five minutes (30 checks, one every 10 seconds). It reports progress only as actual status-check responses arrive, records sanitized diagnostics, and disables remote control ephemerally for that instance at the end; it does not revoke pairing. Do not start multiple sessions at the same time.

To request a longer bounded test, supply the number of checks and interval (seconds), for example:

```sh
dash ~/Documents/codex_long.sh 180 10
```

This requests about 30 minutes, **not** a guarantee that iOS grants that much runtime. Only the shorter device experiment was demonstrated. The script has no auto-restart or singleton guard; cancel it using the Shortcut Live Activity if needed.

## Files

| File | Purpose |
| --- | --- |
| `codex_pair.sh` | One-time enrollment and pairing via the experimental App Server JSON-RPC interface |
| `codex_long.sh` | Bounded background-session test with real status checks and progress reporting |
| `VERIFICATION.md` | Milestone, evidence, failure modes, and limitations |

Both scripts are the versions used for the successful device experiment. They require no extra installed packages beyond the a-Shell commands and Python noted above.

## Why this approach works

The regular `codex remote-control` wrapper may attempt to spawn or manage a separate process, which the embedded iOS port cannot necessarily do. The scripts instead start the App Server directly:

```sh
codex app-server --remote-control --listen stdio://
```

They initialize its experimental JSON-RPC protocol and use `remoteControl/status/read`. The pairing script also invokes `remoteControl/pairing/start`. The background script uses a-Shell's `progress` command to report completed connection checks to the Shortcuts long-running intent.

## Troubleshooting and privacy

- `HTTP 403 ... Multi-factor authentication required`: enable MFA and reauthenticate the CLI if necessary.
- A gray or red host after switching apps: pairing may be intact, but the host process is unavailable. Use the long-running Shortcut.
- Exit status 127: check the script path and whether the command is available to Shortcuts. Use the explicit path shown above.
- Shortcut timeout: long-running intents may be cancelled if progress is not reported or the system reclaims resources. First test with `echo LONG_COMMAND_OK`, then use the background script.
- The background script writes `codex_long.log` next to itself. Review logs before sharing; even sanitized diagnostics can contain device metadata. Never share authentication files or pairing credentials.
- Remote Codex receives only the capabilities and permissions a-Shell and iOS grant it. It does not gain unrestricted access to other apps, the phone's OS, or protected files.

## Upstream references

- [OpenAI: Remote connections](https://learn.chatgpt.com/docs/remote-connections)
- [OpenAI: Codex CLI reference](https://learn.chatgpt.com/docs/cli/reference)
- [OpenAI: Codex App Server source](https://github.com/openai/codex/tree/main/codex-rs/app-server)
- [OpenAI Codex: remote-control client source](https://github.com/openai/codex/blob/main/codex-rs/app-server-daemon/src/remote_control_client.rs)
- [Pairing deep-link community report](https://github.com/openai/codex/issues/56971)
- [a-Shell](https://github.com/holzschu/a-shell)
- [a-Shell LongRunningIntent implementation discussion](https://github.com/holzschu/a-shell/issues/1060)
- [Apple: LongRunningIntent](https://developer.apple.com/documentation/appintents/longrunningintent)

This proof of concept uses documented platform mechanisms and experimental open-source Codex interfaces. The official mobile remote setup documentation currently describes desktop hosts, not an iOS host.
