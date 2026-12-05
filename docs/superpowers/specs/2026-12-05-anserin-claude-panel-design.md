# Claude panel from Anserin

## Intent
Use the Claude panel of https://github.com/lukpednoi/Anserin from the Waybar robot button.

## Goals
- Its panel as is: files, commands, sessions and settings rail, terminal with Fold, model and effort menus, usage, task checklist.
- Mono red palette. Opens on the most recent conversation. The Waybar usage number keeps updating.

## Non-goals
The rest of the Anserin shell: bar, lock screen, SDDM, installer.

## Approaches
- **Copy only the panel and run it with Quickshell (picked).** Needs `quickshell` and `qmltermwidget` from the official repo.
- Rebuild the layout in the existing GTK window: no new packages, much more code, less polish.
- Install all of Anserin: replaces most of this setup.

## Notes
Third-party code under AGPL-3.0-or-later; license and notices are kept next to it.
It replaces the GTK Claude window, which is removed once the new panel is verified.
