# Agentic Mouse first-run guide

This file is also displayed inside the app. The current button maps are generated
from the native mode definitions when the app is packaged.

Ask Agent at the top of Setup prepares an editable request from the shipped
agent and reproduction guides, with the current setup status. Review and copy
it into your agent. Opening an agent app does not send the request or run setup.

## Start here: Downloads and setup order

1. Use the signed app from [Agentic Mouse releases](https://github.com/EthanSK/agentic-mouse/releases/latest). Move it to Applications and open Setup. Downloaded app users do not need Xcode, a signing certificate or a source build.

2. Complete Access → Mouse → Profile → Test in that order. [Karabiner-Elements](https://karabiner-elements.pqrs.org/) is required. Corsair also needs [iCUE for macOS](https://www.corsair.com/uk/en/s/downloads). Razer needs [Synapse 4 on Windows](https://www.razer.com/synapse-4) only when its saved keys need changing.

3. In Apps, set up only the integrations you use. The full rules, current button maps, this guide and the VS Code command extension are included in Agentic Mouse. Vendor profiles, other apps, browser extensions and personal shortcut settings need the steps below; installing Agentic Mouse does not configure those for you.

4. Keep your own Karabiner profile. Profile → Add rules adds the [complete Agentic Mouse runtime rules](../Karabiner/generated/agentic-mouse-runtime.json) to the chosen profile while preserving unrelated settings. There is no need to download or import Ethan's private profile. The [generated maps for both mice](https://ethansk.github.io/agentic-mouse/mouse-map.html) include the current tap, hold and wheel actions for every supported mode. Printed numbers differ between the mice; use the map for the mouse in your hand.

## Razer: Windows setup

If the keys already match, skip Windows and continue to Profile and the Mac button test. Windows is needed only to change the keys saved in the mouse.

1. Connect the supported Naga Left-Handed Edition, RZ01-03410 (USB 1532:008d), to Windows. Open [Razer Synapse 4](https://www.razer.com/synapse-4). A different Naga model needs a separately verified adapter.

2. Set the upper top control to F21 and the lower to F22. Check side buttons 1–12 send main-row 1–9, 0, minus and equals. Keep wheel click as middle click. DPI and polling are your choice.

3. Open On-Board Memory and choose this profile in a memory slot. Check the profile name replaces Select a profile. A software profile alone is not an onboard save.

4. Exit Synapse, reconnect to the Mac and check each saved key's down and up events in Karabiner-EventViewer. If the keys differ, return to the onboard save; changing Karabiner permissions cannot repair the mouse's saved assignments.

Synapse saves the hardware keys. Karabiner on Mac turns those keys into actions. Mac Synapse is not needed for this adapter. Its preview was tested with this model and exposed no settings; do not install it as a fix for missing Mac mappings. Hardware lighting persistence is separate from saved keys.

## Corsair: Software profile

The current Corsair pointing adapter is USB 6940:11008, paired with the iCUE virtual keyboard 6940:65535. Check those exact interfaces in Karabiner-EventViewer. Agentic Mouse must not match every keyboard to compensate for a different device.

Install [iCUE for macOS](https://www.corsair.com/uk/en/s/downloads). Open iCUE, select the Scimitar, turn Device Memory Mode off and use one software profile. Under Key Assignments, assign side buttons 1–9 to Keypad 1–9, 10 to Keypad 0, 11 to Keypad minus and 12 to Keypad plus. Assign the top DPI button to F19. Keep wheel click as middle click.

Use modifier-free Keyboard Remaps. Turn Retain Original Key Output and Imitate Holding Key off. Each control must emit down when pressed and up when released; a macro that taps once cannot carry a hold.

Allow iCUE background activity and its separate iCUE Virtual Device driver. Follow iCUE's own access notices. The virtual keyboard must actually appear; lighting or an approved-but-disconnected driver is not enough. Keep iCUE running for this software-profile adapter, including in games. Do not create app-linked vendor profiles for Agentic Mouse modes.

## Corsair lighting: Optional SDK

Button routing and lighting are separate. This optional component lets Agentic Mouse show temporary Corsair colours. Public updates do not bundle the proprietary framework.

1. Download iCUESDK_4.0.84.dmg from [Corsair's official SDK release](https://github.com/CorsairOfficial/cue-sdk/releases/tag/v4.0.84). Open the disk image and locate iCUESDK.framework. Only the audited 4.0.84 version is supported.

2. Open Terminal and run `mkdir -p ~/.local/lib`. In Finder, use Go → Go to Folder, enter ~/.local/lib, and copy the whole iCUESDK.framework folder there. Agentic Mouse searches that location automatically. Keep the original vendor signature; do not insert the framework into the signed app.

3. Enable SDK/third-party lighting access in iCUE. Quit and reopen Agentic Mouse, then check Corsair lighting status in Controls. Keep iCUE running. For another location, use lighting.sdkSearchPaths as described in the [SDK setup reference](https://github.com/EthanSK/agentic-mouse/blob/main/docs/SETUP.md#4-prepare-corsair-lighting-if-used).

Missing RGB does not mean the button keyboard is broken. Complete the physical button test separately.

## Mac: Access, devices and profiles

Install and open [Karabiner-Elements](https://karabiner-elements.pqrs.org/). Its own setup window identifies required permissions. In System Settings, allow background activity, approve .Karabiner-VirtualHIDDevice-Manager under Driver Extensions, and grant the requested Input Monitoring/Accessibility access. Agentic Mouse also needs Accessibility for its output actions. Grant security approvals yourself.

Installed, approved, connected and keyboard-ready are separate checks. Return to Access and use Check again. A stale old driver registration waiting for cleanup does not block a working new driver. If a migrated Mac reports approval but no connected driver, follow the vendor's repair instructions; do not repeatedly reset permissions.

In Karabiner Devices, enable Modify events for this adapter's keyboard and pointing interfaces: the supported Naga, or iCUE Virtual Keyboard and the supported Corsair pointing interface. Preserve unrelated devices. Check all twelve side keys, both down and up, before installing rules.

Choose the intended Karabiner profile in Profile. If none exists, create one in Karabiner first. Review and add the complete rules shipped in this app. The app backs up the original configuration and preserves other rules and profiles. Use the complete runtime rules, not a development/base export.

Run the physical button test. Then use the current map below to check every button in a disposable document. Verify normal pointer movement, scrolling, left/right clicks, wheel click, mode entry and Exit on each mouse. A visible HUD verifies that one route; it does not prove all actions or integrations.

For Screenshot and wheel paste, [set up screenshot saving](https://github.com/EthanSK/AgentFlow/blob/main/SETUP.md#set-up-screenshot-saving) in macOS. Choose a folder Agentic Mouse can read. A clipboard-only screenshot leaves no file for the mouse to pick up. You can use these controls without installing Agent Flow.

## Speech: Agent Flow

Start [Agent Flow](https://ethansk.github.io/AgentFlow/) and leave it running. Press the recording button to start. The first release keeps recording. Click again to stop. You can choose a separate keyboard shortcut in Agent Flow.

Follow [Agent Flow's installation and configuration guide](https://github.com/EthanSK/AgentFlow/blob/main/SETUP.md) to choose your microphone, transcription service and destination. Use a version with direct mouse support. Install the mouse rules through Setup or the profile installer so Karabiner can reach Agent Flow on your account.

On the Naga, upper F21 is deliberately consumed without an action; lower F22 is the speech control. On Corsair, F19 is the speech control. Test a short dictated phrase and its delivery in a disposable field. Keyboard layout and receiver settings belong to the user; do not import another person's private settings.

## Chrome: YouTube and browser commands

These controls need [Google Chrome](https://www.google.com/chrome/), the separate Agent Flow Extension, its native messaging host and the Agent Flow Bridge helper. Agentic Mouse alone does not install them. Normal media-key play/pause remains independent.

Use the [step-by-step bridge installation guide](YOUTUBE-BRIDGE.md). Download the separate signed Bridge app, open its Chrome Video Setup window, and follow the Mac helper and Chrome Extension steps. For a fresh setup, Copy Extension Files prepares a stable external folder; load that folder through Chrome's Developer mode and Load unpacked. Review its access to HTTP/HTTPS websites, including signed-in pages. Downloaded app users do not need a source checkout, Xcode or their own signing certificate.

Check the extension popup reports Chrome bridge connected and the intended YouTube player. Test seeking, scrubbing and volume. Press the YouTube button and the wheel together to pause or resume. Hold the YouTube button for 2×. Scroll in both directions and check each step jumps five seconds at your previous speed. Stop scrolling without letting go and check that 2× resumes. Release to check the previous speed returns. Hold again, wait for 2×, then click the wheel while still holding the button. Check that 2× stays on after release. Hold and release once more without clicking to unlock. Test Shorts separately and preserve unrelated Spotify playback.

If disconnected, check the helper, native host registration, Chrome package and live connection separately in Chrome Video Setup. Check for Updates updates the Mac helper and bundled host; it does not update the external Chrome folder or reload a worker. Follow the bridge guide for the separate extension update, then use Check Again. Reloading old files cannot add a missing receiver feature. Pause-on-hold needs a matching receiver and is not part of the shipped map until both ends support it.

## VS Code: Command bridge and Better Git

1. Install [Visual Studio Code](https://code.visualstudio.com/). In Apps, use Show included VS Code extension… to reveal AgenticMouseVSCodeBridge.vsix. In VS Code, open the Command Palette and run Extensions: Install from VSIX, then choose that file. It provides cursor history, terminal toggle and the mouse Peek Definition route. It does not provide Git review or staging.

2. For review, separately install [Better Git](https://marketplace.visualstudio.com/items?itemName=EthanSK.better-git-vscode). Run Developer: Restart Extension Host in every working window after installing or updating either extension. Keep both extensions active. Agentic Mouse checks the running host's capabilities, not just the extension's installed version. Missing or ambiguous host proof keeps review controls unavailable. Immediate Eyes also needs quick Undo and safe cancellation in every working window. Update Better Git and restart its extension host in each window if review is unavailable; an older second window cannot silently lose those controls.

In Agentic Mouse Controls → VS Code, Legacy tap/hold delay is off by default. Press either navigation button to open Eyes immediately; there is no hold timer. Scroll while held to review and mark files, then release to stage the marked set. Click and release without scrolling or another hold action to go Next/Previous once, leaving the untouched preview unstaged. A held review releases without an extra navigation step. The same-source adjacent cancel button keeps quick Undo within 200 ms; a later chord cancels only the review. This adds no timer to ordinary Eyes entry. Turning the legacy setting on restores the short-tap/200 ms hold distinction; unrelated typing does not cancel that optional timer. Both mice use this setting in Default and VS Code modes.

Use a disposable repository with two changed files. Check immediate Next and Previous Eyes entry, quick-release safety, release staging, the adjacent Undo chord, and the held-wheel preview. To start continuous Eyes review, scroll in the intended direction while keeping the side button held, then click the wheel. Release the side button to stop. A new hold needs its own scroll direction.

Confirm the exact files staged and one Undo before relying on review over valuable work. If ordinary navigation works but review does not, check Better Git activation/capabilities and the current worktree rather than changing mouse transports.

## Codex and Claude: App shortcuts

Install [Codex](https://developers.openai.com/codex/app/) or [Claude for Mac](https://claude.com/download), then check its shortcut settings on your keyboard layout. App mode follows the frontmost app; the manual Choose App page locks a chosen target. Use the current per-app map below rather than copying another person's editor preferences.

For Codex Chats Selection + Wheel, follow the included public [Codex shortcut instructions and keybindings fragment](https://github.com/EthanSK/agentic-mouse/tree/main/Integrations/Codex). Merge the fragment into ~/.codex/keybindings.json, preserving existing entries. Put Hyper–F13 first for previousThread and Hyper–F14 first for nextThread. Hyper means Command–Control–Option–Shift. Check those shortcuts are not assigned to another command. Switch to another app and return to Codex to refresh its menu; no Codex restart is required.

In Codex mode, click the empty chat box and press **11** on either mouse to paste `/voice`. Press Enter yourself when you’re ready. The separate Voice mode button uses Hyper–F17 for `composer.startVoiceMode` in the same fragment. Keep your existing keyboard shortcuts. Voice availability depends on your Codex version and account. Pin uses Command–Option–P in the supported Codex and Claude apps.

Claude's Speak to Claude action is on shared cell 11 in Claude mode. In Claude Settings, open Desktop app (General in some versions), find Voice shortcut, choose Custom and set Command–Shift–Option–Space. Test that keyboard shortcut with Claude frontmost, then use the printed-button map for your mouse. It opens Claude's Quick Entry voice prompt; it does not start voice in the current Code session or mute a microphone. If your Claude version does not expose that shortcut, leave the optional action unused.

Opening Claude Session inside Codex requires a separate plugin. Choose Open Claude session from Codex’s New tab menu. Installing Claude Desktop does not add it. The [Codex integration guide](../Integrations/Codex/README.md) records the missing verified public installer for that optional plugin. Without it, use Choose App → Claude for the standalone app.

Codex speed and reasoning use native controls with configured Cycle speed and Increase/Decrease reasoning effort shortcuts. No running Codex Model Bar is required. Intelligence on Demand uses Codex's Option–Space floating-window binding; test the physical keyboard shortcut first if the mouse action does nothing.

Custom chat navigation, Voice mode and Pin shortcuts depend on the target app exposing and configuring the corresponding actions. A missing shortcut is a receiver limitation, not proof the mouse button failed. Do not replace it with an unrelated key or claim it is configured automatically.

Some app commands use physical key positions. The personal setup uses Dvorak with QWERTY Command shortcuts; another keyboard layout or changed app shortcut can need its own matching binding. Test the actual keyboard command and the mouse action before relying on it. The button map is a command reference, not proof that every third-party app version supports every action.

## Apps: Other downloads

Install only the apps whose modes you want: [Spotify](https://www.spotify.com/download/mac/), [OBS Studio](https://obsproject.com/download), [Notion](https://www.notion.com/desktop), [Telegram for macOS](https://macos.telegram.org/), [Firefox](https://www.mozilla.org/firefox/), [Opera](https://www.opera.com/download), [iTerm2](https://iterm2.com/), and [Restream Chat++](https://github.com/EthanSK/restream-chat-plus-plus/releases/latest). The Restream mode targets Restream Chat++, not the stock Restream app.

Safari, Finder, Preview, Mail, Terminal and System Settings come with macOS. Karabiner-EventViewer comes with Karabiner-Elements. [iPhone Mirroring](https://support.apple.com/120421) has Apple's own Mac, iPhone, account and regional requirements. Install and sign in to an app normally, bring it forward, then test the actions in its current map. No third-party accounts or subscriptions are included with Agentic Mouse.

## Utility: Password

PP uses a password you set on this Mac. In Controls → Utility Password, choose Set… and enter your own value. Agentic Mouse stores it in Keychain; Replace… changes it and Clear… removes it. Leave it unset if you do not use this action. No password is included in the app or public profiles.

## Windows and other apps

Window snapping moves windows left/right inside Agentic Mouse and needs its Accessibility permission. Consecutive snaps of the same window keep the size from before the first snap. Drag its title bar to restore that size under the pointer. Magnet (window snapping app) is optional for its own shortcuts; this control does not need it.

Organize Windows additionally needs [Stay](https://cordlessdog.com/stay/), a saved layout for your displays, and Restore Windows assigned to Control–Option–Command–A. Save your own windows; do not import someone else's layout. The action is manual, never an automatic restore.

For recovery after a display reconnect, name the intended saved configuration `Agentic Mouse Layout v1`. In Agentic Mouse's main window, find **Window layout** and choose **Set up…**, then allow access to Stay. Normal restore keeps working without this access. Recovery uses Stay's existing configuration only when the connected displays are a unique compatible match; unknown or ambiguous displays keep the normal shortcut. No saved window frames are overwritten. A timed-out native request is not repeated automatically.

System overview actions use the enabled macOS Mission Control/Application Windows shortcuts. Check them in System Settings if their physical keyboard shortcut also fails. Other app modes use that app's ordinary shortcuts and context; install the target app and check the displayed action in a disposable document. In-game input capture can override app shortcuts; no game compatibility is implied by a successful desktop test.

## Recovery and remaining checks

One mouse missing: check its own keyboard/pointing interfaces, vendor profile and driver connection, then the selected Karabiner profile and complete rules. Both mice missing: start with the prominent service/access/session issue in Controls. Do not reset a working second mouse to repair the first.

A button emits a different key: repair its vendor/onboard assignment and recheck physical down/up. A correct key with no action: check Modify events, the exact device adapter, selected profile and runtime rules. A working HUD with one dead app action: check that action's app, shortcut or receiver.

Agentic Mouse stays in the menu bar during ordinary background use. Click its name/version or Open Agentic Mouse in that menu to open Controls; the existing window also contains Setup. The Dock entry appears while Controls is open. Close Controls to remove that entry and keep mouse support running. **System → Launch at login** is on by default. It also reopens Agentic Mouse after an unexpected exit. **Quit Agentic Mouse** stops it until you open it again or log back in. Turn the switch off to disable both automatic startup and recovery. Verify sleep/wake, lock/unlock and login on your own Mac. An automated fixture or a registered helper is not a physical or post-login acceptance test.
