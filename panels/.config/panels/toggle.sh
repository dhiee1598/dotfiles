#!/bin/sh
# claude: the Claude panel (claude-panel/) opens, then folds and unfolds.
# media, calendar, system, network: click again closes it; opening one closes the others.
dir=$(dirname "$0")
[ "$1" = claude ] && exec "$HOME/.config/claude-panel/claude-panel.sh"
if pgrep -f "panel\.py $1\$" >/dev/null; then
    exec pkill -f 'panel\.py (media|calendar|system|network)$'
fi
pkill -f 'panel\.py (media|calendar|system|network)$'
exec python3 "$dir/panel.py" "$1"
