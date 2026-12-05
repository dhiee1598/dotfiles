#!/bin/bash
# Bouncing bars for Waybar. Prints an empty line when silent, which hides the module.

BARS=("▁" "▂" "▃" "▄" "▅" "▆" "▇" "█")

cava -p ~/.config/cava/waybar | while IFS= read -r line; do
    output=""
    silent=true
    for val in $line; do
        (( val > 0 )) && silent=false
        output+="${BARS[$val]:-▁}"
    done
    $silent && echo "" || echo "$output"
done
