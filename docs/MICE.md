# Scimitar mapping and ownership

Agentic Mouse adds optional runtime features without becoming a second device
profile editor. Keep each capability with the layer that can actually own it.

## Corsair Scimitar Elite Wireless SE

Use iCUE for hardware settings, lighting, profiles and the neutral source
transport on each side cell. Karabiner owns the exact-device semantic actions;
the Agentic Mouse app separately owns the accepted runtime modes, legends and
temporary lighting, but it does not write iCUE settings.

| Control | Assignment |
|---|---|
| Wheel press | Default middle-click source → exact-device Karabiner Play / Pause |
| Top DPI button | iCUE F19 neutral transport → Karabiner sends press and release directly to Agent Flow; all DPI stages remain 2,750 |
| Button 3 | Screenshot outside modes; rapid double-press pastes its last saved result; mode-specific action inside modes |
| Button 1 | Hold + wheel for at most one macOS Space; first sign wins until release |
| Button 2 | Open the current frontmost app mode |
| Button 4 | Hold + wheel for Copy / Paste; VS Code uses it for Stage + Previous while button 5 is held or for one second after release |
| Button 5 | Forward; VS Code overrides it to Previous Change through F17 and arms button 4's Stage + Previous gesture |
| Button 7 | Enter |
| Button 8 | Back; VS Code overrides it to Next Change through F13 |
| Button 6 | Click for instant YouTube −5 sec on release; hold, release, then hold + wheel for Volume; press with the wheel for Play/Pause; hold for 2× and click the wheel once at 2× to lock, then hold and release to unlock; hold + wheel for up +5 sec, down −5 sec |
| Button 9 | Open Keys mode |
| Button 10 | Tap to toggle this mouse's Default legend; hold as Command with another control; universal Exit inside modes |
| Button 11 | Tap to switch apps. Hold and scroll to choose an app, then release. Press 11 and the same mouse’s wheel together in either order for this app’s next window. |
| Button 12 | Open Utility immediately |
| Every DPI stage | 2,750 DPI |

Ethan physically accepted the Corsair wheel's Karabiner-owned Play/Pause
behavior on 9 August 2026 after **Modify events** was enabled for its exact
physical pointing interface. The equivalent Razer wheel remains separately
unaccepted until that mouse is reconnected and tested.

Button 6 rewinds the selected YouTube target by five seconds immediately on each ordinary short release, without focusing Chrome. Hold it for at least 350 ms without using the wheel, release, then hold it again and scroll for video volume: wheel up is louder and down is quieter, in five-percentage-point steps through Agent Flow Bridge. Start that second hold within your Mac's double-click interval after releasing the first. For 2× speed, hold Corsair 6 or Razer 4 for 350 ms. Release to return to your previous speed, however long you held it. To **lock 2×**, wait until the video speeds up, then click the wheel on the same mouse while still holding the YouTube button. You can now let go. To unlock, hold either YouTube button again for at least 350 ms and release without clicking the wheel. Short clicks still rewind without unlocking. A quick second hold only arms volume invisibly; the first scroll switches to volume, restores your previous speed and shows the volume feedback. A longer gap keeps the ordinary five-second scrub wheel behavior. An unused short second release still rewinds; there is no forward-click action. A wheel-used or long release adds no seek. Any unused long hold can arm its next quick follow-up, so repeated 2× → release → 2× keeps working. Volume feedback appears at the top-left inside the video, below the existing speed controls, and shows only the player’s confirmed level. Mouse requests use five-percentage-point steps with a 40 ms duplicate filter, so faster scrolling is more responsive; the first step and direction reversal stay immediate. Paused videos stay paused. Failed or missing player confirmations are reported without replaying a step. Ordinary repeated short clicks never become volume and never wait. Press the YouTube button and the same mouse’s wheel together, before 2× starts, for Play/Pause. Release adds no rewind. Wheel click on its own keeps macOS Play/Pause. The wand keeps its separate ordinary rewind. The first scroll ends any 2× lock and restores your previous speed. Each turn jumps five seconds forward or back. Stop scrolling and keep holding the button for 350 ms to resume 2×. Release to return to your previous speed. To lock again, click the wheel after 2× resumes. Holding button 5 or scrolling an armed follow-up inhibits speed so volume keeps priority. Merely pressing the follow-up does not change speed or show volume. A used hold cannot arm the follow-up gesture. Button 2 opens the current
frontmost app's mode, and button 9 opens shared Keys mode.
Inside Keys, cell 3 sends Undo, cell 6 enters Keypad, and holding cell 9 maps the first wheel ratchet to Next/Previous Track; release and hold it again for another track change.
Normal behavior
stays normal unless a mode is deliberately entered or the two approved VS Code
overrides apply to physical cells 5 and 8.

