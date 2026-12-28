## 2026-12-27 — A foreground change should not discard a proven desktop

A running bare AppKit tool can have no bundle identifier. A verified active
regular or accessory tool may leave the current mouse lease alone. It cannot establish one.
Missing identity alone still fails closed. Keep the recording-input check
reachability-only. Once a down reaches Agent Flow, its recorder knows the reason
for refusing it. A cleared Karabiner lease consumes both actions upstream.

A background-only AppKit fixture reported no identifier. Its bundle and
executable URLs compared unequal even though both pointed at the same file.
Compare standardized file URLs. Verify the real metadata separately from
the active-session guard. An accessory app can own the foreground without a
Dock icon. Keep the test fixture itself inactive.

## 2026-12-24 — Claude Desktop effort is a keyboard menu

In Claude Desktop 20.1351.0 on the Code tab, Shift-Up and Shift-Down left
High unchanged. Command-Shift-E opened the current selection. Down moved
the highlight from High to Extra and Space committed it. Reopening showed
Extra. The list wraps through a separate Ultracode toggle at both ends.
The physical wheel therefore moves the highlight and release never confirms.
Keep the character-aware opener for Dvorak, the original foreground PID,
and a separate explicit selection. No element lookup is needed to scroll.

## 2026-12-22 — The website and app now share the mouse outline

The earlier grid-only app icon has been retired. Edit `docs/agentic-mouse-mark.svg`
and run `Scripts/generate-app-icon.sh` to derive the native PNG and ICNS.
The small menu bar template still uses the four-column physical grid.
Check the installed ICNS separately from the running menu bar item.

## 2026-12-22 — Test hand changes while the 3D animation is paused

A switch during the dictation example could leave a Corsair under a Razer
caption even though both meshes passed their individual button tests.
Draw the new hand and update its picking matrices together before enabling
clicks. Resizing the canvas also clears its pixels. Test a hand switch
after a resize, a mode change and the speech button, then click the printed
number on the model and compare it with the legend and the result.

## 2026-12-19 — Keep the menu bar name out of hover help

The floating “Agentic Mouse” label was an AppKit `AXHelpTag` belonging
to the running app. It stayed visible away from the menu bar after the
pointer moved. The status button registered the name as a tooltip while
idle and the exit instructions while a mode was active. Keep the icon
name accessible and use accessibility help for the mode instructions.
Check the button after a mode change and again after returning to idle.
The observation didn't establish what caused macOS to leave the tag up.

## 2026-12-19 — Check the Zoom action after translating Wand motion

The 25 August wheel reversal and 13 December Wand reversal changed
different parts of the same route. Both end in the Utility Zoom action.
Build 475 briefly reversed the wheel. Ethan then asked to restore the
previous direction because pulling the wheel towards him brings the
content closer. On his setup a pull gives a positive Quartz delta.
Resolve a Wand tilt by its intended Zoom action through the wheel table.
Check the shortcut on each mouse and the final magnification action on
the Wand. An internal direction alone can pass
while a tilt does the opposite of what the user wanted.

## 2026-12-19 — Separate a seek burst from a completed click

The wheel-use flag stays set until release so a scrub cannot rewind again.
Use the current wheel route to restart temporary 2× after the last seek.
Even filtered duplicates count as movement. Volume, ambiguous input and
Play/Pause still consume the hold. Reapplying the wheel-use flag as a speed
cancel at release also cancels a new wheel-click lock after resuming.

## 2026-12-18 — Classify the YouTube wheel click when it arrived

The wheel click and the hold timer can wait on the main thread. Compare
the receiver timestamp with the start of the accepted speed request.
Elapsed time alone can mistake a delayed Play/Pause click for a lock.
Sampling after the HUD draws can make the opposite mistake. The two
queue-delay cases in YouTubeScrubHoldControllerTests cover both orders.
Keep the original speed request alive to preserve the player's previous rate.

## 2026-12-18 — Check npm's path when VS Code packaging reports a missing file

The packaging tool uses npm's list of absolute paths. On Node 24 with
npm 11.19.1, a scratch directory name containing a UUID was masked in
that output. The resulting path did not exist, so the tool reported a
missing extension.js even though the file was present. Using the same
Node 22 line as the release workflow returned the real path and included
extension.js in the package listing without changing the ignore list.

## 2026-12-12 — Check the Stay listener before changing a layout

A posted shortcut can succeed with Stay closed. Check the running process,
Restore availability and actual saved frames before attributing a failure
to display IDs. A separate macOS login item can leave Stay’s own checkbox
off. Prefer its Start Stay at login setting and verify one registration.

Only an explicit Organize Windows request may open Stay in the background.
Launch Services can reply before Stay serves its menu. A transient AppKit
process observer crashed during teardown in build 451. Build 452 waits for
the same process and its menu within one deadline, without activating Stay
or requiring Restore to be enabled before display recovery. Keep callbacks
free of restore actions. See StayLayoutRecoveryController and its tests.

Both installed mouse command paths restored a displaced window exactly once
with Stay closed and already running. The normal restore briefly brought
Agentic Mouse forward in both cases. A launch alone kept the original focus.
Stop live checks as soon as the user confirms success. Use recorded evidence
and isolated tests for further verification. — GPT-6.3 Astra

## 2026-12-11 — Quit and Launch at login have different lifetimes

A Dock Quit removed the signed helper before shutdown. After reboot only a
manual launch reinstalled it. Keep the signed helper for running-session
recovery and use the native main-app login registration only across intentional
stops. Register and verify the next login before asynchronous helper removal,
then check it again before exiting. On the next launch, wait for the helper
to be enabled before removing the temporary login registration. Test explicit
opt-out and macOS approval separately from deliberate Quit and crash recovery.

## 2026-12-06 — Background mouse support does not keep a Dock slot

Ethan wants ordinary Agentic Mouse use in the menu bar. Keep native regular
startup long enough to preserve foreground Finder-launch intent, then make
background starts and supervisor recovery accessory. The existing Controls
window owns the temporary regular policy: explicit open restores it and close
returns to accessory without quitting the runtime. Hide closes only Controls
and unhides the nonactivating legends. Do not add an activation callback that
opens Settings on every focus change or change Dock preferences/bookmarks.

## 2026-12-05 — Public setup pages share the packaged guides

Render the website's setup, agent and reproduction pages from the canonical
Markdown at build time; do not keep a second editable guide or export a live
profile. Copy complete runtime rules, example defaults and bindings verbatim
with source revision/checksums. A current selected profile can contain unrelated
rules, so reproducibility means a reviewed merge of the shipped block rather
than replacing a user's whole profile. `make site` installs the locked `Site/`
renderer so both Pages and the native full gate can build these derived pages.

## 2026-12-04 — Navigation text must look coloured at HUD size

Non-black/non-white RGB assertions alone do not establish visibly coloured
labels. The first navy/ice-blue palette passed contrast checks but looked
black/white in the installed small HUD. Keep strong violet/lemon chroma for
the real Keyboard and Utility fills, and inspect the installed native HUD at
its saved scale. Exported previews and version readback are separate evidence.

## 2026-12-02 — Setup references and reviewed agent requests

Package the human guide, agent guide and reproduction prompt directly from
their owning documents. Generate button maps with the native exporter and the
candidate's Info.plist, so the installed guide and version describe that build.
Keep long expanded pages inside a bounded scrolling area; test the actual
installed window, including navigation and footer, after adding a new row.
Ask Agent prepares editable text and resolves installed apps with NSWorkspace;
opening an app never implies permission to paste, send or execute the request.
Keep a copyable request available when no supported agent app is installed.
Present newly prepared sheet data with sheet(item:); a separate Boolean and
optional value produced an empty editor on the installed first opening, even
though reopening showed the correct request. Verify the first presentation.

## 2026-12-02 — Mode identity and bright destination labels

Mode identity belongs to the shared ModePickerCoordinator accents. HUD
navigation fills, active perimeters, lighting, control plates and the website
export compose those values; connection warnings remain a separate status colour.
Full-strength destination tiles need contrast chosen from linear sRGB. Keep the
ordinary action-card white-label treatment separate, and pass the chosen text
polarity into the wand's existing halo. Artwork cards keep white text because
their darkened icon, rather than the tint, is the actual background.
Render actual coordinator snapshots:
relabelling a Default snapshot does not establish an active mode's perimeter.

## 2026-12-02 — Guided setup checks the working transport

Karabiner 17's bounded `--show-settings-window-guidance` response owns current
service, access, driver connection and virtual-keyboard readiness. Old state
JSON files can survive migration for months. Missing readiness keys mean
unverified, never ready. A working new driver takes precedence over an obsolete
registration awaiting reboot cleanup. Keep Corsair's separate virtual keyboard
check independent from SDK lighting connectivity and driver approval.

Setup composes the packaged canonical runtime rules into one explicitly chosen
profile. Preserve unrelated rules and unknown fields, refuse changed input or
symlink targets, and back up the exact original bytes before the atomic write.
A real button test requires both the matching fresh source event and the native
HUD's visible state; a coordinator flag alone is insufficient. Fixture coverage
lives in `KarabinerSetupTests` and `AgenticMouseControlStateTests`.

Native launchd login helpers may expose their service label as argv0. Identify
the registered helper PID and verify its real executable path; full-path pgrep
is not proof that such a helper is absent. Keep deliberate Quit/disarm and
unexpected-exit recovery as separate checks.

The wand footer contrast test can acquire HDR/PQ output through actual app icon
content on a newer macOS display. Numeric PQ values cannot be compared with SDR
contrast limits. Render into an explicit 8-bit sRGB context for that SDR test;
keep the original thresholds and the app's native rendering unchanged.

## 2026-11-19 — Fast scrolling while holding Stage

Only a physical wheel detent carries its event timestamp into Better Git. LaunchServices can complete long before the editor finishes showing the next change. Keep at most one wheel send outstanding per mouse and hold, then let the extension decide when it can accept another. Adjacent Next/Previous buttons keep their individual commands. In the Mini's identical 24-detent burst, the old extension staged 24 files and finished in 631 ms. The updated extension staged one and finished in 119 ms. One Undo restored the original index.

## 2026-11-14 — Reuse the Default VS Code review actions inside its mode

Ethan required Razer 8 and 5 in VS Code mode to use the exact same actions as the top-level Back/Forward controls while VS Code is frontmost. Read the app override before choosing a direction: those physical cells are Next Change (8) and Previous Change (5) in VS Code, on both mice. Their general mouse-history fallback applies outside that override.

The entered page previously duplicated the hold lifecycle in Swift, omitting the current native Eyes bootstrap and retaining a different preview-toggle policy. Compose `binding_templates` and `vscode_hold_templates` for the entered page instead. Only page admission and HUD feedback vary. Reuse the adjacent cancel/toggle templates too, because they own the same source hold. Native HUD feedback must never dispatch the action again. The wand retains its separate classifier. A distinct manual VS Code selection value keeps these routes out of other manually chosen app pages. Preserve the matching cell-12 interrupt route when adding that selection value. Recheck page, foreground app and unlocked-session conditions on deferred outputs.

The patch passed 141 focused Swift checks, 37 generator tests, 1,776 native route-audit cases and Karabiner lint. The parity regression fails in 48 cases on the prior generated mode, and passes for both sources, both navigation directions, the adjacent controls, automatic/manual mode and legacy/modern Eyes admission. Existing Default documents and every other runtime rule remain JSON-equivalent. No physical mouse acceptance or installed completion is implied by these source checks. The uninstalled general mouse-history interpretation was discarded before this patch. Canonical integration and the single signed install are coordinated with Agentic Mouse to preserve Peek Definition and pending YouTube work.

# Learnings

## Wheel monitor destruction and owner callbacks (2026-11-30)

`AppDelegate.teardown()` explicitly stops the wheel monitor and later assigns
`wheelChordMonitor = nil`. Its old destructor called `stop()` again, and
`clearAll()` invoked owner callbacks even after the first stop cleared every
control. The callback read `AppDelegate.wheelChordMonitor` through
`activeWheelControl(for:)` while that property was being modified, causing
Swift's exclusivity runtime to abort. Both observed failures followed explicit
Quit during updates. The failing monitor source was shared by builds 403–405.

Keep owner-facing state cancellation in explicit `stop()` while ownership is
stable. Final destruction now only invalidates the native event tap and removes
its run-loop source, with no callback into the owner. The native resource cleanup
is shared with explicit stop, which retains its previous before-clear ordering.
Three actual-monitor lifecycle tests cover the owner's stop-and-release access,
callback-free destruction, and preserved all-source/volume reset. They create no
event tap or real input. The focused lifecycle, wheel and YouTube suites passed
36 tests. Production installation and real Quit verification are recorded
separately from these source checks.

For replaced app bundles, identify a crashed binary with its loaded Mach-O UUID
and exact rollback executable. Crash-report bundle version fields can describe
the replacement already at the same path, rather than the process that crashed.

## Utility wheel-free release (2026-11-22)

A Utility cell can be a held wheel control on the physical mice and a direct
action on the wand. Resolve the source before looking up the control, both
when routing the press and when drawing its legend. The coordinator's active
page and control are still available during the wheel monitor's explicit release
callback. Use that callback's wheel-input record to run the tap. Mode teardown
must only clear the hold. The two-source regression lives in
`ModePickerTests.testUtilityButtonsAndExtraUtilitiesWheelKeepTheirPageAndDispatchOnce`.

## Cycle Speed acceptance and marker attribution (2026-11-15)

Ethan explicitly confirmed “It works. I never said it didn't” for Cycle Speed.
The cross introduced in 96fd987 was the agent's interpretation of a transient
miss, not a user declaration that the control remained broken. Clear that marker
and its pending acceptance item; keep the working speed behavior. A request to
investigate a temporary miss must not become an indefinite reported-failure
status attributed to Ethan, especially after an explicit success statement.


## 2026-11-14 — A failed first Codex focus must not reserve an empty burst

The mouse acquires one composer per five-second burst, then protects that exact
target. Previously a failed initial lookup or focus left `target` nil, but every
retry extended the burst timer and skipped acquisition. Retrying quickly could
therefore keep failing indefinitely. A burst without an acquired target must
begin acquisition again. Once a target exists, retain the existing inactivity
rule and refuse to reclaim focus from a different chat during the hold.

The installed Mouse and Model Bar used byte-identical native-key senders. A
non-posting probe resolved live Ctrl-Shift-S to key 41 with Control/Shift flags
and constructed one non-repeating down/up pair. The bar's two logged requests
finished in 23–43 ms; its speed reading was briefly unavailable for 539 ms. These
records do not identify the exact failed physical mouse request. Route bounded
native request metadata through `LogRedaction` and the shared `DiagnosticLog` so
future cancellation, expiry and focus failures are distinguishable without
recording drafts, selections, credentials or keyboard text.

Keep the unactivated Peek repair gated off while shipping an independent mouse
fix. Companion source and its private chord remain present, but ordinary native
Option-F12 must keep working until the companion activation is completed.

## 2026-11-14 — Restore source scroll before replacing an offscreen Peek

Ethan reported that a second Peek jumps after scrolling the unchanged source
while an old Peek remains open. An isolated VS Code 1.145 host reproduced the
native zone-removal jump, including without Agentic Mouse. Closing the old panel
alone still jumps. Capture the exact source editor and its logical top, close
`closeReferenceSearch`, restore that top, then invoke the native Peek command.
Do not restore after the language lookup: that can undo newer user movement.
Do not send blind Escape or Shift-Escape; those keys have unrelated bindings.

Use the native diff-side context supplied with the private mouse chord. Both
diff sides can have undefined `viewColumn`, and `activeTextEditor` can report
the modified side while native Peek targets the original. A same-URI ambiguity
keeps native behavior rather than restoring a guessed editor. Read configuration
with both URI and language ID, and account for sticky scroll being disabled when
the diff hides unchanged regions. Preserve selections, document version, current
tab and window focus, and supersede old requests on every mouse Peek, including
the first invocation. Ordinary keyboard Option-F12 remains native.

The packaged companion reproduced the original-side transition from source line
5 to line 70 with the top line staying at 60, the same diff tab and selection,
and the correct definition at line 80. The first native Peek was unchanged.
Companion 0.1.2 must be activated before the paired native update. An already
active companion needs extension restart; do not terminate a live debugger to
activate it without Ethan's current permission for that debugger.

## 2026-12-27 — One Codex action per physical position

A mouse-specific lookup after the printed number was already translated split cell 7. The native and simulator tests required the mismatch. Keep the lookup independent of the source. Resolve the action from the physical position and use the same legend for both mice. Leave the separate Claude app, Wand and side-chat command alone. The [shared-controls check](Tests/ShowcaseTests/shared-controls.mjs) compares every exported mode and Default overlay. Run it on the installed SetupMap.json too. The old build fails on Codex cell 7. The actual routing audit also checks the first matching shortcut under automatic and manual entry.

## 2026-11-14 — Open Claude Session from Razer 9 in Codex mode

**Superseded interpretation — 2026-12-02:** The Razer-only scope described below was an implementation error, not an approved difference between mice. Ethan named the button on the mouse he happened to be looking at. The shared physical-cell rule already required the corresponding action on both mice. The handoff added a Razer-only restriction, and the implementation and its test preserved that mistake. Treat that override and the test requiring Corsair to retain Enter as existing defects; do not use this historical note to override AGENTS.md. The notes below describe the old implementation, not the desired mapping. See the shared cell correction above for the subsequent code change.

Ethan selected the standalone Claude Session plugin tab for Razer 9. The action is separate from Codex's built-in side chat and the Claude model bridge. Resolve the source-specific action through `CodexModeAction.action(for:source:)`, and compose the same Razer override into the active HUD snapshot. The other source legends retain their existing Enter action.

The public simulator must compose that same source-aware legend for its action feedback. Reading only `target.definition.legend` made Razer 9 display Claude session but simulate Enter; the two-source showcase regression checks both the card and its effect.

Automatic app entry previously assigned its target after `activate` drew the first HUD. Pass that target and follow-frontmost state into activation so the initial source-specific legend and entry callbacks use the correct identity. The automatic/manual journey and outline tests reproduced the missing initial Razer override.

The running Codex bundle on this Mac is `/Applications/ChatGPT.app`, version 26.1106.51428, with bundle ID `com.openai.codex`. `/Applications/Codex.app` is an older installed build. Inspect the running bundle when verifying command labels. In build 26605, New tab is a native menu command, More tools… is the picker button, Plugins and MCPs is a section heading, and Open Claude session is a plugin menu item. The opener watches Accessibility notifications and presses each menu control once. Runtime placement and the physical shortcut remain live acceptance checks.

## 2026-11-14 — Peek at definitions inline from VS Code mode

Button 11 on both mice sends VS Code's native Option-F12 (`editor.action.peekDefinition`). Ethan asked to replace “Go to Definition” with Peek Definition so he can see the definition in the current editor. Keep the process-targeted shortcut and shared VS Code mode definition.

## 2026-11-13 — Pin/Unpin takes one mouse press in Claude and Codex

Ethan confirmed Claude Pin already worked when he held side button 2 and clicked Pin. He asked to remove that prerequisite from both modes because the existing notifications are enough. Dispatch once per press on Corsair 1 or Razer 3 in the active app mode. Keep button 2 as a mode entry or exit, and keep the existing shortcut senders. The wand retains its separate gestures.

## 2026-11-11 — Focus Codex once per burst of mouse adjustments

**Superseded — 2026-12-10:** Ethan now requests configured Codex keys directly, without composer discovery, activation or state readback. The parser and private balanced transport remain; background/non-composer-focus Speed and Reasoning effects are unverified. See the current app-modes contract. This note preserves the earlier requirement as history.

**Trigger:** Ethan wants Speed and Reasoning Effort to work when Codex is in the background, and does not want to refocus the input on every ratchet.

**Fix:** On the first adjustment or after five seconds without another step, bind to the intended window and composer, activate and verify keyboard focus, and preserve the draft selection. On later steps, recheck that exact focus without trying to reclaim it. Admit reasoning steps before release through the same native request controller as Speed. Keep verification off the shortcut's wait path.

**Guard:** Confirm a changed effort from the intended composer's model button. Codex's default speed is only a saved-tier observation, so show that exact scope and never infer a chat-only change from the key or the absence of a Fast icon. Keep PID-targeted Voice, chat navigation and other existing action routes independent.

## 2026-11-11 — Send Claude’s character-matched shortcuts to its process

**Trigger:** The installed raw key-code Pin and Effort routes failed on Dvorak–QWERTY Command. Claude’s Code renderer matches these shortcuts by character.

**Fix:** Send a complete keyboard lifecycle to Claude’s PID and attach the intended character to each action-key event. Use it for Pin/Unpin, Choose effort, and Dictation. Keep Fast mode, pane commands, and chat navigation on their existing routes. Claude’s mic-mute cell is spare because its Code composer uses dictation; Codex’s live Voice mic action is separate.

**Verification:** The production executor opened Claude’s Effort submenu and started native dictation in a disposable detached session. The main-window test moved that session into Pinned and back out while another app stayed in front. In Claude 5.1231.2 the detached session did not pin through the same native command. Keep the physical chord acceptance separate from the executor test. Installed Developer ID build 1.0.359 (365), verified the installed executable and socket owner, and ran the full Swift suite (1,350 selected, 34 skipped, zero failures) plus packaging, Karabiner, bridge, and site checks.

## 2026-11-11 — Claude Pin uses Claude's native ⌘⌥P shortcut

**Trigger:** Claude Pin still opened the session title menu to find Pin or Unpin, and a detached Claude Code window's title menu has no Pin item.

**Decision:** Claude's renderer binds "Pin session" and "Unpin session" to ⌘⌥P. Send that once, exactly like Codex mode's Pin, through the same protected hold-2 chord. The title-menu reader and its tests are removed.

**Guard:** Do not restore menu-state discovery or a confirmation read for Pin. Keep the ❌ repair mark until Ethan physically accepts the button.

## 2026-11-10 — Match Claude mouse positions with Claude's own controls

**Trigger:** Ethan wanted to move between Claude and Codex without relearning the mouse grid.

**Decision:** Share Codex's canonical cells and protected Pin chord. Claude Code provides its own Fast mode toggle, effort picker, and previous/next session shortcuts. Opening the effort picker is a click so the user can choose a level from Claude's current options.

**Guard:** Use exact enabled New Side Chat and Close Pane commands. Never fall back to Close Window. A detached Claude Code test session disabled both pane commands and its title menu omitted Pin. A control's presence elsewhere does not establish availability in that window. Preserve the Pin repair marker pending physical acceptance.

## 2026-11-10 — Mouse Utility buttons 2 and 5 stay on Utility

Ethan's “four-finger swipe down” is native App Exposé. On Corsair and Razer, Utility 5 now sends the existing Application Windows action on press and Utility 2 sends Command-A, retaining its double-press Space action. Remove the old Utility 2 page transition from the Karabiner generator as well as the Swift mouse HUD. Otherwise Karabiner enters Choose App before Swift can handle Select All, misrouting the next press. Extra Utilities keeps its existing App Exposé wheel shortcut, and the Wand retains its separate Choose App and Select All wedges.

## 2026-11-08 — Background reopen is not a Settings request

AppKit delivers `applicationShouldHandleReopen` for an already-running app even when `open -g` requests a background reopen. The old handler unconditionally opened Settings and called `activate(ignoringOtherApps:)`, defeating the caller's background request. On the reserved native desktop, that event arrived inactive; a genuine Dock-tile AX press and an ordinary foreground reopen arrived active. Guard the reopen handler before constructing the lazy settings window. Preserve the existing foreground-launch and explicit menu paths, and return false for ignored reopens so AppKit cannot create a default window.

The corrected native fixture kept zero windows and the previous frontmost app for a background reopen, while a real Dock press still opened its window. A gated regression calls the actual AppDelegate entrypoint repeatedly while inactive and checks window identities and foreground ownership; never run the pre-fix variant on Ethan's active desktop. Only the sender PID is logged, never raw AppleEvent contents. The precise sender of earlier reported popups was not recorded, so do not present the reproduced path as proof of a particular earlier caller. The existing updater chat was idle and the old YouTube heartbeat was paused. (Codex task: 01a078f7-3df8-77e0-853d-208189f8f418)

## 2026-11-07 — Wireless Scimitar HID presence uses its receiver identity

The connection guard introduced in build 354 matched only HID product names containing Scimitar. Ethan's actual wireless setup exposes the physical mouse transport as `CORSAIR SLIPSTREAM WIRELESS USB Receiver`, with the same vendor/product pair already accepted by its pointing-device Karabiner binding. The live read-only registry probe returned false before the correction and true afterward. Accept that exact receiver identity as well as named Scimitar devices; continue rejecting persistent iCUE virtual devices, unrelated products, wrong vendors and incomplete receiver identities. No lighting SDK is required. This detects the attached transport, not whether a wireless mouse left paired to an attached receiver is powered on. Keep those two claims distinct. (Codex task: 01a078f7-3df8-77e0-853d-208189f8f418)

## 2026-11-07 — Keep healthy HUD windows across Space changes

The old active-Space notification handler discarded every HUD immediately and again after 500 ms. That recovery workaround reset the native panel and SwiftUI state on every normal Space switch, producing Ethan's reported fade-out/reappearance. Keep healthy join-all-Spaces panels; after the existing settled interval, replace only panels that are hidden or no longer on the active Space. Preserve explicit force-recovery, hidden-model guards, per-display ownership and scale controls.

Thirteen isolated window-lifecycle tests covered retained identities, selective stale-panel repair, Keypad, hidden HUDs, screenshot recovery and the non-activating contract. A separate opt-in native Space round trip on a reserved Mac received both workspace notifications and sampled 165 times with zero window-identity or on-screen visibility losses. The test driver must pump AppKit events and wait for the actual transition before sending the return shortcut; a posted key alone does not prove a Space change. Never run this visible desktop fixture on Ethan's active Mac. These tests do not replace his multi-display physical acceptance. (Codex task: 01a078f7-3df8-77e0-853d-208189f8f418)

## 2026-11-05 — Configuration migration must retain one authoritative file

The macOS configuration now lives at `~/Library/Application Support/Agentic Mouse/config.json`. On first default load, validate and publish the legacy file's exact bytes atomically with mode 0600; never replace a destination that already exists, even when its timestamp is older. Retain the legacy copy and its backups for recovery and old-app rollbacks, but never merge later legacy edits into the new file. A failed publication keeps loading the legacy source; diagnostics and Show in Finder must report that actual selected path. Explicit configuration paths bypass migration. The optional password remains in Keychain.

Ten isolated migration tests cover exact bytes and settings, permissions, existing-destination precedence, repeated loads, write failure, racing publication, malformed input, and no-config startup. The signed build349 restart migrated the live135-byte file without changing its hash or the live Karabiner profile; the installed doctor selected the new path without warnings. This verifies the migration and installed loading, not new physical-button acceptance. (Codex task: 01a078f7-3df8-77e0-853d-208189f8f418)

## 2026-11-05 — Preserve the first custom-snap size and observe the actual drag

**Trigger:** Ethan reported that drag-away restore had stopped working and required the first pre-custom-snap size to survive multiple app-owned size changes.

**Verified causes:** AX move notifications can arrive after mouse-up, so reading the current button state loses a genuine quick drag. The old notification handler also deleted history on programmatic moves/settling resizes, and `originalForSnap` replaced the original whenever a later frame differed. Lock/sleep cleared the saved entries, while their stored snap-request permission closure remained invalid after a global generation change.

**Repair and guard:** Track a window-identity-bound down/drag/up session with a listen-only event tap; keep AX work on the serial worker, retain the first size until a verified restore/window destruction, and recheck the live focus/session gate before writes. Lock/sleep invalidates pending interactions while retaining dimensions. A released drag is eligible only for its immediately following notifications, with a freshness check rather than a timer or added wait. Programmatic moves, content drags, corner resizing, failed AX writes, newer snaps and cancelled input do not produce a reported restore.

**Evidence:** 37 focused Swift tests passed on the Mini. Against a disposable native window, the old code passed a long drag but failed quick release, repeated resizes/snaps and simulated cancel/unlock; the repaired code restored 600 × 400 in all six matched trials, including repeated nil-source events matching the receiver. These were synthetic native event/AX checks, not physical wand acceptance. Restoration remains in place; do not claim the separate far-edge pointer correction from Magnet has been implemented.

## 2026-10-31 — Magnet wedge uses built-in snapping, Magnet stays installed

**Trigger:** Ethan asked for the wand's Magnet wedge to work "via the inbuilt thing" inside Agentic Mouse rather than a standalone app, keeping Magnet installed and running, and said cross-monitor snapping "sometimes it's dodgy".

**Cause of the cross-monitor flakiness (Magnet route):** Magnet animates each placement and decides the next Left/Right result from the window's committed frame, so a queued synthetic accelerator can race the animation. Apps with a minimum width larger than a display's half (the MacBook half is 864 pt) never match the half, so a repeated press can't recognise "already there" and the window can end up straddling two monitors.

**Fix:** `WindowSnapController` + `WindowSnapGeometry` (ported from the Lodestone prototype in ~/Projects/lodestone) place the focused window with Accessibility on a serial worker: size → position → size, read back, slide a size-refusing window flush to its side and fully onto the target display, and remember the accepted frame per window so the next press hops anyway. `MagnetWindowActionExecutor` uses this by default; Magnet's Control-Option-Arrow lifecycle remains only as the fallback when no snapper is injected.

**Guard:** `WindowSnapGeometryTests` pin Ethan's three-display walk, the lower-left MacBook neighbour, rounding tolerance, remembered hops and the straddle correction; `WindowSnapControllerTests` pin write order and the minimum-width case; `ModeUtilityActionExecutorTests` pin the default route and lock/Accessibility gates. Physical multi-monitor acceptance with the wand is still required.

**Review hardening:** Source-scoped generation tokens also cancel worker requests on release, mode exit, source loss and global teardown. The worker rechecks the live input/focus gate before every AX write; normal release completes an already-started frame transaction, as window resizing does. Failed writes and failed corrective readbacks never become remembered successful snaps. Focused tests cover queued cancellation, independent mouse sources, lock-time interruption, refused writes and completed in-flight release transactions.

## 2026-09-06 — Reuse the original portrait for every lounge-image correction

**Trigger:** After the generated lounge image's legs were lengthened, Ethan spotted that the lower torso still looked compressed and asked to supply his real face again.

**Finding:** Improving one body proportion does not validate the rest of the pose. In the earlier render, the hips sat too close to the ribcage; the page displayed the image at its correct aspect ratio.

**Guard:** Supply the real portrait as the face and outfit authority on every edit, with the current composite used only for scene continuity. Check ribcage-to-hip spacing, leg length, hand size and facial likeness independently. Keep private originals outside the repository, retain the AI disclosure, and verify the published asset at its intrinsic aspect ratio. (Codex task: 01a06ee5-4aa0-7a61-a029-704e5c44a8f2)

## 2026-10-17 — Generated artifacts need a shared path change

Packaged apps and SwiftPM/site outputs now use `build.noindex/` and `.build.noindex/`. Keep the package builder, SwiftPM scratch flags, version/signature preflight fixtures, VSIX packager, release-upload globs and site tests on those same paths. Preserve legacy ignored roots during migration; a Privacy exclusion on one old build directory does not establish coverage for a new checkout. Source and the canonical installed app remain searchable.

A clean Swift build, 340 Swift tests (two skipped), installation/version/supervisor checks and a real non-installing ad-hoc package passed using the new paths. Existing indexed sources provided a query control while the new package root returned no indexed items; that does not establish fresh-file ingestion timing or Spotlight GUI ranking.

## 2026-10-17 — Separate Stay display drift from shortcut delivery

**Trigger:** Organize Windows dispatches but Stay Restore is disabled after the display arrangement changes.

**Cause and repair:** Compare identities, dimensions and origins separately. In this repair the existing display identities and resolutions matched the intended saved workspace; one external display's origin differed. A consistent Stay backup and a complete display rollback were saved first. Returning only that display to the stored origin through the existing display-configuration tool made Stay's live Restore Windows menu enabled again. Every saved data table remained semantically unchanged, including the nine-window, seven-app target workspace and the unrelated older workspace.

**Guard and verification limit:** Preserve the intended saved frames; do not overwrite a profile to repair accidental origin drift or edit Stay's private database. The subsequent app-targeted synthetic shortcut probe produced no observed window movement, so it does not establish a working global hotkey or physical mouse acceptance. Record Restore enabled, dispatch, actual restoration and physical acceptance separately. The project recovery procedure is [repair-stay-window-layouts](.agents/skills/repair-stay-window-layouts/SKILL.md).

**User acceptance:** After the display-origin repair and a request to test Organize Windows from the mouse, Ethan confirmed: “Aye, nice, it actually works.” This closes the pending user check for this repair; the report does not identify which mouse or establish independent acceptance of both device routes. The synthetic shortcut probe remains a separate unsuccessful test.

## 2026-10-17 — A posted Stay shortcut is not a restored layout

Stay's saved windows belong to an exact display arrangement, including display
origins. A running process, granted Accessibility permission and successfully
posted Restore shortcut do not prove that Restore is enabled or that any window
moved. In the investigated case all nine windows in `Agentic Mouse Layout v1`
remained intact, but Samsung's current origin differed from the saved origin,
and Stay disabled Restore. Native logs dated the geometry change to 12 October;
they were notifications received by System Settings, not proof of who initiated it.

Compare saved/current identities, resolutions and origins before changing input
automation or overwriting stored windows. “Inactive” here means no exact matching
display configuration; it does not prove a user or agent switched layouts. Stay's
documented recovery is to make the existing configuration active, preserving its
stored windows, with explicit approval before changing the live display layout.
Report shortcut dispatch separately from visible restoration and do not attribute
a geometry change to an actor without decisive evidence.

## 2026-10-16 — Park wand selection separately from operating a card

The persistent wand adapter separates navigation/park from native press/motion/release. Releasing navigation retains the selected outline without activating it; operation feeds the shared coordinator and its wheel policy. Keep a complete native press/release pair on the same page generation, so a press that changes page cannot release onto an unrelated destination card. `WandPersistentControlTests` covers parking, persistence, child Back, duplicate release, wheel holds, screenshot release, and lost-release teardown. The full check passed and the installed HUD was manually observed retaining its outline and opening the Codex child after a separate operation; physical wand acceptance remains separate.

The receiver must know whether the app actually owns a wand HUD before suppressing normal cursor output. The private same-user context socket uses mode 0600, verifies the installed app path/PID, and expires stale activity. Dispatch shared asynchronous wheel actions against the wand's virtual wheel state, rather than consulting only the physical-wheel monitor. This preserves mouse ownership while allowing the wand to use the same native wheel callbacks.

## 2026-10-16 — Wand HUD edges wrap without queued travel

The wand's grid is periodic on both axes: crossing a left/right or top/bottom edge selects the corresponding card on the opposite edge. Keep the existing heading, diagonal commitment and hysteresis rules at the seam. Shift the continuous position by the same whole-grid offset as the selected cell so liquid pull stays local to the destination card. Remove whole laps from large deltas before resolving bounded steps; otherwise a large update can queue movement that continues after the wand stops. Single-row/column grids ignore the absent axis. Focused tests cover every cell/direction, diagonal corner wrapping, reversal, tremor, whole laps and degenerate grids; physical acceptance remains a separate check.

## 2026-10-16 — A higher version can still contain older uncommitted features

Two checkouts shared the same Git HEAD while carrying different uncommitted features. Installing a numerically newer wand build from one checkout removed the other checkout's Codex Speed + Wheel, Close Tab, protected pin chord, Claude controls, Better Git preview controls and native page/Zoom release repairs. A Git commit ID and marketing version alone do not identify the source that Ethan is running.

Reconcile into one source checkout before packaging; preserve the other owner's changes and serialize the shared installation boundary. Local signed candidates now embed BuildProvenance.json containing the canonical checkout, Git HEAD, digest of all source/test/script files including untracked features, and exact parent executable hash. Packaging rejects another checkout, versions that do not advance the installed app, source edits during a build, and a concurrent installation. Run `python3 Scripts/install-provenance.py verify --candidate build/AgenticMouse.app` again immediately before the dedicated Quit/replacement. Both known checkouts carry the gate; it is a foreground check, not a synchronizer. Never infer completeness from a larger version number.

The combined regression gate must include both owners' tests. The restored physical-mouse cell-2 pin modifier initially intercepted the wand's Back card; its route must require `source.isPhysicalAdapter`, leaving the wand's parent stack intact. Keep the native graph route audit and the wand Back/diagonal/outline tests together.

## 2026-10-16 — Wand Default starts on Switch App; adjusting a wheel card has its own ratchet outline

**Fresh sessions start on Switch App.**
- A fresh wand session outlines Switch App (cell 11), so a no-movement tap switches app exactly once.
- Release now always selects the outlined card; the old "stationary release on Default closes" rule is gone.
- Taps stay safe because of where the outline starts:
  - fresh Default starts on Switch App;
  - child pages start on their exit;
  - Back lands on the card that opened the child, so a tap there only re-enters it.
- Default's own exit, cancel, lock, sleep and lost release still close without acting.
- After Switch App, refresh the lingering Default's current-app card from `updateFrontmostApp`, so it never names the previous app.

**Adjusting a wheel card has its own ratchet outline.**
- Keep it distinct from navigation (solid white) and arming (dashed white): a finer dashed ring in the card's action colour.
- It stretches only vertically, showing progress toward the next detent.
- Its notches advance one notch per detent the dispatcher accepted, and each such detent sends one short ripple toward its edge.
- Pulse only when `onAdjustStep` returns true. A detent the control's own policy consumed (debounce, once per hold) must not look like an action.
- The outline shows input sent, never an app value.
- It rides the focus-only path, so the panel never reflows.
- Reduce Motion keeps the notch position and stretch but drops every animation and the ripple.
- Nothing repeats while idle.

**The Puck HUD stream uses a radial dead zone.**
- Subtract the same 1.2 °/s threshold from the rotation vector instead of per axis.
- On identical VM input the per-axis version bent a 20° diagonal to 10.9° and dropped a 7° minor component.
- Pure axes and stillness are unchanged.
- The cursor keeps its per-axis dead zone and gain.
- A diagonal residual bias between 1.2 and 1.7 °/s can now leak at most 0.5 °/s; the Mac's 1.5 °/s HUD drift floor rejects it.

**Known test flake.** The existing frame-stability UI test can fail by 1 pt when the machine is loaded. Its 12 × 15 ms loop can outlast the presenter's 0.5 s settle reconcile, which re-measures 1x-display panels with different rounding. It passed on rerun and in the full suite.

## 2026-10-15 — The wand HUD is a menu: exits go back, and diagonals come from heading

**Exit goes back one page in the wand HUD.**
- Make a child page's exit (cell 10, plus cell 2 on app children) return to the page that opened it, with the outline on the opening card.
- Only the journey root closes: Default's own exit, or a stationary release on Default.
- Physical mice keep their exact Karabiner-owned Exit.
- Keep the wand's parents in its own back stack, never in `navigationPath`. Default home and Utility are both `.modes` there, so popping the path would land Keys on Utility.
- Lock, sleep, cancel, disconnect, lost release and idle timeout still close everything and forget the stack.
- When Keypad cannot start (it needs a mouse's press stream), keep the wand on Keys rather than exiting.

**A release belongs to the page where its press happened.**
- The wand sends press and release back-to-back. Drop the release when the press changed page; `pageGeneration` tracks this.
- Default acts on release, so a back navigation's leftover release would otherwise hit Default cell 10 and close the HUD immediately.

**Draw the outline in the same snapshot as the page change.**
- Entry and page changes must carry the outline in that snapshot, and the view model must apply page or content swaps with animations disabled.
- Previously every entry or page change drew a frame with no outline, then sprang it in from a second update.
- The view model also kept the last session's outline across `hide()`.
- Animate only the outline-only path.

**Diagonals: judge direction from a path-length-smoothed heading, not per-axis thresholds.**
- Old per-axis navigator on identical 33 Hz traces:
  - a 45° sweep went 1→2→5→6→9;
  - a 25° motion never left its row;
  - 30–55° passed through an axis neighbour first.
- Root cause: the two axes crossed their thresholds independently (8° per column vs 7° per row), and dominant-axis attenuation was re-decided on every noisy 30 ms sample.
- Use an axis/diagonal regime with ±3° hysteresis. Attenuate the minor axis only while the heading is axis-locked.
- Take the diagonal neighbour directly when both displacement components reach 0.3 of a card.
- After any step, keep the full hysteresis band before a return is possible.
- The firmware subtracts its 1.2 °/s dead zone per axis, which still flattens slow, shallow diagonals before they reach the Mac.

Source and tests only. Not yet physically accepted.

## 2026-09-18 — Keep VS Code range selection simple and close it before mode changes

The temporary physical-cell-9 stage-range preview modifier proved harder to operate than clicking VS Code's gutter directly. Preserve its implementation only behind `VSCodeModeFeatureFlags.stageRangePreviewNavigation = false`; production must leave cell 9 on its ordinary action and keep hold-plus-wheel dedicated to growing or contracting the staged range.

A top-level mode entry can arrive while Better Git still owns a release-only stage hold, after which the original button-up may be routed by the new page. When VS Code is frontmost, send the source-tagged hold-clear boundary before activating another mode and cancel the local classifier too. This prevents a selected range and its bomb badges from remaining armed after the physical hold has ended.

Signed Agentic Mouse 1.0.221 (227) passed the full 819-test Swift suite, 31 Karabiner tests, 14 installation tests, both extension suites, packaging checks and 16 website tests. The installed executable is byte-identical to the Developer ID candidate at SHA-256 `da7fb37fb4f9607fcf3fd36ce99736d7bc36693871f9830f900d9d0f32d9f9d2`; Accessibility trust, the build-227 supervisor, event tap, command receiver and live iCUE 4.0.84 session are active. The prior 1.0.220 bundle was preserved before replacement; physical acceptance remains separate.

## 2026-09-18 — An adjacent VS Code cell can temporarily navigate inside a stage range

VS Code mode physical cell 9 is a momentary modifier only while the same mouse still owns a stage-ready physical-cell-8 hold. During that overlap, consume cell 9 so its ordinary Stage + Next and double-click Undo paths cannot fire, and map each accepted wheel ratchet to Better Git's source-owned preview navigation: physical wheel down opens the next change and physical wheel up opens the previous change. Releasing cell 9 restores the established wheel range selector; releasing cell 8 still stages the preserved range and advances.

Keep this state in the shared VS Code hold classifier so both exact mice inherit the same canonical behavior and cross-mouse chords fail closed. Do not commit the pending single press when the modifier goes down: that helper stops the shared readiness timer and can prevent a still-pending range hold from ever becoming stage-ready. Mode exit, source release, cancellation and finish must all clear the modifier.

Signed Agentic Mouse 1.0.220 (226) passed the full 818-test Swift suite, 31 Karabiner tests, both extension suites, installation, packaging and 16 website tests. The Developer ID candidate and installed executable hashes match; the bundled iCUE framework also stayed byte-identical. The installed app is running with its build-226 supervisor, Accessibility trust and mode-0600 command socket. Better Git 1.2.92 passed its focused real-host test on the Mac mini, Marketplace verification, gallery installation and extension-host activation. Physical ratchet acceptance remains separate.

## 2026-09-17 — Tracks click and wheel must not race physical release

Keys cell 9 has two distinct outcomes in one press/release lifecycle: a wheel-free release sends exactly one Next Track with no double-click classifier, while wheel input suppresses that click and sends Next/Previous once per reconstructed ratchet. Keep the fixed 80 ms same-direction leading-edge filter so duplicate Quartz events from one detent collapse without preventing later detents during the same hold; an immediate reversal remains intentional.

Do not defer an already accepted Tracks wheel step behind `DispatchQueue.main.async` and then require the hold to still be armed. A fast physical release can clear the wheel state before that queued block runs, silently dropping a valid detent. Post the bounded native consumer-media cycle directly from the accepted wheel callback; the callback already verified the active Keys page, exact source, held control, unlocked session and Accessibility gate.

Signed Agentic Mouse 1.0.219 (225) passed 816 Swift tests, 31 Karabiner tests, and the extension, VS Code bridge, installation, packaging, site, shell-syntax and diff gates. It is installed and running as PID 90009 with Developer ID CDHash `2513f95784523d52f6f02f3359332ecf5c3fa3a5`; the wheel event tap, mode-0600 command socket, Accessibility grant, runtime supervisor and live iCUE session are active. The live Karabiner file stayed byte-identical with seven Agentic rules and three unrelated rules, the bundled iCUE SDK stayed byte-identical, and OBS recording mux PID 83657 remained on the same output. Physical click and ratchet acceptance remains separate.

## 2026-09-17 — Plain Tab belongs on Extra Utilities cell 2

Extra Utilities physical cell 2 is spare on both exact mice even though the same top-level cell opens the frontmost app mode. Page-scoped routing therefore adds `⇥ Tab` without displacing or changing the ordinary-layer action. Emit one unmodified key code 48 down/up lifecycle on press only; release stays inert. Keep the unlocked-session and Accessibility gates, and do not synthesize Command, Shift or a held Tab state. The HUD and routing tests must cover both mouse sources because this cell happens to print as 2 on both.

Signed 1.0.218 (224) passed 816 Swift tests, 31 Karabiner tests, and the extension, VS Code bridge, installation, packaging, site, shell-syntax and diff gates. The exact candidate executable was installed and relaunched as PID 22223 with its Developer ID signature intact. The live Karabiner file remained byte-for-byte unchanged with seven Agentic Mouse rules and three unrelated rules; BetterGit remained at 1.2.90. Physical mouse acceptance remains separate.

## 2026-09-15 — Passive Floating Mouse reacquire edges

Installed stable-signed 1.0.206 (212) after the full gate passed: 810 Swift tests, 16 focused controller cases and 27 generator tests. Verified exactly four observer-only live manipulator changes; all other live configuration reconstructs identically after reversing them. The current VoiceInk route, iCUE SDK, Accessibility grant, recording and supervisor were preserved. Cross-app background integration is owned by the Floating Mouse task; no physical acceptance is inferred.

Detection and cursor-armed ownership need separate 650 ms monotonic leases. Context v1 optionally carries a strictly Boolean detecting flag; active also permits reacquire for old senders. Observe fresh Corsair 1 down/up alongside every normal exact-device route, even before detecting is active, so a held key cannot be reinterpreted on entry. These passive events never replace a normal output or acquire the Karabiner suppression lease. Emit one reacquire.v1 UUID/timestamp notification only on a new eligible down; held heartbeats remain clutch-only. Disarm ends the clutch independently while a live detection lease may continue. Expiry, lock, stop, stale edges and malformed/reordered context fail closed. Regression coverage includes passive down/repeat/up, held-entry, queued/future edges, expiry before a delayed timer, compatibility and detection continuing after disarm.

## 2026-09-14 — Select All in Utility and shortcut-first Keys labels

Follow-up: the Utility card is explicitly `⌘A Select all`. Signed 1.0.205 (211) passed the full gate and its installed HUD was visually checked on the MacBook display. When the screenshot helper omits off-Space panels, use the exact installed PID’s CGWindowList window ID to capture that panel directly; no app activation is needed.

Utility cell 5 now emits a full Command-A lifecycle on press only. Extra Utilities cell 1 owns the existing App Exposé hold-and-wheel-down control, and cell 7 emits Command-S on press only. Both mice share canonical cells; retain the Razer horizontal-arrow projection. Move the wheel diagnostic cell together with page ownership, otherwise a relocated wheel family falls into the missing-Utility-cell precondition. Save and Select All reuse the complete Command modifier/down/up/release sequence with the existing unlocked-session and Accessibility gates, without inspecting text or touching the pasteboard. Keys action titles lead with their actual symbol or chord; navigation and media controls keep truthful names.

Opus 5 drafted the labels in session a199ae07-377a-4795-9cb4-155e1e11cdfb. Runtime tests passed 802 cases, including both sources, press-only actions, new page routing, exact key lifecycles and blocked/untrusted output. Physical mouse acceptance is separate. The source website exporter also needs an exhaustive wheel-family case when newly installed native controls are mirrored into the public graph.


## 2026-09-08 — Keep screenshot completion and wheel paste in one lifecycle

Reproduced four timing failures in the exact source baseline of installed build 193: a wheel event after process completion but before the deferred controller callback could paste the previous screenshot; a completed drag whose overlay was still closing rejected paste; the window-list timer could declare cancellation before the queued event-tap completion ran; and starting a new capture left the old saved-file watcher active against the replaced baseline.

Handle the native process termination synchronously on the MainActor, publish pending-save state before another wheel event runs, and queue paste after an observed completed selection while its overlay closes. Keep the lifecycle monitor for one additional 250 ms poll when an observed overlay disappears without a delivered completion, then cancel if no completion arrives. Starting another capture cancels only the older pending resolution and its queued paste while retaining the previously usable screenshot. Lock, sleep and explicit teardown still clear ownership and queued actions.

Five new regression tests cover immediate paste, closing-overlay paste, reordered lifecycle callbacks, overlapping captures and lock cancellation. The original source failed the four reproduced cases; the repaired installed-source full gate passes 761 tests and the publication-source gate passes 747 tests. Retained unified logs did not identify the exact user-reported episode; these reproductions do not prove which race occurred on the user's mouse. Literal physical acceptance remains separate from automated timing proof. Stable Developer-ID v1.0.188 (194) is installed and relaunched with the current notification sender, icon, SDK, settings, primary index and recording process preserved.

## 2026-09-08 — Pin notifications need the Codex sender identity

Native pin/unpin notifications emitted by Agentic Mouse inherit Agentic Mouse's Notification Centre identity and cached small app icon. The existing local Codex Completion sender at ~/.codex/apps/Codex Completion.app has the previously verified combined Codex icon, existing notification permission, silent delivery, separate notification identifiers, and retained click targets. When its expected com.ethansk.codex-completion-v2 identity and executable are available, route confirmed pin notices through that sender with argument-array values rather than shell text. Keep Pinned/Unpinned and the actual visible chat name unchanged. Skip a second delivery route after starting that sender, since a later process error cannot prove no banner appeared. On machines without this optional local integration, retain the ordinary app-native notification path.

The shared sender handles its own ten-second active-to-passive transition asynchronously; never wait for it on Agentic Mouse's main input thread. Only UUID-shaped thread identifiers become codex://threads/ click targets. Live synthetic Pinned and Unpinned banners from the exact new sender code displayed the combined icon without changing any real pin state; this does not prove the new monitor is installed or that a physical mouse action has been accepted.

## 2026-09-07 — Use Codex visible names for confirmed pin notifications

Codex pin notifications observe the app-owned pinned-thread-ids set without changing it. The installed app-server pinned order currently mirrors that set. Establish a silent baseline on startup and after session lockdown; ignore unreadable snapshots, reordering and unchanged sets so they cannot fabricate unpins or duplicate banners. Read files away from the main input thread and handle atomic file replacement.

Current Codex keeps visible renames in state_5.sqlite threads.name; threads.title can be the initial user prompt and must never be used as notification copy. Older renamed chats can require the last matching thread_name in session_index.jsonl. Open SQLite read-only, bind identifiers, and skip a notification if the visible name cannot be resolved. Send Pinned or Unpinned as the native title with only the visible chat name below it, after a confirmed saved change from either mouse or Codex UI. Native notification permission and physical banner acceptance are separate from source checks. Stable Developer-ID build 191 is installed and running; all 754 installed-source tests and the 742-test public gate passed, and the running app reported notification permission granted. Physical banner acceptance remains pending.

## 2026-09-07 — Return Codex Pin/Unpin to a deliberate double-click toggle

Ethan reported that directional pinning still failed and explicitly requested the original toggle behind double-click. Codex physical cell 3 now requires two complete same-source clicks within the previously accepted 400 ms press interval and dispatches the existing Command-Option-P shortcut once after the second release. Single clicks, long holds, repeated key-downs and mixed-device clicks do not dispatch. Mode exit, lease failure, frontmost-target changes and other cell presses clear the pending click. The runtime no longer constructs or calls the pin-menu executor, and no Codex cell arms its retired wheel control. Default Screenshot and wheel Paste are unchanged.

The UI uses Double-click Pin/Unpin. Opus supplied the wording-only draft from public-product context; private skill histories were not exported. Current physical acceptance is still pending, and successful shortcut dispatch is not proof that Codex changed its pin state. Stable Developer-ID v1.0.184 (190) is installed and relaunched; 748 native tests, the full public gate and 16 site tests pass. Installed signature, SDK, command-socket ownership, input readiness, unchanged user settings and continuous recording process were verified. Public source publication still awaits the previously required explicit approval.

## 2026-09-07 — Codex header pinning uses a native popup

**Finding:** The installed Codex header menu chooses its native Electron context-menu bridge when available; that branch sets `aria-haspopup` without updating `aria-expanded`. Agentic Mouse required `AXExpanded=true` and searched only inside the chat window, so its directional action could never read that native menu. The same generic error also hid press timeouts and menu-discovery failures.

**Repair:** Discover application-level native menus as well as web menus, ignore the persistent menu bar, deduplicate aliases, and retain the original main-header identity and exact Pin/Unpin labels. Observe menu appearance after an uncertain opener reply instead of pressing twice. Give cleanup a separate bounded deadline and use the menu's advertised Cancel action. Log failure stages without conversation titles. The Codex card now remains Pin/Unpin · Wheel; a plain click emits nothing, while Default keeps Screenshot and wheel Paste.

**Boundary:** Computer Use refused Codex access, so automated native pin activation cannot be claimed. Regression fixtures cover native popup placement, menu ambiguity, bounded traversal, cleanup, idempotent directions and HUD stability; physical acceptance remains required. The installed-source suite passed 748 tests, and the public source passed its clean full gate. Stable Developer-ID v1.0.183 (189) was installed and relaunched with matching executable and SDK hashes, the same Accessibility grant and unchanged user configuration. No Default legend was visible before replacement.


## 2026-09-07 — Spotify can expose a complete but empty native player tree

**Trigger:** Song Radio reported `Could not confirm Spotify is playing on this Mac` in installed build 188.

**Finding:** The production guard completed a 17-node native window traversal without `Now playing bar`, `Player controls`, or the Connect control. Computer Use showed the same sparse native tree while its screenshot showed a populated player. A longer messaging timeout, a direct `AXEnhancedUserInterface=true` request, and read-only player hit testing did not expose the missing controls. The application already reported that attribute as true; its value is not proof that the renderer exposes the player.

**Guard:** Keep incomplete player evidence as unknown; never remove the remote-device guard or infer local playback from the Play/Pause control. The unsuccessful accessibility-request experiment was reverted and was not installed. Spotify's native Help > Troubleshooting menu exposes Reload, but its effect on this failure remains untested; do not record it as a fix. No playback-changing command or Spotify restart ran in this investigation.


## 2026-09-05 — Stage readiness needs both Mouse and Better Git

**Trigger:** Ethan held the review button but the proposed explosion feedback never appeared.

**Finding:** The 300 ms/readiness proposal was not implemented. Better Git owns the fire decoration; Mouse cannot change it by updating HUD state. A focused isolated test also needs the existing bare F13/F16/F17/F18/F19 bindings in its disposable profile before launch. Never edit the normal profile to make a test pass, and do not read background-window refusal as missing feedback.

**Fix:** Build 178 uses 300 ms in the native classifier and generated Karabiner rules, sends source-tagged Control-Option-Command-F20 readiness and F15 clear (plus Shift for Razer), and keeps Git actions exclusively on release. The feedback timer never stages. Focus cancellation, release and the Undo chord clear feedback; separate consecutive holds still have no gap. Better Git v1.2.62 renders temporary `💥💥` / `Release to stage` and restores the configured badge. Both ends must be loaded for visible feedback. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Verification:** The primary clean gate passed 733 Swift tests and the other repository gates. The safe installed-source candidate passed 726 Swift tests plus generator, bridge, lints and packaging gates. A clean live test drove the installed app's user-command socket, captured full Built-in Retina Display pixels showing Corsair and Razer explosion badges, proved no index change while held, staged A on release and advanced to B, then used the Razer Undo chord to cancel B's hold and unstage A. These are real app/VS Code transport tests, not physical HID acceptance. The normal VS Code profile and live app configuration were untouched by testing. Preserve the unrelated pending source features when packaging the safe candidate.

## 2026-09-04 — Late VS Code staging owns the pre-navigation file

**Trigger:** Ethan reported that a slower stage follow-up inside the one-second mouse window stages the newly selected file rather than the file he had just reviewed.

**Finding:** The held and late branches both emitted bare F18/F19. Better Git therefore resolved whichever file was active when staging ran. Fast input appeared correct only while navigation had not settled. The latest request supersedes the older post-release current-file staging behavior: navigation must remain immediate, while the late stage owns the original file without navigating back.

**Fix:** Tag navigation and late staging with Control-Option-Command, plus Shift for Razer. Better Git captures the origin inside its existing navigation queue and consumes it once for the matching mouse/direction within one second of input arrival. If navigation already crossed files, stage the original URI without another jump; within-file navigation still uses normal Stage + Next/Previous. Keep held chords on bare F18/F19. A consumed held chord clears its variable on release instead of arming another late stage window. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Pin source-specific modifiers, unchanged held output, conditional expiry, and consumed release cleanup in generator tests. Keep same-source 8+7 (Corsair 8+7 / Razer 8+9) and 5+4 (Corsair 5+4 / Razer 5+6) independent. Better Git refuses missing, expired, ambiguous, staged-only, wrong-source, or no-longer-unstaged origins rather than staging the current file as a fallback.

**Verification:** The full clean Agentic Mouse gate passed 711 Swift tests plus bridge, extension, generator, generated-source freshness, Karabiner lint and packaging checks. The isolated Better Git host passed 84 tests, including 800 ms slow presses in both directions from both mice, immediate queued input, no second jump, within-file advancement, Undo, one-shot consumption, deadline/source checks and repeated navigation. Tests ran only after the exact isolated window was verified on Built-in Retina Display; normal VS Code and the live mouse runtime remained unchanged.

**Deployment boundary:** Do not activate these generated mappings before the matching Better Git release is loaded. An older extension has no receiver for the tagged shortcuts. Publishing Better Git does not authorize updating or reloading Ethan's normal VS Code; he owns that step. These source checks are not physical acceptance. Preserve the unrelated dirty Tracks changes and the pending Spotify install checkpoint.

## 2026-09-04 — A displayed Spotify radio page is not the playback context

**Trigger:** Ethan asked to retry the unfinished Song Radio utility with Computer Use on the Mini and approved Extra Utilities cell 3 (Corsair 3 / Razer 1).

**Finding:** Selecting the current song's real `Go to song radio` menu item displayed that song's radio with the seed first, but left Spotify playing the original radio on the MacBook Pro. The renderer simultaneously exposed two different shuffle labels: one under the radio page and one under `Now playing bar` → `Player controls`. The read-only player state independently confirmed the original playback context. Searching labels across the entire app, or checking only that the seed URI remained current, would falsely confirm a switch.

**Fix:** Keep the seed-URI AppleScript command, but wait for the bottom player's radio label before seeking. Ignore the displayed page's label, refuse incomplete Accessibility scans rather than treating an empty tree as local playback, recheck the device before later playback commands, and read back the restored position/state before showing completion. Keep a cancelled in-flight Apple Event busy until it returns. A paused playhead below two seconds still needs an exact seek.

**Guard:** The native context check is scoped UI evidence, not an API exposing Spotify's context URI: playlist titles alone are not globally unique. Do not claim URI-level context identity from a title. Mini renderer tests are not evidence that an unflagged production Spotify instance exposes the same native tree. Never transfer a remote Connect session for testing without Ethan's current permission. Keep the live radio switch, seek restoration, production AX surface, and installed HUD acceptance explicitly unverified until exercised. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Verification:** The focused controller/mode suites cover unchanged-context timeout without a seek, sparse-tree refusal, page/player label separation, delayed context change, post-switch remote-device refusal, cancellation single-flight, pausing before restoring an early paused position, ignored-seek detection, both physical labels, and informational starting feedback. Native CUA independently exposed the same two named player ancestors on the Mini. Its helper Automation preflight reached a system-consent host that the tool is not permitted to inspect or click; that prompt remains user-owned. No playback-changing command ran during this investigation.

**Checkpoint:** The final clean gate passed all 711 Swift tests plus extension, VS Code bridge, Karabiner generator/lints, and packaging checks. The utility is wired in source but not yet signed, installed, or end-to-end accepted. Keep the installed runtime unchanged until the Mini consent and authorized playback test are resolved.

## 2026-09-03 — Suppress near-miss Enter for one second after VS Code Next releases

**Trigger:** Ethan kept sending Enter accidentally when physical cell 8 came up just before cell 7 went down while he was trying to use the same-source Stage + Next chord.

**Finding:** The held-state chord correctly consumes cell 7 only while cell 8 is physically down. A nearly simultaneous release-first gesture therefore fell through to the unfiltered base Enter rule. Delaying every Enter would slow normal work, while treating the post-release press as Stage + Next would be unsafe because F13 Next Change has already moved to another file.

**Fix:** On every top-level VS Code cell-8 release, replace the held/consumed state with a source-specific absolute expiry one second in the future. Keep the immediate F18 Stage + Next route while the state is held, then let a higher-priority exact-device cell-7 manipulator emit `vk_none` only while that expiry remains live. Keep Corsair 8 + 7 and mirrored Razer 8 + 9 independent. Show `Enter · 1s guard after 8` in the live VS Code-aware Default HUD. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Do not add a permanent one-second delay to Enter, use a delayed timer, or let a late cell-7 press stage after Next has already fired. Preserve ordinary Enter before cell 8 is used, after the expiry, outside VS Code, and from the other mouse. Keep F13 conditional on the unconsumed held state, store the expiry on every release, and pin rule order, both exact source variables, the no-output sink, and the unchanged base Enter output in generator tests.

**Verification:** The focused exact-device generator and live-HUD-copy tests passed. The complete clean gate passed 701 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both generated Karabiner lints, packaging/version contracts, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.163 (build 169) is installed as main PID 41582 with executable SHA-256 `ac419f5d997b8ba5665252bd3a2efd7228ed398e5ae30754f3be5b330ca547d5`, CDHash `71f1519d63d5c4a7f995ba71497d209e5a528614`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, self-recovery enabled, and exclusive mode-0600 command-socket ownership. The installed iCUE SDK and live app configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe` and `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`. The live Karabiner profile is SHA-256 `e81d905aa3cc1efc58aa5cc69b4bd86772dc17dc3c5a4f95561afdd62029ede8`: its generated six-rule Agentic Mouse block matches the source exactly and all three non-Agentic rules were preserved. OBS++ main PID 98893 and active recording mux PID 6842 remained unchanged. The exact v1.0.162 bundle and prior Karabiner profile are preserved in `Rollbacks/`; literal physical timing acceptance and post-launch HUD pixels remain Ethan-owned because the installed runtime correctly waits for one real user input before enabling commands.

---

## 2026-09-03 — Keep Keys cell 12 spare without removing the other Return routes

**Trigger:** Ethan asked to remove Enter from the shared Keys mode while keeping the rest of the mouse maps intact.

**Finding:** Keys mode had two separate sources for cell 12: the Swift page definition/executor that drew and handled the HUD card, and the generated exact-device Karabiner native map that emitted Return. Removing only the Swift action would leave a hidden native Return route, while removing only the generator entry would leave a false Enter card.

**Fix:** Remove the Keys-only Enter action from both sources and render canonical cell 12 as Spare for both mouse projections: Corsair 12 and Razer 10. Preserve top-level cell 7 Enter, Keypad cell 12 Backspace with hold-for-Return, and app-specific Return routes. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Keep cell 12 absent from `KeysModeAction`, the Keys executor, and `KEYS_MODE_OUTPUT_BY_PHYSICAL_CELL`. Pin the visible Spare cards and the absence of any Keys-page `return_or_enter` manipulator for both exact mice in tests; do not infer that a HUD omission also disables Karabiner output.

**Verification:** The focused suites passed 126 Swift tests and 16 direct generator tests, including the retained Keypad Backspace/Return route. The complete clean gate passed 701 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, packaging/version contracts, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.162 (build 168) is installed as main PID 75115 with executable SHA-256 `5d11a8843a68b1e879fd1f7f4d82c50c8d8355f25a5ed2f7bf3776fef5329018`, CDHash `1cbb5cd0718c4b76be91ab8bbd08b78f6cd187d7`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, self-recovery enabled, and exclusive mode-0600 command-socket ownership. The installed iCUE SDK and live app configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe` and `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`. The live Karabiner profile is SHA-256 `dc32d95de0c3718b4201e726f605212139cbb9b1237fc4b19d72147da430bd6d`: its generated six-rule Agentic Mouse block matches the source exactly and all three non-Agentic rules match the pre-install profile exactly. Full-display pixel captures on the AVT GC553G2, Built-in Retina Display, and LS27A800U current Spaces proved `Spare · Corsair 12` and `Spare · Razer 10` in their complete v1.0.162 Keys legends; the pre-install zero-HUD state was then restored and visually verified on all three displays. OBS++ main PID 98893 and active recording mux PID 6842 remained unchanged. The exact v1.0.161 bundle and prior Karabiner profile are preserved in `Rollbacks/`; literal physical cell-12 no-op acceptance remains Ethan-owned.

---

## 2026-09-03 — Release VS Code navigation immediately and reserve same-source 8 + 7 for staging

**Trigger:** Ethan found the top-level VS Code double-click staging gesture slowed down ordinary Previous/Next navigation and asked to stage by holding physical cell 8 while pressing physical cell 7 instead.

**Finding:** A rapid-double classifier must defer the single action until its decision window expires, so it cannot make ordinary navigation feel immediate. Karabiner's release lifecycle can keep cell 8 armed for a chord without that timer, but `to_if_alone` is the wrong primitive because Karabiner cancels it after a long hold or another input. A source-isolated held-state variable plus `to_after_key_up` preserves an unlimited physical hold and lets the same mouse's cell 7 consume the pending Next action.

**Fix:** Emit top-level VS Code F17 Previous Change and F13 Next Change only on physical release. While the same mouse's cell 8 state is armed, consume one cell-7 press as non-repeating F18 Stage + Next, mark that hold consumed, and suppress both ordinary Enter and the pending F13. Keep separate Corsair and Razer state variables so the two mice cannot form a chord. Update the persistent Default HUD from the live frontmost VS Code context, including Razer's mirrored printed Enter button 9. Keep the explicitly entered VS Code child page's existing double gestures unchanged. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Never restore a top-level double-click decision window or use `to_if_alone` for this held chord. Keep the VS Code chord rule before the base Enter rule, preserve ordinary Forward/Back/Enter outside the exact same-source hold, clear the held state on cell-8 release, and pin both exact-device variable names, release-only F17/F13 outputs, F18 consumption, no F19 top-level output, and source-specific HUD copy in tests.

**Verification:** The focused exact-device generator and Default HUD context tests passed, followed by the complete clean gate: 701 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both generated Karabiner lints, packaging/version contracts, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.161 (build 167) is installed as main PID 14388 with supervisor PID 14404, executable SHA-256 `36ab1c59166e2641fa497c8ae03b532ff9695bd52edc2c27272de2d13fa22f9d`, supervisor SHA-256 `688e8a581b87ba1ca9b56f1038122a54814c613c1cf8c8ce3145922ab5f0d691`, main CDHash `3d1b2eaf33f46b736f32ff79355a0b7c0b2e882a`, supervisor CDHash `1c0fe6686940c23f5959b3532350ba0190ae9680`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, self-recovery enabled, and exclusive ownership of the mode-0600 command socket. The installed iCUE SDK and live app configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe` and `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`. The live Karabiner profile is SHA-256 `08cc0c02215478e6dec69f935d7e1ef573ec980b0e25824288a883efd79abaf6`: its generated six-rule Agentic Mouse block matches the source exactly, both VS Code exact-device layers contain only Previous, Next, and the source-isolated Stage + Next chord, and all three non-Agentic rules match the pre-install profile exactly. Full-display pixel captures on the AVT GC553G2, Built-in Retina Display, and LS27A800U current Spaces proved one complete v1.0.161 Corsair Default legend per display with `Previous Change`, `Next Change · Hold + 7 to Stage`, and `Enter · 8 held: Stage + Next`; the pre-install zero-HUD state was then restored and visually verified on all three displays. OBS++ main PID 23157 and active recording mux PID 99307 remained unchanged. The exact v1.0.160 bundle and prior Karabiner profile are preserved in `Rollbacks/`. Literal physical acceptance remains one Previous release, one Next release, and one 8-held + 7 press from each mouse, with the Razer chord physically printed 8 + 9.

---

## 2026-09-02 — Disable the global floating screenshot thumbnail instead of timing it

**Trigger:** Ethan wanted Agentic Mouse's saved screenshot path to resolve sooner now that the same mouse button can paste the retained screenshot directly.

**Finding:** Current macOS exposes a supported on/off preference for the floating screenshot thumbnail but no supported duration control. The native `/usr/sbin/screencapture` interface likewise exposes no thumbnail-duration option. Keeping the preview enabled therefore forces the normal preview delay before the configured Screenshot destination receives its final file.

**Fix:** Keep Agentic Mouse's exact native Shift-Command-4 route and set the user-level `com.apple.screencapture show-thumbnail` preference to false. This preserves macOS's selection UI, configured destination, and sound while removing the preview delay for subsequent captures. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Do not re-enable the thumbnail, invent or write an unsupported hidden duration key, dismiss the floating UI through Accessibility, replace the native shortcut with a second capture, or restart SystemUIServer merely to apply this preference. An already-running screenshot interaction keeps the state it launched with; verify the next physical capture separately.

**Verification:** `defaults read com.apple.screencapture show-thumbnail` returned `0` after the change. A screenshot interaction was already active and was deliberately left untouched, so immediate-path behavior on the next physical Agentic Mouse capture remains Ethan-owned acceptance.

---

## 2026-09-02 — Source Safari's shared card labels from Chrome

**Trigger:** Ethan asked for Safari's app-specific buttons to be brought up to date with Chrome so the two modes look the same.

**Finding:** The shared physical cells and shortcuts were already aligned, including the duplicated New tab on cells 5 and 8. Only two visible strings had drifted: Safari still rendered `Reload` and `Close tab`, while Chrome rendered `Reload current tab` and `Close current tab`. Copying Chrome-only Tab History or YouTube speed behavior would have removed useful Safari controls without improving the genuinely shared cards.

**Fix:** Build each genuinely shared Safari card from the corresponding `ChromeModeAction` cell and title, while keeping Safari's native shortcut, Previous/Next Tab controls, and Forward control. Keep the deliberate cell-8 New tab duplicate tied to Chrome's New tab title. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Do not duplicate shared Chrome titles or cells as Safari string literals. Keep Safari's own accent and browser-only controls, and do not copy Chrome's extension-backed Tab History or YouTube speed action into Safari merely to make every cell identical.

**Verification:** The focused Mode Picker and application-shortcut suites passed 98 tests. The first complete run hit the existing timing-sensitive HUD Space assertion once; its immediate isolated rerun passed all 701 Swift tests, then a fresh complete clean gate passed all 701 Swift tests plus six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, packaging/version contracts, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.160 (build 166) is installed as main PID 48960 with supervisor PID 49244, executable SHA-256 `a30545f6d3f49ccc881370f29ee3bece169667e9fc77c6b6975315f89a18911f`, supervisor SHA-256 `9278860c0cfc1c667a69c20499801d10835aceb8a33601b6050d28c4394b1f1e`, main CDHash `8ee6228ac930e1ef01faaa42bed93b4ba25b17e2`, supervisor CDHash `05711d65899eea80335e4724e4ef503f497660d0`, Team ID `T34G959ZG8`, Accessibility granted, the audited iCUE SDK loaded, and exclusive mode-0600 command-socket ownership. The live application configuration, Karabiner configuration, and embedded iCUE SDK remain byte-identical at SHA-256 `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`, `b2a3eea496fdbe7620ad5e975f1434be21308765d2fd8fd846395453c90e7fed`, and `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`. Full-display pixel screenshots across the AVT GC553G2, Built-in Retina Display, and LS27A800U current Spaces proved one complete Safari legend per display with `Reload current tab`, `Close current tab`, and every other shared Chrome title in v1.0.160; the pre-test zero-HUD state was then restored and visually verified on all three displays. OBS++ main PID 23157 and recording mux PID 29084 remained unchanged throughout the replacement and live proof. Literal physical shortcut acceptance on each mouse remains Ethan-owned.

## 2026-09-02 — Anchor each source HUD flush with its handed bottom corner

**Trigger:** Ethan clarified that the left-mouse and right-mouse HUDs must touch both edges of their respective bottom corners rather than float inward.

**Finding:** Source ownership and handed placement were already correct: Corsair used bottom-right and Razer used bottom-left. The visible gap came entirely from the shared 28-point outer HUD margin, which both presenter families added on the horizontal and bottom axes. Changing the screen or source mapping would have fixed the wrong layer and risked reversing the mice again.

**Fix:** Default the shared HUD margin to zero in both runtime configuration and the public example while retaining `NSScreen.visibleFrame`, so Corsair touches the usable right and bottom edges and Razer touches the usable left and bottom edges on every display. Keep the hover-only scale control inset inside the panel. Add a real AppKit lifecycle test that opens both source presenters together and proves exactly one left-bottom and one right-bottom panel per connected display. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Do not restore an aesthetic outer gap, use `screen.frame` and overlap the Dock, move the scale control outside the HUD, or duplicate corner geometry in source-specific branches. Preserve one shared margin and the established `MouseSource` corner mapping; pin both edges of both handed corners in the same multi-display presenter test.

**Verification:** The focused default-configuration and real AppKit placement tests pass. The complete clean gate passes with 701 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, packaging/version contracts, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.159 (build 165) is installed as main PID 49045 with supervisor PID 49055, executable SHA-256 `148f486cf185588e130d49d8252a745b3f5ebc2939a9b015522a9829d7736a42`, CDHash `5255bf43f1f5e7e8f76a5f9e381caf450157571e`, Team ID `T34G959ZG8`, Accessibility granted, the audited iCUE SDK loaded, and exclusive command-socket ownership. The live application configuration and Karabiner configuration remain byte-identical at SHA-256 `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be` and `b2a3eea496fdbe7620ad5e975f1434be21308765d2fd8fd846395453c90e7fed`. After one real physical input cleared the post-launch security gate, full-display pixel captures across the AVT GC553G2, Built-in Retina Display, and LS27A800U current Spaces proved the Razer Default legend flush with every bottom-left corner and the Corsair Default legend flush with every bottom-right corner. Both temporary proof legends were then hidden, zero Agentic Mouse windows remained on-screen, and OBS++ recording mux PID 29084 remained on the same recording throughout the replacement and visual checks.

## 2026-09-02 — Scale one rendered HUD instead of maintaining a second compact layout

**Trigger:** Ethan asked every Agentic Mouse HUD to occupy one quarter of its prior area, with a bottom vertical size control that appears only on hover and persists across relaunches.

**Finding:** The accepted HUD source already centralizes typography, card geometry, spacing, borders, material, and dynamic status content. Rebuilding a separate compact layout would create a second geometry source and let Default, runtime-mode, and Keypad HUDs drift. Making the reference panel itself mouse-interactive would also break its established click-through contract and could take input from the application Ethan is using. The first installed implementation used a `CALayer` affine transform after shrinking the window, so SwiftUI still clipped drawing to the smaller host bounds and Ethan saw only part of the HUD; fitting-size assertions alone did not exercise rendering geometry and failed to catch it.

**Fix:** Keep the accepted 705-point layout as the 100% source, map its full unscaled AppKit bounds into the smaller window frame, and default the shared scale to 50% in each axis so the visible panel occupies one quarter of the former area. Persist one clamped 35–100% scale in `UserDefaults` and observe it from both HUD presenter families. Keep every reference panel click-through and non-activating; attach one separate non-activating vertical control panel to each visible HUD's handed bottom corner, reveal only the control belonging to the hovered HUD, and interpret upward drag as larger and downward drag as smaller. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Never maintain parallel compact card metrics, scale only the outer frame while leaving content unscaled, apply a content-layer transform inside an already-shrunk host, make the reference panel accept clicks, or store separate sizes per mode, mouse, or display. Pin the live frame-to-full-bounds mapping in a geometry test, reconcile every visible panel from the shared store, keep the scale control hover-only, and prove persistence from a fresh store instance rather than relying on an in-memory resize.

**Verification:** Five focused scale tests prove exact half-width and half-height defaults, full source bounds mapped into the smaller frame, persistence across store instances, bounded invalid input, and that only the non-activating scale control accepts pointer events. Six focused Space lifecycle tests pass. One timing-sensitive Space reattachment assertion failed once during the first full run, then passed in isolation and the immediate complete clean rerun passed with 698 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, packaging/version contracts, and shell syntax. The real click-through presenter was then held open and full-display pixels were inspected on all three current displays: each showed the complete 4×3 grid at 353×188/189 points with no clipping, and hovering the Built-in-display copy made only its 30×78 scale control visible. Developer-ID-signed Agentic Mouse v1.0.157 (build 163) is installed with the same embedded iCUE SDK, live application configuration, live Karabiner configuration, command-socket mode, and zero-HUD open state as the preceding build. The clipped v1.0.155 bundle is preserved at `Rollbacks/AgenticMouse-v1.0.155-build161-clipped-before-v1.0.157.app`. A literal installed-runtime drag and relaunch-persistence acceptance still require the app's first real physical input after relaunch; synthetic mouse movement and socket commands correctly cannot satisfy that security boundary.

## 2026-09-02 — A modifier-only wheel control still needs an explicit diagnostic cell

**Trigger:** The first v1.0.153 live install crashed twice as Ethan used the existing same-source YouTube Volume wheel chord.

**Root cause:** `WheelChordControl.diagnosticCell` fell back to `topLevelCell ?? utilityCell!`. `.youtubeVolume` reinterprets the top-level YouTube Scrub cell while Forward is held, so it deliberately owns neither a separate top-level cell nor a Utility cell. The first accepted volume ratchet therefore force-unwrapped nil before bridge dispatch.

**Fix:** Resolve every wheel-control category explicitly with an exhaustive switch, map `.youtubeVolume` to `.youtubeScrubWheelControl`, and leave no generic default branch. Preserve the shared `topLevelCell` and `utilityCell` sources for their real owners. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Any stateful modifier that reinterprets another held-wheel control must name the owning diagnostic cell explicitly and pin that lookup in a test. Do not assume every `WheelChordControl` has a standalone top-level or Utility entry.

**Verification:** Both v1.0.153 crash reports identify `WheelChordControl.diagnosticCell.getter` line 154 and enum payload 2 (`youtubeVolume`) as the main-thread SIGTRAP. The focused 35-test wheel suite and the corrected complete gate pass, including 693 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, packaging/version contracts, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.154 (build 160) is installed as main PID 59098 with supervisor PID 59128, executable SHA-256 `be86162e80e4ecb830706b0daf2fcc9ac342f45fbfa03175f66a0259864f80b8`, CDHash `082c362063624fb7ce7f8f63a507418f8b4c2a4d`, Team ID `T34G959ZG8`, Accessibility granted, the audited iCUE SDK loaded, and exclusive command-socket ownership. The exact crashing v1.0.153 bundle is preserved at `Rollbacks/AgenticMouse-v1.0.153-build159-crashing-before-v1.0.154.app`. OBS++ recording mux PID 26937 and Rekordbox PID 28066 remained unchanged throughout both replacements.

## 2026-09-02 — Chrome tab wheel traverses activation history, not tab-strip position

**Trigger:** Ethan asked Chrome mode to remember the order in which he used tabs and let the held wheel move backward and forward through that history.

**Root cause:** The old route sent Chrome's Command-Option-Left/Right shortcuts, which move spatially through the tab strip and have no knowledge of the user's activation sequence.

**Fix:** Rename the HUD action to `Tab History + Wheel` and replace the synthetic Chrome shortcuts with two fixed no-payload bridge notifications. The unpacked extension owns one bounded persisted activation timeline per normal Chrome window, keeps a real Back/Forward cursor, truncates the forward branch after a new manual selection, suppresses its own activation event, and removes closed tabs. Wheel up remains Back and wheel down remains Forward only for this Chrome control. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Keep history window-local and never focus Chrome, cross to another Chrome window, store URLs/titles, or restore spatial previous/next-tab shortcuts. Swift tests pin the HUD title, direction, feedback, and fixed notifications; the bridge lifecycle test pins per-window isolation, branch truncation, stale-tab cleanup, and MV3 rehydration. Source and candidate proof do not replace reloading the unpacked extension, installing Agentic Mouse, and physically checking several Back/Forward ratchets.

**Verification:** The complete corrected Agentic Mouse gate passes with 693 Swift tests plus every extension, VS Code bridge, Karabiner, packaging, generated-source, lint, and shell check. v1.0.154 (build 160) is installed with its prior zero-HUD state, live config SHA-256 `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`, live Karabiner SHA-256 `b2a3eea496fdbe7620ad5e975f1434be21308765d2fd8fd846395453c90e7fed`, and embedded iCUE SDK SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`. The signed YouTube bridge helper and native host are installed, but a second isolated automation Chrome root makes personal-Chrome UI ownership ambiguous; the safety helper correctly refused to open `chrome://extensions`. Ethan must click Reload once on the existing unpacked `VoiceInk YouTube Bridge` before tab history is live. Physical Back/Forward direction and feel remain Ethan-owned acceptance after that reload.

## 2026-09-01 — Prime Screenshot on the clipboard and keep path-based recovery

**Trigger:** Ethan confirmed that rapid-double-press Screenshot paste worked but felt slow, and asked for every completed screenshot to remain available for ordinary manual Paste while retaining the recovery path when VoiceInk replaces the clipboard.

**Finding:** The path-only implementation waited until the rapid double press to reopen the saved image, decode it, generate TIFF, write the file URL and image representations to the pasteboard, and then send Command-V. The 250 ms lease delay happened after Command-V and protected restoration; it was not the cause of the initial paste latency. The expensive image read and conversion on each paste was avoidable while the screenshot still owned the normal clipboard.

**Fix:** As soon as the bounded saved-file resolver identifies one readable screenshot, copy its exact file URL, original image bytes, TIFF, and private ownership marker to the general pasteboard and retain the exact saved path. While that marker and change count still own the pasteboard, a rapid same-source double press sends Command-V directly without rereading the image or rewriting the clipboard. If VoiceInk, the user, or another app replaced the clipboard, temporarily install the retained screenshot, paste it, and restore the newer clipboard only while the temporary lease still owns it. Keep polling when the file exists but is not yet readable instead of reporting a false failure while macOS is still writing it. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** A fresh screenshot is intentionally the newest normal clipboard item and stays available for manual Command-V. Never restore clipboard content from before the capture. Recovery paste must still preserve content written after the screenshot, and every clipboard write newer than the temporary recovery lease must win. Do not remove the retained path, take a second screenshot, shorten the 60-second slow-destination allowance, or make an unreadable partial file final.

**Verification:** The focused Screenshot suite passed 25 tests, including one clipboard write at saved-file resolution, zero rewrites or restore timers for repeated fast-path pastes, retry after a temporarily unreadable file, and VoiceInk replacement surviving the path-based recovery paste. The complete clean gate passed 691 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, packaging/version contracts, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.152 (build 158) is installed as main PID 12467 with supervisor PID 12489, executable SHA-256 `1697dd113ecc0f523cfd299217087695898428e2787c3725a91eca69efb9deb8`, CDHash `e0cd2f37dad0d725b5f1c0eac414ebeeeefb87ea`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, self-recovery enabled, and exclusive mode-0600 command-socket ownership. The embedded iCUE SDK remains byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`. The exact prior app is preserved at `Rollbacks/AgenticMouse-v1.0.151-build157-before-v1.0.152.app`, and its replaced installed copy is recoverable from Trash. OBS++ recording mux PID 26937 and Rekordbox remained on their original work throughout. Literal physical capture, manual paste, and perceived latency remain Ethan-owned acceptance because an agent-driven native selection would take over his live pointer.

## 2026-09-01 — Rotate Chrome and Safari tab controls onto cells 1, 3, and 6

**Trigger:** Ethan asked for Close current tab on Corsair 3, Open DevTools on Corsair 6, and Reload current tab on Corsair 1.

**Finding:** Chrome and Safari already shared these three browser actions, but the prior canonical placement was Close on cell 1, DevTools on cell 3, and Reload on cell 6. The canonical physical-cell map is the single source of truth for Corsair and Razer printed numbers, so this is a semantic rotation rather than a new device transport.

**Fix:** Put Reload on canonical cell 1 (Corsair 1 / Razer 3), Close current tab on canonical cell 3 (Corsair 3 / Razer 1), and Open DevTools on canonical cell 6 (Corsair 6 / Razer 4) in Chrome. Mirror the same shared-cell layout in Safari while preserving its own native shortcuts and all unrelated browser controls. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Keep this as a three-action rotation only. Do not change Chrome cells 5 and 8 from New Tab, alter tab-wheel direction, change the physical-cell crosswalk, add a new Karabiner transport, or activate/focus either browser while dispatching the shortcut.

**Verification:** Focused Mode Picker and application-shortcut suites passed 97 tests. The complete clean gate passed 690 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, packaging/version contracts, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.151 (build 157) is installed as main PID 5349 with supervisor PID 5651, executable SHA-256 `9af1154ff878e80bd7f7581094a95b08f1ed44f2b808b163581ecd28db6ddabe`, CDHash `dc4b7ecc44ee48c7a2856b701047e8694ebe210e`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, self-recovery enabled, and exclusive mode-0600 command-socket ownership. The embedded iCUE SDK and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe` and `b2a3eea496fdbe7620ad5e975f1434be21308765d2fd8fd846395453c90e7fed`. Full-display pixel screenshots across all three connected displays proved one current-Space Chrome legend per display with `Reload current tab` on Corsair 1, `Close current tab` on Corsair 3, `Open DevTools` on Corsair 6, and the v1.0.151 (157) footer. The prior zero-HUD state was then restored and visually verified across all three displays. OBS++ recording mux PID 26937 and the Rekordbox sync watcher remained on their original work throughout installation and visual proof. Literal physical shortcut acceptance remains Ethan-owned.

## 2026-09-01 — Combine YouTube Scrub and Forward into a volume wheel chord

**Trigger:** Ethan asked to hold top-level Corsair 6 and 5 together, then use the wheel to raise or lower the currently playing YouTube video's volume, with matching HUD guidance.

**Finding:** Physical cell 5 previously emitted ordinary Forward immediately from Karabiner, so Agentic Mouse could not tell whether a later same-source cell-6 wheel ratchet should suppress that navigation. Cell 6 already carried a source-aware press/release lifetime and the established bridge already selected YouTube targets without focusing Chrome.

**Fix:** Route base-layer physical cell 5 press/release into Agentic Mouse and delay its ordinary auxiliary-button Forward click until an unused release. When the same source also holds cell 6, reinterpret accepted scrub ratchets as fixed YouTube volume steps: physical wheel up is +5 percentage points and physical wheel down is −5. A used volume ratchet suppresses both delayed Forward and cell 6's click-to-rewind; an unused button retains its old release action in either release order. Keep the VS Code cell-5 Better Git override unchanged. While cell 5 is held, update only an already-visible source Default legend with `YouTube Volume held` and `YouTube Volume + Wheel`, using the real printed scrub number for each mouse. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Keep the chord same-source and top-level only. Cell 5 alone must not consume ordinary wheel input; opposite mice must not combine; lifecycle teardown must clear both holds without synthesizing either release action; volume dispatch must remain fixed at ±5%, target only a genuinely playing YouTube video, preserve play/pause and focus, and drop rather than replay a ratchet when the bridge is unavailable. Tests pin both press orders, both release orders, old Forward and rewind behavior, source isolation, direction, exact Karabiner commands, bridge notifications, and dynamic HUD copy.

**Verification:** Focused Swift coverage passed 78 tests and the exact-device Karabiner generator suite passed all 17 tests. The complete clean gate passed 690 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, packaging/version contracts, shell syntax, and diff hygiene. The bridge's focused volume, scrub, speed-hold, VoiceInk finish, and watchdog suites passed; both extension scripts passed syntax checks; and its signed helper/native build completed. Developer-ID-signed Agentic Mouse v1.0.150 (build 156) is installed as main PID 15454 with executable SHA-256 `ae94a0dafff6c68da99b30269463191d8474831a0dc3e9948a1ffad701c6c87a`, CDHash `692079399dda76298bc807ae21e0148f4618a2d3`, Team ID `T34G959ZG8`, Accessibility granted, the audited iCUE SDK loaded, and exclusive mode-0600 command-socket ownership. Its matching signed runtime supervisor is enabled as PID 15459 with executable SHA-256 `298d8c8d03432979c6daaa3a5903f4b90d889dcf40c59eb21ebb3f50d0efb18d`, CDHash `e87222bc3f5d57ba169cb5c5e72831e2a99b6024`, and the same Team ID. The embedded iCUE SDK and live config remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe` and `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`; the live Karabiner hash changed deliberately from `9b2dfb6498d9e0d653200d7ccaa22fc03aaab6f99506a25e7ff4ec34759ead68` to `b2a3eea496fdbe7620ad5e975f1434be21308765d2fd8fd846395453c90e7fed` while preserving all three non-Agentic rules. Direct HUD captures and full-display pixel screenshots across every connected display's current Space proved one v1.0.150 Corsair legend per display with `YouTube Volume held` on cell 5 and `YouTube Volume + Wheel` on cell 6; the pre-install hidden-HUD state was restored without emitting Forward or changing YouTube volume. The matching signed YouTube bridge helper is installed as PID 27871 with executable SHA-256 `6d23acef78228cb6a3ad7852e9ac96c02567e640f6d24c53bfe4e85bc34ec6f2` and CDHash `18b3002d3190c5e42eba8bfd64732bc32a5fc132`. Chrome's agent security policy blocked opening `chrome://extensions`, so Ethan must manually reload the existing unpacked extension before the new background/content-script volume route is live. Literal physical volume direction, five-point cadence, and release suppression remain Ethan-owned acceptance after that reload. OBS++ recording mux PID 26937 and the Rekordbox sync watcher remained on their original work throughout installation and visual proof.

## 2026-09-01 — Observe Screenshot selections before the native overlay consumes them

**Trigger:** Ethan reported that installed build 154 still saved a selected-area screenshot but left the Default HUD on `Screenshot`, so the next rapid double-press started another capture instead of showing and performing `Screenshot · 2× Paste`.

**Finding:** The path-owned paste state was correct after saved-file resolution, but build 154 still depended on `NSEvent.addGlobalMonitorForEvents` to decide whether the native selection completed. The Screenshot overlay can consume the successful selection's AppKit global mouse-up as well as its drag events. Public `CGWindowList` polling then observed the overlay disappear with no recorded mouse-up, classified the real capture as cancellation, and never entered saved-file resolution even though macOS wrote the PNG.

**Fix:** Observe left mouse-down, drag, mouse-up, and Escape with a short-lived listen-only Core Graphics session event tap at the head of the event stream. Keep the existing public `screencapture` window poll for external cancellation and retain the exact 60-second saved-file resolver, path-owned HUD state, same-source double-press classifier, short restoring pasteboard lease, and current-Space HUD reattachment. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Never restore AppKit's global event monitor for this lifecycle or infer successful capture solely from the overlay disappearing. The event tap must remain listen-only, bounded to the active interaction, and cover every selection boundary without swallowing input.

**Verification:** The focused Screenshot suite passed 24 tests without compiler warnings, including the listen-only tap's exact event mask and the existing moved mouse-up, cancellation, path retention, double-press paste, clipboard restoration, and VoiceInk-wins cases. The complete clean gate passed 682 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, packaging/version contracts, and shell syntax; the updated `configure-mice` skill passed validation. Developer-ID-signed Agentic Mouse v1.0.149 (build 155) is installed as main PID 75635 with supervisor PID 75675, executable SHA-256 `d74cc2a10a383480c80730fea768dc01480ebeaccbd1ec4685d19d4e91699b6b`, CDHash `717f773edcddb3891b9096bd5dc10dd6aef42003`, Team ID `T34G959ZG8`, Accessibility granted, the audited iCUE SDK loaded, and exclusive mode-0600 command-socket ownership. The embedded iCUE SDK, live config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`, and `9b2dfb6498d9e0d653200d7ccaa22fc03aaab6f99506a25e7ff4ec34759ead68`. A live native drag created exactly one new path-owned PNG; full-display pixel captures then showed `Screenshot · 2× Paste` on one current-Space Corsair HUD per connected display. Ethan physically rapid-double-pressed and pasted the retained screenshot three times, confirming the real mouse path no longer starts another capture. The pre-install zero-HUD state was restored, the blank TextEdit test document was closed, and OBS++ recording mux PID 26937 remained on the same file throughout. The exact prior build is preserved at `Rollbacks/AgenticMouse-v1.0.148-build154-before-v1.0.149.app`, with the replaced application also recoverable from Trash.

## 2026-09-01 — Make Keys media navigation one action per wheel ratchet

**Trigger:** Ethan asked to turn Keys mode's direct Next Track button into a two-way held-wheel control: physical wheel up for Next Track and physical wheel down for Previous Track, using the existing ratchet debounce.

**Finding:** Keys cell 9 previously emitted `scan_next_track` directly from Karabiner on button press. Adding a wheel route only inside Agentic Mouse would therefore skip once on press before the user moved the wheel. Both exact-device mode transports already preserve the cell's press/release lifetime, so the direct consumer-key output can be removed and the same shared `WheelChordStateMachine` can own media dispatch.

**Fix:** Keys physical cell 9 now arms `Tracks + Wheel` until release. The fixed 80 ms leading-edge filter collapses duplicate raw events from one detent without extending the window, allowing later ratchets during the same hold and immediate direction reversal. The normalized Quartz direction is deliberately inverted only at the media resolver because both accepted mouse routes deliver a physical upward ratchet as `.down`: physical up sends the native Next Track consumer key and physical down sends Previous Track. A wheel-free click sends one Next Track on the real physical release; any observed wheel input suppresses that click action, and teardown clears the chord without impersonating a release. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Keep this inside Keys mode on canonical cell 9 for both exact mice. Do not restore a press-time Next Track output, change another wheel family's polarity or cadence, alter the physical-cell crosswalk, or add an iCUE transport. Generated Karabiner must send only the existing source-specific press/release command for this cell while Keys is active.

**Verification:** The focused suites passed 15 Swift tests, including both native consumer-key cycles, exact Keys press/release arming, no direct Keys action, fixed-window duplicate filtering, a later same-direction ratchet, and immediate reversal. The complete clean gate passed 681 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, packaging/version contracts, and shell syntax; the updated `configure-mice` skill passed validation. Developer-ID-signed Agentic Mouse v1.0.148 (build 154) is installed as main PID 428 with supervisor PID 448, executable SHA-256 `f697b4c0af5ea84e51f646018f0ef5a3d3eebd8823cdc681528b2964f947a347`, CDHash `48d2a5a39ee029fd7f9e3c92f190d1696e433813`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, and exclusive command-socket ownership. The embedded iCUE SDK and live config remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe` and `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`. The live Karabiner hash changed deliberately from `987b071fa392851b0cf7ed0efd6675d09aed50b1456db0e745291e4899852920` to `9b2dfb6498d9e0d653200d7ccaa22fc03aaab6f99506a25e7ff4ec34759ead68`; its six Agentic Mouse rules match the generated runtime and its three non-Agentic rules remain byte-equivalent. The exact prior app and Karabiner file are preserved under `Rollbacks/`, and the replaced app is recoverable from Trash. OBS++ recording mux PID 56552 remained active on the same file throughout. That historical acceptance covered only the wheel directions and cadence; the later wheel-free Next Track click uses the same native consumer-key executor and requires its own installed physical acceptance.

**2026-09-02 click follow-up verification:** Focused release, teardown, and media-state tests passed, then the complete clean gate passed 700 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, packaging/version contracts, and shell syntax. The updated `configure-mice` skill passed validation. Developer-ID-signed Agentic Mouse v1.0.158 (build 164) is installed as main PID 72080 with supervisor PID 72096, executable SHA-256 `5beaefd2b176f735e0dd4561d21f3ed2858b254ac190af30c5dccb7b8a3d30a0`, CDHash `648c7ef09b29f08d8dc0b1eee2bcbac8afdac299`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, and exclusive mode-0600 command-socket ownership. The embedded iCUE SDK and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe` and `b2a3eea496fdbe7620ad5e975f1434be21308765d2fd8fd846395453c90e7fed`. The prior signed app is preserved at `Rollbacks/AgenticMouse-v1.0.157-build163-before-v1.0.158.app` and the replaced bundle remains recoverable from Trash. Literal click acceptance remains Ethan-owned: enter Keys and click physical cell 9 once for exactly one Next Track, then use the wheel and confirm release adds no second skip.

## 2026-08-31 — Keep selected-area Screenshot path-owned until explicit paste

**Trigger:** Ethan reported that VoiceInk could replace the pasteboard between a selected-area capture and the Screenshot button's rapid double-press paste. He also reported that externally dismissing the native crosshair could leave the HUD stuck in its capture state. Physical use of v1.0.146 then proved that dragging a selection did not arm paste at all: rapid double-press started another capture.

**Finding:** The native Shift-Command-4 interaction saves the authoritative image to the configured Screenshot directory, so keeping a screenshot resident on the general pasteboard after capture unnecessarily competes with VoiceInk. Arbitrary macOS apps still accept an image at the current cursor through Command-V rather than through a universal direct file-insertion API, so the correct boundary is a short pasteboard lease at the moment of paste, not no pasteboard use at all. A plain click without pointer movement dismisses the native crosshair without writing a file. The macOS overlay can consume global selection events, so requiring an observed AppKit drag event misclassified real captures as cancellation; the later build-154 learning above supersedes this section's earlier assumption that AppKit would always deliver mouse-down and mouse-up. The public `CGWindowList` owner `screencapture` exposes the bounded interaction while it is active. Live v1.0.145 verification also proved that closing the native overlay can strand fully rendered HUD panels on stale display Spaces even when their model remains active.

**Fix:** Snapshot the configured Screenshot directory before capture, resolve and retain the exact new saved image path without changing the pasteboard, and on rapid double-press snapshot every current pasteboard item before installing the exact file URL, original image representation, TIFF, and a private ownership marker. Send one process-targeted hardware-shaped Command-V to the then-frontmost app, then restore the old pasteboard after 250 ms only while the marker and change count still own it; a newer VoiceInk, user, or application write wins. Repeated screenshot pastes share the pre-first-paste snapshot. Classify an unmoved mouse-down/up as cancellation, any moved mouse-down/up or delivered drag event as completion, and Escape as cancellation while retaining the original 60-second saved-file resolver for a real selection. When the native overlay ends, recreate only explicitly active HUD presenters immediately and once after 500 ms so their panels reattach to every current display Space. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Do not take a second screenshot, hold the screenshot on the general pasteboard between capture and paste, restore over a newer clipboard write, require the native overlay to expose intermediate global drag events, infer completion from mouse-up without comparing its position with mouse-down, shorten the real capture's slow-destination allowance, or treat AX window counts/direct captures as current-Space visibility proof. Hidden legends must remain hidden when the screenshot overlay closes.

**Verification:** The corrected complete clean gate passed 677 Swift tests, including 23 Screenshot controller tests with the exact mouse-down/moved-mouse-up/no-drag-event regression, plus six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, both Karabiner lints, packaging/version contracts, and shell syntax. The updated `configure-mice` skill passed validation. Developer-ID-signed Agentic Mouse v1.0.147 (build 153) is installed as main PID 59772 with supervisor PID 59782, executable SHA-256 `50743507569075d7411861373c821216f31b2609c6220e5a64fb9c94e1beb52a`, CDHash `6c4f2650340092f4c05d1b5e8143bc7e5c4105f7`, Accessibility granted, iCUE connected, self-recovery enabled, and exclusive mode-0600 ownership of the command socket. Its embedded iCUE SDK, live config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`, and `987b071fa392851b0cf7ed0efd6675d09aed50b1456db0e745291e4899852920`. A live native drag produced one new path-owned PNG, proving the installed lifecycle reached saved-file resolution instead of treating the selection as cancellation. The first synthetic selection was clipped to 4×2 pixels on the negative-coordinate Built-in display, so its TextEdit paste was not visually distinguishable; a second attempt was invalidated and stopped when Ethan's live focus moved to Chrome. Literal physical double-press paste remains Ethan-owned acceptance rather than a claimed visual success. Both task-created screenshots were moved recoverably to Trash, all Screenshot UI was dismissed, the disposable TextEdit document was closed without saving, the initial zero-HUD state was restored, and OBS++'s active mux remained PID 56552 throughout. The exact prior build is preserved at `Rollbacks/AgenticMouse-v1.0.146-build152-before-v1.0.147.app`, with the replaced application also recoverable from Trash.

## 2026-09-01 — Swap Utility Zoom and manual app selection

**Trigger:** Ethan asked to exchange the Utility `Zoom + Wheel` and `Choose App Specific` controls.

**Finding:** Both exact mice derive Utility actions and legends from one canonical `PhysicalCell` map. Zoom occupied canonical cell 2 while the manual app selector occupied canonical cell 11; changing the canonical aliases moves behavior, HUD labels, and both device-number translations together without changing either mouse transport.

**Fix:** Put `Choose App Specific` on Utility cell 2 and `Zoom + Wheel` on Utility cell 11. Preserve Zoom's existing wheel polarity and keep top-level cell 2's separate current-frontmost-app behavior unchanged. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Keep this as a Utility-only position swap. Do not change the physical-cell crosswalk, top-level current-app entry, app-child exit cells, Zoom direction, exact-device transports, or Karabiner configuration.

**Verification:** The focused Mode Picker suite and the complete 677-test Swift gate passed. Installed v1.0.147 contains the shared canonical swap; the live config and Karabiner file remained byte-identical because Utility semantics are owned by Agentic Mouse after the existing cell transport reaches the active mode.

## 2026-08-31 — Distinguish Hue animation owners before adding Extra Utilities

**Request:** Add Stop Hue animations, Disco, and a tasteful slow palette fade to Extra Utilities. The proposed canonical cells 4/5/6 remain unapproved; no lighting commands, source implementation, or mapping installation occurred during this investigation.

**Finding:** The Mini's recent implementation lives in its `hue-tap-dial` skill scripts: `dj-chase.py`, `auroral-substorm.py`, `uv-mineral-cabinet.py`, and `flame-tests.py`. Read that skill's current `PREFERENCES.md`, not only its older scene tables: the DJ Chase was explicitly calmed after feedback by reducing brightness contrast, moving every two beats, and replacing instant attacks with fades. Slow animations use distinct multi-colour palettes, long transitions, and a changed spatial arrangement on later laps. The fixed-tempo chase does not detect music beats.

**Stop boundary:** The existing `hue-vibes-mcp` `stopAnimation()` aborts only an in-memory controller in that individual MCP process. Separate MCP processes were running on both the MacBook and Mini; standalone Python animation scripts are another independent owner. Clearing bridge-native effects alone cannot cancel later writes from those producers. There is no verified fleet-wide stop command to call unchanged. Implement and verify producer cancellation before claiming all animations stopped; do not kill general-purpose Python/Node processes or permanently disable unrelated Tap Dial schedules.

**Transport boundary:** Philips explicitly advises against continuous fast REST updates for entertainment effects; use the Entertainment API for that use case, or deliberately choose bridge-native dynamic palettes with their more limited motion. See https://developers.meethue.com/new-hue-api/. The inspected Home zone has 12 members, while the existing Entertainment area has 10 channels. Neither inspected `.hue-config` contained an Entertainment client key. Those are setup facts, not permission to modify the area or pair a new client without the required interaction.

**Guard:** Hue room-light utilities are separate from retired Hue-to-mouse mirroring. Keep bridge keys, endpoints, and resource IDs outside the public repo. Stop should stop current animation while preserving power, not black out the room or disable future intentional dial presses. Preserve the user's existing dial palettes and energy ladder. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

## 2026-08-30 — Deliver Codex Voice Mode as exact-device native keyboard input

**Trigger:** Ethan pressed Razer printed 10 in Codex mode and nothing happened, despite the prior synthetic Hyper-F17 diagnostic appearing to work.

**Finding:** Razer printed 10 correctly reached shared physical cell 12, but the installed v1.0.142 route sent a PID-targeted synthetic Hyper-F17 event. That controlled test did not reproduce the real Electron global-shortcut path. ChatGPT registers `realtimeVoice` as a main-process global shortcut and accepts native keyboard input, while Quartz and System Events delivery are ignored. The first native Karabiner attempt still failed because it emitted ANSI V: Ethan's `DVORAK - QWERTY CMD` layout maps semantic V to the ANSI period position whenever Command is not held, so ANSI V produced Control-Shift-period instead of Control-Shift-V. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Fix:** Keep Ethan's existing Control-Shift-V `realtimeVoice` binding unchanged. While an exact Corsair or Razer source owns an active Codex page, emit ANSI `period` with Control and Shift directly from Karabiner and send `selectNative` separately to Agentic Mouse for HUD feedback. Allow the native route only for manual Codex selection or for automatic app selection while ChatGPT is frontmost; every manually selected non-Codex page keeps the ordinary cell action.

**Guard:** A PID-targeted synthetic shortcut test is not physical proof for an Electron global shortcut. Keep the exact-device, unlocked-session, active-page, app-selection, and frontmost-app gates in the generated rule. Preserve the Dvorak position explicitly in generator tests, ensure the app-specific rule precedes the excluded base route, and retain the repair marker until Ethan confirms one literal Razer or Corsair press opens Voice Mode.

**Verification:** The complete corrected gate passed 668 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, packaging/version contracts, shell syntax, and strict Developer-ID signing. Agentic Mouse v1.0.143 (build 149) is installed as PID 25886 with Accessibility trust, the command socket, the bundled iCUE SDK, and the active OBS recording preserved. The corrected generated and live Karabiner rules contain the exact Razer `key_code: 0` to ANSI `period` plus Control-Shift route, and the live configuration hash is `987b071fa392851b0cf7ed0efd6675d09aed50b1456db0e745291e4899852920`; the live installer preserved all three non-Agentic rules. Literal physical acceptance remains pending.

## 2026-08-29 — Invoke Codex Voice Mode through its app-scoped command

**Trigger:** Ethan reported that the Codex Voice Mode mouse button still did nothing and asked whether the current Codex app finally exposes a voice shortcut.

**Finding:** ChatGPT 26.825.41651 exposes two distinct commands. The official configurable desktop hotkey is `realtimeVoice`, currently still Control-Shift-V in `~/.codex/keybindings.json`; `composer.startVoiceMode` is the app-scoped command. Agentic Mouse's complete hardware-shaped ANSI-V lifecycle and macOS System Events both left Codex inactive, so the OS-global Electron listener does not accept those automated input paths. With `composer.startVoiceMode` bound additively to Hyper-F17, the same PID-targeted key cycle immediately changed Codex's exact Accessibility state from inactive to `Stop voice chat`, and a second cycle stopped the test session. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Fix:** Preserve Ethan's normal Control-Shift-V `realtimeVoice` shortcut for physical keyboard use. Reserve Hyper-F17 for the app-scoped `composer.startVoiceMode` command and dispatch it directly to the running ChatGPT PID, using the same proven transport as the existing Voice Mic and Reasoning Effort commands. Voice Mode no longer needs ChatGPT frontmost and does not send a global chord that could leak into another app.

**Guard:** Do not infer that an official OS-global shortcut accepts synthetic input merely because a physical key works. Do not remove or replace Ethan's normal global shortcut, restore the failed Quartz/System Events Control-Shift-V path, create a plain chat first, or use broad Accessibility presses. Keep the exact additive binding and both PID-targeted event phases under test; retain the Voice Mode repair marker until Ethan physically accepts the installed build.

**Verification:** The live additive binding started Voice Mode without restarting ChatGPT, exposing one exact enabled `Stop voice chat` control; the second toggle removed that control and restored the inactive state. The complete clean gate passed 667 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, packaging/version contracts, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.142 (build 148) is installed as PID 82088 with executable SHA-256 `9b25a2ddc247ffbb561a597e9cb715d25ce9890db2e8393ca6e15a03783263cb`, CDHash `a1c5f517d38fa00b269a1e3414f733e6c2e4661b`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, self-recovery enabled, exact mode-0600 command-socket ownership, and no leftover HUD windows. The embedded iCUE SDK, live Agentic Mouse configuration, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`, and `b8a0048a76dda9aa03e38aeb538da4346d465428d078f7eeca7593c264698bbd`. The active OBS recording remained on the same mux process throughout. The exact prior app is preserved at `Rollbacks/AgenticMouse-v1.0.141-build147-before-v1.0.142.app`, and the replaced app is recoverable from Trash. Literal physical mouse acceptance remains Ethan-owned.

## 2026-08-28 — Prefix the Keypad title with its editing controls

**Trigger:** Ethan wanted the Keypad footer to identify its Space and Backspace controls at a glance before he read the mode title.

**Finding:** The footer only said `KEYPAD MODE`. Space and Backspace were present in cells 11 and 12, but the footer did not visually distinguish the editing mode from the other mouse modes.

**Fix:** Prefix the existing title with the native `space` and `delete.left` SF Symbols, in that order, using the existing Keypad accent and keeping the decorative symbols out of the accessibility label. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Keep this change presentational. Cell 11 remains Space, cell 12 remains tap Backspace and hold Return, and the footer icon order remains Space then Backspace before `KEYPAD MODE`.

**Verification:** The focused AppKit HUD suite passed eight tests, and the complete clean gate passed 657 Swift tests, six Musixmatch extension tests, six VS Code bridge tests, 17 Karabiner generator tests, generator freshness, both Karabiner lints, packaging/version contracts, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.139 (build 145) is installed as main PID 5520 with Accessibility trust, command-socket ownership, iCUE connected through the embedded SDK, and the prior config, Karabiner rules, and VS Code keybindings byte-identical. Full-display pixel captures proved the new Space, Backspace, and `KEYPAD MODE` footer on the current AVT GC553G2, Built-in Retina Display, and LS27A800U Spaces; a second three-display capture proved the Keypad HUD closed again afterward. The active OBS recording remained uninterrupted. The exact prior app is preserved at `Rollbacks/AgenticMouse-v1.0.138-build144-before-v1.0.139.app`, and the replaced app is recoverable from Trash.

## 2026-08-27 — Keep ordinary action feedback inside the user's legend state

**Trigger:** Ethan double-pressed the top-level Screenshot button to paste the last Agentic Mouse screenshot. The paste succeeded, but its feedback unexpectedly opened the closed Default legend.

**Finding:** Screenshot copy, paste-queued, pasted, and failure callbacks sent feedback directly to the shared `AppKitModeHUDPresenter`. `flashFeedback` always reconciled panels with `show: true`, even after the Default coordinator had marked its legend closed. The same top-level bypass existed for a Horizontal Scroll posting failure, and delayed app-mode feedback could arrive after its owning page had closed.

**Fix:** Route every Screenshot result and the top-level Horizontal Scroll failure through the source's `DefaultMapHintCoordinator`, which accepts ordinary feedback only when that source's Default legend is already open. Ignore ordinary `flashFeedback` when the presenter's model is inactive, and require the delayed iPhone Mirroring verification to still belong to the same active source, app-specific page, and target before showing it. Keep deliberate system/readiness problems on the standalone problem path because they report that mouse input itself is unavailable. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** A successful or failed top-level action may update an already-open Default legend but must never open one. A delayed mode result must verify its current page and target before touching the HUD. Preserve explicit user visibility as the single source of truth; do not make `ModeHUDPresenting` feedback a second visibility controller.

**Verification:** The focused Screenshot, Default-map, and AppKit lifecycle suites passed 37 tests, including hidden-legend success/failure and inactive-presenter regressions. The complete clean gate passed 657 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, both Karabiner lints, packaging/version contracts, and shell syntax; the updated `configure-mice` skill passed validation. Developer-ID-signed Agentic Mouse v1.0.138 (build 144) is installed as main PID 99098 with supervisor PID 99112, stable Accessibility trust, command-socket ownership, and an active Unix connection to iCUE's live SDK server. Its executable SHA-256 is `cbd70376f5e7f2d7b528749738720e1a06686fce800f2a30495e7de5e2eae896`; the embedded iCUE SDK, live config, live Karabiner file, and VS Code keybindings remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`, `b8a0048a76dda9aa03e38aeb538da4346d465428d078f7eeca7593c264698bbd`, and `8d23c9fae7eb21104cda9203be4b95e2cebacfb08e708f806977dcb3720b60aa`. Full-display pixel captures of all three current Spaces plus Accessibility window count zero prove the pre-install closed legend state remained closed after replacement. The exact prior app is preserved at `Rollbacks/AgenticMouse-v1.0.137-build143-before-v1.0.138.app` and recoverably in Trash. Literal physical Screenshot double-paste acceptance remains Ethan-owned.

## 2026-08-25 — Start VS Code Terminal toggling with Hide

**Trigger:** Ethan reported that VS Code mode's Toggle Terminal control needed two presses before it began hiding and showing the integrated Terminal as expected.

**Finding:** VS Code's built-in Control-` toggle is focus-sensitive. When the Terminal is already visible but the editor has focus, the first toggle focuses the Terminal instead of hiding it, so the first physical mouse press appears to repeat Show and the second finally hides it.

**Fix:** Route the same shared VS Code cell 4 through the existing allow-listed VS Code Bridge. Start each extension-host session with the explicit `workbench.action.closePanel` Hide command, then alternate with `workbench.action.terminal.focus` Show and repeat. Keep one bridge-owned sequence shared by both mice and every automatic/manual VS Code-mode journey. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Do not restore Control-`, Command-J, synthetic keyboard delivery, user-keybinding edits, or separate per-mouse Terminal state. Accept only the exact `/terminal/toggle` URI while VS Code is frontmost; the first accepted press must Hide, the second must Show, and the third must Hide again.

**Verification:** The focused Swift and Node suites proved no keyboard fallback, the exact new URI, frontmost-only routing, and Hide → Show → Hide ordering. The complete clean gate passed 647 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, both Karabiner lints, packaging/version contracts, and shell syntax. Bridge v0.1.1 was installed and its `bridge.js` hash matched source. Developer-ID-signed Agentic Mouse v1.0.130 (build 136) passed strict verification and briefly ran with its stable Accessibility grant, exact command socket, supervisor, config, Karabiner rules, and iCUE framework preserved. The existing VS Code extension host had been running since before the update and rejected the new URI, while the live VS Code window had active working-tree and debugger/watchdog state; do not restart or reload that editor blindly. Agentic Mouse v1.0.129 (build 135) was restored so Toggle Terminal remains usable until Ethan safely reloads VS Code, after which v1.0.130 still needs its final live install and one physical Hide-then-Show acceptance.

## 2026-08-25 — Reattach HUD panels to the current macOS Spaces

**Trigger:** Ethan still could not see the Default legend after Accessibility and CGWindow inspection reported three Agentic Mouse panels and direct per-window captures showed fully rendered v1.0.128 content.

**Finding:** The panels existed but belonged to stale, non-current macOS Spaces. Full screenshots of all three currently visible displays showed no legend, and the CGWindow records lacked `kCGWindowIsOnscreen`. Toggling the Corsair Default legend off and on made one panel visible on the Samsung display, while the other two current display Spaces still had no legend. `.canJoinAllSpaces`, AX window counts, and direct window captures therefore do not prove that a HUD is visible in the user's current Spaces.

**Fix:** Observe `NSWorkspace.activeSpaceDidChangeNotification` in both AppKit HUD presenters. While the model remains explicitly active, discard the cached `HUDPanel` instances and recreate one panel per target display on a later main-queue turn, then repeat once after 500 ms so separate-Spaces-per-display transitions have settled. Hiding a HUD discards its panels and clears the active model first, so neither the immediate nor delayed Space reconciliation can reopen a legend the user closed. (Codex task: 01a03a49-d2a9-7d63-85c0-f74ef52aeeab)

**Guard:** Preserve the existing `.nonactivatingPanel`, click-through, status-bar-level, `.canJoinAllSpaces`, and full-screen auxiliary contract by recreating the same `HUDPanel` type. Treat full-display pixel evidence from every connected display's current Space as the visibility proof; AX counts and direct panel captures prove only that windows exist and render.

**Verification:** Three focused AppKit lifecycle tests prove that an active all-display legend replaces every visible panel after a Space-change notification, an explicitly hidden legend stays hidden after the same notification and delayed pass, and every recreated panel retains the non-activating click-through contract. Developer-ID-signed Agentic Mouse v1.0.129 (build 135) was installed as PID 83847 with supervisor PID 83890. Its status menu reported the exact Scimitar, iCUE connected, Accessibility granted, and self-recovery enabled; the process also had the bundled iCUE framework open. After the genuine-session input gate opened, one normal Corsair Default toggle logged a successful open. Full-display pixel screenshots then visibly proved one v1.0.129 legend on each current AVT GC553G2, Built-in Retina Display, and LS27A800U Space; the requested Horizontal Scroll + Wheel and Copy / Paste + Wheel positions were visible in every legend.

## 2026-08-25 — Restore attended Default HUD visibility after replacement

**Trigger:** Agentic Mouse input, iCUE, Accessibility, and its supervisor were healthy after the v1.0.128 replacement, but Ethan reported that no HUD was visible.

**Finding:** The signed app restart cleared the Default legend's intentionally in-memory visibility. Closing the stuck runtime coordinators and verifying zero windows proved the modal HUD was gone, but zero windows was the wrong handoff because Ethan had expected his persistent Corsair Default legend to remain visible. A direct source-specific Default toggle immediately created three 705×376 panels, and direct app-specific entry replaced them with three mode panels, proving the renderer and all-display presenter were healthy.

**Fix:** Restore the Corsair Default legend through its normal source-specific toggle command. A direct Chrome-mode entry then suspended it, and a normal source-specific Exit restored it automatically. Record visible source legends before future attended replacement and reopen exactly those legends only after the relaunched app passes its active-session input gate. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Default legend visibility is process-local by design and must never survive lock, sleep, or a user-session transition. For an attended signed replacement only, distinguish a healthy neutral app from the user's desired presentation state: read the pre-install source HUDs, preserve that intent outside the app process, restore it after readiness, and verify one panel per connected display. Do not claim a zero-window readback is correct merely because no mode is stuck.

**Verification:** Installed Agentic Mouse v1.0.128 (build 134) remained PID 54513 with supervisor PID 54524, iCUE connected, Accessibility granted, and the six-rule live runtime configuration intact. The direct Default toggle produced exactly three 705×376 panels at the three current display frames. Direct Chrome-mode entry suspended the Default panels and showed three mode panels. Source-specific Exit logged `default mouse map restored after runtime mode` and left exactly three Default panels visible with the neutral `Agentic Mouse` status item.

## 2026-08-25 — Install the complete runtime Karabiner artifact

**Trigger:** After the top-level wheel swap was installed, Agentic Mouse could open Codex, app-specific, and Keys HUDs but physical cell 10 could not dismiss them, making the live app appear dead.

**Finding:** The live install used the five-rule `Karabiner/generated/agentic-mouse.json` base export instead of the six-rule `agentic-mouse-runtime.json` artifact. The base export deliberately omits `Agentic Mouse — Modes (expiring, exact-device)`. Base entry commands therefore still opened HUDs, but every active-mode selection and the universal cell-10 Exit route were absent. Agentic Mouse itself, its supervisor, iCUE session, Accessibility permission, and command socket were all healthy. Karabiner CLI's `--list-system-variables` output does not expose custom variables created through `--set-variables`, so absence from that output was not evidence that an app coordinator had closed.

**Fix:** Restore the complete six-rule runtime artifact while preserving the swapped base rules and all three non-Agentic rules. Send idempotent close commands to both app coordinators before every live reload, independent of lease visibility. Make the live installer reject any candidate that does not contain exactly one runtime Modes rule. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Use `Karabiner/generated/agentic-mouse-runtime.json` for every live Agentic Mouse replacement. Never install the importable five-rule base artifact or infer custom lease state from `karabiner_cli --list-system-variables`. Require one runtime Modes rule, preserve the contiguous Agentic block and every non-Agentic rule, close both app coordinators before replacement, and read back the live rule descriptions plus the exact source-specific cell-10 close payloads.

**Verification:** The repaired live Karabiner file has SHA-256 `b8a0048a76dda9aa03e38aeb538da4346d465428d078f7eeca7593c264698bbd`, contains the locked-session sink, one runtime Modes rule, both VS Code rules, and both base rules, and preserves all three non-Agentic rules. Its Modes rule maps Corsair `keypad_0` and Razer `equal_sign` to canonical physical cell 10 close commands under their source-specific expiring leases. The installer probe rejected the five-rule base artifact without writing a backup, accepted the six-rule runtime artifact in dry-run mode, and all 17 generator tests plus both Karabiner lints passed; the updated `configure-mice` skill passed `quick_validate.py`. Installed Agentic Mouse v1.0.128 (build 134) remained PID 54513 with supervisor PID 54524; after the repair it reported zero HUD windows and the neutral `Agentic Mouse` status item. Literal physical open-then-exit acceptance remains Ethan-owned on each mouse.

## 2026-08-25 — Swap the two top-level wheel controls across both mice

**Trigger:** Ethan asked to exchange the existing top-level Copy / Paste wheel and Horizontal Scroll wheel positions.

**Finding:** These behaviors are shared canonical semantics, but their physical ownership is recorded in several layers: `PhysicalCell` aliases, the readable Default map, exact-device Corsair and Razer bindings, generated Karabiner output, HUDs, tests, public maps, project instructions, and the durable `configure-mice` reference. Changing only the app resolver or only Karabiner would leave the other layer advertising or arming the old control.

**Fix:** Canonical physical cell 1 (Corsair printed 1 / Razer printed 3) now owns `Horizontal Scroll + Wheel`. Canonical physical cell 4 (Corsair printed 4 / Razer printed 6) now owns `Copy / Paste + Wheel`. Preserve horizontal wheel up as right and down as left, clipboard wheel up as Paste and down as Copy, and keep all app-specific cell-4 overrides unchanged. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Guard:** Relocate the semantic ownership in both exact-device base adapters and every current mapping source together. Before replacing the live selected Karabiner block, send the app's idempotent close command to both source coordinators even when neither Karabiner lease is present, then verify the leases are clear: a file reload resets Karabiner's short mode variables immediately, so an app HUD can remain open after its lease disappears and cell 10 can no longer match the active Exit rule. During signed app replacement, use the exact `Quit Agentic Mouse` status-menu item; a generic AppleEvent Quit bypasses `disableForIntentionalQuit`, leaves the registered supervisor running, and relaunches the old app. Do not change the physical-cell crosswalk, iCUE transports, fixed 2,750 DPI, lighting, wheel polarity, horizontal magnitude, semantic debounce policy, Utility mappings, or app-specific child mappings. A source/build/install proves configuration only; literal acceptance of the new physical positions remains Ethan-owned.

**Verification:** The focused mapping, wheel, mode-picker, default-map, and Karabiner generator tests passed. The complete clean gate passed twice with 644 Swift tests, six Musixmatch extension tests, five VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness and lint, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene; the updated `configure-mice` skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.128 (build 134) is installed as main PID 54513 with executable SHA-256 `e7d8b8fb112eca935b02cd4f9cec52bcb4ace5cc34a42da54ae864b192fa796e`, CDHash `3a0c072d55d1eebe8184f522301db27bc7b13d18`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, and exclusive ownership of the mode-0600 Karabiner command socket. Its matching signed runtime supervisor runs as PID 54524 with executable SHA-256 `12b6e8cf55e4fcc594f6b354f3743a1b36065e0b8391d2ad001a85a126671d5f`. Live Karabiner readback proves canonical physical cell 1 routes to horizontal scroll and physical cell 4 routes to clipboard on both exact mice; all three non-Agentic rules were preserved byte-equivalently. The exact prior app is preserved at `Rollbacks/AgenticMouse-v1.0.127-build133-before-v1.0.128.app`, the replaced application is recoverable from Trash, and the prior live Karabiner file is preserved at `Rollbacks/karabiner-before-v1.0.128-wheel-control-swap.json`. The stuck Codex HUD was closed and verified absent. A final audit then caught an orphaned Corsair app-specific HUD with no remaining Karabiner lease; sending both exact source close commands removed all three overlay windows and restored the neutral status item. The installer now sends those idempotent close commands to both source coordinators before every live Karabiner reload, and the signed-install procedure now uses the exact status-menu Quit command so the supervisor cannot relaunch the replaced build. Literal physical acceptance remains Ethan-owned: on each mouse, hold top-level physical cell 1 and verify wheel up scrolls right and wheel down scrolls left, then hold physical cell 4 and verify wheel up pastes and wheel down copies.

## 2026-08-24 — Resolve YouTube scrub from physical ratchet direction

**Trigger:** Ethan physically reported that the installed YouTube Scrub wheel moved the video in the opposite direction from the ratchet.

**Finding:** `WheelChordDirection` represents the normalized Quartz delta sign rather than the direction Ethan feels. On both accepted mouse routes, a physical upward ratchet reaches `youtubeSeekAction` as `.down`; the original implementation treated `.up` as physical up and therefore reversed the live result.

**Fix:** Invert only `youtubeSeekAction`: normalized `.down` seeks forward five seconds and normalized `.up` seeks backward five seconds. Derive HUD feedback from the resolved action so the footer stays truthful.

**Guard:** Preserve physical cell 6, both-mouse parity, the fixed 80 ms leading-edge duplicate-burst filter, immediate reversal, exact five-second bridge notifications, target selection, focus, and playback state. Do not globally flip `WheelChordDirection` or change another wheel family.

**Verification:** All 25 focused wheel tests passed, including the inverted YouTube action and matching feedback copy. The complete clean gate passed 644 Swift tests, six Musixmatch extension tests, five VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness and lint, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene; the updated `configure-mice` skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.127 (build 133) is installed as main PID 28527 with executable SHA-256 `f5d87b1bde7cfba9f64e6bdb59ace3928ed159e273c8879866e0c13d7938420a`, CDHash `473840c0612bd6d865f2dd02c5419dd230458ec7`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, and exclusive ownership of the mode-0600 Karabiner command socket. Its matching signed runtime supervisor runs as PID 28545 with executable SHA-256 `cb99487b3413a2c0168572ffbe3567d15dd0463732cf84ea48673d96f3013b91` and CDHash `5b519420172dc97d61c79c4d59440d67c71ad44f`. The embedded iCUE SDK, live Agentic Mouse configuration, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`, and `efa14686651b1d551095294d17321f50247986cc757857245c63ba2dc8cd68d6`. The exact prior app is preserved at `Rollbacks/AgenticMouse-v1.0.126-build132-before-v1.0.127.app`, and the replaced application is also recoverable from Trash. Literal physical acceptance remains Ethan-owned: on each mouse, hold top-level physical cell 6 and verify wheel up seeks forward five seconds while wheel down seeks backward five seconds without changing Chrome focus or playback state.

## 2026-08-24 — Name the Codex chat wheel by its selection purpose

**Trigger:** Ethan said the Codex held-wheel control should be called `Chats Selection + Wheel` rather than `Chat History + Wheel`.

**Finding:** The control's behavior already selects the previous or next chat and does not present or inspect a history view. The old label described the underlying navigation concept rather than the action Ethan performs.

**Fix:** Rename only the user-facing control to `Chats Selection + Wheel` across the live HUD, public map, tests, repository instructions, and durable shared-mouse guidance. Preserve internal case names where they are implementation details.

**Guard:** Do not move physical cell 11, alter Option-Command-Left/Right, reverse the accepted wheel directions, change its fixed 80 ms ratchet reconstruction, touch iCUE/Karabiner, or rename unrelated history controls such as VS Code Cursor History.

**Verification:** The focused wheel, mode-picker, and Codex executor suites passed 116 tests. The complete clean gate passed 644 Swift tests, six Musixmatch extension tests, five VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness and lint, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene; the updated `configure-mice` skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.126 (build 132) is installed as main PID 19691 with executable SHA-256 `6a75fb3ededefe24cf74811c080801dfe78cad2d8af8109d74eb9db900ad93b9`, CDHash `16082b3e5c0ed51d4cf42166819af24b24c6072f`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, and exclusive ownership of the mode-0600 Karabiner command socket. Its matching signed runtime supervisor runs as PID 19754 with executable SHA-256 `581d3ad376542b6eb9e9a5960eb634b03223038dad821ea302e07a0acae550c4` and CDHash `ab151de0be7774e855ae914bf90cbd02b4bba3ad`. The embedded iCUE SDK, live Agentic Mouse configuration, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`, and `efa14686651b1d551095294d17321f50247986cc757857245c63ba2dc8cd68d6`. The exact prior app is preserved at `Rollbacks/AgenticMouse-v1.0.125-build131-before-v1.0.126.app`, and the replaced application is also recoverable from Trash. The rename changes presentation only; the existing physical behavior and transport remain unchanged.

## 2026-08-24 — Swap Codex Voice Mode with Reasoning Effort without changing their transports

**Trigger:** Ethan asked to exchange the existing Voice Mode and Reasoning Effort positions in Codex mode now that both exact mice share one semantic map.

**Finding:** Both the automatically detected Codex journey and the manually selected Codex journey already consume one `CodexMode.definition`. Reasoning Effort is a held-wheel control owned by `WheelChordControl`, while Voice Mode is a press action owned by `CodexModeAction`; swapping their physical cells therefore does not require an iCUE assignment, a new Karabiner transport, or separate Razer behavior.

**Fix:** Shared physical cell 4 (Corsair printed 4 / Razer printed 6) now owns `Reasoning Effort + Wheel`. Shared physical cell 12 (Corsair printed 12 / Razer printed 10) now owns `Voice mode`. Preserve every shortcut, process-targeting rule, verification path, wheel polarity, and debounce interval.

**Guard:** Never implement this as a Corsair-only or Razer-only change, duplicate the Codex definition, alter the Voice Mode shortcut, change the accepted Reasoning Effort direction, or move any other Codex control. Keep the Voice Mode repair marker until Ethan physically accepts it.

**Verification:** The complete clean gate passed 644 Swift tests, six Musixmatch extension tests, five VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness and lint, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene. The focused Codex-mode and wheel suites passed 99 tests after correcting one stale old-layout assertion, and the updated `configure-mice` skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.125 (build 131) is installed as main PID 97515 with executable SHA-256 `d86f65620afde85f32662bce5de097053d191d61d3db040675e023848e8daf42`, CDHash `b0db61cdfeb95c782da51f1ff8247a831cf7a16d`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, and exclusive ownership of the mode-0600 Karabiner command socket. Its matching signed runtime supervisor runs as PID 97576 with executable SHA-256 `7c8414611e11f53dbccc084d8b448b618486b2c0a3c663fa161b115b287ea2e9` and CDHash `936e2df21cd5404de7a942a5d86d31d3892429eb`. The embedded iCUE SDK, live Agentic Mouse configuration, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`, and `efa14686651b1d551095294d17321f50247986cc757857245c63ba2dc8cd68d6`. The exact signed v1.0.124 bundle is preserved at `Rollbacks/AgenticMouse-v1.0.124-build130-before-v1.0.125.app`, and the replaced application is also recoverable from Trash. Literal physical acceptance remains Ethan-owned: in Codex mode on each mouse, verify cell 4 arms Reasoning Effort + Wheel and cell 12 invokes Voice Mode.

## 2026-08-24 — Turn the Default YouTube action into a five-second held-wheel scrubber

**Trigger:** Ethan wanted the existing top-level YouTube button to behave like a video timeline wheel: hold it, ratchet forward or backward, and move exactly five seconds per physical detent.

**Finding:** Physical cell 6 already had a strict cross-device semantic position and the app already reconstructed phase-free mouse ratchets. Replacing that path with browser keyboard events would lose background targeting and duplicate the VoiceInk bridge. The safe extension is one source-specific Karabiner press/release lifecycle, the existing app event tap, and two fixed no-payload bridge notifications.

**Fix:** Default physical cell 6 (Corsair printed 6 / Razer printed 4) now arms `youtubeScrub`. Wheel up/forward emits `com.ethansk.agenticmouse.youtube.seekForwardFiveSeconds`; wheel down/back emits the existing backward notification. Both use the fixed 80 ms leading-edge duplicate-burst filter, accept an immediate reversal, update only an already-visible Default legend, and remain inert while the session is locked. The bridge accepts only exact `+5` or `-5`, preserves its PiP/active/audible/recent target order, changes only the selected video timeline, clamps within zero and finite duration, and never focuses Chrome or changes play state.

**Guard:** Keep the action on canonical physical cell 6 for both mice and every ordinary app context. Do not turn it back into a release-only command, accept arbitrary seek values, synthesize Chrome shortcuts, remove duplicate-ratchet protection, or auto-show the legend from wheel feedback. A bridge-down ratchet remains edge-triggered and must be dropped rather than replayed later.

**Verification:** The complete repository gate passed 644 Swift tests plus all extension, bridge, generator, packaging, supervisor, shell, generated-freshness, and diff checks. Developer-ID-signed Agentic Mouse v1.0.124 (build 130) is installed at `/Applications/AgenticMouse.app`; its matching ServiceManagement runtime supervisor is enabled and running. The live selected Karabiner profile contains exact press/release `youtubeScrub` routes for Corsair keypad 6 and Razer key 4, while its three non-Agentic rules remain canonical-equal to the rollback. The embedded iCUE SDK and live Agentic Mouse configuration remain byte-identical. The updated Developer-ID VoiceInk bridge helper and native host are installed, the exact unpacked extension was reloaded, and Chrome reconnected to the new host. Literal physical acceptance remains Ethan-owned: on each mouse, hold the top-level button and verify one wheel-up detent seeks +5 seconds and one wheel-down detent seeks -5 seconds without changing Chrome focus or playback state.

## 2026-08-24 — Promote YouTube rewind to Default and move Intelligence on Demand into Utility

**Trigger:** Ethan uses the background YouTube five-second rewind much more often than Codex's global Intelligence on Demand window and asked to exchange their existing controls.

**Fix:** Keep one shared canonical map across both exact mice: top-level physical cell 6 (Corsair printed 6 / Razer printed 4) now sends one source-specific release command that asks the existing VoiceInk bridge to rewind the selected YouTube target without focusing Chrome. Utility physical cell 8 (printed 8 on both mice) now opens Intelligence on Demand through one complete hardware-shaped left-Option + Space lifecycle.

**Guard:** Swap semantic ownership, HUD copy, source actions, generated exact-device bindings, public documentation, tests, and durable mouse guidance together. Do not change the physical-cell crosswalk, iCUE transports, DPI, lighting, VoiceInk target selection, or either mouse independently. Top-level rewind must remain release-only and must not auto-show a hidden legend. Utility Intelligence on Demand must remain behind the unlocked-session and Accessibility gates.

**Verification:** Focused mapping, command-decoder, Utility executor, and HUD tests passed 111 Swift tests. The complete clean gate passed 637 Swift tests, six Musixmatch extension tests, five VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness and lint, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene; the updated `configure-mice` skill passed `quick_validate.py`. The signed-candidate workflow advanced and installed Developer-ID-signed Agentic Mouse v1.0.122 (build 128) as main PID 49457 with executable SHA-256 `b104d0caa3aecb67d1299b8aa367252da0d9858a237ad95fe8449f21059eb1a6`, CDHash `9b7a04b62f6dafc85637873ede2b126b62d50305`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, and exclusive ownership of the mode-0600 Karabiner command socket. Its matching signed runtime supervisor runs as PID 49484 with executable SHA-256 `7ded3a5f4dca84b4cecb0a880ebb05addc12d0b3469b7e4ca5a586a80039f211` and CDHash `f409d3171d43db3bf1f01dedfd31f4cd474b09a4`. The embedded iCUE SDK and live Agentic Mouse configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe` and `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`. The live Karabiner SHA-256 intentionally changed from `6d7fa44a06bcf7c060e61ff513ceecadc1dd7d90b2a66f3ac25e9dfb612c44d6` to `a35400421e750d888f7ff440a5b236e84cdfa34a7c3022c778f3321179d95ce6`; read-back proves all three non-Agentic rules stayed byte-equivalent and Corsair `keypad_6` plus Razer printed `4` both emit the strict cell-6 rewind command only after release. The exact prior app and Karabiner file are preserved in `Rollbacks/`. A supervised relaunch intentionally remains fail-closed until the first real unlocked-session input; do not replace that real-input proof with synthetic testing. Literal physical acceptance remains Ethan-owned: on each mouse, press top-level physical cell 6 and confirm the selected YouTube video rewinds five seconds without Chrome focus changing, then enter Utility and press physical cell 8 to confirm Intelligence on Demand opens once.

## 2026-08-24 — Promote Copy/Paste to Default and move Spaces into Utility

**Trigger:** Ethan uses Copy/Paste substantially more often than Space switching and asked to exchange their existing held-wheel controls.

**Fix:** Keep one shared canonical map across both exact mice: top-level physical cell 1 (Corsair printed 1 / Razer printed 3) now owns `Copy / Paste + Wheel`, while Utility physical cell 3 (Corsair printed 3 / Razer printed 1) owns `Spaces + Wheel`. Preserve the accepted physical wheel polarity: up pastes or moves one Space right; down copies or moves one Space left. Copy/Paste keeps discrete-ratchet debouncing, while Spaces retains its one-action-per-hold latch and observed active-Space feedback inside the visible Utility HUD.

**Guard:** Swap semantic ownership, HUD copy, source actions, generated exact-device bindings, docs, and tests together. Do not change iCUE neutral transports, DPI, lighting, the physical-cell crosswalk, or either mouse independently. A top-level clipboard failure must not open a hidden mode HUD, and Utility Spaces must never bypass its active mode lease.

**Verification:** The focused mapping and wheel suites passed 117 Swift tests plus 16 generator tests before the clean gate. The complete clean gate then passed 634 Swift tests, six Musixmatch extension tests, five VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness and lint, packaging/version contracts, runtime-supervisor packaging, and shell syntax; the updated `configure-mice` skill passed `quick_validate.py`. The signed-candidate workflow advanced and recorded Developer-ID-signed Agentic Mouse v1.0.121 (build 127), followed by a passing post-bump version test and packaging contract. It is installed as main PID 75955 with executable SHA-256 `98d1b43436c676ca87e1c112d3170fb0341c5ce06acac97611e474427809f8c2`, CDHash `8b7c1ad245959ab270017bd44e036d7c68940671`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, and exclusive ownership of the mode-0600 Karabiner command socket. Its matching signed runtime supervisor runs as PID 75991 with executable SHA-256 `6110b015746351627efae663e62f98d4b7d34f1139d57b525361c9eb65ba64bf` and CDHash `47b4563575b3f93a054710a4e7c918e63ef9b74c`. The embedded iCUE SDK and live Agentic Mouse configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe` and `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`. The live Karabiner SHA-256 intentionally changed from `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd` to `6d7fa44a06bcf7c060e61ff513ceecadc1dd7d90b2a66f3ac25e9dfb612c44d6`; independent read-back proves all three non-Agentic rules stayed byte-equivalent and both exact-device base cells now send the `clipboard` control. The exact prior app and Karabiner file are preserved in `Rollbacks/`. Literal physical acceptance remains Ethan-owned: on each mouse, hold top-level physical cell 1 and ratchet up/down for Paste/Copy, then enter Utility, hold physical cell 3, and ratchet up/down for one Space right/left before release.

## 2026-08-24 — Rebuild Codex Voice and queued Edit at observable boundaries

**Trigger:** Voice Mode and Edit Queued Message still did nothing in the current ChatGPT 26.818.61809 build, despite earlier transports reporting successful dispatch.

**Cause:** Voice still used a Dvorak-translated key code through System Events even though `realtimeVoice` is an OS-global Electron/Carbon accelerator registered by ANSI key position; it also had no Codex-owned completion observation. Edit repeatedly reread multiple cross-process AX attributes for thousands of Chromium nodes on the main actor, then searched the same large tree up to fifteen more times. A small popover window could sit beyond the shared traversal cap, making a visible queued row look absent while the HUD had no useful diagnostic stage. The first repair still compared a small focused-window Voice preflight against a broader postflight, treated capped scans like authoritative absence, and could spend the whole Edit budget reading irrelevant AX attributes before opening the row menu.

**Fix:** Deliver Voice Mode as one complete hardware-shaped Control-down, Shift-down, physical ANSI V (key code 9) down/up, Shift-up, Control-up lifecycle while ChatGPT is frontmost. Use the same finite AX scope, messaging timeout, element cap, and wall-clock budget before and after dispatch; inspect every non-minimized top-level Codex window for exact enabled pressable inactive controls (`Start voice chat`, `Start new voice chat`, `Resume voice chat`, `Open voice chat`) versus exact `Stop voice chat`, and confirm only an observed state transition from two complete scans. For Edit, de-duplicate nodes when enqueuing them, require the initial focused-window traversal to complete, read role and exact relevant labels before requesting frame/enabled/actions, reserve a separate popup budget, choose only the visually highest unambiguous exact Steer/Delete/Actions row, prefer an exact newly exposed `Edit message` control from a 6,000-element focused-window search, and search every other top-level window independently with a 1,500-element budget. Only one Edit journey may run; nested attempts preserve the original mouse owner, and the journey rechecks input and Accessibility authority before each AXPress and after each main-run-loop yield. Lock, sleep, mode exit, and teardown cancel all delayed Voice, Pin, and Edit work. Log only counts, stages, roles, and frames—never queued text.

**Guard:** Preserve Ethan's keyboard-shortcut file. Never read Codex AX state before the lock and Accessibility gates, compare unequal Voice scan scopes, treat a capped/cancelled traversal as an inactive state, claim Voice success from event posting, or claim Edit success from opening the actions menu. Never broaden Edit to substring labels, arbitrary menu items, coordinate clicks, ambiguous popovers, or a background queued row. Do not re-press an actions menu blindly when no exact Edit item was observed. Keep both repair markers until Ethan physically accepts the signed build on each mouse.

**Verification:** Two Claude Opus 5 review passes examined the actual implementation. Their final three blockers—nested Edit ownership, unequal Voice observation scopes, and eager Edit snapshot cost—were repaired before release. The complete clean gate passed 634 Swift tests, six Musixmatch extension tests, five VS Code bridge tests, 17 Karabiner generator tests, generated-source parity and lint, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene; the updated `configure-mice` skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.119 (build 125) is installed as main PID 92370 with executable SHA-256 `5aecbdafb0f1d38c40438e8a47a98d6a596b7748dc37af34534dc23260a4daed`, CDHash `433eeb6571706f7248a668e0c4441caacfc5b1ac`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, and exclusive ownership of the 0600 Karabiner command socket. Its enabled signed runtime supervisor runs as PID 92419 with executable SHA-256 `bdd53baf7d605e214eddbaa784d9aa40ad78dc4229b8c3e444ef14b66e65c942` and CDHash `57bcad36a999380286fdb682febed04dfe8408e0`. The embedded iCUE SDK, live Agentic Mouse configuration, live Karabiner configuration, and VS Code keybindings remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`, `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`, and `8d23c9fae7eb21104cda9203be4b95e2cebacfb08e708f806977dcb3720b60aa`. The exact signed v1.0.118 bundle is preserved at `Rollbacks/AgenticMouse-v1.0.118-build124-before-v1.0.119.app`. Literal physical Voice, Edit, Claude, and Quit App acceptance remains Ethan-owned.

## 2026-08-24 — Make Extra Utilities Quit App deliberate and one-shot

**Trigger:** Ethan restored the previously removed Quit App utility and explicitly placed it in Extra Utilities.

**Cause:** A repeatable Command-Q control can accidentally quit a chain of applications because the frontmost target changes after each successful quit. A force-quit or Agentic-Mouse-target fallback would also violate the normal app save/confirmation boundary.

**Fix:** Put Quit App on canonical physical cell 9 inside Extra Utilities. Resolve the actual frontmost external application at press time, exclude both Agentic Mouse's main and runtime-supervisor bundle identifiers plus the current PID, and deliver one normal Command-Q directly to that PID. Latch the request once per Extra Utilities visit; leaving and re-entering deliberately resets it. Reject an unexpected native Karabiner route before dispatch and without burning the retry latch.

**Guard:** Keep universal cell 10 as Exit and Organize Windows on cell 1. Never force quit, bypass save dialogs, activate a target, quit either Agentic Mouse process, accept a mismatched route as success, or emit a second quit during the same page visit. Source and installed tests do not replace literal physical acceptance on both mice.

## 2026-08-24 — Specialize Claude from observed Claude controls, not copied Codex commands

**Trigger:** Claude mode's generic starter map contained actions that did not match Claude, while Ethan wanted useful equivalents to Codex wherever Claude genuinely supports them.

**Cause:** Treating Claude as another generic browser-like Electron app made the HUD look populated but did not preserve Claude's actual menu accelerators or UI controls. A visually corresponding Codex card is not proof that Claude exposes the same command.

**Fix:** Give Claude one specialized definition shared by automatic and manual app-specific journeys. Keep Codex muscle-memory positions for Voice Mode, New Chat, Voice Mic, and Enter only where an equivalent is intended; use Claude's observed native Settings, New Conversation, Reload, Previous Tab, and Next Tab shortcuts plus exact enabled pressable Search, Sidebar, Voice, and Microphone Accessibility labels. Traverse only Claude's focused window through an index-based, identity-de-duplicated queue with a finite AX messaging timeout. Broad, missing, or ambiguous Accessibility matches fail closed and the failure message interpolates the real action title.

**Guard:** Preserve exits on physical cells 2 and 10 and keep both journeys on one source of truth. Never invent a Claude keybinding, reuse a Codex command identifier, or call an AXPress physically accepted until Ethan verifies the installed control.

## 2026-08-24 — Align equivalent Safari and Chrome actions without dropping Safari controls

**Trigger:** Ethan asked for Safari's app-specific buttons to occupy the corresponding Chrome positions wherever that made sense, while preserving Safari functionality.

**Cause:** Safari still inherited the generic Firefox/Opera browser grid. Its six Chrome-equivalent actions were scattered across different cells, and the recent Safari-only Web Inspector action occupied cell 12 even though Chrome already established DevTools on cell 3.

**Fix:** Give Safari one explicit `StandardAppMode` grid. Align Close Tab / DevTools / New Tab / Reload / Reopen Tab / Find Page with Chrome cells 1/3/5/6/11/12. Keep Safari's separate Previous/Next Tab controls on 4/7 and move Back/Forward to the remaining cells 8/9. Preserve cells 2 and 10 as Exit, every existing shortcut, the automatic/manual shared definition, and Firefox/Opera's original Downloads grids.

**Guard:** Align only genuinely corresponding actions. Do not delete Safari-only navigation, copy Chrome's YouTube-specific controls, duplicate the default Back/Forward transport as a new Chrome shortcut, alter iCUE/Karabiner/device transports, or create separate automatic and manual Safari maps. Web Inspector remains Option-Command-I dispatched to the running Safari PID; posting is not physical confirmation.

**Verification:** An independent OpenAI agent inspected the live Chrome/Safari definitions, durable rules, dispatcher, and tests and reached the same permutation; it found no safer higher-alignment pure reorder. Focused tests pin the complete ten-action Safari grid, every preserved key code/modifier, both printed mouse projections, both exits, the automatic/manual shared definition, exact Option-Command-I on cell 3, and Firefox/Opera isolation. The complete clean gate passed 610 Swift tests, six Musixmatch extension tests, five VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness/parity, both Karabiner lints, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene; the updated `configure-mice` skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.117 (build 123) is installed as main PID 17878 with executable SHA-256 `936f4532922b0bd294a5b0598120abdb1be04b5dafea5e41d4736c32e9f11686`, CDHash `e22a7cebd844fc317dca606a541bb6fd6265ee61`, Team ID `T34G959ZG8`, Accessibility trust, exclusive ownership of the 0600 Karabiner command socket, iCUE connected, and the embedded iCUE SDK preserved at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`. Its signed runtime supervisor is enabled and running as PID 17928 with executable SHA-256 `595fed2832138b78022bf55c8bff9431e13cf8649c1544625166a4163b696fd8`, CDHash `442664f2e4e7b502b499ce0cc91ae36d1592b601`, and Service Management parent build 123. The live Agentic Mouse config, Karabiner configuration, and VS Code keybindings remain byte-identical at SHA-256 `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`, `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`, and `8d23c9fae7eb21104cda9203be4b95e2cebacfb08e708f806977dcb3720b60aa`. The exact signed v1.0.116 bundle remains as rollback. Literal physical acceptance remains: exercise all ten Safari actions on each mouse through automatic Safari mode, sample the same page through Choose App → Safari, and confirm cells 2/10 exit without Safari losing focus or any action disappearing.

## 2026-08-24 — Tune Horizontal Scroll magnitude independently of ratchet filtering

**Trigger:** Ethan physically reported that Horizontal Scroll was much too slow in VS Code, Chrome, Firefox, and the AIMVS Timeline.

**Cause:** Every accepted physical detent emitted exactly one non-precise horizontal Quartz line unit. Chromium turns that into roughly 40 CSS pixels while Firefox derives line travel from local font metrics, so the same single-line output felt slow everywhere and particularly slow on the AIMVS Timeline. The separate 80 ms leading-edge filter correctly suppresses duplicate raw events from one physical detent and was not itself a movement-magnitude control.

**Fix:** Add the bounded `input.horizontalScrollLinesPerRatchet` setting with a normal-fast default of 4 and supported range 1...12. Multiply only the accepted axis-2 line delta by that setting, after the state machine has reconstructed the physical ratchet. Preserve the accepted direction and every unarmed or phased wheel/trackpad pass-through rule.

**Guard:** Never speed Horizontal Scroll by removing the discrete-ratchet filter, accepting momentum-phased input, changing physical direction, adding an AIMVS-only multiplier, or altering iCUE, DPI, or Karabiner mappings. Sanitize unsafe configured magnitudes back to 4, fail closed if an unsanitized value reaches the emitter, and pin both output magnitude and unchanged ratchet cadence in tests. Installation proves the configuration and event path, not physical feel across applications; Ethan owns that final acceptance.

**Verification:** Three focused output tests proved the default/custom line magnitude, accepted polarity, and fail-closed bounds; nineteen configuration tests proved lenient older-file decode, 1...12 customization, sanitization, and round-trip behavior; and all 25 wheel-state tests proved the unchanged 80 ms discrete filter, immediate reversal, phased pass-through, source ownership, and teardown. The complete clean gate passed 610 Swift tests, six Musixmatch extension tests, five VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness/parity, both Karabiner lints, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene. The updated `configure-mice` skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.116 (build 122) is installed as main PID 29451 with executable SHA-256 `32346d46b596a60dfbe05f8247ab91a0829b214e434bfd262f14658b22d10578`, CDHash `d9ff2c2f42a5259ac5e9f13aa16f56e9593ee259`, Team ID `T34G959ZG8`, Accessibility trust, exclusive ownership of the 0600 Karabiner command socket, and the embedded iCUE SDK loaded at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`. Its matching signed runtime supervisor is enabled and running as PID 29471 with executable SHA-256 `eecf34ce66eb78a261c2cb8908d24f4f79fcf325ae2f8bdcf4ed504a93c3d93d`, CDHash `311ff4a836f0e7b6a36775cbaa598b700270c5bd`, and Service Management parent build 122. The live 0600 configuration resolves `horizontalScrollLinesPerRatchet: 4` at SHA-256 `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`; the live Karabiner configuration and VS Code keybindings remain byte-identical at SHA-256 `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd` and `8d23c9fae7eb21104cda9203be4b95e2cebacfb08e708f806977dcb3720b60aa`. The exact signed v1.0.115 bundle and pre-setting config are preserved as rollback. Literal physical acceptance remains: hold top-level physical cell 4 on either mouse and compare deliberate ratchets in VS Code, Chrome, Firefox, and the AIMVS Timeline; confirm travel is normal-fast, direction is unchanged, each detent acts once, and ordinary wheel/trackpad input still passes through when unarmed.

## 2026-08-24 — Put Safari Web Inspector on shared app-specific cell 12

**Status:** The Web Inspector shortcut remains current, but the later Chrome-alignment entry above moves it from cell 12 to cell 3.

**Trigger:** Ethan asked Safari mode for a button that opens Safari developer tools.

**Cause:** Safari's data-driven browser starter grid already occupied every non-exit cell and used physical cell 12 for Downloads. The generic browser template had no Safari-specific way to prefer Web Inspector without also changing Firefox and Opera.

**Fix:** Replace only Safari's cell-12 Downloads action with `Open DevTools` and send Safari's native Option-Command-I Web Inspector shortcut directly to the running Safari PID. Keep Firefox and Opera Downloads unchanged. Both automatic frontmost Safari mode and manual Choose App → Safari continue to resolve the same `StandardAppMode` definition.

**Guard:** Preserve app-child exits on cells 2 and 10, handle only the press phase, keep release inert, and do not add iCUE, Karabiner, device-specific, focus-changing, or page-extension routes. Developer features must already be enabled in Safari; successful event dispatch is not proof that Web Inspector appeared.

**Verification:** The focused shared-map test proved that Safari alone replaces cell-12 Downloads with `Open DevTools` while Firefox and Opera retain Downloads, and the dispatcher test proved the exact Option-Command-I PID-targeted key cycle. The complete v1.0.116 clean gate and signed install receipt are recorded in the Horizontal Scroll entry above. Safari 26.5.2 has both Develop-menu and WebKit developer-extras preferences enabled on this Mac. Literal physical acceptance remains: enter automatic frontmost Safari mode and manual Choose App → Safari, press physical cell 12, and confirm Web Inspector opens without Agentic Mouse activating a different app.

## 2026-08-24 — Preserve native Screenshot saving while adding copy and double-press paste

**Trigger:** Ethan wanted the existing selected-area Screenshot to keep saving normally, also place the captured image on the clipboard, and rapid-double-paste it from the same side button. He also required the Default HUD card to expose the added behavior.

**Cause:** The accepted physical-cell-3 path intentionally emitted exact Shift-Command-4 and observed only mouse-up or Escape. That correctly preserved macOS's configured destination, sound, and floating thumbnail, but Agentic Mouse never identified the saved file, never owned a screenshot pasteboard item, and classified every later idle press as another capture.

**Fix:** Preserve exact Shift-Command-4 behind a bounded 280 ms same-source single/double classifier. Snapshot only macOS's configured Screenshot directory before capture; after selection completes, poll for one new image, prefer macOS screenshot metadata, fail closed on ambiguity, and copy the saved image as its native type plus TIFF. Remember only the resulting pasteboard change count. A rapid same-source double press sends one hardware-shaped Command-V while that item is still current; an external clipboard change makes the action unavailable instead of restoring stale data. A press while the crosshair is active still sends Escape immediately, and a double press while the native save is pending may defer only the paste until copying succeeds.

**Guard:** Do not replace the native flow with `screencapture`, take a second screenshot, request Screen & System Audio Recording, infer a file from its localized name alone, choose among ambiguous new images, restore a stale clipboard item, or combine presses from opposite mice into one double gesture. Lock, screen sleep, app teardown, and reload cancel the classifier, watcher, deferred paste, and exact capture. Keep the Default card truthful as `Screenshot`, `Cancel screenshot`, `Copying screenshot…`, or `Screenshot · 2× Paste`.

**Verification:** The final focused Screenshot suite passed 16/16 tests, including delayed single press, bounded same-source double recognition, cross-source isolation, native capture/cancel lifecycles, unique-file copying, deferred paste, pasteboard-ownership loss, ambiguity timeout, lock gating, cancellation, and all four truthful HUD states. The complete clean gate passed 602 Swift tests, six Musixmatch extension tests, five VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness/parity, both Karabiner lints, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene; the updated `configure-mice` skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.115 (build 121) is installed as main PID 4298 with executable SHA-256 `6a188aac0d401bc671756d08630208c48079ac908c874767284d297b503e6e8d`, CDHash `011ffe91e3c87988d2181506736456028efc6da7`, Team ID `T34G959ZG8`, Accessibility trust, exclusive command-socket ownership, and the embedded iCUE SDK loaded. Its matching signed runtime supervisor is enabled and running as PID 4323 with executable SHA-256 `16f88f93240998cfca4023c183f5b7657299791634edcc005a124532f40739c7`, CDHash `34679acc59cd50f07c57ec836018041c0fde68f8`, and Service Management parent build 121. The embedded iCUE SDK, live Agentic Mouse config, live Karabiner configuration, and VS Code keybindings remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`, and `8d23c9fae7eb21104cda9203be4b95e2cebacfb08e708f806977dcb3720b60aa`. The exact signed v1.0.114 bundle is preserved at `Rollbacks/AgenticMouse-v1.0.114-build120-before-v1.0.115.app`. Literal physical acceptance remains: on each mouse, press Screenshot once, select an area, verify the file saves and the HUD reaches `Screenshot · 2× Paste`, rapidly double-press to paste it once into a safe image target, and confirm one press still cancels an active screenshot crosshair.

## 2026-08-24 — Give Codex Chat History one step per physical ratchet

**Trigger:** Ethan physically confirmed that Codex Chat History works, then reported that consecutive same-direction ratchets were being treated like one continuing action. He asked for every ratchet to move exactly one chat up or down.

**Cause:** Chat History shared Reasoning Effort's sliding 150 ms quiet-gap coalescer. Every suppressed same-direction raw event restarted that gap, so a sequence of physical detents without a full 150 ms silence could collapse into one semantic history step.

**Fix:** Keep Chat History's accepted Option-Command-Left/Right transport and polarity unchanged. Give Chat History alone a fixed 80 ms leading-edge duplicate-burst filter: duplicate raw events from one detent are suppressed, but suppression does not extend the window, so each later physical ratchet can dispatch one history step. Keep Reasoning Effort and VS Code Cursor History on their sliding 150 ms quiet-gap reconstruction.

**Guard:** Do not globally change held-wheel cadence, reverse Chat History, alter Codex shortcuts, or touch iCUE and Karabiner for this repair. Pin the fixed policy in tests, prove a suppressed duplicate does not restart the window, and preserve immediate reversal. Installation is not physical acceptance of the revised cadence; test several same-direction ratchets during one hold and confirm each moves exactly one chat before clearing the outstanding check.

**Verification:** The focused wheel suite passed 25 tests, including the fixed 80 ms Chat History policy, a suppressed duplicate that does not restart the window, a later same-direction ratchet without a quiet gap, immediate reversal, and unchanged Reasoning Effort reconstruction. The complete clean gate passed 594 Swift tests, six Musixmatch extension tests, five VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness/parity, both Karabiner JSON lints, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene; the updated `configure-mice` skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.114 (build 120) is installed as main PID 4568 with executable SHA-256 `5e559bd998963cd27f3bccc8feddac89b8cbc50115a34cdb323f6321be63bedf`, CDHash `9dc29771106fe8bab459efb5d06a7392b0c005d2`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, and exclusive ownership of the 0600 Karabiner command socket. Its matching signed runtime supervisor is enabled and running as PID 4584 with executable SHA-256 `9317197e178b38b2e30f469b295937ca28efe6caabb9ddb4eed7ef449ebe196f`, CDHash `78a19be21412116a93270170a5ac8430374572e5`, and Service Management parent build 120. The embedded iCUE SDK, live Agentic Mouse config, live Karabiner configuration, and VS Code keybindings remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`, and `8d23c9fae7eb21104cda9203be4b95e2cebacfb08e708f806977dcb3720b60aa`. The exact signed v1.0.113 bundle is preserved in the task rollback directory. Literal physical acceptance remains: enter Codex mode, hold physical cell 11, use several consecutive same-direction ratchets, and verify each detent moves exactly one chat before release restores ordinary scrolling.

## 2026-08-24 — Distinguish physical wheel motion from normalized Quartz sign

**Trigger:** Ethan physically tested Codex `Reasoning Effort + Wheel` and reported that its increase/decrease directions were reversed.

**Cause:** The Reasoning Effort resolver treated `WheelChordDirection.up` as physical wheel-up. That enum names the normalized Quartz primary-axis sign. On Ethan's accepted Corsair and Razer wheel routes, the physical upward ratchet reaches the resolver as `.down`, so the direct mapping reversed the action Ethan felt.

**Fix:** Keep the user-facing contract intuitive: physical wheel up increases Reasoning Effort through the existing Hyper-F18 binding and physical wheel down decreases it through Hyper-F19. Implement that local conversion as normalized `.down -> increase` and `.up -> decrease`. Keep Chat History and every other wheel family unchanged because each has its own physically established polarity.

**Guard:** Never derive HUD or semantic direction from the `WheelChordDirection` case name without checking the control's physical contract. Pin the raw normalized input-to-action mapping and the resulting footer title in focused tests. Do not globally rename or flip `WheelChordDirection` to correct one family, and do not alter iCUE, Karabiner, or Codex's keyboard shortcuts for this fix. An installed build still needs one literal physical up/down check before the polarity is accepted end to end.

**Verification:** The focused 24-test wheel suite passed, including normalized `.down -> increase`, `.up -> decrease`, truthful footer copy, unchanged Chat History polarity, ratchet coalescing, and immediate reversal. The complete clean gate passed 593 Swift tests, six Musixmatch extension tests, five VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness/parity, both Karabiner JSON lints, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene. The updated `configure-mice` skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.113 (build 119) is installed as main PID 68431 with executable SHA-256 `fd22be74b75fa29c0cde4c2506bb622fb85ca27b46b5245702d62eaccea3d502`, CDHash `7a0dccf4ad1e74aa3cbaaf507fee6556580289fa`, Team ID `T34G959ZG8`, Accessibility granted, iCUE connected, exclusive command-socket ownership, and its matching runtime supervisor enabled and running as PID 68439. The embedded iCUE SDK, live Agentic Mouse config, live Karabiner configuration, and VS Code keybindings remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`, and `8d23c9fae7eb21104cda9203be4b95e2cebacfb08e708f806977dcb3720b60aa`. The exact signed v1.0.112 bundle is preserved in the task rollback directory. Literal physical acceptance remains: after real local input clears the intentional post-launch fail-closed gate, enter Codex mode, hold physical cell 12, ratchet upward once for one effort increase and downward once for one decrease, then confirm separated repeat ratchets and release restore ordinary scrolling.

## 2026-08-24 — Execute VS Code Cursor History through the command API

**Trigger:** Ethan physically tested signed Agentic Mouse v1.0.111 and reported that Cursor History was still exactly as broken as before. He asked to do the action more directly inside VS Code.

**Cause:** Both key-based repairs stopped at the wrong proof boundary. A complete target-PID Quartz modifier lifecycle can be constructed and posted successfully while Electron still does not resolve the intended VS Code keybinding. The later Hyper-key experiment was also unsuitable: it would have modified Ethan's normal keyboard shortcuts, and Control-Left/Right overlaps macOS Spaces. While investigating with two isolated VS Code processes, macOS also treated the identical bundle identifiers as one application for activation, which made System Events focus tests address the original process rather than the intended isolated one.

**Fix:** Bundle a minimal Agentic Mouse VS Code Bridge extension with one exact URI authority and only two Cursor History routes. Agentic Mouse requires an unlocked session plus a running, frontmost VS Code and opens `vscode://ethansk.agentic-mouse-vscode-bridge/cursor-history/back|forward` without activation. The extension rejects every other route, rejects a non-focused receiving window, and calls `vscode.commands.executeCommand('workbench.action.navigateBack'|'workbench.action.navigateForward')` directly. Wheel down remains Back, wheel up remains Forward, and the existing sliding 150 ms ratchet reconstruction remains the input boundary. Ethan's user keybindings are untouched.

**Guard:** Never restore a synthetic-key fallback for VS Code Cursor History or call a successful `CGEvent.postToPid` proof of editor navigation. Test the URI allow-list, lock/frontmost/focus failures, and unknown-route rejection. Then run a real VS Code extension-host test that opens A, B, A and proves Back changes A to B and Forward changes B to A through the actual built-in commands. A normal VS Code extension install and literal physical cell-6 wheel test remain separate evidence boundaries.

**Verification:** Five Node route tests, five Swift bridge tests, twenty application-shortcut tests, and twenty-four wheel tests passed. A real VS Code 1.133 extension-test host loaded the development extension, executed the handler against the built-in Back and Forward commands, observed A to B to A editor transitions, and exited zero. The complete clean gate passed 593 Swift tests, six Musixmatch extension tests, five VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness/parity, both Karabiner JSON lints, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene. The `configure-mice` skill passed `quick_validate.py`. The bridge VSIX 0.1.0 is installed in VS Code's normal extension directory, but the live VS Code process predates that installation and did not dynamically activate it; a safe user-owned VS Code reload remains required rather than interrupting the active editor. Developer-ID-signed Agentic Mouse v1.0.112 (build 118) is installed as main PID 33663 with executable SHA-256 `de4479eaf04482d071c160b19252fc1de446067b1b37bf4beb771a1abdba9b21`, CDHash `4fb756b0427b975631caecf863fdf6a203471bf4`, Team ID `T34G959ZG8`, Accessibility trust, exclusive command-socket ownership, iCUE connected, and the matching signed runtime supervisor enabled and running as PID 33694. The embedded iCUE SDK, live Agentic Mouse config, live Karabiner configuration, and Ethan's restored VS Code keybindings remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`, and `8d23c9fae7eb21104cda9203be4b95e2cebacfb08e708f806977dcb3720b60aa`. The exact signed v1.0.111 bundle is preserved in the task rollback directory. Literal physical acceptance remains: after reloading VS Code, enter VS Code mode, hold physical cell 6, ratchet down once for exactly one Back, ratchet up once for exactly one Forward, then use separated repeat ratchets and confirm ordinary scrolling resumes on release.

## 2026-08-23 — Preserve the full modifier lifecycle for VS Code Cursor History

**Status:** Superseded and physically disproven by the direct VS Code command-API route above. The wheel polarity and 150 ms ratchet reconstruction remain current; the target-PID keyboard transport does not.

**Trigger:** Ethan physically retested installed v1.0.110 and confirmed the prior Cursor History repair was still incomplete: only Back worked, and it arrived from the wheel direction intended for Forward.

**Cause:** The direction classifier and physical ANSI key positions were already correct. The remaining fault was the target-PID shortcut transport: it posted only the action key down/up with Control-Shift attached as flags. Electron did not observe a real Shift modifier transition, so the intended Control-Shift-Minus Forward chord degraded into Back while the separate Back chord did not resolve reliably. The earlier Dvorak-only diagnosis below was therefore incomplete.

**Fix:** Keep wheel up as Forward and wheel down as Back. Build one complete hardware-shaped modifier lifecycle for each VS Code Cursor History ratchet: Control down, optional Shift down, action key down/up, then modifier releases in reverse order. Post that entire lifecycle to the resolved VS Code PID so a manually selected VS Code page cannot leak the shortcut into another frontmost app. Preserve physical ANSI Quote for Ethan's Control-Apostrophe Back binding and physical ANSI Minus for VS Code's Control-Shift-Minus Forward binding. Do not alter his VS Code keybindings, iCUE profile, Karabiner rules, or another held-wheel family.

**Guard:** A multi-modifier app shortcut is not proven by attaching flags only to the action key, and successful `CGEvent.postToPid` creation is not proof that Electron accepted it. Pin the exact Control-only and Control-Shift event sequences in tests, keep the target PID and locked-session/Accessibility gates, preserve the 150 ms ratchet coalescer, and require literal physical Back/Forward acceptance after installation.

**Verification:** Focused verification passed 24 application-shortcut tests and 24 wheel-state tests, including exact modifier order, flags, timing, process targeting, direction mapping, coalescing, and fail-closed lock/Accessibility paths. The complete clean gate passed 592 Swift tests, six extension tests, 17 Karabiner generator tests, generated-source freshness/parity, both generated Karabiner JSON lints, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene; the updated `configure-mice` skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.111 (build 117) is installed as main PID 4846 with executable SHA-256 `9a6b72d9471f6a5452deb867ea3e0c72564fd7f050e711b1f0177c2e83318a40`, CDHash `545f1a2bd98e62d93f9c5f614eaffc4046731bee`, Team ID `T34G959ZG8`, Accessibility trust, exclusive command-socket ownership, and the embedded iCUE SDK loaded. Its matching signed runtime supervisor is running as PID 4863 with executable SHA-256 `ce7f07e29fb3dac2193b1c55a4ba56664b73ef7ad72a3f3a99c1008346aa3a97`, CDHash `950a74e138865884503f96a86f06706557f20373`, and Service Management parent build 117. The embedded iCUE SDK, live Agentic Mouse config, live Karabiner configuration, VS Code keybindings, and aggregate iCUE profile state remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`, `8d23c9fae7eb21104cda9203be4b95e2cebacfb08e708f806977dcb3720b60aa`, and `5089c37454fcd0d332dc3e60fd0085e30333d239825b46b3297b1d26dece8d6a`. The exact signed v1.0.110 bundle is retained in the task rollback directory. Literal physical acceptance remains: inside VS Code mode, hold physical cell 6, ratchet down once for exactly one Back, ratchet up once for exactly one Forward, use several deliberately separated ratchets without releasing, then release and confirm ordinary scrolling resumes.

## 2026-08-23 — Audit public claims against the installed system before publishing

**Trigger:** The public homepage and supporting documentation had drifted behind the installed Agentic Mouse build. Several visible button maps, the VoiceInk coalescing interval, keypad delivery method, Razer lighting description, and public-release wording no longer matched the source, generated rules, or physically verified boundaries.

**Fix:** Treat the installed signed app version, current Swift maps, generated Karabiner rules, live hardware record, and explicit physical-acceptance evidence as separate sources of truth. Correct every public surface together, including the interactive homepage, transport map, README, setup, architecture, limitations, mouse notes, and Karabiner guide. Clearly distinguish implemented, installed, physically accepted, and publicly downloadable states; the repository is source-available, but it currently has no signed or notarized public binary release.

**Guard:** Every mapping or transport change must re-audit `docs/script.js`, `docs/mouse-map.js`, `README.md`, `docs/MICE.md`, `docs/SETUP.md`, `docs/ARCHITECTURE.md`, `docs/LIMITATIONS.md`, and `Karabiner/README.md`. Never infer physical acceptance from tests or successful event posting, never present an experimental or retired transport as live, and rotate static-asset cache keys whenever published JavaScript or CSS changes.

**Verification:** Claude Opus 5 independently audited the public surfaces against current source and generated rules. The clean repository gate passed 589 Swift tests, six extension tests, 17 Karabiner generator tests, generated-source freshness and parity, both generated Karabiner JSON lints, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene. GitHub Pages built exact documentation commit `39aac3a6e926f3e2e03c5be5770d84cc2fca3c89`; live SHA-256 read-back matched the local `index.html`, `styles.css`, `script.js`, `mouse-map.html`, and `mouse-map.js` byte for byte. Personal-Chrome QA exercised all eleven current layers with 24 rendered cells each, both source views, the left-handed Razer arrow exception, desktop and 390-pixel mobile layouts, and both deployed pages with zero browser warnings or errors.

## 2026-08-23 — Consolidate Codex effort and chat navigation into held-wheel controls

**Status:** Superseded for Reasoning Effort polarity by the later 24 August physical-direction correction, and superseded for Chat History cadence by the one-step-per-ratchet correction above. The cell placement, Hyper-F18/F19 shortcuts, Chat History mapping, and Reasoning Effort's 150 ms ratchet reconstruction remain current.

**Trigger:** Ethan asked Reasoning Effort Up/Down to become one held-wheel Codex control and wanted the newly freed shared physical cell 11 to move backward or forward through Codex chats with Option-Command-Left/Right.

**Cause:** Codex mode spent two cells on separate immediate Reasoning Effort actions even though the shared wheel architecture already models bounded two-way controls. The freed cell had no semantic action, and routing it as an ordinary press would not preserve Ethan's established one-ratchet-per-step navigation convention.

**Fix:** Keep Reasoning Effort on shared physical cell 12 and resolve wheel up to the existing Hyper-F18 increase shortcut and wheel down to Hyper-F19 decrease. Put `Chat History + Wheel` on shared physical cell 11; wheel up sends Option-Command-Right to advance and wheel down sends Option-Command-Left to go back. Both controls use the same app-specific source ownership in automatic and manually chosen Codex mode, target the running Codex PID without activation, show direction-specific bottom-left HUD feedback, and coalesce a same-direction raw burst through a sliding 150 ms quiet gap while accepting immediate reversal.

**Guard:** Treat named Corsair/Razer cells as the shared canonical physical cell unless Ethan explicitly requests a hardware-specific divergence. Preserve Codex's existing keyboard shortcuts and the exact-device transport adapters; this change needs no iCUE or live Karabiner mutation. Clear each chord on release, app retarget, exit, lock, sleep, source loss, reload, and shutdown. Do not call event posting proof that Codex changed chat or effort state.

**Verification:** Focused mapping, wheel-state, and Codex-dispatch verification passed 106 tests. The complete clean gate passed 589 Swift tests, six extension tests, 17 Karabiner generator tests, generated-source freshness/parity, both generated Karabiner JSON lints, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene. The updated `configure-mice` skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.110 (build 116) is installed as main PID 3781 with executable SHA-256 `71205c8056b5fa6e545ed3559f2603b58cfae864f65cd167e5a90f15d29e900e`, CDHash `2fa3fd04fd6bdf59de0c33ad4ab680b296608d5d`, Team ID `T34G959ZG8`, Accessibility trust, exclusive command-socket ownership, and the embedded iCUE SDK loaded. Its matching signed runtime supervisor is running as PID 3811 with executable SHA-256 `c6137edf6662ed2ba9b689b46196278460e11f2ba20e51cbc8473a2a20bfa05a`, CDHash `db29e9026c4a50db562f5bc188560a1819cc925e`, and Service Management parent build 116. The live menu reports `Modes: ready`, iCUE connected, Accessibility granted, and self-recovery enabled. The embedded iCUE SDK, live Agentic Mouse config, live Karabiner configuration, and VS Code keybindings remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`, and `8d23c9fae7eb21104cda9203be4b95e2cebacfb08e708f806977dcb3720b60aa`. The exact signed v1.0.109 bundle is retained in the task rollback directory. Literal physical acceptance remains: in Codex mode on each mouse, hold physical cell 12 and ratchet up/down once for effort increase/decrease, then hold physical cell 11 and ratchet up/down once for next/previous chat; use separated repeat ratchets, release, and confirm ordinary scrolling resumes.

## 2026-08-23 — Fix VS Code Cursor History key positions and ratchet reconstruction

**Status:** Superseded in part by the later modifier-lifecycle finding above. The physical ANSI positions and 150 ms ratchet coalescer remain correct; the claimed target-PID key-down/up transport was not sufficient for Electron.

**Trigger:** Ethan reported that `Cursor History + Wheel` in VS Code moved Back on physical wheel-up while physical wheel-down did nothing. He required down to go Back, up to go Forward, and every deliberate ratchet during one hold to cause exactly one jump.

**Cause:** The shared wheel classifier was not inverted. Cursor History alone passed VS Code's Control-Apostrophe Back and Control-Shift-Minus Forward bindings through the active-layout semantic-character resolver. Under `DVORAK - QWERTY CMD`, that produced the wrong physical `KeyboardEvent.code` positions for Electron/VS Code: the attempted Forward chord landed on Back, while the attempted Back chord landed on an unbound position. Its separate 80 ms leading-edge debounce also measured from the last dispatched action, so a long same-direction raw burst could outlive the window and dispatch twice from one physical notch.

**Fix:** Preserve the accepted shared physical direction contract: wheel down is Back and wheel up is Forward. Send VS Code Back as physical ANSI Quote plus Control and Forward as physical ANSI Minus plus Control-Shift through the bounded target-PID dispatcher; do not rewrite the user's keybindings. Keep terminal character delivery on its separate Dvorak semantic resolver. Give Cursor History alone a sliding 150 ms same-direction quiet gap: every suppressed raw event extends the gap, an intentional reversal remains immediate, and a later distinct ratchet in the same hold can dispatch again. Derive footer copy from the resolved history command.

**Guard:** Do not globally flip `WheelChordDirection`, change another accepted wheel family's polarity/cadence, or merge VS Code keybinding positions with terminal text semantics. A one-ratchet test must span longer than the original leading-edge window while every inter-event gap stays under 150 ms, then prove a later same-direction ratchet and immediate reverse ratchet both dispatch once. Release, lock, sleep, mode teardown, source loss, and automatic app retargeting retain their existing fail-closed clearing.

**Verification:** Claude Opus 5 independently inspected the wheel state machine, event monitor, VS Code shortcut resolver, app dispatcher, mode routing, live keybindings, project rules, and tests. Its physical-position diagnosis matched the exact asymmetric symptom. Focused verification passed 22 wheel tests, 21 application-shortcut tests, and 67 mode-routing tests. The complete clean gate passed 585 Swift tests, six extension tests, 17 Karabiner generator tests, generated-source freshness/parity, both generated Karabiner JSON lints, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene. The updated `configure-mice` skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.109 (build 115) is installed as main PID 37256 with executable SHA-256 `3586835967079ded48b2a7cbd10f4ee4fc34dbe3309a630d7d902242886b745c`, CDHash `bc6c6bf4975637e7f9138f76835384bc65a2f70e`, Team ID `T34G959ZG8`, Accessibility trust, exclusive command-socket ownership, and the embedded iCUE SDK loaded. Its matching signed runtime supervisor is running as PID 37279 with executable SHA-256 `178715a982e7d02e053aeaa672f938a52bf57713b926e68e3b8a02b38f4d13ac`, CDHash `c59680a2e1d0e9a89893ea56b2ecd38e28c9f143`, and Service Management parent build 115. The live menu reports iCUE connected, Accessibility granted, and self-recovery enabled. The embedded iCUE SDK, live Agentic Mouse config, live Karabiner configuration, and VS Code keybindings remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`, and `8d23c9fae7eb21104cda9203be4b95e2cebacfb08e708f806977dcb3720b60aa`. The exact signed v1.0.108 bundle is retained in the task rollback directory. Literal physical acceptance remains: inside VS Code mode, hold physical cell 6, ratchet down once for exactly one Back, ratchet up once for exactly one Forward, use several deliberately separated ratchets without releasing, then release and confirm ordinary scrolling resumes.

## 2026-08-23 — Show honest bottom-left results for every held-wheel action

**Trigger:** Ethan asked every hold-plus-wheel control, including Copy / Paste, to show bottom-left HUD feedback after the requested action so he can tell whether the ratchet actually did anything.

**Cause:** Wheel routing already counted and logged accepted detents, but visible feedback was inconsistent across action families. Several routes showed only failures, some showed no result, and the temporary Default trace described input detection rather than the actual dispatched action. Reusing the trace alone would also have violated the accepted ownership rule by risking a hidden top-level legend appearing during ordinary Spaces or Horizontal Scroll.

**Fix:** Give every actionable `WheelChordControl` direction one canonical action title and format one shared result footer containing that action plus the cumulative ratchet count. Publish feedback only after the real executor, dispatcher, notification bridge, or sequenced-key queue reports its outcome. Active Utility and app-specific modes use their own source HUD; top-level Spaces and Horizontal Scroll update only that source's already-visible persistent Default legend. Space actions first report dispatch and then replace it with an observed confirmation or a bounded no-change result when macOS exposes the active-Space notification.

**Guard:** Never call input detection action completion. Use informational `sent` wording for dispatch-only evidence, confirmed tone only for an observed destination state, and not-confirmed tone when posting or queueing fails or an expected observation is absent. Preserve the ignored App Exposé wheel-up direction as consumed but actionless. Feedback must neither open a hidden Default legend nor cross from one mouse's presenter into the other mouse's HUD.

**Verification:** The focused wheel suite passed 21 tests and the Default legend suite passed 15 tests. The complete clean gate passed 584 Swift tests, six extension tests, 17 Karabiner generator tests, generated-source freshness/parity, both generated Karabiner JSON lints, packaging/version contracts, runtime-supervisor packaging, and shell syntax. The updated `configure-mice` personal skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.108 (build 114) is installed as main PID 26007 with executable SHA-256 `043254a7a463b65a52ec2b796bbd188a791758e4fffba3459dafaa12320a5dfd`, CDHash `90fd9e2b840abe426000719bceaf31871d6e5c24`, Team ID `T34G959ZG8`, Accessibility trust, the embedded iCUE SDK mapped into the live process, and exclusive ownership of the 0600 Karabiner command socket. Its matching signed runtime supervisor is running as PID 26022 with executable SHA-256 `0ab7ad48ec3d6c773e9fbd2f260bb2b659674ad121823af8f41b6b23a6af929b`, CDHash `7b87107bd0e46392bf888fae84f37918dd0927ef`, and Service Management parent build 114. The live menu reports `Modes: ready`, iCUE connected, Accessibility granted, and self-recovery enabled. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. The exact prior signed v1.0.107 bundle is retained in the task rollback directory. Literal physical acceptance remains one Copy/Paste wheel gesture, one other Utility gesture, one app-specific wheel gesture, and top-level feedback with the Default legend first visible and then hidden; the hidden case must perform the action without opening the legend.

## 2026-08-23 — Combine VS Code Stage/Undo and add cursor-history wheel

**Trigger:** Ethan asked for VS Code child cell 9 to keep Stage + Next on one click and move exact Undo Stage onto its rapid double-click, freeing cell 6 for a held-wheel cursor-history control. Wheel down must go to the previous cursor location and wheel up to the next.

**Cause:** The child page still spent cells 9 and 6 on separate immediate Better Git actions. The existing app-specific wheel architecture supported Chrome and Spotify but not VS Code, and its live diagnostic label would show `B0` for every app-specific chord because those controls have neither a Default nor Utility cell. Ethan's installed VS Code keybindings also explicitly remove the default `Control-Minus` Back binding and replace it with semantic `Control-Apostrophe`; blindly posting the guessed chord would fail despite otherwise correct wheel routing.

**Historical v1.0.107 fix:** Keep the existing per-mouse 300 ms classifier and assign `VSCodeModeAction.stageAndNext` both F18 Stage + Next as its single and F16 exact Undo as its double. Canonical physical cell 6 now arms `Cursor History + Wheel` in both automatic and manually chosen VS Code mode. The first release attempted to resolve both VS Code history keys through the active layout. Every wheel control also gained a canonical diagnostic cell so app-specific traces show the real source-specific printed number instead of `B0`.

**Status:** The active-layout history-key assumption was disproven by Ethan's asymmetric v1.0.108 physical report and is superseded by the physical `KeyboardEvent.code` fix in the section above. The cell assignment, Stage/Undo classifier, PID targeting, diagnostic cell, and untouched user-keybindings boundary remain current.

**Guard:** Keep top-level cell 6 as global Option-Space and top-level cell 9 as Keys mode. Cancel a pending Stage + Next rather than emitting it when a matching second click converts the gesture to Undo. Arm cursor history only from exact VS Code child cell 6, preserve ordinary scrolling while unarmed, clear the chord on release and every existing teardown boundary, and disarm before automatic frontmost-app retargeting so a held VS Code control cannot act on another app. Do not rewrite VS Code settings; preserve the current section's explicit distinction between physical VS Code keybinding positions and semantic terminal characters.

**Verification:** Focused mapping, gesture, wheel-routing, and shortcut-dispatch tests passed 125 tests. The complete clean gate passed 581 Swift tests, six extension tests, 17 Karabiner generator tests, generated-source freshness/parity, both Karabiner JSON lints, packaging/version contracts, shell syntax, and diff hygiene. The updated `configure-mice` personal skill passed `quick_validate.py`. Developer-ID-signed Agentic Mouse v1.0.107 (build 113) is installed as main PID 16682 with executable SHA-256 `bfcec2c3b328e37c498c8ccf0bd5f6feb4e087bd9732dad7490429f300a9f77e`, CDHash `c543803e1d6311aa7c949bd4061edbfe931cb59e`, Team ID `T34G959ZG8`, Accessibility trust, the embedded iCUE SDK mapped into the live process, and exclusive ownership of the 0600 Karabiner command socket. Its matching signed runtime supervisor is running as PID 16698 with executable SHA-256 `1a634c9ea86b90ac936cf05138e2706c00722c13af2c43fb68b05fe36d749fca`, CDHash `57e2ec0c9be550a2b8ffe500fba64cff59156acd`, and Service Management parent build 113. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. Ethan's VS Code keybindings file was read-only and remains SHA-256 `8d23c9fae7eb21104cda9203be4b95e2cebacfb08e708f806977dcb3720b60aa`. The exact signed v1.0.106 rollback is retained in the task rollback directory. Literal physical acceptance remains one cell-9 single, one cell-9 double, and cell-6 wheel down/up from either mouse inside VS Code mode; ordinary scrolling should resume on release. The newly launched runtime remains fail closed until a real user input re-establishes its unlocked-session lease.

## 2026-08-23 — Combine Spotify volume into one held-wheel app control

**Trigger:** Ethan wanted one Spotify app-specific button that changes Spotify volume up or down according to the ratcheted wheel direction while the button is held.

**Cause:** Spotify's shared app definition spent two scarce cells on separate one-press Volume Down and Volume Up shortcuts. The existing held-wheel architecture already provided exact-device press/release ownership, per-source lifecycle teardown, reconstructed-ratchet debounce, and bounded process-targeted shortcut delivery, but Spotify was not registered as one of its app-specific controls.

**Fix:** Canonical physical cell 7 now renders `Volume + Wheel` in both automatic and manually chosen Spotify mode; this projects to Corsair printed 7 and Razer printed 9. Wheel up resolves to Spotify's native Command-Up volume increase, wheel down resolves to Command-Down volume decrease, and both post directly to the running Spotify PID without activating it. Same-direction raw-event bursts coalesce for 80 ms, immediate reversals remain responsive, release restores ordinary scrolling, and former Volume Up cell 8 is honestly Spare. The HUD, runtime route, and shortcut meanings all resolve from the same `StandardAppMode` plus `WheelChordControl` source rather than copied device or journey maps.

**Guard:** App-specific wheel controls must arm only from their canonical cell inside their exact app child. Preserve independent source ownership, automatic/manual definition parity, app-PID targeting, all existing session-lock and teardown clearing, ordinary-scroll pass-through while unarmed, and exact printed-label projection. Do not add a second iCUE assignment, Razer-only semantic, focus-changing Spotify activation, or global media-volume surrogate.

**Verification:** The focused Spotify suite passed four tests. The complete clean gate passed 576 Swift tests, six extension tests, 17 Karabiner generator tests, generated-source freshness/parity, both Karabiner JSON lints, packaging/version contracts, shell syntax, and diff hygiene. The `configure-mice` personal skill also passed `quick_validate.py` after its shared mapping reference was updated. Developer-ID-signed Agentic Mouse v1.0.106 (build 112) is installed as main PID 46597 with executable SHA-256 `b98726972436e9542efba1d5ff8186f5a900185404ebb02000602d22190ed126`, CDHash `88b0d7dc7fee0918836536e9276d224b9d119f09`, Team ID `T34G959ZG8`, Accessibility trust, the embedded iCUE SDK mapped into the live process, and exclusive ownership of the 0600 Karabiner command socket. Its matching signed runtime supervisor is running as PID 46610 from the installed build with executable SHA-256 `cc08d43f0a504d6507e7d712fb663470f5767b1f84dd90c37279bc66f109c2f6` and CDHash `d03cdc69f7ace7935767a42e5d88b25c8bb011bb`. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. Exact signed v1.0.105 rollback bundles are retained in the task rollback directory. Literal physical acceptance remains: enter Spotify mode from each journey, hold cell 7 on each mouse, ratchet once in both directions, confirm Spotify volume changes without focus, then release and confirm ordinary scrolling resumes.

## 2026-08-23 — Keep top-level wheel diagnostics from acquiring legend ownership

**Trigger:** Ethan reported that using Default-map `Horizontal Scroll + Wheel` or `Spaces + Wheel` opened the floating legend even though he had not toggled the legend on or entered a runtime mode.

**Cause:** Temporary wheel-trace diagnostics deliberately created a Default legend snapshot whenever that source's persistent legend was hidden. A focused test then pinned that diagnostic-only panel as expected behavior. The code existed only in the current uncommitted wheel work rather than committed history, but it had already reached the installed build.

**Fix:** Keep raw held-wheel diagnostics in logs at all times. Mirror a trace into the footer only when that exact mouse source's persistent Default legend is already visible; otherwise do nothing to the HUD. Never inject a top-level wheel trace into an active runtime-mode presenter. Real runtime-mode entry continues to auto-show its own source-specific HUD independently.

**Guard:** Debug telemetry must never acquire user-visible panel ownership. Only an explicit Default legend toggle or a real mode-entry journey may create a legend panel. Tests pin the hidden, already-visible, active-mode, source-isolation, and next-explicit-toggle cases so another temporary diagnostic cannot reintroduce this regression.

**Verification:** The focused Default legend suite passed 13 tests and the runtime-mode suite passed 64 tests. The complete clean gate then passed 574 Swift tests, six extension tests, 17 Karabiner generator tests, generated-source freshness/parity, both Karabiner JSON lints, packaging/version checks, shell syntax, and diff hygiene. Developer-ID-signed Agentic Mouse v1.0.105 (build 111) is installed as main PID 76279 with executable SHA-256 `5c2239bd0482ad91de5360a9175380bc4389fc91161314bc9f68f66743bcc4a1`, CDHash `378bd1bd211e7002a6f09d69ce40f9fda9dfe7ca`, Team ID `T34G959ZG8`, Accessibility trust, the installed iCUE SDK loaded, and exclusive ownership of the 0600 Karabiner command socket. Its matching signed runtime supervisor is running as PID 76295 with executable SHA-256 `a09781d6d000a5e0dd22bb26848eca46c5f14657d9fa79a13b508034bf62e8b6`, CDHash `ea68c0a11a5f71364e929ba375241ea9773c5fc4`, and Service Management parent build 111. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. A live installed command-socket probe armed and released both top-level wheel chords from both mouse sources; WindowServer remained free of Agentic Mouse panels throughout. Exact signed v1.0.104 rollback bundles are retained in the task rollback directory. Literal physical acceptance remains one hidden-legend Spaces-wheel gesture and one hidden-legend Horizontal-scroll-wheel gesture on each mouse, plus one ordinary mode entry to confirm only that journey auto-shows its HUD.

## 2026-08-23 — Clear accepted Mission/Desktop and Magnet wheel repair markers

**Trigger:** Ethan explicitly reported that both `Mission / Desktop + Wheel` and `Magnet + Wheel` are working and asked for their stale red crosses to be removed.

**Cause:** `WheelChordControl.hudControlStatus` still hard-coded both shared controls as `.reportedBroken` from earlier physical failures. The status is static HUD evidence rather than a live health detector, so later physical success did not clear it automatically.

**Fix:** Render both combined wheel cards with normal status on both printed mouse projections. Preserve Mission/Desktop on canonical physical cell 4, Magnet on canonical physical cell 6, every accepted wheel direction and dispatch policy, the hardware-like keyboard lifecycles, both exact-device adapters, the iCUE profile, and live Karabiner rules.

**Guard:** A later explicit physical success supersedes the earlier repair marker. Ethan did not separately identify the source mouse, repeat the cross-display Magnet matrix, or accept every other wheel-family debounce case in this report, so remove the shared cards' crosses without overstating those narrower evidence boundaries or changing behavior.

**Verification:** The focused HUD assertion passed, followed by the complete clean gate: 573 Swift tests, six extension tests, 17 Karabiner generator tests, generated-source freshness/parity, both Karabiner JSON lints, packaging/version tests, shell syntax, and diff hygiene. Developer-ID-signed Agentic Mouse v1.0.104 (build 110) is installed as main PID 64499 with executable SHA-256 `24cff86afd0891d3d261a8656266c7f616f6de2261ba4b238bbb4e61f8d08845`, CDHash `cd6c3a098fe7b00179398acac90e7ed39ef003ef`, Team ID `T34G959ZG8`, Accessibility trust, the installed iCUE SDK loaded, and exclusive ownership of the 0600 Karabiner command socket. Its matching signed runtime supervisor is running as PID 64553 with executable SHA-256 `f23737aa4aaeca0efa9c1e82eb2e8b76f0c879655abf39b6d94aba7c51639e88`, CDHash `3b82868f0e4ea4cba374abde29aed6052b3bc37d`, and Service Management parent build 110. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. Exact signed v1.0.103 rollback bundles are retained in the task rollback directory.

## 2026-08-21 — Clear Keypad's repair marker after physical acceptance

**Trigger:** In direct response to the outstanding physical-acceptance check, Ethan reported that the shared Keypad is working fine.

**Cause:** The Keys-page `Keypad` destination still rendered `.reportedBroken` from the earlier focus-delivery failure even though the later direct report accepted the feature. The status is static HUD evidence, not a live runtime health detector.

**Fix:** Render the shared Keys-page Keypad destination normally and close its physical-acceptance item. Preserve the existing direct process-targeted UTF-16 keyboard route, multi-tap behavior, Backspace, Space, Return, secure-field support, pasteboard independence, canonical physical cell 6, both exact-device printed projections, iCUE profile, and Karabiner configuration.

**Guard:** A later explicit physical success supersedes an earlier repair marker, but its evidence boundary still matters. Ethan did not name the exact source mouse, target application, secure-field sample, or clipboard comparison in this report, so accept the shared Keypad without claiming a separately repeated matrix for both mice or those individual targets. Marker removal must not become a behavior, physical-cell, iCUE, or Karabiner change.

**Verification:** The focused Keypad HUD test passed, followed by the complete clean gate: 573 Swift tests, six extension tests, 17 Karabiner generator tests, generated-source freshness/parity, both Karabiner JSON lints, packaging/version tests, shell syntax, and diff hygiene. Developer-ID-signed Agentic Mouse v1.0.103 (build 109) is installed as main PID 54523 with executable SHA-256 `0678de0ede023786a5228ef85e7894195c7e02946b764672802b4fee7c0dc081`, CDHash `56e64e41cec249428c252ce9db969fd2e979fa11`, and Team ID `T34G959ZG8`; it owns the exact 0600 Karabiner user-command socket and has the installed iCUE SDK loaded. Its matching signed runtime supervisor is running as PID 54556 with executable SHA-256 `57f284d58e3297d93f591a261402ebb42cd25fb800b428eef2398030e06b86d9`, CDHash `70ffe35876e1df6cb1ff324a9a5639eea9566833`, and Service Management parent build 109. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. Exact v1.0.102 rollback bundles are preserved in the task rollback directory.

## 2026-08-21 — Clear Screenshot's repair marker after later physical success

**Trigger:** Ethan physically confirmed that the mouse Screenshot control works and asked why its Default legend card still carried a red cross.

**Cause:** `DefaultMapLegend.snapshot` still assigned `.reportedBroken` to Screenshot unconditionally. The repair marker was static HUD evidence from an earlier failure report, not a runtime health detector, so it survived both the working native route and Ethan's later success.

**Fix:** Render Screenshot with normal control status on the shared semantic card. Preserve physical cell 3 (Corsair printed 3 / Razer printed 1), the exact native Shift-Command-4 lifecycle, same-button cancellation, configured macOS save destination, floating thumbnail, both exact-device adapters, and every live mapping. The exact source mouse in Ethan's confirmation was not stated, so record the shared semantic acceptance without claiming that both device transports were separately retested.

**Guard:** A later explicit physical success supersedes an earlier failure and must clear the repair marker. Do not keep a stale cross merely because the status was once correct, and do not turn marker removal into a shortcut, physical-cell, iCUE-profile, or Karabiner change. Pin normal status plus the exact source-specific labels in the HUD test.

**Verification:** The focused Default legend test passed, followed by the complete clean gate: 573 Swift tests, six extension tests, 17 Karabiner generator tests, generated-source freshness/parity, both Karabiner JSON lints, packaging/version tests, shell syntax, and diff hygiene. Developer-ID-signed Agentic Mouse v1.0.102 (build 108) is installed as main PID 63275 with executable SHA-256 `bbc14a455657e3589fb1930c32d608c35b23b1190088cbc713af979002a8a265`, CDHash `7be0a99e6c5492da55e1434dc3fc31eb2a4989c4`, Team ID `T34G959ZG8`, Accessibility authorization, and exclusive ownership of the exact Karabiner command socket. Its matching signed runtime supervisor is running as PID 63291 with executable SHA-256 `914067493ee8d9475e29c9214f680a17bd32882f88f5b80b8ff4902c36473b72`, CDHash `c693d0230a45f9952629c671c194cf7178ac519b`, and Service Management parent build 108. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. Exact v1.0.101 rollback bundles are preserved in the task rollback directory.

## 2026-08-21 — Supervise the runtime and repair its volatile transports

**Trigger:** Ethan returned after clamshell sleep to both mice showing vendor fallback colours and Agentic Mouse absent, then asked for a supported self-recovering design so the shared runtime does not silently remain down.

**Cause:** `SMAppService.mainApp` launched Agentic Mouse at login but did not supervise it during the logged-in session. AppKit's automatic-termination opt-out protected only one termination mechanism and could not recover an already absent process. Several recoverable in-process edges were also one-shot: display wake was not observed, a failed unlocked-session lease write never retried, a missing or replaced Karabiner command socket stayed unavailable, wheel-event-tap creation was not retried, and reload stopped focus monitoring without restarting it. The first supervisor candidate also used the wrong outer bundle identifier, allowed a final helper tick to race intentional Quit, and would have granted an unlocked lease after relaunch or display wake at loginwindow; Opus 5 caught all three before installation. The exact original sleep-time termination mechanism was not logged and remains unclaimed.

**Fix:** Package a signed nested `AgenticMouseSupervisor.app` and register it through `SMAppService.loginItem`. The hidden AppKit helper locates its exact containing outer app, checks the real `com.ethan.agentic-mouse` bundle identifier every two seconds, refuses launch while loginwindow or the screensaver owns the session, relaunches through supported non-activating `NSWorkspace` configuration, backs off at 2/5/10/30/60 seconds, pauses five minutes after five attempts inside two minutes, and resets after one stable minute. Acquire a 0600 `flock` instance lock before AppKit or lease startup. Menu-bar Quit uses Service Management's asynchronous unregister completion and terminates only after the running helper was killed; refresh uses the same wait-before-register contract. On launch, display wake, or transition away from loginwindow, remain fail closed until a public global event monitor receives real input while a normal app is frontmost. Observe loginwindow activation through public `NSWorkspace.didActivateApplicationNotification` and clear the lease immediately. Inside the main process, coalesce display/system wake, retry the proof monitor and transient active-session lease failures, repair a vanished/replaced command socket only when its recorded device/inode/uid/type identity matches, retry or rebuild a disabled wheel tap, and restart focus monitoring on reload.

**Guard:** Use the supported signed nested login-item API, exact containing bundle, hidden AppKit run loop, non-activating launch configuration, single-instance lock, bounded retry, positive unlocked-input proof, and asynchronous explicit-Quit disarm. Do not install a LaunchAgent, edit private service state, depend on an unauthenticated quit notification, infer lock state from a private session dictionary, disable the locked-session sink, or treat `SMAppService.mainApp` or `disableAutomaticTermination` as runtime supervision. A crash marker may record only the exact socket identity needed to distinguish this app's stale filesystem node from another server's live socket. Keep `ProcessInfo.automaticTerminationSupportEnabled = true`: Apple's Foundation contract says the disable/enable calls have no effect unless support is enabled.

**Verification:** The final focused lifecycle, registration, instance-lock, wake/proof, health-monitor, exact socket-ownership, session-retry, and supervisor suite passed 38 tests with zero failures. The clean full gate passed 573 Swift tests, six extension tests, 17 Karabiner generator tests, generated-source freshness/parity, both Karabiner JSON lints, packaging/version tests, shell syntax, and diff hygiene. The same Claude Opus 5 session performed three read-only repository audits: it found the pre-install blockers, re-read the repairs, retracted one incorrect wheel-monitor finding, and finally reported no remaining source blocker. Developer-ID-signed Agentic Mouse v1.0.100 (build 106) is installed with outer Team ID `T34G959ZG8`, CDHash `132a6abe2fb06e4dae0f82fbc837c579d019c5e5`, executable SHA-256 `a546c5b476c07d420a8602c7cc88bdfaa7e00733b3dca3d57adc2fcd07aa19fc`, and a matching v1.0.100 nested supervisor whose CDHash is `a39d975870b6d11d86d475677ac90e7315d3fbdf` and executable SHA-256 is `e64bae622b7fe2c7b47d2733f7a320056dbaabacc0baaa0f9fff4afc690a5a93`. `SMAppService` reports the helper enabled and running as PID 20318. A controlled clean SIGTERM of main PID 20307 released the old socket; the supervisor detected the missing runtime at 22:14:00.695, accepted a non-activating relaunch at 22:14:00.798, and restored main PID 23400, its new exact socket marker, wheel tap, Accessibility trust, iCUE connection/macro subscription, and Corsair lighting target by 22:14:01.000. The live embedded iCUE SDK, Agentic Mouse config, and Karabiner configuration remained byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. The exact prior v1.0.99 bundle is preserved in the task rollback directory. Intentional menu-bar Quit non-relaunch and physical loginwindow/clamshell acceptance remain attended gates; do not infer them from the live unexpected-exit proof.

## 2026-08-21 — Resolve terminal Control-C semantically under Dvorak

**Trigger:** Ethan reported that VS Code mode's `Interrupt terminal` produced only a new line instead of stopping the terminal command.

**Cause:** The shared terminal shortcut hard-coded physical QWERTY-C key code 8. Ethan's active `DVORAK - QWERTY CMD` source applies its QWERTY compatibility only to Command shortcuts, not Control shortcuts. Live layout translation proved key code 8 is semantic `j`, so Agentic Mouse was sending Control-J—the terminal newline control character. Semantic `c` is currently key code 34.

**Fix:** Resolve semantic `c` from the active keyboard layout at every interrupt dispatch, then post the existing bounded Control-C key pair to the selected VS Code, Terminal, or iTerm PID. Fail closed with visible HUD feedback if the layout cannot resolve C. Keep the VS Code card marked broken only until Ethan physically proves the installed route; after that explicit success, render it normally without a red cross.

**Guard:** Never hard-code a QWERTY physical key position for a Control shortcut on this layout. Preserve the locked-session and Accessibility gates, process targeting, current app-mode cells, and release-inert behavior. Pin injected Dvorak resolution, old-key rejection, and failure-to-resolve behavior in tests; physically require a running command to stop rather than accepting a blank new prompt as success.

**Verification:** The focused dispatcher and mode tests passed, followed by the clean full gate: 546 Swift tests, 6 extension tests, 17 generator tests, generated-rule freshness/parity, both Karabiner lints, packaging/version checks, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.99 (build 105) was installed with Team ID `T34G959ZG8`, CDHash `8e230d360966d12c9436490ea5355f2cf9f92309`, executable SHA-256 `53b3dc4b1c26f01dcd800af6dfa8eaf51678f57d3285ca7f308c21f9cfa70f0f`, Accessibility authorization, and exclusive ownership of the Karabiner user-command socket. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remained byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. Exact v1.0.98 rollback bundles are preserved in the task rollback directory. On 21 August 2026, Ethan physically confirmed that Interrupt terminal works in VS Code on installed Agentic Mouse v1.0.100 (build 106), superseding the earlier blank-newline failure and authorizing removal of the repair marker. The exact source mouse was not stated, so this accepts the shared semantic action without claiming a separate physical transport check on both mice. The marker-only follow-up passed the focused HUD test and the complete clean gate with 573 Swift tests, 6 extension tests, and 17 generator tests. Developer-ID-signed Agentic Mouse v1.0.101 (build 107) is installed as main PID 10980 with executable SHA-256 `e1b4c5b6d16a2b39e7b2464e0ce70864655539dc08805d54a80a020cc6e124e3`, CDHash `23fff5c276ea07e73d9ef4a9d998c07113e9b7c5`, and Team ID `T34G959ZG8`; its matching signed runtime supervisor is running as PID 11012 with executable SHA-256 `466f428496e3ed9bd1b23cf715e152f81440298979ee71e20d91807b65324e97` and CDHash `bf3b0b6681689a868d20bb2a3b29c86db7f0de6d`. Service Management reports parent build 107 and the main process owns the exact recorded Karabiner command socket while the embedded iCUE SDK is loaded from the installed bundle. The SDK, live Agentic Mouse config, and live Karabiner hashes remain unchanged. Exact v1.0.100 rollback bundles are preserved in the task rollback directory.

## 2026-08-21 — Keep Magnet wheel polarity independent from other horizontal wheel families

**Trigger:** Ethan reported that the arrows on Utility's `Magnet + Wheel` control were mapped the wrong way around.

**Cause:** `WheelChordControl.utilityAction(for:)` still mapped wheel up to Magnet Right and wheel down to Magnet Left. That polarity was inherited from the accepted Spaces, Horizontal Scroll, and Chrome Tabs gestures, but Magnet's physical window-placement gesture needs the opposite direction.

**Fix:** Change only Magnet's semantic projection: wheel up now selects `moveWindowLeftWithMagnet`, and wheel down selects `moveWindowRightWithMagnet`. Preserve physical cell 6 on both mice, the complete Control-Option-Arrow keyboard lifecycle, physical arrow flags, 150 ms raw-burst coalescing, 400 ms FIFO pacing, release cancellation, and Magnet's ownership of cross-display placement.

**Guard:** Do not globally flip `WheelChordDirection`, Horizontal Scroll, Spaces, Chrome Tabs, Brightness, Zoom, Clipboard, or system-overview controls when correcting one family. Pin every two-way family independently in `WheelChordTests`, and keep the physical Magnet failure marker until Ethan verifies both directions on the installed build.

**Verification:** The focused 18-test wheel suite passed, followed by the clean full gate: 545 Swift tests, 6 extension tests, 17 generator tests, generated-rule freshness/parity, both Karabiner lints, packaging/version checks, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.98 (build 104) is installed as PID 51788 with Team ID `T34G959ZG8`, CDHash `6e1c5bb5dfd55cfaadf8538f8b250c06747a12f5`, executable SHA-256 `a7cca6512e56bf2cf510a28082f991b12313d8b4f25d3f2243616e04f7d4a4e8`, Accessibility authorization, and exclusive ownership of the Karabiner user-command socket. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. The exact prior v1.0.97 bundle is preserved at `/Users/ethansarif-kattan/Documents/Codex/2026-08-05/where-the-fuck-did-my-chat/Rollbacks/AgenticMouse-v1.0.97-build103-before-v1.0.98.app`. Physical acceptance still requires one wheel-up Magnet Left and one wheel-down Magnet Right placement, including a display boundary.

## 2026-08-21 — Treat Chrome-window choice as an explicit identity join

**Trigger:** Ethan asked whether the manual Stay restore could choose a Chrome window dynamically from the set of pinned Codex tasks.

**Cause:** The saved `Agentic Mouse Layout v1` Chrome row uses bundle ID `com.google.Chrome` with title regular expression `.*`, so several Chrome windows can satisfy the same stored row. Stay cannot infer a relationship between those windows and Codex. The live Codex state exposes 27 pinned task IDs, but pinnedness itself carries no browser-window or URL association. The installed Chrome AppleScript dictionary does expose each window's session-unique ID and mutable bounds plus every tab's title and URL, so a deterministic helper is technically possible only after an explicit join rule exists.

**Design boundary:** The zero-code option is one or more disjoint Stay title rules, but Chrome's window title follows its active tab and is therefore not a stable general identity. A robust advanced route must define an explicit mapping such as task ID → window role, tab-group label, or URL/domain rule; resolve exactly one Chrome window; and fail closed on zero or multiple matches. If a helper places Chrome directly, remove Chrome from the Stay profile so two placement authorities cannot fight. Do not mutate Stay's private database, rewrite page titles as a runtime sentinel, focus arbitrary tabs to discover identity, or fuzzy-match pinned task titles and silently choose a window.

**Verification:** A read-only live probe found four Chrome windows and confirmed supported access to their IDs, bounds, tab titles, and URLs. No Chrome row, window, tab, or Agentic Mouse source was changed; the mapping decision remains Ethan-owned.

## 2026-08-21 — Treat sleep-time runtime loss as a supervision failure

**Trigger:** Both exact mice simultaneously returned to their fallback colours after the Mac woke from clamshell sleep.

**Cause:** Installed Agentic Mouse v1.0.97 PID 76699 ran until the 18:51 sleep boundary and was absent after the 19:57 wake. The Mac had not rebooted, both physical devices remained enumerated, iCUE and Karabiner remained alive, and no Agentic Mouse crash report existed. `SMAppService.mainApp` was still enabled, but it launches at login rather than supervising an already logged-in process. The existing AppKit automatic-termination opt-out therefore cannot be treated as end-to-end keepalive proof. The exact termination mechanism was not logged and must remain unclaimed.

**Recovery:** Relaunch the exact signed `/Applications/AgenticMouse.app`, then verify a new PID, exclusive Karabiner user-command socket ownership, both physical devices, and the physical idle colours. Do not change iCUE profiles, DPI, Karabiner mappings, or hardware memory to repair simultaneous fallback colours when the shared Agentic Mouse runtime is absent.

**Guard:** Persistent acceptance requires a supported supervisor that restarts unexpected exits without defeating intentional Quit or locked-session fail-closed behavior. Verify login launch, clamshell sleep/wake recovery, socket ownership, both idle-lighting routes, and absence of a restart loop. Do not call login-item registration or the AppKit opt-out alone “always running.”

**Verification:** The exact signed v1.0.97 app relaunched at 20:12:03 as PID 43591 and reclaimed the Karabiner user-command socket while both physical mice remained enumerated. Physical colour confirmation remains Ethan-owned.

## 2026-08-21 — Use VS Code's native F12 definition shortcut on the remaining shared cell

**Trigger:** Ethan asked whether VS Code mode still had room for Go to Definition, then explicitly asked to add it.

**Cause:** Canonical physical cell 11 was genuinely Spare after Command Palette moved to cell 7. VS Code already exposes Go to Definition as the default F12 shortcut (`editor.action.revealDefinition`), so the requested action did not need UI automation, a custom VS Code binding, or a device-specific transport.

**Fix:** Add `VSCodeModeAction.goToDefinition` on canonical physical cell 11, which is printed 11 on both the Corsair and Razer. Resolve it through the existing process-targeted application shortcut dispatcher as one bounded F12 key cycle with no modifiers. Automatic frontmost VS Code mode and manual Choose App → VS Code continue to share the same `VSCodeMode.definition` source of truth.

**Guard:** Pin the canonical cell, both printed projections, exact title, single-command semantics, absence of a double command, and exact key code 111 with no flags. Keep this as a normal VS Code shortcut rather than Accessibility UI automation, and do not invoke it automatically against Ethan's active editor during installation; one attended press from each exact mouse remains the physical acceptance boundary.

**Verification:** Focused mapping and dispatcher tests passed, followed by the clean full gate: 545 Swift tests, 6 extension tests, 17 generator tests, generated-rule freshness/parity, both Karabiner lints, packaging/version checks, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.97 (build 103) is installed as PID 76699 with Team ID `T34G959ZG8`, CDHash `013e88a4edb2d7b90d280bd73b1a615dae805e9a`, executable SHA-256 `7cf329e9641ae3edd670326de3f87172eb03e12e95a9a5637984c97ba2010b96`, stable Accessibility grant (`auth_value=2`, 164-byte designated requirement), and exclusive command-socket ownership. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. The exact prior v1.0.96 bundle is preserved at `Rollbacks/AgenticMouse-v1.0.96-build102-20260821-140050.app`. Physical acceptance still requires one VS Code-mode cell-11 press from each exact mouse with a valid symbol under the caret.

## 2026-08-21 — Put VS Code Command Palette on the requested shared cell

**Trigger:** Ethan asked for Command Palette in the spare Corsair printed 7 slot inside VS Code mode.

**Cause:** `VSCodeModeAction.commandPalette` already existed in the dirty source and already resolved to the correct bounded Command-Shift-P shortcut, but it was assigned to canonical physical cell 11. The installed v1.0.95 page still showed cell 7 as Spare, so neither the requested position nor the pending source placement was live.

**Fix:** Move only `VSCodeModeAction.commandPalette.cell` to canonical physical cell 7, which projects to Corsair printed 7 and Razer printed 9. Leave canonical cell 11 Spare. Automatic frontmost VS Code mode and manual Choose App → VS Code continue to resolve the same `VSCodeMode.definition`, and the existing process-targeted shortcut dispatcher still sends one Command-Shift-P cycle.

**Guard:** Treat a printed Corsair number as the shared canonical physical cell unless Ethan explicitly asks for a device-specific difference. Pin the action title, cell, Razer projection, absence on cell 11, non-double-click semantics, and exact Command-Shift-P transport. Do not physically open Command Palette in Ethan's active editor during installation; retain an attended press on each mouse as the final acceptance boundary.

**Verification:** The clean full gate passed 544 Swift tests, 6 extension tests, 17 generator tests, generated-rule freshness/parity, both Karabiner lints, packaging/version checks, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.96 (build 102) is installed as PID 31289 with Team ID `T34G959ZG8`, CDHash `bc1eab7bb1d677482ba11d9d751943ef2b803e9a`, executable SHA-256 `9a4b7580fb0fa1e2ed7d37ab66194b6a0041d5a17bdb6f39aa2e308a31f453f3`, stable Accessibility grant (`auth_value=2`, 164-byte designated requirement), and exclusive command-socket ownership. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. The exact prior v1.0.95 bundle is preserved in the task rollback directory. Physical acceptance still requires one VS Code-mode cell-7 press from each exact mouse.

**Status:** The instruction to leave cell 11 Spare is superseded by the newer Go to Definition mapping above; Command Palette remains on cell 7.

## 2026-08-21 — Keep momentary and sticky YouTube 2× gestures on one safe lease

**Trigger:** Ethan asked for a double-click on Chrome mode's existing `Hold 2× speed` card to lock the selected YouTube video at 2×, with the next double-click returning it to 1×.

**Cause:** The accepted transport modeled only physical press, lease renewal, and release. Implementing sticky speed as a second independent browser command would have lost the existing opaque-token target ownership and exact-prior-rate fail-safe, while treating clicks from both mice as one gesture could lock speed accidentally.

**Fix:** Keep physical cell 7 shared across the Corsair and Razer projections. A short release followed by a second press from the same `MouseSource` within 340 ms converts the normal momentary sequence into a sticky renewal of the same browser-side lease. The next same-source double-click ends that bound lease with `restorePlaybackRate=1.0`. An ordinary release, the owning mouse leaving Chrome mode, session lock, sleep, bridge loss, or app teardown omits the override and therefore restores the exact saved prior rate. Different mice cannot combine taps, while simultaneous ordinary holds retain their existing last-release ownership.

**Guard:** Preserve the existing PiP → last-focused active → audible → active → playback-recency selector in the VoiceInk YouTube Bridge. Never focus Chrome, alter play/pause, replay a stale edge, claim playback success from notification dispatch, or force 1× from a fail-safe teardown. Tests pin same-source timing, cross-source isolation, ordinary long holds, sticky renewal, explicit second-double 1×, owner/non-owner mode exit, lock loss, stable notification names, and rejected begin behavior.

**Verification:** The clean full gate passed 544 Swift tests, 6 extension tests, 17 generator tests, generated-rule freshness/parity, both Karabiner lints, packaging/version checks, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.95 (build 101) is installed as PID 93493 with Team ID `T34G959ZG8`, CDHash `52d6fb38f0061eba230218fad5dfa83b775ef343`, executable SHA-256 `bc6950503aba193c6e2bbf67602eb742dad43dc2a201161bcef754fb6f6780bc`, stable Accessibility grant (`auth_value=2`, 164-byte designated requirement), and exclusive command-socket ownership. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. The signed helper/native host and exact unpacked personal-Chrome extension were installed/reloaded; live logs accepted the new `restore=1.0` end contract and re-injected every open YouTube tab. All videos were paused, so literal 2× lock/unlock on a playing video remains physical acceptance on each mouse.

## 2026-08-21 — Do not duplicate Default navigation inside VS Code mode

**Status:** The removal of duplicate Back/Forward remains current. The cell-7 Spare decision and no-op acceptance gate are superseded by the later Command Palette assignment above.

**Trigger:** Ethan removed Back and Forward from the explicitly entered VS Code page, assigned Close tab to physical cell 1, and left physical cell 7 Spare.

**Cause:** The VS Code child still exposed its own Control-minus Back and Control-Shift-minus Forward controls even though the Default map already owns ordinary navigation. The duplicate pair consumed two scarce child-page cells without matching the intended VS Code workflow.

**Fix:** Replace the child-only cell-1 Back action with `Close tab`, delivered as one bounded Command-W cycle to the running VS Code process. Remove the child-only Forward action so canonical physical cell 7 is truly Spare. Keep Default Back/Forward, the exact-device Better Git overrides, and every other VS Code child action unchanged. Automatic frontmost VS Code mode and manual Choose App → VS Code continue to resolve the same `VSCodeMode.definition`.

**Guard:** Treat a printed Corsair or Razer number as the shared canonical cell unless Ethan explicitly requests a device-specific difference. Pin the semantic action, Command-W transport, shared HUD projection, and absent cell-7 action in tests. Never physically test a tab-close shortcut against an unsaved editor.

**Verification:** The focused mapping/dispatcher suite passed 81 tests, and the clean full gate passed 538 Swift tests, 6 extension tests, 17 generator tests, generated-rule freshness/parity, both Karabiner lints, packaging/version checks, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.94 (build 100) is installed as PID 73506 with Team ID `T34G959ZG8`, CDHash `fa1faa530c209fdcf058e855b57f7fb7bbcdab12`, executable SHA-256 `6c8aa129fad7c6f29a03bfbec0e50a5b881739e53500e17bf757ba042c035be8`, stable Accessibility grant (`auth_value=2`, 164-byte designated requirement), and exclusive command-socket ownership. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. The prior signed v1.0.93 bundle is preserved as rollback. Physical acceptance still requires one Close tab press on an expendable VS Code editor and one cell-7 no-op check from either exact mouse; do not automate the tab close against Ethan's active work.

## 2026-08-20 — Swap Codex Side Chat and Voice Mic by canonical cell

**Trigger:** Ethan asked to swap Open Side Chat and Mute/Unmute Voice Mic inside Codex mode.

**Cause:** The accepted Codex shortcuts already worked, but their shared page positions no longer matched Ethan's preferred reach: Side Chat occupied canonical physical cell 6 and Voice Mic occupied canonical physical cell 9.

**Fix:** Move only the two `CodexModeAction.cell` assignments. Mute/Unmute Voice Mic now uses canonical cell 6 (Corsair printed 6 / Razer printed 4), and Open Side Chat now uses canonical cell 9 (Corsair printed 9 / Razer printed 7). Keep the System Events shortcut transports, action titles, status markers, automatic/manual app-targeting source, and every other Codex card unchanged.

**Guard:** Treat a printed Corsair or Razer number as a projection of the shared canonical physical cell unless Ethan explicitly requests a hardware-specific difference. A card relocation must update the source map, both printed-label assertions, legend ordering, durable project instructions, and the configure-mice reference without changing the action executor or live Karabiner profile.

**Verification:** The focused Codex mapping test passed, followed by the clean full gate: 537 Swift tests, six extension tests, 17 generator tests, generated-rule freshness/parity, both Karabiner lints, packaging/version checks, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.93 (build 99) is installed as PID 57173 with CDHash `2a841d9a604a7c008d056807fba5ba297324fd68`, executable SHA-256 `9b46df680e3f5b2506d8d59bebf94d44b38368b173f44d3b87d1a36c34712a74`, stable Accessibility grant (`auth_value=2`, 164-byte designated requirement), and exclusive command-socket ownership. The embedded iCUE SDK, Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. Literal physical acceptance remains one Side Chat press on cell 9 and one active-voice mic toggle on cell 6 from either exact mouse.

## 2026-08-20 — Route iPhone Mirroring notifications through macOS Notification Center

**Trigger:** Ethan could not drag down from the top of the iPhone Mirroring window and asked for a notification shortcut in that app's automatic mode.

**Cause:** Apple's supported iPhone Mirroring surface and its live View menu expose no iPhone pull-down or Notification Center command. iPhone notifications are delivered to macOS Notification Center instead, and macOS documents Fn-N as its show/hide shortcut. Two transport defects existed. The first installed implementation hard-coded physical QWERTY-N (`keyCode 45`), while Ethan's selected `DVORAK - QWERTY CMD` layout maps that unmodified key to `b`; a direct `UCKeyTranslate` probe resolves semantic `n` to current key code 37. The next candidate corrected that key but still attached `maskSecondaryFn` only to the N down/up events. Posting those events can return success while macOS ignores the shortcut because no real Globe/Fn `flagsChanged` down/up lifecycle exists.

**Fix:** Recognize exact bundle ID `com.apple.ScreenContinuity` as an automatic-only `AppSpecificTarget`. Give its child page `Notifications` on canonical physical cell 1 (Corsair printed 1 / Razer printed 3). Resolve semantic `n` through the active Unicode keyboard layout at dispatch time, then send one complete hardware-shaped four-event cycle—Globe/Fn `flagsChanged` down, N down, N up, Globe/Fn `flagsChanged` up—only while iPhone Mirroring is frontmost. Capture the public WindowServer visibility state before dispatch and sample it twice afterward so the HUD says confirmed opened/closed only when macOS Notification Center actually changes. Preserve app-child exits on physical cells 2 and 10.

**Guard:** Keep the shortcut behind the unlocked-session lease and current Accessibility trust. Fail closed when semantic `n` cannot be resolved, iPhone Mirroring is missing, or it is no longer frontmost so a global Fn-N cannot leak into another workflow. Never replace semantic layout resolution with a QWERTY key-code assumption, omit the modifier lifecycle, or equate successful event posting with destination success. Ignore desktop widgets and transient notification banners when detecting Notification Center. Do not fake an unavailable mirrored-screen swipe, use Accessibility UI clicking, or consume a manual Choose App slot without an explicit replacement decision.

**Verification:** Apple's current iPhone Mirroring and macOS shortcut documentation establish the supported boundary; a live read-only View-menu inventory confirms that the app exposes Home Screen, App Switcher, and Spotlight but no iPhone Notification Center command. Ethan rejected installed v1.0.90. A current-layout probe then proved key code 45=`b`, key code 37=`n`; installed v1.0.91 corrected that key but preceded the Opus audit's modifier-lifecycle finding. Focused tests pin semantic resolution, the exact four-event Fn lifecycle, visible-panel classification, open/close transitions, retry, and honest unavailable/unchanged outcomes. The clean full gate then passed 537 Swift tests, six extension tests, 17 generator tests, generated-rule freshness/parity, both Karabiner lints, and packaging checks. Signed Agentic Mouse v1.0.92 (98) is installed as PID 65746 with Developer-ID CDHash `87ef09fa9e683a3be12902bbc053ea9fe6c2b81f`, executable SHA-256 `11371d19ea7e0bd1183b35adb90cb0911754ecc14b08ded81bcf076416822aae`, unchanged embedded iCUE SDK SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, stable Accessibility grant (`auth_value=2`, 164-byte designated requirement), and exclusive ownership of the Karabiner user-command socket. Live Agentic Mouse config and Karabiner SHA-256 values remained `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7` and `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`. The literal Corsair/Razer physical press remains attended acceptance because iPhone Mirroring currently reports that the iPhone is in use and its session is disconnected; do not call the action physically accepted yet.

## 2026-08-20 — Add shared Keys-mode Undo at the semantic layer

**Trigger:** Ethan asked for an Undo button on Corsair printed 3 while Keys mode is active.

**Cause:** Canonical physical cell 3 was genuinely Spare on the Keys page. The exact-device crosswalk projects that shared semantic cell as Corsair printed 3 and Razer printed 1; treating the request as Corsair-only would have split the two mice's semantic map.

**Fix:** Add `KeysModeAction.undo` on canonical physical cell 3 and generate one non-repeating Command-Z cycle for both exact-device sources. Keep the app-side executor's semantic fallback aligned with the generated Karabiner route, including the Command modifier.

**Guard:** Mode ownership is page-scoped: Default cell 3 remains Screenshot and Keypad cell 3 remains DEF. Keys cell 2 remains Spare. Keep exact-device source matching, the unlocked-session lease, and `selectNative` routing so one physical press cannot be synthesized twice.

**Verification:** The clean full gate passed 524 Swift tests, 6 extension tests, 17 generator tests, generated-rule parity, both Karabiner lints, packaging/version checks, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.89 (build 95) is installed as PID 8479 with executable SHA-256 `0352a6fc62f40d5843084db23830d3e536b5aa8d75389ce3d4376467a37136db`, Team ID `T34G959ZG8`, CDHash `073e1078a0fdd1e91fd8eda451e4a47f37d70963`, current Accessibility authorization, and the exact command-socket owner. The embedded iCUE SDK and Agentic Mouse config remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe` and `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`. The intentional live Karabiner update is SHA-256 `9a02120b32c20428ab6221e125e32018a9814e478d37ce8d30c4d652937118cd`, preserves all three non-Agentic rules exactly, and contains one guarded Cmd-Z route per mouse. Physical acceptance still requires one expendable edit followed by one Corsair 3 press and one Razer 1 press in Keys mode; do not automate Undo against Ethan's active work.

## 2026-08-20 — Distinguish Chrome tab close from window close

**Trigger:** Ethan asked for Chrome mode physical cell 1 to close the current tab and physical cell 8 to close the current window on the shared Corsair/Razer semantic map.

**Cause:** The existing cell-1 card was labelled `Close current window` but emitted Command-W. Chrome documents Command-W as Close current tab; Close current window is Shift-Command-W. Cell 8 was still Spare after the earlier removal of duplicate browser-history controls.

**Fix:** Add a distinct `closeCurrentTab` action on canonical physical cell 1 (Corsair 1 / Razer 3) with Command-W, and move `closeCurrentWindow` to canonical physical cell 8 (Corsair 8 / Razer 8) with Shift-Command-W. Keep both automatic frontmost Chrome mode and manual Choose App → Chrome mode on the same `ChromeMode.definition`.

**Guard:** A Chrome child action on cell 8 does not replace or alter Default-mode cell 8 Back. Keep browser history navigation exclusively in the Default base map, route both close actions on press only through the bounded Chrome process dispatcher, and pin the distinct labels, cells, key code, flags, and shared-definition journeys in tests.

**Verification:** The focused Chrome mapping/dispatcher suite passed 72 tests, and the clean full gate passed 524 Swift tests, 6 extension tests, 17 generator tests, generated-rule parity, both Karabiner lints, packaging/version checks, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.88 (build 94) is installed as PID 34402 with executable SHA-256 `46a730c5127ead2bca364cdbe3484c27929ce02f138f02ba4178d71b323da4d8`, Team ID `T34G959ZG8`, CDHash `e861e83075e677e5f25628c33298150a066a103c`, Accessibility authorization, and ownership of the Karabiner user-command socket. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `6c46f626dec9f36d72fe1d9e57e6f1c36e32a6ad2a99fc5856c2d6917280a607`. Physical acceptance still requires one tab-close and one window-close press on each exact mouse; do not automate those destructive checks against Ethan's live Chrome state.

## 2026-08-20 — Keep accepted VS Code Undo separate from Stage + Next

**Status:** Superseded on 2026-08-23 by the combined cell-9 single/double gesture and cell-6 Cursor History + Wheel control above.

**Trigger:** Ethan asked to place immediate Stage + Next on Corsair printed 9 and the shared equivalent, place Undo Stage on Corsair printed 6 and the shared equivalent, and remove Undo's failure marker after physically confirming that Undo works.

**Cause:** The VS Code child page still held the inverse placement—Stage + Next on canonical cell 6 and Undo Stage on canonical cell 9—and its HUD retained a stale `reportedBroken` status after the later physical success report.

**Fix:** Keep one `VSCodeModeAction` source for both automatic and manually chosen VS Code pages. Put Stage + Next on canonical physical cell 9 (Corsair 9 / Razer 7), put Undo Stage on canonical physical cell 6 (Corsair 6 / Razer 4), and render Undo normally without a red cross. This child-only swap must not change top-level cell 6 Intelligence on Demand or top-level cell 9 Keys mode.

**Guard:** A latest explicit physical success clears an older failure marker, but relocating a working action does not prove its new button placement. Preserve Undo's accepted Better Git F16 behavior and require a separate physical press before calling Stage + Next accepted on its new cell 9.

**Verification:** The focused VS Code mapping and HUD suite passed 79 tests, and the clean full gate passed 523 Swift tests, 6 extension tests, 17 generator tests, generated-rule parity, both Karabiner lints, packaging/version checks, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.87 (build 93) is installed as PID 8200 with executable SHA-256 `af9bcac95c80f1feaa9c98ec74e711f1df6b99015d096e90bebc6c23649d2232`, Team ID `T34G959ZG8`, CDHash `de0bbaed50137536822aaad33d679b80e24f8376`, Accessibility authorization, and command-socket ownership. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `6c46f626dec9f36d72fe1d9e57e6f1c36e32a6ad2a99fc5856c2d6917280a607`. Ethan already physically accepted Undo's semantics; physical acceptance still requires one Stage + Next press on its new cell 9 and one Undo press on its new cell 6 to confirm the relocated cells on the live build.

## 2026-08-20 — Treat secure fields as ordinary Keypad keyboard targets

**Trigger:** Keypad refused to type into a password input and displayed that secure fields were blocked, even though Ethan required the mouse keypad to work in every editable input.

**Cause:** `AccessibilityTextTargetResolver` explicitly rejected the `AXSecureTextField` role before reaching the existing process-targeted keyboard output. That policy was not a macOS limitation and was not part of Ethan's requested security boundary.

**Fix:** Classify secure text fields as editable exact-element targets. Continue sending committed characters as process-targeted UTF-16 `CGEvent` keyboard events, with native process-targeted Backspace and Return. Never read `AXValue`, use the pasteboard, or synthesize Command-V.

**Guard:** The real security boundary is the unlocked-session lease, Accessibility trust, exact focus/application anchoring, and cancellation on focus or app change. Do not equate a field hiding its contents with permission to disable ordinary keyboard input. Pin `AXTextField` plus `AXSecureTextField` classification in tests and retain a physical password-field acceptance gate after the signed install.

**Verification:** The focused Keypad/text-target suite passed 85 tests, and the clean full gate passed 523 Swift tests, 6 extension tests, 17 generator tests, generated-rule parity, both Karabiner lints, packaging/version checks, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.86 (build 92) is installed as PID 90234 with executable SHA-256 `1314df3ccbb072d4869a835824687388e6b4d700e8597612ce6d86d57991de74`, Team ID `T34G959ZG8`, CDHash `a6dad303249395490f5ea55f37c5d05ce1475088`, Accessibility trust, and command-socket ownership. The embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `6c46f626dec9f36d72fe1d9e57e6f1c36e32a6ad2a99fc5856c2d6917280a607`. Physical acceptance still requires typing a nonsecret sample into one secure/password input and confirming the clipboard remains unchanged.

## 2026-08-20 — Replace Stay profile apps through supported capture and exact read-back

**Trigger:** Ethan replaced OBS Studio with OBS++ and then made the current positions of the intended `Agentic Mouse Layout v1` applications authoritative while OBS++ was actively recording.

**Cause:** Stay persists Store/overwrite operations asynchronously, and a broad capture can include the wrong frontmost application or overwrite matching metadata. An immediate command return is therefore not proof that the requested app and frames reached the saved profile.

**Fix:** Back up Stay's database and preferences first. Verify the exact frontmost bundle before each supported Store/overwrite operation, poll Stay's persisted records until the expected bundle and current frames appear, remove the superseded application through Stay's own editor, and preserve existing title regular expressions. Never edit Stay's Core Data database directly.

**Guard:** Treat Ethan's explicitly arranged current windows as authoritative only for the intended profile applications. Compare every other profile semantically before and after, compare untouched target applications separately, keep both automatic restore settings disabled, and do not trigger a restore merely to validate a profile update—especially while OBS++ is recording.

**Verification:** `Agentic Mouse Layout v1` now contains nine stored windows across seven applications: Activity Monitor (three windows), ChatGPT, VS Code, Chrome, OBS++, Surfshark, and Telegram. Old `com.obsproject.obs-studio` rows are zero and `com.ethansk.obs-plus-plus` rows are one. Semantic hashes for every row outside this profile match before and after at `190f45609f0a98c01ae024060655a7d142031bbfcf8711d5492ed3d810de79ee`; untouched Chrome, VS Code, and Surfshark rows match at `c618671de38cad66704f3372d4d521184391595a607fadc32598abc5bc79d487`. Automatic restore remains disabled and the manual Control-Option-Shift-Command-A shortcut is unchanged. OBS++ remained recording throughout. Ethan then physically invoked Corsair 12 → 12 → 1 and reported that the restore worked; immediate read-back found OBS++ exactly at its stored `{{3441, -883}, {1010, 818}}` frame, proving the refreshed profile and physical Corsair route end to end.

**Follow-up verification (2026-08-21):** After Ethan resized the still-recording OBS++ window, a maintenance-only `Store All Windows for OBS++` → `Replace` operation changed its one stored frame to the exact live `{{3440, -905}, {1011, 952}}`. A semantic before/after comparison found no other profile-row change, the Stay database passed `PRAGMA integrity_check`, the preferences plist stayed byte-identical, both automatic-restore settings remained disabled, and OBS++ continued recording. For a one-app resize, prefer this exact supported app-only capture over a broad layout recapture, and never fire a restore merely to verify the saved frame.

**Follow-up verification (2026-08-23):** A later OBS++ recapture proved that `Store All Windows for OBS++` can include a transient app-owned `AXDialog` as well as the intended `AXStandardWindow`. Visual and Accessibility inspection identified the installed `/Applications/OBS++.app` main window by its `OBS++ 32.2.2-obs-plus-plus` title and exact live `{{3440, -905}, {958, 934}}` frame; read-back then exposed an additional anonymous `66×20` dialog row. Remove such auxiliary rows through Stay's supported `Agentic Mouse Layout v1` editor before accepting the capture. The final profile contains exactly one `com.ethansk.obs-plus-plus` window at the live main-window frame and zero `com.obsproject.obs-studio` rows; every non-OBS stored row remained semantically unchanged, both automatic-restore settings remained disabled, and OBS++ continued recording. No restore was fired merely to test the profile while recording.

**Follow-up verification (2026-08-23, Surfshark):** Surfshark has the same auxiliary-window hazard: an application-wide capture persisted both its live `800×600` `AXStandardWindow` and a hidden `66×20` `AXDialog`, both titled `Window`. Use Stay's supported active-window capture for Surfshark, then identify any already-captured helper row through a temporary descriptive label in Stay's editor before deleting it; row order alone is not a safe identity. The refreshed profile contains only the live Surfshark main window at `{{4542, -899}, {800, 600}}` and ChatGPT at `{{1689, 341}, {1402, 899}}`. OBS++, Telegram, Chrome, VS Code, and Activity Monitor remained semantically unchanged at hash `d12a5fa42ef545f3c8f17c0c1d2cfef0fe8b66085c91392f71d0642620f9b07d`; the final profile is still nine windows across the same seven applications, title match patterns remain `^ChatGPT$` and `.*`, automatic restores remain disabled, the restore-hotkey archive is unchanged, and `PRAGMA integrity_check` returns `ok`.

**Follow-up verification (2026-08-25):** A clean one-row OBS++ capture did not guarantee restoration. A real Corsair 12 → 12 → 1 request reached Stay, which restored the other six profile applications but logged `com.ethansk.obs-plus-plus` as `WAS UNMATCHED` during both position and size phases. The persisted OBS++ row still pointed at the intended titled `AXStandardWindow`, so another recapture was not the fix. Set that row's supported Stay title pattern to `^OBS\+\+ ` and enable **Use Title Match Pattern Exclusively** through Stay's editor; the stable prefix matches the titled main window across version, profile, and scene suffix changes while excluding the anonymous helper dialog. Read-back proved exactly that pattern and exclusive flag on stored row 269, the saved `{{3440, -905}, {958, 934}}` frame remained unchanged, both automatic-restore settings remained disabled, and `PRAGMA integrity_check` returned `ok`. Treat this as implemented but not end-to-end verified until one later physical Corsair restore logs an OBS++ match and the live frame reaches the stored frame. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

## 2026-08-20 — Use an ordinary reserved chord for Stay, not Quartz F14

**Trigger:** Agentic Mouse showed `Stay restore requested`, but Stay did not move any window. Ethan required preservation of the first saved `Agentic Mouse Layout v1` and an end-to-end movement-and-restore test.

**Cause:** Agentic Mouse's exact Quartz F14 down/up reached a listen-only event tap with key code 107, but Stay's MASShortcut/Carbon global-hotkey path did not activate. The same F14 sent by macOS System Events arrived through a different system path and restored the layout, proving the saved profile was healthy and the failure was event delivery rather than window matching.

**Fix:** Record a reserved Control-Option-Shift-Command-A global shortcut in Stay through its supported Settings UI, then emit physical key code 0 with a complete hardware-like modifier lifecycle from Agentic Mouse's existing long-lived HID event source. Keep the one-request-per-Extra-Utilities-visit latch and truthful requested/already-requested feedback. Do not use Stay AppleScript, UI automation, a helper process, or automatic restoration.

**Guard:** A successfully created or observable synthetic key event is not proof that a Carbon/global-hotkey destination accepted it. For future external shortcuts, displace one harmless target, compare its exact frame before and after, and prefer an ordinary reserved key chord when a function-key event is ignored. Preserve and compare the destination's stored state before testing.

**Verification:** Before the code change, the live Stay database and the task-owned known-good backup contained the same nine stored frames. A standalone copy of the old Quartz F14 path left `CPU History` at `4750,-299`; macOS System Events restored it to the saved `4722,-473`. After Stay recorded the reserved chord, the same native chord lifecycle used by Agentic Mouse restored a deliberately displaced `CPU History` window from `4802,-413` to exactly `4722,-473`, size `610x280`. The focused executor suite passed 13/13 and the final clean gate passed 523 Swift tests, 6 extension tests, 17 generator tests, generated-rule checks, packaging/version checks, and shell syntax; the added coordinator regression proves that a failed post leaves the retry latch clear and gives no false requested feedback. Developer-ID-signed Agentic Mouse v1.0.85 (build 91) was installed with executable SHA-256 `d4cdcaddcfa8c36c2e0a18647a38d0042eb65dea8a7ebd72e69e8499dcbd862f`; the later accepted v1.0.86 install preserved this route. Its command socket and Accessibility trust were live, while the embedded SDK, Agentic Mouse config, and Karabiner config retained SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `6c46f626dec9f36d72fe1d9e57e6f1c36e32a6ad2a99fc5856c2d6917280a607`. The live installed Corsair command route restored deliberately displaced `CPU History`, Telegram, and Surfshark windows to the exact original frames, and every other saved window also matched the untouched profile afterward. On 20 August Ethan physically invoked Corsair 12 → 12 → 1 against the refreshed OBS++ profile; immediate read-back found OBS++ at its exact saved frame, completing physical Corsair acceptance.

## 2026-08-20 — Latch slow external actions and report requests honestly

**Status:** Superseded for transport by the reserved Control-Option-Shift-Command-A chord documented above. On 2026-10-17 Ethan explicitly rejected the one-request-per-visit latch; only the in-flight move/dispatch transaction now suppresses repeat presses. Honest requested-versus-confirmed feedback remains required.

**Trigger:** Ethan physically opened Extra Utilities and pressed Organize Windows while his windows were out of place. The HUD gave no visible result, so he retried; the live log recorded nine accepted presses in eight seconds while Stay did not visibly respond immediately.

**Cause:** The first implementation treated successful Quartz event submission as a completed action, left all later presses enabled, and updated only the selected card border. Stay owns the actual multi-display restore and can take several seconds; Agentic Mouse has no supported completion callback. Silence therefore encouraged a queue of repeated F14 restores without any truthful indication of what had happened.

**Fix:** Allow only one Organize Windows request per Extra Utilities visit. Immediately show `Stay restore requested` as informational—not confirmed—then show `Stay restore already requested` for later presses without emitting another F14. Exiting and deliberately re-entering Extra Utilities resets the latch for an intentional retry.

**Guard:** External one-shot actions with no authoritative result API must distinguish request submission from destination confirmation. Do not infer Stay success from CGEvent creation, do not let uncertainty generate repeated destructive/rearranging work, and never add an arbitrary timer that silently re-enables the action while the external app may still be processing.

**Verification:** The focused 74-test mode/utility suite and the full gate passed: 522 Swift tests, 6 extension tests, 17 generator tests, generator freshness, both Karabiner lints, packaging/version checks, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.84 (build 90) is installed as PID 8064 with executable SHA-256 `b3bcabcf22e2cdfb2a89eb80f73494a54336a37ad334058bb35bb0f2bbbef18c`. Live logs prove the active macOS session, Accessibility trust, event tap, Karabiner command socket, iCUE reconnection, and both exact-device keypad routes. The embedded iCUE SDK, Agentic Mouse config, and live Karabiner configuration remain byte-identical; the install and automated checks emitted no F14 restore. Physical acceptance still requires one deliberate request and observation of Stay's resulting layout.

## 2026-08-20 — Nest infrequent manual utilities without changing device transports

**Status:** Superseded for transport by the reserved Control-Option-Shift-Command-A chord documented above. The nested page, canonical cell mapping, manual-only ownership, and universal exit remain current.

**Trigger:** Ethan wanted the spare physical cell 12 inside Utility to open an `Extra Utilities` page, with a manual Stay window-layout restore and the existing universal cell-10 exit.

**Cause:** Top-level physical cell 12 already opens Utility and both exact devices already deliver all twelve canonical press/release cells while a runtime mode is active. Replacing the top-level action or adding an iCUE/Karabiner transport would have duplicated ownership and regressed the accepted Utility entry.

**Fix:** Preserve top-level cell 12 as Utility, then reinterpret the same canonical cell only inside Utility as the nested Extra Utilities entry. Put `Organize Windows` on canonical cell 1 (Corsair printed 1 / Razer printed 3) and emit one unmodified F14 down/up lifecycle through the existing unlocked-session and Accessibility-gated semantic executor. Stay remains the profile and window-placement owner; Agentic Mouse never restores automatically and never uses Stay AppleScript or UI automation.

**Guard:** Keep page semantics above the shared canonical crosswalk, preserve universal cell 10 as the direct exit to Default, and leave live iCUE/Karabiner bytes unchanged. Tests must pin both mice's printed projections, page navigation, single press-only dispatch, exact F14 lifecycle, lock/TCC failure paths, and absence of automatic restore. Physical acceptance still requires one deliberate restore from each mouse after the signed install.

**Verification:** The full gate passed 521 Swift tests, 6 extension tests, 17 generator tests, generator freshness, both Karabiner lints, packaging/version checks, and shell syntax. Developer-ID-signed Agentic Mouse v1.0.83 (build 89) is installed as the sole PID 57526 with executable SHA-256 `474681fe23b16b10c5fddfef45c9a43cb9b6e51f1498cae5203294356ea1c768`; its designated requirement and deep/strict signature validate. The system Accessibility grant is current and certificate-based, the Karabiner user-command socket is owned by PID 57526, and the embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and `6c46f626dec9f36d72fe1d9e57e6f1c36e32a6ad2a99fc5856c2d6917280a607`. No F14 restore was emitted during automated verification; physical page navigation and one deliberate Stay restore remain Ethan-owned acceptance.

## 2026-08-19 — Reuse the app-mode entry cell as a child-only exit

**Trigger:** Ethan wanted every automatic or manually selected app-specific child to exit through the same physical cell 2 that opens frontmost-app mode, while preserving universal cell 10 as Exit.

**Cause:** The app pages treated cell 2 as an ordinary action slot. Merely changing the HUD label would have left the old action reachable on release or after a later rendering change, and the parent Choose App selector legitimately uses cell 2 to select Terminal.

**Fix:** Reserve physical cells 2 and 10 structurally on every `.appSpecific` child, consume both press/release phases, and let either press end the mode. Keep the parent `.appSelector` exception: cell 2 selects Terminal there and cell 10 exits. Render both child cards from the same exit rule in specialized, data-driven, and unsupported app definitions. Move Codex New Chat to cell 5, move Chrome Hold 2× Speed to cell 7, retire the redundant broken Codex New Voice Chat card, and remove the displaced Quick Open/New Window or packed starter-page cell-2 actions rather than leaving hidden collisions.

**Guard:** Automatic and manual journeys must keep sharing `AppSpecificTarget.definition`. Tests must pin both exits on every configured and unsupported child, verify cell-2 release is inert, prove selector cell 2 still chooses Terminal before becoming Exit, and reject any app action assigned to either reserved exit cell.

**Verification:** The full gate passed 518 Swift tests, 6 extension tests, 17 generator tests, generator freshness, both Karabiner lints, and packaging/version checks. Signed Agentic Mouse v1.0.82 (build 88) was installed as PID 80257 with executable SHA-256 `3a1282d8f2e2f253acd6edd6df55fc1fbf9e23645b603dad4faf3c8e97d2f934`; the embedded iCUE SDK, live Agentic Mouse config, and live Karabiner configuration remained byte-identical.

## 2026-08-18 — Keep Chrome history navigation in the Default base map

**Status:** Superseded in part on 2026-08-20. Chrome history navigation still belongs only to Default mode, but Chrome child cell 8 is now the distinct non-history `Close current window` action.

**Trigger:** Chrome mode exposed separate Back and Forward cards, and the Forward card zoomed the page instead of navigating history on Ethan's active Dvorak layout.

**Cause:** The child action synthesized Command-Left-Bracket / Command-Right-Bracket by physical key code. That layout-sensitive transport was not equivalent to the already-working native auxiliary-button Forward/Back behavior in the Default map.

**Fix:** Remove Chrome-specific Back and Forward actions completely. Keep Chrome cell 8 as an honest Spare, move New Tab to physical cell 5, move Reload Current Tab to physical cell 6, and later reuse cell 7 for Hold 2× Speed when app-child cell 2 became a duplicate Exit. Preserve browser history navigation only in the Default base map.

**Guard:** Automatic and manual Chrome journeys must share this one `ChromeMode.definition`. Tests must reject Back/Forward history actions, keep close-tab/window distinct from history, and pin New Tab/Reload on cells 5/6. Never reintroduce Command-Bracket browser history shortcuts as a substitute for the native base mouse buttons.

## 2026-08-18 — Keep frequent Codex Steer under the closest thumb cell

**Trigger:** Ethan uses Steer Queued Message frequently and asked for it on Corsair printed 1, with the less-frequent Voice Mic toggle moved to Corsair printed 9.

**Fix:** Swap only the canonical Codex action cells: Steer uses physical cell 1 and Mute/Unmute Voice Mic uses physical cell 9. Project both through the established crosswalk, so the left-handed Razer shows Steer on printed 3 and Voice Mic on printed 7. Keep the action executors and shortcuts unchanged.

**Guard:** Automatic frontmost Codex mode and manually selected Codex mode must continue to share `CodexMode.definition`. Pin both canonical cells and both devices' printed projections in tests; never interpret a Corsair-number request as permission to diverge the Razer semantics unless Ethan explicitly asks for device-specific behavior.

## 2026-08-18 — Resolve Realtime Voice through the active Dvorak modifier path

**Trigger:** Codex Open Side Chat and Mute/Unmute Voice Mic were physically accepted, but both Voice Mode cards still did nothing even though Agentic Mouse reported dispatching Codex's configured Control-Shift-V `realtimeVoice` hotkey.

**Cause:** The selected input source is `DVORAK - QWERTY CMD`. Control+Shift does not activate its QWERTY-Command remap. macOS key code 9 therefore resolves to semantic `k`, not `v`; a direct `UCKeyTranslate` probe pinned key code 47 as semantic `v`. The earlier Side Chat repair was the same class of bug: its accepted Command+Option-S route uses key code 41 rather than QWERTY-S key code 1.

**Fix:** Keep the supported foreground System Events transport and Ethan's existing Codex binding unchanged, but send key code 47 with Control+Shift for both Voice Mode and New Voice Chat. Continue to invoke `realtimeVoice` directly without creating a plain Command-N chat first. Do not return to `AXPress` or coordinate clicking: the current sidebar exposes an exact enabled `Start new voice chat` button, but prior live testing proved that a successful Accessibility press did not make Electron perform the action.

**Guard:** Pin the physical keycode and modifiers in the executor and AppleScript-generation tests. Treat displayed shortcut letters as semantic characters that must be resolved against the active modifier/layout path. Clear repair markers only from Toggle Terminal, Open Side Chat, and Voice Mic, which Ethan explicitly accepted; keep Voice Mode and New Voice Chat marked until a later physical success report.

## 2026-08-18 — Coalesce paired DPI releases before VoiceInk Primary gestures

**Trigger:** Pressing and releasing both Razer DPI buttons together emitted two normalized VoiceInk++ Primary chords, so the first could begin recording and the second immediately stop or cancel it.

**Cause:** Karabiner exclusively owns the Razer and Corsair keyboard interfaces and normalizes F21, F22, and F19 into the same Primary shortcut. VoiceInk++ cannot recover the originating transport. Its old 500 ms generic shortcut cooldown is intentionally bypassed for Primary because applying it would erase the accepted 450 ms double-click pause and triple-click clipboard gestures.

**Fix:** Keep all three exact-device transports release-only and make VoiceInk++ the single coalescing owner. Before its existing Primary gesture classifier, accept the first complete chord immediately and discard only a second complete chord whose event timestamp is within 90 ms. Do not add a second timer in Agentic Mouse or Karabiner and do not attempt passive raw-HID source sniffing while Karabiner holds exclusive ownership.

**Guard:** Pin the narrow duplicate window, handler-level `.starting` cancellation race, deliberate double/triple timing, modifier normalization, Primary/Next isolation, recovery, HUD, queue, and lock behavior in VoiceInk tests. Require physical F21, F22, F19, paired-release-from-idle, paired-release-while-recording, deliberate double, genuine triple, both Next routes, and locked-session acceptance before closing the hardware item.

**Verification:** The signed installed VoiceInk++ v2.0.303 source is `c109d7b24bc64bbc94eddb44b3362a89b3d7a932` with implementation commit `b10650016afe4a5147958d43dac973d7b1ad8284`; executable SHA-256 is `9f463eefac137e20d8839295fb2a3fad04d1c85a54f6bdf097ec7a9e2d7d3834`. After the canonical Xcode action stalled for ten minutes with zero named tests, the documented already-built-bundle fallback passed 249/249 named tests across 8/8 suites with zero failures. The pre-install recording completed without interruption and official `/Applications/VoiceInk.app` remained byte-identical.

## 2026-08-18 — Reconstruct wheel ratchets and post hardware-like shortcuts

**Trigger:** One physical wheel ratchet could arrive as several phase-free Quartz events, so Copy/Paste repeated, two-state system controls could toggle themselves back, and Magnet often failed to traverse a second display even though the same physical Control-Option-Arrow shortcut worked from the keyboard.

**Cause:** The HUD diagnostic throttle never changed action cadence. Most wheel actions posted synthetic events synchronously from the event-tap callback, modifier keys used ordinary key-down events rather than `flagsChanged`, each call created a fresh event source with the default local-event suppression interval, and Magnet emitted an unpaced six-event burst before its previous animated placement had committed. A queued Magnet request could also outlive the physical hold through a main-queue race.

**Fix:** Give every `WheelChordControl` an explicit semantic dispatch policy. Brightness and Zoom remain continuous; Horizontal Scroll, Copy/Paste, Chrome Tabs, and Magnet coalesce same-direction raw bursts while accepting an immediate reversal; Mission Control / Show Desktop, App Exposé, and Spaces act once per physical hold. Post all synthetic keyboard work only after returning from the Quartz callback through one long-lived HID source with local suppression disabled, real `flagsChanged` modifier transitions, pre-created events, increasing timestamps, and bounded dwell. Reconstruct Magnet detents with a 150 ms quiet window, serialize them 400 ms apart through a three-request FIFO, and reject or cancel pending work when the exact hold releases or the input lease closes.

**Guard:** Never use the HUD throttle as an action debounce, never debounce analogue Brightness/Zoom, and never blindly drop a direction reversal. Pin action cadence, raw-burst suppression, physical event phases/flags, Magnet FIFO order/depth, release cancellation, lock teardown, and generated/live-state preservation in tests. Keep Magnet and Mission/Desktop marked `❌` until Ethan physically accepts both directions; successful event creation is not proof that the destination app handled the shortcut.

**Verification:** The focused 45-test wheel/executor suite and the full gate passed: 515 Swift tests, 6 extension tests, 17 generator tests, generator freshness, both Karabiner lints, the app-version contract, and packaging-script syntax. Signed Agentic Mouse v1.0.78 (84), executable SHA-256 `30c6b799d10872226164377fb31a41e3ee459ed6702bcaa49065cbaa9bae5ce4`, is installed as PID 87040 with Accessibility trust, command-socket ownership, embedded audited iCUE SDK SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, config SHA-256 `e762a0851f7f202c9353e68ded68cb426d2126bfc8773d33400feb92a71bd3e7`, and live Karabiner SHA-256 `6c46f626dec9f36d72fe1d9e57e6f1c36e32a6ad2a99fc5856c2d6917280a607`. Physical wheel and cross-monitor Magnet acceptance remains open.

## 2026-08-18 — Replace Utility window cycling with native App Exposé

**Trigger:** `App Windows + Wheel` cycled the frontmost app with Command-` / Shift-Command-`, but Ethan clarified that he meant the native four-finger swipe-down view of all windows for the current app.

**Fix:** Keep shared physical cell 5 in the existing held-wheel router, rename it `App Exposé + Wheel`, ignore and consume wheel-up, and map the first wheel-down per physical hold to this Mac's enabled Application Windows symbolic hotkey 33: Control-Fn-Down. Route it through `SystemOverviewActionExecutor` rather than Accessibility or Dock UI automation.

**Guard:** Treat App Exposé as a system toggle and allow only one invocation per physical hold; extra ratchets must remain consumed until release. Pin the local keycode/flags, down-only direction, one-action latch, duplicate-press resistance, HUD copy, and shared Corsair/Razer physical cell in tests. The 17 August Command-` window-cycle entry below is superseded.

**Verification:** The full gate passed 509 Swift tests, 6 extension tests, 17 generator tests, generator freshness, both Karabiner lints, the app-version contract, and packaging-script syntax. Signed Agentic Mouse v1.0.77 (83), executable SHA-256 `df643dc459adc75ebf48faf9d06702fc2cb0aa0888c3c0e4a03ee996eae9972c`, is installed and Accessibility-trusted with the prior config, live Karabiner file, and embedded audited iCUE SDK preserved. Physical App Exposé acceptance remains open on both mice.

## 2026-08-18 — Limit Spaces to one move per physical hold

**Trigger:** Multiple wheel ratchets during one held top-level Spaces chord jumped across several desktops, which made the compact gesture too easy to overshoot.

**Fix:** Let the first accepted phase-free wheel event after physical cell 1 is pressed choose Space Right or Space Left from its sign and post exactly one configured Control-Fn-Arrow lifecycle. Consume every later ratchet, including a reversed sign, without another action until the real release clears the hold and the next press re-arms it.

**Guard:** A duplicate press command cannot re-arm an already-held Spaces chord. Reset on release, source loss, lock, sleep, reload, event-tap teardown, and app shutdown. Keep Horizontal, Utility, Chrome Tabs, and Magnet per-ratchet; pin both the one-action latch and those unaffected families in tests.

## 2026-08-18 — Derive app-specific starter pages from measured use and one canonical definition

**Trigger:** Most recognized apps still showed Spare cards even though Ethan wanted immediately useful starter controls for the apps he actually uses, available through both frontmost detection and the lower-priority manual chooser.

**Fix:** Rank apps from aggregate Screen Time `/app/usage` durations without reading titles, URLs, messages, or document text; corroborate the result against installed bundle identities and the Dock. Derive commands from each installed app's exact Accessibility menu accelerators plus current official shortcut documentation. Put ordinary shortcut-only pages in `StandardAppMode`, keep stateful/gesture pages specialized, and resolve both journeys through the same `AppSpecificTarget.definition`.

**Guard:** Universal cell 10 remains Exit, shortcut cells must be unique, and every action stays bounded by lock, Accessibility, exact bundle, and running-process gates. Do not invent a shortcut to fill a slot, expose private usage hours in public docs, or activate an app merely to simulate background delivery. Keep maintenance apps sparse when their real menu exposes only a few safe commands, and require physical acceptance before treating a starter map as final.

## 2026-08-18 — Finish requested Agentic Mouse changes in the installed app

**Trigger:** A fully tested Keypad correction was left only in source because an older one-turn no-silent-install boundary was incorrectly treated as a permanent project rule.

**Fix:** Treat an explicit request to change or fix Agentic Mouse as authorization for the repository's normal stable signed install/relaunch completion step. After the full gate, bump both real version identifiers once, preserve the installed bundle as rollback, warn before the brief restart, install and relaunch the exact `/Applications` path, then read back identity, hashes, PID, socket, and preserved live state.

**Guard:** Stop short only for an explicit source-only/no-install instruction, a current ownership or safety conflict, or a real user-only permission gate. Never confuse automated/install verification with physical acceptance, and never extend this narrow app-install authority to Karabiner, iCUE, permissions, firmware, publication, or unrelated software.

## 2026-08-18 — Keep runtime Keypad labels physical and put editing on the back corner

**Trigger:** The runtime Keypad still displayed the historical phone `* / 0 / #` bottom row and spent its rear controls on Shift and Space/Return, leaving no convenient Backspace. The Razer's large labels therefore looked vertically wrong even though its small source labels used the correct crosswalk.

**Fix:** Keep universal cell 10 as Exit, make cell 11 Space, and make cell 12 tap Backspace or hold Return. Remove the runtime Shift control. For `.modesKeypad`, render each large legend from `PhysicalCell.printedSide(on:)` instead of `MultiTapKey.keypadLegend`; this gives Corsair 1–12 and places Razer printed 1 at its real top-right position without changing canonical semantics.

**Guard:** Retain the classic phone glyphs only for the standalone historical keymap. Runtime source labels and big positional legends must agree, cell 3 must remain DEF, cells 1–9 retain digit holds, and cell 10 must remain the universal exit. Pin both source grids and the tap/hold command lifecycles in hardware-free tests, then require a physical both-mouse typing sweep.

## 2026-08-18 — Keep Chrome New Tab browser-native and share one app definition

**Superseded placement:** New Tab was first added on physical cell 6. The current top entry moves it to physical cell 5 when Reload and New Tab are swapped.

**Trigger:** Ethan requested a New Tab button in Chrome mode.

**Fix:** Add `New tab` on canonical physical cell 6 (Corsair printed 6 / Razer printed 4) and send Chrome's standard Command-T accelerator directly to the running Chrome process on press only. Source the card from the same `ChromeMode.definition` used by automatic frontmost-app mode and manual Choose App → Chrome.

**Guard:** Preserve release as inert, the lock and Accessibility gates, Chrome's current focus/window state, and every existing Chrome control. Mark the card normal until a physical failure is reported; awaiting acceptance alone is not a broken-control marker. Pin the canonical cell and exact key code/flags in tests, then require one physical New Tab invocation from each mouse before acceptance.

## 2026-08-18 — Keep HUD repair markers tied to Ethan's latest physical report

**Trigger:** Source changes and successful automated checks repeatedly made a control look finished even when Ethan's latest physical attempt still failed. Edit Queued Message is the clearest current example: its card exists, but pressing it does nothing.

**Fix:** Give each `ModeHUDLegendItem` an explicit `ModeHUDControlStatus`. Render `reportedBroken` as a red-cross suffix on the exact source label (`Corsair n ❌` or `Razer n ❌`) while leaving the action title and shared semantic mapping unchanged. Reconcile that state from the chronological physical reports: a later explicit success clears an earlier failure; a source fix, test pass, reinstall, or lack of testing does not.

**Guard:** Do not mark merely untested controls. Keep a combined wheel card marked when either direction remains broken or materially unreliable. Remove retired controls instead of preserving them with a cross. Update source, tests, the hardware reference, and the outstanding-item acceptance record together whenever a physical report changes a marker.

## 2026-08-17 — Resolve Codex Side Chat through the active Dvorak modifier path

**Trigger:** Open Side Chat reported successful System Events dispatch but did not toggle Codex's side chat. Ethan identified that he physically invokes the displayed Command-Option-S accelerator from the semicolon-position key, not the QWERTY S-position key.

**Cause:** The selected input source is `DVORAK - QWERTY CMD`. With Command+Option held, Codex's semantic S accelerator is reached through macOS key code 41, the physical semicolon position. Agentic Mouse was sending key code 1, the physical QWERTY S position, so System Events honestly sent the wrong layout-resolved character.

**Fix:** Keep Codex frontmost and retain the supported System Events route, but send key code 41 with Command+Option for `openSideChat`. Do not change Ethan's Codex keyboard shortcut or globally change shortcut dispatch for unrelated actions.

**Guard:** Pin the exact physical key code and modifiers in both executor and AppleScript-generation tests. Treat the menu's S as a semantic character, not proof that QWERTY key code 1 is correct under a non-QWERTY input source with multiple modifiers. Require physical toggle acceptance before calling Side Chat fixed.

## 2026-08-17 — Pace repeated Magnet accelerators without dropping ratchets

**Trigger:** One Utility Magnet wheel ratchet could move the frontmost window, but immediately ratcheting Right again usually failed at the display boundary even though the identical physical Control-Option-Right shortcut traversed monitors reliably.

**Cause:** Every accepted detent posted a complete six-event Magnet shortcut immediately. Magnet animates placement and derives the next Right/Left result from the window's newly committed frame and screen. A second synthetic accelerator could therefore arrive while Magnet still held the previous placement state. Event creation and a posted-shortcut log proved only dispatch, not that Magnet had committed the first move.

**Fix:** Keep the working physical Control-Option-Arrow lifecycle, but pass accepted Magnet detents through one main-actor FIFO sequencer with a 250 ms minimum interval between shortcut posts. Preserve order and direction and never discard a legitimate ratchet. Log accepted queue depth and each actual post separately so a physical trace can distinguish duplicated ingress from Magnet handling.

**Guard:** Do not add a blind global debounce or return to menu automation. Cancel queued requests on lock, sleep, mode/source teardown, reload, or shutdown so a late shortcut cannot move a window after its input lease ends. Pin FIFO order, interval, per-source cancellation, lock cancellation, and stale callback rejection in tests; retain slow and rapid both-mouse, multi-display physical acceptance.

## 2026-08-17 — Use System Events for current ChatGPT Electron accelerators

**Trigger:** In installed Agentic Mouse v1.0.69 (75), Open Side Chat did nothing, Voice Mode did nothing, and New Voice Chat created only a plain chat. The current app is `/Applications/ChatGPT.app` 26.810.52044 with bundle identifier `com.openai.codex`.

**Cause:** The app still registers Command-Option-S for `openSideChat`, while the new sidebar Voice control uses the OS-global `realtimeVoice` command on Control-Shift-V. Complete Quartz key lifecycles and exact `AXPress` calls both reported success while Electron performed no action. The same shortcuts sent through macOS System Events immediately opened Side Chat and started/stopped the Realtime Voice overlay.

**Fix:** Keep ChatGPT frontmost and dispatch these Electron app/global accelerators through `NSAppleScript` to System Events. Map both Voice Mode and New Voice Chat to the current Realtime Voice shortcut; it creates the voice thread directly, so never create a plain Command-N chat first. Keep renderer-owned commands on the existing PID-targeted path.

**Guard:** Use only fixed keycodes and the four supported modifier flags; reject any unsupported flag. Keep the lock, Accessibility, frontmost-app, and exact-process gates. Preserve Ethan's existing Codex shortcuts and label results as sent until an authoritative UI state change is observed. Do not regress to Quartz timing tweaks or Accessibility-button success claims.

## 2026-08-17 — Preserve physical arrow flags in Magnet's global shortcut

**Trigger:** The Accessibility menu-command workaround moved windows within one display but did not reproduce the cross-monitor behavior Ethan gets from Magnet's configured Control-Option-Left/Right keyboard shortcuts.

**Cause:** The earlier global sender used Control and Option but omitted the physical arrow event's `maskSecondaryFn` and `maskNumericPad` flags. That produced terminal escape sequences while failing to reproduce Magnet's registered accelerator. A read-only Magnet preference/Accessibility audit confirmed its enabled shortcuts are Carbon keycodes 123/124 with Control+Option, and a disposable TextEdit probe proved the complete shortcut reaches Magnet.

**Fix:** After the wheel callback returns, post one pre-created six-event lifecycle from one HID event source: Control down, Option down, Arrow down/up with Control+Option+SecondaryFn+NumericPad, Option up, Control up. Let Magnet own placement and any display traversal; do not imitate it through menu-bar Accessibility actions.

**Guard:** Pin every keycode, phase, and flag. Build the whole sequence before posting so allocation failure cannot strand a modifier. Keep lock and Accessibility gates, one detent per action, and dual-source fail-closed routing. Retain a physical both-mice, multi-display acceptance gate rather than claiming cross-monitor success from event creation alone.

## 2026-08-17 — Prefer Codex's built-in Command-Return Steer shortcut

**Trigger:** The queued-message Steer card used brittle Accessibility-tree discovery because earlier investigation incorrectly treated Steer as an unbound row-only action. Ethan identified Codex's actual built-in Steer accelerator as Command-Return.

**Fix:** Route `CodexModeAction.steerQueuedMessage` through the same bounded, lock-gated, Accessibility-trusted `CGEvent.postToPid` dispatcher as Codex's other built-in shortcuts: one Command-Return key down/up cycle targeted to the running Codex process. Keep queued-row Accessibility discovery only for Edit Queued Message, which still has no keyboard accelerator.

**Guard:** Pin the exact Return keycode and Command flags in executor tests. Do not replace a working Codex built-in accelerator with UI automation, and do not describe successful event posting as proof that Codex completed the action.

## 2026-08-17 — Keep app-window cycling inside the shared held-wheel router

**Status:** Superseded by the 18 August native App Exposé mapping above.

**Trigger:** Ethan assigned Utility physical cell 5 to cycle the frontmost app's windows with one ratcheted-wheel control instead of spending two cells.

**Fix:** Add one shared `applicationWindowCycle` control to the existing exact-device Utility press/release lifecycle. One wheel-up detent posts a bounded Command-` key down/up cycle; one wheel-down detent posts Shift-Command-`. Reuse the source-owned wheel state, one-detent routing, lock gate, Accessibility gate, ambiguity handling, and release teardown rather than creating a second monitor or device-specific map.

**Guard:** Keep the action canonical on physical cell 5 for both mice, leave the frontmost app active, attempt key-up even after a failed key-down, and never retain global Command or Shift state between detents. Pin direction, keycode 50, modifier flags, HUD copy, exact-cell arming, and fail-closed errors in hardware-free tests; retain physical next/previous-window acceptance on both exact mice.

## 2026-08-17 — Invoke Magnet's command instead of synthesizing its shortcut (superseded)

**Status:** Superseded by the later physical-arrow-flag probe above. The failure applied to an incomplete synthetic arrow event, not to every complete Control-Option-Arrow lifecycle.

**Trigger:** Utility's Magnet card counted and consumed wheel ratchets, Magnet was running with enabled Control-Option-Left/Right shortcuts, but no window moved. With a VS Code terminal focused, the wheel printed `^[[1;7C` / `^[[1;7D`, proving the exact Control-Option-Arrow events leaked into the frontmost app.

**Historical diagnosis:** This was initially blamed on all synthetic Quartz shortcuts after the terminal consumed `^[[1;7C` / `^[[1;7D`. The later physical-event trace proved that conclusion was too broad: the rejected sequence omitted the physical arrow flags, so it was not a complete hardware-equivalent accelerator. Karabiner's CLI still cannot inject keys, and its real VirtualHID client remains intentionally root-only, so moving this user-level runtime onto that transport would introduce the wrong privileged-helper boundary.

**Fix:** Return from the wheel callback, find the running signed Magnet app by its exact bundle identifier, resolve `AXExtrasMenuBar`, require its one pressable status item, open it, then press only its exact enabled `Left` or `Right` menu command. `AXUIElementPerformAction` can return `cannotComplete` when opening the status item even though menu tracking started; accept only that result or success, then use the command press result as the authoritative boundary. This preserves Magnet as the placement-policy owner and leaves its private preferences untouched.

**Guard:** Never send Magnet's global shortcut through CoreGraphics, because successful event creation proves neither interception nor placement. Do not traverse only application `AXChildren`; status extras live under `AXExtrasMenuBar`. Require Accessibility trust, exact bundle/role/title/action matching, one unambiguous status item, bounded traversal, status-menu opening, and fail-closed cleanup. Pin direction, lock gating, exact command names, and failure handling in tests; retain one-detent physical acceptance on both exact mice.

## 2026-08-17 — Keep the optional credential action discreet on mapping surfaces

**Trigger:** Ethan did not want a casual user of the Mac to learn from the Utility legend that one button can type a stored credential.

**Fix:** Keep the internal `.pasteStoredPassword` action and its device-local Keychain security boundary unchanged, but render its action title as exactly `PP` in the live legend and public mouse map. Use only `Private action.` as the public map detail.

**Guard:** Treat `PP` as discreet presentation, not authentication. Continue requiring the unlocked-session lease, Accessibility trust, and the `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` Keychain item; never move the credential into labels, logs, source, config, generated rules, or the clipboard.

## 2026-08-17 — Hide presenters directly after lock-state teardown

**Trigger:** Ethan required every visible legend to disappear when the Mac locks.

**Fix:** Keep the coordinator-owned destructive session teardown, then perform one final presenter-level `hide()` sweep across both source-specific mode presenters and both Keypad presenters. This also removes transient feedback panels and any panel whose coordinator already believes it is inactive. Unlock starts from the ordinary map and never restores the hidden HUD.

**Guard:** Treat coordinator shutdown and presenter hiding as complementary security boundaries. Pin the final sweep across both presenter families in a hardware-free test, keep the call after state teardown, and never make unlock reconstruct prior legend visibility.

## 2026-08-17 — Resolve app-specific HUD artwork from app identity, not bundled assets

**Trigger:** Ethan asked app-specific mode slots to use a blurred version of the named app's real icon, then immediately rejected an implementation that spread the icon across the entire HUD panel.

**Fix:** Put a stable `ModeHUDAppBackdrop` only on `ModeHUDLegendItem` cards that name a concrete app. The top-level current-app slot provides the exact running `.app` path and bundle identifier; named `Choose app` slots provide their canonical bundle identifiers. Resolve and cache the installed icon in `ScimitarUI`, then enlarge it and apply only moderate blur edge-to-edge inside that slot behind its white label, preserving enough shape to recognise the app.

**Guard:** Never apply the app icon to the outer panel, the selected child app page, selector spares, or unrelated cards. Prefer an existing exact bundle path, fall back to `NSWorkspace` bundle lookup, never copy or persist icon bytes, and rebuild the resolved-card dictionary from each snapshot so stale artwork clears. Pin top-level path identity, selector bundle identity, path precedence, bundle fallback, cache, and clear-on-refresh behavior in tests.

## 2026-08-17 — Compact Mission Control and Show Desktop into one wheel chord

**Trigger:** Ethan asked to reclaim one Utility slot by pairing the two system-overview actions on a held ratcheted wheel.

**Fix:** Utility physical cell 4 now owns one `Mission / Desktop + Wheel` control on both mice. Wheel up invokes Mission Control and wheel down invokes Show Desktop through the existing bounded `SystemOverviewActionExecutor`; physical cell 5 becomes Spare. Top-level physical cell 4 remains Horizontal Scroll and is unaffected outside Utility.

**Guard:** Keep the pair inside `WheelChordControl` rather than the one-press `directAction` route, consume exactly one accepted detent per action, preserve the existing Accessibility and unlocked-session gates, and test both direction resolution and shared Corsair/Razer printed-cell projection. The older direct cell-4/cell-5 layout below is historical and superseded.

## 2026-08-17 — Keep terminal interruption inside terminal-capable app modes

**Status:** The terminal-specific ownership remains current. The sentence that Utility cell 12 stayed Spare was superseded on 2026-08-20 when that cell became the nested Extra Utilities entry.

**Trigger:** Ethan clarified that Ctrl-C is contextual rather than a general Utility action and asked to reclaim Utility cell 12.

**Fix:** Remove Interrupt Terminal from `ModeUtilityAction` and leave Utility cell 12 honestly Spare. Add Terminal and iTerm to the shared automatic/manual app registry, and expose one `Interrupt terminal` card on app-specific physical cell 12 for VS Code, Terminal, and iTerm. Route every variant through the same bounded PID-targeted Control-C shortcut with the existing lock and Accessibility gates.

**Guard:** Detect exact bundle identifiers (`com.microsoft.VSCode`, `com.apple.Terminal`, and `com.googlecode.iterm2`), keep automatic and manual app journeys on the same definitions, never reactivate the Utility route, and require one harmless physical interrupt in each app before acceptance.

## 2026-08-17 — Rotate GitHub Pages asset keys when map data changes

GitHub Pages served Agentic Mouse JavaScript with `Cache-Control: max-age=600`, so a successful Pages build did not by itself prove that a returning browser would load a changed interactive map. Whenever public CSS or JavaScript bytes change, rotate the version query in every referring HTML file, then fetch the exact versioned live URL and require its SHA-256 to match the committed asset before calling the UI current.

## 2026-09-05 — Keep the scroll showcase usable outside its GPU scene

**Finding:** Projecting HTML buttons before Three.js updates the camera world matrix can place keyboard targets far outside the scene; focusing one then scrolls a hidden ancestor and blanks the chapter. Update the camera matrix before projection and use `overflow: clip` on the enclosing chapter. Manual Tab/arrow/Enter testing caught and verified this failure. (Codex task: 01a06ee5-4aa0-7a61-a029-704e5c44a8f2)

**Guard:** Keep the public actions in the existing `CELLS`/`LAYERS` map, render usable HTML controls before loading WebGL, and let visitor input permanently override the automatic scroll tour. Test both hands, long descriptions, narrow phone widths, and the no-WebGL grid. Full-bleed `100vw` imagery also needs horizontal clipping: a forced 16-pixel classic scrollbar verified that the page remains within the document width. Keep asset provenance and the detailed website workflow in `docs/SHOWCASE.md`; these previews do not prove physical native command delivery.

## 2026-08-17 — Fall back to a clipboard lease when an editor hides AX focus

**Status:** Historical and superseded for the active Keypad path by the direct-Unicode trial below. The ownership-marked implementation remains in source only as rollback evidence until physical acceptance is complete.

**Trigger:** Keypad entered normally over Spotify, but the focused Chromium-backed input produced `Could not determine what has keyboard focus` even though ordinary typing worked.

**Cause:** `AccessibilityTextTargetResolver` treated a missing or non-editable `AXFocusedUIElement` as proof that no text destination existed. Some custom/Chromium controls accept native Command-V while exposing only their frontmost application, so the fail-closed check rejected a real foreground editor before text output ran.

**Fix:** Keep exact AX element anchoring whenever it is available and keep secure AX roles blocked. Otherwise fall back to the unchanged frontmost application PID. Insert committed Keypad characters through one ownership-marked pasteboard lease and the ordinary Command-V lifecycle, then restore every prior pasteboard item only if that lease still owns the pasteboard. A newer user/app clipboard write always wins. Backspace and Return remain process-targeted native keys.

**Guard:** Re-resolve the destination before every irreversible event. An exact AX target still cancels on a same-app field move; an app-scoped fallback accepts stronger AX exposure in the same PID but cancels immediately on an app switch. Pin complete multi-format restoration, rapid consecutive characters, user clipboard races, target changes, late AX exposure, and native control keys in tests. Signed v1.0.54 (60) passed the full 481-Swift / 6-extension / 17-generator gate and retained Accessibility trust; physical Spotify entry remains the acceptance boundary.

## 2026-08-18 — Keep Keypad text direct and process-targeted

**Trigger:** After the clipboard fallback was installed, a dictated report described a suspicious Keypad 8 multi-tap interaction and Ethan asked to return to direct text delivery rather than altering the pasteboard.

**Fix:** Keep the AX resolver's exact-element-or-frontmost-PID safety boundary, but deliver committed characters as UTF-16 strings on process-targeted `CGEvent` key pairs. Accept a newly exposed AX element only when the captured anchor was application-scoped and its PID is unchanged. Backspace and Return remain process-targeted native keys.

**Guard:** Keypad must not read, write, lease, or restore the pasteboard and must not synthesize Command-V. Pin direct Unicode payloads, process targeting, same-PID AX strengthening, app-switch rejection, exact-element movement rejection, and native Backspace/Return in tests. Physical acceptance still needs an ordinary Cocoa field plus Spotify/Chromium before the unused clipboard fallback can be removed.

## 2026-08-17 — Keep Chrome reload browser-native and share one app definition

**Superseded placement:** Reload was first added on physical cell 5. The current top entry moves it to physical cell 6 when Reload and New Tab are swapped.

**Trigger:** Ethan requested a Chrome-mode button that reloads the current tab.

**Fix:** Add `Reload current tab` on canonical physical cell 5 and send Chrome's standard Command-R accelerator directly to the running Chrome process on press only. Source the card from the same `ChromeMode.definition` used by automatic frontmost-app mode and manual Choose App → Chrome.

**Guard:** Treat reload as browser chrome, not a page-level VoiceInk extension action. Preserve release as inert, lock and Accessibility gates, Chrome's current focus/window state, and every existing Chrome control. Pin the canonical cell and exact key code/flags in tests, then require one physical reload from each mouse before acceptance.

## 2026-08-17 — Compact paired Utility actions into held-wheel controls

**Status:** The compact physical-cell layout remains current. Its original Magnet menu-command transport is superseded by the complete keyboard-shortcut lifecycle documented at the top of this file.

**Trigger:** Ethan asked to reclaim Utility space by combining Copy/Paste on physical cell 3 and adding Magnet left/right window placement on physical cell 6.

**Fix:** Reuse the existing exact-device held-wheel state machine for both controls. Clipboard maps wheel up to one Command-V Paste cycle and wheel down to one Command-C Copy cycle. Magnet maps wheel up/down to one complete Control-Option-Right/Left accelerator lifecycle per accepted phase-free ratchet.

**Guard:** Remove Utility's old native one-press Copy/Paste Karabiner outputs so pressing or releasing the held control cannot fire an extra action. Keep Magnet as the placement-policy owner, preserve the unlocked-session and Accessibility gates, consume ambiguous dual-mouse holds without guessing, and require physical direction/one-ratchet acceptance on both exact mice.

## 2026-08-17 — Toggle VS Code's terminal, not its generic panel

**Trigger:** Ethan physically observed that VS Code mode's Toggle Terminal card closed an open terminal but did not reopen it.

**Cause:** Agentic Mouse translated the semantic terminal command to Command-J. That is VS Code's generic panel visibility shortcut, not the dedicated integrated-terminal toggle.

**Fix:** Translate `VSCodeModeCommand.toggleTerminal` to VS Code's documented Control-` `workbench.action.terminal.toggleTerminal` binding. Keep the physical cell, HUD title, shared automatic/manual app definition, and PID-targeted delivery unchanged.

**Guard:** Pin key code 50 plus Control in an app-shell regression test and explicitly reject the old Command-J pair. Require a physical close-then-reopen sequence before calling the installed route accepted.

## 2026-08-17 — Use Chrome's native accelerator for browser-owned DevTools

**Trigger:** Ethan requested an Open DevTools utility inside shared Chrome mode.

**Fix:** Add one canonical Chrome action on physical cell 3 (Corsair printed 3 / Razer printed 1) and deliver Google's documented Command-Option-I shortcut directly to the running Chrome process. Source the card from the same `ChromeMode.definition` used by automatic frontmost-app mode and the manual Choose App journey.

**Guard:** DevTools is browser chrome rather than page media, so do not route it through the VoiceInk YouTube extension. Handle press only, keep release inert, preserve the active Chrome mode, and require one physical open/close check on each mouse before calling the installed route accepted.

## 2026-08-17 — Keep terminal interruption keyboard-native and inside Utility

**Status:** Superseded twice. Terminal interruption moved into VS Code, Terminal, and iTerm app-specific cell 12; Utility cell 12 was temporarily Spare and now opens Extra Utilities under the 2026-08-20 design.

**Trigger:** Ethan requested a Ctrl-C mouse shortcut on physical cell 12 for stopping a running terminal command.

**Fix:** Preserve top-level physical cell 12 as the one-press Utility entry. Reuse the same physical cell only after Utility is active, where it posts exactly one Control-C key-down/key-up pair to the app that remained frontmost. A focused terminal interprets that ordinary keyboard chord as ETX/SIGINT; Agentic Mouse does not guess a PID, invoke a shell, or signal an unrelated process directly.

**Guard:** Keep the direct action behind the existing unlocked-session lease and Accessibility trust gates, attempt key-up even if key-down creation fails, mirror the canonical physical cell to Corsair printed 12 and Razer printed 10, and require one harmless physical terminal interruption before calling the live route accepted.

## 2026-08-16 — Treat browser speed boost as a leased physical hold, not two blind commands

**Trigger:** Ethan requested a Chrome-mode button that keeps the currently playing YouTube video at 2× only while the mouse button is physically held.

**Fix:** Forward both app-mode press and release phases to one source-aware `ChromeYouTubeSpeedHoldController`. Begin with an opaque UUID, renew every 750 ms, and end only after the last exact mouse releases. The VoiceInk YouTube Bridge chooses the target using its existing PiP/active/audible/recency policy, stores that video's actual prior playback rate, and maintains a 2.5-second content-script lease.

**Guard:** Cancel on mode exit, frontmost Chrome auto-mode retarget, lock, sleep, and app teardown. Serialize browser begin/renew/end operations so a quick release cannot overtake target selection. Restore the saved rate on explicit end, lease expiry, content-script cleanup, or supersession; never assume the prior rate was 1× and never focus Chrome or change play state.

**Live boundary:** Signed Agentic Mouse v1.0.48 (54), the signed menu helper, native host, and reloaded personal-Chrome extension completed the full begin/renew/end transport. With no playing YouTube target, the extension returned `no-playing-youtube-video` and the release completed without changing a tab. This proves the installed bridge and fail-closed selector; a physical hold on a playing video is still required to accept the visible 2× transition and exact-rate restoration.

## 2026-08-16 — Keep global intelligence on demand independent of the frontmost app

**Trigger:** Ethan assigned the spare top-level physical cell 6 to Codex's Option-Space intelligence-on-demand window on both mice.

**Fix:** Replace the silent app wildcard and its VS Code-only top-level override with one exact-device, non-repeating Option-Space action on canonical cell 6 (Corsair printed 6 / Razer printed 4). Keep Stage + Next on cell 6 only inside the explicitly entered VS Code child mode, where cell 9 remains exact Undo.

**Guard:** A global shortcut must not depend on the frontmost app or inherit a stale app-specific exclusion. Generate the same action for both exact mice, keep it behind the unlocked-session gate, render its fixed title in the Default legend, and physically verify it from both a Codex and non-Codex foreground app.

## 2026-08-16 — Give OpenAI Electron accelerators a real key hold (superseded)

**Status:** Superseded by the supported System Events route and the later Dvorak physical-key correction. The zero-duration HID diagnosis no longer describes the current implementation.

**Trigger:** Codex mode physical cell 6 reported that it sent the correct built-in Command-Option-S shortcut, but Codex did not open the current task in a side chat.

**Cause:** The system shortcut poster emitted its complete synthetic key lifecycle back-to-back. OpenAI Electron surfaces can accept Quartz event creation while ignoring a zero-duration key press; VoiceInk had already proven the same boundary for the Codex composer.

**Fix:** Keep Codex frontmost and send the exact built-in Command-Option-S binding as one HID S-down/S-up pair carrying Command+Option flags, with a 30 ms hold. Keeping modifiers on the bounded key pair avoids global Command or Option state that could become stuck if the app exits. Call the action `Open side chat`, matching Codex's own command title.

**Guard:** Treat successful CGEvent creation as delivery only. Pin the key code, flags, down/up order, and hold interval in tests, then require physical Codex acceptance before calling the command successful.

## 2026-08-16 — Remove a combined New Chat + Pin action when the new chat is not yet pinnable

**Trigger:** Ethan recognized that a brand-new empty Codex chat cannot be pinned before its first message is sent, so a button that immediately ran New Chat and then Pin was not useful.

**Fix:** Remove `New chat + pin` from the shared Codex action domain, executor, HUD, and tests. Do not move it to Default mode. Restore physical cell 6 (Corsair printed 6 / mirrored Razer printed 4) to Codex's built-in Command-Option-S `Open side chat` action for the current task.

**Guard:** Treat a workflow's real application state as part of its semantics. Do not combine two individually valid shortcuts when the first action creates an object that cannot yet accept the second action; remove rejected combinations completely instead of leaving dead routes or moving them to another page.

## 2026-08-16 — Recover Razer idle white after USB reconnect, not only after app launch

**Trigger:** The Naga's buttons worked after a daytime USB reconnect, but its LEDs remained on firmware Spectrum/rainbow while Agentic Mouse build 48 was still running.

**Symptom:** Unified logging recorded `exact Razer Naga 1532:008d was not found` when the device was absent. The mouse later re-enumerated and Karabiner input recovered independently, but no later Razer lighting write occurred because the app retried the vendor controller only at launch and wake.

**Fix:** Add a two-second read-only exact-VID/PID presence monitor. Stable connected polls never repaint. On removal, drop the stale USB handle without attempting Spectrum on an absent device and tear down the Razer's ephemeral mode state. On reappearance, retry the accepted `NOSTORE` idle-white frame until the device acknowledges it, then remain quiet until the next transition. Synchronize the same monitor around sleep/wake so true sleep still releases to Spectrum.

**Guard:** Treat input enumeration and vendor-lighting ownership as separate lifecycles. A working Karabiner map does not prove the lighting handle recovered. Pin disconnect-once, retry-until-acknowledged, stable-no-write, sleep synchronization, and no-Spectrum-on-physical-loss behavior in hardware-free tests; require a signed installed reconnect test before calling the physical recovery accepted.

## 2026-08-16 — Mount a new Codex chat before pinning it

**Superseded later the same day:** Ethan rejected this combined workflow because an empty new chat is not yet pin-eligible. The live map restores Codex cell 6 to Open in Side Chat; retain the notes below only as historical evidence of the rejected experiment.

- Codex physical cell 6 is now one shared `New chat + pin` action (Corsair
  printed 6 / Razer printed 4), replacing Open in Side Chat on that cell.
- Command-N is a frontmost Electron accelerator. Send it through the system
  event lifecycle, wait briefly for the new task to mount, then deliver
  Codex's existing Command-Option-P Pin/Unpin shortcut to the Codex PID.
- Capture Codex's persisted pin set before starting and verify that exactly one
  task was added after the delayed pin. A successful shortcut post alone is
  never confirmation, and a lock between the two phases must suppress pinning.

## 2026-08-16 — Keep app-specific wheel chords inside the shared mode coordinator

- The generated active-mode rule already forwards press and release for every
  canonical cell. A Chrome held-wheel chord therefore does not need another
  Karabiner action or a device-specific mapping.
- Arm the existing `ScrollWheelChordMonitor` from the source-specific
  `ModePickerCoordinator` only while Chrome mode is active, then send Chrome's
  documented Command-Option-Left/Right shortcuts through the generic PID
  dispatcher without activating Chrome.
- Resolve the control through the shared physical-cell crosswalk and the same
  `AppSpecificTarget.definition` used by automatic and manual Chrome journeys.
  Clear it on every ordinary release and lifecycle teardown, and never let an
  app-specific chord change unarmed scrolling.

## 2026-08-16 — Keep clipboard utilities adjacent and enter Keypad from Keys

- Ethan removed the low-frequency Quit App control. Remove its semantic route,
  executor path, generated output, and documentation rather than leaving a
  hidden shortcut behind.
- Utility physical cells 3 and 6 are the adjacent Copy/Paste pair. Emit one
  non-repeating Command-C or Command-V cycle from the unlocked exact-device
  Karabiner layer so the action does not depend on Agentic Mouse Accessibility.
- The optional device-local Keychain password moves to Utility cell 7. It
  remains a separate secure direct-text path and never enters the clipboard,
  generated configuration, or logs.
- Keypad is a Keys child on physical cell 6. Its preflight must allow entry
  while the source coordinator is still on `.keys`, then transition both the
  app navigation path and generated page variable to Keypad before forwarding
  the exact-device press/release stream.

## 2026-08-16 — Press Codex's real Voice button instead of trusting shortcut delivery

- The running desktop app is `/Applications/ChatGPT.app` even though its bundle
  identifier remains `com.openai.codex`; inspect the running bundle rather than
  a stale side-by-side `/Applications/Codex.app` installation.
- Codex 26.810.41047 still registers Control-Shift-V for
  `composer.startVoiceMode`, but Ethan repeatedly confirmed that the synthesized
  shortcut did nothing. A created CGEvent is delivery evidence, not command
  execution.
- The focused live Codex window exposes exactly one enabled pressable
  `AXButton` labelled `Start new voice chat`. Use that exact visible control for
  Voice Mode and after New Chat mounts for New Voice Chat. Reject broad labels,
  multiple candidates, background Codex, and locked sessions.
- Codex also registers Command-Option-S for `openSideChat`. It opens the current
  task as a side task, not a queued message, so it may occupy Codex physical
  cell 6 without reviving the rejected Recent Chats control.

## 2026-08-16 — De-duplicate Codex AX traversal before relaxing Steer matching

**Status:** Steer dispatch is superseded by the 17 August built-in
Command-Return route. The de-duplicated traversal and exact row cluster remain
current for Edit Queued Message.

- Chromium can expose the same Accessibility element through several wrapper
  paths. Appending those aliases repeatedly consumed the 10,000-element safety
  budget before a deeper queued-message row could be reached.
- Traverse each `AXUIElement` once using `CFEqual` identity. Keep the exact
  three-control queued-row cluster as the anchor for Edit's actions menu.
- Log only candidate counts, roles, exact-label status, frames, and selection
  reason. `AXPress` proves delivery, not that Codex processed the result, so
  keep the user feedback explicitly unconfirmed.

## 2026-08-16 — Remove broken Codex controls instead of preserving their slots

**Status:** Superseded on 2026-08-19 only for app-child physical cell 2: every app-specific child now reserves cells 2 and 10 as Exit, and Codex New Chat moved to cell 5. The rule to remove broken controls rather than advertise them remains current.

- Ethan physically rejected the Codex Recent Chats control because it did not
  work reliably. Remove the action and its executor path rather than leaving a
  card that advertises a broken shortcut.
- The accepted shared Codex placement is New Chat on physical cell 2 and
  Pin/Unpin on physical cell 3 (Corsair printed 3 / Razer printed 1). Physical
  cell 6 is honestly Spare in Codex mode. Apply this canonical placement to
  both mice and to both automatic and manually selected Codex journeys.

## 2026-08-16 — Reserve full card saturation for modes, not every action

- Full-strength action-family fills made every button inside Utility, Keys,
  Keypad, and app-specific pages compete with the mode itself. The intended
  hierarchy is a strongly saturated mode identity with quieter controls inside
  it.
- Keep the current mode accent full strength on the panel perimeter, every
  ordinary card border, mouse lighting, and the legend footer. Render ordinary
  action-family fills as darkened but fully opaque RGB surfaces so their groups
  remain recognizable without looking like twelve separate modes.
- A card that opens another mode or submenu is the deliberate exception: use
  the destination mode's exact saturated accent for both its fill and thicker
  border. Encode this through `destinationModeAccent` in the shared card-colour
  model so Default and nested mode navigation inherit the same rule.

## 2026-08-16 — Count accepted wheel detents in the live HUD trace

- Ethan physically confirmed that top-level Spaces switching now works and asked for the existing footer trace to expose how many ratchets Agentic Mouse accepted during the current hold.
- Count at the wheel-routing boundary, reset on every source press/release, and include the cumulative value in every scheduled Space diagnostic. This makes a two-event burst visibly read `2 RATCHETS` without changing direction, throttling, or action semantics.

## 2026-08-15 — Deliver Voice Mode through Codex's app accelerator

**Status:** Superseded by the exact Codex-owned Accessibility button route above.

- Codex 26.810.41047 registers `composer.startVoiceMode` as a `shortcutScope: app` Electron accelerator on Control-Shift-V. A successful `CGEvent.postToPid` does not prove that accelerator ran; the app can receive renderer key events while ignoring the app command.
- Require Codex frontmost and post one real bounded system modifier lifecycle for Voice Mode. New Voice Chat must use the same foreground accelerator path for Command-N, wait for the new composer, then use it again for Control-Shift-V.
- Fail closed if Codex is no longer frontmost before either system shortcut, and report the delayed Voice Mode failure instead of leaving a plain new chat looking successful.

- Codex's `realtimeVoice.toggleMicrophoneMute` command applies to an active Voice Mode session, not ordinary dictation or the idle composer. Name the Agentic Mouse card `Mute / unmute voice mic` so a no-op outside Voice Mode is not presented as a generic microphone failure.
- Codex 26.810.41047 still registers `composer.startVoiceMode` with its built-in Control-Shift-V binding. Agentic Mouse had regressed to custom Hyper-F17 despite its earlier native-shortcut rule, breaking both Voice Mode and New Voice Chat together. Deliver the built-in shortcut directly and keep custom keybindings only for commands with no accepted native route.
- Codex's `previousRecentThread` Control-Shift-Tab command is an Electron app-level accelerator. A `CGEvent.postToPid` key pair can report successful creation and delivery while Electron ignores it because it was not triggered through the app accelerator. For this command only, require Codex to be frontmost and emit one complete system Control-down, Shift-down, Tab-down/up, Shift-up, Control-up sequence. Fail closed when Codex is not frontmost so the global chord cannot reach another app.

## 2026-08-15 — Anchor Codex queued controls by their visible row, not omitted wrappers

- Codex 26.810.41047 renders each queued item with exact `Steer`,
  `Delete queued message`, and `Queued message actions` controls, but Chromium
  can flatten the React wrapper groups out of the macOS Accessibility tree. A
  small-ancestor requirement can therefore reject a genuine queued row.
- Require the three exact enabled `AXButton` controls in the same window, on
  one visible line, and in their real left-to-right order. Reject clipped
  offscreen controls, different rows, broad substring labels, and unrelated
  Steer buttons. Edit may open only from that validated row's Actions control.
- **Superseded placement:** this repair originally kept ordinary Enter on
  shared physical cell 7 and put Steer Queued Message on shared physical cell
  9. Ethan later moved frequent Steer to shared cell 1 (Corsair 1 / Razer 3)
  and Voice Mic to shared cell 9 (Corsair 9 / Razer 7); the current top entry
  is authoritative. Neither placement change alters the executors.

## 2026-08-15 — Reproduce the configured Space shortcut, including its modifier lifecycle

- Horizontal hold-plus-wheel proved that exact-device arming, VirtualHID wheel
  input, Quartz capture, direction conversion, and event consumption all worked
  in the installed app. The remaining Spaces-only failure belonged to the
  keyboard output boundary, not to Karabiner or the wheel state machine.
- This Mac's `com.apple.symbolichotkeys` entries 79 and 81 store Space Left and
  Space Right as Control-Fn-Left and Control-Fn-Right (`0x840000`), not plain
  Control-Arrow. A synthetic Arrow down/up carrying only `.maskControl` does not
  reproduce that configured shortcut reliably.
- Emit one bounded Control-down, Arrow-down/up with Control plus
  `.maskSecondaryFn`, and Control-up sequence from one `CGEventSource`. Create
  the complete sequence before posting any event so allocation failure cannot
  strand Control in the down state. Dispatch it after the consuming event-tap
  callback returns instead of posting synchronously inside that callback.
- Keep diagnosis visible but observational: rate-limit the source-specific HUD
  footer, show raw line/point/fixed deltas and phase fields, distinguish routing
  from posting, and report `activeSpaceDidChangeNotification` latency without
  claiming that notification proves causation. Add an action cooldown only if
  a physical trace proves multiple accepted events per ratchet.

## 2026-08-15 — Classify virtual ratchets by phase, not `isContinuous`

- Karabiner VirtualHID may expose an ordinary mouse-wheel detent as a Quartz
  event with `isContinuous == true`, no scroll or momentum phase, and direction
  only in the point or fixed-point delta. Rejecting every continuous event or
  reading only the line delta silently arms a held-button chord but never sends
  its semantic action.
- Treat a phase-free nonzero event as one ratcheted detent even when Quartz
  marks it continuous. Resolve its sign from line delta first, then point and
  fixed-point fallbacks. Reject only phase-bearing gesture or momentum events,
  so trackpad and smooth scrolling continue to pass through.
- Keep the output bounded. This entry's original one-event/one-action Spaces
  policy is superseded by the 2026-08-18 one-action-per-hold rule: first sign
  posts one configured Control-Fn-Left/Right chord, then later events are
  consumed until release. Karabiner still owns only the exact-device lifecycle
  that identifies which mouse armed physical cell 1.
- Automated coverage proves phase-free VirtualHID acceptance, phased gesture
  rejection, delta fallbacks, lifecycle cleanup, source-command validation,
  and one-event/one-action semantics. Exact detent count still requires a
  physical sweep because Quartz may report hardware events differently.

## 2026-08-15 — Keep repository-aware stage undo inside Better Git

- Agentic Mouse and Karabiner can transport F16, but they cannot safely infer
  which Git-index change should be reversed. Restrict them to the neutral key
  transport and let Better Git own repository state.
- Better Git v1.2.53 observes exact before/after index trees while `HEAD` stays
  unchanged. A stage from Better Git, VS Code's keyboard or Source Control UI,
  another mouse action, or terminal `git add` therefore becomes the same latest
  undo target. F16 refuses after an unexpected index or `HEAD` change and never
  mutates the working tree.
- Do not narrow the mouse wording back to “undo the last Stage + Next.” The
  physical gesture is stable; its installed Better Git consumer provides the
  cross-route semantics.
- The exact Marketplace-verified Better Git v1.2.53 VSIX is installed in normal
  VS Code and the CLI reads it back as 1.2.53. The currently running extension
  host predates that install, so physical acceptance must wait for Ethan's next
  normal VS Code reload or restart; do not restart his editor merely to prove
  this mouse feature.

## 2026-08-15 — Split a crowded app-mode gesture without changing its top-level shortcut

- A compact top-level wildcard can reasonably keep Stage + Next on one press
  and exact Undo on a rapid double, but the larger VS Code child has spare
  cells and should not impose that timing cost. Ethan assigned immediate Stage
  + Next to physical cell 6 and immediate Undo Stage to physical cell 9 inside
  VS Code mode only.
- Keep the two surfaces explicit in one `VSCodeModeAction` source: the child
  action title is `Stage + Next`, while its `topLevelTitle` remains
  `Stage + Next / Undo`. This prevents the Default legend from lying about the
  still-combined top-level classifier when the child UI is split.
- Automatic frontmost-app and manual Choose App journeys must continue resolving
  the same `VSCodeMode.definition`; a change to one VS Code child must appear in
  both without touching live Karabiner or the ordinary top-level mapping.

## 2026-08-15 — Emit the exact native shortcut for the floating screenshot thumbnail

- An explicit `screencapture -i -s <path>` child can save a selected area, but
  it bypasses the standard Screenshot UI path that produces macOS's sound and
  bottom-right floating thumbnail. Saving correctly therefore does not prove
  parity with Shift-Command-4.
- Emit one exact Shift-Command-4 key-down/key-up cycle through Core Graphics and
  let macOS own its configured destination and thumbnail behavior. The later
  build-154 learning supersedes this historical AppKit-monitor detail: track the
  bounded interaction with a listen-only Core Graphics event tap because the
  native overlay can consume successful selection events before AppKit sees them.
- This path does not read screen pixels itself and therefore does not require
  Agentic Mouse to request Screen & System Audio Recording. It must not quit,
  restart, or toggle VoiceInk; the same VoiceInk++ process remained alive while
  this regression was investigated.

## 2026-08-15 — Preflight native screenshot permission before showing the crosshair

**Status:** Superseded by the exact Shift-Command-4 implementation above. This
remains evidence for the retired explicit `screencapture` child only.

- A selected-area `screencapture` child inherits Agentic Mouse's screen-capture
  privacy responsibility. Without a matching Screen & System Audio Recording
  grant, the native crosshair can still appear and accept a rectangle, then
  fail with `could not create image from rect` and create no file. This is not
  a destination-folder failure.
- Declare `NSScreenCaptureUsageDescription`, preflight with
  `CGPreflightScreenCaptureAccess`, and use Apple's
  `CGRequestScreenCaptureAccess` only when the grant is absent. Do not start the
  child process until permission is available; keep second-press cancellation
  independent of a later permission check.
- Continue passing the explicit collision-safe file inside the configured
  macOS Screenshot directory, and keep file existence plus nonzero size as the
  only saved-success proof.

## 2026-08-15 — Keep mode moves complete and preserve exact failure feedback

- A mode-card move is not complete when only the Swift legend changes. Update
  the canonical cell, native Karabiner output, generated runtime, focused tests,
  durable map, and live installation together. Keys now enters from top-level
  physical cell 9, uses cell 12 for Enter, leaves cell 2 spare, and moves the
  optional Keychain password to Utility cell 6.
- This Mac's enabled Mission Control symbolic shortcut includes both Control
  and the secondary Fn modifier on Up Arrow. A synthetic Control-Up without Fn
  can be ignored even though the visible keyboard key is labelled Mission
  Control; reproduce the exact enabled symbolic-hotkey modifiers.
- Do not let a coordinator replace a precise executor failure with a generic
  `could not be performed` banner. Utility actions return a structured outcome
  carrying the specific safe message, so missing Accessibility, lock state, or
  missing Keychain setup stays visible.
- Codex exposes queued-message Steer as an exact Accessibility button, but Edit
  is a menu item that is absent until the row's `Queued message actions` button
  opens its popover. Never require Steer and Edit to coexist in the tree. Anchor
  the row with its simultaneously exposed `Delete queued message` and `Queued
  message actions` buttons, reject broad ancestors, then either press Steer or
  open that exact menu and press `Edit message`. Describe either dispatch as
  unverified unless Codex exposes a real state change.

## 2026-08-15 — Keep top-level wheel chords independent of mode state

- A Spaces chord exposed only through Utility could appear armed while its wheel
  steps were rejected by Utility page, lease, or coordinator state. Top-level
  physical cell 1 now owns a dedicated exact-device press/release route, so one
  ratchet always invokes one bounded Space step without entering a mode.
- Utility keeps only its Brightness and Zoom wheel families. Physical cell 3 is
  a direct Quit App action that targets the actual frontmost external app with
  one bounded Command-Q shortcut; it must never fall back to the current app or
  quit Agentic Mouse itself.
- The final top-level placement is Keys on physical cell 9 and the fail-closed
  app wildcard on physical cell 6. Preserve that placement across source,
  generated rules, legends, tests, documentation, and live installation.

## 2026-08-15 — Move Codex cards by canonical cell, not by shortcut

- **Superseded placement:** Codex New Chat belonged to physical cell 3 and
  Pin/Unpin to physical cell 6 at this stage. The 2026-08-16 entry above moves
  them to cells 2 and 3 and removes Recent Chats.
- At this stage, New Chat was on physical cell 3 and Pin/Unpin on physical cell 6,
  Enter to physical cell 7, and Steer Queued Message to physical cell 9. The
  exact crosswalk is Corsair 3 / Razer 1, Corsair 6 / Razer 4, Corsair 7 /
  Razer 9, and Corsair 9 / Razer 7 respectively.
- A card relocation changes only `CodexModeAction.cell`, the shared HUD map,
  tests, and documentation. Preserve the existing Codex shortcut definitions
  and one `AppSpecificTarget.definition` source for both automatic and manual
  app-specific journeys.

## 2026-08-15 — Horizontal Scroll now belongs to physical cell 4

- Ethan moved the ordinary `Horizontal Scroll + Wheel` chord from canonical
  physical cell 1 to cell 4. Cell 4 is Corsair printed 4 / Razer printed 6;
  freed cell 1 is Corsair printed 1 / Razer printed 3.
- Preserve the accepted wheel polarity and source-specific press/release
  lifecycle. Change only the chord's physical owner across the semantic map,
  exact-device bindings, generated rules, legend, tests, and durable mouse
  reference; do not reinterpret it as a one-shot horizontal-scroll action.

## 2026-08-15 — Keep the outer Liquid Glass clear and unmasked

- On macOS 26, `NSGlassEffectView.Style.clear` with a nil tint is AppKit's
  strongest legitimate transparent glass substrate. A panel-colour gradient
  above it masks the environmental lensing, so keep the outer substrate clear
  and carry mode identity through the saturated cards and outer accent stroke.
- The HUD is deliberately a non-activating, click-through reference surface.
  AppKit's `NSGlassEffectView` has no interactive switch, and SwiftUI's
  interactive glass response would receive no pointer input in this window.
  Preserve native environmental refraction; do not fake press deformation with
  a custom shader or make the HUD steal input merely to animate the glass.

## 2026-08-15 — Keep active mode identity physically and visually strong

- Utility is the strong electric-purple mode and Keys is the strong saturated-
  orange mode. Keep those identities stable across the HUD, Default entry
  cards, Corsair zones, and Razer custom frames; do not swap them when tuning
  intensity.
- The Razer idle-white calibration and active-mode intensity are different
  concerns. Preserve the corrected idle output `(124,129,130)`, but send active
  mode colours at full scale. The Scimitar already receives full RGB mode
  frames through iCUE.
- A faint accent edge over a dark panel does not make the current mode obvious.
  Keep native Liquid Glass as the outer substrate and opaque semantic cards on
  top. The later clear-glass finding above supersedes this iteration's outer
  mode-colour tint; do not weaken action fills or replace them with nested
  glass.

## 2026-08-15 — Use Apple's bounded shortcuts for workspace overview actions

**Status:** The supported Fn-F11 and Control-Fn-Up event lifecycles remain current. The separate direct cell-4/cell-5 placement is superseded by the 2026-08-17 shared cell-4 wheel chord above.

- The outward trackpad gesture is macOS Show Desktop. Apple documents Fn-F11
  (and Command-Mission Control) for it, while Control-Up Arrow enters Mission
  Control. This Mac's enabled symbolic-hotkey records match Fn-F11 and
  Control-Fn-Up exactly.
- Keep these actions in Agentic Mouse's existing Accessibility-trusted bounded
  keyboard-event boundary: the Utility cell-4 wheel chord sends Fn-F11 for
  Show Desktop or Control-Fn-Up for Mission Control. Do not use shell commands, Dock UI
  automation, private CoreGraphics services, or persistent system-setting
  changes for either action.
- Both actions are one shared system-overview family in the HUD. The shared
  canonical cell projects to Corsair 4 / Razer 6; cell 5 is Spare on both maps.
- Route the system-overview pair through the held-wheel boundary and keep both
  actions out of `ModeUtilityAction.directAction(for:)`. The direct Utility
  executor still owns their bounded keyboard lifecycles after direction resolves.

## 2026-08-15 — Let physical acceptance set wheel polarity and keep Liquid Glass outside the cards

- Quartz's positive/negative wheel convention is an implementation detail, not
  the desired physical interaction. Ethan verified the held-wheel capture and
  explicitly rejected its first polarity. Preserve raw event classification,
  but map wheel up to Horizontal Right / Brightness Down / Zoom Out / Space
  Right and wheel down to Horizontal Left / Brightness Up / Zoom In / Space
  Left on both mice.
- Default Enter and Legend Toggle are real actions, not Spares. Resolve Enter
  to the shared green Enter family and give Legend Toggle its own cyan family
  accent so both read as intentional controls on the neutral Default page.
- macOS 26 provides the real AppKit `NSGlassEffectView`. Use one non-interactive
  native glass surface for the outer HUD panel and keep every semantic card as
  an ordinary coloured SwiftUI fill above it. Nested glass suppresses the
  action hierarchy. Older macOS releases use `NSVisualEffectView` as the
  compatibility background.

## 2026-08-15 — Split exact-device wheel chords across Karabiner and Quartz

- Karabiner basic manipulators cannot treat wheel movement as an input. Its
  supported wheel facilities generate, swap, flip, or discard wheel output;
  they do not convert a held mouse button plus incoming wheel detents into
  brightness, zoom, Spaces, or another semantic action.
- Use exact-device Karabiner press/release commands to arm one canonical
  physical-cell control, then let Agentic Mouse's Accessibility-trusted
  `CGEvent` tap consume only non-continuous vertical wheel events while exactly
  one chord is armed. This entry's original one-event/one-step policy is
  superseded for Spaces by the newer one-action-per-hold latch; the other wheel
  families remain one step per accepted event regardless of delta.
- Quartz wheel events have no source-device identity. Attribute the event to
  the one held exact-device chord, pass continuous trackpad events through, and
  consume simultaneous Corsair/Razer chords without guessing. Clear state on
  mode navigation, exit, lock, sleep, device loss, lease failure, shutdown, and
  event-tap restart.
- The accepted compact Utility layout is cell 1 Brightness + Wheel, cell 2 Zoom
  + Wheel, and cell 3 Spaces + Wheel; cells 4/5/6 were freed for new actions.
  The newer system-overview entry assigns cells 4/5 while cell 6 stays spare.
  Its initial wheel polarity is superseded by the physical correction in the
  newer entry above. Top-level cell 1 owns Horizontal Scroll + Wheel, freeing
  top-level cell 4.
- This supersedes the older paired Utility geometry, direct Karabiner Utility
  `selectNative` outputs, and the two-button top-level horizontal pair recorded
  later in this historical file. Keys-mode native Karabiner output remains the
  correct architecture because those inputs are ordinary keys, not wheel
  events.

## 2026-08-15 — Reuse Codex's built-in recent-task traversal

- **Superseded:** Ethan physically rejected this control on 2026-08-16 because
  it did not work reliably. Recent Chats is no longer a Codex-mode action.
- **Historical implementation only:** Codex Desktop exposed
  `previousRecentThread` as Control-Shift-Tab, but the resulting Recent Chats
  card was unreliable in physical use. Do not restore that route, infer recency
  from session metadata, or reserve a Codex-mode card for it.

## 2026-08-15 — AXPress is delivery evidence, not a confirmed Codex result

- Codex 26.810.41047's queued-message row renders visible `Steer` text inside
  an `AXButton` whose exact accessibility label/help is `Submit without
  interrupting the model`. Rejecting that phrase inverted the matcher and made
  the real queued-row control undiscoverable.
- Match only an `AXButton` whose normalized title, description, or help equals
  either `Steer` or `Submit without interrupting the model`; never use a broad
  substring match. Even then, an accepted `AXPress` proves only delivery;
  report the result as unconfirmed until Agentic Mouse can observe an
  authoritative queue-state transition.
- Never use a green confirmation or the word `confirmed` merely because a destination UI element accepted an Accessibility action. Confirmation requires a separate state readback tied to the requested outcome.

## 2026-08-15 — Keep Default legend and Utility on separate one-press cells

- The final Default-layer contract is direct and unambiguous: canonical physical cell 10 (Corsair printed 10 / Razer printed 12) toggles that source mouse's persistent Default legend with one press, while canonical physical cell 12 (Corsair printed 12 / Razer printed 10) opens Utility immediately.
- Cell 10 retains its contextual active-mode meaning as universal Exit. One physical control can therefore be `Legend toggle` outside modes and `Exit` inside a mode without a click-count classifier.
- Remove the obsolete cell-12 single/double classifier end to end. Keeping it in the generator, docs, or durable instructions after changing only the HUD/source creates exactly the regression Ethan hit: the visible map promises one gesture while live Karabiner still routes another.

## 2026-08-15 — A requested swap means exchange the existing canonical cells

- `New task should switch with Mute / unmute mic` means exchange the two existing Codex card positions, not merely restate them: Mute / unmute mic moves to canonical cell 1 and New task moves to canonical cell 8 on both mice.
- Resolve printed mouse labels through the shared physical-cell crosswalk, but preserve the action identities and their Codex shortcut implementations. Pin both canonical positions in the shared Codex-mode test.

## 2026-08-14 — Reuse the complete Better Git gesture inside VS Code mode

**Status:** Partly superseded on 2026-08-15. Cells 5 and 8 still reuse their
navigation double gestures, while child cells 6 and 9 now split Stage + Next
and exact Undo into immediate controls. The top-level wildcard remains combined.

- The VS Code child already placed Previous Change, Next Change, and Stage + Next on the same physical cells as the ordinary VS Code layer, but its app-side dispatcher emitted only the single-press F17/F13/F18 actions. That was visual parity, not behavioral parity.
- Keep one `VSCodeModeAction` source for the page cell, title, colour, single command, and double command. Physical cell 5 is F17 Previous / F19 Stage + Previous, cell 8 is F13 Next / F18 Stage + Next, and cell 9 is F18 Stage + Next / F16 exact Undo, all with the same bounded 300 ms classifier.
- Instantiate the classifier per exact mouse so independent Corsair and Razer mode journeys never merge clicks. Automatic frontmost-app mode and manual Choose App already share `AppSpecificTarget.definition`; they must also share this same command path.
- Cancel, rather than commit, a pending app-mode click on every mode teardown. Exit can mean lock, sleep, device loss, or lease failure, and those fail-closed boundaries must never release a delayed Better Git command.

## 2026-08-14 — Distinguish composer inversion from queued-message Steer

**Status:** Superseded by the 17 August built-in Command-Return Steer route.

- Codex 26.707.72221 still documents Command-Shift-Return as the one-message inverse of the configured follow-up behavior, but that shortcut submits text still present in the composer. It does nothing when the intended text is already represented by a queued-message row.
- For the Codex-mode `Steer queued message` action, search the background Codex Accessibility tree breadth-first for its real `Steer` button, require an advertised `AXPress` action, continue after failed or unpressable matches, and fail visibly when no queued Steer action exists. A successful key post is not evidence that a queued item moved.
- Keep the shared positions canonical: Steer is physical cell 7 (Corsair 7 / Razer 9), and Start New Voice Chat is physical cell 5 on both mice.

## 2026-08-14 — Move Codex cards by shared physical cell

**Status:** Superseded by the corrected 15 August swap above.

- A Codex-mode request naming Razer printed 7 resolves to canonical physical cell 9, so Pin/Unpin appears on both Razer 7 and Corsair 9. Do not create a Razer-only Codex action from the printed label.
- The attempted swap was recorded backwards here: New Task remained on cell 1 and Mute/Unmute remained on cell 8. The corrected mapping exchanges them as documented above.
- Pin the canonical cells and both printed Pin labels in the shared Codex-mode test so automatic frontmost-app and manual Choose App journeys keep one definition.

## 2026-08-14 — Verify the printed destination before moving a canonical cell

- Razer printed 7 is directly above printed 8 Back, and it maps to canonical physical cell 9. The shared app wildcard was already on canonical cell 9, so the requested reachable grouping requires no semantic swap: Corsair printed 9 / Razer printed 7 remain the wildcard, while Corsair printed 7 / Razer printed 9 remain Enter.
- A Razer printed label and a canonical physical-cell number are not interchangeable. Resolve the destination through `razerPrintedToPhysical` and inspect the source-specific HUD geometry before changing bindings.
- If a future relocation is real, move the VS Code F18/F16 Stage + Next / exact-undo classifier, fail-closed base sink, Default legend card, app-specific action definition, docs, and tests together. Never infer a canonical swap solely from the printed number.

## 2026-08-14 — Keep the frequent Keys entry on cell 6 and the rarer app journey on cell 2

**Status:** The cell-12 single/double classifier described below is superseded by the 15 August direct Legend/Utility rule above.

- The shared Default layer now uses canonical physical cell 2 (Corsair 2 / Razer 2) for the current frontmost app's mode, and canonical cell 6 (Corsair 6 / Razer 4) for Keys. This is one cross-mouse semantic swap, not a Razer-only exception.
- Preserve the established controls around that swap: cell 11 remains hold-open Switch App, and cell 12 remains the bounded Utility-single / independent Default-legend-double classifier. Universal active-mode Exit remains cell 10.
- Carry any future top-level relocation through the `PhysicalCell` aliases, ordinary map, exact-device bindings, action payloads, generated runtime, source-specific HUD, docs, tests, backup/install diff, and physical acceptance together. Never patch only the displayed label or only one mouse.

## 2026-08-14 — Mirror horizontal intent for the left-handed Razer, not the Corsair

- Canonical physical cells are shared transport identities, but a left-handed mouse can need the opposite semantic direction at the same gesture position. This is an explicit handedness exception, not permission for arbitrary per-device maps.
- Keep Corsair horizontal scroll as printed 1 Left / 4 Right. Project the Razer pair as printed 6 Left / 3 Right, and apply the same source-aware reversal to horizontal Keys arrows and Utility Space navigation.
- Pin the source-level HUD/action projection and generated exact-device outputs for all three families. Do not renumber cells, change neutral transports, or mirror unrelated actions.

## 2026-08-14 — Keep automatic and manually chosen app modes on one definition

- Frontmost detection and Choose App are two targeting policies, not two sets of controls. The automatic journey follows the current app, while the manual journey locks the selected target without activating it.
- Resolve both through `AppSpecificTarget.definition`, so Codex, Chrome, VS Code, and future configured apps expose the same title, accent, legend cards, actions, and Spares whichever journey opened them.
- Pin every configured target in one cross-journey regression test. Do not copy an app's card array into either coordinator path or let one path grow a private override.

## 2026-08-14 — Give top-level mode entries their destination's full-strength colour

- A destination-coloured outline around a 24%-opacity Default card still reads as a pale hint, so Keys, the current app mode, and Utility do not visually advertise the strong mode colour that appears after entry.
- On the neutral Default page, use `destinationModeAccent` for both the fully opaque fill and stronger border of every mode-navigation card. Keep ordinary Default actions on the existing neutral/translucent treatment, and keep active-mode pages on their action-family fills inside destination-coloured borders.
- Encode the distinction in `ModeHUDCardColors`, not in SwiftUI title checks or per-device cell checks, so future top-level mode entries inherit the same rule automatically.

## 2026-08-14 — Keep every mode-card label white

- Luminance-adaptive black text made bright Codex action cards look like a separate, unfinished visual system even though the cards shared the same renderer as Utility and Keys.
- Agentic Mouse uses saturated fills as action identity inside a dark HUD, not as conventional light surfaces. Keep both the action title and the smaller printed-button label fully white across every presentation style and fill colour; do not dim the printed label through opacity.
- Pin the invariant in the shared `ModeHUDCardColors` test so future palettes cannot reintroduce black text into Codex or another mode.

## 2026-08-14 — A frontmost-app wildcard card must name the real action

- The exact-device top-level wildcard can be silent for most apps and meaningful for one configured app. A static `App shortcut` label hides information Agentic Mouse already has and falsely suggests an action exists everywhere.
- Resolve the Default legend's physical-cell-9 title from the current `FrontmostAppModeContext`: VS Code shows `Stage + Next / Undo`, while Chrome, Codex, unsupported apps, and missing context show `Spare`. Refresh it through the same focus-change path as the live app-mode card.
- Keep presentation sourced from the same app-specific action definition, and keep the transport independent. The accepted Karabiner classifier remains one bounded F18 single press and F16 rapid double press on both exact-device adapters; Better Git owns the fail-closed exact undo.

## 2026-08-14 — Swap a top-level mode only through the shared canonical cell

**Status:** Superseded later on 14 August 2026 by the restored cell-2 App-specific / cell-6 Keys layout recorded above.

- Ethan swapped the two top-level mode entries: canonical physical cell 2 now opens Keys, while cell 6 opens the live frontmost-app mode. This is one shared semantic change after Corsair/Razer crosswalk normalization, not a device-specific exception.
- Carry a top-level relocation through `PhysicalCell` aliases, the ordinary map, exact-device bindings and action payloads, generated runtime rules, the Default legend, tests, public maps, durable project instructions, and physical acceptance. Utility cell 9 still enters Keys and Utility cell 11 still opens the manual configured-app selector; those downstream journeys did not move.
- Before installing a relocation, preserve the full live Karabiner file and selected-profile rule inventory. Afterward require both mice to prove cell 2 enters Keys, cell 6 enters the correct frontmost-app page, and universal cell 10 exits, while every unrelated rule remains byte-equivalent.

## 2026-08-14 — A shared single/double control needs one bounded classifier

**Status:** Superseded by the 15 August direct cell-10 Legend toggle / cell-12 Utility rule. The VS Code single/double gesture below remains current, but the Default-layer classifier does not.

- Physical cell 12 has two intentional top-level meanings on both mice: one press opens Utility, while a rapid second press toggles only that source mouse's persistent Default legend. Dispatching Utility immediately makes the second press land inside a mode; treating every first press as a legend action makes the common single press unusable.
- Consume the exact-device source event, start one 300 ms source-keyed classifier on the first press, and dispatch Utility only when that window expires without a second press. A qualifying second press cancels the pending Utility action and toggles the independent legend instead. Clear pending state on lock, sleep, reload, or shutdown.
- The same bounded-action pattern drives the VS Code wildcard: physical cell 9 sends F18 Stage + Next after the window, while a rapid double sends F16. Better Git owns the exact fail-closed undo and refuses if the Git index changed after the captured Stage + Next transaction.

## 2026-08-14 — A local install needs a new visible version, not only a new build

- Advancing only `CFBundleVersion` left successive local Agentic Mouse installs visibly named `1.0.0`, with the distinguishing number relegated to parentheses. Ethan needs the primary version itself to identify each installed iteration.
- For every successfully signed local install candidate, increment the patch component of `CFBundleShortVersionString` and the positive-integer `CFBundleVersion` together. Permit an explicit named major/minor version only when it is greater than the recorded marketing version.
- Record both values only after packaging and signature verification succeed. Failed candidates and ad-hoc development builds consume neither value, and the next guarded candidate must be rejected if its marketing version is equal to or below the recorded one.

## 2026-08-14 — A mode card needs an action name, not implementation prose

- Ethan rejected Codex and other mode cards that repeated implementation details such as `Codex custom shortcut`, `Native keyboard key`, shortcut chords, or explanations of a Spare. The HUD is a glanceable mouse legend, not developer documentation.
- Keep every Default and runtime-mode card to exactly two visible text roles: the concise action name and the small printed-button label for the invoking mouse. Put genuine failures and observable action results in the existing banner/footer instead of adding a third text layer.
- Remove the reusable `detail` field from `ModeHUDLegendItem` and `ModeHUDSelection` rather than merely hiding it in SwiftUI. This makes explanatory card subtext impossible to reintroduce accidentally when new modes are added.

## 2026-08-14 — A printed mouse button names a shared physical cell, not a semantic fork

- When Ethan says `Razer 12`, `Corsair 10`, or another printed mouse button, treat the device name as the way to locate the canonical physical cell through `PhysicalCell.crosswalk`. It does not authorize a different action on that mouse merely because Ethan happened to be holding or describing that device.
- The regression was exact: a late Razer-worded request was implemented as a Razer-only ordinary-map exception, splitting Default cells between the two devices. The corrected invariant is shared semantic behavior after crosswalk normalization: physical cell 2 opens the frontmost app mode, cell 3 is Screenshot, cell 6 opens Keys, cell 7 is Enter, cell 8 is Back, cell 9 is the app wildcard, cell 10 is Default Legend toggle outside modes and Exit inside modes, cell 11 is Switch App, and cell 12 opens Utility immediately.
- Require explicit wording and a concrete hardware, handedness, transport, or presentation reason before introducing a device-specific semantic exception. Keep legitimate source differences—printed-number crosswalks, neutral HID transports, independent HUD corners, Razer left-handed grid presentation, DPI transport, and lighting calibration—without letting them split the logical action map.
- Pin the invariant in source and generator tests for both exact-device adapters. Whenever one mouse binding changes, compare the corresponding canonical cell on the other mouse before packaging or installing.

## 2026-08-14 — A login item is not a keepalive policy

- `SMAppService.mainApp` launches Agentic Mouse at login, but it does not restart the process after AppKit terminates it. The app can therefore remain absent for the rest of the session even though the login-item status is enabled.
- A menu-bar-only runtime with no ordinary windows can be marked eligible for Transparent Application Lifecycle automatic termination. The physical failure was exact: AppKit logged `_kLSApplicationWouldBeTerminatedByTALKey=1`, the app died abnormally when the screen locked at 05:22:25, and no crash report was produced.
- Take the permanent `disableAutomaticTermination` opt-out during `applicationDidFinishLaunching`, after AppKit has completed the no-window launch transition. A hardware-free LaunchServices probe compared real menu-bar agents and proved the timing boundary. A second probe then proved that `AXIsProcessTrusted()` can republish `_kLSApplicationWouldBeTerminatedByTALKey=1` five seconds later even when either the documented opt-out counter or an `.automaticTerminationDisabled` activity is already held; that private LaunchServices field is therefore not a counter readback and must not be used as the acceptance oracle. Keep the lock path fail closed by clearing the three-second Karabiner lease and ephemeral modes; locking must suspend commands, not remove the process that will restore them after authentication. Physical lock/unlock remains the decisive end-to-end acceptance.

## 2026-08-14 — Give native selected-area screenshots an explicit file contract

**Status:** Superseded by the exact Shift-Command-4 implementation above. This
remains evidence for why the earlier `-p` and explicit-child variants failed.

- `screencapture -i -p` shows Apple's native interaction but `-p` delegates the target and destination to opaque Screenshot preferences, explicitly ignores any path argument, and provides no proof that a file was created. A user can complete the selection while Agentic Mouse silently records only that the child process ended.
- Keep Apple's native selected-area crosshair with `screencapture -i -s`, resolve the user's configured `com.apple.screencapture` location, expand `~`, verify the directory is writable, and pass one collision-safe PNG path explicitly. Fall back to Desktop only when the configured directory is unavailable.
- Treat process exit as success only when that exact output file exists and is non-empty. Preserve Escape/second-press cancellation as a distinct result and log a real failure instead of redirecting every diagnostic to `/dev/null`.

## 2026-08-14 — Keep app identity inside the established HUD, and version every signed candidate

- Ethan physically rejected the separate app-specific pastel panel treatment. App-specific pages must reuse the accepted bold opaque Utility/Keys panel; express the active app through its saturated accent, destination outline, and card fills rather than a second full-background gradient system.
- A HUD version label is useful only when it identifies the exact running bundle. Read `CFBundleShortVersionString` and `CFBundleVersion` from `Bundle.main` and show both in the compact footer; never hard-code a source version in SwiftUI.
- Advance the positive-integer bundle build only after a signed install candidate completes package and signature verification. Failed candidates and ad-hoc development builds do not consume numbers. Persist the resulting source plist value so later screenshots and bug reports can name one exact build.

## 2026-08-14 — Distinguish Codex command delivery from confirmed Codex state

- A successful `CGEvent.postToPid` proves only that Agentic Mouse delivered a shortcut to the Codex process. It does not prove that Codex accepted the command, changed the intended task, or completed the action. HUD copy must call this `sent`, never `successful` or `confirmed`.
- The installed Codex `0.147.0-alpha.6.5` app-server schema does not expose `isPinned` or an `isPinned` metadata update even though newer public protocol documentation does. Its `thread/list` parser silently accepts and ignores an `isPinned` filter, so a successful response is not pin evidence on this build.
- Codex desktop does persist the actual sidebar set in `~/.codex/.codex-global-state.json` under `pinned-thread-ids`. Read that file only; never mutate it. Capture the set before dispatch, poll after dispatch, and reserve green confirmation for exactly one added ID (`Pinned`) or exactly one removed ID (`Unpinned`). Treat no change, parse failure, more than one changed ID, and rapid repeated toggles as unavailable, ambiguous, or not confirmed.
- Give every other Codex action explicit informational footer feedback (`sent — result not exposed by Codex`) until it has an equally authoritative observable state. This makes future per-action verification additive without turning keyboard delivery into fake success.

## 2026-08-14 — Make the public story cinematic without hijacking scroll

- Agentic Mouse is not best explained as a generic two-device abstraction. Lead with Ethan's concrete idea: `The setup for the agentic future`, show the exact left-hand Razer and right-hand Corsair immediately, then reveal visible modes, security, and the physical desk as the page progresses.
- Build the takeover as a tall document section with one `position: sticky` viewport and scroll-derived CSS transforms. Keep native scrolling, links, keyboard navigation, and the reduced-motion static fallback intact; never trap the wheel or synthesize scroll steps for visual drama.
- Treat remote manufacturer product imagery as attributed reference material, keep the official source URLs visible in the page, and verify every asset still returns the expected image MIME type before publication. Use Ethan's public GitHub portrait only for the intentionally personal setup story; never infer or publish private order details, addresses, serials, or email content.
- Responsive acceptance must include the narrow personal-Chrome window, not only the desktop composition. Oversized display type that looks deliberate on a wide hero can clip a single word on mobile even when `overflow-x` hides the failure.

## 2026-08-14 — Advertise mode destinations with their own stronger outline

- A submenu card is both an action and a navigation preview. Give ordinary actions the current mode's perimeter, but mark every card that opens another mode with a thicker, fully opaque border in the destination mode's own accent. Keep the internal fill tied to the action family so navigation emphasis does not erase function grouping.
- Encode the destination accent in `ModeHUDLegendItem`, not in title matching or view-specific cell checks. Default, Utility, Keys, the manual app selector, and future nested modes can then share one renderer rule without duplicating physical mappings.
- Keep selection stronger than an unselected navigation card. Exit is not a submenu preview and retains the current mode border; the Default map keeps neutral white borders only for ordinary actions.

## 2026-08-14 — Rotate paired Utility controls by canonical physical cell

- **Superseded mapping:** this records the earlier four-button Utility layout.
  The 2026-08-17 held-wheel contract at the top of this file replaces it with
  one cell per two-way family.
- The accepted Utility geometry is a pair of vertical control families, not two horizontal rows: physical cell 1 is Brightness Up, cell 4 is Brightness Down, cell 2 is Zoom In, and cell 5 is Zoom Out. Through the left-handed Razer crosswalk these are printed 3/6 for brightness and 2/5 for zoom; Corsair prints the canonical 1/4 and 2/5 directly.
- Keep this as one shared semantic mapping. Change the `PhysicalCell` aliases, HUD legend, generated exact-device native outputs, public map, and generator tests together; never patch one mouse's printed numbers independently.

## 2026-08-14 — Project Keys by source and bind only real Codex commands

- Canonical physical cells are the transport vocabulary, but a left-handed mouse can need a source-specific presentation meaning. Keep Corsair cells 1/7 as Left/Right and project the Razer cells 1/7 as Right/Left so the physical horizontal gestures mirror correctly; pin both the generated output and the source-specific HUD labels without renumbering either device.
- **Superseded mapping:** Keys no longer owns Copy/Paste. Its current compact
  map keeps cells 1/4/5/7 for arrows, cell 6 for Keypad, cell 8 for Space,
  cell 9 for Next Track, cell 11 for Backspace, and cell 12 for Enter.
  Clipboard now uses Utility cell 3's held wheel control. Keep every generated
  event exact-device, non-repeating, and gated by the unlocked-session lease.
- Inspect the running Codex build's command registry and queued-row renderer before assigning a Codex card. `openSideChat` opens the current task as a side task; the current queued-message row exposes Steer, Delete, Edit, and queue-toggle controls, but no action or configurable command for opening that queued message in a side task. Never bind `openSideChat` as a false substitute; keep the requested action outstanding until Codex exposes a real command or row action. The historical cell-3 Spare and New Chat placements are both superseded by the current cell-2 New Chat / cell-3 Pin-Unpin map.
- Use command truth in visible copy. Codex registers `composer.startVoiceMode`, so the mouse card is `Start voice mode`; do not call it a toggle or imply that the same command stops an active voice session. `Start new voice chat` is a two-step action: create an empty task, wait for its composer to mount, then send that same built-in voice command.
- A CSS mirror used for left-handed device geometry also mirrors descendant text. Keep the Razer shell mirrored, but cancel that transform on the explicitly ordered thumb grid so printed numbers and action labels stay readable; the source-specific `DISPLAY_ORDER` remains the semantic authority.
- GitHub Pages serves static assets with a browser-cache lifetime. Version the public homepage's stylesheet and script URLs whenever the launch bundle changes, then verify the deployed page in the same personal Chrome profile that loaded the prior asset so visual acceptance cannot accidentally pass against stale CSS.

## 2026-08-14 — Keep app wildcards silent and move rare media into Keys

- A top-level app-specific wildcard must fail closed when the frontmost app has no configured meaning. Keep one exact-device base manipulator that consumes the neutral transport under the matching application exclusion, then add only narrow application overrides. Do not let the Corsair keypad or Razer main-row source key leak as text.
- Physical cell 9 is the wildcard on both mice: Corsair printed 9 / Razer printed 7. VS Code alone emits bounded non-repeating F18 Stage + Next on a single press and F16 exact undo on a rapid double; every other app receives no output until its own explicit override exists. Physical cell 7 is ordinary Enter, and physical cell 6 opens Keys directly.
- Rare Next Track moved to Keys physical cell 9, where the generated exact-device route emits one non-repeating `scan_next_track` consumer event and Agentic Mouse updates only the HUD/lighting state. Screenshot copy deliberately reads `Screenshot` while idle and `Cancel screenshot` only while the owned capture is running.

## 2026-08-14 — Give every HUD card an internal horizontal inset

- A flexible four-column card can still let a long two-line action title touch its coloured perimeter when the content stack has only vertical padding. Outer panel padding, inter-card spacing, and `lineLimit(2)` do not create an internal text inset.
- Apply the shared 12-point horizontal content inset before the card's flexible-width frame in both the reusable mode legend and Keypad HUD. This preserves equal outer card widths while keeping titles, source labels, and punctuation previews clear of the border.
- Keep this spacing independent of border and fill styling. A future panel-material experiment must not remove the card inset or the accepted action colours.

## 2026-08-14 — Reject nested Liquid Glass when it suppresses action colours

- A live signed-candidate preview proved that applying native SwiftUI Liquid Glass to both the reusable panel and its twelve card surfaces suppressed the established action-family fills. The result looked like ungrouped white text floating on grey glass, so Ethan rejected it.
- Restore the accepted `.ultraThinMaterial` panel, coloured fills, saturated mode borders, and neutral white Default borders. Never trade the card colour language for glass styling.
- If the outer panel alone is revisited later, prototype it without changing card rendering and inspect a real signed HUD before installation. Do not preview it interactively on Ethan's active Mac; use the Mac mini or a non-interfering render path.

## 2026-08-13 — Keep Utility terse and preserve the classic phone keypad

- Utility mode is a glanceable control surface, not a tutorial. Show the action title and the small source-mouse button label only; remove redundant explanatory subtitles such as `Open native arrow keys`.
- The familiar phone truth is cell 1 punctuation, cells 2–9 ABC through WXYZ, and a long hold on cells 1–9 for the digit. Runtime Keypad keeps universal cell 10 Exit, uses cell 11 as a tap-to-cycle `abc → Abc → ABC → 123 → abc` control, and keeps cell 12 as Space with hold-for-Return.
- A thirteen-character punctuation cycle cannot share the same single-row treatment as a three-letter key. Wrap long cycles into a compact two-row preview while preserving per-tap highlighting, so the UI never hides valid output.

## 2026-08-13 — Name the persistent control Legend toggle

- The persistent legend's control card can only be seen while that legend is already open, so changing its copy to `Hide legend` adds no useful state information and makes Ethan remember two names for one physical control. Use the stable label `Legend toggle` in the Default map, source mapping, documentation, and future projections.
- This is a narrow exception to next-action copy. Keep Screenshot stateful as `Screenshot` / `Cancel screenshot`, because its card is visible independently of whether an owned capture process is running.

## 2026-08-13 — Group related actions and keep active-mode legends visible

- A separate fill colour for every directional or paired control makes one semantic family look like unrelated actions. Give each related family one explicit fill: Brightness Down/Up, Zoom Out/In, Space Left/Right, and all four arrow keys. Keep Enter, Space, Backspace, password paste, and other unrelated controls individually identifiable. The current mode's saturated accent remains the common card border.
- The Default mode is the neutral baseline, so use white for every Default card perimeter while preserving action-family fills inside. Do not reuse a blue runtime accent for the baseline map.

- An in-mode Show/Hide Legend card spends a scarce action cell on hiding the reference needed to use the mode. Keep active-mode legends visible until universal physical cell 10 exits; restore Keypad cell 3 to `DEF`, and render cell 3 as `Spare` on child pages that have no real action there. The persistent Default legend remains independently toggleable through a rapid double press on physical cell 12 outside modes.

**Status:** The grouping and active-mode visibility rules remain current. The final Default legend sentence is superseded: physical cell 10 toggles the Default legend with one press outside modes, while physical cell 12 opens Utility immediately.

## 2026-08-13 — Name known-state toggles by their next action

- A persistent HUD that says `Show legend` while the legend is already visible describes the control's category, not what the next press will do. Replace known-state toggle copy at snapshot time: a visible legend says `Hide legend`; Default mode says `Screenshot` while idle and `Cancel screenshot` only while its owned screenshot process is running.
- Keep the state in the coordinator that owns the lifecycle and refresh every visible per-mouse snapshot when it changes. Do not bake `Show / hide` into static mode definitions or infer Pin, microphone, voice, playback, or other external-application state that Agentic Mouse cannot observe reliably.
- Active-mode legends are no longer independently hidden; universal cell 10 exits the mode and closes its HUD. The known-state naming rule remains applicable to the persistent Default legend and selected-area Screenshot.

**Status:** Superseded for the persistent legend by Ethan's stable `Legend toggle` wording above. Screenshot now uses `Screenshot` while idle and `Cancel screenshot` while active.

## 2026-08-13 — Separate mode identity from action identity in every HUD card

- A grid of independently coloured borders makes a mode legend look like twelve unrelated controls. Repeat the current mode's saturated accent on every card border so the active mode reads as one coherent state, and retain each action's accent only in its card fill.
- Express the selected action through a thicker, more opaque mode-coloured border rather than changing border hue. This preserves both the current-mode signal and each action's identity over macOS materials.
- Keys physical cell 11 is the shared native Backspace position: Corsair printed 11 / `keypad_hyphen` and Razer printed 11 / `hyphen`. Emit one non-repeating `delete_or_backspace` cycle in the exact-device Karabiner layer and use Agentic Mouse only for HUD and lighting state.

## 2026-08-13 — Bind every HUD presenter to one exact mouse source

- A source-aware mode coordinator does not guarantee source-aware presentation. Keypad used a shared HUD corner configuration, so a Corsair failure or Keypad legend could appear at the Razer's bottom-left position even though the ordinary and mode legends correctly put Corsair at bottom-right.
- Construct both the Keypad and mode HUD presenters with a fixed `MouseSource`, initialize their view models from that source, reject snapshots from the other source, and derive placement from one shared mapping: Corsair bottom-right, Razer bottom-left. This also keeps pre-entry failure banners on the invoking mouse's side.
- Test the shared source-to-corner mapping and use it for Default, Utility, Keys, Keypad, app-specific, and failure presentation. Never let mutable snapshot state or a generic configured corner decide which mouse owns a panel.

## 2026-08-13 — Repair stale Accessibility identity and keep password paste device-local

- A visible enabled Accessibility row can remain bound to an older ad-hoc build's exact CDHash even after the installed app has moved to a stable Developer ID signature. In that state TCC reports the row enabled while `AXIsProcessTrusted()` correctly returns false for the running signed app. Quit Agentic Mouse, remove the stale row completely, add the literal `/Applications/AgenticMouse.app`, then launch that exact path. Toggling the stale row, resetting all TCC grants, editing the database, or invoking `sfltool` does not repair the code-requirement mismatch safely.
- Treat every installable package as a signed identity boundary. `make install-candidate` must fail closed unless the stable Developer ID and audited iCUE SDK are available; plain `make app` is an ad-hoc development artifact and must never offer installation guidance or replace the trusted app.
- Store the optional Keys Mode password only as a device-local `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` Keychain item. Cell 2 reads it only after the unlocked-session and Accessibility gates pass, then types it directly as Unicode events. Never put the credential in source, generated Karabiner JSON, config, command arguments, the clipboard, diagnostics, or logs.

## 2026-08-13 — Transition nested mode pages as one cycle-free path

- Keypad preflight must accept its request while the source coordinator is still on Utility; the coordinator can switch to `.keypad` only after the dedicated Keypad stack accepts entry. Requiring `.keypad` before entry creates a self-refusing transition that always flashes “Keypad mode could not start.” If entry fails after Karabiner has selected the Keypad page, deactivate the mode lease instead of leaving app and page-variable state split.
- Model submenu navigation as a per-mouse path. Push a new destination, but trim back to an existing ancestor rather than creating Utility → Keys → Utility cycles. Keep the Karabiner page-variable update immediately before the matching user command so the generated rule and app coordinator change pages atomically.
- Ethan's accepted Utility positions are canonical cells 1/4 Brightness Up/Down, 2/5 Zoom In/Out, 3/6 Space Left/Right, 7 Keypad, 8 YouTube −5 sec, 9 Keys, 11 manual app selector, and 10 universal exit. Keys cell 12 returns to Utility. Utility cell 3 is therefore not a legend toggle.

## 2026-08-13 — Historical cell-10 Default legend design

**Status:** Superseded by the shared semantic contract at the top of this file. Both mice now use cell 2 for Keys, cell 6 for frontmost app mode, cell 10 as blank / active Exit, cell 11 for Switch App, and cell 12 for Utility single / Default legend double.

- At this historical stage, Switch App was on physical cell 2, selected-area Screenshot was on physical cell 3, and the persistent Default legend was on physical cell 10.
- The context-gated cell-10 mechanism remains useful history, but it no longer describes the live ordinary action: the higher-priority Modes rule still owns cell 10 as Exit while active, and the base leaves cell 10 blank. Switch App now lives on physical cell 11.
- Screenshot needs a real lifecycle to support the same-button cancel request. Start `/usr/sbin/screencapture -i -s <explicit-output-path>` as one owned child process, clear ownership on a verified saved file or Escape, and terminate only that still-running child on the next screenshot command, lock, sleep, reload, or shutdown. Do not delegate saving through `-p`, emulate the lifecycle with a timer or synthetic Escape, or issue a global process kill.

## 2026-08-13 — Separate live frontmost-app mode from manual background targeting

- Ethan needs two app-specific journeys: top-level physical cell 2 follows the current frontmost application and refreshes as focus changes, while Utility cell 11 opens a lower-priority configured-app selector whose chosen target stays locked without activation.
- Use one generic bounded `CGEvent.postToPid` shortcut dispatcher selected by bundle identifier. App-specific code supplies only the shortcut meaning: Chrome cell 1 uses Command-W for Close current tab and cell 8 uses Shift-Command-W for Close current window, while Codex uses its own commands. This avoids one executor per app without pretending that all apps interpret the same shortcut identically.
- Preserve every existing Codex keyboard shortcut. Reasoning Effort Up/Down are the narrow exception because Codex exposes configurable commands with no existing binding; add dedicated Hyper-F18/F19 bindings without replacing Pin, New Task, Voice, Submit, or the existing Hyper-F20 microphone route. Block all dispatch while the unlocked-session boundary is absent.
- Treat mode identity as a saturated visual state, not a pastel hint: distinct full-channel RGB mode accents drive temporary mouse lighting, and HUD cards use visibly stronger accent fills and borders. Keep unsupported app pages honest and leave ambiguous or conflicting button ideas in the outstanding ledger instead of assigning them by guess.

## 2026-08-13 — Emit deterministic Utility actions in the exact-device Karabiner layer

- A healthy Utility HUD does not prove the action executor can post system input. Brightness, Zoom, and Space movement all failed together when they depended on the installed app's Accessibility trust, while the exact-device ingress and mode state continued to work.
- Emit deterministic Utility outputs directly from the active exact-device Karabiner rule: brightness consumer keys, Command-Plus / Command-Minus, and Control-Left / Control-Right. Send a separate `selectNative` command so Agentic Mouse updates only the HUD and lighting; never synthesize the same action again in the app.
- Keep every native Utility output non-repeating, exclude the ordinary `select` manipulator for the same page/cell, and re-check the unlocked-session lease at output time. Keep app-side execution only for actions that genuinely require an app bridge, such as the YouTube rewind notification.

## 2026-08-13 — Treat display sleep separately from a resigned macOS user session

- `NSWorkspace.screensDidSleepNotification` is a temporary fail-closed boundary, but an ordinary display wake does not necessarily emit `sessionDidBecomeActiveNotification`. Treating both events as a real session resign can leave the three-second Agentic Mouse security lease permanently absent after wake even though the user is still logged in and the app is healthy.
- Track whether the real user session resigned. Clear the lease and runtime state on either display/system sleep or session resign; on display/system wake, restore only when no actual session-resign event occurred. A locked or switched-out session must still wait for `sessionDidBecomeActiveNotification`, so screen wake alone can never bypass authentication.
- Pin the distinction in tests: active-session screen sleep/wake restores the idle command lease, while session resign plus screen wake remains locked until the explicit active-session notification. Also verify the modern `SMAppService.mainApp` login item separately from runtime health: today macOS launched Agentic Mouse automatically, but the later missing lease made the correctly running process look inert.

## 2026-08-13 — Mouse controls must not replace ordinary Codex shortcuts

- Agentic Mouse originally added Hyper-F13 through Hyper-F16 overrides for Codex New Task, Pin/Unpin, Start Voice Mode, and Submit. That made the Codex menu advertise the mouse transport chord instead of Ethan's normal keyboard shortcut, including replacing Pin/Unpin Command-Option-P with Hyper-F14.
- Restore the pre-edit `~/.codex/keybindings.json` exactly and deliver Codex's built-in shortcuts directly to its running process: Command-N, Command-Option-P, Control-Shift-V, and Return. Keep only the pre-existing Hyper-F20 microphone binding because that command has no accepted built-in route.
- Tests must pin the real built-in key codes and modifiers. Never create a user-level Codex keybinding merely to make an Agentic Mouse card easier to dispatch; the mouse adapts to the application, not the application to the mouse.

## 2026-08-13 — Gate the complete mouse command path on an expiring unlocked-session lease

- App-side command rejection alone is not a lock-screen boundary. Exact-device Karabiner rules can still emit native keys, consumer events, mouse keys, delayed actions, or source-release actions without reaching Agentic Mouse; neutral iCUE/Razer transports can also leak through when an ordinary rule is disabled. Gate every generated manipulator on one short absolute-expiry unlocked-session variable, re-check that variable on each output event, and install a locked-only exact-device sink for every neutral side, DPI, and custom wheel transport.
- Use documented `NSWorkspace.sessionDidResignActiveNotification` / `sessionDidBecomeActiveNotification` plus sleep notifications rather than private CoreGraphics lock keys. Start observing in `applicationWillFinishLaunching`, because AppKit documents that an already-inactive launch receives the resign notification before `applicationDidFinishLaunching`. Start fail closed, renew a three-second lease every second only while active, and clear it immediately on session resign, screen sleep, shutdown, or CLI failure.
- Lockdown is destructive to ephemeral runtime state by design: exit every mode, clear per-mouse leases and page variables, hide every HUD, cancel pending Keypad text, and suppress direct user-command datagrams and delayed Codex events. Unlock may re-establish only the idle security lease and baseline lighting; it must not resurrect a prior mode, HUD, queued action, or release event.

## 2026-08-13 — Finish per-mouse mode ownership at the Keypad boundary

- Per-source `ModePickerCoordinator` and mode HUDs are not enough if Keypad still shares one `MultiTapCoordinator`, input transport, target resolver, and HUD presenter. That hidden singleton refuses a second mouse and lets disconnect/focus handling affect the wrong source. Build the complete Keypad stack per `MouseSource`, route only that source's press/release phases into it, and keep one workspace focus observer that notifies every active coordinator.
- The Keypad legend must use the runtime map, not inherit the classic phone map blindly. Physical cell 3 keeps DEF, physical cell 10 is the universal Exit, cell 11 is unused, and cell 12 is Space with hold-for-Return. Put the runtime exit key in `HUDSnapshot` so the UI highlights what the coordinator actually owns instead of the generic classic-map default.
- A per-source legend coordinator must reject a command for another source. Do not keep a cross-source retarget branch after presenters become independent; the two all-display panels may coexist and neither mouse may mutate or close the other's state.

## 2026-08-13 — Emit mode arrows in Karabiner and target configured apps directly

- Agentic Mouse synthetic arrows can fail with an Accessibility warning even when exact-device mode ingress and the HUD are healthy. Emit Keys-mode arrows directly from the generated Karabiner rule, keep each output non-repeating, and send a separate `selectNative` command only for HUD and lighting state. The installed app must not try to synthesize the same arrow again.
- A runtime page change and its Karabiner page variable must be one transition. Set the per-source page variable before the matching `send_user_command`; otherwise a selector, child, or exit press can fall through to another page or the ordinary base.
- Ethan's accepted journey uses dedicated entries but one universal exit: Utility 12, Keypad 7, frontmost App-specific 6, and Keys 2 enter their pages; active physical cell 10 exits every page. Active-mode legends remain visible until exit, app-specific children retain cell 12 for a real app action, and Keypad uses cell 3 for DEF plus cell 12 for Space/hold-Return because cell 10 is reserved for Exit.
- Keep both app-specific journeys distinct. Top-level cell 2 follows the current frontmost process; Utility cell 11 shows an explicit Codex/Chrome/VS Code selector and locks the chosen target without activation. For Codex, preserve every normal shortcut and add only missing configurable commands as non-conflicting user bindings. Unsupported Chrome/VS Code cards remain visibly Spare until they own a tested command.

## 2026-08-13 — Split runtime ownership by mouse and fail closed before synthetic keys

- One shared mode coordinator, HUD presenter, and Karabiner lease made the two exact devices interfere: entering a Corsair mode also gated the Razer base, and a Razer legend press could retarget the Corsair HUD. Give each `MouseSource` its own coordinator, all-display presenter, lighting callback, and expiring variable. A wrong-source command must be ignored rather than changing ownership.
- A visible Accessibility toggle does not prove the running build is trusted. The enabled TCC row can still carry an old rollback build's exact CDHash; `CGEvent.post` then silently discards Arrow, Zoom, Space, and Brightness events. Every native executor must check `AXIsProcessTrusted()` before claiming success, use a `.hidSystemState` event source, and surface failure through the HUD. Install the final Developer-ID build before granting the exact `/Applications/AgenticMouse.app` so a later replacement does not invalidate the grant again.
- Physical cell 3 is Screenshot outside modes, Space Left in Utility, DEF in Keypad, and Spare on child pages without another action. It is not an in-mode legend toggle. The accepted conflicts moved YouTube rewind to cell 8 and Codex microphone mute to cell 1; universal cell 10 exits every mode and closes its HUD.
- Direct cell-9 Keys and cell-11 app-specific entry require the same short Karabiner bootstrap lease as cell-12 Utility entry. Prepend the source-specific `set_variable` before `send_user_command`, then let the app acknowledge and renew it; otherwise a rapid second press can leak through the ordinary map.
- Lighting can be source-specific without pretending each side button is an LED zone. Scimitar exposes logo plus whole thumb grid; Naga exposes wheel, logo, plus whole thumb grid. Use the mode colour on logo/wheel and the last-action accent on the grid, with a proven uniform fallback when a distinct Naga frame is rejected.

## 2026-08-13 — Keep top-level media and Keys mode distinct across every layer

- The accepted shared map uses physical cell 6 for direct Keys-mode entry and physical cell 9 for the app wildcard. Next Track still lives inside Keys on physical cell 9. Preserve the exact-device crosswalk: Keys is Corsair 6 / Razer 4, while the wildcard is Corsair 9 / Razer 7.
- Keys mode owns one orange, all-display legend and only four bounded native arrow actions: cells 5/4/7/1 are Up/Down/Right/Left. Universal cell 10 exits it and immediately restores the ordinary map.
- Utility mode may still use cells 6/9 for Space Left/Right because those bindings are scoped to its active lease. Keep top-level and child-mode semantics explicit in generated tests instead of inferring a conflict from matching physical cells.
- A visible card is not acceptance by itself. Pin the generated exact-device ingress, coordinator route, native key down/up executor, distinct Default-legend accent, installed command receiver, all-display HUD lifecycle and both exit paths separately; reserve physical arrow acceptance for the real mice.

**Status:** Current as of 14 August 2026. Physical cell 2 enters the frontmost app mode, physical cell 6 enters Keys, physical cell 7 is Enter outside modes, physical cell 9 is the fail-closed app wildcard outside modes, and Next Track lives on Keys physical cell 9 alongside Copy, Paste, Space, Backspace, and Escape.

## 2026-08-12 — Verify every HUD card against a real action boundary

- A visible mode legend is not proof that its controls work. Pin the generated exact-device ingress, coordinator routing, concrete executor, bounded down/up lifecycle, and failure presentation separately; then keep physical acceptance as its own final gate.
- For Codex 26.803.61601, the installed command registry proves New Task = Command-N, Pin/Unpin = Command-Option-P, and Toggle Voice Mode = Control-Shift-V. Plain Enter remains one unmodified Return cycle. Do not treat a composer-submission shortcut as the separate queued-row Steer action; verify the current installed Codex semantics before assigning either.
- Accessibility actions must skip matching static text and press only elements that advertise `AXPress`. Continue searching after an unpressable or failed match, fail visibly when the requested control is absent, and always attempt the matching key-up after a key-down dispatch failure.
- `CGEvent.post` can be silently discarded without Accessibility trust, so every Codex keyboard card must check trust before claiming success. Keep the real breadth-first AX search injectable and tested, not only a fake top-level button callback.

## 2026-08-12 — Keep one iCUE software profile and recover runtime lighting separately

- The official pre-cleanup exports proved that the surviving Default profile already contained all twelve modifier-free keypad transports, the named DPI `F19` transport, six 2,750-DPI stages, the dim-amber disconnected fallback, and the saved Watercolor layer. The two extra profiles contained no Scimitar neutral transports; their meaningful profile-level difference was an old Canvas/Mural selection.
- Empty or partial iCUE profiles are a transport outage risk because automatic profile changes can remove every side-grid and DPI source at once. Keep one canonical iCUE software profile and place app-specific semantics only in exact-device Karabiner rules or Agentic Mouse modes.
- The accepted idle white and mode colours are process-lifetime Agentic Mouse SDK output, not iCUE profile content. If the Scimitar falls back to dim amber after profile cleanup, diagnose the running app and SDK session instead of recreating profiles or replacing the fallback with a deceptive static white.

## 2026-08-12 — Name the complete generated rules as the runtime artifact

- The complete replacement was historically written to `agentic-mouse-color-proof.json` even after Colour Proof was retired. That name made it easy to install the ordinary base-only artifact or to assume the complete artifact still contained a live proof mode.
- Generate the ordinary review/import artifact as `agentic-mouse.json` and the complete Modes plus gated base/override replacement as `agentic-mouse-runtime.json`. The runtime artifact must contain the Modes rule and exactly one gated copy of each Corsair/Razer base and VS Code layer; it must contain no Colour Proof rule.
- Never enable both artifacts together. Back up the complete live profile, replace only the contiguous Agentic Mouse rule block from the runtime artifact, and prove every non-Agentic rule object unchanged.

## 2026-08-12 — Cell 3 owns the source-aware Default legend; cell 11 owns app-specific mode

- At this historical stage, the Default legend trigger was canonical physical cell 3: Corsair printed 3 and Razer printed 1. The earlier shared-panel retarget behavior was superseded: each source owned an independent all-display panel, and a second press from that same source hid only its panel.
- Canonical physical cell 11 directly opens app-specific mode from the ordinary layer. This historical configured-selector-only design is superseded again by the 2026-08-13 dual journey at the top of this file: top-level cell 11 follows the frontmost app, while Utility cell 11 retains manual selection. Universal cell 10 exits, and child cell 12 returns to manual app selection.
- Keep source attribution and presentation separate from the shared semantic cells. Tests must pin same-source hide, cross-source retarget, direct app-specific entry/exit, all-display presentation, and the absence of a live Colour Proof rule.

**Status:** Historical cell-3 contract only. The accepted map now uses cell 3 for Screenshot outside modes, cell 12 for each source's independent Default legend on rapid double, cell 11 for Switch App, and cell 10 for universal active-mode Exit, as recorded in the newer learning above.

## 2026-08-12 — Repackage from the already-audited embedded iCUE SDK path

- `make app` defaults to `/Volumes/iCUESDK/iCUESDK.framework`. On a normal machine state that volume may be absent even while the installed Agentic Mouse contains the exact audited framework, so an otherwise good package can silently omit Corsair runtime support and only print a warning.
- Before replacing the live app, require the candidate to contain `Contents/Frameworks/iCUESDK.framework`, compare its binary SHA-256 with the known-good installed framework, and verify the full app signature. A source/test pass does not prove the proprietary runtime was embedded.
- Do not use `codesign --deep` to sign the assembled app: it rewrites the independently signed vendor framework and changes the audited SDK bytes. Sign Agentic Mouse and its bundled doctor, then sign the outer app without `--deep`; use `codesign --verify --deep --strict` only as the read-only verification step.
- A Developer-ID build without the audited SDK is not a usable install candidate. Fail packaging instead of warning and continuing, and retain the real `codesign` diagnostics on stderr so a missing identity, locked keychain, or invalid nested signature is actionable.
- For an authorized local upgrade, pass the known-good framework explicitly with `ICUE_SDK_FRAMEWORK=/Applications/AgenticMouse.app/Contents/Frameworks/iCUESDK.framework make app`. Preserve the previous app first, install by recoverable move/copy, then re-check the executable hash, SDK hash, signature, process, socket ownership, and one real command/HUD path.

## 2026-08-12 — An unowned iCUE SDK socket can survive every process restart

- iCUE 5.49.34 logged `QLocalServer::listen: Address in use` for `iCUESDKv4` even though no process owned the Unix-domain socket. Restarting iCUE and Agentic Mouse could not repair that filesystem-level collision.
- First distinguish the two Corsair paths: iCUE's VirtualHIDKeyboard can still emit side-grid and DPI transports while the separate iCUE SDK client is offline. Working pointer or Karabiner actions therefore do not prove an SDK handshake.
- After a native heads-up and cleanly stopping both apps, use `lsof` to prove the exact socket has no owner. Move only that exact unowned socket to a timestamped quarantine path, then relaunch iCUE before Agentic Mouse. Never remove or move a socket that still has an owner.
- Accept SDK recovery only when iCUE logs `Starting listening`, then a successful Agentic Mouse handshake and subscription. Device enumeration is a separate gate: a handshake can succeed while the Scimitar remains unpaired or unavailable to the SDK.

## 2026-08-12 — Reset the vendor session, not only Swift flags, after terminal iCUE callbacks

- On a real Slipstream receiver loss, iCUE emitted a terminal/disconnect transition and Agentic Mouse cleared its local `isConnected` / callback state. The SDK's process-wide client nevertheless remained connected or connecting, so every later `CorsairConnect` returned `CE_InvalidOperation` (5) indefinitely, including after ordinary app relaunches.
- Terminal session handling must call the real `CorsairDisconnect` while retiring callback generations. `connect()` also gets one bounded recovery for code 5: disconnect once and retry once, then return the real error to the existing backoff loop. Never turn other SDK errors into reset loops.
- A lit mouse, working pointer, or working Karabiner action does not prove Agentic Mouse's iCUE session is healthy. Check the `com.ethan.agentic-mouse:icue` log and require a connected callback plus device enumeration before accepting Corsair runtime lighting or SDK input behavior.

---
**Date:** 2026-08-12
**Trigger:** Ethan opened the Default mode legend from both mice and found that a Razer press while the Corsair legend was visible changed the displayed source instead of dismissing the legend; the Razer grid also appeared horizontally backwards.
**Symptom:** The shared semantic cells were correct, but the left-handed Naga presentation put Switch App on the wrong side and the cross-device toggle could strand a visible legend that no button seemed to close.
**Root cause:** The presenter reused the right-handed Corsair column order for both devices, and the coordinator treated a different-source press as a request to switch the visible legend rather than as the same global toggle.
**Fix:** Keep canonical physical-cell semantics unchanged, reverse every visual row only for the Razer, and make any valid cell-10 legend press hide all visible panels regardless of source. The next press reopens the legend for the exact mouse that sent it. Apply the same source projection to the Keypad HUD.
**Guard:** Pin both source row orders and the cross-source hide/reopen sequence in tests. Presentation mirroring must never renumber bindings, and a visible global legend must have one unambiguous toggle-off action from either mouse.
**Status:** Superseded again by Ethan's final source-aware contract at the top of this file: cell 12 rapid-double toggles the source-specific Default legend, cell 11 is Switch App, cell 10 is blank / active Exit, and each mouse owns an independent legend that the other mouse cannot close or retarget.
---

---
**Date:** 2026-08-12
**Trigger:** The Scimitar side grid and DPI transport disappeared together even though its lighting, Agentic Mouse, Karabiner, and the Razer adapter remained available.
**Symptom:** Corsair side buttons stopped producing their iCUE virtual-keyboard transports; relaunching iCUE showed an interprocess-mutex lock while stale helper processes remained alive.
**Root cause:** The main iCUE process had exited, but its old QML renderer and crash-handler process still owned the single-instance mutex. That left lighting and unrelated downstream processes looking healthy while the virtual input producer was gone.
**Fix:** Verify the physical receiver and downstream rules first, then terminate only the stale user-level iCUE helper set and start one clean iCUE instance. Treat `Keyboard initialized` and `Pointing initialized` from the new virtual-device service as service recovery evidence; require a physical side-button press for acceptance.
**Guard:** Do not rewrite Karabiner, profiles, or Agentic Mouse when every Corsair virtual transport disappears at once. Check the main iCUE PID, stale renderer ownership, mutex error, and virtual-device initialization before changing mappings; preserve the official profile export/restore path for any later assignment repair.
---

---
**Date:** 2026-08-12
**Trigger:** Ethan added universal Zoom In and Zoom Out controls to the shared Modes utilities.
**Symptom:** Zoom was still only an outstanding idea, and a mouse action must affect the app Ethan is already using without bringing Agentic Mouse forward.
**Root cause:** Command-Tab is app switching, not zoom. The standard macOS application shortcuts are Command-Plus and Command-Minus, delivered to the current frontmost process.
**Fix:** Bind Modes physical cells 4/5 to one non-repeating CGEvent down/up cycle for Command-Shift-Equals and Command-Minus respectively. Keep the Modes lease and HUD open, do not activate another app, and expose both actions through the same exact-device shared physical-cell map.
**Guard:** Keep universal utility shortcuts bounded and frontmost-app targeted. Pin key codes, modifiers, down/up order, both source-independent physical cells, and failure reporting in hardware-free tests.
---

---
**Date:** 2026-08-12
**Trigger:** Ethan needed the Corsair VoiceInk control restored immediately while the release-only transport investigation continued, and added background YouTube rewind to the shared Modes utilities.
**Symptom:** Razer F22 had previously produced a usable physical-release lifecycle, while the Corsair top-DPI control had no current EventViewer-visible neutral transport after the profile experiments. Separately, a mouse-side YouTube rewind must choose the right video without bringing Chrome forward.
**Root cause:** The Corsair source assignment itself had to be restored and visibly persisted in iCUE before Karabiner could observe any lifecycle. YouTube target selection already belongs to the VoiceInk YouTube Bridge, so duplicating it in Agentic Mouse would create a second targeting policy.
**Fix:** Keep Razer F22 release-only. Through the supported iCUE UI, save the Corsair top DPI control as the named neutral `F19` transport, preserve official before/after profile exports, and route both exact-device inputs through the same Karabiner `to_after_key_up` VoiceInk action. Add Modes cell 3 as `YouTube −5 sec` and post the no-payload distributed notification `com.ethansk.agenticmouse.youtube.seekBackwardFiveSeconds`; the bridge remains responsible for PiP/active/audible/recent target selection and the five-second seek.
**Guard:** Installed configuration is not physical proof. Require one EventViewer down/up capture and one VoiceInk activation from each DPI control before accepting release timing. Keep cross-app target selection in its established bridge; Agentic Mouse emits only the stable IPC request and must not focus Chrome or alter playback state itself.
---

---
**Date:** 2026-08-12
**Trigger:** Ethan consolidated rare utilities under one Modes button, kept the ordinary Button Map as a direct reference, and assigned Enter to the remaining reachable spare.
**Symptom:** The earlier design overloaded cell 12 with double-click classification and direct multi-tap entry, used cell 3 as a separate picker, and inherited ordinary VS Code conditions into active runtime input. That made the interaction hard to remember and could make cells 5/8 disappear inside a mode when VS Code was frontmost.
**Root cause:** Reference visibility, menu entry, child-mode selection, ordinary semantics, and runtime transport attribution were split across overlapping gesture classifiers instead of one hierarchy.
**Fix:** Make cell 3 a persistent one-click Default mode legend toggle; make cell 12 the universal Utility modes entry/exit; select Keypad on cell 7 and frontmost-app mode on cell 11; use cell 7 as ordinary Enter outside modes; preserve all twelve exact-device press/release phases while a mode is active; and strip frontmost-app conditions from the runtime ingress while retaining exact device conditions. Restore a previously open Default mode legend after exit, give every mode a distinct colour, show all HUDs on every display, and put one small printed button label for only the active source mouse under the prominent function text.
**Guard:** Runtime mode generation may inherit hardware identity only, never ordinary app-layer conditions. Every new mode must define a distinct colour, a same-as-entry exit, concrete live actions, an all-display HUD, and tests for source crosswalk plus prior-HUD restoration. Do not re-add Colour Proof as a live rule or slot.

**Status:** Historical hierarchy only. The accepted map now uses cell 3 for Screenshot, cell 11 for Switch App, cell 10 as blank / universal active-mode Exit, and cell 12 for Utility single / persistent Default-legend double; active modes do not reserve an independent legend-toggle cell.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan confirmed that Colour Proof had completed its job and asked to stop spending a live mouse slot on it.
**Symptom:** Physical cell 6 still entered a validation-only mode from both Mouse Mode pages even though that cell's accepted ordinary action is Next Track.
**Root cause:** The proof remained wired as a product mode after its input, HUD, Corsair, and Razer lighting boundaries had already been accepted.
**Fix:** Remove cell 6 from the mode-picker intercept set and both live legends, restore its ordinary Next Track pass-through on both exact mice, and retain the proven lighting controller and isolated proof rule only as internal regression infrastructure.
**Guard:** Retire validation modes from the user map after acceptance. A hidden diagnostic must not consume a physical cell, appear in a live menu, or suppress its accepted base action without fresh explicit approval.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan authorized dedicated mouse submenus but reaffirmed that the first Mouse Mode screen must remain the real current button map he uses for reference.
**Symptom:** Putting future modes directly on the top-level grid either displaced ordinary mappings or advertised unwired actions as if they were usable.
**Root cause:** The reference map and submenu navigation were treated as one page even though they have different contracts: the first describes current physical behavior; the second may route only implemented modes.
**Fix:** Preserve the source-aware current map as page one and use canonical physical cell 7 (Corsair printed 7 / Razer printed 9) to open a second `Mouse modes` page under the same expiring lease. Cell 3 returns to the map, cell 7 closes the menu, cell 6 enters the implemented Colour Proof mode, and cell 12 keeps the universal HUD gesture; every other cell retains its ordinary base action.
**Guard:** Keep one authoritative picker lease and page state. Never put planned modes into the live menu, never intercept a cell that has no overlay action, and pin the four-cell intercepted set plus back/close/selection lifecycles in generator and coordinator tests.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan asked for one screenshot button and explicitly required every Corsair placement request to receive the mirrored Razer equivalent automatically.
**Symptom:** The earlier selected-area screenshot idea remained parked against a superseded spare button, while the live shared map still suppressed canonical physical cell 10 on both mice.
**Root cause:** A semantic action was not yet separated from its old proposed position. The two mice also print different numbers on the same physical cell, so copying the printed number would place the action incorrectly.
**Fix:** Add one non-repeating `capture-selected-screen-area` action using the native Command-Shift-4 shortcut and bind canonical physical cell 10 through separate exact-device adapters: Corsair printed 10 / `keypad_0`, Razer printed 12 / `equal_sign`. Show Screenshot in the shared HUD and preserve physical cell 12 for the existing multi-tap/reference gesture.
**Guard:** Every future shared side-grid request must resolve through the verified physical crosswalk before either adapter changes. Pin both exact-device sources, the native output chord, and `repeat: false` in generator tests; never copy printed numbers or move the reserved top-left HUD cell to satisfy a geometry request.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan approved the same Better Git navigation pair on physical cells 5/8 for both exact mice while retaining ordinary Forward/Back everywhere outside VS Code.
**Symptom:** A full app-specific copy would duplicate unrelated controls, while adding only a VS Code rule would let the global base binding race the same transport. Reusing Switch App's repeat-enabled held Command would also turn a one-step navigation action into an unintended hold lifecycle.
**Root cause:** An application override needs exclusive ownership of only its matching physical transport. The semantic action can own `frontmost_application_if`, but the corresponding exact-device base binding must own the matching `frontmost_application_unless`; one-shot navigation outputs also need an explicit non-repeating event contract.
**Fix:** Keep Forward on physical cell 5 and Back on cell 8 in the two base rules, exclude only those four exact-device base bindings in VS Code, and add two-rule override layers that emit F17 Previous Change from cell 5 and F13 Next Change from cell 8 with `repeat: false`. Generate the normal and complete runtime artifacts from the same action/binding source. Replace only the contiguous Agentic Mouse block in the newest live JSON so the existing G502 and unrelated rules remain raw-byte identical.
**Guard:** Generator tests must pin both exact device identities, both source transports, both app conditions, F17/F13 direction, explicit `repeat: false`, and global Forward/Back fallback. Before live installation, establish a source-stable hash boundary, back up the complete configuration, re-read it immediately before the write, compare the installed Agentic rules with the complete generated artifact, and prove every non-Agentic rule unchanged. Generated, linted, and live-installed state still requires physical presses on both mice inside and outside VS Code.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan compared the live Corsair and Razer HUDs with the mice and found Horizontal Left/Right drawn on the top row instead of the desk-side bottom row.
**Symptom:** Source-aware labels were correct, but both device views still looked vertically flipped.
**Root cause:** The reusable mode HUD and older multi-tap HUD iterated each three-button column in ascending numeric order. On the physical Scimitar, the first number in each column is at the bottom, so canonical `1/4/7/10` is the bottom display row, not the top.
**Fix:** Define one canonical `displayRowsTopToBottom` geometry as `3/6/9/12`, `2/5/8/11`, `1/4/7/10`; use it in every reusable mode and multi-tap HUD. Keep source-specific printed-label projection separate from this physical geometry.
**Guard:** Pin top-to-bottom row order in domain and HUD tests. Never infer visual row order from ascending button numbers, and never fix a presentation inversion by changing semantic bindings.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan opened the shared map from the Razer and found the displayed button numbers mismatched the mouse in his hand.
**Symptom:** The HUD carried the exact source mouse internally but still rendered generic canonical cell numbers and static `C… · R…` crosswalk text. Because the Naga and Scimitar print opposing numbers within each physical column, the reference appeared flipped and forced Ethan to translate it mentally.
**Root cause:** Physical-cell identity and user-facing printed labels were treated as the same thing. Canonical cells are correct for shared actions and generated rules, but the HUD must project each cell through `printedSide(on:)` for the exact source that opened or last controlled it.
**Fix:** Render every legend cell with a source-aware `Corsair n` or `Razer n` label and make the reference header name that exact mouse. Remove the dual-number detail from default and Mouse Mode legends; keep action details such as Colour Proof hex values. Colour Proof already updates its source on every exact-device selection, and Mouse Mode now updates it when the reserved HUD gesture comes from the other mouse.
**Guard:** Keep canonical physical cells as the internal contract and convert only at the presentation boundary. Pin both directions of the crosswalk in tests, especially physical cell 1 as Corsair 1 / Razer 3 and physical cell 3 as Corsair 3 / Razer 1. Never duplicate or renumber the semantic map to make a HUD label look right.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan opened the new top-level mouse overlay and found a grid of speculative future modes instead of the current button map he needed for reference.
**Symptom:** Most cells were labelled Planned and were intercepted by the mode lease even though they had no implementation. The different Ready/Planned accent treatment made the HUD look partly active and partly empty, and ordinary actions stopped working while the overlay was open.
**Root cause:** The first submenu foundation confused navigation possibilities with the live physical map. A reference surface must describe what each press does now; future mode ideas belong in the outstanding ledger until they have a real trigger and action map.
**Fix:** Make the top-level Mouse Mode HUD show the actual shared mappings. Its Karabiner layer owns only physical cell 3 for close, cell 6 for the accepted Colour Proof submenu, and cell 12 for the reserved map gesture. Every other exact-device cell continues through its ordinary base action while the HUD is visible. Use action-category colours rather than Ready/Planned status colours, and preserve Corsair cell 12's existing single-click multi-tap behavior after the double-click window.
**Guard:** Never put speculative modes into a live input map or intercept an ordinary control merely to advertise possible future work. A mode legend must match the generated routing exactly; test the intercepted-cell set, pass-through base exclusions, concrete labels, no Planned copy, same-mouse reserved gesture, and full ordinary-rule preservation before installation.
---

---
**Date:** 2026-08-11
**Trigger:** The Scimitar recovered pointer input after a Slipstream receiver replug, but Agentic Mouse did not automatically restore its accepted white runtime layer.
**Symptom:** iCUE device callbacks were subscribed and the app process stayed healthy, yet the re-enumerated mouse exposed the underlying software-profile lighting until Agentic Mouse restarted.
**Root cause:** The iCUE device callback is a useful fast path, not a reliable reconnect guarantee for every Slipstream replug. The app had no independent presence transition detector, so no code refreshed the exact device, invalidated the throttled frame cache, rebuilt the macro transport, or reasserted idle white when that callback was omitted.
**Fix:** Add a two-second, read-only `ICUEDeviceRecoveryMonitor` around exact iCUE enumeration. Emit only missing, recovered, replaced, or lighting-availability transitions; stable polls do nothing. On recovery, refresh the exact Scimitar, reassert the current idle/mode frame once, refresh mode lighting availability, and rebuild the input transport without re-entering a modal mode. Replace the animated iCUE Watercolor fallback with an officially exported, recoverable dark-amber Solid layer so a missing runtime layer is visually distinct and never resembles an active mode.
**Guard:** Keep iCUE callbacks as the low-latency path and the poller as bounded recovery. Never repaint on every poll, guess between matching devices, restore a mode after loss, edit iCUE private files, or use device-memory lighting as a reconnect workaround. Pin transition deduplication, same-identifier lighting recovery, and callback synchronization in hardware-free tests; require one real unplug/replug acceptance before calling automatic recovery physically verified.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan asked to turn the working Colour Proof HUD into a real shared submenu system for both twelve-button mice.
**Symptom:** Physical cell 3 entered Colour Proof directly, so every future mode would otherwise need another unrelated trigger, lease, HUD, and device mapping. That would duplicate the physical crosswalk and make modes compete for the same grid.
**Root cause:** The reusable HUD and source-keyed reserved-cell gesture existed, but there was no authoritative top-level mode state or mutually exclusive Karabiner ingress above individual modes.
**Fix:** Add one exact-device Mode Picker on physical cell 3 (Corsair 3 / Razer 1), backed by its own expiring lease and the same canonical twelve-cell crosswalk. The picker closes its lease before starting a selected mode, uses physical cell 12 (Corsair 12 / Razer 10) as the universal HUD toggle, and shows on every connected display. Colour Proof is the first live selection on physical cell 6 (Corsair 6 / Razer 4); Media, Zoom, Spaces, Typing, fast-scroll, Codex, Arrow, VS Code, and future slots remain visibly marked Planned until each behavior is separately wired and accepted.
**Guard:** One runtime routing layer owns the grid at a time. Base mappings must exclude every live mode lease; each mode entry must exclude all other leases; and an app crash must let every short absolute lease expire back to the base map. Never label an unwired submenu action Ready, duplicate vendor-specific semantics, or let the picker start a mode before clearing its own HUD, lighting, and Karabiner variable.

**Status:** Historical first prototype only. Colour Proof is retired from the live map; current entries and universal cell-10 Exit are defined by the newer hierarchy learnings above.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan unplugged and replugged the Scimitar's Slipstream receiver after the mouse retained local lighting but lost all pointer input.
**Symptom:** Before the replug, macOS enumerated only iCUE's virtual HID devices. After `1b1c:2b00` returned, pointer input recovered but the side and logo zones visibly resumed iCUE's out-of-phase Watercolor animation instead of Agentic Mouse's accepted solid-white idle baseline.
**Root cause:** The missing physical receiver, not a Karabiner profile or buffered lighting command, caused the input failure. Removing the receiver also destroyed Agentic Mouse's temporary shared SDK lighting layer. The still-running app did not reassert white when the receiver returned, exposing the underlying iCUE software-profile Watercolor layer; Device Memory Mode was visibly off and no doctor/test process remained.
**Fix:** Replug the receiver and verify physical HID `1b1c:2b00` before changing any mapping. A notified clean Agentic Mouse restart rebuilt its white shared layer without modifying iCUE, Karabiner, mappings, config, or the installed binary. Colour Proof exits during receiver loss or app restart by design; with idle and absolute timeouts both zero, it otherwise remains active until explicit exit.
**Guard:** Keep physical link recovery, iCUE fallback lighting, Agentic Mouse shared-layer recovery, and mode lifetime as separate states. On a future replug, verify receiver enumeration, app PID/socket ownership, and physical white independently. Never delete profiles or blame Karabiner for total pointer loss. Treat missing automatic white reassertion after a receiver replug as a reconnect defect to fix and test, not as justification to persist runtime effects to device memory.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan challenged the visible `PASSIVE REMINDER` label in the Default-map HUD.
**Symptom:** The HUD described its internal state distinction instead of simply saying what it showed, making the interface sound patronising.
**Root cause:** Developer vocabulary from comments and architecture (`passive reminder`) was copied directly into user-facing header and status strings.
**Fix:** Replace both visible labels with concrete `BUTTON MAP` wording and centralize the strings in `ModeHUDCopy` so the reference HUD has one reviewable copy source.
**Guard:** Keep implementation terms in source comments and documentation only. Name user-facing mouse HUDs by their actual content or mode, and pin the shared copy in a focused test so internal jargon cannot leak back into the interface.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan made the map reminder easy to toggle and wanted it substantially larger, then established its top-left double-click as the reserved legend control for every mouse mode.
**Symptom:** The 470-point reference card and 9–12-point labels were unnecessarily small across several displays. Colour Proof also treated the top-left cell only as a colour selection, so the base reminder's useful gesture did not carry into an active mode.
**Root cause:** Layout metrics and double-click classification were tied to the first passive reminder instead of being reusable mode infrastructure. Active mode updates also assumed that a live mode always meant a visible HUD.
**Fix:** Double the reusable HUD's panel, type, spacing, cells, strokes and status metrics. Extract `ReservedModeHUDGesture`, key it by mouse source, and reserve physical cell 12 (Corsair 12 / Razer 10) for single-action-or-double-toggle classification. Colour Proof keeps its single-click Rose action, toggles the legend without changing colour or lease state on double-click, and shows the large legend on every connected display.
**Guard:** Every future `ModeHUDLegend` mode must reuse the same physical cell and source-keyed classifier, preserve its single-click action after the bounded decision window, keep hidden HUD state independent from active mode/lighting state, and cancel pending input on exit. Pin same-source, cross-source, single-click, hidden-update and all-display behavior in tests; never let a double-click select the reserved cell twice or let two mice form one gesture.
**Status:** Historical prototype only. The accepted product contract now uses a direct one-press cell-10 Default Legend toggle and direct cell-12 Utility entry; universal cell 10 exits active modes.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan noticed that the wireless Corsair turned its LEDs off after inactivity while the wired Razer looked materially brighter, and asked for the actual iCUE state before changing either device.
**Symptom:** The Corsair appeared to stop participating in Agentic Mouse's white baseline after a while, while the Razer's full-channel custom frame was uncomfortably bright beside it.
**Root cause:** The Corsair was behaving exactly as saved in iCUE: device brightness was 91% and Sleep Mode was enabled after 15 minutes. Motion Sense Power Saving and Power Saving Mode were off. Agentic Mouse requested full white for both devices, but the Corsair's device-level brightness still capped its LEDs while the Razer custom matrix received unscaled 255-channel frames and has no battery to protect.
**Fix:** Leave the accepted Corsair device settings unchanged. Add a clamped brightness scale to `RazerVendorLightingController`, apply it to every idle and mode custom frame, and configure the app for 50% Razer output after Ethan physically judged 75% still slightly brighter than the Corsair. Keep the exact `NOSTORE` protocol, mode colour proportions, failure rollback, and true teardown behavior unchanged. Do not add a synthetic Razer inactivity timer merely to imitate a battery-powered mouse.
**Guard:** Diagnose apparent lighting timeouts in the vendor UI before changing runtime code. Keep device-level brightness, app-frame brightness, wireless sleep, and system sleep as separate controls. Pin scaled packet bytes in hardware-free tests, preserve live config and Karabiner during app replacement, and require Ethan's visual comparison before describing 50% as a perceptual match.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan wanted the passive Default-map reminder to behave like an on-demand reference HUD: stay open until explicitly toggled off and appear on every connected display.
**Symptom:** The reminder auto-hid after six seconds and `AppKitModeHUDPresenter` owned only one `HUDPanel`, positioned on the configured pointer or main screen. Looking at another display could therefore lose the reference even while the app and input route were healthy.
**Root cause:** Gesture lifetime and display placement were hard-coded as toast behavior. The reusable snapshot did not express whether a presentation belonged on one target display or all displays, and the presenter had no display-change reconciliation.
**Fix:** Treat a second valid top-left double-click as the explicit hide action and use zero `displayDuration` for persistent presentation. Add `ModeHUDSnapshot.showsOnAllDisplays`; for the Default map, maintain one shared-model, non-activating `HUDPanel` per `NSScreen`, and reconcile panels when macOS reports changed screen parameters. At this stage runtime modes retained their configured target display; Ethan later broadened every reusable mode legend to all displays, as recorded in the newer learning above. The installed build showed three correctly placed panels for three connected displays for more than 40 seconds, then removed all three on the next double-click.
**Guard:** Pin persistent, second-double-click, cross-mouse hide, legacy positive auto-hide, and all-display snapshot behavior in tests. Preserve a separate panel/hosting view per display, keep every panel click-through and non-activating, and remove stale panels after display changes. Only broaden runtime modes when Ethan asks; he later did, so the newer universal mode-HUD rule above is authoritative.
**Status:** Historical gesture contract only. The all-display presenter remains valid, but the current Default toggle is one press on cell 10 and each source owns an independent legend; cell 12 opens Utility immediately and active modes exit through cell 10.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan required both mice to be maximum solid white whenever no runtime mode is active, instead of falling back to each vendor's rainbow effect.
**Symptom:** Colour Proof could change both mice, but exit cleared the Corsair shared layer and sent Razer Spectrum Cycling, so the ordinary state became rainbow again.
**Root cause:** The code used one `nil` meaning for two different lifecycle events: clearing a mode and relinquishing hardware ownership. The Razer controller also lived inside Colour Proof startup even though the idle baseline is an app-lifetime responsibility.
**Fix:** Give the Corsair coordinator an explicit full-white idle frame and the Razer vendor controller an explicit full-white `NOSTORE` custom frame. Mode or alert colours override white; clearing them restores white without releasing either controller. Start Razer lighting independently of Colour Proof, reassert both baselines after wake, and reserve Corsair layer release plus Razer Spectrum restore for true sleep or app teardown. Ethan physically accepted instant Razer mode colours and maximum-white idle on both mice; the installed app remains the runtime requirement.
**Guard:** Keep mode clear, device/session recovery, and process teardown as separate states. Tests must prove mode exit writes white with zero release calls, reconnect/wake restores the desired baseline, Razer custom mode activates once per open handle, and true teardown remains idempotent and restores vendor ownership. Never turn idle white into an iCUE profile, Razer onboard write, `VARSTORE` packet, or second button-mapping source of truth.
---

---
**Date:** 2026-08-11
**Trigger:** Ethan wanted the shared physical top-left cell to keep its ordinary single-click behavior but show the default button map on a double-click from either exact mouse.
**Symptom:** Treating both mice as one raw key stream could combine a Corsair click with a Razer click, leak Razer's ordinary `0`, or require routing Corsair side 12 through Karabiner and iCUE at the same time. Entering multi-tap on the first Corsair click also made the second click exit a mode instead of showing a passive reminder.
**Root cause:** The gesture and the device adapters are separate responsibilities. Corsair already exposes exact raw `CMKI_12` events through iCUE, while Razer needs an exact-device Karabiner user command; double-click classification must be keyed by mouse source and must defer the existing single action for one bounded decision window.
**Fix:** Feed both adapters into one source-keyed `DefaultMapHintCoordinator`. Delay only inactive Corsair single-click entry for 340 ms, keep one Razer click inert, show the reusable non-activating `ModeHUDSnapshot` for six seconds on two same-source clicks, and cancel pending or visible hints whenever another runtime mode owns the grid. Keep Colour Proof's active lease ahead of the base Razer rule so cell 12 still selects its mode action.
**Guard:** Pin same-source, cross-source, expired-window, cancellation, auto-hide, inactive-only, exact-device payload and no-key-leak behavior in tests. Never duplicate one physical Corsair press through both raw iCUE and Karabiner, never let two mice complete one gesture, and represent passive reminders with no selected cell or lighting state so they cannot look like a latched mode. Ship the feature flag default-off until the matching app and generated Karabiner replacement are separately authorized; otherwise an unrelated shared-worktree app install can activate the Corsair half early.
**Status:** Historical prototype only. The accepted Default legend is a one-click exact-device Karabiner command on cell 3 and uses no double-click decision window.
---

---
**Date:** 2026-08-11
**Trigger:** The installed colour-proof app received a Razer mode command while the separate red/green doctor held the exact USB device open.
**Symptom:** Instead of reporting that USB was busy, Agentic Mouse crashed on the main thread with `Swift runtime failure: Negative value is not representable` in `RazerVendorUSBTransport.open()`.
**Root cause:** The `switch` converted `kIOReturnNotFound` with `UInt32(kIOReturnNotFound)`. IOKit constants can import as negative signed values, and Swift evaluates that trapping case expression even when the actual status is another error such as exclusive access.
**Fix:** Compare the status with `Int32(truncatingIfNeeded: kIOReturnNotFound)`, which preserves the IOKit bit pattern without a checked signed-to-unsigned conversion. Keep the controller fail-closed so an unavailable lighting transport never prevents the HUD from opening.
**Guard:** Source tests must reject direct `UInt32(kIOReturn...)` conversions in the real transport. Exercise the installed app with the USB device intentionally unavailable and prove the process and HUD survive; optional RGB failure must never terminate the authoritative mode UI.
---

---
**Date:** 2026-08-10
**Trigger:** Windows Dynamic Lighting visibly accepted commands for the exact Naga but did not change its LEDs, while Synapse Static immediately changed the physical mouse to green and red.
**Symptom:** The advertised standard LampArray appeared valid on both macOS and Windows, yet only Razer's own application could control the lighting. Installing a capture driver looked like the next way to discover Synapse's commands.
**Root cause:** This unit's standard LampArray is firmware-inert even though the descriptor and Windows device tile exist. Its working lighting path is Razer's acknowledged vendor protocol. Current OpenRazer source already documents PID `008d` as a three-zone device using 90-byte extended-matrix reports with transaction ID `0x1f`; current `librazermacos` supplies the established macOS USB control-transfer transport but omits this PID from several static-effect switch tables.
**Fix:** Retire LampArray as a runtime target. Reimplement the documented vendor frame cleanly in Swift, keep runtime output `NOSTORE`, validate every SET_REPORT with its matching GET_REPORT status, retry only `busy`, and restore Spectrum Cycling across scroll-wheel, logo, and thumb-grid zones after exit or partial failure. Use the narrow macOS USB-device shim only for exact `1532:008d`; do not detach or seize an input interface.
**Guard:** A descriptor, OS settings tile, or successful host call never proves physical LED acceptance. Prefer exact open-source protocol evidence and hardware-free packet vectors before capture. Do not install USBPcap/Wireshark unless the exact acknowledged command is rejected or physically contradicted; never guess subsequent packets after `not supported`, and require a separately described/approved solid-green-plus-spectrum physical test before wiring the vendor controller into the running app.
---

---
**Date:** 2026-08-10
**Trigger:** Ethan expected the floating mode legend to remain visible until he explicitly exited, but later found it absent.
**Symptom:** The installed helper process was no longer running, so Karabiner still consumed and routed the entry button but no receiver existed to draw the HUD. Even while running, the colour proof also had a 30-second idle exit and five-minute absolute limit that contradicted the requested persistent mode.
**Root cause:** Karabiner can own exact-device input routing and an expiring variable lease, but it cannot render AppKit UI or control iCUE/HID LampArray output. Those outputs require the lightweight Agentic Mouse process. The original demonstration defaults also treated automatic timeout as a safety requirement instead of separating user-visible mode lifetime from crash-safe routing lifetime.
**Fix:** Keep Agentic Mouse running whenever runtime HUD or RGB is wanted, and default both colour-proof timeouts to zero so the mode remains until the entry cell explicitly exits. Continue renewing only a short Karabiner lease so a missing process restores ordinary mappings automatically.
**Guard:** Explain the runtime split plainly: Karabiner routes buttons; Agentic Mouse receives commands, draws the HUD, and drives lighting. Preserve teardown on explicit exit, sleep, active-device loss, lease failure, and app shutdown. Test that a full day of simulated time does not hide a zero-timeout HUD, and never mistake a generated Karabiner rule for a self-contained HUD/RGB runtime.
---

---
**Date:** 2026-08-10
**Trigger:** The exact Razer Naga stayed on its autonomous rainbow while both mice successfully drove Agentic Mouse's HUD and the Corsair colour layer.
**Symptom:** Exact-device Karabiner input and shared mode state worked, but solid red, a deliberately distinctive three-zone pattern, and a five-minute red/off strobe all left the Razer on its ordinary smooth rainbow even though every macOS `IOHIDDeviceSetReport` call returned success.
**Root cause:** Input transport and lighting transport are separate interfaces, and successful HID delivery is not physical LED acceptance. The exact `1532:008d` composite advertises an Apple-owned standard LampArray whose report 3 correctly cycles lamp IDs `1, 2, 0` and marks all three programmable, but report 6 (`AutonomousMode`) is not implemented: an initial read returns report-1 data, and a two-byte read after report 3 returns `[03 00]`, echoing the last valid response. Without a working autonomous-mode control, the firmware rainbow continues to own the LEDs and report-5 colour frames never become visible.
**Fix:** Withdraw the standard macOS LampArray adapter as an available runtime target and keep the universal twelve-cell HUD authoritative. Preserve the exact-interface code only as a fail-closed diagnostic until a reference Windows test distinguishes firmware-level LampArray failure from a Mac-specific sequencing issue. Test Windows Dynamic Lighting with Synapse stopped, then Razer Synapse/Chroma Studio with a static colour; only a physically visible result can select the next architecture.
**Guard:** Never promote `kIOReturnSuccess`, a matching descriptor, programmable lamp attributes, generated reports, or hardware-free tests to physical lighting acceptance. Do not install or enable the Razer adapter by default, send more guessed feature reports, or move to the vendor protocol without a separately reviewed exact-device protocol, recovery plan, macOS heads-up, and Ethan's approval. Corsair/Razer result status stays independent, and the HUD remains the reliable mode reference when either RGB path is unavailable.
---

---
**Date:** 2026-08-10
**Trigger:** Ethan physically rejected two increasingly complex Switch App rules, then challenged the assumption that Karabiner could not express the ordinary press-hold-release lifecycle itself.
**Symptom:** Sticky Command failed, and the replacement `left_command` plus delayed Tab produced `Command down/up`, `Tab down/up`, then another `Command down/up`. A proposed Agentic Mouse CGEvent state machine added Accessibility, IPC, watchdog and login-item complexity for a common native remapping behavior.
**Root cause:** Karabiner releases non-final ordinary `to` events immediately, but preserves the final repeat-enabled event until the physical source releases. The failed rules put Command before Tab or moved Tab outside that useful ordering. The investigation did not first search for the established reversed composition.
**Fix:** Emit one self-contained `{ "key_code": "tab", "modifiers": ["left_command"], "repeat": false }` first, followed by `{ "key_code": "left_command", "repeat": true }` last. Karabiner sends Command-Tab once, then keeps the final Command held until button 2 is released. On 10 August Ethan physically confirmed the installed exact-device Corsair and Razer rules open and hold the native switcher correctly. Remove the unnecessary Agentic Mouse Switch App command receiver and CGEvent state machine; keep Agentic Mouse only for its real runtime features.
**Guard:** Before adding a privileged app, shell command or custom event state machine for a common Karabiner behavior, search the official lifecycle documentation, inspect the event-sender ordering, and look for a working public composition. Pin the native event order in generator tests, preserve exact-device scoping, and still require physical acceptance; generation and lint alone do not prove the interaction.
---

---
**Date:** 2026-08-10
**Trigger:** Ethan noticed that the installed shared map and interactive guide had reverted to an older side-button layout.
**Symptom:** The generated bases put VoiceInk++ on Corsair side 4 and horizontal scrolling on sides 7/10, even though Ethan's later hands-on setup used sides 1/4 for horizontal scrolling and the separate top DPI control for VoiceInk++.
**Root cause:** The implementation treated the 6 August desired-state handoff as newer authority than the later, complete pre-removal iCUE export. Some saved assignment names were stale as well, so reading labels instead of the bound action payloads compounded the drift.
**Fix:** Parse the actual action payloads from the last complete, hash-verified vendor-profile export and reconcile them with later direct user corrections. The recovered global map uses 1/4 for horizontal left/right, 5/8 for Forward/Back, 6/9 for Next/Previous Track, top DPI for VoiceInk++, 2 for Switch App, 12 for multi-tap, and leaves 3/7/10/11 spare.
**Guard:** Rank evidence by timestamp and class: the latest verified hardware/profile state plus later direct user corrections outrank an older desired-state summary. Never treat an assignment label as its payload, and suspend physical semantic acceptance whenever the map under test is discovered to be stale.
---

---
**Date:** 2026-08-10
**Trigger:** One first-iteration colour demonstration needed to work from both exact mice without making Agentic Mouse a second Razer mapping or HID owner.
**Symptom:** A process-local mode flag could not identify which exact mouse and physical cell Karabiner had consumed, while a permanent Karabiner variable could strand the ordinary side-button actions after an app crash.
**Root cause:** Runtime mode state, exact-device ingress, physical-cell identity, ordinary semantic actions, and optional hardware lighting are separate responsibilities. Printed Razer numbers also do not identify the same physical positions as the Corsair numbers.
**Fix:** Generate exact-device `send_user_command` payloads from the existing physical binding crosswalk, render one universal non-activating HUD, and treat Corsair shared RGB as an optional output adapter. Generate the mode plus gated ordinary rules as one complete replacement artifact, separate from the ungated ordinary artifact. Let the app renew only a short absolute-expiry lease; entry gets a 1.2-second bootstrap and exit clears it immediately. Serialize `karabiner_cli` writes on a background queue so the two-second heartbeat never blocks AppKit, and report only failures from the currently active lease generation. Repeating a failed Corsair colour must retry the physical write rather than treating the desired frame as proof of success.
**Guard:** Pin the 12-colour palette, both 12-cell crosswalks, exact device conditions, rule order, ordinary-action exclusions, timeouts, and teardown paths in tests. Directly integration-test datagram delivery, owned-socket cleanup, and refusal to unlink a foreign receiver socket. The ordinary install artifact must contain zero mode expressions and zero user commands; never enable it alongside the complete colour-proof replacement. Keep Razer runtime RGB unavailable until an exact supported protocol is proven, and never promote generated/linted rules or simulated iCUE frames to physical acceptance. A free-looking entry cell must also be checked against the last verified vendor-profile export: Corsair side 1 was Tilt Left, so the first C1/R3 candidate was withdrawn. On 10 August Ethan accepted C3/Razer printed 1, the complete proof replacement and updated app became live, and a controlled command proved enter/select/exit plus lighting release; physical button acceptance remains a separate final boundary.
---

---
**Date:** 2026-08-09
**Trigger:** The exact-device Corsair wheel rule was installed correctly, but clean EventViewer presses still appeared as raw `pointing_button: button3` instead of Play/Pause.
**Symptom:** The generated/live manipulator matched the connected Corsair pointing interface `6940:11008`, yet the rule never ran.
**Root cause:** Karabiner Devices had **Modify events** off for the physical Corsair pointing interface. Exact `device_if` matching controls scope only after Karabiner is allowed to modify that interface.
**Fix:** Back up the entire live configuration, enable **Modify events** only for the physical `6940:11008` pointing row, and canonically compare the result. Karabiner added exactly one device record with `ignore: false`; no rule or unrelated profile state changed.
**Guard:** Before physically testing any exact-pointing-device rule, verify both the rule condition and the Devices-page switch. Do not enable the vendor virtual pointing interface as a substitute, and do not call the semantic output accepted until a clean post-enable physical press is captured.
---

---
**Date:** 2026-08-09
**Trigger:** Ethan removed the current VS Code behavioral differences and moved both mice's wheel Play/Pause semantics into Karabiner.
**Symptom:** Full app-specific copies forced the same baseline action to be edited twice and could drift, while iCUE-owned wheel media assignments prevented the two mice from sharing one semantic source.
**Root cause:** A Karabiner rule without a frontmost-application condition already applies everywhere; cloning the full base is not inheritance. A wheel can likewise remain an ordinary device-specific middle-click input while Karabiner supplies one shared media output.
**Fix:** Keep one unfiltered base rule per exact device. Add an app-specific rule only for a deliberately overridden transport, paired with `frontmost_application_unless` on that one base binding. Bind each exact pointing device's `button3` to the shared `play-pause-current-media` action and leave the vendor wheel at its default middle-click source.
**Guard:** Generator tests require exactly two global Agentic Mouse rules, no frontmost-application conditions, one binding per side cell, and one exact-device wheel binding per mouse. Before a live replacement, back up the entire Karabiner configuration and prove every unrelated rule and profile field is unchanged.
---

---
**Date:** 2026-08-09
**Trigger:** Building an interactive map that explains one shared action layout across the oppositely numbered Corsair and left-handed Razer grids.
**Symptom:** A flat button table can make matching printed numbers look authoritative and can hide whether a Karabiner action emits a mouse, media, scroll, or keyboard event.
**Root cause:** Physical cell, device-local raw transport, shared semantic action, and emitted output type are four separate facts; collapsing them into one label makes the cross-device map misleading.
**Fix:** Key the visualizer by the authoritative physical-cell crosswalk, show both device transports and the literal output type, and highlight the two corresponding cells together. Keep configured state and physical acceptance stated separately. Label Normal/VS Code controls as previews of the same unfiltered base until a deliberately selected override exists. Keep the preview query parameter synchronized when the layer changes so reload and shared links preserve the visible state.
**Guard:** Validate all twelve visual pairs against `Karabiner/bindings/bindings.json`, inspect the installed exact-device rules for native output claims, and test desktop, mobile, keyboard, layer-switch plus reload, grid-key, and hover/focus tooltip interactions before publishing the page.
---

---
**Date:** 2026-08-09
**Trigger:** Ethan chose the Razer's separately captured lower DPI control as a second ergonomic VoiceInk++ trigger without changing the mirrored twelve-cell grid.
**Symptom:** Treating only the grid as shareable would leave the proven F22 transport unused, while mapping an unscoped F22 could affect an unrelated keyboard.
**Root cause:** The Naga onboard profile exposes DPI Down as a normal F22 keyboard transport; its semantic meaning is supplied later by Karabiner, not by the sensor or Synapse on macOS.
**Fix:** Bind F22 to `toggle-voiceink-speech-to-text` inside `Agentic Mouse — Razer base layer`, scoped to exact keyboard device `5426:141`. Leave F21 unchanged and keep this extra control independent of the side-grid crosswalk.
**Guard:** Pin the F22 source, VoiceInk action, and exact device condition in generator tests. Treat generated and installed state as implemented until a physical lower-DPI press proves VoiceInk++ toggles.
---

---
**Date:** 2026-08-09
**Trigger:** Extending the verified Corsair semantic map to the left-handed Razer Naga without reversing physical positions.
**Symptom:** Reusing the same printed side-button numbers would assign several actions to the wrong physical cells because the Corsair and left-handed Razer grids number corresponding columns in opposite directions.
**Root cause:** Printed labels are device-local transports, not the shared semantic identity. The Razer emits onboard main-row `1–9`, `0`, `hyphen`, and `equal_sign` from exact device `1532:008d`, while the Corsair emits keypad transports from `6940:65535`.
**Fix:** Generate separate exact-device adapters that inline the same action sources and map by the authoritative crosswalk: `C3↔R1`, `C2↔R2`, `C1↔R3`; `C6↔R4`, `C5↔R5`, `C4↔R6`; `C9↔R7`, `C8↔R8`, `C7↔R9`; `C12↔R10`, `C11↔R11`, `C10↔R12`. Each current adapter has twelve side-cell manipulators plus an exact-device wheel binding; the Razer base also has its F22 VoiceInk control.
**Guard:** Generator tests pin both namespaces, both exact device identities, and every Razer side's semantic action list. Install the Razer rules only after the returned exact device and ordered transports are physically captured. On 9 August that gate passed and the two exact-device Razer rules became live, but generated, linted, or installed still does not equal physical semantic acceptance.
---

---
**Date:** 2026-08-06
**Trigger:** A live iCUE audit disagreed with the repository's authoritative-intent map.
**Symptom:** The saved Normal and VS Code profiles still bound `Speech to text` to the top DPI toggle, had no assignment on side button 4, and kept button 11 as an empty keystroke even though the project record described the newer target map.
**Root cause:** The project mapping is a desired-state/verifier record; it does not configure iCUE, and earlier task summaries treated desired state as if it were saved live state.
**Fix:** Keep intended and observed mappings separate. Reconcile changes visibly through iCUE, then inspect the saved result read-only and perform a physical test before describing an assignment as live.
**Guard:** Every mouse handoff must name the evidence class for each claim: intended in source, saved in iCUE, observed in EventViewer, or physically proven. Never promote one class to another without evidence.
---

---
**Date:** 2026-08-06
**Trigger:** Computer Use attempted to record F16 in an iCUE keystroke field for button 11.
**Symptom:** The automation call succeeded, but iCUE visibly saved `Enter`, not F16.
**Root cause:** Synthetic high-function-key injection is not a trustworthy stand-in for a physical key capture in this iCUE/macOS path.
**Fix:** Clear the incorrect assignment and use either physical capture or another supported transport route.
**Guard:** After any automated key capture, verify the exact key displayed in iCUE and the emitted event in Karabiner-EventViewer before adding downstream rules.
---

---
**Date:** 2026-08-06
**Trigger:** The VS Code iCUE profile did not retain newer base-profile assignments such as Switch App.
**Symptom:** Buttons that worked in the Normal profile were missing or stale after VS Code became frontmost.
**Root cause:** iCUE profile duplication copies the current state once; linked profiles do not inherit later edits from their source profile.
**Fix:** Duplicate the complete Normal profile before adding app-specific overrides, then use iCUE's Assignments Library to mirror later baseline actions into every affected profile.
**Guard:** Treat each linked profile as an independent snapshot and verify all baseline-intent buttons after every profile-specific edit.
---

---
**Date:** 2026-08-06
**Trigger:** Mouse button 10 staged the current VS Code file but did not move to the next changed file.
**Symptom:** The Scimitar's F18 action behaved differently from Better Git's keyboard stage-and-advance action.
**Root cause:** VS Code user keybindings mapped F18 to `better-git-vscode.stage-current-file`, which intentionally stages without navigation.
**Fix:** Bind F18 to `better-git-vscode.stage-and-next-changed-file` and keep the Agentic Mouse mapping record explicit about the advancing semantic.
**Guard:** `NormalMappingTests.testVsCodeBetterGitBindings` pins the exact F18 command identifier; the live keybinding and a physical stage-and-next test remain separate verification boundaries.
---

---
**Date:** 2026-08-06
**Trigger:** Musixmatch needed a mouse control for whole-song Play/Pause without sending `Tab` on unrelated Chrome pages.
**Symptom:** The active Musixmatch Pro session was an ordinary tab in the main Google Chrome process, and no Musixmatch `.app` bundle or app-shim process existed for iCUE to target.
**Root cause:** iCUE app-linked profiles distinguish macOS applications, not URLs inside one browser application.
**Fix:** Stop before changing iCUE. Prefer a tiny local Chrome extension that matches only `https://pro.musixmatch.com/*`, accepts one EventViewer-proven unique transport from a genuinely free button, and directly activates the live-verified whole-song semantic control. Button 2 remains an ergonomic proposal, not a proven free control. Keep a dedicated web-app bundle only as the fallback if exact-origin fail-closed behaviour cannot be proven.
**Guard:** Never bind a site-only shortcut or `Tab` to all of Chrome. Require a trusted physical transport, refuse absent or ambiguous controls, test playback across a lyric-line boundary, and negative-test the same button on an unrelated Chrome tab before calling the route live.
---

---
**Date:** 2026-08-07
**Trigger:** Another device's configuration was added to Agentic Mouse's public scope even though the app implements only Corsair runtime features.
**Symptom:** The project appeared to own device configuration it neither reads nor writes, while its real iCUE and multi-tap boundaries became less clear.
**Root cause:** Cross-device coordination was confused with application ownership.
**Fix:** Keep device configuration ownership outside the app runtime. iCUE owns Scimitar hardware settings and the Naga onboard profile owns its hardware transports; Agentic Mouse must not pretend to read or write either device profile.
**Guard:** Do not add another device's live configuration, setup record or hidden synchronization path merely because a shared shortcut exists. The later approved shared semantic source/build tree is allowed precisely because physical bindings remain separate and empty until explicitly chosen.
---

---
**Date:** 2026-08-07
**Trigger:** Ethan retired Philips Hue-to-mouse mirroring and asked whether user-defined runtime mode colours were genuinely supported on macOS.
**Symptom:** Hue remained enabled in both preserved helper configs, while the repository's generic shared-lighting layer could be mistaken for a supported Mural/profile API.
**Root cause:** The product direction and the platform support boundary had diverged from the implementation. Corsair's public iCUE SDK reference still lists Windows requirements; the macOS app's bundled SDK library and approval UI prove a technical ABI exists, not that arbitrary macOS integration or Mural image switching is publicly supported.
**Fix:** Disable Hue in both live helper configs while preserving the Keychain credentials, remove the Hue runtime/configuration/UI/network code, and keep only explicit mode/alert colours that release back to ordinary iCUE lighting when inactive.
**Guard:** iCUE remains the single owner of baseline profiles, Device Memory Mode, hardware lighting and Murals. Treat Agentic Mouse runtime colours as experimental shared-layer output on the two audited Scimitar zones until Corsair documents macOS support and Ethan explicitly approves a guarded physical write/release test. Never use private iCUE files or a Mural-file replacement hack as a runtime-mode source of truth.
---

---
**Date:** 2026-08-07
**Trigger:** Ethan explicitly chose Agentic Mouse as the source-and-build home for a shared Corsair/Razer Karabiner action architecture while deferring every physical binding.
**Symptom:** The earlier Corsair-only repository rule treated shareable semantic source as if it were a second Razer device configuration, leaving no clean home for one-file-per-action definitions or deterministic Karabiner generation.
**Root cause:** Device transport ownership, live mapping ownership, and source-code ownership were collapsed into one boundary.
**Fix:** Keep iCUE and the Naga onboard profile responsible for hardware transports, Karabiner responsible for enabled exact-device mappings, and Agentic Mouse responsible for the named action catalog and generator. Generate a valid empty-rules artifact until approved physical bindings exist.
**Guard:** Keep actions and bindings in separate source trees; require a top-of-file behavior comment and stable action ID; fail generation on unknown actions or missing device-scoped bindings; never install generated output or choose a physical cell merely because the source builds.
---

---
**Date:** 2026-08-08
**Trigger:** The guarded Corsair transport pilot replaced a side-button Keystroke assignment with a Keyboard Remap through iCUE 5.49.34 on macOS.
**Symptom:** Activating the Keyboard option through its Accessibility checkbox made the tile look selected, but the editor still said `Remap: Keystroke`; selecting a NumKeyboard checkbox through Accessibility could also look correct until the assignment was reopened, when the target disappeared.
**Root cause:** These iCUE QML controls do not reliably commit assignment-type or key-target changes through their exposed checkbox actions alone.
**Fix:** Click the visible centre of the Keyboard tile, require the editor heading to change to `Remap: Keyboard`, choose the visible NumKeyboard key with a direct UI click, reselect the physical source cell, then switch away and reopen the assignment. Re-open Advanced and verify both `Retain Original Key Output` and `Imitate Holding Key` explicitly rather than assuming their values.
**Guard:** A highlighted assignment-type tile or key is not proof that iCUE saved the action. Capture the reopened heading, exact persisted NumKeyboard selection, advanced switches, and a clean EventViewer down/up cycle before installing any downstream Karabiner binding.
---
**Date:** 2026-08-12
**Trigger:** The running Agentic Mouse menu reported Accessibility unavailable immediately after an otherwise valid rebuilt app was installed, while the separately launched doctor process reported itself trusted.
**Symptom:** Multi-tap and Accessibility-backed Codex actions stopped working after each replacement, repeatedly sending Ethan back to the Accessibility pane.
**Root cause:** `package-app.sh` always ad-hoc signed the bundle. Its designated requirement was the build-specific CDHash, so every rebuilt executable was a new TCC identity even though the bundle id and `/Applications/AgenticMouse.app` path stayed unchanged.
**Fix:** Let packaging accept `CODE_SIGN_IDENTITY` and use Ethan's stable Developer ID identity for every installed build. Keep the portable default ad-hoc only for uninstalled development artifacts. Grant the stable signed app once through System Settings.
**Guard:** Before any installed replacement, verify the certificate-backed designated requirement and use the same identity, bundle id, and path. Packaging must fail closed when signing or signature verification fails; a warning followed by a usable-looking bundle can otherwise reinstall the exact regression. Never reset TCC, edit its database, use `sfltool`, or install an ad-hoc build over the trusted app.
---
**Date:** 2026-08-14
**Trigger:** Ethan wanted either Razer DPI button to start or stop VoiceInk++ without a simultaneous two-button release toggling twice.
**Symptom:** The Naga already exposed upper F21 and lower F22 lifecycles, but only F22 had an unlocked exact-device semantic binding; F21 was consumed only by the locked-session sink.
**Root cause:** The earlier implementation treated F22 as a special extra trigger instead of recognizing both DPI transports as equivalent inputs to one existing VoiceInk++ primary action. Once Karabiner exclusively owns the mouse keyboard interfaces, VoiceInk++ receives only the normalized Primary chord and cannot recover whether F19, F21, or F22 produced it.
**Fix:** Bind both exact-device F21 and F22 to the same release-only VoiceInk++ action. Let VoiceInk++ coalesce only a second complete Primary chord arriving within 90 ms, before its existing gesture classifier can treat that duplicate as startup cancellation or pause. Keep later deliberate double-click pause and triple-click clipboard gestures intact.
**Guard:** Pin both exact transports, identical release output, exact device conditions, lock gating, and locked-session consumption in generator tests. Never restore the rejected 500 ms blanket cooldown or raw-HID source sniffing while Karabiner owns the interfaces. Physically prove each button alone and both released together before accepting the live behavior.
---

---
**Date:** 2026-08-24
**Trigger:** Ethan asked app-specific mode identity to reflect the real app icon without making HUD refreshes compute-heavy, and reported that the trigger-card artwork was too blurred.
**Symptom:** Configured apps used manually chosen static accents even though the UI already resolved their real installed icons; automatic and manual journeys could also resolve the same icon through different identities, and a 12-point blur smeared recognizable icon structure.
**Root cause:** Icon resolution was presentation-only and cached by the input identity tuple, while mode definitions and mouse lighting were created earlier in `ScimitarKit` from static colours. A raw average was not suitable because transparent padding and white icon plates dominate many macOS icons.
**Fix:** Share one AppKit icon/style provider across both source HUDs and mode-definition resolution. Resolve to the exact `.app` path, rasterize only 32 × 32 pixels on the first cache miss, choose the strongest populated chromatic cluster, normalize it to a legible saturated mode accent, and use a bounded grey for truly neutral icons. Feed that accent through the existing app definition so it drives the panel/perimeter, navigation card, and mouse lighting while semantic action-family fills remain unchanged. Cache both icon and colour in memory by resolved app path, and reduce the trigger artwork to an 8-point blur at 1.14× scale.
**Guard:** Automatic frontmost and manual Choose App journeys must use the same dynamic definition source and path cache. Never persist icon bytes or derived colours, sample on every redraw, flatten semantic action colours, spread artwork across a child app page, or claim the look physically accepted before Ethan checks the installed HUD.
---
---
**Date:** 2026-08-25
**Trigger:** The top-level YouTube button needed a plain-click rewind while retaining its held-wheel scrub gesture.
**Symptom:** The shared cell-6 transport exposed press, wheel, and release, but release always only disarmed the wheel chord, so a wheel-free click did nothing.
**Root cause:** The wheel state machine discarded the completed hold without reporting whether any scroll input occurred during that exact source lifetime.
**Fix:** Return a completed release record, mark every armed source after any nonzero vertical wheel input, and rewind five seconds only when the released control is YouTube Scrub and that record is still wheel-free. Keep accepted wheel ratchets on the existing ±5-second VoiceInk route.
**Guard:** Duplicate presses must not reset the wheel-seen latch. Filtered, phased, ambiguous, and failed wheel paths must suppress the release click, while stale releases, lock, sleep, reload, source clear, and teardown must never emit a rewind.
---

---
**Date:** 2026-08-25
**Trigger:** Ethan reported that Utility Zoom ran opposite the standard computer wheel convention.
**Symptom:** Physical wheel up zoomed out and wheel down zoomed in.
**Root cause:** Zoom inherited the earlier shared physical-polarity choice even though zoom direction should follow the conventional wheel metaphor.
**Fix:** Map physical wheel up to Zoom In and wheel down to Zoom Out on both mice.
**Guard:** Keep the change local to Zoom. Never flip Brightness, Spaces, Horizontal Scroll, Clipboard, YouTube, or another wheel family with it, and pin Zoom independently in resolver and HUD-feedback tests.
---

---
**Date:** 2026-08-26
**Trigger:** Ethan asked to switch the tab-wheel direction in Chrome mode.
**Symptom:** Chrome mode used wheel up for Next Tab and wheel down for Previous Tab, opposite Ethan's preferred navigation gesture.
**Root cause:** Chrome Tabs inherited the earlier right/forward held-wheel convention even though its direction is an independent app-specific preference.
**Fix:** Reverse only Chrome Tabs: wheel up selects Previous Tab and wheel down selects Next Tab on both mice. Derive footer feedback from `chromeTabAction(for:)` so the displayed result cannot drift from dispatch.
**Guard:** Keep this reversal local to Chrome Tabs. Do not flip Horizontal Scroll, YouTube Scrub, Spaces, Cursor History, Codex Chats Selection, or another wheel family, and pin the Chrome resolver and footer feedback together.
---

---
**Date:** 2026-08-27
**Trigger:** Cursor History closed VS Code mode immediately after its first wheel ratchet.
**Symptom:** The direct VS Code command ran, then the HUD and mode disappeared as the runtime supervisor relaunched Agentic Mouse.
**Root cause:** `NSWorkspace.open` delivered its completion on LaunchServices' private open queue. The completion flashed wheel feedback through `AppKitModeHUDPresenter`, which ran SwiftUI/AppKit layout off the main thread and aborted in `NSISEngine`.
**Fix:** Make `VSCodeCommandBridge` return every asynchronous URL-open result on the main queue before logging or touching the HUD.
**Guard:** Test an injected URL opener that completes from a background queue and require the bridge's public completion to run on the main thread. When a mode disappears after an otherwise successful action, inspect crash reports and supervisor/process start times before blaming wheel or focus state.
**Verification:** Both installed v1.0.133 crash reports from 17:29 showed the same LaunchServices completion → HUD feedback → `AppKitModeHUDPresenter.position` → `NSISEngine` abort. The focused bridge suite passed six tests, including a background-queue completion, and the complete clean gate passed 654 Swift tests, six Musixmatch extension tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness and lint, packaging/version contracts, runtime-supervisor packaging, shell syntax, and diff hygiene. Developer-ID-signed Agentic Mouse v1.0.137 (build 143) is installed as main PID 50371 with executable SHA-256 `d128c25b565ca96cab7f4cb184b217acb2d3f1373073d4dbdd7f4da8fc6af67a`, CDHash `e138323e862219fb886d32b83747b7bc6c35db27`, Team ID `T34G959ZG8`, Accessibility trusted, iCUE connected, and exact ownership of the mode-0600 Karabiner command socket. Its matching signed runtime supervisor runs as PID 50410. The embedded iCUE SDK, live Agentic Mouse configuration, live Karabiner configuration, and VS Code keybindings remain byte-identical at SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`, `aa1499d88bd34875dc11f9a2873165d09cd2323c590126f425da4fd72e3189be`, `b8a0048a76dda9aa03e38aeb538da4346d465428d078f7eeca7593c264698bbd`, and `8d23c9fae7eb21104cda9203be4b95e2cebacfb08e708f806977dcb3720b60aa`. No new crash report appeared after installation. The exact prior apps remain recoverable under `Rollbacks/` and Trash. Literal physical Cursor History acceptance remains Ethan-owned: enter VS Code mode on either mouse, hold Cursor History, and perform several wheel ratchets in both directions; the mode and HUD must stay open while cursor history moves.
---

---
**Date:** 2026-08-27
**Trigger:** After an installed replacement, Agentic Mouse logged successful legend commands and direct window captures showed fully rendered panels, but no legend appeared in full-display screenshots.
**Symptom:** The signed runtime, command socket, Accessibility permission, iCUE connection, HUD models, and panels were healthy, yet every visible display omitted the legend until a later launch-path fix.
**Root cause:** The install workflow relaunched the LSUIElement app with `open -gj`; `-j` asks LaunchServices to launch the app hidden, so macOS suppressed its fully rendered panel windows. The earlier conclusion that cached panels were stranded only on stale Spaces or app window sets was incomplete. A temporary panel probe showed every tested collection-behavior variant on current displays when its process was not launched hidden.
**Fix:** Call `NSApp.unhideWithoutActivation()` immediately after setting the accessory activation policy so even a hidden background launch can present the HUD without activating Agentic Mouse. Keep `.canJoinAllApplications` beside `.canJoinAllSpaces` as separate system-overlay hardening, and remove the failed recreate-on-every-show workaround that introduced AppKit layout recursion.
**Guard:** Never use `open -j` to relaunch the installed Agentic Mouse. Treat AX window counts and direct window captures only as render evidence; require full-display pixel screenshots across every connected current display and visible Space, plus a real toggle, before accepting HUD visibility.
**Verification:** The final v1.0.137 app was deliberately launched through the previously failing `open -gj` route. Full-display screenshots then showed the v1.0.137 legend on all three connected displays, and Ethan physically confirmed that the legend toggle was working. The complete clean gate passed on the final source, and the live runtime remained Developer-ID signed, Accessibility trusted, iCUE connected, and supervisor-managed.
---

---
**Date:** 2026-08-28
**Trigger:** A Mini-only Spotify Song Radio investigation exposed a remote-session takeover risk before the Agentic Mouse action was physically bound.
**Symptom:** Spotify on one Mac showed a local `Play` control while its separate `Playing on …` banner proved music was still playing on another Spotify Connect device. Treating `Play` as idle would let a local Song Radio Apple Event seize that remote session.
**Root cause:** Spotify's local transport label describes what clicking the local client would do; it is not authoritative evidence about where Connect playback currently lives.
**Fix:** Before reading the current song and again immediately before the playback-changing radio command, traverse the already-running Spotify app's Accessibility tree without activating it. Refuse any `Playing on …` banner and fail closed when the read-only traversal cannot be completed.
**Guard:** Never infer local Spotify playback from the play/pause control alone. Preserve the second just-in-time check, never launch or activate Spotify merely to inspect it, and keep a missing or incomplete Accessibility result as an explicit refusal rather than a hidden fallback. A real radio transition remains unverified while the current Connect device is another Mac.
**Verification:** Commit `91d8972` is pushed to `origin/main`; the focused Song Radio suite passes ten tests, including the exact `Play` plus remote-banner near-miss, refusal before capture, and refusal when the device changes between capture and command.
---

---
**Date:** 2026-09-03
**Trigger:** Ethan wanted Chrome cell 8 to open a fixed website submenu and wanted a slightly late VS Code 8-then-7 gesture to stage instead of swallowing Enter.
**Symptom:** Chrome cell 8 still duplicated New Tab, and the one-second post-cell-8 VS Code safety window discarded cell 7 even when staging was the likely intent.
**Root cause:** Chrome had no strict cross-process website action, while the VS Code cooldown manipulator deliberately emitted no output after Next Change had already fired.
**Fix:** Add a nested Chrome websites page with strict enum-backed actions for YouTube, X, Facebook, Ethan's GitHub, LinkedIn, Gemini, and Grok. Agentic Mouse relays only that identifier to the existing media bridge; the extension owns the fixed URL allow-list and adjacent-tab creation. During the existing same-source one-second VS Code expiry, clear the expiry and emit one non-repeating F18 Stage + Next instead of Enter.
**Guard:** Never accept an arbitrary URL or restore cell 8's duplicate New Tab. The late VS Code route is one-shot: F13 has already moved to the next review position, so F18 stages from that newly displayed position and may advance again; do not describe it as staging the file that was just left.
**Verification:** The clean gate passed 704 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source/lint checks, and packaging contracts. A real isolated Chromium 150 profile opened all seven fixed URLs at consecutive indexes immediately after the active tab. Developer-ID-signed Agentic Mouse v1.0.164 (build 170) is installed with executable SHA-256 `e89ceddff9ffef9797cfb98db96b19562bf85483669248589f3179aa1ef5380d`; Accessibility, both mice, iCUE, self-recovery, and the installed Karabiner rule block are healthy. Full-display screenshots proved the Chrome websites HUD on all three current display Spaces. OBS recording PID 6842 remained unchanged. Personal Chrome's unpacked extension still requires a user-authorized reload before the new bridge command becomes live there.
---

---
**Date:** 2026-08-31
**Trigger:** Ethan requested a rekordbox-mode toggle between `Display Playlists` and `Display Spotify` while actively using rekordbox.
**Observation:** In running rekordbox 7.2.17.0303, trusted read-only Accessibility inspection exposed native deck controls but not these library-source buttons. A complete window traversal across `AXChildren`, `AXChildrenInNavigationOrder`, and `AXDisclosedRows` returned 533 unique elements without either target; direct sidebar hit-testing returned the containing `rekordbox` group. `AXEnhancedUserInterface` was already true. Neither target appeared in the inspected native View/Playlist menus or existing keyboard mappings. Both exact strings and separate on/off icon assets exist in the installed app resources.
**Boundary:** This proves the two targets were unavailable through the inspected Accessibility surface, not that every possible automation route is impossible. No click, key, Accessibility write, app restart, audio-device change, or playback command was performed. A visual icon-checked route has not been implemented or tested, and the physical cell remains unapproved.
**Guard:** Preserve the live decks and routing. Do not confuse a rendered sidebar with a pressable Accessibility target, invent a keyboard shortcut, or install a blind coordinate toggle. Before proceeding, agree the physical cell and a safe browser-view-only test; re-inspect the exact live window and confirm selected-source state rather than alternating an unobserved Boolean. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)
---

---
**Date:** 2026-09-04
**Trigger:** Ethan wanted top-level VS Code physical cells 5 then 4 to mirror the existing cells 8 then 7 Stage + Next gesture in the reverse direction.
**Fix:** Make physical cell 5 set an exact-source Previous hold marker, emit F17 only on an unconsumed release, and keep a one-second absolute expiry after release. A same-source physical-cell-4 press while held consumes the pending Previous and emits one non-repeating F19 Stage + Previous; one cell-4 press during the post-release window clears the expiry and emits the same F19 action.
**Guard:** Keep Corsair printed 4 and Razer printed 6 as the same canonical physical cell 4, and never combine holds across mice. Outside an active hold or its one-shot expiry, cell 4 must continue to arm the existing Copy / Paste wheel. A late F19 acts from the review position already reached by F17 and may move backward again; do not describe it as staging the change that was just left.
**Verification:** The focused exact-device generator tests and Default legend suite passed, and the complete clean gate passed 704 Swift tests, six Musixmatch tests, six VS Code bridge tests, 17 Karabiner generator tests, generated-source freshness, both Karabiner lints, and packaging checks. Developer-ID-signed Agentic Mouse v1.0.165 (build 171) is installed with executable SHA-256 `aa5a4fbf874bc67da1275c0ad696dad86f44c941da37fae45474f8fdb1c6255f`; its iCUE framework retains SHA-256 `48bbc94bed670d036af8e1acca0017449b36d7c6d1e15dafe0791b42b6be84fe`. The live Karabiner configuration changed deliberately from `0eaa528e9b8e91d39281255618e953ad71c9e623bee0052cfe4a556428131721` to `558cbb4039b06d5ed7c5cfd6cfbbcff3b040d6c89c166ce1882844f2dc00e253`, preserving all three non-Agentic rules. Literal physical acceptance still requires one 5-then-4 press on each mouse; the first post-launch real-input gate also remained pending at installation handoff rather than being bypassed synthetically.
---
## 2026-09-04 — Separate Default YouTube click, speed hold, and wheel intent

**Request:** Hold the shared Default YouTube button (Corsair 6 / Razer 4) for temporary 2× speed, with no five-second seek on long-hold release.

**Fix:** `YouTubeScrubHoldController` classifies the existing exact-source press/release stream at 350 ms. It shares `ChromeYouTubeSpeedHoldController`'s opaque speed lease without participating in sticky double-click detection. An ordinary long-hold release restores the exact prior playback rate. Any wheel input, including filtered or ambiguous input, ends speed before scrub/volume dispatch; same-source cell 5 inhibits speed regardless of press order. Duplicate press cannot reset the threshold. Mode change, disconnect, lock, sleep, monitor stop and teardown cancel without a rewind. A short unused click retains −5 seconds.

**Guard:** Classify release from monotonic elapsed time, not whether a timer happened to run. A busy run loop can deliver release before its due callback; that must still suppress the click. Keep both mice and both mode entry points on the same lease so one hold cannot supersede another's saved playback rate. Notification feedback says requested; it is not confirmation of actual video speed.

**Verification:** Main-source clean gate passed 722 tests and all bridge/generator/packaging checks. The isolated installation source is commit `40b61fd` (installed v1.0.165/build171) plus only this feature's source/test changes; it excludes the pending Spotify, captured-origin staging, and unrelated dirty Tracks changes. That candidate passed 715 tests and all remaining checks. Two initial runs hit different existing main-queue timing assertions in screenshot/HUD tests; a third unchanged run passed. Eleven new deterministic hold tests pass, including delayed timer delivery, duplicate press, modifier/wheel priority, two mice, teardown, and non-sticky reuse.

**Installed verification:** On Ethan's explicit restart request, the exact enabled `Quit Agentic Mouse` item was resolved under the installed PID's `AXExtrasMenuBar` and its advertised `AXPress` action invoked. Both app and supervisor exited before replacement. Stable Developer-ID v1.0.166/build172 is installed with executable SHA-256 `a3d355c4fd187d11972e76a90faaaff21f68ddf1d0f240ff132b6d0ff5b55eea`; strict signature verification passed, the new runtime owns the command socket, and its supervisor is running. Live Karabiner, app config, SDK and VS Code keybindings remain byte-identical. The old bundle is retained under ignored `Rollbacks/AgenticMouse-v1.0.165-build171-before172.app`.

## 2026-09-22 — Preserve Default YouTube 2× speed while scrubbing

Ethan wants the Default YouTube hold to remain at 2× while its wheel seeks by five seconds per ratchet. The wheel monitor's generic `onWheelInput` callback had been wired to `inhibitSpeed`, which sent the speed-hold end notification before routing every scrub. The VoiceInk bridge seek itself only changes the chosen video's `currentTime`; it does not change `playbackRate`. Remove that generic speed cancellation while preserving the wheel-used latch that suppresses click rewind on release. Keep explicit same-source cell-5 volume-modifier inhibition and final physical-release restoration. Pin both the native lease lifetime and bridge seek-with-active-lease behavior in tests. This supersedes only the older wheel-cancels-speed sentence above.

The clean native build and 824 XCTest cases passed (one skipped), as did the bridge speed-hold, seek-control and Shorts checks and the remaining extension, VS Code, Karabiner, installation, packaging and site checks. Plain `make check` still hits this Mac's known `swift test` XCTest lookup failure; supplying Xcode's framework paths and invoking the built `.xctest` runs the suite. Developer-ID-signed Agentic Mouse 1.0.225 (231) was installed with executable SHA-256 `9d9e571ed847bfe37ad7c05ac9e3cce61526d515a427602885d6ce60c45cfc2b`; the previous signed 1.0.223 (229) bundle was retained in ignored `Rollbacks/`. Runtime PID 59219 owns the installed executable and command socket, supervisor job 59226 is running, and the menu reports Accessibility granted and iCUE connected. Physical held-wheel playback acceptance remains unverified until a real mouse test.

**Visual and physical boundary:** Immediately before Quit, Ethan had closed both legends. One temporary Corsair Default legend toggle after relaunch produced a visible build172 HUD on all three full-display pixel captures; the panels were subsequently absent during the user's live use. The new Hold 2× label is readable, but the trailing Wheel text is ellipsized at the current scale. Physical playback-rate, release restoration, no-seek and wheel acceptance remain unverified; no playback command was sent during installation.

**Install lesson:** Window-only UI control returned `noWindowsAvailable` or timed out for this menu-bar-only app. The native `AXMenuBar` attribute was absent, but `AXExtrasMenuBar` contained the exact enabled Quit item. When direct Accessibility control is authorized, target that observed menu item with bounded reads; require the exact installed PID/path and unique enabled advertised action, then prove both processes exited. Do not substitute generic AppleEvent Quit or speculative supervisor kills. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

## 2026-09-04 — Swap Codex chat-wheel and microphone cells

**Request:** Swap Corsair 6 and 11 only in Codex mode. Per the shared-cell contract, this also swaps Razer printed 4 and 11.

**Mapping:** Canonical cell 6 is Chats Selection + Wheel; cell 11 is Mute / unmute voice mic. `CodexMode.chatHistoryWheelCell` feeds the wheel resolver and diagnostic cell, and the Codex HUD derives its card from that resolver. The existing 80 ms ratchet filter, direction, command transports, automatic/manual entry, and every other mode remain unchanged. Both cells already have full exact-device press/release ingress, so no live Karabiner or iCUE change is needed.

**Verification:** The full main-source gate passed 723 tests, including an added coordinator test for both mice and both entry journeys: cell 6 arms and releases only the chat wheel, and cell 11 dispatches only the microphone press while preserving the mode. The isolated installation candidate passed 716 tests and all remaining checks; it retains the installed temporary YouTube 2× feature and excludes pending Spotify, captured-origin staging, and unrelated dirty Tracks changes.

**Installed verification:** Developer-ID-signed v1.0.167/build173 is installed with executable SHA-256 `6b060680947d0906c8bf9c96cc1157a74dcca719a1a78b637925b910fbd286d8`. Strict signature verification passed; the new runtime owns the command socket and its supervisor is running. The exact Quit menu item cleanly stopped both old processes before replacement; build172 remains under ignored `Rollbacks/AgenticMouse-v1.0.166-build172-before173.app`. Live Karabiner, app config, SDK and VS Code keybindings remain byte-identical.

**Visual and physical boundary:** Full-display pixel captures on all three connected displays showed both mirrored build173 Codex HUDs: Corsair 6 / Razer 4 is Chats Selection + Wheel, and printed 11 on both is Mute / unmute voice mic. The existing chat-wheel title remains ellipsized at the current scale. The initial socket probe was rejected while the macOS session-safety gate was inactive; after its real session-active notification, HUD-only manual entry succeeded through Utility cell 2 then Codex cell 1. Both task-opened modes were closed afterward and no Agentic Mouse HUD window remained onscreen. No chat navigation, microphone action or playback command was issued, so literal physical-button acceptance remains unverified. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

## Source-generated website simulator

- The public website is built with `make site` into `.build/site`. `ShowcaseExporter` replays the real `ModePickerCoordinator` with inert adapters; it must never load machine configuration, acquire a real hardware lease, or dispatch a Mac action. Native source changes reach Pages through the push-triggered workflow. Uncommitted changes and private settings are outside that publication boundary.
- A mode graph edge must preserve automatic/manual app targeting unless the native transition changes it. The shared Chrome websites submenu can be reached through either context, so do not freeze the first graph traversal's targeting state into that node.
- Project Three.js key-face corners after updating camera matrices to size HTML hit targets. Hide those targets when the faces point away from the viewer, suppress clicks after a drag, and restore their visibility in the no-WebGL grid. Verify mode, selected control, HUD, and action feedback together when scroll previews update selection.

## Reference-modelled website hardware

- Idle motion must keep the thumb faces in view: use a small side-view arc in the controls chapter, with free slow rotation confined to the hero. Share one visibility-aware 30 fps scheduler across the three views; input pauses for six seconds, keyboard focus and a held pointer extend that pause, and resuming uses elapsed visible time with a speed ramp. Do not rebuild native HUDs per animation frame. After a drag, ease the chapter back to its side view without firing the release click. Verify both hands' projected targets across a complete cycle, plus click/focus/pause/resume behavior in Chromium. (Codex task: 01a06ee5-4aa0-7a61-a029-704e5c44a8f2)
- Fit the Naga's complete keycaps and sockets below its lowest shoulder, including their tilt and bevels. Checking only key centres left the upper row crossing the shell seam. Verify the rebuilt GLB in the default side view and after pointer rotation; preserve native printed-number metadata and projected click targets.
- 2026-09-07: macOS CI's `/bin/bash` is Bash 3.2. With `set -u`, expanding an empty optional argument array fails before the build. Use the guarded array expansion in the packager and keep first-install preflight tests in the release gate. The universal signed build was verified locally; public notarization remains pending repository secrets.
- 2026-09-07: a source-only Spotify controller does not make a physical button work. Extra Utilities needs the shared physical-cell action, coordinator outcome and AppDelegate asynchronous route in the installed candidate. Verify the bottom player's radio context before reporting that playback changed; a visible radio page is insufficient.
- 2026-09-07: screenshot paste is an explicit once-per-hold wheel action. Any observed wheel input, including an inactive direction or ambiguous event, must suppress capture on release. Starting a fresh capture cancels a pending deferred paste from an older capture.
- 2026-09-07: keep the photo-based room beta at `beta.html` alongside the main walkthrough. Reuse the committed Swift export, simulator, native HUD and hardware models; its separate code-review example describes the personal 300 ms hold-on-release workflow. The original room portrait remains a proportioned plane so camera motion does not warp the face or invent unseen geometry. Verify Escape during a held review gesture and during dictation, plus already-paused video ownership. Serve a completed site build before browser navigation: rebuilding `.build/site` replaces that directory and can interrupt an in-flight local module load.
- 2026-09-07: room-camera hotspot buttons use flex layout, which overrides the browser's default display for the hidden attribute. Give hidden hotspots explicit visibility and disable pointer events while retaining measurable widths; use each full label's width when hiding it near an edge. Check a touch pan in both directions so off-screen labels disappear and return correctly.
- 2026-09-07: room dragging must track the pointer directly. Easing the pan, capping the room at 30 fps, and measuring every label between per-frame style writes made the photo camera feel delayed. Cache hotspot widths on resize and render the proportioned photo at CSS-pixel resolution. Feature selection centres the camera on that item and expands its controls; closing restores the exact prior view. Manually verify entry, drag, focused controls and return in Chrome after the final edit, including the narrow layout.
- 2026-09-08: The galaxy background must not use the mouse-model idle scheduler: its pointer-move pause froze the animation for six seconds during interaction. Use a separate visibility-aware loop and projected-screen pointer forces so individual stars respond under the cursor. Keep stroke history bounded, clear it when scroll/resize changes screen coordinates, and verify both the changing shader output and mouse-model controls in the built-in browser. Reference posters and interaction labels cannot verify another site's actual pointer physics when its animation chunks fail to load. (Codex task: 01a07944-b48e-7e43-8c2f-34b9cfe3df70)
- 2026-09-09: The Agentic Mouse website uses ordinary document scrolling. Ethan rejected the pinned controls tour and scroll-driven animation; do not restore oversized scroll scenes, automatic selection while scrolling, or a chapter progress bar. Keep model rotation and button interactions independent of page scrolling, and verify desktop and mobile scrolling through the complete controls section.
- 2026-09-09: After splitting Ethan’s setup into its own website, keep Agentic Mouse’s browser title, social title and web manifest names app-specific; the shared mouse-grid favicon was already correct. The YouTube integration needs both the VoiceInk YouTube Bridge Chrome extension and its native macOS helper, separate from the public VoiceInk++ source. Document the private-source availability boundary and conditional setup steps without linking visitors to a private repository.
- 2026-09-09: Reproduction starts with the whole Git checkout: the site exporter needs Git revision metadata, while generated Karabiner rules alone need the running native app and external receivers. Keep the file inventory and agent prompt in docs/REPRODUCE.md. Avoid handwritten rule/manipulator counts and mode summaries in Karabiner/README.md because they drift from the generator and native map. Verify only committed files plus declared build dependencies, use temporary installer profiles, and report private bridge and physical acceptance boundaries explicitly.
- 2026-09-09: Show Hold → Stage as the third prominent gesture beside 5 Previous and 8 Next in the code-review section. Keep the detailed hold-and-release explanation below, and allow the gesture row to wrap on narrow screens.
- 2026-09-09: Keep the Agentic Mouse page focused on its controls: replace the full personal room-photo section with a compact card linking to Ethan’s setup in a new browser tab. Its thumbnail uses the personal site’s existing social image without stretching or regenerating it.

- Keep the two Blender-authored models separate: the Naga has a curved right-side thumb housing and continuous click/palm surface; the Scimitar SE has a left-side recessed yellow Key Slider and separate click plates. Ethan rejected generic rounded-shell stand-ins. Geometry stores printed numbers only; native exports own their physical-cell actions.
- A full mouse can hide a camera-facing key behind its shell. Raycast the complete model before exposing each HTML hit target, rather than relying on the face normal alone. Place Naga sockets against each key's local curved surface; a single planar grid visibly floats off the lower housing.
- Use restrained, broad studio reflections for black ABS. RoomEnvironment's bright rectangular emitters made these models look metallic, and smooth cube normals made beveled flat keys look inflated. Weighted face normals and matching dark key materials preserve the actual manufacturing differences without silver key columns.
- Include both GLB and WebAssembly files in the site artifact and content digest. The hardware contract test checks twelve native printed buttons, a speech control, and the local decoder. Manually verify asset-load failure still exposes the product photographs and working HTML mode grid.
- On phones, place the reference photo, model, output panel and metadata in document flow. A shortened canvas with absolute overlays covered the mouse. Resize and project keys against the dedicated model box so moving the output below it preserves pointer alignment.
- Keep exact model picking accelerated with one shared BVH per geometry and `firstHitOnly` on each raycaster. A local benchmark of twelve rays against the unchanged 252k/272k-triangle assets fell from roughly 100 ms to below 0.3 ms per pass, with identical nearest hits across front/back poses. These are CPU picking timings, not whole-page frame rates. Coalesce chapter redraw requests into one animation frame.
- Do not draw an axis-aligned HTML focus rectangle over the angled 3D buttons. Highlight the actual key material for keyboard focus, retaining the ordinary outline only in the HTML fallback.
- A return to the controls chapter defaults to Corsair; an explicit Razer hero-key click keeps its own hand for that entry. Exclude the page's scroll-padding strip from visibility checks, because anchor navigation can leave the previous section technically intersecting it.

## Native HUD website presentation

- The source-generated website must show the actual mode HUD beside the clicked mouse, not only a textual action result. Both the chapter and full HUD section use `native-hud.mjs`; `ShowcaseExporter` resolves the native card colour roles and border treatments through the existing Swift presentation types. Keep native card titles, printed repair markers and Keypad cycles, with browser-only execution clearly identified.
- On phones, move the existing HUD below the model and reveal it with nearest scrolling after a physical-key action; keep the fallback model/grid and HUD in document flow too. On desktop, keep the action description below the model so it does not push the HUD or gestures out of the viewport. Preserve focused button nodes as modes change.
- Service the earliest pending Keypad deadline across both independent hand states. A click on the other hand must not cancel a pending letter's timer. Keep this event-driven; rebuilding the HUD during every Three.js frame would reintroduce scroll/drag lag.

## 2026-09-05 — Release-based stage holds and explicit chord Undo

**Decision:** Ethan rejected double-long-hold undo because its one-second repeat window prevented staging successive files quickly. Printed 5/8 short release navigates immediately; release after 350 ms stages and advances. Every hold stages independently. Hold canonical 8 then 7, or 5 then 4, invokes one Better Git F16 undo and consumes the held gesture. Razer partners are printed 9/6. No repeat window or extra stage precedes Undo; the previous two-button staging route remains disabled behind the opt-in legacy flag.

**Timing:** The child classifies release using monotonic timestamps captured on the dedicated socket receive queue, not a main-thread timer. A test blocked main-thread delivery for 450 ms while the receiver captured a 40 ms pair. These are ingress timestamps, not hardware timestamps. A targeted AF_UNIX socket-pair probe accepted SO_TIMESTAMP_MONOTONIC but returned no ancillary timestamp; no kernel-timestamp assumption was shipped. Default rules use Karabiner's original-duration to_if_alone result before after-key-up output to disarm a prematurely fired hold marker. Focus change cancels runtime presses because retargeting can strand the original release. This possible first-click sequence is deterministically tested, not claimed as Ethan's reproduced exact cause.

**Verification:** 730 main-source Swift tests and 723 isolated-candidate tests passed, plus 23 Karabiner tests, freshness, both native lints, bridge/extension and packaging tests, and release build. Stable Developer-ID v1.0.171/build177 is installed with executable SHA-256 448dcdcfa454b695eb620b3d93116fd776b235c24d959d64d0cde22c2fb57284. PID 88306 owned the command socket and reported Modes ready, iCUE connected, AX granted and recovery enabled. Config, SDK and VS Code keybindings stayed byte-identical. Six Agentic rules replaced six, preserving all three unrelated rules; live Karabiner SHA-256 9c23023964c178a8700469352408c3fb9541d4a4d37b5657d1542451179121e5. Build174 and its rules remain recoverable in ignored Rollbacks.

**Boundary:** Ethan requested immediate gap removal before continuing the remaining work. No Git command was sent into his active files. Physical rapid-stage, Undo and first-click-after-focus acceptance remain pending. Both HUDs were absent before restart and remain user-controlled. Short Stage labels are installed; the model carries a mirrored Undo footer hint, but the existing view does not render that field. Follow up with visible hint placement and real full-display verification; do not call the Undo hint visually verified. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

**Ready-cue investigation:** Ethan's fire icons belong to Better Git's `FileDecorationProvider`, not Agentic Mouse's HUD. The provider reads the configurable `currentFileBadge` (default double fire), caps it to two graphemes and keys it by current review URI, so a partly staged file can show the same decoration on both SCM rows. A ready-to-release explosion requires an actual integration with that provider; changing Agentic Mouse labels alone cannot change it. An Opus5 UX-only discussion recommended a provisional 300 ms threshold and a static fire-to-explosion Ready cue, with actual staging still on release. Neither is implemented in build177 (still350 ms), and the value is not an empirically calibrated guarantee. No source or repository instructions were sent in the successful Opus calls. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)


## 2026-09-05 — Avoid Codex side-tab capture in Chats Selection

**Cause:** Codex 26.901.31953 assigns Command-Option-Arrows and Command-Shift-Brackets to both previous/next task and previous/next tab. Installed source checks the accelerator collision before offering navigation to a visible side panel. Merely focusing the main composer does not reliably remove that path.

**Change:** Send dedicated Hyper-F13/Hyper-F14 for `previousThread`/`nextThread` through the existing process-targeted shortcut dispatcher. Keep Corsair 6 / Razer 4, the accepted direction and the fixed 80 ms duplicate filter. No iCUE or Karabiner mapping change is required.

**Configuration guard:** Custom keybindings replace all defaults for their command. The integration fragment preserves both standard macOS thread shortcuts. Put the dedicated Hyper binding first, then retain existing bindings in their original order, rejecting collisions. The original append-third guidance caused the regression documented below. Do not overwrite unrelated entries or patch the Codex app bundle.

**Acceptance boundary:** Transport tests and saved config prove only their own layers. Verify main-sidebar movement with side chats open and a side composer focused; Computer Use refusal must not be bypassed by synthetic input or a different UI tool. (Codex task: 01a06f24-8c41-75f1-bc44-6f6267e81c2e)


## 2026-09-05 — Razer staging readiness triggered VoiceInk

**Cause and ownership:** The native mouse task added source-tagged readiness feedback at 2026-09-05 00:28:54 UTC while implementing the requested fire-to-explosion stage-ready cue. Corsair used Control-Option-Command-F20/F15; Razer added Shift. The website exporter commit came later and did not create this path. Build179's chat-wheel change preserved the pre-existing readiness transport.

**Real failure:** The VoiceInk task's listen-only capture at 14:08:31 London observed sourcePID0 native modifiers Control -> Control+Shift -> Control+Shift+Option -> Hyper within about0.24ms. VoiceInk's Primary modifier-only shortcut matched the three-modifier prefix, committed a start/chime, then was canceled. Final-key tests and an apparently unique Hyper accelerator did not detect this transient global shortcut collision.

**Repair:** Live Karabiner changes exactly six Razer readiness/clear modifier arrays to Command+Shift; VS Code receives two additive user bindings for the existing Better Git commands with args=razer. Build180 uses the same modifiers in the app-owned VS Code mode. Corsair feedback, 300ms staging on release, short navigation, source tags, undo chords and repeat:false remain unchanged. Keep the companion fragment in Integrations/VSCode/razer-stage-hold-keybindings.json. VoiceInk and its shortcut are unchanged.

**Regression guard:** Test that readiness and clear outputs for both sources cannot contain the full Control+Shift+Option modifier set, independent of order. Never judge a modifier-only shortcut collision solely by the final accelerator or fix it by muting start sounds or delaying VoiceInk. Hardware-free tests do not establish a physically observed post-repair cycle; the bounded post-repair listen-only capture received no inputs. (Codex task: 01a06f24-8c41-75f1-bc44-6f6267e81c2e)


## 2026-09-05 — Keep only the lower Razer top button as speech-to-text

**User choice:** Upper top button F21 must do nothing so Ethan can rest his finger on it; lower F22 retains speech-to-text. This is explicitly Razer-specific and does not change the shared twelve-cell map or Corsair F19.

**Implementation:** Keep the exact-device F21 binding and reuse suppress-neutral-transport/vk_none, removing its release action rather than deleting the rule and leaking F21. The locked-session sink still consumes the transport. Generated/live configuration changed only this one Razer base manipulator; F22 and every other parsed profile/rule value were identical. No Agentic Mouse binary change or restart was necessary. Both hardware interfaces remained present;25generator tests and native lint passed. Literal post-change physical-button acceptance was not observed. (Codex task: 01a06f24-8c41-75f1-bc44-6f6267e81c2e)


## 2026-09-05 — Register chat-wheel shortcuts in a native menu slot

**Regression:** The dedicated Hyper-F13/F14 bindings were appended after both thread defaults. Codex 26.901.31953 constructs native previous/next thread menu entries only for indices 0 and 1, so the saved third binding did not supply a native accelerator. Transport tests checked emitted events but missed the receiving app's binding limit.

**Repair:** Move each dedicated binding to index 0 and retain the other entries in their existing order. The exact same 12 live binding objects remain. Codex's browser-window-focus handler rebuilds the menu from disk; switching away and returning reloads it without a Codex or Agentic Mouse restart. Hyper remains separate from the tab shortcuts, preserving main-sidebar routing. Agentic Mouse build180, the Razer upper-button suppression and lower VoiceInk trigger are unchanged.

**Acceptance:** After the live reorder and a switch away/back, Ethan explicitly answered “Yes, main sidebar moves” to the physical wheel check with side chats open. The integration fixture now has a separate regression test requiring the dedicated bindings to occupy a native menu slot while preserving both defaults. This confirms the reported navigation problem is resolved; it does not stand in for unrelated VoiceInk or other-mode physical checks. (Codex task: 01a06f24-8c41-75f1-bc44-6f6267e81c2e)


## 2026-09-05 — Route all YouTube controls to the Shorts player

**Cause:** Entering Shorts through normal YouTube navigation retains an empty hidden watch video before the active Shorts player. The browser bridge's first-video selector could report a successful rewind on that empty element while leaving the Short unchanged. Agentic Mouse's button, wheel and notification transports were already correct.

**Fix ownership:** The shared selector lives in the youtube-spotify-media-key repository, extension/content-script.js. Prefer the active ytd-shorts shorts-player on Shorts and the watch player on watch pages; keep PiP priority. Bind speed leases to the clip as well as the element, detach stale listeners, and scope resume-button recovery to the selected player. No Agentic Mouse binary, mouse mapping, or VoiceInk app change is required.

**Evidence:** All 18 bridge suite entries passed, including ten Shorts cases; eight of those cases fail on the old code. The installed content-script reinjection path loaded the changed script without restarting the apps. In the dedicated Chrome window, rewind/scrub moved the visible Short exactly minus/plus five seconds and volume-up changed that Short by five points. Further global probes stopped when concurrent dictation paused the test target and the normal fallback selected another playing video. A front-window check alone cannot isolate playing-only commands from that race. Physical speed and remaining volume acceptance stay separate from automated coverage. (Codex task: 01a06f24-8c41-75f1-bc44-6f6267e81c2e)


## 2026-09-06 — Remove the standalone mirrored-controls website section

The standalone mirror section owned unconditional renderMirror/highlightMirror DOM access in showcase.js. Removing its HTML also requires removing that render call, the grid listeners and the dedicated CSS; preserve CELLS and rowsFor because the main interactive mouse chapter still uses them. The generated website now omits the section and all 15 showcase tests pass. The local exporter also needs the unused fifth timestamp argument when ModePickerCoordinator.onAppSpecificInput has the five-argument signature; that compatibility change belongs to the website exporter and does not require installing the native app. The committed coordinator currently still has four arguments, so keep that local compatibility edit paired with the native signature change when publishing. (Codex task: 01a06f24-8c41-75f1-bc44-6f6267e81c2e)

## 2026-09-06 — Publish website changes from a clean release source

The standalone mirrored-controls section requires removing its markup, dedicated JavaScript render call/listeners, and CSS together; the main simulator still needs the shared physical-cell data. The website-only patch passes all 15 showcase tests from the committed publication source. A dirty development checkout can contain exporter callback changes that depend on unpublished native code, so keep those paired with their native changes and build website releases from a clean publication source. Verify the actual Pages deployment and cache-versioned live assets before treating the website change as delivered.

## 2026-09-06 — Add Save through the native Keys route

Keys physical cell 12 is Save: Corsair printed 12 and mirrored Razer printed 10 send one non-repeating Command-S while Keys remains open. Add ordinary Keys shortcuts to KEYS_MODE_OUTPUT_BY_PHYSICAL_CELL so exact-device Karabiner owns keyboard output and selectNative supplies HUD feedback without a second app-generated key cycle. Preserve the page and per-event unlocked-session gates and exclude the native cell from the generic Keys route. The focused tests cover both mirrored sources, no duplicate output, and remaining in Keys. A live mapping update can deliver the shortcut while an app-label release is blocked; verify and report those two outcomes separately.

## 2026-09-06 — Distinguish a signing-key failure from terminal access

A valid Developer ID certificate, a listed private key, and an unlocked/readable SecKeychain status do not prove signing can decode that key. During the Save release, the internal shell ran codesign normally, but securityd failed keychain decoding and SecKeyCreateSignature returned authentication failure. Earlier loginwindow logs showed a failed login-keychain/keybag unlock before this work. Inspect the exact codesign and loginwindow errors before attributing a failure to the model, shell access, certificate expiry, or missing app permission. A Computer Use refusal for the separate native Terminal app does not disable internal shell execution. Preserve the installed signed app and the tested candidate; do not reset TCC, change key ACLs, or recreate the keychain to work around a keybag failure. After Ethan performed one typed-password screen unlock, the same internal signing script succeeded immediately and security show-keychain-info worked again. No certificate, keychain ACL, TCC, or permission changes were needed. This verifies recovery for this incident without proving its original trigger or ruling out recurrence.

## 2026-09-06 — Scope Close to Keys mode

Keys cell 2 uses the shared native Keys output map for one non-repeating Command-W on both mice. The existing generator excludes native Keys cells from generic routing; keep cell 2's app-child Exit and top-level app-mode entry unchanged by scoping Close to the Keys page. Native selectNative feedback must leave Keys open and must never emit a second shortcut. Command-W follows the focused app's close-tab/document/window behavior.

## 2026-09-06 — Codex voice shortcut and explicit mode identity

The installed Codex 26.901.51231 global `realtimeVoice` handler calls `toggleGlobalHotkeySession`: without an active/reserved call it requests a new thread with source `global_hotkey_new_thread`; with a call reserved it stops the session or cancels startup. OpenAI's commands reference documents Control-Shift-V. The existing native cell-12 mapping already sends that shortcut through the accepted layout-aware exact-device route. Do not replace it with the separate composer voice command or clear the physical repair marker from code inspection alone.

Codex mode now uses the explicit blue RGB(32, 128, 255) and a 4.5-point panel outline. Route both automatic frontmost-app and manual selector identity resolution through `AppSpecificTarget.definition(iconAccent:)`; changing the static colour alone leaves the installed icon sampler able to override it. Other apps retain their icon-derived identity. The two Codex Exit cells use the shared installed-icon backdrop, and the website exports that same artwork role and outline width.

Verification: the installed-source candidate passed all 729 Swift tests; the clean publication source passed 724 Swift tests and its complete build/bridge/generator/install/packaging/site gate, including 15 browser-simulation tests. The first installed-source suite hit the existing Space-reattachment timing test; the unchanged serial rerun passed. Stable Developer-ID v1.0.177/build183 was installed and restarted. Full-display captures showed the thicker blue perimeter and icon-backed Exit cards in both mirrored HUDs on all three connected displays. Config, Karabiner, Codex shortcuts and embedded SDK remained byte-identical. No voice call was started or ended during verification; physical Voice button acceptance remains separate.

## 2026-09-06 — More forgiving screenshot double press

Ethan requested a slightly slower screenshot double-click gesture while learning the left-handed Razer. Increase only `SelectedAreaScreenshotController.doublePressInterval` from 280 to 400 milliseconds for both mirrored screenshot buttons (Corsair 3 / Razer 1). The single screenshot starts 120 milliseconds later; the second press still pastes immediately when a saved screenshot is available. Other double-click families and macOS's system setting remain independent. Existing same-source, cancellation, pending-save, clipboard-ownership and session-gate tests cover the unchanged classifier behavior.

## 2026-09-06 — Separate screenshot clicks from directional Codex pinning

Codex 26.901.51231 exposes only a combined Command-Option-P pin toggle as a keyboard command, while its task menu offers explicit Pin/Unpin actions. The live main header exposes one Chat actions popup and a title button under its fixed h-toolbar; embedded browser content is a separate AXWebArea and must be excluded. AXExpanded remains readable even when it is absent from AXCopyAttributeNames. A bounded read-only production-header probe resolved the live header without changing focus or opening a menu. Require that exact window/header throughout a gesture, and treat successful AXPress only as a request, not confirmed persisted pin state.

Cell 3 reuses the shared wheel release record: a wheel-free release calls the existing screenshot controller, while any wheel input (including ambiguity and phased pass-through) suppresses screenshot. A once-per-hold policy prevents bursts from repeatedly opening menus; duplicate press commands must not re-arm the hold. Test pin-on-pinned and unpin-on-unpinned as no-ops, ambiguous menus, focus/lock cancellation, and both mice's physical wheel polarity. UI consumption and physical button acceptance remain separate from these automated checks.

The pin menu request additionally checks its originating mouse coordinator while awaiting the menu, so leaving that source’s Codex mode cancels the action even if the other mouse still has Codex mode open. Async action tests wait for callback completion rather than assuming a fixed 100 ms delay is sufficient on a loaded CI runner.

## 2026-09-07 — Resolve the Codex title after its optional project selector

A project chat inserts a Project popup before the task-title group beside Chat actions. Choosing the first header child rejected these valid windows while the earlier projectless probe passed. Select the header title group by its AXGroup role, keeping the unique named button, exact main-toolbar ancestry and window/foreground guards. A read-only production initializer reproduced the project failure (zero title buttons) and recognized that same window after the repair. The held Screenshot card must show Pin/Unpin · Wheel and restore Screenshot immediately on release. Keep the physical failure marker until Ethan confirms pinning; a successful header probe does not prove menu consumption.

- 2026-09-07: the settled HUD Space callback removes panels and enqueues recreation on the next main-queue turn. Tests must drain that queue before inspecting visibility; sleeping until the callback is due can observe the temporary empty interval under load. Retain original windows while comparing ObjectIdentifiers so allocator reuse cannot masquerade as the same panel. The corrected seven lifecycle tests and full native suite pass.


## 2026-09-08 — Preserve receive times when classifying YouTube holds

The command socket already timestamps input on its receive queue, but the Default YouTube wheel route discarded those times and classified press/release when the main thread handled them. A real isolated socket regression held each source for 450 ms while the main thread was occupied, then delivered both edges together: both mice incorrectly requested a five-second rewind. Pass the receive timestamps through the wheel monitor to the hold classifier, preserve the first press time across duplicates, and latch that speed was ever requested so its release cannot later become a click. Keep the timer's own scheduling clock separate. The historical reported playback jump is not proven to be this exact failure.

The paired bridge speed lifecycle test rejects every currentTime write while advancing a simulated playing video's position between begin, renew and release. Restoring the saved playbackRate does not calculate a projected normal-speed position. Rate restoration, rewind classification, wheel seeking and literal physical playback acceptance are separate boundaries.


## 2026-09-10 — Hold Shift through the native Keys route

Keys cell 2 replaces Close with Hold Shift on both mice. Keep selectNative HUD feedback first and bare left_shift as the final to event with repeat:true: Karabiner repeat:false sends key-up immediately on press, so it cannot preserve a modifier hold. The native lifecycle releases the modifier on the physical source release; do not append an app-owned tap or a release shortcut. Preserve optional:any input modifiers so arrows continue to match while Shift is held. The app executor rejects held Shift on the synthetic tap route. Scope the change to the Keys page and preserve cell2 entry/exit behavior in every other mode. Source: https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/to/repeat/ .


## YouTube immediate click restored (2026-09-10)

Ethan rejected the Default YouTube double-click Jump ahead interaction because it made the whole experience worse. Restore the original immediate short-release five-second rewind; keep the accepted cross removal, hold 2x, wheel seek and volume behavior. The abandoned double-click controller inserted a 400 ms delay into every ordinary click. Its source and tests were removed, and the original AppDelegate and ScrollWheelChordMonitor callbacks restored exactly. The dormant bridge command does not introduce a native double-click route.

Signed 1.0.192 (198) was installed and restarted after the full gate passed 767 Swift tests and 25 generator tests plus packaging contracts. The one-minute Jump ahead heartbeat was explicitly cancelled and paused. Do not recreate that monitor or resume its testing without a new request.


## Pointer-anchored window resizing (2026-09-10)

Window sizing uses the topmost standard Accessibility window under the pointer at button-down, preserving that exact window and fractional anchor throughout the hold. AX hit testing and CGEvent locations both use top-left screen coordinates; convert NSScreen visibleFrame with the primary screen's maxY, including negative coordinates on secondary displays. Never choose a new window on each wheel event. Write size first, read the app-accepted size, then position around the saved anchor, since native apps may clamp minimum dimensions or relocate after resizing.

AX operations run on a serial worker with bounded messaging timeouts, outside the Quartz callback and main thread. Release, mode exit and session teardown invalidate the hold generation before queued work can run. Stop after an external frame change rather than moving the window back. The dedicated built-in-display native test window grew and shrank independently in both axes with the exact anchor preserved; native physical mouse input remains a separate acceptance check. Signed build199 installs Width + Wheel on Corsair4 / Razer6 and Height + Wheel on Corsair5 / Razer5, both only in Extra Utilities; no Karabiner or device-transport edits are required.


## Bring Chrome back before Stay restores its layout (2026-09-11)

Stay cannot transfer windows between macOS Spaces. On macOS 26.5.2, both the old SLSMoveWindowsToManagedSpace call and the compatibility-ID workaround failed to move a disposable native window. The dynamically loaded SLSBridgedMoveWindowsToManagedSpaceOperation, initialized with initWithWindows:spaceID: and dispatched with performWithWMBridgeDelegate, moved the same window away and back without switching any visible Space. SIP was not changed.

Chrome's AXWindows list omitted the dedicated window after it moved to another Space. Discover off-Space windows through the WindowServer inventory, restrict to the exact Chrome PID, normal window layer and dimensions, and intersect SLSCopyWindowsWithOptionsAndTags option 2 to exclude minimized windows. Resolve the destination from the display owning the source Space, never NSScreen.main. A real blank Chrome window passed away-and-back testing through the production adapter, including unchanged visible Spaces. Refuse ambiguous multiple off-Space Chrome windows, fullscreen desktops, and multi-Space windows. Verify membership before dispatching the existing Stay shortcut; cancellation or changing Spaces must prevent a late layout restore.

API references: https://github.com/ejbills/DockDoor/blob/main/DockDoor/Utilities/PrivateApis.swift and https://github.com/Hammerspoon/hammerspoon/blob/master/extensions/spaces/libspaces.m.

Installed verification: v1.0.194 (200) passed the full clean gate (780 Swift tests), moved a dedicated blank Chrome window back through the actual Corsair cell-12 app command, then applied Stay’s saved Chrome geometry. Both source HUDs showed the new positions on all three displays. The app/configuration/SDK preservation checks passed, and test windows and temporary HUDs were closed. Literal mouse-button acceptance remains separate.


## Chrome resize transactions and inactive-window targeting (2026-09-12)

Chrome with AXEnhancedUserInterface enabled animates Accessibility frame writes. Immediate size then position calls can overwrite an in-flight size, shift the other axis, or leave intermediate dimensions, even though each AX write reports success. A dedicated inactive Chrome window reproduced the old drift; temporarily disabling that attribute only around the serial frame transaction, and restoring its original true value with defer on every exit, made repeated width and height growth/shrink/reversal exact without activating Chrome. Use size/position/size so macOS can retry growth after moving away from a screen edge, then re-anchor the app-accepted dimensions while preserving the requested perpendicular origin. Never persist an Accessibility preference change. Rectangle and Hammerspoon independently document this AX transaction pattern: https://github.com/rxhanson/Rectangle/blob/main/Rectangle/AccessibilityElement.swift and https://github.com/Hammerspoon/hammerspoon/blob/master/extensions/window/libwindow.m.

Select the topmost on-screen normal WindowServer window containing the pointer, then match exactly one standard AX window by its owning PID and frame. Do not fall back to the focused application when an inactive app's AX hit test lacks AXWindow. Preserve the chosen window and pointer anchor for the hold. Physical up/down now grows/shrinks by 120 points per ratchet, five times the original 24. The controls remain in Extra Utilities on width Corsair4/Razer6 and height5 on both. A dedicated background Chrome window passed twelve live production-controller steps across both axes, including reversals and unchanged frontmost PID.


## Pin/Unpin uses one upward wheel action per hold (2026-09-12)

Ethan replaced double-click Pin/Unpin with holding Corsair3/Razer1 and wheel up. Reuse the working toggle shortcut and notification path, not the retired separate pin-state menu discovery. On both configured mice physical up is normalized direction `.down`; physical down is consumed without using the hold action, so a later upward ratchet can still trigger it. The wheel state machine and mode coordinator both prevent duplicate toggles until release. Duplicate key-down cannot re-arm; wrong-source, stale-after-exit and changed-app events cannot dispatch. Click, double-click and release never act. Update the Codex legend's wheel-label construction as well as the action title to avoid appending a second `+ Wheel`. Default Screenshot and held-wheel Paste stay separate.


## Codex archive notification observations

Archive state is stored in `state_5.sqlite` (`threads.archived`), independently of `.codex-global-state.json` pinning. Read committed SQLite snapshots, including WAL; the main database mtime alone misses archive commits. First observations and replaced databases establish silent baselines. Notify only a known live task becoming archived, preserve the last valid baseline across failed reads, and never treat missing rows as archive events. Use the existing visible-name reader, silent Codex sender and validated exact-task URL; never expose the initial prompt or automatically unarchive. `CodexArchiveNotificationTests` covers these boundaries alongside the existing pin tests.

## Navigate BetterGit on button-down (2026-09-14)

Default Karabiner and the automatic/manual VS Code child navigate immediately on the initial button-down. A short release sends only cancellation; a release at or after 300 ms commits the exact origin captured by BetterGit 1.2.75. Never approximate restoration with an opposite navigation: crossing files and tall-hunk steps are not invertible. Preserve independent source state, duplicate suppression, release-only staging and adjacent-button Undo consumption. Native Default uses Control-Command F13/F17 begin, F18/F19 finish, F14 cancel for Corsair; Razer uses Command-Shift. Existing readiness F20/F15 retains its safe source modifiers. Preserve live VoiceInk recording overlays by applying only the exact eight changed VS Code hold/chord manipulators to the newest live Karabiner file, not replacing unrelated source blocks. The new shortcut family requires BetterGit 1.2.75; establish that dependency before switching the live mappings.


Installed 2026-09-14: signed Agentic Mouse 1.0.201 (207) and the eight origin-hold navigation/Undo manipulators are live. BetterGit 1.2.76 was already installed and its extension host restarted by the user. Exact generated manipulator matching preserved all other live Karabiner and VoiceInk mappings. The dedicated AXExtrasMenuBar Quit disarmed the supervisor; restart restored ready modes, iCUE and the existing Accessibility grant. Physical gesture acceptance remains separate.


## Karabiner hold readiness must not depend on an earlier event in the same output list (2026-09-15)

**Trigger:** Better Git 1.2.82 logged the immediate navigation begin and later finish/stage, but never received F20 readiness. It could therefore stage on release without restoring the captured pre-down view while held.

**Cause:** The generated `to_if_held_down` list first changed the source-local pending variable from 1 to 2, then conditioned F20 on that variable already equalling 2. Karabiner evaluates an event's conditions before an earlier event in the same output list mutates the variable, so it applied the state change but suppressed F20. The prior Python state-machine test evaluated list entries sequentially and reproduced the intended model instead of Karabiner's real condition timing.

**Fix and guard:** Keep the state transition guarded by pending 1, but give F20 only the established frontmost, mode and unlocked-session conditions. Assert structurally that all four Corsair/Razer Previous/Next readiness events have no pending-variable condition. Both Default Karabiner and app-owned VS Code paths use Ethan's requested 200 ms threshold. Preserve Corsair Control-Option-Command F20/F15 and Razer Command-Shift F20/F15; do not restore Razer Hyper because Karabiner's intermediate modifiers can start VoiceInk. Better Git must bind the safe Razer transport. Adjacent cancellation marks the hold consumed so the stale release is inert.

## Floating Mouse Corsair clutch (2026-09-14)

The camera app owns cursor output and emits a 200 ms context heartbeat. Agentic Mouse validates source, native Boolean, finite fresh timestamp and ordering, then gates one higher-priority exact-device Corsair keypad-1 rule with an absolute 650 ms Karabiner expiry. The existing supported CLI writes on context heartbeats on a serialized background queue, not per camera frame or button edge; obsolete queued writes are dropped. Button down/up use the existing user-command socket. A main-run-loop 150 ms heartbeat maintains held output, with monotonic context expiry, fresh-press and consumed-release guards. Lock, device loss and shutdown release promptly; ordinary source rules remain byte-for-byte unchanged. Eight focused state-machine tests and the generator precedence/release test passed with the full app gate. Physical acceptance belongs with the camera task.

### Native Chrome / VS Code split layout (2026-09-14)

- Bind a paired layout to a verified display UUID in local preferences; derive both halves from that display's current visible frame in Quartz coordinates. A capture/splitter chain can expose the Dell as AVT GC553G2, so do not assume a Dell display name, the main monitor, or a fixed resolution.
- Capture both normal on-screen AX windows before moving either, select by app PID and matching WindowServer frame on the requested display, and keep those same targets for the physical hold. The native four-swap probe showed that WindowServer frame snapshots can lag a successful AX write: rediscovery on immediate reversal incorrectly reported a missing Chrome window. Retaining the exact targets fixed the round trip.
- Run native writes on one worker with one replaceable pending layout, reuse the existing temporary AXEnhancedUserInterface suppression, and verify both final frames before success feedback. The paired operation uses size/position/size and restores the original frames if an app rejects placement while the session is still allowed. Mode exit and session/display changes stop queued writes.
- Physical Extra Utilities cell 6 uses existing mode press/release routing; adding this semantic action does not require a new hardware binding or live Karabiner replacement. Both mice share the same normalized direction: physical wheel up arrives as .down and puts VS Code right.

## App Exposé must route from its current Extra Utilities owner (2026-09-15)

**Cause:** Moving App Exposé from the ordinary Utility page to Extra Utilities updated its cell, coordinator and legend, but the shared wheel dispatcher still required every generic utility wheel action to come from the `.modes` page. The physical hold armed `.applicationWindows`, then its accepted ratchet returned false before the enabled Control-Fn-Down shortcut could be scheduled, producing the generic “App Exposé wheel action could not be performed” footer.

**Fix and guard:** Resolve a utility wheel route against the page that owns that control. App Exposé accepts only an active matching hold on `.extraUtilities`; Brightness, Zoom, Spaces, Mission Control / Show Desktop and Magnet remain on `.modes`. Dedicated Extra Utilities routes for window resize and Chrome / VS Code layout stay separate. The inactive App Exposé direction remains consumed without an error, and the first accepted direction per hold posts the existing Application Windows shortcut.

## Child VS Code releases close after the final decision (2026-09-15)

- Better Git uses source-tagged `F15` as the transaction boundary that distinguishes a short `F14` release from the adjacent-cancel `F14`/`F16` sequence.
- The app-owned automatic/manual VS Code child previously emitted `F15` before a ready long release and omitted it after short releases. That ordering could not support the same atomic release semantics as the normal Karabiner path.
- Keep the child sequence aligned with Karabiner: short `F14` then `F15`; long `F18`/`F19` then `F15`; adjacent cancel `F14`, `F16`, then `F15`. The later physical release after an adjacent cancel must remain consumed and emit no second boundary.
- `F20` remains readiness-only, and the hold threshold remains 200 ms.

## Default legend tap / Command hold and Codex Steer removal (2026-09-15)

Physical cell 10 is a dual-purpose top-level control: a short tap sends the source-specific Default-legend command, while holding it supplies a lazy `left_command` modifier to another control. Put the modifier in `to` with `lazy: true`, put the legend command in `to_if_alone`, and set `basic.to_if_alone_timeout_milliseconds` to 300. This lets Command engage as soon as another key/control is used, prevents a chord from toggling the legend on release, and suppresses the legend after an intentional hold even when no chord follows. Do not add a delayed action, held-down output, or explicit release event; let Karabiner release the modifier with the physical cell. Keep the unlocked-session guard on both outputs, keep exact-device and source-specific inactive-mode conditions, and let the higher-priority active-mode route retain universal Exit.

Default Enter remains one plain Return. Command-Return for Codex Steer is now formed manually by holding top-level cell 10 and pressing cell 7. Codex physical cell 1 is Spare, and the dedicated Steer action, executor shortcut and card are removed. The Default HUD label is `Legend toggle · Hold ⌘`; the app-specific Codex HUD never inherits the modifier because its active lease intercepts cell 10 as Exit.

Installed 2026-09-15: signed Agentic Mouse 1.0.211 (217) and the complete generated seven-rule runtime are live. The installed process loads its bundled iCUE framework, the runtime supervisor is active, the Accessibility grant remains healthy, and the pre-existing non-Agentic Karabiner rules were preserved. The app was replaced through its dedicated menu Quit path, and the existing OBS recording processes remained uninterrupted. Automated verification passed the full 812-test Swift gate plus the complete Karabiner, installation, packaging, site and showcase checks; exact-device tap/chord acceptance remains physical.

Corrected and installed 2026-09-15: signed Agentic Mouse 1.0.212 (218) adds the 300 ms `to_if_alone` window after physical testing showed that a hold released without a chord still toggled the legend. The live generated runtime contains that parameter for both exact-device sources, preserves all three non-Agentic rules, and the signed app, supervisor, bundled iCUE framework and existing OBS recording remained healthy. The full gate passed again; physical long-hold suppression remains the final acceptance check.

Physical acceptance 2026-09-15: Ethan sent `This is a test.` through the fast legend-button + Enter chord in the installed 1.0.212 (218) build. This confirms that lazy Command engages for the second control without waiting for the 300 ms solitary-release classifier. It does not by itself confirm the separate long-hold-without-a-chord suppression case.

## Release-only Better Git stage holds and readiness-only range wheel (2026-09-16)

The accepted default supersedes the older button-down *visual navigation* experiment: the review stays still on Previous/Next button-down, but Agentic Mouse must still emit the source-tagged begin F13/F17 transport then so Better Git can capture the origin. A release before 200 ms emits F14 then F15 to navigate once; a release at or after 200 ms emits F18/F19 then F15 to stage the captured change and advance once. Do not conflate “stay visually still” with “emit no begin transport.” Keep the experimental button-down navigation path disabled unless Ethan explicitly asks for it. The app-owned VS Code page and generated Default rules must share this ordered classifier.

At the 200 ms readiness transition, arm the exact mouse source for `vsCodeStageRange`; before readiness, after release, and after adjacent cancel, ordinary wheel input remains untouched. Phase-free ratchets use the existing Accessibility monitor and 150 ms same-direction burst coalescing. Both mice report physical up as the internal `.down`, so physical up opens `vscode://ethansk.better-git-vscode/mouse-stage-selection/up?source=<source>` and physical down opens `/down`. Use the background URL bridge without activating VS Code. Better Git remains the authority for active source, readiness, selected range, Git index mutation and Undo receipts.

Generated adjacent cancellation must release the wheel arm before F14/F16, preserve the pending-state-3 sink, and reject a late `to_if_held_down` callback after cancellation. A separate armed variable is required because Karabiner can run a delayed hold callback before `to_if_alone` restores the short-click classification. App-owned classification similarly uses a distinct readiness-wheel callback so disarm can happen before the release decision while F15 still remains after that decision.

Rejected live build 2026-09-16: signed Agentic Mouse 1.0.213 (219), executable SHA-256 `898d66094365a890e10bb02346021b8aa7a098869c0db3987382f272cddc5702`, removed the begin transport while trying to implement release-only behavior. Physical testing with Better Git 1.2.86 proved the exact failure: short release could not navigate, long release showed readiness but could not stage because Better Git had no captured origin. Automated final-state tests missed the ordered transport dependency. Add explicit output-order assertions covering begin on down, F20 then wheel arm at readiness, wheel release before F14 or F18/F19, and F15 last.

Emergency rollback restored signed Agentic Mouse 1.0.212 (218), SHA-256 `4a0ceec7974b2efa86fb2a4d090b06bf0283c6922f9834179b8df083def66e88`, plus its exact preserved seven-rule runtime while retaining three non-Agentic rules. Better Git 1.2.85 was installed and pinned; it still required an Extension Host restart before physical retest. The guarded live Karabiner installer requires the running app to own the command socket: apply a narrow rule rollback while the current app is running, then cleanly Quit/disarm its supervisor, replace the bundle, and relaunch. The repaired source retains the range wheel but restores begin/cancel/finish ordering; automated verification passed 815 Swift tests, 31 Karabiner tests and the VS Code bridge suite. Physical acceptance remains separate.

## Better Git stage-ready hold uses 200 ms (2026-09-16)

Ethan briefly increased the release classifier and readiness-wheel transition from 200 ms to 300 ms, then corrected the request back to 200 ms. Keep `basic.to_if_held_down_threshold_milliseconds` and `basic.to_if_alone_timeout_milliseconds` at the same 200 ms value in all four generated Corsair/Razer Previous/Next rules, and keep `VSCodeModeGestureClassifier.stageHoldThreshold` at 0.20 so entered VS Code mode matches the top-level route. The exact boundary stages; a release below it remains a short navigation. Agentic Mouse 1.0.215 (221) was the temporary 300 ms installation. Signed Agentic Mouse 1.0.216 (222), executable SHA-256 `d872a323748081acf9db0b31f45c707f5fc72a789ede35a191151b329a884ca4`, restored 200 ms across the four live generated rules and app-owned path while preserving all three non-Agentic rules and the audited iCUE framework. Better Git 1.2.90 remained installed and untouched. Automated verification passed 815 Swift tests, 31 Karabiner tests and the complete extension, installation, packaging and site checks. Preserve Better Git's batch preview, exact-origin cancel restoration, wheel range selection, release-only staging and adjacent Undo semantics when changing only this timing. Physical timing acceptance remains separate.

## Wheel failure HUD ownership (2026-09-20)

Wheel route failures must carry the `WheelChordStateMachine.Step.source` through `ScrollWheelChordMonitor.onProblem` to the corresponding `modeHUDPresenters[source]`. Inferring ownership from active mode-picker controls loses Default-mode ownership and previously broadcast screenshot-paste failures to both mouse HUDs. Ambiguous simultaneous holds notify only sources with an actually armed wheel control. Signed 1.0.222 (228) installed with matching executable hash and unchanged embedded iCUE SDK; 819 XCTest cases and the extension, Karabiner, installation, packaging and site suites passed. Physical failure-banner acceptance remains separate.

## Restored split-layout windows and display re-identification (2026-09-21)

Two restored VS Code workspaces can share the same AX and WindowServer frame. A frame-only identity check rejects both as ambiguous and incorrectly reports no VS Code window on Dell. Keep WindowServer stacking order, then disambiguate same-frame AX candidates by the visible window title, with the public AX main-window identity as a fallback when titles are unavailable or duplicated. Never pick an arbitrary duplicate or a window on a different screen. Preserve the captured targets throughout a hold to avoid stale WindowServer frames during reversal.

The Dell capture chain's UUID still matched during this failure; changing display IDs was not its observed cause. For future re-identification, persist the verified external display's dimensions alongside its UUID and recover only a unique external match if that UUID disappears. Never fall back to the built-in display or guess between equal-size displays. The live native regression swapped Chrome and the current VS Code workspace four times, verified each half-frame, and restored both originals; the other restored workspace stayed unchanged. Unit regressions cover reloaded preferences, changed UUIDs, identical dimensions, and duplicate window frames.

## iCUE SDK listener blocked by an orphaned socket (2026-09-21)

Agentic Mouse input and HUD availability do not prove the independent iCUE lighting connection is usable. iCUE 5 can stay running with its SDK4 server unable to listen: its log reports `QLocalServer::listen: Address in use`, while Agentic Mouse repeatedly reaches `timedOut`. In the verified case, the per-user temporary `iCUESDKv4` Unix socket had no open owner and returned `ECONNREFUSED`; it predated the current iCUE process and remained after a clean menu Quit.

Recovery was a clean iCUE Quit, guarded quarantine of only that proven orphaned socket (same UID, inode and socket type; no live iCUE process/listener), and background relaunch of the existing iCUE app. Do not delete a live/ambiguous socket, alter vendor profiles/databases or restart unrelated apps. The unchanged Agentic Mouse process reconnected through its existing backoff; iCUE logged the successful handshake. A read-only `CorsairGetLedColors` query then returned RGBA 255/255/255/255 for both Scimitar zones. This proves restored software lighting output, not physical visual acceptance or prevention of every future vendor crash. Keep this a bounded attended recovery, not an automatic vendor-file cleanup policy.

## Horizontal wheel reversal rejected (2026-09-21)

Ethan physically tried the nine-family reversal and preferred the old Horizontal Scroll and YouTube seek behavior. At his request, all nine mappings were restored byte-for-byte to the pre-experiment source, and the exact previously verified signed 1.0.223 (229) app was restored rather than rebuilding it. The rejected 1.0.224 (230) implementation is retained locally on `failed/horizontal-wheel-reversal`: its parent is a recovery snapshot of the pre-existing local app baseline, and its tip isolates the failed experiment. Preserve the original per-family directions; a geometric rationale alone did not predict Ethan's preferred physical feel.


## Wand latched HUD, held keys and hover close (2026-10-16)

The wand uses independent middle-button HUD control and bottom-button pointer control. Middle entry must not click the initial card; released middle navigation remains active, and a later middle press parks the outline while native press/release or wheel input operates the selected card. Double-click dismissal must win over the hold timer and use the system double-click window. Receiver tests reproduce the old second-click/hold collision and cover entry, parked click, held action, dismissal and navigation resumption. Physical acceptance of the latest combination is separate.

Home Switch App cannot be represented by a complete Command-Tab tap when the user is holding the wand button. Keep Command down until release using the existing hardware-shaped event poster; Enter and Keys Shift likewise need real down/up lifetimes. Cancel held keys on coordinator exit, device loss, lock and sleep. The injectable held-key tests verify ordering and duplicate suppression.

Ethan removed HUD edge wrapping. Clamp accumulated position and discard outward overshoot so reversing at an edge responds without travelling back through invisible accumulated motion. Preserve diagonal movement along the remaining available axis. Update navigation fixtures that previously reached a cell by wrapping.

The hover close control belongs next to the existing HUD scale slider, in the same non-activating interactive panel. Use the macOS standard close button and delegate closure back to the source coordinator, including Default and keypad owners; hiding one view alone can leave logical modes or delayed reattachment active. The native button callback is covered by an AppKit test.

## Wand home Steer uses a held Command-Enter lifecycle (2026-10-16)

Only the wand-source main HUD cell 7 uses Command-Enter and the label `⌘↩ Steer`. The shared Corsair/Razer Default map remains Enter, and Keys-page cell 7 retains its existing action. Use the existing WandHeldKeys press/release boundary: Command flagsChanged down, Return down carrying Command, Return up carrying Command, Command flagsChanged up. Cancellation releases Return before Command, and repeat press/release is idempotent. The full clean gate and focused modifier-lifetime/source-label tests passed; signed 1.0.261 (267) was installed with the existing receiver and Agent Flow processes retained. Native action acceptance remains separate from generated event tests.

## Wand app-specific review preserves physical mouse ownership (2026-10-16)

`appSpecific` enters the actual current app through ModePickerCoordinator with source `.wand`. Return the active app target with the same-user HUD context lease so the receiver owns only gesture adaptation; do not create Corsair events or alter shared mouse profiles. Green app review and purple VS Code file staging are receiver feedback, and Better Git owns all staged-range state. The signed 1.0.262 (268) package passed the full clean gate; four Mini Better Git tests checked review/file modes in both directions, ordering gaps, exact staged content and Undo. Physical wand acceptance is separate. The recoverable incremental patch is maintained with the wand project because this checkout contains unrelated staged work.

## Organize Windows permits deliberate retries after completion (2026-10-17)

Ethan rejected the old one-request-per-Extra-Utilities-visit restriction. The coordinator set that flag for an asynchronous `.started` result, but the move-and-restore controller's completion callback never cleared it, including on failure. Keep the global controller's one-in-flight transaction guard, release the source coordinator's request flag on every terminal completion before optional HUD feedback, and do not consume a latch for a synchronous `.performed` result. A fresh press after completion is an intentional new request; never automatically retry. Stay's shortcut submission is still informational, not proof that its external layout operation completed. Quit App's separate per-visit latch remains unchanged.

The focused 107 tests and clean-build full suite passed (965 tests, two skipped), along with extension, VS Code bridge, Karabiner generation/lint, install, packaging and site gates. Signed v1.0.264 (270), executable SHA-256 `c11619f3b0d4f21b151dbb0d007779cf16dce56c978c88aa380cdda7e605ee7f`, was installed after the heads-up and dedicated Quit action. Stable signing, the receiver socket, unchanged settings/Karabiner/SDK hashes, and the unchanged Agent Flow PID were verified. Live whole-desktop restoration was not triggered during Ethan's active work; the physical repair marker remains until acceptance. The working tree already held the installed parent source but contains unrelated staged/untracked work, so the incremental patch is preserved privately with the rollback rather than publishing a partial dependent tree.

## Stay feedback is request feedback, not restoration proof (2026-10-17)

Ethan requested a visible Stay notification and explicitly removed Organize Windows' static X marker because the historical report did not prove a current failure. Preserve the retry fix and Quit App's separate guard. Emit one silent native notification per completed attempt even when the originating HUD no longer shows: `Stay` / `Window restore requested`, or `Window restore could not be requested`. Log request entry, shortcut submission or the concrete pre-dispatch failure; a submitted key event is not a completed external restore.

The installed Codex Completion sender now resolves every title from a real chat ID and rejects non-chat notifications without one. Do not reuse it for Stay by guessing a chat or bypassing its title rule. Use the already-installed general Heads-Up sender after exact bundle-identity validation, with Agentic Mouse's own native notification permission as the portable fallback. A labelled Stay test notification was delivered and read back through the general sender; no Stay restore was triggered by that test. The prior live logs contained neither a restoration receipt nor a current failure, so they did not establish that Stay was broken or that it had finished moving windows.

Installed verification: signed v1.0.265 (271), executable SHA-256 `a9d2df2e7c223fa318969ab9118288c2b5ac68bac29f52911f258c7d651d6788`, passed the fresh clean build and 969-test suite (two skipped), plus the existing bridge, generator, packaging and site gates. The new process owns the receiver socket; Accessibility, iCUE and self-recovery remain ready. The live config, Karabiner and iCUE SDK hashes were unchanged, and Agent Flow kept its original process. Notification delivery was tested independently; a full Stay layout restore was not triggered over Ethan's active workspace.

## Stay's restore shortcut must not pass through a recording chord (2026-10-17)

The former Control-Option-Shift-Command-A sender entered Control-Option-Shift before adding Command and again during release. The 17:04 live traces correlate those Organize Windows attempts with Agent Flow's Primary start/stop events; logging a completed shortcut post did not prove that Stay, rather than a competing listener, handled every event. The old event-array test asserted the colliding sequence itself, so passing it was not cross-application acceptance.

Ethan explicitly requested a different Stay binding. Stay and Agentic Mouse now share physical key code 0 with Control-Option-Command (`ModifierFlags=1835008`), with Shift absent from every down/up event. Preserve the balanced lifecycle and test every event against both Agent Flow modifier-only recording chords, not just the final action key. Do not change the physical mouse map, Karabiner, or Agent Flow shortcuts to repair this collision. The mouse still requests Agentic Mouse's action, which emits the configured Stay shortcut; it is not a direct restore API.

Stay's native settings menu was disabled in its background-only runtime, so the scoped repair preserved its keyed-archive shortcut representation and changed only `RestoreAllWindowsHotKey` through CFPreferences while Stay was normally stopped. Both automatic-restore preferences were false before the reload; full preference comparison afterward proved that only the shortcut key changed. The previous preference file and signed app are retained in the task's rollback folder. Never rewrite a whole Stay preference file or its saved layouts to change one binding.

Signed v1.0.266 (272), executable SHA-256 `bd343a7050c3439155fbd72c0dea68540ff089cd901ed28b84fd376b2202a04d`, passed 34 focused tests and the full 970-test suite (two skipped), plus bridge, generator, packaging and site gates. The new process, signature, source fingerprint, receiver socket, Accessibility and iCUE state were verified. Agent Flow retained PID 6508, and Agentic Mouse config, Karabiner and iCUE SDK hashes were unchanged. This verifies the installation and no-Shift event contract; a full-layout restore over Ethan's active workspace and physical mouse acceptance were deliberately not claimed.

## Verify user-account display persistence after Stay arrangement repair (2026-10-18)

A successful displayplacer repair and enabled Stay Restore did not prove every macOS persistence layer agreed. Read-only inspection found the corrected arrangement in the machine-wide WindowServer display record while the current hardware host's user-account ByHost record still held the previously failing arrangement. Resolve the current host dynamically; other ByHost files can belong to previous hardware and are not current evidence. The discrepancy was verified, but causal attribution of the reversion to that file or cable order was not.

Opening System Settings > Displays > Arrange and clicking Done without a change did not update the user record. An attended supported Samsung refresh-rate change from 60 to 30 Hz and immediately back to 60 Hz updated both records to the intended arrangement. Back up first, send a heads-up for the possible flicker, preserve every display mode/origin/main-display choice, and verify both persisted records plus Stay Restore and actual target window frames afterward. Never edit WindowServer preference files directly or turn this into runtime automation.

Verification found unchanged Stay database tables and preferences, restored original display modes, enabled Restore, exact Chrome/VS Code half-screen frames and the saved OBS++ main-window frame. Ethan confirmed restoration was working. Persistence across a later reconnect or restart remains unverified; do not promise permanent prevention. Private evidence and rollback: Codex task 01a14fec-eb3c-78c1-a328-c197d36b9b58, outputs/stay-repair.json and work/windowserver-user-before.plist.

## Wand-only VS Code review shortcuts

Two virtual HUD slots follow Switch App only in the wand home view while VS Code is frontmost. Keep them out of PhysicalCell.all, public raw-value construction, physical mouse layouts and transports. Render and navigate the same extended middle row; changing the foreground app removes the slots and revokes any held review.

The Middle press sends a bounded review-mode context lease to Wand Receiver, which reuses its existing straight-to-circle scroll detector and ordered Better Git review session. Physical release finishes; stale context, lost navigation, HUD dismissal or app loss cancels. A seven-degree step remains one review ratchet. No duplicated Git staging algorithm or physical mouse binding is needed.

## Persistent wand HUD has no maximum hold duration

The persistent controller previously closed a healthy held gesture after 30 seconds because its watchdog checked absolute start time as well as the last valid report. Only the last valid report should expire: stationary reports count as activity, while missing telemetry still releases held actions safely. Regression tests cover two-minute navigation and operation holds, normal release, and loss of telemetry after a long healthy hold. An idle parked HUD already has no inactivity deadline.

## Persistent review selection and screenshot lifetime

A selected VS Code review mode is separate from transient hover and held-operation state. Keep its heartbeat alive while the main HUD is hidden, but only advertise the mode when VS Code is frontmost. Explicit session teardown clears it. The receiver temporarily lends Bottom to screenshot pointer interaction without dismissing the coordinator; capture completion resumes the same HUD. Table rest and absolute gesture age do not dismiss a healthy explicit HUD.

## 2026-10-18 — Persistent wand review state

A selected wand review mode is distinct from hover and HUD visibility. Preserve it on HUD dismissal and app switching, but clear it on lock/reset. Keep its short heartbeat active while hidden so stale context still fails closed. A healthy held control has no absolute duration cap; only lost telemetry cancels it. Use a separate tap activation packet so a tap can select review without starting a staging hold. The signed 1.0.268 candidate passed full native checks; physical wand acceptance remains separate.

## Wand review hold caption (2026-10-19)

The mini indicator now says `(hold to commit set)`. The receiver owns one long-press staging action and freezes review navigation until Middle is released. A short press cancels and exits. Preserve the existing non-activating, click-through panel above Agent Flow; “commit set” still means staging, not a Git commit.

## Wand HUD placement above Agent Flow

The mini review indicator already queried Agent Flow window geometry, but the main wand presenters still chose screen centre. Both native presenters and the indicator now share a bottom-centred placement helper. On-screen recorder panels on the same display raise it by their actual top edge plus a gap; normal Dashboard windows and unrelated displays do not. Poll recorder geometry only while visible, and remeasure the animated wand selection only when that geometry changes, preserving the existing no-flicker focus-only update path. Physical mouse corners remain unchanged.

## 2026-10-20 — Voice toggle parity with Hello Chat

Ethan confirmed Corsair 12 Voice works and requested clearing its stale cross. Match Hello Chat’s verified `composer.startVoiceMode` binding (Hyper-F17) through the existing exact-device Karabiner route, not the older global `realtimeVoice` Control-Shift-V route. This supersedes the September global-shortcut lesson. One deliberate button press toggles Voice; never blindly retry a start since it can end an active call. New Chat remains Command-N. Read actual Voice controls for start-only/end-only automation; process-wide microphone activity alone does not prove a call or dictation. No call should be opened/ended merely to test packaging.

## 2026-10-24 — Separate unheld aiming from armed adjustment

An armed Switch App treated every new navigate stream as a held adjustment; the receiver also stopped forwarding NAV after release. A dedicated hover phase admits passive aiming only from the visible armed Switch App session, retains its dotted state while resting on it, and clears arming on leaving. The existing navigate/press path continues to own held Command-Tab and releases/cancels through the shared coordinator. Hover never opens a hidden HUD or dispatches a key. Receiver and native protocol changes must ship together; do not infer physical-held state from a generic motion stream.

## 2026-10-24 — Preview Switch App hold qualification without key output

The receiver’s existing tap/hold threshold emits one qualify event on the held navigation ID. Native stores qualification on that hold and reuses the existing dotted pointer-focus presentation only over Switch App; it does not arm the next operation or send Command. Release/choose still owns actual arming. Moving off the card removes the preview; moving back restores it within the same qualified hold. Stale IDs and hidden HUDs do not qualify.

## 2026-10-24 — Share HIGH mouse output with held Switch App

The receiver is the single source of truth for the normal mouse's adaptive HIGH response. Persistent motion can carry optional cumulative `mouseX` counts, excluding Bottom LOW. Only held Switch App consumes that field; HUD navigation and other wheel cards continue to use their existing angular stream. Convert HIGH count deltas by the fixed 86.4 reference gain into the existing seven-degree detent tracker: 604.8 counts per reference step, with the same hysteresis, visual feedback, and six-step packet cap. This is a unit conversion, not a second sensitivity curve.

The first HIGH value only establishes a baseline. Switching between missing and present HIGH telemetry resets the residual and skips that transition sample; never replay cumulative travel from a stale stream. Old receivers without the field retain the original angular behavior. Validate the optional field only on motion, reject booleans/non-finite/out-of-range counts, and preserve existing gesture-ID/sequence/teardown gates.

## 2026-10-24 — Shared HUD gesture grammar

Ethan's Copy/Paste click inserts Space; naming only Copy/Paste hid that result. `ModeHUDGesture` now owns a card's optional click result, held-motion action and supported source. Wheel controls create metadata from the same control definitions, and grid, wand typography and website export read the same display title. The arrow belongs to the held result; a small Click / Hold key explains the grammar. Source-incompatible held actions never claim a working wand adjustment.

When cloning an app definition to recolor its identity, retain typed gesture metadata as well as title, artwork and status; recreating only the old title loses the visual and accessibility cues. Typography tests must measure `displayTitle(on:)`, including the motion arrow, rather than the unadorned action name. Offscreen ImageRenderer cannot draw AppKit native glass; use the existing card renderer with a neutral fill for visual inspection while live presenters retain native glass.

## 2026-10-25 — Review selection terminology

Ethan replaced the wand review caption “hold to commit set” with “Hold to commit selection” and requested selection throughout the related user-facing wording. The pending selection is still staged by the same Middle hold; this does not create a Git commit. The old phrase remains only in historical notes or mapping comments for searchability; unrelated Set types are unchanged.

## 2026-10-25 — Transparent circular wand HUD

Ethan's “square background” was wandBody applying the shared outer panelBackground, including glass and perimeter. Remove that background only from the circular wand root; the ordinary mouse grid retains it. HUDPanel is already nonopaque with clear background, and the scaling host does not fill its root. Window-wide alpha does not create an opaque rectangle. Pixel-alpha tests compare wand outer points against both mouse-grid backgrounds and verify filled card interiors; the native panel/hosting test preserves click-through/nonactivating transparency.


## 2026-10-25 — Card-masked wand glass and screenshot context lifetime

Removing the circular HUD's outer glass also removed the substrate under its translucent cards. Keep the shared native glass configuration, but mask the wand backing to the exact drawn card silhouettes; leave gutters and the exterior clear. Native hosted glass needs an AppKit layer/image mask, not an assumption that SwiftUI clipping reaches the effect view. Verify real native glass over a high-contrast backdrop as well as renderer alpha, and move each focused card, text, outline and backing to the same resting lift pose. Armed marching dots use one bounded-rate phase policy; hover stays solid, adjustment keeps its detent feedback, Reduce Motion is static, and hidden models omit the animated outline.

The Screenshot interaction can outlive the HUD's two-second follow-up linger. Renew screenshotActive on the existing controller heartbeat through the hidden selection, then publish false immediately on completion/cancellation; locked-session output is false. Keep the existing native screenshot controller/event-tap lifecycle. The receiver's Bottom triple-click uses a strict version1 UUID start-only command; retries never toggle capture off, and recent64 event IDs remain consumed after completion/cancel. The physical mouse screenshot toggle is unchanged.

Receiver-shaped tests through the real wand coordinator, virtual wheel and keyboard executor confirm negative vertical tilt (Up) emits Command-C and opposite tilt emits Command-V; an unused tap remains Space and unheld hover cannot operate clipboard. This check did not reproduce Ethan's reported physical Copy/Paste failure; do not invent a direction reversal or call it a proven physical repair.


## 2026-10-26 — Wand chat readiness and shared reminders

A fresh-chat result is a point-in-time input-focus proof, not a replayable grant to record. Retire successful operation IDs, reject stale requests, check cancellation after each asynchronous boundary and before activation, and never retry an indeterminate create. Keep Terminal Apple Events on a serial queue with no embedded activation; a cancelled queued script must not run. The coordinator renews the display lease and bounds an unresponsive create separately. Claude Code readiness must inspect the newest prompt, since a previous empty prompt above a trust choice or typed draft is not ready. The installed CLI's empty prompt can contain the non-editable Try placeholder.

Keep Creating chat, repeat-key hints and review reminders in the same native non-activating slot. Creating chat has priority, then the Keys hint, then the latest review selection. Keys arrows, Space and Backspace finish their key-up lifecycle while retaining the same HUD card; other one-shot actions still close it.

Ethan's double Middle review toggle uses the existing persistent selection and context transition, not a separate selection store or synthetic staging event. Receiver owns the approved up-to-300ms click disambiguation and cancellation of a pending Better Git session; native toggleReview only changes changes/files while VS Code is frontmost. Keep a bounded history of toggle IDs: remembering only the latest ID permits an older duplicate arriving after a newer toggle to flip the mode again.


## 2026-10-26 — Held-centre Switch App and creation audit

Historical Switch App dwell behaviour; Ethan retired it on 29 October 2026. See the release-to-select contract below.

The native wand controller can promote the same qualified navigate hold into Switch App adjustment after0.75seconds continuously centred after qualification. Reuse the existing0.25second watchdog and require telemetry no older than0.5seconds, same page generation and live home navigation. Leaving the centre or a telemetry gap restarts residence. Carry the same gesture ID, sequence and last cumulative angle across arming; reset HIGH metric state so the first mouse count is only a baseline. Ordinary release ends Command once and consumes the receiver's trailing choose, while shorter holds keep the existing second-hold flow. No receiver or mouse mapping change is needed.

Unexpected Codex Voice activation cannot be attributed from New Chat and Voice mappings alone. Log accepted Codex newTask and toggleVoiceMode requests with source, cell and native/app transport through the coordinator's existing notice sink. This captures requested actions rather than claiming Voice actually started; never log prompt text or recorded speech. The retained16October incident still lacks its initiating input.


## 2026-10-26 — Shorter held-centre dwell

Historical threshold only; the timed centre promotion is retired, not the current behaviour.

Ethan shortened switchAppDwell from750ms to500ms of continuous home-centre residence AFTER receiver hold qualification. This changes only the dwell parameter: pointer timing, freshness500ms, watchdog250ms, HIGH baseline and release lifecycle stay unchanged. Preserve boundary coverage just below500ms and just after it, plus leaving/returning and pre-threshold release. The earlier750ms note is historical, not the current setting.


## 2026-10-27 — A stalled iCUE request must not freeze mouse input

A live sample found the main thread permanently waiting inside CorsairGetDevices, called by the two-second recovery probe. Both mice stopped because the main thread also owns input dispatch and the unlocked-session heartbeat. Restarting only the hung Agentic Mouse process restored a responsive event loop.

Run vendor IPC through the single bounded ICUEVendorCallExecutor. Each call owns its C buffers on the worker, waits at most200ms at the synchronous boundary, and admits no backlog while a prior operation remains stuck. Later completion must not overwrite the caller's fallback or dereference expired buffers. Keep Swift session state on its existing main queue; retire and invalidate callback contexts when connection/subscription fails or times out. All disconnect, device/property reads, lighting and key-control requests use the same executor. Library loading itself only resolves the C entry points.


## 2026-10-27 — Split layout follows the main external workspace role

Ethan's “Dell” split is the main external workspace display. Resolve that role from the current primary display, excluding the built-in panel; if the primary is built-in, accept only a sole external display. Do not persist or match its name, UUID or dimensions. Runtime UUID and geometry remain a transaction identity so a hotplug/reconfiguration cancels old writes. Equal-size external screens are safe when one has the primary role; multiple external screens with a built-in primary remain ambiguous.

This incident's saved UUID still matched. The native probe reproduced an independent lookup failure: several Chrome windows had identical frames, and WindowServer titles differed from Accessibility titles. The old matcher discarded a unique public AX main-window identity whenever a nonempty title had no exact match. Apply the existing main-window fallback to that case too; never guess when multiple candidates remain. Skip normal-layer popovers with no standard AX-window frame rather than declaring the app absent. Diagnostics record only app bundle, counts and geometry, never window titles.

The final native probe swapped both half-screen layouts four times, checked their frames and restored both originals. Hardware-free regressions cover changed UUID/resolution/enumeration, primary-role changes, equal-size external screens, laptop-only/ambiguous layouts and stale window titles. Physical mouse acceptance remains separate.

Monitor audit: all mouse/keypad HUDs enumerate current NSScreen instances and reconcile screen-parameter changes; wand HUD/reminder placement uses live screens/recorder geometry; hovered window resizing uses current window coordinates; Chrome Space restoration resolves current Space membership; Brightness/Spaces/Mission Control/App Exposé/Magnet use system shortcuts rather than persisted monitor IDs. Stay's saved layouts belong to Stay and its supported repair workflow, not this selector. No other persisted screen-ID selector exists in Agentic Mouse Sources/Scripts.


## 2026-10-28 — Mouse reasoning must use Model Bar's focus path

**Superseded — 2026-12-10:** Ethan now requests configured Codex keys directly, without composer discovery, activation or state readback. The parser and private balanced transport remain; background/non-composer-focus Speed and Reasoning effects are unverified. See the current app-modes contract. This note preserves the earlier requirement as history.

Agentic Mouse speed already sends background `codex-model-bar://speed-up` and `speed-down` requests into Model Bar's `SpeedSwitcher`, which owns intended main/side composer discovery and `SpeedInputFocus`. Reasoning still posted Hyper-F18/F19 directly, bypassing the toolbar reasoning slider's focus handoff. A direct shortcut does not establish that the intended composer owns keyboard focus.

Route mouse reasoning through strict `reasoning-up` / `reasoning-down` Model Bar actions. Keep mouse physical-cell ownership, polarity and detent reconstruction in Agentic Mouse; keep composer selection, draft preservation, actual configured reasoning keys and focus restoration in the existing Model Bar implementation. Share the established nonactivating URL relay with speed, require the existing session/Accessibility gates before dispatch, and report only sent until Codex acceptance is observed. Retain the dedicated keyboard bindings for ordinary keyboard compatibility; they are no longer the mouse reasoning transport.

The focused Codex executor suite passed 20 tests before cancellation wiring. The broader suite passed 1,124 tests with four skips and zero failures before the last cancellation wiring. The final focused executor run passed all 21 cases, including release/teardown cancellation after lock, blocked-session/permission cases, both reasoning directions, a missing handler, nonactivating transport and absence of raw reasoning keyboard events. Live installation and actual Codex acceptance must be recorded separately from these checks.

## Physical BetterGit staging across app switches (2026-10-28)

- A physical staging hold belongs to the Code window/review captured at Begin. App focus changes must not stage, clear, re-target or emit fallback keyboard input. Default Karabiner and entered VS Code mode use the same private per-window socket lifecycle; Magic Wand retains its existing transport. BetterGit background-hold protocol 1 (introduced in 1.2.136) must be active before these generated rules are installed.
- Physical release owns Finish; short release owns its existing boundary; adjacent Undo owns Cancel. Lock, sleep, disconnect and explicit teardown abandon without staging or Undo. Keep heartbeats while held, source ownership until physical up, FIFO admission replies and the existing 300 ms wheel-idle cutoff. Probe only while selecting a new window; never rediscover a live gesture.
- Gallery-installed extension is not proof of active code. Developer: Restart Extension Host may terminate an unrelated API debugging session; preserve the debugger and report that activation boundary rather than forcing Restart Anyway. Tests prove the native state machine/private socket contract, not a physical mouse acceptance.

## Held staging release survives ambiguous acknowledgements (2026-10-28)

- The original private mouse transport treated a missing 250 ms admission reply as a permanent hold failure. Live native failure logs preceded BetterGit transport-abandon logs by the lost-heartbeat interval. Do not infer which syscall failed from the older generic log, but do not drop the entire selection solely because one admission reply was late.
- Native retries retain the exact pinned socket, gesture ID, sequence and sorted JSON payload, with at most four 250 ms exchanges and a fresh source/session gate before each attempt. Explicit rejection is authoritative and is never retried. BetterGit must advertise terminalReceiptReplay before this client is enabled; completed terminal replay returns the receipt without running staging twice. Keep the original three-second lost-owner expiry, queue bound and no-retarget behavior.
- Register the physical hold heartbeat timer in common run-loop modes. Log packet phase, sequence, attempt count, elapsed time and result without file names or selected text; this distinguishes an unanswered packet from explicit rejection on later incidents.


## 2026-10-29 — Wand holding alone never activates Switch App

Ethan retired the held-centre dwell: “if you hold it, nothing happens until you let go or like select one and then let go.” The receiver-qualified dotted outline is visual only. A healthy held HUD gesture may last indefinitely, moving the outline without pressing Command or entering adjustment. Release selects the outlined card, or arms Switch App / an adjustable wheel card for its deliberate next hold. Preserve ordinary tap/click/double-click, review/stage holds, the centre Mouse button and physical mouse mappings. Keep stale-telemetry and locked-session teardown; removing timed promotion does not remove those safety boundaries. Regression coverage must include a sustained live hold beyond the retired threshold, watchdog ticks without activation, release-to-arm followed by the next adjustment hold, HIGH rebasing, and lock/lost telemetry.


## 2026-10-29 — Receiver release selection and Switch App loop ownership

The receiver's held-release contract is a final cumulative motion, park on the held gesture ID, then choose with its own fresh ID and sequence1. Native park retains the outlined card; choose owns the action exactly once. Utility and the wand home both use `.modes`, so tests must check `isWandHome` and page generation as well as the page enum. Wire-shaped regression coverage now includes Utility, Keys, the app submenu and ordinary home actions, with duplicate terminal commands. A passing native sequence alone does not prove the physical receiver delivered its terminal command.

The receiver owns the existing directional scroll-loop implementation. Native must not duplicate that algorithm. Version1 context carries `switchAppAdjusting` only during an allowed, same-generation, healthy selected Switch App adjustment and accepted native Command ownership. It is false while merely aiming, qualified/dotted, armed and waiting, passively hovering, adjusting another control, released or torn down. Reuse the existing context callback/watchdog, freshness, cumulative mouseX baseline and bounded detents. Missing or stale context disables receiver continuation; timed home-centre activation remains retired.

## 2026-10-29 — Dots mean locked adjustment, never an aiming preview

The older qualified-hold preview drew dots while the initial hold still navigated wedges. That looked like the locked "dotted mode" Ethan now expects, even though no adjustment had been selected. Qualification remains a receiver heartbeat only. Freely aiming, including returning to the centre or parking before choose, keeps a plain outline. Only choosing an actual adjustment may draw dots; its unheld motion then adjusts that control and cannot select other wedges. Native regression tests distinguish qualification, free aiming, park, choose and the locked stream. Software checks do not establish physical acceptance.


## 2026-10-30 — Local candidate signing and distribution signing are separate

A locally attended replacement needs the same Developer ID designated requirement as the installed app so Accessibility trust survives. An automatic timestamp request can fail independently of that identity. The canonical packager now uses `--timestamp=none` only for a stable Developer ID `INSTALL_CANDIDATE=1`; distribution builds retain hardened runtime and a secure timestamp for notarization. A real canonical release candidate packaged, passed strict/deep signature and installed-requirement checks, preserved the embedded SDK, and was installed successfully. Packaging/version/supervisor and installation tests passed afterward. Do not fall back to ad-hoc signing or reset TCC.

## 2026-10-30 — Wand pill: one title line, one dot-separated subtitle line

Ethan rejected the review reminder's three stacked rows (“This shouldn't be double line”) and asked for a wider pill with a smaller subtitle, short hints separated by a vertically centred dot. `WandIndicatorContent` now owns each pill's title, symbol and hints, and `WandReviewIndicatorView` sizes from the same rounded-font metrics it draws. Two measured lessons: SwiftUI can draw the rounded face about a point wider than AppKit measures, so fitted text keeps 2 pt slack; and small sizes of the system font are relatively wider, so a narrow-screen fallback must re-measure at each candidate scale rather than scale linearly. A drawn circle, lifted from the line-box centre to half way between the x-height and cap-height centres, reads as centred in mixed-case hints. The wording became `Hold to stage selection · Double-click for Stage files mode` (staging, never a Git commit).


## 2026-10-31 — Extend a submenu without moving its existing ring

Wand outer shortcuts are page-specific. Keep the existing inner-ring cell as
parent, add its outer cards to that page's legend, and route their release through
the existing native action executor. Validate layout membership before accepting
an outer-cell action so a stale cell from a different page cannot fire. Utility's
Select all → Backspace → Copy preserves the existing Select all and Keys Backspace
positions; the rendered third layer fits the original transparent frame.

Wand direction exceptions belong in `WheelChordControl.wandRightDirection`, not
in the shared physical-wheel mapping. Spaces uses dragging semantics while all
other controls and physical mouse wheels keep their prior direction mapping.


## 2026-10-31 — Snapped-window drag restoration shares the snap transaction boundary

Keep the first pre-snap size across repeated built-in snaps and monitor hops only while the window still matches its last accepted frame. A manual resize, close, or move without the hardware left button held invalidates that memory. Observe resize as well as move and destruction; a move-only observer misses stationary resizing.

Restoration and snapping use one serial AX worker. A newer requested snap invalidates queued restores immediately, and entry/source/global generations plus fresh input permission and hardware-button checks guard each restore write. Normal source release cancels pending output while retaining the original size for a later drag; lock and global teardown discard the tracking. Successful AX setters and matching readback are required before reporting restoration. Focused fake-window and queue tests verify these boundaries; they do not establish real application drag acceptance.


## 2026-10-31 — Fill the reserved wand band without shifting Zoom

The home Utility wedge reserves a thin second-layer band even when its legend has no card there. Brightness now fills that band using the existing Utility gesture, accent and adjustment route. Keep Zoom on layer 2, with identical wedge geometry and navigation reach; adding a layer-1 card must not move the inner ring or affect physical mouse mappings. Offscreen render fixtures cover the new band and existing third-layer Zoom without opening a live HUD.


## 2026-10-31 — Resize a dragged-away snapped window in place

Restore only the original size during a title-bar drag. The 315/316 implementation also wrote a pointer-adjusted origin; the upstream synthetic Mac mini harness reported that macOS then reapplied its original drag grab offset on the next movement, undoing the position write. This is upstream harness evidence, not Ethan's physical acceptance on this Mac. Keep macOS in charge of position and verify size alone because origin can legitimately change while AXSetSize runs. Preserve the existing entry/source/global generation gates and held-button checks.

In-place restoration preserves the original grab offset, not the pointer's fraction across the snapped title bar. A grab near the far side of a wide snapped window can therefore lie beyond the restored narrow window. Do not claim that every grab stays under the pointer, or fix it by restoring the rejected mid-drag position write.

## 2026-10-31 — Keep screenshot recovery separate from a real Space change

The old screenshot-completion path called the same reattachment routine as a real Space change: discard all active panels now, then discard them again after 500 ms. Even healthy on-screen HUDs therefore lost their window and SwiftUI presentation state twice. Screenshot completion now reorders the existing panels and checks `isOnActiveSpace` after settling; only a remaining stale panel causes the existing bounded recreation. Hidden models never reopen. The native window-identity tests cover healthy, stale and explicitly hidden cases; actual screenshots and physical acceptance remain distinct evidence. Preserve the stronger real-Space-change recovery.

## 2026-10-31 — Test liquid navigation with continuing input, not only ideal spring frames

A live AppKit/SwiftUI probe reproduced the remaining wand selection snap: applying the 30 ms pull animation to the same Shape as the 300 ms selection spring lets a later pull-only update retarget the entire animatable vector. With 30/60 Hz updates the outline reached 90% in 55–60/37 ms, versus 155–160 ms without that interruption. Removing only the short pull modifier preserved the spring in the probe. The ideal `WandMorphReplay` geometry checks do not exercise these intervening SwiftUI transactions. The animation correction is not part of native318, which changes only home Zoom placement and screenshot recovery; validate any future fix against continuous input and the actual HUD.

Native320 gives the navigation shape one animation owner keyed by the selected cell. Pull remains live without starting another animation transaction. `WandNavigationMotionTests` runs that exact SwiftUI modifier in a real non-activating panel and compares the selection spring with and without continuing pull updates; the initial installed-build run reached 90% at 144 ms in both cases. This catches the earlier interruption without claiming physical wand acceptance or changing the separate adjustment-ring animation.

## 2026-10-31 — Preserve the incoming direction when returning to the centre

The centre disc's live pull must not retarget `wandFocusAngle`. During a wedge-to-centre spring, the partly collapsed outline still uses that angle to locate its wedge-shaped end. Updating it from the centre pull turns the return into a detour, even though the final disc looks correct. Keep the previous card angle while the centre is selected; its disc lean already uses `pullX` and `pullY` independently. The regression exercises every home-ring card with several changing centre pulls and preserves the existing short-way ring navigation. The test failed before removing the centre-angle retarget and passes afterward. (Codex task: 01a1930f-a345-7bb0-a9a7-c6e9d8222b83)

## 2026-10-31 — Wand home is an active coordinator for the Default action map

Do not reject a Default action merely because its coordinator is active: the wand home HUD deliberately stays open while invoking those actions. Use `ModePickerCoordinator.acceptsDefaultInput` for that boundary; it admits inactive coordinators and the active wand home, while rejecting wand child pages and physical-mouse modes. The old generic active-mode guard rejected every repeated wand YouTube rewind despite valid receiver clicks; Forward shared the same error. Keep feedback on the visible wand presenter. Exercise both press and release when testing entry into a wand child page, because home navigation acts on release.

## 2026-10-31 — A dotted-card unlock click outranks the used-adjustment guard

The receiver classifies a HUD-button click by timing and delivers `activate` after its double-click window. A short press can still carry movement. If that movement emits an adjustment step, `consumeNextTerminal` must not swallow the click that should unlock an already dotted card. The same delivered click must unlock when its preceding navigation/park messages were lost; routing it as a new card activation used to immediately select the card again. Resolve that explicit unlock after releasing any held output, before the used-step guard or new card activation. Never press the card again to unlock it. Keep true held releases selected, unheld movement inert while selected, and double-click dismissal independent. Receiver-shaped tests reproduce both failures and continue from Copy/Paste to Enter without closing the HUD; they do not establish the health of the physical button contact.


## 2026-10-31 — Keep Codex control moves in the canonical cell map

Ethan moved Speed to Corsair 3, Pin/Unpin to Corsair 1, Open side chat to Corsair 4, Reasoning Effort to Corsair 6, and Chats Selection to Corsair 9. Resolve those as shared physical cells so Razer receives the corresponding printed 1, 3, 6, 4 and 7 positions. Pin remains a click while holding cell 2, including the initial cell-2 entry into Codex; moving it must never alter Default Screenshot or Horizontal Scroll. CodexMode owns the pin, speed, reasoning and chat-wheel cells; action lookup, wheel arming, diagnostic feedback, automatic/manual entry and HUD export read that owner. A moved wheel card also changes the shared wand page, so gesture fixtures must aim at the new card instead of retaining the old numeric position. Keep all output shortcuts, wheel polarity, timing and Model Bar dispatch unchanged when only the layout moves.

The shared wand ring order was a separate numeric list. Keep that ring ordered by semantic CodexModeAction/cell constants so remapping the physical mice preserves the wand's established Speed/Reasoning and chat/voice groups. This is distinct from changing the physical-grid HUD positions. Full-suite verification caught stale wand gesture fixtures still aiming at former cell 4; those fixtures must follow the current reasoning cell.

For Pin wording, Ethan rejected the bare `+ Hold 2` cue. Keep the base action `Pin/Unpin` and attach the actual held modifier cell as typed legend data. ModeHUDLegendItem.displayTitle and accessibilityDescription derive its source-specific displayLabel, so the native grid and public exporter say `+ Hold Corsair 2` or `+ Hold Razer 2` from one mapping. The existing wand-title override still wins and shows only `Pin/Unpin`. Verify a differently numbered mirrored modifier in the title test so future moves cannot leave a hard-coded number behind.


## 2026-10-31 — Codex Voice must avoid the global modifier stream

Ethan reported Voice mode starting Agent Flow recording and supplied the Codex Toggle voice chat settings screenshot. The configured command is composer.startVoiceMode on Hyper-F17, matching HelloChat/HeyChat. The physical mouse generator had emitted that entire chord as native Karabiner keys while the app/wand route posted to the Codex process. Route both explicit and automatically detected Codex Voice presses through ordinary app select phases, with no global F17/modifier output. CodexModeActionExecutor uses a voice-only private-state event sender with fresh timestamps, as HelloChat VoiceBridge.post does; keep other shortcuts on their existing transports. Generator checks must cover both mice and both Codex entry routes, plus release ownership, and event tests must inspect private source state and exclude system/HID posters. The exact triggering modifier in the reported incident was not captured; the verified difference is global versus private process delivery. Do not start or stop a real call as an installation test.

## 2026-10-31 — Opening wand taps own Switch App despite live aim jolts

A short opening HUD-button tap is classified by the receiver's `activate` phase. It must quick-switch once and hide the transient HUD even if a hard press moved the live outline onto a neighbouring wedge. Route only an opening home `activate` to Switch App; keep genuine held `choose` releases on the immediately live outlined card. Do not add a motion hold-off or delay the outline to conceal the jolt. Regression coverage drives three hard opening taps through both the still-concealed and expired-concealment paths, plus the unchanged held-release card selection.

Tests for a later tap on an already-open HUD must aim through unheld `hover`, then send `activate`. An opening `navigate` followed by `activate` intentionally quick-switches; using that sequence to test Clipboard or Review selection asserts the retired behavior. Keep the separate opening-tap regression so updating those fixtures cannot conceal a live aiming delay or change held `choose`.

## 2026-10-31 — Faster Switch App keeps the single HIGH sensitivity owner

Ethan requested a faster held Switch App chooser that follows the overall sensitivity slider. The receiver already supplies gain-adjusted cumulative HIGH `mouseX`; the native controller adds a fixed 1.5× chooser boost after its unchanged 86.4 unit conversion, while the angle-only fallback gets the same boost. This supersedes the earlier 604.8-count step size: a reference-gain step is now 403.2 counts. Keep the first sample and every metric transition as a baseline only, preserve immediate reversals and bounded detents, and leave normal pointer, LOW and HUD aiming untouched. Tests cover the extra speed, both directions and mouse/angle transitions.


## 2026-11-01 — Keep wand glass-mask animation on the vector path

The native wheel mask previously painted a complete Retina RGBA bitmap for each card-lift frame. A live process sample attributed work to that path. On macOS26 the same contours can be attached to a CAShapeLayer mask instead; transform SwiftUI y-down coordinates into AppKit y-up coordinates once and disable implicit layer actions because SwiftUI already supplies each spring pose. Keep the older NSVisualEffectView maskImage fallback. Contour, gutter, orientation and interrupted-lift tests must remain unchanged. A local200-frame preparation benchmark measured181ms for bitmap creation and0.059ms for path transforms; this is mask preparation only, not measured end-to-end HUD latency.

The shared HUD size slider now recognises a simultaneous double tap after track updates and resets through HUDScaleStore to its existing50-percent default. A native AppKit event test exercises the actual slider so a second track position cannot overwrite the reset; ordinary dragging and persistence retain the same source of truth.

## 2026-11-01 — Guide the next wedge without freezing cross-ring travel

A shallow sideways path can enter the annulus between the centre-return and ring-reach radii without returning to the centre. Freezing the selected card there let it pass the app card unseen, then jump from Utility to Keys on leaving the annulus. Follow adjacent cards inside that band with wider angular hysteresis near the centre; keep the existing reach, return and saturation values. Tests cover slow paths, reversals, tremor, five actual page layouts and a complete receiver-shaped hover/hold/release into Chrome mode.

The centre's preview names the same real ring card that the next reach will select. Carry that optional aim through the armed presentation and use it for the outward morph angle. Keep legacy focus values valid, retain the incoming angle on a return and keep all physical-mouse behavior and adjustment ownership unchanged. Do not add a time gate or filter to repair geometric navigation.

Competing inward and sideways preview components must not multiply one another down to zero as both approach their boundaries. Normalize out their common attenuation, retaining the stronger progress while the weaker direction yields. The diagonal-progress regression failed on the initial implementation and guards against an outline appearing to retreat just before selection.

Ethan explicitly liked the preceding overall behavior except the aiming defects. The single cross-project [behaviour checkpoint register](https://github.com/EthanSK/magic-wand/blob/main/magic-wand/BEHAVIOUR_CHECKPOINTS.md) pins Agentic Mouse330 and Receiver190 separately; consult it before a future rollback rather than resetting unrelated improvements.

Repeated cumulative positions are stream keepalives, not new navigation. After a batched turn into the inner band, rerunning the one-neighbour resolver on zero deltas could keep stepping toward the old angle after the hand stopped. Ignore zero deltas before resolving selection. The regression reproduced App becoming Keys on unchanged readings, then passed with the guard; real movement and the controller's stream-liveness timestamps stay independent.


## 2026-11-01 — A used wand adjustment keeps its selected card

A brief held adjustment can emit a real wheel step yet receive the receiver's short-tap terminal. The old terminal precedence then unlocked the dotted card as well. Ethan clarified that holding to act must keep the lock, and a separate plain tap unlocks. Consume a used gesture before the plain-tap unlock branch; retain no-motion tap unlock, held-only listening and page/generation teardown. Clipboard and Codex Speed regressions failed nine assertions before this change; the focused native lifecycle/navigation checks pass after it. No pointer timing or physical mouse mapping changed.

## 2026-11-01 — Centre preview changes must not bend an inward outline return

The valid-wedge preview added a centre aim to the presentation. During an inward curve the actual navigator can remain on the centre while that preview rotates through other sectors. Applying every preview angle to the still-arriving outline made its wedge end detour toward an unrelated card, despite selection remaining on the centre. Keep the incoming angle when arriving from a card and while the centre pull radius shrinks; outward and constant-radius sideways aiming still update immediately. Reset the radius on hide or layout change. The regression drives actual navigator output through inward curves from all twelve home cards, plus constant-radius aiming, a fresh outward reach and reopening. It failed on the original source and passes after the guard. This is presentation-only; do not retune reach, hysteresis, button ownership or pointer movement to hide an animation defect.


## 2026-11-03 — Default Eyes begins atomically, behind a running-host gate

A separate default mode-on URI can overtake the keyboard Begin or arrive after an intentional toggle. Better Git146 supplies new Default-only begin bindings with initialMode=changes: Corsair Control-Command-Shift F13/F17 and Razer Option-Command-Shift F13/F17. Existing tagged Control-Option-Command bindings are occupied and must remain unchanged. The entered VS Code page and wand keep their original begin/finish paths.

Choose the new complete Karabiner lifecycle only while the native one-session Eyes gate is freshly leased. Snapshot the path in that selected manipulator: its readiness payload marks initialPreview=true, which alone adds initial=1 to bootstrap-on. Gate expiry during a held button must not change release, finish, cancel or its bootstrap marker. Legacy holds still need an unmarked bootstrap even on Better Git146; unconditionally marking every bootstrap would regress users whose host upgraded before the new chords were enabled. Explicit toggle/off URIs remain unmarked.

Qualify all live normal Code extension hosts before explicitly enabling the gate; installed files are not evidence of an activated host. The companion starts off, validates the supplied live Code/helper paths and observes their process lifetime. Watch exit/exec on extension hosts, and exit/exec/fork on Code main: routine Git/language-worker children do not change their parent host's identity and must not revoke admission or trigger qualification. Lock, sleep, writer failure or companion restart also invalidates admission. A new window/host requires fresh qualification. The existing short absolute-expiry lease fails back to the unchanged legacy path. No per-key delay or new Better Git registry protocol is involved.

Duplicate readiness for one active stage range must neither reset wheel progress nor restore Eyes after an intentional toggle. Local default initialization is once per hold and resets only with owner release/cancellation. Normal owner release still emits no mode-off URI before Better Git finishes its exact captured set. The focused Mini checks cover source independence, entered-page momentary behavior, legacy/modern URL distinction and real kernel process-exit revocation. Independent explicit toggle/cancellation URIs still lack per-hold identity; this batch does not claim to solve that broader ordering limitation or pre-ready adjacent toggles.

## 2026-11-03 — Recover Eyes admission from active-host receipts

Better Git147 and later publish one private activation receipt per Production extension host after command registration. Read its schema, capability, version, activation filename and PID/start-time identities against the actual Code window/extension-host set. Every reported window needs its own host and every host needs a matching receipt; installed extension files are never live proof. Reject unsafe permissions, symlinks, oversized input and stale process starts. The consumer never writes or deletes Better Git's files.

macOS ps pads the executable column after lstart, and Swift split(maxSplits:) retains the remaining leading spaces once the limit is reached. Drop that column padding before exact path comparison while retaining spaces inside executable paths. Use an actual padded process listing in the fixture: suffix-only path assertions missed this rejection, whereas the real producer/consumer check exposed it before installation.

Use filesystem/process/session events for requalification, including a previously missing or replaced receipt directory. Code main watches fork/exec/exit while qualification runs; extension-host watches use only exec/exit so routine Git children cannot trigger work on the input path. Read finite bounded CLI snapshots off the main thread, discard superseded results, and restore the existing short lease only after fresh complete proof. Lock, sleep and teardown clear admission; actual unlocked-session input permits requalification without restoring any previous HUD or held gesture. The real directory-event, replacement, process, lock/unlock and missing-host checks are hardware-free; live producer activation and physical mouse acceptance remain separate checks.

Code --status on macOS briefly launches a windowless Code helper through open. Do not treat that helper's launch/termination as replacement of the selected main: doing so invalidates every snapshot with its own query and creates a loop. Observe lifetime events for the selected main, host receipts for new windows, and activation of another main; recheck the selected target before admission. Give finite read-only CLI children a small explicit environment, because Code forwards that environment into open arguments. Never inherit credentials or another app's bootstrap settings, and never dump complete child command lines during diagnosis.


## 2026-11-05 — Signed updates and the recovery helper share one idle boundary

Sparkle owns update dialogs and archive verification. A pending Agentic Mouse replacement must wait for native modes, held wheel controls, screenshot work and a fresh read-only reply from the exact running Agent Flow PID. It must disarm and reap the SMAppService helper, then check again after that asynchronous operation; an installer abort restores recovery. Recheck on real input/state transitions rather than adding polling or padding. Public archives omit the proprietary Corsair framework; preserve it through the existing external SDK search path instead of modifying a signed update. Build provenance binds the trusted CI commit and archive hash before the signing Mac applies Developer ID and notarisation.

## 2026-11-05 — A signed package must also pass the real executable loader

The first Sparkle packages passed native tests, signatures and Apple notarisation but crashed before main because SwiftPM's executable lacked `@executable_path/../Frameworks`. Adding the framework to the bundle does not add its loader search path. Keep the executable target's explicit rpath, check every architecture, and run the packaged executable's read-only `--check-packaged-launch` before publication, including from the final extracted ZIP. That path exits before the instance lock, AppKit, hardware and recovery startup. The original working app was restored and both faulty releases withdrawn; never replace their immutable assets with different bytes. (Codex task: 01a1a84a-762c-7442-9d11-f21c470f3175)

## 2026-11-05 — Keep credentials out of child processes and diagnostic sinks

The VS Code status launcher can turn an inherited environment into visible `open --env` arguments. Every app-owned utility child now uses `ChildProcessEnvironment.minimal`, with only the explicit non-secret values it needs. The shared log facade and each sink also apply `LogRedaction`; direct sink calls must receive the same protection as ordinary logging. Synthetic credential tests cover recognized token formats, opaque known secrets, authorization forms, and the child allowlist. Diagnostic commands must select PID, parent PID and executable columns instead of full arguments or environments. Redaction does not revoke a previously exposed credential.

## 2026-11-05 — A Dock window must not change the mouse HUD lifecycle

Agentic Mouse now has a regular activation policy and one reusable native settings window. Keep HUD panels nonactivating and mouse-transparent, keep background launches windowless, and treat closing the settings window as separate from quitting. Route ordinary Quit through asynchronous recovery-helper disarm; preserve the system logout/restart and Sparkle-prepared termination paths. A local input monitor complements the global monitor for the app's own settings window, using the same locked-session refusal. Configuration reload must restart its receipt and pin observers after teardown. Password status queries check presence without loading the secret; password sheets block automatic installation while attached.

The installed desktop checks verified both live device states, source-specific legend switches with one panel per source on each display, HUD size/reset, cancelled password editing with empty Save disabled, configuration reload, and close/reopen without terminating the runtime. Physical button behavior and a live lock/restart cycle remain separate acceptance boundaries; these UI checks do not claim to reproduce either.

The separate showcase runner built its exporter but killed it on launch with SIGKILL; limiting compilation to two jobs alone did not fix that failure. Its workflow omitted the explicit Xcode26.3 selection used by the passing native gate. Keep website and native verification on the same documented toolchain, with two compiler jobs. The site exporter does not need a signed-app release when its build wrapper alone changes. These publication controls do not change input latency or native behavior.

## 2026-11-05 — Publication needs workflow authority when main moves during signing

Run41952378620 passed tests, signing, notarisation and the packaged launch check, then GitHub rejected release creation with403 after a later workflow edit changed main. GitHub's job token cannot receive the workflow permission required for that older source. The signing Mac already has an authorised EthanSK GitHub CLI login with the required scopes in Keychain. Remove only the publish step's GH_TOKEN/GITHUB_TOKEN overrides, verify that account, and publish the verified source without exporting its credential or relabelling the artifact. Preserve the failed run as evidence; a successful newer release does not erase it. GitHub documents this boundary at https://docs.github.com/en/rest/releases/releases#create-a-release . (Codex task: 01a1a84a-762c-7442-9d11-f21c470f3175)

## 2026-11-05 — Generate the native button-grid icon from its actual source (superseded 2026-12-22)

Ethan asked to turn the app icon's grid 90 degrees so its four columns and three rows represent the physical mouse buttons. Resources/AppIcon.svg is now the editable native source; Scripts/generate-app-icon.sh derives its PNG and every ICNS size from that artwork. The older website mouse-outline mark cannot reproduce the installed grid icon and is a separate branding asset. Strip export metadata so regenerating unchanged artwork produces identical PNG and ICNS bytes. Check the installed icon and small sizes after changes, rather than trusting the generator's former input path.

## 2026-11-05 — Activation alone is not a request to open Settings

Keep Settings presentation on the explicit Dock/Finder reopen and menu paths rather than `applicationDidBecomeActive`. The desktop addition's activation callback called `openWindow`, which activates the app again and raises Settings even when the activation did not request that window. The 1.0.341 (347) change removes that callback and its otherwise-unused launch flag while preserving the existing initial-launch and explicit-open paths. Computer Use also deliberately brought this app forward during diagnosis; those foreground checks do not prove the origin of every earlier reported focus change. Ethan clarified that agents should prefer background Computer Use for any app and activate it only when needed or when background control causes issues; that cross-app preference belongs in the shared display skill.

## 2026-11-05 — Reuse checksum-verified release signing tools

Release workflows invoke the signing host's versioned Sparkle copy at `~/.local/share/sparkle-tools/2.10.1/bin`, after comparing it with the freshly downloaded, checksum-verified SDK. Provision this directory during signing-host setup; a missing or mismatched copy blocks signing instead of invoking an unverified or disposable helper. Keep per-app Keychain accounts and public-key checks. Reusing identical tool bytes does not promise approval survives a tool upgrade or a changed key.


## 2026-11-05 — Native desktop tiling owns drag-away restoration

The Magnet wedge now selects macOS's native desktop Move & Resize actions, not Full-Screen Tile. Native menu AX identifiers `_zoomLeft:` / `_zoomRight:` differ from full-screen `_tileLeft:` / `_tileRight:`. On a document-free SwiftUI fixture, the MacBook's macOS26.6.2 native menu sequence and the Mini's macOS27.2 production-controller check stayed outside full screen. Repeated native placements followed by a quick real-delta synthetic drag restored the first600×400 size to601×401 on the Mini. This is synthetic GUI evidence, not physical wand acceptance or exact pixel parity.

Closed native menus can expose stale disabled items: direct AXPress/AXPick returned success without moving the fixture. Open the target Window menu to validate it, select only the observed native desktop action, and close that exact menu on every exit. The native menu may appear during dispatch. Direct PID-targeted and global synthetic Fn-Control-Left experiments did not move the Mini fixture; neither path ships here. An AX acknowledgement alone is not completed placement.

Native Move to Display cleared Return to Previous Size state in the MacBook comparison. A monitor hop must therefore compose native Restore Previous Size, Move to Display and tile, in that order. Keep original-size ownership in macOS. Scope frame observers to in-flight commands; no permanent snap input tap or drag cache remains. AX can expose an intermediate animation frame, so reconcile near-half hop memory only after the validated native menu confirms the window remains tiled. Preserve strict geometry for ordinary manually changed windows.

Evidence: wand-window-snapping outputs/native-desktop-351 and the preceding outputs/macos-native-20261105 comparison. Native actions require macOS15+ and a supporting resizable window; actual owner-specific multi-monitor/physical acceptance remains separate.

## 2026-11-06 — Restore the accepted Magnet shortcut route

Ethan reported that the native desktop route installed in 1.0.345 (351) did not snap his windows and explicitly requested the third-party Magnet shortcut route again. Prior Mini fixture success did not establish his physical workflow's acceptance. Make the existing complete Control-Option-Arrow sender the default again; do not retune its modifier flags, timing, wheel coalescing, queue or cancellation. Magnet owns the original size and monitor transitions. Test the production default without explicitly supplying a nil snapper so a later constructor change cannot silently restore the failed route. The exact cause of the native failure on Ethan's workflow remains unverified.


## 2026-11-06 — Fleet-qualified custom Magnet restoration supersedes the native-menu experiment

The restored custom route remembers the size before the first actual size-changing snap, keeps it across repeated app snaps/resizes, and consumes that cycle only after a verified drag restoration or destruction. A position-only snap of an already half-sized window starts no size memory; dragging a window already at its original size ends the cycle without AX writes. These rules supersede the old frame-change invalidation and unconditional in-place-only notes above.

Capture mouse-down before dispatch on a separate sleeping run loop; deliver drag/up through AppKit local/global monitors and bind them by timestamp to the captured WindowServer ID. AX position can remain stale while an Electron window visibly moves. Use WindowServer bounds for actual movement and accepted-size origin, resize on the existing AX worker, and correct position only when shrinking leaves the latest pointer outside. This introduces no product polling, timer or overlay.

Mode exit/wheel release cancels pending snap commands, not the independent window drag. The old source cancellation path deterministically prevented VS Code restoration after a late mode release: visible movement occurred but restore count stayed zero. The same real-window reproduction restored the first 800 by 460 size after source coupling was removed. Lock, sleep and shutdown still cancel queued restoration globally; live session/focus permission remains checked before writes.

Validation on a single-display Fleet Mac: real default executor in TextEdit and loaded isolated VS Code, left/right sequences, near/far titlebar grabs, quick release on the first visible movement, 200 ms busy-main simulation, and late mode release. Sixteen default-path cases passed; separate content-selection/corner-resize cases made no restore. The full Swift suite executed 1332 checks with four skipped and zero failures. Physical wand and owner multi-display acceptance remain separate.

Test harness lessons: pump AppKit events, wait for the actual disposable document before testing a new Electron window, use size-position-size when preparing a full-height fixture, and let WindowServer finish committing writes after the gesture before asserting final geometry. A successful AX write or stale AX origin alone does not prove visible final placement. Do not turn a fixture-only settling wait into product latency.

## 2026-11-06 — A disconnected mouse cannot restore a Default HUD

Default legends must check physical source availability when toggled, restored after a mode/update, and refreshed. Device-loss teardown must also cancel that source's Default coordinator; clearing only runtime modes leaves a persistent Default HUD visible. Reconnection alone must not reopen the discarded legend. Razer loss observers must see isPresent=false before their callback runs.

Corsair HUD presence must not depend on the optional iCUE lighting SDK. Read the physical Corsair Scimitar HID registry properties without opening its interfaces, using the existing runtime-health heartbeat for disconnect cleanup. Keep Wand independent and preserve normal connected-mouse controls, lighting, gesture timing and settings.

The window-presenting XCTest classes also create real HUDs independently of the installed app. They now skip unless AGENTIC_MOUSE_ALLOW_VISIBLE_UI_TESTS=1 is explicitly supplied on an isolated test desktop; the disposable GitHub check runner supplies it. Never enable that flag on the user's active desktop for routine validation. A local full-suite invocation during this repair revealed this separate source of test windows. The subsequent local run must prove these suites skip without opening panels.

## 2026-11-07 — Accepted restoration does not need vendor animation pacing

Ethan physically accepted custom original-size drag restoration, then reported repeated setting and lag. The custom route still inherited a 400 ms interval intended for third-party Magnet's animated keyboard shortcuts. Its AX worker already serializes frame transactions: dispatch reconstructed custom detents immediately, while retaining explicit legacy pacing only in the injected keyboard-route tests. Preserve the raw-detent filter, source cancellation, session/focus gates and accepted drag listener/cache.

Write window size only when the dimensions differ; after moving, retry only if readback shows a real clamp. A first full-height snap can need both size writes because macOS clamps height at the old position before moving to the visible top. Subsequent equal-sized half changes need position alone. Keep the existing shared resize/layout behavior separate.

Single-display Fleet comparisons used the actual default sequencer/executor/controller with real TextEdit and loaded isolated VS Code windows. Five alternating snaps fell from 1666–1692 ms and ten size writes to 188–208 ms and two size writes. All four candidate two/five-snap cases restored the first 800×460 size exactly once after a titlebar drag with late mode release. The first baseline TextEdit document was not ready for AX targeting; its preserved rerun passed. These synthetic GUI measurements establish the cleanup and preserved restoration, not physical multi-display acceptance or the user's subjective feel.

## 2026-11-08 — Native Codex controls do not need a running Model Bar

Ethan rejected the runtime Mouse-to-Model-Bar dependency after observing the bar flash on a speed ratchet. CodexNativeControls is now compiled into each host from one maintained package, containing the extracted configured key reader, main/side-chat focus handoff, readiness cadence, private key pair and cancellable queue. Mouse no longer resolves or opens Model Bar URLs. Its existing inputAllowed/Accessibility checks also remain live inside the shared queue, so an admitted first ratchet cannot bypass a later lock. Speed and reasoning cancel independently by command family; release preserves each first reserved ratchet while clearing later queued work. Keep the source-specific wheel reconstruction, current physical cells, Voice transport and other app actions unchanged. This supersedes the October28 requirement to use a running Model Bar; the reason for sharing its proven focus code still applies.

Ethan confirmed native speed began working after restarting Codex once the Cycle speed binding was assigned. That is observed acceptance, not proof of a general hot-reload guarantee. Never restart Codex automatically as a shortcut test or start/stop a real Voice call.

## 2026-11-08 — Codex Speed click uses the completed wheel hold

Ethan requested a normal Speed click on the existing cell3 (Corsair3 / Razer1), alongside held-wheel cycling. Dispatch only on the source-owned completed release, before the mode coordinator clears its active control; reuse didObserveWheelInput so accepted, debounced, ambiguous and gesture wheel input suppress the click. Teardown clears without a release. The native executor retains its input/Accessibility gates and embedded focus path; never also dispatch the cell through CodexModeAction. The wand retains its existing held adjustment and title.


## 2026-11-16 — Codex double-close uses native reopen history

Ethan's “double click the close button” means close immediately on the first physical down, then undo that close on the second distinct click within the existing 340 ms mouse window. Never send a second Command-W. Current Codex pairs Command-W with Command-Shift-T: its global-tabs feature moves the panel-only reopen to Command-Option-Shift-T, so selecting that panel command by name would be wrong for the existing close transport. Keep the same foreground-only shortcut dispatcher and unlocked-session/Accessibility gates. State belongs to each mouse coordinator and is cleared by other input, app retargeting, mode exit, lock and shutdown; a failed close cannot arm undo. The wand retains its existing gesture layers. Coordinator and dispatcher tests cover both mice, automatic/manual entry, rapid/slow/repeated presses and teardown. This is source and automated evidence, not a claim of physical acceptance. (Codex task: 01a078f7-3df8-77e0-853d-208189f8f418)


## 2026-11-16 — Chrome close undo shares the source-owned classifier

Ethan clarified that double-click Close undo was intended for Chrome as well as Codex. Reuse the existing per-mouse immediate first-close classifier, with Chrome cell3 and Codex cell8, instead of layering a second timer or delaying the first close. The callback carries the app target and validates the still-active source/page before dispatch. Chrome retains its working PID-targeted Command-W / Command-Shift-T route and separate cell11 Reopen action; Codex retains its own transport. Automated coverage includes both mice, manual/automatic entry, duplicate downs, failed closes, unrelated input, retarget and exit. Installed Chrome single-close and dedicated reopen were observed on disposable tabs before this change; physical mouse acceptance is separate.

The physical mice’s Default Switch App card says `Switch App · Hold`; the wand retains its distinct typed Choose gesture. This is presentation only, with no native Karabiner lifecycle or timing change. (Codex task: 01a078f7-3df8-77e0-853d-208189f8f418)


## 2026-11-16 — A focused-chat burst ends when its composer loses focus

Ethan reported Cycle Speed and Reasoning Effort failing in Codex sidechats. Live mouse diagnostics showed repeated `Codex chat focus changed` results with `new-burst=false cached-target=true`. The 11 November burst optimization kept any cached AX composer for five seconds since the latest request; retries extended that stale target indefinitely after moving to another pane. Reuse the target only while its existing live `Target.hasFocus` guard passes. A lost, replaced or unreadable composer starts fresh resolution immediately, preserving focus-once behavior for rapid steps in the same pane. Keep the native shortcuts, per-request user-input cancellation, selected-text preservation, lock/trust gates, queue deadlines and wheel direction unchanged. Regression coverage alternates main/side focus without an inactivity gap and keeps repeated invalid targets recoverable. Computer Use rejected direct Codex app access, so source/log/unit evidence is distinct from a live UI or physical acceptance pass.


## 2026-11-18 — Switch App with a wheel click opens App Exposé (original mapping, superseded)

When Ethan says “click the wheel button while holding Corsair 11,” use the same-mouse Switch App chord on both mice. Preserve the immediate native Command-Tab press and release. Karabiner temporarily removes a mandatory modifier from an output, so include Command on Escape to cancel the switcher before sending the configured Control-Fn-Down App Exposé shortcut without Command. Emit it once per hold. Keep standalone wheel click on Play/Pause and live modes on their own cell 11. Verify both generated rules against their exact keyboard and pointing interfaces. Generator checks prove the binding and sequence, while physical acceptance checks the Dock’s response.

## Codex Open side chat keyboard delivery (2026-11-19)

Corsair 4 was reaching Agentic Mouse when it reported that it could not deliver the shortcut. Codex still bound Open Side Chat to Option-Command-S. The app's System Events call returned failure before Codex could confirm a pane, and each observed press coincided with a macOS reopen error for Preview. The logs do not establish why Preview appeared.

The two mouse bindings now send the accepted Dvorak key position directly through the Karabiner virtual keyboard, gated to the active mouse mode, unlocked session and foreground Codex. The native notification records the source and control without sending the key again. Verify an opened pane separately from a matching route or HUD highlight.

## 2026-11-21 — Checking the Default legend's Liquid Glass on the desktop

A window-only capture of the live Corsair Default legend showed a dark, nearly uniform panel. Capturing the same rectangle on the display with two different coloured backgrounds revealed the native glass responding to both. To check a glass change, compare the installed legend over the same backgrounds and include the desktop in the capture. Use a window-only capture to inspect card fills and strokes.

Version 1.0.377 used AppKit's untinted Regular glass for the panel and ordinary coloured fills for its twelve buttons. Other mode legends select their existing glass style separately.

## 2026-11-21 — Compare the Default legend to the actual Dock rim

On macOS 27.2.1 the Dock's Accessibility tree exposed its list and items but no glass material. A white diagonal across the visible Dock kept a 13-point width as it bent. In the installed Default legend the stripe spread to about 26 points. Turning on interaction or removing the SwiftUI clip kept the measured resting bend. Switching to Clear made the stripe fainter. Reducing only the native Regular glass scale to three quarters of its previous value narrowed the stripe in the installed update to 22 points. The real Dock remained sharper.

Use the same stripe with the panel visible and hidden and measure across the straight rim. Separately capturing the flat backdrop removes stationary icon or card pixels. Compare screen points across displays and preserve the source-specific legend state, current focus and user's pointer.

## 2026-11-21 — Clear glass in the Default mouse legend

The Default legend uses untinted native Clear glass, one perimeter in the mode accent, and coloured button fills without strokes. In 1.0.379 the material alone renders at one third of the grid's scale. At normal legend size, five screen points inside the top edge, the same diagonal stripe measured 16 points wide in Clear, 22 in the previous Regular build, and 13 in the Dock. Their sideways displacements were about 0.5, 4.0 and 5.7 points respectively. Clear preserved more detail but bent the stripe less at that depth. An empty native Clear view also softened the stripe. Avoid inferring the Dock's implementation from its appearance or from the Accessibility hierarchy.

## 2026-11-22 — Verify the apparent black tint against an uncovered backdrop

On the same display and neutral light grey (209/255), the build 385 Default legend measured 175, an empty native Clear view measured 174, and the real Dock measured 154. Dark grey (36/255) became 50, 51 and 42 respectively. Forcing the empty glass to Aqua removed the light-grey darkening but lifted dark grey to 96. The pane's interior shading followed the native material and appearance. The installed window also cast an exterior shadow that the Dock lacked in this test.

Build 386 confines native Clear glass to a narrow, softly fading rim and disables the Default panel's window shadow. A mask controls only where the system material draws. On the installed HUD the sampled interior matched both original greys and the colours underneath the gaps between buttons. Five points inside the rim the stripe's measured centre shifted 3.9 points, compared with 0.5 in build 385 and 5.7 in the Dock. Inspect the actual line shape too: a centroid can move when only a diffuse fringe moves. Native panel translucency, button fill translucency and the rim's optical distortion are separate measurements.

## 2026-11-22 — Keep the Default legend's live lens continuous to the outline

Compare a diagonal stripe on both sides of the real panel boundary on light and dark backgrounds. Record where the stripe is brightest at several depths. A blurred tail can move the average while the visible line stays straight. The Dock's line shifted about 10, 6 and 3 points at depths of 3, 5 and 7 points on the reference display.

Keep the lens on the native Clear view, below the buttons. Give its window transparent sampling space while anchoring placement and hover to the visible rectangle. Disable bounds clipping on the view that owns the rim mask. Without that last change, the installed build 387 lost the first seven points of bend even though its test crop looked convincing. A full-size nonactivating panel reproduced the failure. With clipping disabled, the same stripe shifted about 16, 16 and 14 points at the same depths. Larger filter radii left a straight gap beside the outline.

The installed 388 top rim shifted the stripe 15.5, 14.5 and 13 points at those depths on both light and dark backgrounds. At five points it shifted 15 points on the Razer legend on Retina. The central gap matched the bare background in every measured RGB channel. The corrected rim stayed slightly softer than the Dock.

## 2026-11-22 — Use stock macOS Liquid Glass for the Default legend

Ethan preferred the natural change in curvature at the Dock edge after trying build 388's strengthened bend. A public Core Image lens was still an extra optical effect applied by the app. The current design uses SwiftUI Clear glass on one inset, stroked rounded rectangle. The system draws both boundaries of the glass. Its open centre keeps the background visible. The existing mode-colour stroke is drawn separately.

When comparing native treatments, match the whole window, the actual HUD scale and both backdrop colours. Stock SwiftUI and AppKit Clear on filled rectangles produced the same stripe profile at the same size on this Mac. The filled material reduced a neutral light backdrop by 34 grey levels. The stock Clear rim preserved the centre and produced a softer stripe than the real Dock. Dock Accessibility exposed its items and list, with no material or renderer attributes.

On installed build 389, the top-edge displacement at 3, 5, 7 and 10 points inward was about 15.5, 10, 6 and 2 points. The Dock measured about 10, 6, 3 and 1. The stock rim spread the line to 40–41 points at the five-point depth, compared with 12–13 on the Dock. The centre gap matched every bare RGB channel on both backgrounds, and the initial three Corsair windows were restored.

## 2026-11-22 — Adjust Default action tile colour independently of the panel

In the installed Codex-context Default legends on both mice, nine ordinary tiles had the same 24% colour opacity. Keys, Utility and the app-specific destination had fully filled backgrounds. The mode accent, icon backdrop and native Clear rim are separate rendering paths. The revised idle action opacity is 32%. Keep the selector's existing emphasis and artwork treatment. The browser simulator reads the same Default opacity from the native exporter.

Compare the same tile on light and dark backgrounds and check a bare centre gap separately. The stock material can darken a light backdrop at the rim while the middle gap still matches the desktop exactly.

On build 390 the nine ordinary tiles on each mouse went from 59 to 79 on the window capture's 0–255 opacity scale. The three strong tiles remained at 245. Both dark and light captures kept the centre gap identical to the underlying board. Median change in the sampled top rim was zero.

## 2026-11-22 — One filled native surface for the Default mouse HUD

After trying the clear glass band, Ethan said the Default HUD looked square
and asked for the plain native look of the Dock. A thick SwiftUI stroke has
an inner edge too. With the 27-point corner radius and a 38-point stroke,
the inner turns are square, and the edge crosses the first row of tiles.

Draw the Default backdrop as one filled rounded rectangle with stock SwiftUI
Regular Liquid Glass. Make its radius the tile radius plus the panel padding.
Keep the action colours above the material, and use a narrow, subdued perimeter
so the system highlight stays visible. There is no separate refraction control
in the public glass API. The actual Dock is the visual reference.

On installed build 394 the same unobstructed middle gap changed by about
−48 RGB levels over the light reference and +18 over the dark reference on
both mice. Before, that gap matched the reference exactly. Native glass now
covers the middle and softens the board lines across the panel. Hit-tests in
the middle and at the perimeter still reached the underlying windows.


## 2026-11-24 — Immediate YouTube rewind with exact-position double-click pause

Ethan rejected delaying the normal rewind to wait for double-click. Send the first five-second rewind immediately on the existing short release, and bind its original currentTime, player and clip to an opaque per-mouse click token. The second click restores that exact time and pauses. Opposite +5 is insufficient near zero and while playback advances. Preserve wheel/speed/volume suppression and the independent wand route. Use existing seek notification and native-host envelopes with optional click metadata so older companions still execute the ordinary first rewind. Reject expired, duplicate, missing and changed-video receipts. The explicit pause relinquishes recording-resume ownership even when the video was already paused.


## 2026-11-24 — Replace double-click pause with long-then-short Play/Pause

Ethan found double-click pause annoying and explicitly wants a toggle in both directions. Keep every ordinary short release immediate, including two rewinds for two short clicks. A wheel-free long release arms only the next same-mouse short press within the existing macOS double-click interval; do not add a wait or change the 350 ms speed-hold threshold. Preserve the existing 2× hold and restore it on release before the playback toggle. Remove the compensating-seek snapshots: the toggle itself never touches currentTime. Deduplicate the browser command and recover a missing receiver only when Chrome proves no receiver existed; never replay an uncertain toggle. Keep the old hold-to-pause draft separate from the installed behavior.

## 2026-11-26 — Configurable top-corner mouse HUDs

HUDPlacementStore owns the saved mouse-only Top/Bottom choice and 88-point top gap. Both AppKitModeHUDPresenter and AppKitHUDPresenter use its shared screen-point frame calculation, so Default, runtime modes and Keypad agree across displays and scales. Keep the Wand’s recorder-aware anchor separate. Combine receives placement changes on the main run loop after @Published updates its stored value; reading that value synchronously in its willSet publication would otherwise reposition using the previous choice.

With the local SwiftBuild engine, a filtered swift test run selected only AgenticMouseAppTests and reported zero matches for HUDPlacementTests. The separately built XCTest bundles under out/Products/Debug were present; running the intended bundle with xcrun xctest executed all five placement cases. Require nonzero suite counts when changing build engines.

## 2026-11-27 — Showcase tests must not trigger immutable native releases

`Tests/ShowcaseTests/**` belongs to the showcase workflow, like `Scripts/build-site.py`. Including those website-only tests in the native release push filter rebuilt an unchanged app version and correctly failed the immutable-release guard after notarization. Keep the exclusion after the broader `Tests/**` inclusion so native and packaging tests still trigger releases, and mixed native/showcase commits still release. Never overwrite an existing version or treat every existing tag as a successful fresh release. Qualify release-workflow changes with a new numbered hosted release and independently verify its download; an unchanged installed native runtime needs no restart for a CI-only repair.

## 2026-11-28 — Karabiner 17 relocates its command-line tool

Karabiner 17 moved `karabiner_cli` into `/Applications/Karabiner-Elements.app/Contents/Helpers/`. Versions 16 and earlier use `/Library/Application Support/org.pqrs/Karabiner-Elements/bin/`. Resolve the executable for each lease write, prefer the current supported bundle location, and retain the legacy path. A cached old location can strand every exact-device mouse rule behind the short unlocked-session lease even while Mouse, its supervisor, command socket and Karabiner driver are healthy. Keep failure closed; never write a permanent lease or add a privileged compatibility symlink. Verify real-input session admission and lease renewal after installation. Generator lint and packaging checks must also find both layouts. The 17.x grabber environment JSON is no longer a live custom-variable source, so do not interpret its stale empty variables as a failed write. Official source: https://karabiner-elements.pqrs.org/docs/releasenotes/ .


## 2026-11-28 — Bound Karabiner variable-writer children and drop obsolete leases

A healthy Mouse process, supervisor and driver do not prove command transport is renewing. Karabiner 17's CLI was observed stuck during its scoped runloop-thread manager teardown (`pthread_join`), while Mouse's serial variable queue waited indefinitely in `Process.waitUntilExit`. The exact upstream teardown race remains unconfirmed. The short session lease expired and exact-device sinks correctly consumed shortcuts. Terminating only the verified app-owned stuck CLI restored renewal without restarting Mouse or Karabiner.

All app-owned variable writers now share a one-second execution deadline; healthy writes return immediately. Reap only the owned child, treat timeout as a recoverable fail-closed error, discard obsolete queued requests, and compute positive expiry when the latest request actually runs. Recheck generation on main-queue failure delivery. Keep the supported current and legacy CLI paths, short absolute lease, real-input session proof and lock teardown. Offline fixtures test timeout/reaping, latest-only renewal, clear-after-lock and recovery without sending live device input. A process-list check must include the supervisor's bundle-identifier process name, not just a full `.app` path.

## 2026-11-29 — Exact double-click YouTube toggle with ordinary longer click runs

Ethan explicitly accepts a short first-click delay for Corsair 6 / shared Razer 4. The click classifier waits up to 300 ms (bounded by macOS's configured double-click interval) after the final short release: one rewinds five seconds, exactly two toggle playback, and three or more preserve one five-second rewind per click. Hold off the double toggle until the quiet window closes so a third click never causes a transient pause/play. The third release flushes all three rewinds; later clicks in the same run each rewind immediately. Preserve the separate wand action and the existing 350 ms 2× hold, scrub polarity, volume priority, source ownership and lock/mode teardown. Keep delayed output behind fresh session/context checks and never retry an uncertain playback toggle. This replaces the November 24 long-then-short preference.

## 2026-11-29 — YouTube Play/Pause is cell6 plus wheel click; no double-click

Ethan replaced the just-installed double-click preference with Corsair6/Razer4 plus the same mouse's wheel button. Ordinary short clicks rewind immediately with no classification timer, regardless of click count. The exact-device Karabiner chord consumes the normal media key, preserves standalone macOS Play/Pause, and sends a strict source/cell command only outside modes and while unlocked. Native cell-held variables clear on physical key-up. The app separately requires the same source's live Default scrub hold, stops its temporary speed lease before toggling, and remembers that wheel-button use suppresses rewind on release. Preserve the held click record during scrub rotation so a later wheel click in that hold still works; observed wheel input already suppresses its release rewind. Keep the existing YouTube-only deduplicated bridge and independent wand route.

## 2026-11-30 — Home labels do not rename their destination mode

The Home HUD's canonical Keys entry is presented as `Keyboard`. Its action remains Keys mode, and its accent is selected by `.keysModeEntry`, not by a substring in the user-facing title. A presentation-only rename must preserve the destination's orange fill and both source crosswalks; the existing Default-map tests catch a fallback to grey. Keep ordinary assignment copy and active Keys page titles unchanged for this Home-only request.

## 2026-11-30 — Native material does not prove an exact Dock match

The Default legend still uses one filled stock SwiftUI Regular surface, with no custom panel tint, appearance override, extra lens or inner hollow rim. Empty native comparisons at the saved HUD scale found that Clear at the same geometry did not cure dark-backdrop haze. Drawing the material larger and rendering it down sharpened the background but removed most measured edge displacement; do not describe that geometry experiment as the Dock or ship it merely because it is clearer. Native API use alone is not proof of visual parity. A fresh Dock comparison interrupted by live input is incomplete evidence, and different input stripe widths cannot establish matched blur-width parity. No public Dock renderer or refraction-strength setting was found in the checked SDK. The closer-looking candidate was rejected because it lost the requested curl; preserve the unmodified native treatment unless a new actual comparison supports a better option.

## 2026-12-01 — Held-wheel Play shares Better Git's existing review engine

A mouse Play gesture extends an existing same-source Eyes hold; it must not create a keyboard hold or a second navigation loop. Better Git owns the exact existing review step, one in-flight request and completion-based pacing. Agentic Mouse remembers only a dispatched preview-wheel direction and sends a UUID-bound start/renew/stop lease through the existing nonactivating, frontmost-only bridge. Require `continuous-eyes-review-v1` in every proven running host alongside the independent atomic Eyes capability; installed extension files alone are insufficient. Release/cancellation clears the remembered direction and stops renewal, and the receiver's native finish/focus/mode cleanup stops navigation before ordinary staging/Undo. The 750 ms lease covers a missing stop; renewal cannot revive expiry or create a hold. Keep physical input separate from the controller/generator tests and disposable-worktree URI proof.

Direction memory belongs to the physical held context, independently of temporary host-proof refresh. Check proof again at start and renewal, while recording each dispatched preview-wheel direction for the whole hold. The 750 ms deadline is for click delivery and ongoing Play packets, never the human pause after scrolling. A blocked click starts no timer and may not erase the direction of a still-live hold; release or context loss must erase it. The eight-second and proof-refresh regressions distinguish these cases. Start/stop requests and rejected wheel clicks use notice-level bounded native logs, with readiness, hold state and input age, so a later miss can be distinguished from a missing click without logging file content.

Record the latest physical preview direction before the navigation in-flight guard. Coalescing a delivered navigation detent must not erase the direction of a reversal. A sender session is not proof the destination is still playing: after the receiver expires, a fresh physical click must send a new UUID when every running host advertises `continuous-eyes-review-click-v2`. The receiver replaces that token in its existing loop or starts a new loop; only the latest token renews. Older or mixed hosts retain the original v1 behavior. Delivery failures stop renewal but keep direction only while its exact physical hold remains valid.

A wheel processed between the physical click and socket admission may have a newer timestamp than that click. Use the latest same-hold direction rather than rejecting that valid click; reject future wheel input when it is recorded and keep the click's own750ms deadline. An older navigation completion never owns a later Play UUID: report its delivery error without cancelling that newer session. Play's exact-ID completions and the real release/context owners retain cancellation.

Code's read-only status helper temporarily appears as a second regular application with the same bundle ID. Prefer the uniquely active Code main while it overlaps, and never infer a replacement solely from the count. A routine same-main activation refresh may retain existing kernel-watched proof, including when a finite CLI snapshot fails. Actual receipt-directory/process/session changes must revoke proof before querying; missing initial proof remains closed. Do not block Play merely because that redundant soft read is busy. Keep bounded reason-level diagnostics because a bare qualified/not-qualified notice cannot identify a later snapshot failure.

Code1.148.0's Unix diagnostic tree admits children in one native process-table pass, dropping a live child whose PID sorts before its main parent after PID reuse. An extension-host restart can therefore succeed while `code --status` omits it. Enumerate direct Code children with the existing bounded native reader, require every exact Renderer executable to appear with its PID in a unique reported window, and require equal exact Plugin/Renderer counts. Every host still needs its genuine PID/start receipt and all-host capabilities. Check native renderer completeness even when a surviving window/host pair makes the partial CLI report look complete. Recheck the full direct-child set before admission; ignore unrelated process churn, and retain the existing main-process fork/generation fence. If a renderer itself is missing, refuse rather than infer window completeness. This repairs omitted hosts without a whole-Code restart, private API, extra watcher or navigation loop.


## 2026-12-02 — Keypad digits follow the exact mouse’s printed numbers

Runtime transports still carry canonical physical cells, so left-handed Razer printed6 arrives as cell4. Keypad must select `MultiTapKeymap.modesKeypad(for: source)` at engine creation, HUD identity and website export; project only digit/letter groups1...9 through the existing crosswalk. Keep canonical command cells10/11/12 as Exit/Space/Backspace+Return. The classic map and Corsair stay unchanged. Engine hold tests must observe the existing hold threshold before the normal letter-commit timeout; a first tick after timeout intentionally commits the letter. Regression coverage checks both mice’s nine held digits, Razer6 MNO cycling/release, HUD captions and unchanged commands.

## 2026-12-02 — Preserve the250ms wheel-plan gate by reducing row-fitting work

The same unchanged first-use planning assertion failed on hosted410 and421, then passed exact-source retries. A green retry was recovery, not a permanent correction. Sampling located repeated room/span calculations; a per-layout width-cache prototype was slower and was rejected. Directly selecting the interval containing the text column and sampling the same heights avoids per-row range/height arrays without changing clipping, margins or typography. A source-derived comparison checked260190 row widths with zero difference and measured geometry about45% faster. Keep the original250ms cold-plan assertion and full typography/arrow containment checks; do not hide runner failures by raising the cutoff, warming the plan cache, or blindly retrying publication.


## 2026-12-03 — Verify normal Quit through the actual delegate callback

In421 and424, `applicationShouldTerminate` routes an ordinary non-system Quit through the same asynchronous `quit()` callback as the dedicated menu item: unregister the recovery helper, then terminate. A guarded `NSRunningApplication.terminate()` request successfully reached that callback during the424 install; kqueue observed both exact old main42061 and helper42065 exit before the maintained atomic swap. The request's return value is not exit proof. Do not use force signals, change lock/input semantics, or skip disarm. The obsolete AX-menu install caller's pre-Quit `close_modes()` operation was unnecessary because admission refused active panels/held input and the normal callback owned teardown; removing it preserved the captured input boundary rather than ignoring changed counters. Keep the current source callback and process-exit proof as the authority when choosing a supported Quit route, instead of assuming that every native Quit request bypasses the delegate.

## 2026-12-03 — Submenu labels use contrasting coloured ink

Ethan's "items that lead to submenus" are identified by `destinationModeAccent`, not their title or printed button. Resolve their blue-ink/periwinkle foreground in `ModeHUDCardColors`, shared by the mouse grid, wand and website export. Keep saturated destination fills and hardware accents unchanged. Deepen/lighten only the text enough for 4.5:1 linear-sRGB contrast without reaching plain black or white; app artwork uses the light tint over its existing scrim. Wand text halos must classify dark tinted ink by brightness rather than equality with `.black`. Ordinary actions and review selection retain their accepted styling. Contrast tests include every grey level plus current mode accents, with actual light/dark coordinator render fixtures for both mice and the wand.

## 2026-12-04 — A selected Eyes hold owns its terminal shortcuts

The accepted Karabiner manipulator owns its release after button-down. Rechecking the mutable mode-picker page or lease at key-up can suppress both finish and F15 even while the same source is held, VS Code remains frontmost and the unlocked-session lease is fresh. Keep page admission on the initial/readiness route; terminal F14/F18/F19/F15 use the selected hold's short/held/cancel state and Code foreground, with the existing global session recheck. The generated-runtime regression reproduced 32 failures across both mice, both directions, modern/legacy and Default/entered routes before the repair; it also rejects lock, focus loss, cancelled holds and short-tap staging. This source reproduction does not establish the historical page state during a user's missing release. Play stop alone is not proof of the raw owner release.

## 2026-12-04 — A full Fleet gate needs the complete build inputs

A core-only Swift upload is not a complete make check snapshot. The setup tests also read the three canonical guides; VSIX packaging needs the root LICENSE and lockfile-installed local vsce; site generation reads docs assets and genuine Git revision metadata. Include Makefile, LICENSE, docs and the normal source trees, install VSIX dependencies with npm ci --ignore-scripts --prefix Integrations/VSCode, and bind a disposable worker checkout to the captured parent without overwriting the uploaded working files. Preserve failed setup receipts rather than crediting their passing Swift subset as a full gate. The complete clean gate then ran all 1425 Swift tests and all remaining native-bridge, generator, installation, packaging and 23 showcase tests successfully.


## 2026-12-05 — Separate acknowledged Karabiner writes from CLI teardown

A bounded CLI exit timeout still clears valid held-wheel routing when the vendor has already committed the lease but hangs during process teardown. Prefer the supported `--set-variables-from-stdin --verbose` acknowledgement when available: upstream prints the exact JSON only after successful daemon completion. Send one finite object per owned child, accept only its exact complete reply inside the original monotonic deadline, bound output, and reap only that child. Probe capability without writing and retain the bounded legacy path; never replay an uncertain write through a fallback. A final nonblocking drain after observing exit closes the ACK/exit race without waiting for EOF.

Keep the three-second absolute lease, generation cancellation and immediate real-failure/lock teardown. An actual unacknowledged outage still requires a fresh hold after recovery; never resurrect a gesture. The December4 trace proves timeout→lockdown→held-state clear, but retained logs contain no per-write acknowledgement, so they do not prove that individual historical timeout was teardown-only. Offline tests cover both mice/directions, late/malformed/oversized replies, early exit, lock during a child and release-once behavior; they are not physical review acceptance.

## 2026-12-05 — Receipt watcher tests await states, not exact event counts

A directory replacement followed by an atomic receipt write can legitimately
invalidate and requalify the same host more than once. The observer must retain
those invalidations; production deduplication would hide real receipt changes.
The integration test's admission expectations therefore permit over-fulfilment,
just like its existing initial-read and revocation expectations. Each phase
still must complete before its deadline. Assert admission inside the observer's
status callback, after the gate has enabled, rather than after an async wait:
a later valid directory event may revoke proof before the test resumes. Keep
the lock/revocation checks, and exercise a second receipt write followed by
explicit invalidation before the waiting test resumes. Local red/green probes
reproduced both the over-fulfilment crash and this later-state sampling failure.
Preserve this coverage rather than retrying failed hosted runs unchanged.


## 2026-12-09 — Confirm input admission and retire invalidated proof work

The global Karabiner activation call originally returned after enqueueing its write. A queued operation is not a confirmed unlocked-session lease. Wait for the exact current activation to finish successfully while its absolute expiry and native session remain valid; only then publish unlocked state, refresh Eyes and reset recovery backoff. Keep ordinary mode activation asynchronous. Consecutive genuine failures retain the existing1/2/5/10/30second backoff, original command deadline and short security expiry. Lock/stop retire the pending completion.

An admitted Eyes gate must notify its receipt observer when runtime validation or a lease fails. Recover eligible incomplete native snapshots once through the existing finite reader, without retaining or replaying a press. Unsafe receipts, missing capabilities and true uncertainty still refuse. Use one main-process watch in the observer route; the standalone gate retains its own. A temporary ambiguous target at soft-read completion may retain only a byte-and-identity-identical fully reread watched proof; input still requires an unambiguous current target. An explicit invalidation must not schedule another read merely because its prior result has an old generation. Partial final kernel-lifetime capture is incomplete proof, never a qualified route.

A direct status-wrapper exit is not stdout EOF: a descendant can inherit the pipe. Bound output, direct-child exit and cancellation together with the original monotonic deadline and byte cap. Keep the owned child waitable until it is signalled/reaped; do not kill descendants or rely on a reusable numeric PID. Capture one reader epoch before queuing a proof snapshot, and share it across unchanged-receipt comparison and all full-read children. Cancellation before/between children must prevent the next child from starting.

After deliberate adjacent Undo has already sent the terminal F15, teardown or opposite-direction replacement must not send it again. Preserve per-source classifiers, no default tap timer, untouched release navigation, and held scrolling/finish ownership. The separate Ctrl+Option+Shift+F recording mappings do not write host proof or the session lease.

Verification: the final frozen functional batch passed109 focused Mini checks, including actual queued-writer failures, expired completion, bounded inherited stdout, exact direct-child cancellation/reaping, cancelled snapshot epochs, identical watched-proof retention, strict native capture, and both physical sources. Controlled old-source fixtures reproduced false unlock/backoff reset, the over-deadline reader, between-child cancellation, duplicate main watches, lost soft proof, unsolicited reread and duplicate terminal clears. Real vendor virtual-HID disconnections and global lease timeouts were independently retained; they do not identify the original cause of every missed physical press. Local installation, public qualification and physical acceptance are recorded separately by the owning release.


## 2026-12-10 — Direct configured Codex shortcuts

Ethan requested direct delivery for configured Codex keyboard actions without optional UI preflight, exposure, focus movement or result readback. Speed and Reasoning had real composer-focus admission gates; Voice had a pre-send UI scan and post-send verifier, while Pin had metadata feedback reads. An unavailable Voice/Pin snapshot did not itself prevent their key from being sent. Mouse mic mute already sent Hyper-F20 directly. The recording DPI outputs still belong to the unchanged Agent Flow Ctrl+Option+Shift+F route; this change does not establish the cause of a past recording failure.

Reuse CodexNativeControls for configured Speed/Reasoning parsing and balanced private key delivery, and keep the existing private Hyper-F17 Voice and Hyper-F20 mic transports. Preserve unlocked-session, OS Accessibility trust and current Codex target checks. No retry or substitute binding. Feedback says sent, not checked; independent genuine Pin notifications remain. Do not claim background Speed/Reasoning acceptance without actual effect proof. The Agent Flow new-chat empty-composer handshake remains a separate destination-safety contract, not a shortcut-toggle readback; coordinate that owner before changing it.

## 2026-12-10 — Follow-up video volume has a release-to-press deadline

An unused long YouTube hold must not arm the next same-mouse press indefinitely: Ethan needs separated holds to repeat temporary 2× with normal speed between them. Compare the captured first-release and second-press input timestamps against the current native NSEvent.doubleClickInterval, read only when classifying the new press. This is an eligibility window, not a timer or a delay before ordinary rewind. Expiry consumes the old arm and lets the new ordinary long hold arm its own later quick follow-up. Keep both mice isolated, reject duplicate/out-of-order input, inhibit 2× for accepted volume, and clear the sequence on wheel use or teardown. Focused injected tests cover either side of the deadline, its exact boundary, repeated separated speed holds, current interval changes, malformed intervals and actual monitor volume-release cleanup. Real media effects and physical feel remain separate acceptance.


## YouTube volume uses player receipts and preserves an accepted release step — 10 December 2026

The prior `scheduleYouTubeVolumeAction` checked physical held state only inside its queued main block. An inert replay of that exact method produced one output while held but zero when ordinary release beat the block, on both mice. Capture the accepted step and its generation before queueing; ordinary release keeps it, while explicit clear/new hold/mode/session loss cancels it. Keep the original input-derived issue time and2second deadline through every queue, and never replay a missing receipt.

Local DNC posting is not player confirmation. The existing up/down names accept exactly protocolVersion1/requestIdUUID/issuedAtMillis, and `com.ethansk.agenticmouse.youtube.volumeResult` distinguishes accepted from confirmed. Require both receipt/player capabilities and finite actual volume plus strict mute/pause booleans for success. Bound pending requests to64 and run the timeout clock only while requests are pending. The shared Agent Flow Bridge owns the real player setter and feedback inside the video; Mouse does not recreate that overlay at the desktop corner.

YouTube Volume intentionally has no separate `topLevelCell` because it shares Scrub's physical cell. Generic feedback routing must still treat it as Default, or failures can disappear from an already-open legend. An extracted real-method red/green probe covered both mice and hidden/open legends without displaying production UI.

Ethan then explicitly requested higher volume wheel sensitivity. Only volume's leading-edge duplicate window changes80ms→40ms, retaining fixed±5percentagepoints and immediate reversal. The45ms ratchet fixture failed all four source/entry variants at80ms and passed at40ms. Do not apply this tuning to seek, Spotify or other wheel families. These are source/inert-fixture proofs; physical feel, real player effect and installed peer activation require their separate evidence.


The first typed caller draft compared HID-down counters for every queued volume step. A replay of its actual controller showed unrelated typing dropped a step on both mice even when the original volume button was still held; the old exact held sender allowed it. Preserve that old route only while the same captured generation still has an active volume hold, and use the captured foreground/input comparison for accepted post-release steps. Session, mode, generation cancellation and original expiry always remain required. The13-case caller suite adds both-source/direction typing and post-release/hard-invalidation checks. Candidate446 was successfully signed before this issue was narrowed and was never installed; its normal version remains consumed, so the corrected candidate advances to447.


## YouTube follow-up volume starts on scrolling, not on down — 2026-12-10

Ethan clarified that rapid hold/release/hold must keep temporary 2× and restoration on every unused hold. The previous quick-follow-up branch immediately marked Volume active, flashed “YouTube Volume held” and inhibited speed before any scroll; its classifier also consumed an unused second hold rather than allowing the next quick sequence.

Keep the existing same-mouse native double-click gap only as invisible volume eligibility. Reuse the existing observed-wheel-input flag to activate Volume and notify the existing HUD/speed owners before dispatching its first step. No new timer, input listener, bridge message or speed owner is needed. Every unused long hold may arm the next; wheel/click/context/security consumption still clears the sequence. Preserve ordinary instant release rewind, physical Forward+wheel volume, fixed ±5, ordinary first-hold scrubbing, exact prior-speed restoration and independent mice. Found and fixed by GPT-6.1 Sol.

## 2026-12-13 — Wand previews can change before selection

The radial navigator can keep the centre selected while its aim crosses a wedge boundary. In an offscreen replay, three such flips moved the outline centroid about 10 points each in a single draw. Include both cell and aim in the same SwiftUI animation trigger. Keep pull strength out of that trigger so continuous movement preserves the existing spring. The same replay then started each interrupted turn at the previous displayed pose. Check both directions across twelve o’clock, a return through centre and Reduce Motion. Selection still belongs to the navigator.

The four review instructions supersede the older one-row subtitle layout. Both modes share three rows at ordinary widths. Measure each row with its dots, allow for the rounded ends of the capsule and check a rendered eye icon beside the full title. A width calculation alone missed a truncated “Review changes” title at 300 points. At that width the two longer rows can split again to keep the type readable.

## 2026-12-13 — Recording buttons and macOS Secure Input

The shared simulated recording shortcut disappeared while Secure Input was on and returned without a mapping change after it cleared. This correlation does not diagnose every missed click. Chrome-mode shortcuts target an application process and are a different path.

The two approved top recording buttons now use Agent Flow's existing source-tagged mouse protocol. Keep the device and session checks on both edges. Karabiner 17 treats a custom endpoint literally, so both installers must resolve the portable path before comparing or merging rules. Test both installers, compare every other rule and send generated payloads only to an isolated fixture. A live transport check must not start or end a recording. Physical acceptance requires the real buttons.

## 2026-12-13 — Lock the existing YouTube speed request on release

For the Default YouTube button, count two seconds from the physical press using the two input timestamps. The 350 ms threshold still starts temporary speed. Retaining the original request keeps its player and original playback rate across release. Starting a second speed request can replace that saved rate. Only a later hold that started with the same lock may unlock it on release. Keep the fast rewind tap and Chrome mode’s separate double-click gesture independent.

The wheel monitor calls its clear callback when arming a new control, including the next YouTube press. Preserve the released lock through that transition. A real teardown clears the owning lock. The first wheel event, wheel click or volume chord ends speed before its own action. Check with a nonstandard starting rate such as 1.25×, overlapping mice and a delayed release callback.

## 2026-12-19 — Switch App and wheel-click lifetime

Holding Default 11 kept Command down, yet six clicks on the same mouse reached Play/Pause. Karabiner sends an immediate key-up for a nonfinal item in a `to` sequence. The first item set the pending flag and its inline `key_up_value` cleared it before the click. Command, the last output, remained held.

In 1.3.58 (472) the shared action clears the per-mouse flag in `to_after_key_up` on physical release. In that build the first wheel click claimed the gesture and subsequent clicks stayed consumed until release. The generator tests check the order on both mice and reject early resets in both exports. For a physical check, hold 11, click the same wheel and verify the current app’s windows appear without toggling media. Also check 11 alone and a plain wheel click after release.

## 2026-12-19 — Repeated wheel clicks during Switch App

The first click was physically confirmed in build 472. Further clicks were explicitly suppressed. Keep the overview once per hold, then leave it on the next click and send Command–grave. Send only Command–grave for the remaining clicks so Escape cannot cancel work in the foreground app on every step. All three routes need the same device, other-mouse, active-mode and unlocked-session checks. See [physical checks](docs/LIVE-PROOF.md).

## 2026-12-20 — Button 11 switches apps only on release (builds 478–479, superseded)

The previous button-down opened Command-Tab before a wheel click could be
classified. The click had to cancel that chooser before opening App Exposé.
The mapping proves that order, but no event trace established the timing of
the reported intermittent focus change. Ethan chose the keyboard for the
chooser. Keep the existing public action ID for compatibility.

On both mice, 11 arms only its own pending flag. Only state 1 can switch apps
on release. The first middle click opens App Exposé directly. The next one
leaves the overview once and cycles a window. Check later clicks without
another Escape. Clear the pending flags with the global session boundary,
never with regular lease renewals. The Wand and Utility Zoom remain separate.
See [physical checks](docs/LIVE-PROOF.md).

## 2026-12-20 — Restore the single hold and show the gestures on the mouse card

Waiting for release removed the native app chooser from a held button.
Build 480 restores the earlier press and hold, including cancellation of
the chooser on the first wheel click. This can show the chooser briefly.
A double-click timer would delay a normal tap. Keep the session reset and
check both physical layouts with the small reminder under Switch App.
The [button 11 instructions](docs/MICE.md) describe the sequence.

## 2026-12-20 — Detect 11 and the wheel at the second press

The side grid and wheel arrive through separate keyboard and pointing
interfaces. Build 480 committed to Command-Tab on the first press of 11,
and to Play/Pause on a wheel-first press. Match each interface separately.
Let the second press claim both releases. Before the chooser opens, show
App Exposé directly. Only send Command-Escape when cancelling a real chooser.
Test both down orders, both up orders and the next solo tap against the
ordered rules, then check the hardware separately. The live checklist
is in [LIVE-PROOF.md](docs/LIVE-PROOF.md).

## 2026-12-21 — Keep Switch App on windows in Chrome (build 482, superseded)

For this gesture Karabiner sends a keyboard shortcut through its virtual
keyboard. Use Control + Down for App Exposé. The keyboard's
`FnKeyboardUsageMap` maps Fn + Down to Page Down (usage 0x51 to 0x4e).
Chrome on macOS treats Control + Page Down as Next Tab. A Quartz arrow
event can carry the secondary Fn flag without a physical Fn press.
Copying that flag into a Karabiner shortcut changes what the app receives.
Check the translated shortcuts in both press orders and with the chooser
already open. Use the [Chrome window and tab check](docs/LIVE-PROOF.md)
for physical acceptance.

## 2026-12-21 — Separate Next Window from App Exposé (build 484, superseded for holds)

“Switching to the next window” means Command–grave on the first overlap
and on each new click. Cancel an already-open app chooser once. Never send
an overview shortcut or an extra Escape on the next click. Release must
stay silent even if the wheel came first or the held button changes.

Extra Utilities already has App Exposé. Ethan confirmed that scrolling
up worked while the card said down. Keep the negative Quartz delta that
triggered it. Describe that motion through the shared physical direction
table so the HUD and website both show up. Check both motion and dispatch
against the [physical gestures](docs/LIVE-PROOF.md).

## 2026-12-21 — Keep the native app chooser on a solo hold

Release-only switching in builds 486 and 487 was rejected after physical
use. A single tap still needs to switch immediately on release. A click
that begins after release is a separate gesture. Do not add a wait for it.
See [Switch App](docs/MICE.md) for the current interaction.

The last output matters. In the Karabiner 17.0.0 test engine, the previous
rules emitted no Tab while 11 was down. On release their final keyboard
report still contained Command. Check the virtual keyboard reports,
including modifiers, as well as the list of requested shortcuts. On a tap,
the last report should have no keys or modifiers. On a hold, Command
must remain down after Tab goes up and clear when 11 comes up.

A wheel click before the hold cancels the chooser trigger. After the hold,
a click during the opening transition and a click in the visible chooser
exercise different cancellation paths. The timing is a heuristic. Simulated
input can establish the reports sent but cannot prove the Dock selection
or the visible Chrome window. Follow the [physical checklist](docs/LIVE-PROOF.md).

## 2026-12-21 — Spotify volume follows physical scrolling

Both Spotify controls receive a negative Quartz delta on a physical upward
ratchet. Resolve the action from the same physical direction table as the
HUD and website. Comparing two actions fed the same raw sign missed the
reversal. Check the sign against the expected key, label and immediate reversal.

## 2026-12-21 — Switching scroll axes with overlapping arrows

An older arrow can still auto-repeat after a new arrow takes over. Consume
its remaining repeats and release without restarting or cancelling motion.
Test both release orders, including the frame timer observing a release
before the key-up arrives. In an isolated AppKit scroll view, let the run
loop deliver the wheel movement before measuring either axis.

Agentic Mouse owns keyboard scrolling, including Codex and Agent Flow.
The pinned CodexNativeControls dependency still provides Codex focus
queries for focused mode. Verify the active keyboard tap separately from
the wheel tap after real unlocked input, especially after a restart.

## 2026-12-22 — Codex Close tab uses the wheel button

Ethan replaced the November double-click rule for Codex only. A plain button 8 closes on release, without a timer. Hold it and press the same mouse’s wheel to reopen instead. Keep the physical claim in the generated mode rule ahead of Play/Pause, with a matching native press in the active Codex page. Consume both before dispatch, so a missing or refused reopen cannot turn into a close on release. The keyboard and pointing interfaces differ on the Corsair. Exercise both automatic and manual entry, fast repeat taps, focus and session loss, and the existing Chrome classifier separately.

### 2026-12-27 — Recording button feedback
The primary recording action has one direct Agent Flow down/up pair per source. Its second down-only output asks Agentic Mouse to check the input without writing a packet. A listening socket owns its own gate feedback. Only a fresh, identified update exit explains an offline update. Preserve the exact-device sink and lease checks on both outputs. See the generator and KarabinerModeBridgeTests.

### 2026-12-28 — Moving Codex controls on both mice
Close tab moved to Corsair 9 / Razer 7, Open side chat to 8 and Chats Selection to Corsair 4 / Razer 6. The two special Karabiner routes now read the physical cells in CodexMode.swift. Keep Claude’s positions independent and Wand ordering semantic. The website test caught a stale example that would have taught Close tab for Chat Selection. Both the example and its wheel handler now use the exported chat control. — GPT-6.3 Astra
