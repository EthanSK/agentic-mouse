# Codex mouse shortcuts

Chats Selection + Wheel uses Codex's `previousThread` and `nextThread`
commands through dedicated Hyper-F13 and Hyper-F14 bindings. Hyper means
Command, Control, Option and Shift together. The regular Command-Option-arrow
shortcuts also match tab navigation, which can select side chats first.

Merge the entries in `keybindings.json` into `~/.codex/keybindings.json`.
Preserve all existing entries. If either command already has custom bindings,
retain those and put its dedicated Hyper shortcut first; do not restore
defaults that the user deliberately removed. Reject a Hyper shortcut already
assigned to another command.

The fragment includes the macOS defaults because Codex replaces a command's
default bindings once any custom binding exists for that command. It does not
change `nextTab`, `previousTab`, recent-chat navigation or other mouse actions.

Order matters: Codex 26.901.31953 registers only the first two bindings for
each thread command in its native menu. Put Hyper first, then preserve the
existing shortcuts in their original order. Appending Hyper third caused
Chats Selection to stop responding. After saving, switch to another app and
return to Codex; its window-focus handler rebuilds the menu from the file.
No Codex restart is required.

Verify with multiple side chats open and a side-chat composer focused: each
wheel detent must select the adjacent main-sidebar task, leaving side-tab
selection unchanged. The transport is shared by Corsair 6 and Razer 4.

## Voice and microphone

The same fragment includes the two dedicated shortcuts used by Agentic Mouse:

| Action | Codex command | Mouse shortcut |
| --- | --- | --- |
| Start voice | `composer.startVoiceMode` | Hyper-F17 |
| Mute / unmute the voice microphone | `realtimeVoice.toggleMicrophoneMute` | Hyper-F20 |

Merge these entries into the same `~/.codex/keybindings.json`; do not replace
the whole file. Preserve each command's existing custom bindings and defaults
you still use. The fragment retains Control-Shift-V, the installed Codex app's
default for `composer.startVoiceMode`. Do not restore it if you deliberately
removed it. No microphone default is assumed; retain any one your Codex version
already provides. Reject a Hyper shortcut assigned to a different command.

These bindings need a Codex version/account with the corresponding voice
feature and commands. They do not add voice support to an unavailable receiver.
Switch away from Codex and back after saving. When ready to make a real call,
start voice normally and verify its microphone indicator changes for both mute
and unmute. Do not test by sending voice shortcuts during someone else's call.

Pin uses Command-Option-P in the supported app; it needs no extra binding in
this fragment. Speed and reasoning read Codex's configured native shortcuts.
Other keyboard layouts and app versions still need the checks in the
[first-run guide](../../docs/SETUP-GUIDE.md#codex-and-claude-app-shortcuts).

## Claude Session (optional)

The Claude Session mouse control needs the separate **Claude Session** Codex
plugin and its **New tab → More tools… → Open Claude session** entry.
Installing Claude Desktop alone does not add that plugin. Agentic Mouse only
opens its existing menu entry.

This guide does not yet provide a verified public installer for the local
development plugin used in Ethan's setup. If the menu entry is missing, leave
this optional control unused. Use **Choose App → Claude** to control the
standalone [Claude for Mac](https://claude.com/download) instead. The separate
claude-in-codex model bridge and similarly named plugins are different projects;
do not install one as a substitute for this menu entry.
