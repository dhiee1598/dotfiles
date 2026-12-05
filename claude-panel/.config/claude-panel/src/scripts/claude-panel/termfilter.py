#!/usr/bin/env python3
"""termfilter.py PIDFILE COMMAND...: runs COMMAND in its own pty and drops escape codes the panel's terminal
(qmltermwidget) cannot parse. It prints their last letter instead: Claude's keyboard query ESC[?u showed as "u".
"""
import fcntl
import os
import pty
import re
import select
import signal
import sys
import termios
import tty

# kitty keyboard protocol (query, push, pop, set) and the XTVERSION query ESC[>q
UNSUPPORTED = re.compile(rb"\x1b\[(?:[?<>=][0-9;:]*u|>[0-9]*q)")
PARTIAL = re.compile(rb"\x1b(?:\[(?:[?<>=][0-9;:]*)?)?\Z")   # a code cut in half at the end of a read


def clean(data):
    """(bytes safe to show now, bytes to keep for the next read)"""
    data = UNSUPPORTED.sub(b"", data)
    cut = PARTIAL.search(data)
    return (data[:cut.start()], data[cut.start():]) if cut else (data, b"")


def write_all(fd, data):
    while data:
        data = data[os.write(fd, data):]


def main(pidfile, command):
    pid, master = pty.fork()
    if pid == 0:
        with open(pidfile, "w") as f:   # the panel stops the session by this PID
            f.write(str(os.getpid()))
        try:
            os.execvp(command[0], command)
        except OSError as error:        # say what failed instead of a traceback
            print(f"Cannot start {command[0]}: {error.strerror}. PATH is {os.environ.get('PATH')}", flush=True)
            os._exit(127)

    def resize(*_):
        try:
            fcntl.ioctl(master, termios.TIOCSWINSZ, fcntl.ioctl(0, termios.TIOCGWINSZ, bytes(8)))
        except OSError:
            pass

    signal.signal(signal.SIGWINCH, resize)
    resize()
    saved = termios.tcgetattr(0) if os.isatty(0) else None
    if saved:
        tty.setraw(0)
    held, inputs = b"", [0, master]
    try:
        while True:
            ready = select.select(inputs, [], [], 0.05 if held else None)[0]
            if not ready:                       # nothing followed: it was not a cut code after all
                write_all(1, held)
                held = b""
            if 0 in ready:
                data = os.read(0, 65536)
                if data:
                    write_all(master, data)
                else:
                    inputs.remove(0)
            if master in ready:
                try:
                    data = os.read(master, 65536)
                except OSError:
                    data = b""
                if not data:
                    break
                out, held = clean(held + data)
                write_all(1, out)
        write_all(1, held)
    finally:
        if saved:
            termios.tcsetattr(0, termios.TCSAFLUSH, saved)
    return os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1])


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2:]))
