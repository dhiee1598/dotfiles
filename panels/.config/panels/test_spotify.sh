#!/bin/sh
# Self-check for spotify.sh with stand-in hyprctl and spotify-launcher: no real window is touched.
here=$(dirname "$(readlink -f "$0")")
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/hyprctl" <<STUB
#!/bin/sh
case \$1 in
    clients) cat "$tmp/clients" ;;
    activeworkspace) echo '{"id":2}' ;;
    dispatch) echo "\$2" >> "$tmp/calls" ;;
esac
STUB
printf '#!/bin/sh\necho launch >> "%s/calls"\n' "$tmp" > "$tmp/spotify-launcher"
chmod +x "$tmp/hyprctl" "$tmp/spotify-launcher"
run() { echo "$1" > "$tmp/clients"; : > "$tmp/calls"; PATH="$tmp:$PATH" sh "$here/spotify.sh"; }
fail() { echo "FAIL: $1"; exit 1; }

run '[]'
grep -qx launch "$tmp/calls" || fail "not running must start Spotify"
run '[{"class":"Spotify","address":"0xa","workspace":{"id":2}}]'
grep -q "special:spotify.*address:0xa" "$tmp/calls" || fail "a visible window must be hidden"
run '[{"class":"Spotify","address":"0xa","workspace":{"id":-98}}]'
grep -q "workspace = 2," "$tmp/calls" && grep -q "focus" "$tmp/calls" || fail "a hidden window must come back"
echo ok
