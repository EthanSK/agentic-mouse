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

1. For dictation auto-pause, set up Agent Flow using its [installation and configuration guide](https://github.com/EthanSK/AgentFlow/blob/main/SETUP.md). Mouse video commands can use the bridge separately.
2. Follow the [companion's current requirements and build instructions](https://github.com/EthanSK/AgentFlow/tree/main/companions/youtube-bridge#requirements-and-standalone-source): macOS 13 or later, [Chrome](https://www.google.com/chrome/), Apple Command Line Tools and [Python 3](https://www.python.org/downloads/macos/). Run `xcode-select --install` in Terminal if Command Line Tools are missing. [Node.js 22 or later](https://nodejs.org/en/download/) is needed for its tests.
3. Clone the public source into a permanent location with `git clone https://github.com/EthanSK/AgentFlow.git`, then run `cd AgentFlow/companions/youtube-bridge`. Review `scripts/install.sh` and the companion's instructions before running it. Normal builds use ad-hoc signing; no private signing certificate is needed. A certificate you own can optionally be selected with `YOUTUBE_SPOTIFY_MEDIA_KEY_CODESIGN_IDENTITY`. Keep this folder after installation: both the native host and unpacked extension refer to its `dist` paths.
4. Finish active dictation, then run `./scripts/install.sh` from that companion folder. It builds the helper, registers Chrome native messaging, installs and launches `~/Applications/Agent Flow Bridge.app`, and adds its login LaunchAgent. It updates any existing Bridge installation. A moved checkout needs the installer rerun and the extension loaded from its new location.
5. In Chrome, go to `chrome://extensions`, enable **Developer mode**, choose **Load unpacked**, and select the checkout's **`dist/extension`** folder.
6. Check that Chrome lists **Agent Flow Extension**. Review its access to HTTP/HTTPS websites, including signed-in pages, then reload the video pages you want to control. This optional extension uses website access to discover and control video players.

The helper's dictation auto-pause path does not require Accessibility or Input Monitoring. Agentic Mouse and AgentFlow have their own separate permissions.

## Check it works

- Open the extension's popup and check **Chrome bridge** is connected and **YouTube** reports your player.
- Play a YouTube video, start dictation, and confirm it pauses; finish dictation and confirm the same video resumes.
- Repeat with an already-paused video and confirm it stays paused.
- Test the mouse's seek, volume and temporary 2× speed controls against the [current mouse map](https://ethansk.github.io/agentic-mouse/mouse-map.html). Test normal watch pages and Shorts separately.

After a bridge update, rebuild using `./scripts/build.sh`, reload the extension in `chrome://extensions`, and reload existing YouTube pages. If the bridge is disconnected, check the menu-bar helper is running and the checkout has not moved. Reinstalling updates the native host path; reloading only the extension does not.

The website's mouse demo runs entirely in the browser and does not test or install this integration on your Mac.
