#!/bin/bash
# Bouncing bars for Waybar, flat when silent.

BARS=("▁" "▂" "▃" "▄" "▅" "▆" "▇" "█")

cava -p ~/.config/cava/waybar | while IFS= read -r line; do
    output=""
    for val in $line; do
        output+="${BARS[$val]:-▁}"
    done
    echo "$output"
done
