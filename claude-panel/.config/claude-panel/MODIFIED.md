# Claude panel from Anserin

Only the Claude panel of https://github.com/lukpednoi/Anserin (commit ec50d31),
AGPL-3.0-or-later. See LICENSE.md, NOTICE.md and CREDITS.md.

Changes made on 2026-12-05:
- `src/quickshell/shell.qml` and `claude-panel.sh` added to run the panel on its own.
- Colors changed from orange to red and neutral gray.
- The panel continues the most recent conversation when it opens.
- The session's status line is also saved for the Waybar usage button.
- The panel can be dragged by its top strip, and folds into the Waybar button instead of a corner dome.
- The Fold button was removed; the Waybar button folds and unfolds.
- Sessions list: a Delete button (second click confirms) moves a session to the trash.
- Red frame while the panel has the keyboard; it takes the keyboard on open and unfold. File edits no longer reload it.
- Clicking the terminal takes the keyboard back from the filter box; the drag strip no longer covers the icon rail.
- `scripts/claude-panel/termfilter.py` removes terminal codes that showed as a stray "u"; inherited tmux and kitty variables are dropped. The drag strip no longer covers the model menu.
- Started from a Hyprland shortcut, the panel takes the terminal's PATH so `claude` is found.
