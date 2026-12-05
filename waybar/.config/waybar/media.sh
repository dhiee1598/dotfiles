#!/bin/sh
# Title of what is playing now (empty when paused or stopped) for Waybar, without "(Official Video)" style clutter. Self-check: media.sh --test
clean() {
    sed -u -E 's/ *[([][^][()]*(official|lyrics?|video|audio|visuali[sz]er|\bmv\b)[^][()]*[])]//Ig; s/ *\| *official.*$//I'
}

if [ "$1" = "--test" ]; then
    [ "$(echo 'Multo - Cup of Joe (Official Lyric Video)' | clean)" = "Multo - Cup of Joe" ] &&
    [ "$(echo 'Song [Official MV] | Official Channel' | clean)" = "Song" ] &&
    [ "$(echo 'Mahika (Live at The Cozy Cove)' | clean)" = "Mahika (Live at The Cozy Cove)" ] &&
    echo ok
    exit
fi

# the playing title, Spotify first; a paused player or an idle browser tab shows nothing
playing() {
    playerctl -p spotify,%any -a metadata --format '{{status}}:{{markup_escape(title)}}' 2>/dev/null |
        sed -n 's/^Playing://p' | head -n 1 | clean
}

# every change of any player is only the signal to look at all of them again
playerctl -a -F metadata --format '{{playerName}} {{status}} {{title}}' 2>/dev/null |
    while IFS= read -r _; do
        song=$(playing)
        printf '%s\n' "$song"
    done
