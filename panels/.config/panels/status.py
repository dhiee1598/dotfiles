#!/usr/bin/env python3
"""Claude Code status data. `statusline` saves Claude Code's JSON; `bar` prints the Waybar text."""
import glob
import json
import os
import sys
import time

CACHE = os.path.expanduser("~/.cache/claude-panel/status.json")


def load(path=CACHE):
    try:
        with open(path) as f:
            data = json.load(f)
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def save(new, path=CACHE):
    # A session reports no limits before its first reply; keep the last known ones.
    new.setdefault("rate_limits", load(path).get("rate_limits"))
    os.makedirs(os.path.dirname(path), mode=0o700, exist_ok=True)
    tmp = f"{path}.{os.getpid()}"
    with open(tmp, "w") as f:
        json.dump(new, f)
    os.replace(tmp, path)


def last_session(root=os.path.expanduser("~/.claude/projects")):
    """Folder of the most recently used Claude conversation, or None."""
    files = glob.glob(os.path.join(root, "*", "*.jsonl"))
    for path in sorted(files, key=os.path.getmtime, reverse=True):
        try:
            with open(path, errors="replace") as f:
                for line in f:
                    try:
                        cwd = json.loads(line).get("cwd")
                    except (ValueError, AttributeError):
                        continue
                    if cwd:
                        if os.path.isdir(cwd):
                            return cwd
                        break
        except OSError:
            continue
    return None


def get(data, *keys):
    for key in keys:
        data = data.get(key) if isinstance(data, dict) else None
    return data


def limit(data, name, now=None):
    """(percent or None, reset epoch or None). A window that already reset has no known value."""
    percent = get(data, "rate_limits", name, "used_percentage")
    resets = get(data, "rate_limits", name, "resets_at")
    if resets and resets <= (now or time.time()):
        return None, None
    return percent, resets


def pct(value):
    return "no data" if value is None else f"{value:.0f}%"


def main(mode):
    if mode == "statusline":
        try:
            data = json.load(sys.stdin)
        except ValueError:
            return
        save(data)
        data = load()
        print(" · ".join([
            get(data, "model", "display_name") or "Claude",
            f"ctx {pct(get(data, 'context_window', 'used_percentage'))}",
            f"5h {pct(limit(data, 'five_hour')[0])}",
            f"week {pct(limit(data, 'seven_day')[0])}",
        ]))
    else:
        percent = limit(load(), "five_hour")[0]
        # Robot glyph, larger and red so it reads at a glance.
        icon = "<span size='x-large' color='#ef2b33'>\U000f06a9</span>"
        print(icon if percent is None else f"{icon}  {percent:.0f}%")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "bar")
