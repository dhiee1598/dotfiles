# Waybar panels: Claude and media

## Intent
Open a Claude Code panel and a media panel from Waybar, like the user's two screenshots.

## Goals
- Claude popup: model, effort, 5-hour and weekly usage with reset times, context use, command list (click copies), "Open in kitty".
- Media popup (Spotify or browser): cover art, player name, title, artist, seek bar, shuffle, previous, play/pause, next, repeat, volume.
- Both match the teal islands palette.

## Non-goals and anti-goals
- No lyrics, no mascot sticker, no embedded terminal, no task checklist.
- No new packages. No song data sent to any lyrics service.

## Approaches
- **GTK popups (picked):** Python GTK3 with gtk-layer-shell, all installed. Simple animation.
- Quickshell: closest look, new package and QML.
- Waybar tooltips only: smallest, no rich panel.

## Design
- New stow folder `panels` with the two popups, shared window code and the statusline script.
- Claude data: a statusline script saves the JSON Claude Code gives it to `~/.cache/claude-panel/status.json` and prints a short status line. Adds `statusLine` to `~/.claude/settings.json` (outside this repo).
- Media data and control: `playerctl`. Cover art is loaded from the address the player reports, which for Spotify is a download from its image server.
- Waybar: new `custom/claude` (5-hour usage) and `custom/media` (current song, hidden with no player). Click toggles the popup, Esc closes it.

## Limits
- Usage updates only while Claude Code runs; the panel shows the age of the data. With several sessions the latest one wins.
- Usage limits appear only after a session's first reply. Missing values show as "no data".

## Verification
A self-check for parsing the status data, then screenshots of the bar and both popups.

## Builder's call
Sizes, spacing, which commands are listed (starting with the ones in the screenshot).
