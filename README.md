# Agentic Mouse

**My personal setup for the agentic future.**

Twelve thumb controls, mirrored on both mice. I lean back, talk to agents with [AgentFlow](https://ethansk.github.io/AgentFlow/), and keep the rest under my thumb.

My personal macOS setup, made public so you can explore it and build your own. — **Ethan SK**

[**Try the interactive walkthrough →**](https://ethansk.github.io/agentic-mouse/) · [**Explore my setup →**](https://ethansk.github.io/ethan-setup/) · [Every button and mode](https://ethansk.github.io/agentic-mouse/mouse-map.html) · [Setup guide](docs/SETUP.md)

![An AI recreation of Ethan SK reclining at his studio desk, using one of two mice on the desktop](docs/assets/ethan-lounging.webp)

*My setup, reimagined with AI from my portrait and studio photos.*

## Great for Agentic Engineers

**Review code without moving your hand.** I use [Better Git VS Code](https://github.com/EthanSK/better-git-vscode) with my thumb buttons to skim through code and stage files, with the full support of the IDE.

My current setup uses **button 5 for Previous** and **button 8 for Next**, on either mouse:

- **Press:** open Eyes review immediately, with no tap delay.
- **Scroll while held:** review changes and mark the files to stage.
- **Release:** stage the marked files, leaving the current untouched preview unstaged.

Next/Previous opens Eyes on press and moves one change on an untouched release, with no timer. Scrolling or another held action keeps the existing release staging without an extra step. Agentic Mouse Controls → VS Code offers Legacy tap/hold delay, off by default, for the old tap/200 ms distinction; unrelated typing does not cancel that optional timer.

The [personal setup walkthrough](https://ethansk.github.io/agentic-mouse/#engineers) describes this workflow. Its interactive mouse map follows the published app source; unpublished local controls can differ.

[AgentFlow](https://ethansk.github.io/AgentFlow/) handles dictation and transcript delivery so I can keep working. [Agent Bridge](https://github.com/EthanSK/agent-bridge) connects my agents across machines.

## Keyboard scrolling

Hold **both Command keys** and press an arrow to scroll under the pointer. There’s no need to click first. Use ← or → to scroll sideways. Tap to move a little, hold to speed up, or lift the arrow briefly and press it again for a faster, steady speed.

In **Agentic Mouse → Keyboard scrolling**, turn off **Scroll under the pointer** to scroll the focused area with ↑ or ↓. You can also turn off scrolling, acceleration or speed steps, or exclude an app when it has the keyboard.

To switch direction, keep both Command keys down and press the new arrow while holding the first. The new direction takes over immediately. Lift the newer arrow to go back to the one you’re still holding. Changing direction resets the speed.

A hold starts at 1,200 points per second. Press the same arrow again within 450 ms of lifting it for 3,600 points per second, then 5,040. Each further quick press adds 1,440 points per second up to 12,960. If you’ve already accelerated, the next press adds at least one step up to that limit.

Agentic Mouse handles this shortcut in Codex and Agent Flow too. If you use Codex Model Bar, update it to 1.8 or later to remove its old listener. Plain arrows and single Command shortcuts keep their usual behaviour. If a remapper only sends left Command with ↑ or ↓, **Also accept left Command and ↑ or ↓** lets you use those two shortcuts for scrolling instead.

## Codex native controls

Corsair 7 and Razer 9 both send Enter in Codex mode. Button 8 on either mouse opens a Codex side chat with Command-Option-S. To open the separate [Claude Session plugin](Integrations/Codex/README.md#claude-session-optional), use Codex’s New tab menu.

Speed and reasoning use the embedded CodexNativeControls library. **Codex Model Bar does not need to be installed or running.** Both apps share the configured shortcut reader, intended-chat focus handoff, private key pairs and cancellation code at build time; Mouse sends its own commands directly to Codex.

Assign Codex's Cycle speed and Increase/Decrease reasoning effort shortcuts in its keyboard shortcut settings. Mouse reads the current bindings on every request. A normal Speed click cycles once; one held-wheel notch also cycles forward in either direction. Any wheel input suppresses the release click. Reasoning moves up/down and stops at Codex's limits. The existing physical cells, draft selection, session/Accessibility gates and ordinary mouse behavior are unchanged. Other Codex mouse commands retain their existing native transports.

## Try the website

[Try Agentic Mouse in your browser](https://ethansk.github.io/agentic-mouse/). Drag the mouse to turn it, switch hands and press a numbered button on the mouse or its on-screen legend. For wheel actions, hold a button and scroll, or use the arrows.

- [Talk to an agent](https://ethansk.github.io/agentic-mouse/#talk) and point at text or add a screenshot while dictating.
- [Switch Codex chats](https://ethansk.github.io/agentic-mouse/#chats), adjust reasoning and pin a chat.
- [Try window controls](https://ethansk.github.io/agentic-mouse/#windows) or [explore the controls for each app](https://ethansk.github.io/agentic-mouse/#hud).

The legend gets its labels, colours, printed button numbers, repair markers and mode changes from the native Swift source. The 3D models are based on product photographs. All examples run on the page. They leave your microphone and other apps alone.

My interactive room now lives in [Ethan’s setup](https://ethansk.github.io/ethan-setup/), with its own [repository and setup inventory](https://github.com/EthanSK/ethan-setup). Scroll or pinch to zoom, drag to look around, and click the hardware or screens to explore them. This repository remains the source of truth for Agentic Mouse, its HUD and the mouse controls used by both websites.

## What I use it for

**YouTube pauses when I start dictating.** I press a top mouse button to start
dictation with AgentFlow, and the video pauses automatically. When I finish,
my YouTube bridge resumes the video it paused. I can choose where the transcript
goes and keep working while it’s delivered. [See the workflow](https://ethansk.github.io/agentic-mouse/#watch-and-talk).

While I dictate in Codex, AgentFlow can capture text I highlight and place a short XML selection reference between the words I spoke before and after it. [How real-time context works](https://github.com/EthanSK/AgentFlow#real-time-context).

YouTube control needs the separate **AgentFlow YouTube Bridge** Chrome extension and **YouTube Spotify Media Key** macOS helper. Their [public source](https://github.com/EthanSK/AgentFlow/tree/main/companions/youtube-bridge) is in AgentFlow; installing Agentic Mouse alone does not install them. [Bridge setup, dependencies and checks](docs/YOUTUBE-BRIDGE.md).

| Gesture | What it does |
|---|---|
| Top button | Activate speech mode with AgentFlow. DPI stays at 2,750. |
| Wheel click | Play or pause the current media. |
| Thumb button + wheel | Copy/paste, scroll horizontally, scrub YouTube, or use a mode-specific control. |
| App mode | Bring up controls for the frontmost app, including Codex, Chrome, VS Code, and Spotify. |
| Utility mode | Control windows, Spaces, brightness, zoom, and other utilities. |
| Keys → Keypad | Use arrows and editing keys, or type with classic phone-style multi-tap. |
| Legend toggle · Hold ⌘ / Exit | Tap to show the Default map, hold as Command with another control, or leave an active mode. Each mouse keeps its own state. |

[Open the generated map](https://ethansk.github.io/agentic-mouse/mouse-map.html) for the exact button numbers and every app mode. Some controls carry a **Needs repair** marker from my latest physical report; a browser demo is not proof that the corresponding Mac action works.

## My setup

| Part | What I use |
|---|---|
| Left hand | [Razer Naga Left-Handed Edition](https://www.razer.com/gb-en/gaming-mice/razer-naga-left-handed-edition), black |
| Right hand | [Corsair Scimitar Elite Wireless SE](https://www.corsair.com/uk/en/p/gaming-mouse/ch-9314415-ww/scimitar-elite-wireless-se-mmo-gaming-mouse-black-yellow-ch-9314415-ww), black/yellow (`CH-9314415-WW`) |
| Dictation | [AgentFlow](https://ethansk.github.io/AgentFlow/) |
| Chair | [Hbada E3 Pro 2026](https://www.hbada.uk/products/hbada-e3-pro-ergonomic-office-chair?variant=57072259858807), grey with footrest |
| Desk | [FlexiSpot E7 Pro](https://flexispot.co.uk/next-generation-standing-desk-e7-pro), bought in 2025: black frame, 180 × 80 cm bamboo top |

These models and options were checked against my purchase confirmations. FlexiSpot's linked shop page now sells the 2026 revision; my desk is the 2025 model.

Each thumb position has one shared action. For example, Corsair 6 and Razer 4 are the same position. Changing either changes both. The mouse determines the printed labels and which way the layout faces. Keypad follows the printed digits and Keys mirrors the left and right arrows for the left hand. The [same check](Tests/ShowcaseTests/shared-controls.mjs) compares the exported layouts for every mode and app before signing and in the simulator tests.

## Reproduce the setup with your agent

Give your agent the [reproduction guide and setup prompt](docs/REPRODUCE.md). It lists every included file, the Karabiner and iCUE setup, build checks, external dependencies and physical verification steps. The complete runtime rules, their generator and the guarded installer are already in this repository; you do not need my private Karabiner profile.

## Build the app

Agentic Mouse has a normal app window and Dock icon, alongside its menu-bar controls. Open it to check each mouse, show or hide its legend, adjust HUD size, manage the optional Utility password in Keychain, and see permission or recovery problems. Closing the window leaves the mouse controls running; **Quit Agentic Mouse** stops them until you reopen the app or log back in. **System → Launch at login** defaults to on and also controls recovery after an unexpected exit.

**Manual setup required.** Get the signed, notarized app from [GitHub Releases](https://github.com/EthanSK/agentic-mouse/releases/latest), or build your own. Speech mode, YouTube control and some VS Code actions depend on external integrations that are not included. Check the [dependency table](docs/SETUP.md#2-check-which-features-you-can-use) before setting up your mice.

Building requires **Xcode 26 or later with the macOS 26 SDK**, its bundled Swift toolchain, **Node.js 22 or later**, and **Python 3**. Use a Mac supported by that Xcode version; the app itself targets macOS 13 or later. Building and running the hardware-free tests does not require either mouse or the proprietary iCUE SDK. See the [toolchain setup](docs/SETUP.md#1-build-without-changing-your-mac).

```sh
git clone https://github.com/EthanSK/agentic-mouse.git
cd agentic-mouse
npm ci --ignore-scripts --prefix Integrations/VSCode
make check
make app
```

`make app` packages an ad-hoc development bundle at `build.noindex/AgenticMouse.app`. It does **not** install or launch it. Follow the signing steps in the setup guide before a real installation; launching the GUI app starts input handling and registers its login supervisor.

For real hardware, follow the [setup guide](docs/SETUP.md): configure the neutral button transports, provide the iCUE SDK for Corsair lighting, review the generated Karabiner runtime rules, and grant the required macOS permissions. This is a personal setup to commission, not a universal plug-and-play installer.

<details>
<summary>Read-only diagnostics</summary>

```sh
swift run --scratch-path .build.noindex agentic-mouse-doctor config
swift run --scratch-path .build.noindex agentic-mouse-doctor mapping
swift run --scratch-path .build.noindex agentic-mouse-doctor icue
swift run --scratch-path .build.noindex agentic-mouse-doctor razer
make simulate
```

These commands inspect or simulate. They do not rewrite iCUE profiles or system settings. The doctor's separate lighting tests require explicit flags.

</details>

## Update the website

```sh
make test-site
python3 -m http.server 8841 --directory .build.noindex/site
```

Open [localhost:8841](http://localhost:8841/). The build runs the native mode coordinator with inert outputs and writes a fresh website to `.build.noindex/site`.

Every push to `main` automatically rebuilds, tests, and publishes the website through [GitHub Actions](.github/workflows/showcase.yml). Pull requests build and test without publishing. Change the app definitions, push the change, and the public map follows; there is no second website button table to update.

The site reflects the source that was pushed. Local changes and private machine settings are not uploaded automatically. See [website maintenance](docs/SHOWCASE.md) for the generation boundary and visual QA checklist.

## How it fits together

| Layer | Owner |
|---|---|
| Corsair DPI, profiles, and neutral transports | iCUE |
| Razer hardware transports | Naga onboard profile |
| Exact-device input routing | Karabiner-Elements |
| Modes, HUDs, action definitions, and temporary lighting | Agentic Mouse |

Agentic Mouse does not edit vendor profile databases. Its runtime modes restore the normal mapping on exit, and session-lock handling cancels pending actions. Configuration and private device details stay outside Git.

## Go deeper

- [Setup](docs/SETUP.md) — build requirements, SDK, hardware, and permissions.
- [Set up with your agent](docs/AGENT-SETUP.md) — adapt the project to your own Mac and apps.
- [Contribute](CONTRIBUTING.md) · [Release readiness](docs/RELEASE.md) — checks, supported scope and remaining release gates.
- [Architecture](docs/ARCHITECTURE.md) — native components and responsibilities.
- [Karabiner](Karabiner/README.md) — semantic actions and exact-device adapters.
- [Limitations](docs/LIMITATIONS.md) · [Live proof](docs/LIVE-PROOF.md) — what is verified and what still needs physical acceptance.
- [Recovery](docs/RECOVERY.md) — return to normal if something goes wrong.

## Follow along

[**Follow me on LinkedIn →**](https://www.linkedin.com/in/ethansk/) for more tips on the agentic future — the tools, skills and setup I use. [See recent posts](https://www.linkedin.com/in/ethansk/recent-activity/all/).

Source-available under [Ethan Source-Available No-Sale Terms 1.1](LICENSE). The covered software can be used and modified internally and shared without charge under the terms. Selling the covered software, charging for access to it, or including it in a paid bundle requires Ethan’s written commercial licence. Earlier grants and third-party rights remain in force. See [licensing scope](LICENSING.md).

### App icon

The header, favicon and packaged macOS icon share the twelve-button grid, smooth mouse-shell curves and scroll-wheel detail. The editable source is `docs/agentic-mouse-mark.svg`; run `bash Scripts/generate-app-icon.sh` on macOS with Node.js, npm and ImageMagick to regenerate the PNG and ICNS in `Resources`. The script fetches its pinned SVG renderer in a temporary directory and leaves the final corner mask to macOS. Normal app builds use the committed ICNS. Ethan’s setup syncs this same SVG from the published mouse project.