In Utilities, hold Corsair 8 / Razer 8 and turn the wheel for Spotify volume.
Scroll up for louder and down for quieter. The Volume card in Spotify mode
uses the same directions.
For App Exposé, enter Extra Utilities, hold Corsair 1 / Razer 3 and scroll up.
The overview opens once per hold.

In Codex mode, release Corsair 9 or Razer 7 to close a tab. Two quick clicks close two tabs. To reopen the last closed tab, hold that button and click the wheel once. This leaves the current tab open and does not toggle playback.

Inside Chrome mode, click cell 3 (Corsair 3 / Razer 1) to close the current tab immediately. A second click within 340 ms reopens it instead of closing another tab. Button 11 on either mouse is **Reopen last tab** (⌘⇧T).

Inside Chrome mode, cell 8 opens a website submenu for YouTube, X, Facebook, Ethan's GitHub, LinkedIn, Gemini, and Grok; the chosen site opens directly beside the active Chrome tab.

**Switch App (button 11).** Tap 11 to switch apps as soon as you let go. Hold
it for a fifth of a second to open the macOS app chooser, scroll to select an
app and release to confirm. A wheel click alone still plays or pauses on release.

Press 11 and click the same mouse’s wheel for the next window of this app.
Either button can go down first and a quick overlap works the same as a long
hold. If the app chooser is open, the click closes it and you stay in the
current app. Keep one button down and click the other again to keep cycling.
Release both to reset.

The two presses must overlap. A tap never waits to see whether a wheel click
follows, so two separate taps still do two things. If 11 is held on both mice,
a wheel click does nothing. App Exposé remains in Extra Utilities.

In VS Code only, physical cell 5 owns Previous and physical cell 8 owns Next,
both in Default and the entered VS Code page. Agentic Mouse starts modern Eyes
immediately on button-down, without a timer. Scroll while held to review and mark
files. Releasing an untouched hold moves one change in its original direction, even
if held longer; no timer or duration cutoff is used. Once wheel, Play, selection or
another held action is observed, release keeps the existing marked-set staging
without an extra navigation step. An untouched release never stages or undoes.
Current atomic Eyes, explicit Undo/cancel and `release-click-navigation-v1` proof
is required from every actual Better Git host. Missing, old or ambiguous proof
keeps immediate review unavailable rather than falling back to legacy file staging.

