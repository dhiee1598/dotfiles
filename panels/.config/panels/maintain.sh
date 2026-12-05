#!/bin/bash
# Waybar buttons: "update" upgrades official and AUR packages, "clean" frees disk space.

ask() { local answer; read -rp "$1 [y/N] " answer || exit 1; [[ $answer == [yY]* ]]; }

size() { du -sh "$1" 2>/dev/null | cut -f1; }

update() {
    if command -v yay >/dev/null; then yay -Syu; else sudo pacman -Syu; fi
}

clean() {
    local cache=${XDG_CACHE_HOME:-$HOME/.cache} orphans status=0
    echo "Package cache : $(size /var/cache/pacman/pkg)"
    echo "App caches    : $(size "$cache")  ($cache, includes yay builds)"
    echo "Trash         : $(size "${XDG_DATA_HOME:-$HOME/.local/share}/Trash")"
    echo
    echo "Close your browser and Spotify first. Caches are rebuilt or downloaded again when needed."
    if ask "Delete package caches, app caches and logs older than 2 weeks?"; then
        sudo find /var/cache/pacman/pkg -mindepth 1 -delete || status=1
        [[ -d $cache ]] && { find "$cache/" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} + || status=1; }
        sudo journalctl --vacuum-time=2weeks || status=1
    fi
    mapfile -t orphans < <(pacman -Qtdq)
    if ((${#orphans[@]})); then
        echo
        echo "Packages nothing depends on any more (pacman asks before removing):"
        sudo pacman -Rns "${orphans[@]}" || status=1
    fi
    echo
    if ask "Empty the trash? This cannot be undone."; then gio trash --empty || status=1; fi
    return $status
}

case ${1:-} in
    update | clean)
        if "$1"; then echo; echo "Done."; else echo; echo "Not everything finished. See the messages above."; fi
        read -rp "Press Enter to close." _
        ;;
    *) echo "usage: maintain.sh update|clean" >&2; exit 2 ;;
esac
