#!/bin/sh
# Spotify: start it, hide it (music keeps playing) or bring it to this workspace.
window=$(hyprctl clients -j | jq -r 'first(.[] | select(.class | ascii_downcase == "spotify")) | "\(.address) \(.workspace.id)"')
[ -n "$window" ] || exec spotify-launcher
address=${window% *}
here=$(hyprctl activeworkspace -j | jq .id)
if [ "${window#* }" = "$here" ]; then
    hyprctl dispatch "hl.dsp.window.move({ workspace = 'special:spotify', follow = false, window = 'address:$address' })" >/dev/null
else
    hyprctl dispatch "hl.dsp.window.move({ workspace = $here, follow = false, window = 'address:$address' })" >/dev/null
    hyprctl dispatch "hl.dsp.focus({ window = 'address:$address' })" >/dev/null
fi
