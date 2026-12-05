"""Self-check: python3 test_termfilter.py"""
import os
import subprocess
import sys
import tempfile

import termfilter as t

assert t.clean(b"a\x1b[?ub\x1b[>1uc\x1b[<ud\x1b[>0qe") == (b"abcde", b"")
keep = b"\x1b[?25h\x1b[31mred\x1b[u\x1b[2 q"   # normal codes, restore cursor and cursor shape stay
assert t.clean(keep) == (keep, b"")
out, held = t.clean(b"x\x1b[?")
assert (out, held) == (b"x", b"\x1b[?") and t.clean(held + b"uy") == (b"y", b"")

with tempfile.TemporaryDirectory() as d:
    here = os.path.dirname(os.path.abspath(__file__))
    done = subprocess.run([sys.executable, "-I", os.path.join(here, "termfilter.py"), f"{d}/pid",
                           "sh", "-c", "printf 'A\\033[?uB'; exit 3"], capture_output=True, input=b"", timeout=10)
    assert done.stdout == b"AB" and done.returncode == 3, done
    assert open(f"{d}/pid").read().isdigit()
    missing = subprocess.run([sys.executable, "-I", os.path.join(here, "termfilter.py"), f"{d}/pid", "no-such-program"],
                             capture_output=True, input=b"", timeout=10)
    assert missing.returncode == 127 and b"Cannot start no-such-program" in missing.stdout, missing
print("ok")
