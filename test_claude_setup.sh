#!/usr/bin/env bash
# Self-check for claude-setup.sh with stand-in git and claude in a throwaway home: nothing is downloaded.
set -euo pipefail
repo=$(cd "$(dirname "$0")" && pwd); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/repo/claude" "$T/home/.claude/skills/mine"
cp "$repo/claude-setup.sh" "$T/repo/"
echo rules > "$T/repo/claude/CLAUDE.md"
printf '# c\nmine o/r aaaaaaaaaaaaaaaa skills/mine\ngood o/r aaaaaaaaaaaaaaaa skills/good\nbad o/broken bbbbbbbbbbbbbbbb skills/bad\n' > "$T/repo/claude/skills.txt"
cat > "$T/bin/git" <<'G'
#!/bin/sh
case "$*" in
  "init -q "*) mkdir -p "$3" ;;
  *o/broken*) exit 1 ;;
  *checkout*) mkdir -p "$2/skills/good" && touch "$2/skills/good/SKILL.md" ;;
esac
G
printf '#!/bin/sh\necho "$*" >> "%s/calls"\n' "$T" > "$T/bin/claude"
chmod +x "$T/bin/"*
run() { HOME=$T/home PATH=$T/bin:/usr/bin bash "$T/repo/claude-setup.sh" > "$T/log" 2>&1; }

run && { echo "a failed download must give a non-zero exit"; exit 1; }
test -f "$T/home/.claude/skills/good/SKILL.md"
test ! -e "$T/home/.claude/skills/bad"
test ! -L "$T/home/.claude/skills/mine"
grep -q '1 added, 1 already there' "$T/log"
grep -q 'plugin install ponytail@ponytail' "$T/calls"
echo changed > "$T/home/.claude/CLAUDE.md"; run || true
grep -qx changed "$T/home/.claude/CLAUDE.md"
grep -q '0 added, 2 already there' "$T/log"
echo ok
