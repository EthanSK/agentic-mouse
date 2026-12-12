# Attended local app replacement

The shared [temporary-staging rule](/Users/ethansarif-kattan/.codex/skills/development-workflow/references/macos-app-artifacts.md#temporary-staging-for-installed-apps) and [rebuild recovery rule](/Users/ethansarif-kattan/.codex/skills/development-workflow/references/macos-app-artifacts.md#rebuild-older-versions-instead-of-retaining-rollbacks) own the cross-project policy. This page owns the Agentic Mouse adapter and its runtime checks. Standard Sparkle updates use Sparkle's supported mechanism, unchanged.

## Maintained adapter

Use `Transaction` from `Scripts/app_install_staging.py` in the attended installer. It calls the Foundation-only `Scripts/allocate-install-directory.swift`. No application build is needed to use that helper. Supply the canonical destination `/Applications/AgenticMouse.app`; normal callers use the default destination-keyed journal under `~/Library/Application Support/Agentic Mouse/InstallTransactions`. Do not choose a new state file per batch: the next installer must discover the previous transaction. The explicit state-file override is for disposable fixtures. Hold the transaction context across the install; its advisory lock excludes a second installer.

| Operation | Caller must provide |
|---|---|
| `prepare(candidate, validate)` | Signed candidate; callback checking `codesign --verify --deep --strict`, `Scripts/install-provenance.py verify`, expected version/hash and embedded SDK |
| `status()` | Inspect any previous record before creating another transaction |
| `swap(before_swap)` | Callback repeating fresh source/provenance and native live-state checks after the exact app has completed dedicated Quit and its supervisor has disarmed |
| `finish(verify_installed)` | Callback verifying the actual installed signature/version/hash, helper registration and executable, socket owner, SDK, protected config/rules and restored source-specific legend state |
| `restore(verify_stopped)` | An exact matching outgoing app and a callback proving the current app/supervisor are stopped through the dedicated path; then relaunch and verify the restored canonical app |
| `discard()` | Only an unchanged prepared transaction whose installed parent is still unchanged |

These callbacks are required. The adapter never quits, launches, injects input, edits Karabiner or grants access. Keep candidate validation, the native heads-up, authoritative Agent Flow idle checks, input/authentication/mode checks, dedicated **Quit Agentic Mouse**, supervisor disarm, nonactivating launch and installed-runtime verification in the existing owning installer. Preserve user changes and restore exactly the Default legends recorded at admission. App-only changes with an identical runtime rule block do not rewrite Karabiner.

Bind the supervisor to its canonical loaded executable and inode plus process lifetime. Its `ps comm` may be the Service Management label rather than an executable path; that label alone neither proves nor disproves the loaded identity.

Keep user preferences separate from the app-owned `runtimeSupervisorRegisteredRevision`. With **Launch at login** on, `LaunchAtLoginController.disarm` clears that revision after unregistering recovery and preserving the next login. Verify the admitted revision while running, its absence while stopped and the candidate revision after launch. With the switch off, verify that the helper and revision remain absent after relaunch. Preserve the switch and every other user setting and file/rule comparison. Save the stopped observation before evaluating it so a refusal retains its evidence. Never exempt unrelated preference changes.

On the next invocation, `prepare` retires only an intact prepared transaction. A displaced outgoing app or an installed-but-unverified app remains recorded for explicit stopped-app recovery or installed verification. A failed verification, partial copy, changed app, forged ownership or foreign file blocks automatic cleanup. Inspect the returned status and recorded paths; do not delete a record to bypass recovery. The state file and `--destination` must describe the same app. The CLI reports status only:

```sh
python3 Scripts/app_install_staging.py --destination /Applications/AgenticMouse.app
```

The temporary root retains its Apple-provided name. The owned payload is `payload.noindex`. Native allocation failure may use a unique verified directory under the supplied temporary fallback parent; an unsafe or different-filesystem location stops before app replacement.

## Launch from an installer with a temporary workspace

Before Quit, resolve the login user's temporary directory with `/usr/bin/getconf DARWIN_USER_TEMP_DIR`. Check that it is an existing absolute directory owned by that user. Keep the installer's own temporary directory for build and staging work.

For the guarded background launch of either the installed or restored app, pass the verified directory to the new process. For example, with the verified path in `user_temp`, use this launch step inside the attended installer:

```sh
/usr/bin/env -u AGENT_SCRATCH_DIR "TMPDIR=$user_temp" \
  /usr/bin/open -g -j --env "TMPDIR=$user_temp" /Applications/AgenticMouse.app
```

The iCUE SDK looks for its local connection in `TMPDIR`. Launching from a private build directory can leave the Corsair on its fallback colour while its buttons and the Razer still work. When iCUE and the Scimitar are available, check the new process's **iCUE** and **Mouse** menu entries for a connected session and the expected device after cleanup. A loaded SDK or working shortcut alone cannot confirm lighting.

## Agent Flow boundary

Use the project restart guard in [AGENTS.md](../AGENTS.md#wand-vs-code-shortcuts). For the updater, [AgentFlowUpdateReadiness](../Sources/AgenticMouseApp/AppUpdater.swift) requests read-only readiness from the exact running Agent Flow process; it does not consume a speech grant. For an attended swap, check the authoritative state before and after the restart warning and immediately before replacement. Busy or unknown capture blocks replacement. A recording status file alone is insufficient. Preserve the stronger all-session guard when supported. Capture-only checks on older builds cannot prove that transcription or delivery is done; verify that additional state where the swap could interrupt it.

Leave Agent Flow running. Do not issue real recording shortcuts or stop notifications in tests or diagnostics, and do not use wand-rest handling or synthetic input to stop dictation.

## Evidence and old starters

`Tests/InstallationTests/test_app_install_staging.py` uses tiny disposable fake bundles and injected copy/validation callbacks. It covers filesystem ownership and recovery, not signing, live input or an installed app. Run it with Python unittest; do not run an app build merely to check a staging change.

Completed task-local `install-414.py` through `install-419.py` and associated preflight files are retired historical evidence. Do not copy their fixed batch paths into a new installer. Use this adapter with the current source and the project-specific guards above.
