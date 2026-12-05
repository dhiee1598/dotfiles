# Claude window

## Intent
Open Claude Code from Waybar in one window like the user's screenshot, with prompts visible.

## Goals
- Left: command list with a filter box. Clicking types the command into the terminal without pressing Enter.
- Middle: a real terminal (VTE) running `claude --continue` in the home folder, or `claude` when there is nothing to continue.
- Right: model, effort, 5-hour and weekly usage, context use.
- The Waybar Claude button opens it, mono red palette.

## Non-goals
No starred or reorderable commands, file or history sidebar, model or effort dropdowns, or task checklist.
It cannot take over a session running in another terminal.

## Approaches
- **One window with VTE (picked):** needs `vte3` from the official repo.
- Kitty plus side panels: no package, but three windows that drift apart.
- Continue the last chat (picked) over a session list or an always-new chat.

## Design
A normal Hyprland window, floating and centered, so it can be moved and kept open. It replaces the small Claude popup.
Closing the window ends the Claude session in it; the conversation can be continued next time.

## Verification
Screenshot of the window; click a command and see it typed.
