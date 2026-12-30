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
selection unchanged. Use Corsair 4 or Razer 6 for Chats Selection.
Corsair 6 and Razer 4 adjust reasoning effort.

## Voice

Focus the chat box in Codex and press **11** on either mouse to paste
`/voice`. Check the text and press **Enter** yourself. This works like a
normal paste at the cursor, so start with an empty chat box for a slash command.
Button 11 needs no custom shortcut. Keep any microphone shortcut you use elsewhere.

The separate **Voice mode** button (Corsair 12 or Razer 10) still uses
Hyper-F17 for `composer.startVoiceMode`. Preserve the shortcuts you use when
merging the fragment. It includes Control-Shift-V, which you can omit if you
previously removed it. Check for conflicting bindings first.

Switch away from Codex and back after saving. Voice availability depends on
your Codex version and account.

Pin uses Command-Option-P in the supported app; it needs no extra binding in
this fragment. In the active Codex window, **Pin/Unpin** on Corsair 1,
Razer 3 or the Wand opens the pinned chat above the one you unpin. At
the top it wraps to the last pin. When pinning a chat, it opens the
next pinned chat below its new position, or the one above at the bottom.
Agentic Mouse reads the active account’s pinned order and selected chat
from Codex’s local settings in read-only mode. Once Codex changes that
pin, it opens the destination by its Codex chat link and checks which
chat opened. Closing the Wand panel does not cancel the move. If the
settings are unavailable, the visible sidebar provides an Accessibility
fallback. With no other pin, navigation stays put. The keyboard shortcut
itself is unchanged.

Speed and reasoning read Codex's configured native shortcuts.
Other keyboard layouts and app versions still need the checks in the
[first-run guide](../../docs/SETUP-GUIDE.md#codex-and-claude-app-shortcuts).

## Claude Session (optional)

The separate **Claude Session** Codex plugin adds **Open Claude session**
to Codex’s New tab menu. To open it manually, choose **New tab** and select
that item, under **More tools…** if needed. Installing Claude Desktop alone
does not add the plugin.

This guide does not yet provide a verified public installer for the local
development plugin used in Ethan's setup. If the menu entry is missing, leave
this optional plugin out of your mouse setup. Use **Choose App → Claude** to control the
standalone [Claude for Mac](https://claude.com/download) instead. The separate
claude-in-codex model bridge and similarly named plugins are different projects;
do not install one as a substitute for this menu entry.
