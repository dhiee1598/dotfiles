#!/bin/sh
# Self-check for power.sh with stand-in hyprctl and wlogout.
here=$(dirname "$(readlink -f "$0")")
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
printf '#!/bin/sh\ncat "%s/monitors"\n' "$tmp" > "$tmp/hyprctl"
printf '#!/bin/sh\necho "$@"\n' > "$tmp/wlogout"
chmod +x "$tmp/hyprctl" "$tmp/wlogout"
check() { # width height scale transform expected-ends expected-sides
    printf '[{"focused":true,"width":%s,"height":%s,"scale":%s,"transform":%s}]' "$1" "$2" "$3" "$4" > "$tmp/monitors"
    got=$(PATH="$tmp:$PATH" sh "$here/power.sh")
    [ "$got" = "-b 6 -c 24 -T $5 -B $5 -L $6 -R $6" ] || { echo "FAIL ${1}x$2 scale $3 transform $4: $got"; exit 1; }
}
check 1920 1080 1 0 440 300
check 1366 768 1 0 316 213
check 2560 1600 1.6 0 418 250
check 1080 1920 1 1 440 300
echo '[]' > "$tmp/monitors"
[ "$(PATH="$tmp:$PATH" sh "$here/power.sh")" = "-b 6 -c 24 -T 440 -B 440 -L 300 -R 300" ] || { echo "FAIL fallback"; exit 1; }
echo ok
