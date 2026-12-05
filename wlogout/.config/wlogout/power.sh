#!/bin/sh
# shortcut: pixel margins sized for 1920x1080; compute from hyprctl monitors if another resolution is used.
exec wlogout -b 6 -c 24 -T 440 -B 440 -L 300 -R 300 "$@"
