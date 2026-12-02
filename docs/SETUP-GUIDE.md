# Agentic Mouse first-run guide

This file is also displayed inside the app. The current button maps are generated
from the native mode definitions when the app is packaged.

Ask Agent at the top of Setup prepares an editable request from the shipped
agent and reproduction guides, with the current setup status. Review and copy
it into your agent. Opening an agent app does not send the request or run setup.

## Razer: Windows setup

If the keys already match, skip Windows and continue to Profile and the Mac button test. Windows is needed only to change the keys saved in the mouse.

1. Connect the supported Naga Left-Handed Edition, RZ01-03410 (USB 1532:008d), to Windows. Open [Razer Synapse 4](https://www.razer.com/synapse-4). A different Naga model needs a separately verified adapter.

2. Set the upper top control to F21 and the lower to F22. Check side buttons 1–12 send main-row 1–9, 0, minus and equals. Keep wheel click as middle click. DPI and polling are your choice.

3. Open On-Board Memory and choose this profile in a memory slot. Check the profile name replaces Select a profile. A software profile alone is not an onboard save.

4. Exit Synapse, reconnect to the Mac and check each saved key's down and up events in Karabiner-EventViewer. If the keys differ, return to the onboard save; changing Karabiner permissions cannot repair the mouse's saved assignments.

Synapse saves the hardware keys. Karabiner on Mac turns those keys into actions. Mac Synapse is not needed for this adapter. Its preview was tested with this model and exposed no settings; do not install it as a fix for missing Mac mappings. Hardware lighting persistence is separate from saved keys.

## Corsair: Software profile

The current Corsair pointing adapter is USB 6940:11008, paired with the iCUE virtual keyboard 6940:65535. Check those exact interfaces in Karabiner-EventViewer. Agentic Mouse must not match every keyboard to compensate for a different device.

Open iCUE, turn Device Memory Mode off and use one software profile. Assign side buttons 1–9 to Keypad 1–9, 10 to Keypad 0, 11 to Keypad minus and 12 to Keypad plus. Assign the top DPI button to F19. Keep wheel click as middle click.

Use modifier-free Keyboard Remaps. Turn Retain Original Key Output and Imitate Holding Key off. Each control must emit down when pressed and up when released; a macro that taps once cannot carry a hold.

Allow iCUE background activity and its separate iCUE Virtual Device driver. Follow iCUE's own access notices. The virtual keyboard must actually appear; lighting or an approved-but-disconnected driver is not enough. Keep iCUE running for this software-profile adapter, including in games. Do not create app-linked vendor profiles for Agentic Mouse modes.

## Corsair lighting: Optional SDK

Button routing and lighting are separate. For temporary Corsair RGB, enable iCUE's SDK/third-party lighting access and install the audited iCUESDK.framework version 4.0.84 from Corsair. Public Agentic Mouse updates do not bundle that proprietary framework. Keep it outside the signed app, for example at ~/.local/lib/iCUESDK.framework, and use the documented lighting.sdkSearchPaths setting if needed. Do not modify a signed app to insert it. Missing RGB does not mean the button keyboard is broken.

## Mac: Access, devices and profiles

Install and open [Karabiner-Elements](https://karabiner-elements.pqrs.org/). Its own setup window identifies required permissions. In System Settings, allow background activity, approve .Karabiner-VirtualHIDDevice-Manager under Driver Extensions, and grant the requested Input Monitoring/Accessibility access. Agentic Mouse also needs Accessibility for its output actions. Grant security approvals yourself.

Installed, approved, connected and keyboard-ready are separate checks. Return to Access and use Check again. A stale old driver registration waiting for cleanup does not block a working new driver. If a migrated Mac reports approval but no connected driver, follow the vendor's repair instructions; do not repeatedly reset permissions.

In Karabiner Devices, enable Modify events for this adapter's keyboard and pointing interfaces: the supported Naga, or iCUE Virtual Keyboard and the supported Corsair pointing interface. Preserve unrelated devices. Check all twelve side keys, both down and up, before installing rules.

Choose the intended Karabiner profile in Profile. If none exists, create one in Karabiner first. Review and add the complete rules shipped in this app. The app backs up the original configuration and preserves other rules and profiles. Use the complete runtime rules, not a development/base export.

Run the physical button test. Then use the current map below to check every button in a disposable document. Verify normal pointer movement, scrolling, left/right clicks, wheel click, mode entry and Exit on each mouse. A visible HUD verifies that one route; it does not prove all actions or integrations.

## Speech: Agent Flow

The enabled top button sends Control–Option–Shift on release. Configure [Agent Flow](https://ethansk.github.io/AgentFlow/) to receive that shortcut and complete its microphone, transcription and destination setup. Ordinary VoiceInk is not a verified substitute for this route.

On the Naga, upper F21 is deliberately consumed without an action; lower F22 is the speech control. On Corsair, F19 is the speech control. Test a short dictated phrase and its delivery in a disposable field. Keyboard layout and receiver settings belong to the user; do not import another person's private settings.

## Chrome: YouTube and browser commands

These controls need the separate AgentFlow YouTube Bridge Chrome extension, native messaging host and macOS helper. Agentic Mouse alone does not install them. Normal media-key play/pause remains independent.

Use the [bridge installation guide](https://github.com/EthanSK/agentic-mouse/blob/main/docs/YOUTUBE-BRIDGE.md). Keep its checkout in a permanent location, run its reviewed installer with your own signing identity, then load dist/extension in chrome://extensions using Developer mode and Load unpacked. Reload existing YouTube pages. Do not use another person's signing certificate.

Check the extension popup reports Chrome bridge connected and the intended YouTube player. Test seek, held-wheel scrubbing, volume, temporary 2× speed, and the YouTube-specific wheel-click toggle against that player. Pause and resume must both work. Test Shorts separately and preserve unrelated Spotify playback.

If disconnected, check the helper is running and the native host still points to the installed checkout. After an update, rebuild the bridge, reload the extension and reload existing pages. Reloading an old worker cannot add a missing receiver feature. Pause-on-hold needs a matching receiver and is not part of the shipped map until both ends support it.

## VS Code: Command bridge and Better Git

Install the included AgenticMouseVSCodeBridge.vsix with VS Code's Extensions: Install from VSIX command, then restart extensions. It provides cursor history, terminal toggle and the private mouse Peek Definition route. It does not provide Git review or staging.

For review, separately install [Better Git](https://marketplace.visualstudio.com/items?itemName=EthanSK.better-git-vscode) and restart extensions in every working window. Keep both extensions active. Agentic Mouse checks the running host's capabilities, not just the extension's installed version. Missing or ambiguous host proof keeps review controls unavailable.

Use a disposable repository with two changed files. Check Next and Previous, hold/release staging, the adjacent Undo chord, and the held-wheel preview. To start continuous Eyes review, scroll in the intended direction while keeping the side button held, then click the wheel. Release the side button to stop. A new hold needs its own scroll direction.

Confirm the exact files staged and one Undo before relying on review over valuable work. If ordinary navigation works but review does not, check Better Git activation/capabilities and the current worktree rather than changing mouse transports.

## Codex and Claude: App shortcuts

Install the target app and check its shortcut settings on your keyboard layout. App mode follows the frontmost app; the manual Choose App page locks a chosen target. Use the current per-app map below rather than copying another person's editor preferences.

Codex speed and reasoning use native controls with configured Cycle speed and Increase/Decrease reasoning effort shortcuts. No running Codex Model Bar is required. Intelligence on Demand uses Codex's Option–Space floating-window binding; test the physical keyboard shortcut first if the mouse action does nothing.

Custom chat navigation, microphone/voice and Pin shortcuts depend on the target app exposing and configuring the corresponding actions. A missing shortcut is a receiver limitation, not proof the mouse button failed. Do not replace it with an unrelated key or claim it is configured automatically.

## Windows and other apps

Left/right window snapping and drag restoration are built into Agentic Mouse. Organize Windows additionally needs [Stay](https://cordlessdog.com/stay/), a saved layout for your displays, and Restore Windows assigned to Control–Option–Command–A. Save your own windows; do not import someone else's layout. The action is manual, never an automatic restore.

System overview actions use the enabled macOS Mission Control/Application Windows shortcuts. Check them in System Settings if their physical keyboard shortcut also fails. Other app modes use that app's ordinary shortcuts and context; install the target app and check the displayed action in a disposable document. In-game input capture can override app shortcuts; no game compatibility is implied by a successful desktop test.

## Recovery and remaining checks

One mouse missing: check its own keyboard/pointing interfaces, vendor profile and driver connection, then the selected Karabiner profile and complete rules. Both mice missing: start with the prominent service/access/session issue in Controls. Do not reset a working second mouse to repair the first.

A button emits a different key: repair its vendor/onboard assignment and recheck physical down/up. A correct key with no action: check Modify events, the exact device adapter, selected profile and runtime rules. A working HUD with one dead app action: check that action's app, shortcut or receiver.

Close Controls to keep Agentic Mouse running. Quit Agentic Mouse also disarms recovery; an unexpected exit can be recovered by the signed login helper. Verify sleep/wake, lock/unlock and login on your own Mac. An automated fixture or a registered helper is not a physical or post-login acceptance test.
