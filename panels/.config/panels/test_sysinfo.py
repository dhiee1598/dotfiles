"""Self-check: python3 test_sysinfo.py"""
import sysinfo as s

assert s.size(512) == "512 B" and s.size(1536 * 1024 * 1024) == "1.5 GiB"
assert s.duration(90061) == "1d 1h 1m" and s.duration(59) == "0h 0m"
before = s.cpu_times("cpu  100 0 100 700 100 0 0 0 0 0\ncpu0 1")
after = s.cpu_times("cpu  150 0 150 750 150 0 0 0 0 0")
assert s.cpu_percent(before, after) == 50 and s.cpu_percent(after, after) == 0
assert s.meminfo("MemTotal: 2 kB\nHugePages_Total: 0\n") == {"MemTotal": 2048, "HugePages_Total": 0}
assert s.disks("/dev/sda2 /home btrfs rw\n/dev/sda2 / btrfs rw\ntmpfs /tmp tmpfs rw\n/dev/loop0 /x squashfs ro\n") == [("/", "/dev/sda2")]
assert s.gpu_name("0a:00.0 VGA: AMD, Inc. [AMD/ATI] Cezanne [Radeon Vega Series] (rev c8)") == "Radeon Vega Series"
assert s.gpu_name("00:02.0 VGA: Plain Card") == "Plain Card"
assert s.read("/no/such/file") is None
print("ok")
