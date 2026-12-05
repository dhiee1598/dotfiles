#!/bin/bash
# Self-check for maintain.sh with stand-in commands and a throwaway home folder: nothing real is touched.
here=$(dirname "$(readlink -f "$0")")
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/home/.cache/app"
for name in sudo yay gio; do printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\n' "$name" "$tmp" > "$tmp/bin/$name"; done
printf '#!/bin/sh\nexit 1\n' > "$tmp/bin/pacman"   # no orphans
chmod +x "$tmp"/bin/*
run() { : > "$tmp/calls"; printf "$2" | env -u XDG_CACHE_HOME -u XDG_DATA_HOME HOME="$tmp/home" PATH="$tmp/bin:/usr/bin" bash "$here/maintain.sh" "$1" >/dev/null 2>&1; }
fail() { echo "FAIL: $1"; exit 1; }

run clean 'n\nn\n\n'
[[ -d $tmp/home/.cache/app && ! -s $tmp/calls ]] || fail "answering no must delete nothing"
run clean 'y\ny\n\n'
[[ ! -e $tmp/home/.cache/app && -d $tmp/home/.cache ]] || fail "cache contents not cleared"
grep -q 'sudo find /var/cache/pacman/pkg' "$tmp/calls" && grep -q 'gio trash --empty' "$tmp/calls" || fail "missing cleanup step"
run update '\n'
grep -qx 'yay -Syu' "$tmp/calls" || fail "update did not call yay"
echo ok
