# Agentic Mouse VS Code Bridge

The private companion accepts the exact `ethansk.agentic-mouse-vscode-bridge`
authority and a fixed list of commands. Ordinary Cursor History and Terminal
require a focused Code window. The existing Add to Chat command uses the retained
selection while Codex is frontmost. Health has no side effects.

## Wand editor history

Version 0.1.3 adds `/wand/cursor-history/back` and `/wand/cursor-history/forward`.
The Receiver leaves ordinary horizontal scrolling intact. It supplies the
available editor width and line height only for a matching focused editor.
Agentic Mouse checks the window and input state before sending one request.

The companion checks the active editor, selection and a conservative estimate
of all line widths. It declines long or ambiguous documents, multiple panes,
non-ASCII text and stale or repeated requests. The VS Code extension API does
not report horizontal scroll range, so this estimate cannot measure rendering
extensions or text inserted by decorations. No editor text leaves the host.
Older extensions ignore these paths. Physical Cursor History keeps its own
unconditional routes.

The pending source-preserving Peek uses a private Control-Option-Command-F12 chord.
`VSCodeModeFeatureFlags.peekSourcePreservation` stays disabled until companion
activation is completed. The installed mouse keeps ordinary Option-F12 meanwhile.
The first Peek runs VS Code's native command. When another Peek is already open,
the companion closes it, restores the source's logical top line, then requests
the next native Peek. It does not wait for the language lookup and restore later.
The native diff focus context identifies the original or modified side, including
editors with no `viewColumn`. Ambiguous same-URI editors keep native behavior.
Ordinary keyboard Option-F12 is unchanged. Activating an update to this already
running companion requires VS Code's extension restart.
The existing source-preserving Peek route remains separate from Wand history.

Package it from the repository root with `make vscode-bridge`, then install the
resulting VSIX through VS Code's normal extension installer.

## Razer stage readiness

Merge `razer-stage-hold-keybindings.json` into the current VS Code user
keybindings without replacing existing entries. The bindings call Better Git's
source-tagged readiness/clear commands with Razer arguments; they do not stage.
Mouse build 180 uses Command-Shift-F20/F15 for Razer. Corsair keeps
Control-Option-Command-F20/F15. Both Default Karabiner output and the app's VS
Code child must use the same bindings.

Do not restore Hyper for Razer readiness. Karabiner emits intermediate modifier
states, and Control-Shift-Option starts VoiceInk before Command completes Hyper.
Keeping Control and Option out of Razer feedback prevents the collision in any
press/release ordering. Preserve the normal VoiceInk shortcut and its immediate
start behavior.
