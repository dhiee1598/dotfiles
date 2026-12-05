"""Self-check for net.py with canned nmcli answers: no network is touched."""
import sys

sys.dont_write_bytecode = True

import net

assert net.fields(r"a\:b:c\\d:") == ["a:b", "c\\d", ""]
assert [d["device"] for d in net.devices(
    "enp5s0:ethernet:connected:Wired connection 1\nveth1:ethernet:unmanaged:\nlo:loopback:connected:lo\n")] == ["enp5s0"]
points = net.access_points(" :40:WPA2:Home\n*:30:WPA2:Home\n :90::Cafe\\: 2\n :50:WPA2:\n")
assert [(p["name"], p["signal"], p["used"]) for p in points] == [("Home", 30, True), ("Cafe: 2", 90, False)]


def fake(known, works):
    calls = []

    def run(*args, secret=None):
        calls.append((args, secret))
        if "show" in args:
            return True, "Home:802-11-wireless\n" if known else ""
        return works, ""
    return run, calls


run, calls = fake(known=False, works=False)
net.connect("Home", "wrong", run)
assert calls[1] == (("--wait", "30", "device", "wifi", "connect", "Home"), "wrong")
assert calls[2][0] == ("connection", "delete", "id", "Home")
assert all("wrong" not in args for args, _ in calls), "password must not be an argument"
run, calls = fake(known=True, works=False)
net.connect("Home", "wrong", run)
assert not any("delete" in args for args, _ in calls), "a saved network is never deleted"
assert calls[1][0][-3:] == ("up", "id", "Home")
print("ok")
