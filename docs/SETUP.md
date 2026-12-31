# Set up Agentic Mouse

Start with the [browser walkthrough](https://ethansk.github.io/agentic-mouse/). The native app needs manual setup for your own Mac, mice, keyboard layout and installed apps. Signed, notarized builds are published through [GitHub Releases](https://github.com/EthanSK/agentic-mouse/releases/latest); commissioning the device mappings remains a separate step.

## Guided setup in the app

Open Agentic Mouse and choose **Setup…**. The guide is also shown when the app first finds an unmet prerequisite. Its top notice identifies the current blocker; a healthy command socket or working lighting is not proof that buttons can reach the app.

- **Karabiner and access:** install and open Karabiner-Elements. In System Settings → General → Login Items & Extensions, allow its background activity and enable **.Karabiner-VirtualHIDDevice-Manager** under Driver Extensions. Follow Karabiner's own requested entries under Privacy & Security → Input Monitoring and Accessibility. Allow Agentic Mouse's own Accessibility entry. Grant security approvals yourself; the app never grants them or restarts the Mac.
- **Corsair:** install/open iCUE and allow its background activity. Its separate **iCUE Virtual Device** driver must be enabled under Driver Extensions. Follow any Input Monitoring or Accessibility notice iCUE shows. Keep Device Memory Mode off for the software assignments below. The guide checks the accepted virtual keyboard independently of iCUE lighting and the physical receiver. An approved driver with no virtual keyboard still needs repair in iCUE.
- **Razer Naga Left-Handed:** use the verified onboard transports below. No separate Razer driver is needed for that adapter. Karabiner's services, driver and access remain required.
- **Device routing:** after checking exact events, enable Karabiner's **Modify events** only for the adapter's source interfaces: iCUE Virtual Keyboard plus the supported Corsair pointing interface, or the Naga's keyboard and pointing interfaces. Leave unrelated devices unchanged. Rules cannot route an interface that Karabiner is ignoring.
- **Profile and rules:** choose an existing Karabiner profile. Selecting it uses Karabiner's own command. The following confirmation adds the complete packaged runtime rules to that selected profile, replacing only its contiguous Agentic Mouse block. It keeps unrelated rules, device settings and profiles, saves the original bytes in `~/Library/Application Support/AgenticMouse/Setup Backups/`, and refuses a changed configuration or symlink target. No Python installation is needed for this native setup path. The command-line maintenance workflow below remains available for agents.
- **Physical check:** choose the actual mouse, start the test and press the displayed side button. Success requires a fresh same-source command and its HUD opening; confirm the visible labels yourself. A software test, connected receiver, driver approval or passing build does not verify every physical action.

Returning from System Settings starts another check. Older Karabiner releases that do not expose current setup guidance remain explicitly unverified; open their own setup window for the exact repair. On a migrated Mac, an obsolete registration waiting for cleanup must not hide a currently connected driver. Restart guidance is shown only from an explicit pending system-extension state, never merely from a disconnected socket.

Using a coding agent? Start with the [reproduction guide and copyable prompt](REPRODUCE.md), then give it [AGENT-SETUP.md](AGENT-SETUP.md) before letting it change your machine.

## 1. Build without changing your Mac

You need **Xcode 26 or later with the macOS 26 SDK**, its bundled Swift toolchain, **Node.js 22 or later**, and **Python 3**. The native glass HUD cannot compile against an older SDK, even though the app's deployment target is macOS 13. The package manifest's Swift 5.10 tools version is not the complete build requirement.

Use a Mac supported by your Xcode version: Xcode 26 requires macOS 15.6 or later, and newer versions may require a newer host. Check [Apple's Xcode requirements](https://developer.apple.com/xcode/system-requirements). Apple Silicon and Intel are build targets; each still needs its own hardware acceptance.

Select the full Xcode installation under **Xcode → Settings → Locations → Command Line Tools**, or set `DEVELOPER_DIR` to that installation's `Contents/Developer` directory for your shell. Confirm `xcodebuild -version`, `xcrun --show-sdk-version` (26 or later), `swift --version`, `node --version`, and `python3 --version` before building. CI selects Xcode 26.3 explicitly rather than relying on the runner's older default.

```sh
git clone https://github.com/EthanSK/agentic-mouse.git
cd agentic-mouse
npm ci --ignore-scripts --prefix Integrations/VSCode
make check
make app
```

The npm step installs the locked local VS Code packaging tool; it does not install an editor extension. Tests use fake hardware. `make app` writes an **ad-hoc development bundle** to `build.noindex/AgenticMouse.app`; it does not install or launch it. Do not use it to replace an app with Accessibility permission.

Read-only diagnostics:

```sh
swift run --scratch-path .build.noindex agentic-mouse-doctor config
swift run --scratch-path .build.noindex agentic-mouse-doctor mapping
swift run --scratch-path .build.noindex agentic-mouse-doctor icue
swift run --scratch-path .build.noindex agentic-mouse-doctor razer
make simulate
```

Do not add hardware-write flags for an initial inspection. Launching the GUI app is separate: it starts input handling and registers its runtime supervisor.

## 2. Check which features you can use

| Feature | Dependency | Included here? |
|---|---|---|
| Exact-device button routing | [Karabiner-Elements](https://karabiner-elements.pqrs.org/) and verified device adapters | Rules and installer; Karabiner itself is separate |
| Modes, HUD, Keypad, clipboard and basic keys | Agentic Mouse with Accessibility permission | Yes |
| Corsair neutral transports and temporary RGB | [iCUE 5](https://www.corsair.com/uk/en/s/downloads); audited SDK for RGB | iCUE and SDK are separate |
| Razer input and mode lighting | Supported Naga Left-Handed `1532:008d` and its onboard transports | Adapter and lighting code; verify your exact unit |
| Speech mode | [AgentFlow](https://ethansk.github.io/AgentFlow/) | Separate app; ordinary VoiceInk is not a verified substitute |
| YouTube pause/resume, seek, volume, 2× speed; Chrome tab history and website opening | AgentFlow YouTube Bridge Chrome extension and macOS helper | **Yes, as a separate install.** [Public source](https://github.com/EthanSK/AgentFlow/tree/main/companions/youtube-bridge) and [setup and checks](YOUTUBE-BRIDGE.md) |
| VS Code cursor history and terminal toggle | Agentic Mouse VS Code Bridge | Yes; package below |
| VS Code review navigation and staging | Compatible Better Git extension and its captured-origin commands | **No.** The included bridge does not provide these commands |
| Window placement and saved layout | Agentic Mouse handles left/right snapping and drag restore; Stay restores your saved layout. Magnet remains optional for its own shortcuts. | No |
| Codex speed and reasoning | Codex with configured Cycle speed and Increase/Decrease reasoning effort shortcuts | Native control code is embedded; no running Model Bar is needed |
| App-specific shortcuts | Matching apps, keyboard layout and shortcut settings | Definitions only; configure for your Mac |

Missing external receivers leave their controls without a working destination. They do not prevent building or using independent controls. Review or replace those actions in source before relying on them. The [generated map](https://ethansk.github.io/agentic-mouse/mouse-map.html) shows the layout and reported repairs; it does not test your installed apps.

## 3. Prepare your hardware

Back up your vendor profile and `~/.config/karabiner/karabiner.json`. Keep an ordinary keyboard available. Verify exact vendor/product IDs and press/release events in Karabiner-EventViewer before enabling an adapter. Never broaden it to all keyboards or mice to make a button work.

For the supported Corsair, use one iCUE software profile with modifier-free Keyboard Remaps:

| Printed side button | Neutral transport |
|---|---|
| 1–9 | Keypad 1–9 |
| 10 | Keypad 0 |
| 11 | Keypad hyphen |
| 12 | Keypad plus |

Keep **Retain Original Key Output** off. Keep **Imitate Holding Key** off unless EventViewer proves your device needs it for one clean down/up lifecycle. Reopen each saved assignment to confirm its target. The top DPI control uses F19; wheel click stays ordinary middle click. Ethan uses 2,750 DPI in every stage; choose your own sensitivity without assigning semantic actions to DPI changes.

The supported Razer onboard grid emits main-row `1–9`, `0`, `hyphen`, and `equal_sign`. Its printed numbers differ from Corsair's; [PhysicalCell.swift](../Sources/ScimitarKit/App/PhysicalCell.swift) owns the crosswalk, with adapter details in [Karabiner/README.md](../Karabiner/README.md). The top controls emit F21/F22. Upper F21 is deliberately consumed without an action; lower F22 sends the press and release directly to Agent Flow. Install the rules through Setup or the profile installer so the socket path is resolved for your account. Verify those transports separately. Other Naga or Scimitar models may expose different interfaces. If these keys already match, no Windows step is needed. Otherwise use the conditional [Windows Synapse 4 and onboard-save instructions](SETUP-GUIDE.md#razer-windows-setup), also shown inside the Razer Setup page.

Use vendor settings visibly. Do not edit iCUE's private database or reset unrelated devices. With one supported mouse, the other exact-device adapter has no matching device; it needs no broad fallback.

## 4. Prepare Corsair lighting, if used

Only **iCUE SDK 4.0.84** is accepted. Download `iCUESDK_4.0.84.dmg` from [Corsair's official release](https://github.com/CorsairOfficial/cue-sdk/releases/tag/v4.0.84), mount it, and locate `iCUESDK.framework`. The framework is not committed here. Check its version:

```sh
/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' \
  /Volumes/iCUESDK/iCUESDK.framework/Versions/A/Resources/Info.plist
```

The result must be `4.0.84`. Substitute the actual mount path if different. Unknown versions and raw dylibs are rejected before loading. Enable SDK / third-party lighting access in iCUE, then use `agentic-mouse-doctor icue` to verify connection and exact-device enumeration. Connection alone does not prove colours or restoration on exit.

The packager can embed your local framework. Alternatively, `lighting.sdkSearchPaths` accepts the binary path inside a versioned framework. Karabiner mode input does **not** require iCUE SDK macro interception; the older exclusive-key diagnostics are separate.

## 5. Make a stable installation candidate

Use a Developer ID Application certificate that belongs to you:

```sh
security find-identity -v -p codesigning
CODE_SIGN_IDENTITY='Developer ID Application: YOUR NAME (YOUR TEAM)' \
ICUE_SDK_FRAMEWORK='/path/to/iCUESDK.framework' make install-candidate
```

For Razer only, or a deliberate build without Corsair lighting:

```sh
CODE_SIGN_IDENTITY='Developer ID Application: YOUR NAME (YOUR TEAM)' \
REQUIRE_ICUE_SDK=0 ICUE_SDK_FRAMEWORK='/nonexistent/agentic-mouse-sdk' \
make install-candidate
```

`REQUIRE_ICUE_SDK=0` allows the SDK to be absent; it does not remove a framework found at the supplied path. With no certificate, stop at build.noindex/tests and the browser demo. Do not bypass the installation guard with an ad-hoc signature.

A successful candidate advances the patch version and build number in `Resources/Info.plist` once. Failed candidates consume no version. To choose a higher release version, also pass `RELEASE_VERSION=1.2.0` (or another version above the recorded one). Review that source change before committing.

This packages but does not install. At a safe time, record the installed version's source commit, then replace `/Applications/AgenticMouse.app` at **that exact path**. Use the [maintained local installer and shared staging/recovery policy](LOCAL-INSTALL.md). Keep the same signing identity, bundle ID and installation path on updates. Do not launch a second copy from `build.noindex/`.

## 6. Initialize the complete Karabiner rules

Open Karabiner once so a selected profile exists. Compare [bindings.json](../Karabiner/bindings/bindings.json) with your captured devices, then check [the agent setup guide](AGENT-SETUP.md) for keyboard-layout dependencies.

```sh
make karabiner
make test-karabiner
```

Install **only** `agentic-mouse-runtime.json`. It includes the locked-session sink, exact-device bases, app overrides, mode routing and Exit. The smaller `agentic-mouse.json` is a development export, unsafe as a complete installation.

For a first installation, run this in one shell:

```sh
AM_LIVE="$HOME/.config/karabiner/karabiner.json"
AM_HASH="$(shasum -a 256 "$AM_LIVE" | awk '{print $1}')"
AM_BACKUP="$HOME/.config/karabiner/karabiner.before-agentic-$(date +%Y%m%d-%H%M%S).json"
python3 Scripts/install-live-karabiner.py \
  --live "$AM_LIVE" \
  --generated Karabiner/generated/agentic-mouse-runtime.json \
  --expected-live-sha256 "$AM_HASH" --backup "$AM_BACKUP" --initialize
```

This is a dry run. Read the result, then repeat the Python command with **`--apply`** appended. It refuses a changed live hash or existing backup path, inserts a contiguous Agentic block before existing rules, and preserves other rules, profile settings and profiles. Retain the backup privately. Custom buttons stay consumed until the app establishes its unlocked-session lease.

For updates, omit `--initialize`, use a fresh hash and unused backup path, and keep the current app running so the installer can close both mode coordinators before reload. Scattered Agentic rules cause a refusal; review that arrangement instead of replacing the whole profile.

## 7. Launch and grant permissions

Configuration lives at `~/Library/Application Support/Agentic Mouse/config.json`. On first launch, an existing `~/.config/agentic-mouse/config.json` is copied there with owner-only permissions; the old file and backups remain available for recovery. An existing destination always wins and is never overwritten or merged with the old copy. If migration fails, the app continues using the old file and reports the failure in its log; the doctor and Show in Finder use that actual source path. Retry loading after correcting the filesystem problem.

Optionally copy [config.example.json](../Config/config.example.json) to the new path **only if neither location contains a config**. Keep it private with `chmod 600`. Missing settings use defaults. Validate with `swift run --scratch-path .build.noindex agentic-mouse-doctor config`. Keep personal identifiers and credentials out of Git.

Launch `/Applications/AgenticMouse.app`. Its Dock icon opens the native settings window; the menu-bar item also has **Open Agentic Mouse**. The window shows actual mouse, permission, command and recovery status, per-mouse legend controls, the shared HUD size, and the optional Utility password stored in Keychain. Close the window to keep the mouse controls running. Use **Quit Agentic Mouse** to stop the app and its recovery helper.

Add that exact app under **System Settings → Privacy & Security → Accessibility**, then use **Quit Agentic Mouse** and relaunch. Follow Karabiner's separate permission and background-service prompts. Do not reset all Accessibility permissions or edit TCC databases. Background recovery and attended `open -g` launches keep the settings window closed.

In Agentic Mouse, **System → Launch at login** defaults to on. While the app runs, the signed **Agentic Mouse Runtime Supervisor** also recovers unexpected exits. **Quit Agentic Mouse** stops both processes and keeps the next login scheduled. Turn the switch off to disable both startup and recovery, including after a manual launch. If macOS requires approval, use **Open Login Items**. This also applies to a GUI bundle opened outside `/Applications`, which is why the development bundle should stay unlaunched.

Optional VS Code bridge:

```sh
make vscode-bridge
code --install-extension build.noindex/agentic-mouse-vscode-bridge-0.1.3.vsix --force
```

The same VSIX is included at `Contents/Resources/AgenticMouseVSCodeBridge.vsix`.
For Wand editor history, install version 0.1.3 or later and restart the extension host when convenient.
Source-preserving Peek remains disabled until companion 0.1.2 or later is installed and
activated: older versions do not recognize its private chord. Independent mouse
updates retain native Option-F12. Enable `VSCodeModeFeatureFlags.peekSourcePreservation`
only after activation; restart extensions when your debugger can be interrupted. URI commands require a focused VS Code window. The
companion contributes only its private mouse Peek keybinding, preserves ordinary
keyboard Option-F12 and existing user keybindings, and does not replace Better Git.

## 8. Verify before relying on it

Start in a disposable text field. Confirm ordinary pointer/scroll/left/right click, each installed mouse's twelve transports, top button and wheel click (Play/Pause in the installed map). Open and exit modes independently on each hand. Test Keys → Keypad, focus changes before a pending character commits, and restoration of the normal map.

Then verify wheel polarity, sleep/wake, session lock/unlock, intentional Quit, restart and physical lighting restoration. Test external actions only after their receiver and shortcuts are configured. Avoid testing interruption, screenshots, staging, clipboard or window actions over valuable work.

Keep automated tests, installed-byte checks and physical acceptance separate. See [release readiness](RELEASE.md) for public-release gates and [recovery](RECOVERY.md) for rollback and removal.

### Automatic app updates

Use **Check for Updates…** in the menu bar for an explicit check. Automatic checks run daily and use Sparkle's standard update dialog; automatic downloads are a separate menu option. Installation waits for Agent Flow, active mouse modes, held wheel controls and screenshot work to be idle. The recovery helper is disarmed before replacement and restored after an installer abort.

Keep the optional Corsair SDK outside the app, for example `~/.local/lib/iCUESDK.framework`, using the existing audited SDK loader. Public updates omit this proprietary framework. Keep its original vendor signature; do not modify a signed public app to insert it.

### Reconcile concurrent local updates before replacing the app

A newer version number does not prove that another checkout contains the currently installed features. Keep one canonical source checkout for local installation and coordinate the shared app replacement with other active Agentic Mouse tasks. Signed local candidates embed private source provenance inside the app; never publish that local manifest. The packaging preflight checks the installed app, canonical source root, full source snapshot and exact parent executable.

Immediately before the dedicated Quit and guarded replacement, run:

```sh
python3 Scripts/install-provenance.py verify --candidate build.noindex/AgenticMouse.app
```

If it refuses, preserve the running app and reconcile/rebuild. Do not just raise the version, copy a stale bundle, or bypass the check. Source changes during packaging or another task installing first invalidate the candidate. The original unmanifested app is supported once so an existing installation can adopt this guard.

### HUD position

In Agentic Mouse’s app window, the HUD section offers Position (Top or Bottom) and Top spacing. The default places Corsair at the top-right and Razer at the top-left, 88 points below the menu bar and 12 points inward. The choice applies immediately to open mouse legends on every display and persists across launches. Bottom restores their former corners. Size and Magic Wand placement remain independent.

## Size a window with Hey Mac

Run Agentic Mouse with Accessibility access and enable window sizing in Hey Mac. Say a running app’s name followed by **window left**, **window right**, **window top** or **window bottom**. For example, “Codex window right” puts Codex on the right half of its display. **Left half**, **right half**, **top half**, **bottom half**, **full**, **fullscreen** and **full screen** also work. Full fills the usable area on the same display. Repeat the same request to keep the window there. The mouse and wand still step to a neighbouring display on a repeated press.

Hey Mac sends an exact process, bundle identity, launch time and placement to the running Agentic Mouse over a local socket. Only the signed app from the same user can request a placement. Agentic Mouse checks the unlocked session and the target again during the move. It reports when a window limits its size. Minimized, hidden and native full-screen windows need to be restored first.
