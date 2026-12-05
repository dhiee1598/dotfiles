"""NetworkManager through nmcli, for the network popup."""
import os
import subprocess


def nmcli(*args, secret=None, timeout=45):
    """(worked, output or error). A password goes through stdin, so it never shows in the process list."""
    command = ["nmcli"] + (["--ask"] if secret is not None else []) + list(args)
    try:
        result = subprocess.run(command, input="" if secret is None else secret + "\n", capture_output=True,
                                text=True, timeout=timeout, env=dict(os.environ, LC_ALL="C.UTF-8"))
    except (OSError, subprocess.SubprocessError) as error:
        return False, type(error).__name__
    if result.returncode == 0:
        return True, result.stdout
    lines = (result.stderr or result.stdout).strip().splitlines()
    return False, lines[-1] if lines else "nmcli failed"


def fields(line):
    """Split one line of `nmcli -t` output, where ':' and '\\' inside a value are escaped with '\\'."""
    values, current, characters = [], "", iter(line)
    for character in characters:
        if character == "\\":
            current += next(characters, "")
        elif character == ":":
            values.append(current)
            current = ""
        else:
            current += character
    return values + [current]


def devices(text):
    """Ethernet and Wi-Fi devices from `-f DEVICE,TYPE,STATE,CONNECTION device`."""
    rows = (fields(line) for line in text.splitlines())
    return [dict(zip(("device", "type", "state", "connection"), row)) for row in rows
            if len(row) == 4 and row[1] in ("ethernet", "wifi") and row[2] != "unmanaged"]


def access_points(text):
    """One entry per network name from `-f IN-USE,SIGNAL,SECURITY,SSID`: the one in use, else the strongest."""
    found = {}
    for line in text.splitlines():
        row = fields(line)
        if len(row) != 4 or not row[3]:
            continue
        point = {"used": row[0] == "*", "signal": int(row[1] or 0), "security": row[2], "name": row[3]}
        other = found.get(point["name"])
        if other is None or (point["used"], point["signal"]) > (other["used"], other["signal"]):
            found[point["name"]] = point
    return sorted(found.values(), key=lambda p: (not p["used"], -p["signal"], p["name"]))


def saved(run=nmcli):
    ok, text = run("-t", "-f", "NAME,TYPE", "connection", "show")
    rows = (fields(line) for line in text.splitlines()) if ok else ()
    return {row[0] for row in rows if len(row) == 2 and row[1] == "802-11-wireless"}


def connect(name, password=None, run=nmcli):
    known = name in saved(run)
    if known:
        return run("--wait", "30", "connection", "up", "id", name, secret=password)
    ok, message = run("--wait", "30", "device", "wifi", "connect", name, secret=password)
    if not ok and password is not None:
        run("connection", "delete", "id", name)    # or the wrong password stays saved
    return ok, message


def snapshot(run=nmcli):
    """Everything the popup shows."""
    found = devices(run("-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device")[1])
    wifi = any(d["type"] == "wifi" for d in found)
    enabled = wifi and run("radio", "wifi")[1].strip() == "enabled"
    points = []
    if enabled:
        points = access_points(run("-t", "-f", "IN-USE,SIGNAL,SECURITY,SSID", "device", "wifi", "list",
                                   "--rescan", "no")[1])
    return {"devices": found, "wifi": wifi, "enabled": enabled, "points": points}
