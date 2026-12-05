#!/bin/sh
# Waybar button: open the Claude panel, or hide/show its window when it is already running.
dir=$(dirname "$(readlink -f "$0")")
shell="$dir/src/quickshell"
# "close" ends a running panel and never starts one.
if [ "$1" = close ]; then
    quickshell ipc -p "$shell" call claude close >/dev/null 2>&1
    exit 0
fi
# Open window: park it on a hidden workspace, or bring it here. Its position and session stay.
window=$(hyprctl clients -j | jq -r 'first(.[] | select(.class == "org.quickshell" and .title == "claude-panel")) | "\(.address) \(.workspace.id)"')
if [ -n "$window" ]; then
    address=${window% *}
    here=$(hyprctl activeworkspace -j | jq .id)
    if [ "${window#* }" = "$here" ]; then
        hyprctl dispatch "hl.dsp.window.move({ workspace = 'special:claude', follow = false, window = 'address:$address' })" >/dev/null
    else
        hyprctl dispatch "hl.dsp.window.move({ workspace = $here, follow = false, window = 'address:$address' })" >/dev/null
        hyprctl dispatch "hl.dsp.focus({ window = 'address:$address' })" >/dev/null
    fi
    exit 0
fi
quickshell ipc -p "$shell" call claude toggle >/dev/null 2>&1 && exit 0

# A record left by the last run would look like a live session and cancel --continue.
run="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/anserin/claude"
rm -f "$run/events.jsonl" "$run/status.json"

# A Hyprland shortcut has a shorter PATH than a terminal: take the terminal's, so claude and its tools are found.
if ! command -v claude >/dev/null; then
    path=$(zsh -ic 'print -r -- "PANEL_PATH=$PATH"' 2>/dev/null </dev/null | sed -n 's/.*PANEL_PATH=//p' | tail -n 1)
    export PATH="${path:-$HOME/.local/bin:$PATH}"
    command -v claude >/dev/null || export PATH="$HOME/.local/bin:$PATH"
fi

# Start in the folder of the most recent conversation and continue it.
folder=$(python3 -c 'import os,sys; sys.dont_write_bytecode=True; sys.path.append(os.path.expanduser("~/.config/panels")); import status; print(status.last_session() or "")')
if [ -n "$folder" ]; then
    export ANSERIN_CLAUDE_CWD="$folder" ANSERIN_CLAUDE_CONTINUE=1
fi
export ANSERIN_DIR="$dir/src" COLORSCHEMES_DIR="$shell/features/claude/color-schemes"
exec quickshell -p "$shell"
