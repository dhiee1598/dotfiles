"""Self-check: python3 test_bridge.py"""
import os
import tempfile

import bridge

with tempfile.TemporaryDirectory() as home:
    os.environ["HOME"] = home
    project = f"{home}/.claude/projects/p"
    sid = "0123abcd-0000-0000-0000-000000000000"
    os.makedirs(f"{project}/{sid}")
    open(f"{project}/{sid}.jsonl", "w").close()
    gone = []
    later = os.path.getmtime(f"{project}/{sid}.jsonl") + 3600
    for bad, now in (("../../etc", later), ("*", later), ("", later), ("ffffffff-0000", later), (sid, later - 3590)):
        try:
            bridge.cmd_trash(bad, gone.append, now)
        except ValueError:
            continue
        raise AssertionError(bad)
    assert gone == []
    bridge.cmd_trash(sid, gone.append, later)
    assert gone == [f"{project}/{sid}", f"{project}/{sid}.jsonl"]
print("ok")
