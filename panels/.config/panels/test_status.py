"""Self-check: python3 test_status.py"""
import os
import tempfile

import status

with tempfile.TemporaryDirectory() as d:
    path = f"{d}/s.json"
    assert status.load(path) == {}
    status.save({"rate_limits": {"five_hour": {"used_percentage": 42, "resets_at": 2000}}}, path)
    status.save({"model": {"display_name": "X"}}, path)
    data = status.load(path)
    assert status.limit(data, "five_hour", now=1000) == (42, 2000)
    assert status.limit(data, "five_hour", now=3000) == (None, None)
    assert status.limit(data, "seven_day", now=1000) == (None, None)
    open(path, "w").write("[broken")
    assert status.load(path) == {}

with tempfile.TemporaryDirectory() as d:
    assert status.last_session(d) is None
    os.mkdir(f"{d}/p")
    open(f"{d}/p/a.jsonl", "w").write('junk\n{"type":"x"}\n{"cwd":"%s"}\n' % d)
    assert status.last_session(d) == d
    open(f"{d}/p/b.jsonl", "w").write('{"cwd":"/no/such/folder"}\n')
    os.utime(f"{d}/p/a.jsonl", (1, 1))
    assert status.last_session(d) == d

assert status.pct(None) == "no data" and status.pct(41.6) == "42%"
print("ok")
