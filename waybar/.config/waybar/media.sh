#!/bin/sh
# Current song for Waybar without "(Official Video)" style clutter. Self-check: media.sh --test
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

playerctl -p spotify,%any -F metadata --format '{{markup_escape(title)}}' 2>/dev/null | clean
