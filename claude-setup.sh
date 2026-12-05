#!/usr/bin/env bash
# Claude Code extras for a new machine: skills (pinned commits), plugins and the global CLAUDE.md.
# Safe to run again: anything already there is kept.
set -euo pipefail

repo_dir=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
claude_dir=$HOME/.claude
sources=$claude_dir/skills-src
failed=0

step() { printf '\n\033[1;31m==>\033[0m %s\n' "$1"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$1"; failed=1; }

[[ $EUID -ne 0 ]] || { echo "Run this as your normal user, not root." >&2; exit 1; }
command -v git >/dev/null || { echo "git is needed: sudo pacman -S git" >&2; exit 1; }

fetch() {   # repo commit folder: one commit only, moved into place when complete
    rm -rf "$3.part" &&
        git init -q "$3.part" &&
        git -C "$3.part" fetch -q --depth 1 "https://github.com/$1.git" "$2" &&
        git -C "$3.part" checkout -q FETCH_HEAD &&
        mv "$3.part" "$3"
}

step "Skills"
mkdir -p "$claude_dir/skills" "$sources"
added=0 kept=0
while read -r name repo commit path; do
    [[ -z $name || $name == \#* ]] && continue
    target=$claude_dir/skills/$name
    if [[ -e $target || -L $target ]]; then kept=$((kept + 1)); continue; fi
    dir=$sources/${repo//\//-}-${commit:0:12}
    if [[ ! -d $dir ]]; then
        echo "  downloading $repo"
        fetch "$repo" "$commit" "$dir" </dev/null || { warn "could not download $repo, skipped $name"; continue; }
    fi
    [[ -f $dir/$path/SKILL.md ]] || { warn "no SKILL.md for $name in $repo"; continue; }
    ln -s "$(realpath "$dir/$path")" "$target"
    added=$((added + 1))
done < "$repo_dir/claude/skills.txt"
echo "  $added added, $kept already there"

step "Global CLAUDE.md"
if [[ -e $claude_dir/CLAUDE.md ]]; then
    echo "  already there, left as it is"
else
    cp "$repo_dir/claude/CLAUDE.md" "$claude_dir/CLAUDE.md"
    echo "  copied"
fi

step "Plugins"
if command -v claude >/dev/null; then
    for market in anthropics/claude-plugins-official DietrichGebert/ponytail ayghri/i-have-adhd; do
        claude plugin marketplace add "$market" </dev/null || echo "  (marketplace $market not added; it may be there already)"
    done
    for plugin in superpowers@claude-plugins-official ponytail@ponytail i-have-adhd@i-have-adhd; do
        claude plugin install "$plugin" </dev/null || warn "could not install $plugin"
    done
else
    warn "Claude Code is not installed: install it, sign in, then run this again for the plugins"
fi

if ((failed)); then
    printf '\nFinished with warnings, see above.\n'
    exit 1
fi
printf '\nDone. Restart Claude Code to load the skills.\n'
