#!/bin/sh
# Power menu: one row of six square buttons, sized from the focused screen.
screen=$(hyprctl monitors -j 2>/dev/null | jq -r '.[] | select(.focused)
    | (if .transform % 2 == 1 then [.height, .width] else [.width, .height] end) as $s
    | "\($s[0] / .scale | floor) \($s[1] / .scale | floor)"')
width=${screen% *} height=${screen#* }
[ -n "$screen" ] || width=1920 height=1080

gap=24
sides=$((width * 300 / 1920))                          # empty space left and right
button=$(((width - 2 * sides - 5 * gap) / 6))
ends=$(((height - button) / 2))                        # empty space above and below
[ "$ends" -ge 0 ] || ends=0
exec wlogout -b 6 -c "$gap" -T "$ends" -B "$ends" -L "$sides" -R "$sides" "$@"
