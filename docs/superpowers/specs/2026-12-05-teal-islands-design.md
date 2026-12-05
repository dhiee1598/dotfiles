# Teal islands: desktop restyle

## Intent
Make the Hyprland desktop look modern and consistent, from login screen to terminal.

## Goals
- One palette and one shape language across Waybar, rofi, kitty, wlogout, swaync, hyprlock, Hyprland and SDDM.
- Same wallpaper (`geometric-abstract.jpg`) on desktop, lock and login.

## Non-goals
- No new packages. No change to keybinds, monitors or autostart.
- neofetch, tmux, cava, GTK settings stay as they are.

## Approaches
- **Teal islands (picked):** restyle the current stack, colors from the wallpaper. Smallest change. Colors stay fixed.
- Catppuccin pastel: same work, needs a matching wallpaper.
- matugen auto colors: recolors per wallpaper, adds a package and templates.
- Quickshell/Noctalia: most modern, replaces Waybar, biggest change.

## Design
Palette: ink `#080a0e`, surface `#11161d`, teal `#2fc3dc`, coral `#e8704f`, text `#e8f1f3`, muted `#82959e`.
Teal marks focus and selection. Coral marks power and warnings.
Font stays FiraCode Nerd Font. Radius: 16 for panels, full pill for bar islands and inputs.

| Part | Change |
|---|---|
| Waybar | Three floating pills, no box per module, workspaces as dots with a wide teal active one. All modules kept. |
| rofi | Two panes: wallpaper panel left, search and one-column app list right. |
| kitty | New palette with distinct green/blue/magenta, more padding, rounded tabs. |
| wlogout | One centered row of six round tiles. Fix Logout for the Lua config (`hyprctl dispatch 'hl.dsp.exit()'`). |
| swaync | New themed `style.css` in a new `swaync` stow folder. |
| hyprlock | Large clock, avatar, one pill password field. |
| Hyprland | Rounding 16, gaps 6/16, teal to coral active border, blur on bar, rofi, notifications, wlogout. |
| SDDM | Same layout as hyprlock: clock, pill fields, session picker, power buttons. |

## Constraints
- Hyprland 0.57 Lua config. GTK CSS limits for Waybar, wlogout and swaync.
- SDDM theme lives in `/usr/share/sddm/themes`; installing it needs `sudo`, run by the user.
- Contrast at least 4.5:1 for text. Keyboard focus stays visible in wlogout, rofi and SDDM.

## Verification
Reload Hyprland and Waybar with no errors, screenshot each part, preview SDDM with `sddm-greeter --test-mode`.

## Builder's call
Exact spacing, opacity and animation timing.