Controls → VS Code offers Legacy tap/hold delay, off by default.
Opting in restores the short-tap/200 ms hold distinction using the existing native
classifier. It captures the policy and modern/legacy begin variant on down;
unrelated typing does not cancel its timer. There is no second input listener or
Karabiner readiness timer. Karabiner still supplies exact-device press/release and
explicit adjacent cancel edges, with the existing session/focus gates. While
same-source cell 5 is held, cell 4 cancels instead of Copy / Paste; while cell 8 is
held, cell 7 cancels instead of Enter. A deliberate adjacent chord within 200 ms cancels and performs the latest exact staging Undo; after that it cancels only the pending review. This check runs only on the second button press and adds no default timer. Quick Undo uses one source-tagged, capability-gated receiver action, never a second bare F16. Both paths consume the later release.
Physical cell 6 remains YouTube Scrub + Wheel. Inside the VS Code child page, cell 9 sends
F18 Stage + Next on a single press or F16 exact Undo on a rapid double. Hold
cell 6 and ratchet down for cursor-history Back or up for Forward; delivery uses
the current VS Code keybindings without changing them. Cells 5 and 8 retain
the exact same native navigation lifecycle, including immediate Eyes and the adjacent cancel/toggle buttons. Cell 1 opens Find with Command-F, cell 3 closes
the current editor tab with Command-W, cell 7 opens the Command Palette with
Command-Shift-P, and cell 11 sends native Option-F12 for inline Peek Definition.
The companion's source-preserving private chord is implemented but remains behind
`VSCodeModeFeatureFlags.peekSourcePreservation` until its separate activation.
The child does not duplicate the
Default Back/Forward pair. Matching base
exclusions preserve Forward and Back everywhere else, while Copy / Paste remains available whenever its Stage + Previous window is inactive; every
untouched control continues to inherit the exact-device base.

The captured-origin routes use Control-Option-Command with F13/F17 navigation
and F18/F19 late staging for Corsair, plus Shift for Razer. Better Git remembers
the source file before moving and stages it directly. If navigation already
opened another file, it leaves that destination selected; otherwise it retains
normal Stage + Next/Previous. Held chords keep ordinary F18/F19 and never arm
another late stage on release. Load the matching Better Git release before
installing these generated rules; old Better Git versions do not handle them.

Agentic Mouse and Karabiner emit only the neutral F16 transport. Better Git
v1.2.53+ resolves it against the latest exact observed Git-index transition, so
the same Undo works after staging through Better Git, VS Code's keyboard or
Source Control UI, another mouse binding, or `git add`. Better Git requires the
saved `HEAD` and after-index tree to match before restoring the before-index
tree; the working tree is never changed.

Physical cell 3 starts or cancels the native selected-area Screenshot interaction,
remembers its exact saved path without changing the clipboard, and rapid-double-pastes
that saved image through a short restoring pasteboard lease:
Corsair printed 3 and mirrored Razer printed 1. A plain click without a drag
cancels the crosshair; a real dragged selection keeps the existing bounded wait
for its saved file. Runtime pages own it only while active: Spaces in Utility,
DEF in Keypad, or Spare when
the current app page has no assignment. Tap shared physical cell 10
(Corsair printed 10 / Razer printed 12) to toggle the Default legend outside modes,
or hold it as Command with another control. The same cell exits an active mode.
Canonical physical cell 11 owns Switch App outside
modes. Cell 12 (Corsair printed 12 / Razer printed 10) opens Utility immediately.

### Proposed only — Musixmatch Pro continuous playback is not implemented

Musixmatch Pro 3.9.0 uses `Tab` for whole-song Play/Pause; `Enter` previews only
the current line and therefore stops at its boundary. On the currently inspected
Mac, Musixmatch Pro is an ordinary tab in Google Chrome rather than a dedicated
macOS app. iCUE must not link a `Tab` assignment to Google Chrome, because that
would affect unrelated Chrome pages.

The preferred route is a tiny local Chrome extension whose only page match is
`https://pro.musixmatch.com/*`. A genuinely free Corsair button will emit a
unique transport key or chord that is first proven in Karabiner-EventViewer.
The extension will accept only that trusted press and directly activate the
real whole-song Play/Pause control on Musixmatch Pro; it will not synthesize
`Tab` and it will not run on unrelated Chrome pages.

Any currently unassigned button is only a proposal. Although a control may look unassigned
in the inspected iCUE view, it is not considered free until every relevant
profile and its real EventViewer output have been checked. No Musixmatch mouse
assignment is live until the free button, transport, exact semantic control,
across-line playback, and unrelated-tab no-op have all been physically proven.
A dedicated Chrome web app remains the fallback only if the extension cannot
prove this exact-origin, fail-closed behaviour. See
[the Musixmatch extension plan](MUSIXMATCH-EXTENSION.md).

