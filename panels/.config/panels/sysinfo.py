"""PC details read from /proc and /sys. Missing values come back as None."""
import glob
import json
import os
import platform
import re
import shutil
import subprocess


def read(path):
    try:
        with open(path) as f:
            return f.read().strip()
    except (OSError, ValueError):
        return None


def run(*command):
    try:
        return subprocess.run(command, capture_output=True, text=True, timeout=3).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def size(value):
    for unit in ("B", "KiB", "MiB", "GiB"):
        if value < 1024:
            return f"{value:.0f} {unit}" if unit in ("B", "KiB") else f"{value:.1f} {unit}"
        value /= 1024
    return f"{value:.1f} TiB"


def duration(seconds):
    minutes = int(seconds) // 60
    days, hours, minutes = minutes // 1440, minutes % 1440 // 60, minutes % 60
    return (f"{days}d " if days else "") + f"{hours}h {minutes}m"


def cpu_times(text):
    """(busy, total) from the first line of /proc/stat."""
    values = [int(v) for v in text.split("\n", 1)[0].split()[1:9]]
    total = sum(values)
    return total - values[3] - values[4], total  # minus idle and iowait


def cpu_percent(before, after):
    total = after[1] - before[1]
    return 100 * (after[0] - before[0]) / total if total > 0 else 0


def meminfo(text):
    """{name: bytes}"""
    pairs = (line.split(":", 1) for line in text.splitlines() if ":" in line)
    return {name: int(rest.split()[0]) * 1024 for name, rest in pairs if rest.split()}


def disks(text):
    """[(mount point, device)] for real drives, one per device (btrfs mounts one device many times)."""
    found = {}
    for line in text.splitlines():
        parts = line.split()
        if len(parts) > 1 and parts[0].startswith("/dev/") and not parts[0].startswith("/dev/loop"):
            device, mount = parts[0], parts[1].replace("\\040", " ")
            if device not in found or len(mount) < len(found[device]):
                found[device] = mount
    return sorted((mount, device) for device, mount in found.items())


def temperature(sensor):
    """Degrees C of the first hwmon with this name."""
    for folder in glob.glob("/sys/class/hwmon/hwmon*"):
        if read(f"{folder}/name") == sensor:
            value = read(f"{folder}/temp1_input")
            return int(value) / 1000 if value else None
    return None


def gpu():
    """(busy percent, VRAM used, VRAM total) from the amdgpu driver."""
    for path in sorted(glob.glob("/sys/class/drm/card*/device/gpu_busy_percent")):
        folder = os.path.dirname(path)
        values = [read(f"{folder}/{n}") for n in ("gpu_busy_percent", "mem_info_vram_used", "mem_info_vram_total")]
        return tuple(int(v) if v else None for v in values)
    return None, None, None


def network():
    """(interface, address, received bytes, sent bytes) of the default route."""
    interface = None
    for line in (read("/proc/net/route") or "").splitlines()[1:]:
        parts = line.split()
        if len(parts) > 1 and parts[1] == "00000000":
            interface = parts[0]
            break
    if not interface:
        return None, None, 0, 0
    try:
        addresses = json.loads(run("ip", "-j", "-4", "addr", "show", interface))
        address = addresses[0]["addr_info"][0]["local"]
    except (ValueError, LookupError):
        address = None
    base = f"/sys/class/net/{interface}/statistics"
    return interface, address, int(read(f"{base}/rx_bytes") or 0), int(read(f"{base}/tx_bytes") or 0)


def gpu_name(line):
    """Short marketing name from an lspci line: the last [bracket] if there is one."""
    names = re.findall(r"\[([^\]]+)\]", line)
    names = [n for n in names if n != "AMD/ATI"]
    return names[-1] if names else line.split(": ", 1)[-1]


def about():
    """[(label, value)] that do not change while the window is open."""
    try:
        system = platform.freedesktop_os_release().get("PRETTY_NAME")
    except OSError:
        system = None
    cpu = next((line.split(":", 1)[1].strip() for line in (read("/proc/cpuinfo") or "").splitlines()
                if line.startswith("model name")), None)
    graphics = [gpu_name(line) for line in run("lspci").splitlines()
                if ("VGA" in line or "3D controller" in line or "Display controller" in line) and ": " in line]
    board = " ".join(filter(None, (read(f"/sys/class/dmi/id/{n}") for n in ("board_vendor", "board_name"))))
    try:
        screens = ", ".join(f"{m['name']} {m['width']}x{m['height']} @ {m['refreshRate']:.0f} Hz"
                            for m in json.loads(run("hyprctl", "monitors", "-j")))
    except (ValueError, LookupError):
        screens = None
    packages = len(run("pacman", "-Qq").splitlines())
    return [("Computer", platform.node()), ("System", system), ("Kernel", platform.release()),
            ("Processor", f"{cpu} ({os.cpu_count()} threads)" if cpu else None),
            ("Graphics", "\n".join(graphics) or None), ("Motherboard", board or None),
            ("Display", screens or None), ("Packages", str(packages) if packages else None),
            ("Shell", os.path.basename(os.environ.get("SHELL", "")) or None)]


def top_processes(count=7):
    """[(name, resident bytes)] largest first."""
    rows = []
    for line in run("ps", "-eo", "rss=,comm=", "--sort=-rss").splitlines()[:count]:
        rss, name = line.split(None, 1)
        rows.append((name, int(rss) * 1024))
    return rows


def disk_usage(mount):
    try:
        return shutil.disk_usage(mount)
    except OSError:
        return None
