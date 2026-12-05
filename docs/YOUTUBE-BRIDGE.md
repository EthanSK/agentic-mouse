# YouTube and Chrome bridge setup

Agentic Mouse's YouTube controls use **Agent Flow Extension** in Chrome and the **Agent Flow Bridge** macOS helper. Agent Flow supplies the recording events for automatic pause and resume.

The [bridge source is public](https://github.com/EthanSK/AgentFlow/tree/main/companions/youtube-bridge) in the AgentFlow repository. It is not bundled with Agentic Mouse and needs its own installation; installing Agentic Mouse alone will not enable these controls.

## What each part does

| Part | Role |
|---|---|
| [Agentic Mouse](../README.md) | Sends the mouse's YouTube seek, volume and speed commands, plus Chrome history and website commands. |
| [AgentFlow](https://ethansk.github.io/AgentFlow/) | Reports when dictation starts and stops. Ordinary VoiceInk is not a verified substitute. |
| Agent Flow Bridge | The macOS menu-bar helper relays commands through Chrome's native messaging host. Hardware media-key interception is disabled for this workflow. |
| Agent Flow Extension | The Chrome extension selects the video player and applies commands without bringing Chrome forward. |

YouTube pauses when dictation starts and resumes only if this setup paused it. A video that was already paused stays paused; manually playing or pausing during dictation gives control back to you. AgentFlow handles other media apps separately.

## Install the bridge

1. Download the [signed Agent Flow Bridge app](https://github.com/EthanSK/AgentFlow/releases/tag/bridge-v0.3.4-build.21) for macOS 13 or later. This universal release supports Apple silicon and Intel and includes the native messaging host. Extract the ZIP and move Agent Flow Bridge.app into Applications. A source checkout, Xcode and your own signing certificate are not needed for this download.
2. Open Agent Flow Bridge, then choose Open Agent Flow Bridge from its menu. In Chrome Video Setup, check the Mac helper and native registration separately from the Chrome connection. Installing the Mac app alone does not install or activate the browser extension.
3. In Chrome Extension, use Copy Extension Files for a fresh setup. It prepares the included files at `~/Library/Application Support/Agent Flow Bridge/ChromeExtension`. Use Copy Folder Path, then open `chrome://extensions`, enable Developer mode, choose Load unpacked and select that external folder. Do not load a folder inside the app bundle. If you already have a working unpacked package, keep its folder; Setup reuses it rather than overwriting your files.
4. Check Chrome lists Agent Flow Bridge (older packages may say Agent Flow Extension). Review its access to HTTP/HTTPS websites, including signed-in pages. This optional access is used to discover and control video players. Use the extension's existing entry, not a duplicate.
5. Use Check Again in Chrome Video Setup and inspect the extension popup. A folder on disk or Chrome's saved extension entry is not proof of a live connection. When migrating from an old external native host, finish recording/video holds and use Reload on that exact extension once after the new Bridge app is running. Confirm the connection again.
6. For dictation auto-pause, separately set up Agent Flow using its [installation and configuration guide](https://github.com/EthanSK/AgentFlow/blob/main/SETUP.md). Mouse video commands can use Bridge without Agent Flow dictation.

Bridge's Check for Updates checks its own signed Mac-app feed. The Mac app and bundled host, the external Chrome files, the active worker and existing page receivers have independent versions. A Mac-app update does not overwrite the external extension folder or automatically reload Chrome. For an occupied extension folder, follow the [current companion setup instructions](https://github.com/EthanSK/AgentFlow/tree/main/companions/youtube-bridge) for a reviewed package update; Copy Extension Files deliberately refuses to overwrite it. Keep the extension identity, permissions and working folder, then use one normal Reload when controls are idle. Older open pages may need normal navigation or a page reload; finish work on them first. Reloading unchanged files cannot add a missing command.

For development instead of the signed download, use the companion's [source requirements and installer](https://github.com/EthanSK/AgentFlow/tree/main/companions/youtube-bridge#install-from-source-for-development). That route needs Command Line Tools and Python 3 and uses an external checkout host; its permanent checkout requirement does not apply to the signed app above.

The helper's dictation auto-pause path does not require Accessibility or Input Monitoring. Agentic Mouse and AgentFlow have their own separate permissions.

## Check it works

- Open the extension's popup and check **Chrome bridge** is connected and **YouTube** reports your player.
- Play a YouTube video, start dictation, and confirm it pauses; finish dictation and confirm the same video resumes.
- Repeat with an already-paused video and confirm it stays paused.
- Test the mouse's seek, volume and temporary 2× speed controls against the [current mouse map](https://ethansk.github.io/agentic-mouse/mouse-map.html). Test normal watch pages and Shorts separately.

Also check the YouTube-specific side-button plus wheel-click action toggles both Play and Pause. A generic media-key response alone does not verify that separate command path. If a control fails, start with the reported helper, native registration, extension package or live-connection problem instead of reinstalling a working mouse profile.

The website's mouse demo runs entirely in the browser and does not test or install this integration on your Mac.