## Shared semantic source

The named action definitions now live under [`Karabiner/actions`](../Karabiner/actions),
one commented file per behavior. The generator combines them with the separate
physical adapter file because Karabiner cannot import action fragments. The
approved Corsair adapter maps side 1–9 to `keypad_1`–`keypad_9`, side 10 to
`keypad_0`, side 11 to `keypad_hyphen`, and side 12 to `keypad_plus`, all scoped
to the exact iCUE VirtualHIDKeyboard identity. The generated Razer adapter uses
the onboard main-row `1–9`, `0`, `hyphen`, and `equal_sign` transports from
exact device `1532:008d`, with meanings matched by physical cell rather than
printed number. Generated source is never installed automatically. The Corsair
adapter is live after raw EventViewer proof but still needs full semantic
acceptance. The Razer adapter is also live after the exact device was present
and the returned mouse physically produced F21/F22 plus its ordered main-row
side-grid namespace; its global semantics still need acceptance.
The upper Razer top button (`F21`) does nothing on press, hold or release;
Karabiner consumes it with `vk_none` so Ethan can rest his finger on it.
Only the lower top button (`F22`) sends press and release directly to Agent Flow. Deliberate
VoiceInk double and triple gestures remain available through that lower button.

## Ownership rule

1. **iCUE owns the Scimitar hardware layer:** DPI, software profiles, device
   memory, supported lighting and neutral source transports.
2. **The Naga onboard profile owns its hardware transports.**
3. **Karabiner owns enabled exact-device semantic mappings.** It cannot
   configure either sensor, firmware profile or lighting layer.
4. **Agentic Mouse owns the semantic source/build tree and its accepted runtime
   features:** currently Modes, Keypad, App-specific Codex controls, reference
   legends and temporary runtime lighting. It never
   silently installs the generated Karabiner output or writes a vendor profile.

Before changing the Scimitar, inspect the saved iCUE assignment and any
downstream rule separately. Verify the physical button and state plainly which
layer owns the behavior.

In Keys mode, physical cell 2 (Corsair 2 / Razer 2) sends one non-repeating Command-W to close the focused app's current tab, document, or window. Keys remains active.


### Continuous Eyes review while holding a side button

In VS Code, hold Previous (printed 5 on either mouse) or Next (printed 8), turn the wheel once in the existing Eyes preview direction, then click that same mouse's wheel to start moving through changes automatically. Releasing the held side button stops Play and keeps the existing release staging and Undo behavior. A new hold needs its own scroll. With Better Git's `continuous-eyes-review-click-v2` capability, every fresh wheel click uses the latest direction: it updates an already-running loop in place or starts again after the destination stopped. It never toggles Play off. Mixed or older hosts keep the original one-start behavior. Outside a ready review hold, the wheel keeps its existing macOS Play/Pause, Switch App and YouTube chord meanings.

There is no countdown from the scroll to the wheel click while that same side button remains held in Eyes. Direction updates precede navigation coalescing, so an in-flight navigation request cannot hide the newest reversal. A routine verification retains unchanged, kernel-watched host proof; actual process, receipt-directory or session changes revoke it before requalification. Dispatch still requires verified hosts. Releasing, cancelling or losing the held context clears direction.

Better Git owns the same Eyes navigation step and pacing used by Option plus the navigation key. Agentic Mouse sends only the source-owned start/renew/stop lease; it does not run another navigation loop. Play requires every running Better Git host to advertise `continuous-eyes-review-v1`, alongside its ordinary atomic Eyes capability. An older supported host retains ordinary navigation while the new Play action remains inactive. Focus/hold/mode/session loss stops ownership, and the extension's 750 ms lease bounds disconnect cleanup. Physical-input acceptance remains separate from source, fixture and installation checks.
