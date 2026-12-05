#!/bin/sh
# Opens pavucontrol with its own red theme; click again closes it.
dir=$(dirname "$(readlink -f "$0")")
pgrep -x pavucontrol >/dev/null && exec pkill -x pavucontrol
XDG_CONFIG_HOME="$dir/pavu" exec pavucontrol
