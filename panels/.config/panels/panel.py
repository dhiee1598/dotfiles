#!/usr/bin/env python3
"""Waybar popups and windows: `panel.py media|calendar|system|network`. Esc closes."""
import datetime
import hashlib
import os
import subprocess
import sys
import threading
import time
import urllib.request

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gdk, GLib, Gtk, GtkLayerShell, Pango

import net
import status
import sysinfo

sys.path.append(os.path.expanduser("~/.config/hypr"))
from kanji_date import kanji

HERE = os.path.dirname(os.path.realpath(__file__))
CACHE_DIR = os.path.dirname(status.CACHE)
PLAYER = ["playerctl", "-p", "spotify,%any"]


def label(text="", css=None, xalign=0.0):
    widget = Gtk.Label(label=text, xalign=xalign)
    widget.set_ellipsize(Pango.EllipsizeMode.END)
    widget.set_max_width_chars(34)
    if css:
        widget.get_style_context().add_class(css)
    return widget


def box(spacing=8, horizontal=False, css=None):
    orientation = Gtk.Orientation.HORIZONTAL if horizontal else Gtk.Orientation.VERTICAL
    widget = Gtk.Box(orientation=orientation, spacing=spacing)
    if css:
        widget.get_style_context().add_class(css)
    return widget


def button(text, on_click, name=None, css=None):
    widget = Gtk.Button(label=text)
    widget.connect("clicked", lambda _: on_click())
    if name:
        widget.set_tooltip_text(name)
        widget.get_accessible().set_name(name)
    if css:
        widget.get_style_context().add_class(css)
    return widget


def meter(parent, title):
    card = box(4)
    head, value, note = box(8, True), label(xalign=1), label(css="muted")
    head.pack_start(label(title), True, True, 0)
    head.pack_end(value, False, False, 0)
    bar = Gtk.ProgressBar()
    for child in (head, bar, note):
        card.add(child)
    parent.add(card)

    def update(percent, text):
        value.set_text(status.pct(percent))
        bar.set_fraction(min((percent or 0) / 100, 1))
        note.set_text(text)

    return update


def playerctl(*args):
    try:
        result = subprocess.run(PLAYER + list(args), capture_output=True, text=True, timeout=2)
    except (OSError, subprocess.TimeoutExpired):
        return ""
    return result.stdout.rstrip("\n") if result.returncode == 0 else ""


def fetch_art(url, done):
    """Download or read cover art into the cache, then call done(path) on the GTK thread."""
    if not url.startswith(("https://", "http://", "file://")):
        return
    path = os.path.join(CACHE_DIR, "art-" + hashlib.sha256(url.encode()).hexdigest()[:16])

    def work():
        try:
            if not os.path.exists(path):
                with urllib.request.urlopen(url, timeout=5) as response:
                    data = response.read(5_000_000)
                os.makedirs(CACHE_DIR, mode=0o700, exist_ok=True)
                with open(path, "wb") as f:
                    f.write(data)
            GLib.idle_add(done, path)
        except (OSError, ValueError):
            pass

    threading.Thread(target=work, daemon=True).start()


def media_panel():
    root = box(18, True)
    art = box(css="art")
    art.set_size_request(150, 150)
    art.set_valign(Gtk.Align.CENTER)
    art_css = Gtk.CssProvider()
    art.get_style_context().add_provider(art_css, Gtk.STYLE_PROVIDER_PRIORITY_USER)
    root.add(art)

    side = box(8)
    side.set_size_request(380, -1)

    def open_spotify():
        subprocess.Popen([os.path.join(HERE, "spotify.sh")], start_new_session=True)
        Gtk.main_quit()     # the popup would cover the window

    player = button("", open_spotify, "Show or hide Spotify", "link")
    player.set_halign(Gtk.Align.START)
    title, artist = label(css="title"), label(css="muted")
    for child in (player, title, artist):
        side.add(child)

    def slider(on_change, name):
        scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 1, 0.01)
        scale.set_draw_value(False)
        scale.get_accessible().set_name(name)
        # change-value fires only for user input, not for set_value.
        scale.connect("change-value", lambda s, _, v: on_change(max(0, min(v, s.get_adjustment().get_upper()))))
        return scale

    seek = slider(lambda v: playerctl("position", f"{v:.1f}") and False, "Seek")
    times = box(8, True)
    elapsed, total = label(css="muted"), label(css="muted", xalign=1)
    times.pack_start(elapsed, False, False, 0)
    times.pack_end(total, False, False, 0)
    side.add(seek)
    side.add(times)

    def act(*args):
        playerctl(*args)
        GLib.timeout_add(150, lambda: refresh() and False)

    def toggle_shuffle():
        act("shuffle", "Toggle")

    def cycle_loop():
        order = {"None": "Playlist", "Playlist": "Track", "Track": "None"}
        act("loop", order.get(playerctl("loop"), "None"))

    controls = box(8, True)
    controls.set_halign(Gtk.Align.CENTER)
    shuffle = button("󰒟", toggle_shuffle, "Shuffle")
    previous = button("󰒮", lambda: act("previous"), "Previous")
    play = button("󰐊", lambda: act("play-pause"), "Play or pause", "primary")
    forward = button("󰒭", lambda: act("next"), "Next")
    repeat = button("󰑖", cycle_loop, "Repeat")
    for child in (shuffle, previous, play, forward, repeat):
        controls.add(child)
    side.add(controls)

    volume_row = box(8, True)
    volume = slider(lambda v: playerctl("volume", f"{v:.2f}") and False, "Volume")
    volume_row.add(label("󰕾"))
    volume_row.pack_start(volume, True, True, 0)
    side.add(volume_row)
    root.add(side)

    mascot = os.path.join(HERE, "mascot.gif")
    if os.path.exists(mascot):
        # shortcut: shown at the file's own size; scale it here if large GIFs get used.
        root.add(Gtk.Image.new_from_file(mascot))

    shown = {"art": None}

    def clock(seconds):
        return f"{int(seconds) // 60}:{int(seconds) % 60:02d}"

    def number(text):
        try:
            return float(text)
        except ValueError:
            return 0.0

    def set_art(path):
        art_css.load_from_data(f'.art {{ background-image: url("{path}"); }}'.encode())

    def refresh():
        fields = playerctl("metadata", "--format", "\x1f".join(
            "{{%s}}" % key for key in
            ("playerName", "status", "title", "artist", "mpris:length", "position", "mpris:artUrl", "volume")
        )).split("\x1f")
        playing = len(fields) == 8
        if not playing:
            fields = ["", "", "Nothing is playing", "Start Spotify or a video", "", "", "", ""]
        name, state, song, by, length, position, url, level = fields
        # browsers have no window to open from here; with nothing playing the button starts Spotify
        player.set_label(f"{name.capitalize()}  \uf08e" if name == "spotify" else name.capitalize() or "Open Spotify  \uf08e")
        player.set_sensitive(name in ("", "spotify"))
        title.set_text(song)
        artist.set_text(by)
        length, position = number(length) / 1e6, number(position) / 1e6
        seek.set_range(0, max(length, 1))
        seek.set_value(position)
        seek.set_sensitive(length > 0)
        elapsed.set_text(clock(position))
        total.set_text(clock(length))
        play.set_label("󰏤" if state == "Playing" else "󰐊")
        for child in (previous, play, forward):
            child.set_sensitive(playing)
        # Browsers often lack shuffle, repeat or volume; disable what the player cannot do.
        for widget, value in ((shuffle, playerctl("shuffle")), (repeat, playerctl("loop"))):
            widget.set_sensitive(bool(value))
            context = widget.get_style_context()
            (context.add_class if value not in ("", "Off", "None") else context.remove_class)("on")
        volume.set_sensitive(bool(level))
        volume.set_value(number(level))
        if url != shown["art"]:
            shown["art"] = url
            art_css.load_from_data(b".art { background-image: none; }")
            fetch_art(url, set_art)
        return True

    refresh()
    GLib.timeout_add_seconds(1, refresh)
    GLib.idle_add(play.grab_focus)     # keyboard starts on play, not on the Spotify link above
    return root


def network_panel():
    root = box(10)
    root.set_size_request(380, -1)

    header = box(8, True)
    header.pack_start(label("Network", "title"), True, True, 0)
    wifi_label, switch = label("Wi-Fi", "muted"), Gtk.Switch(valign=Gtk.Align.CENTER)
    switch.get_accessible().set_name("Wi-Fi")
    header.pack_end(switch, False, False, 0)
    header.pack_end(wifi_label, False, False, 0)
    root.add(header)

    card = box(4, css="card")
    link, address, traffic = label(), label(css="muted"), label(css="muted")
    for child in (link, address, traffic):
        card.add(child)
    root.add(card)

    rows = box(4)
    scroll = Gtk.ScrolledWindow()
    scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
    scroll.add(rows)
    root.add(scroll)

    ask = box(6)
    question = label(css="muted")
    entry = Gtk.Entry(visibility=False, input_purpose=Gtk.InputPurpose.PASSWORD)
    entry.get_accessible().set_name("Wi-Fi password")
    answers = box(8, True)
    ask.add(question)
    ask.add(entry)
    ask.add(answers)
    root.add(ask)

    message = label(css="muted")
    message.set_line_wrap(True)
    message.set_ellipsize(Pango.EllipsizeMode.NONE)
    message.connect("notify::label", lambda *_: message.set_visible(bool(message.get_text())))   # no empty line
    root.add(message)

    footer = box(8, True)
    root.add(footer)

    state = {"shown": None, "busy": False, "reading": False, "target": None, "switching": False,
             "net": sysinfo.network(), "time": time.monotonic()}

    def background(work, done):
        threading.Thread(target=lambda: GLib.idle_add(done, work()), daemon=True).start()

    def act(text, work):
        if state["busy"]:
            return
        state["busy"] = True
        message.set_text(text)
        rows.set_sensitive(False)

        def done(result):
            state["busy"], state["shown"] = False, None
            rows.set_sensitive(True)
            message.set_text("" if result[0] else result[1])
            refresh()

        background(work, done)

    def advanced():
        subprocess.Popen(["nm-connection-editor"], start_new_session=True)
        Gtk.main_quit()

    def shrink():
        root.get_toplevel().resize(1, 1)     # a layer window grows by itself but does not shrink

    def hide_question():
        state["target"] = None
        entry.set_text("")
        ask.hide()
        shrink()

    def submit():
        name, password = state["target"], entry.get_text()
        if name and password:
            hide_question()
            act(f"Connecting to {name}\u2026", lambda: net.connect(name, password))

    def ask_password(name):
        state["target"] = name
        question.set_text(f"Password for {name}")
        ask.show()
        entry.grab_focus()

    def pick(point):
        name = point["name"]
        hide_question()
        if "802.1X" in point["security"]:
            advanced()
        elif point["security"] in ("", "--"):
            act(f"Connecting to {name}\u2026", lambda: net.connect(name))
        else:
            def done(known):
                if not known:
                    ask_password(name)
                    return
                # a saved network connects at once; ask only if that fails
                def attempt():
                    result = net.connect(name)
                    if not result[0]:
                        GLib.idle_add(ask_password, name)
                    return result
                act(f"Connecting to {name}\u2026", attempt)
            background(lambda: name in net.saved(), done)

    entry.connect("activate", lambda _: submit())
    answers.pack_end(button("Connect", submit, css="primary"), False, False, 0)
    answers.pack_end(button("Cancel", hide_question), False, False, 0)

    rescan = button("Rescan", lambda: act("Looking for networks\u2026",
                                          lambda: net.nmcli("device", "wifi", "rescan")), css="row")
    footer.pack_start(rescan, False, False, 0)
    footer.pack_end(button("Advanced", advanced, css="row"), False, False, 0)

    def toggled(widget, _):
        if not state["switching"]:
            on = "on" if widget.get_active() else "off"
            act(f"Turning Wi-Fi {on}\u2026", lambda: net.nmcli("radio", "wifi", on))

    switch.connect("notify::active", toggled)

    def fill(data):
        for child in rows.get_children():
            child.destroy()
        if not data["wifi"]:
            rows.add(label("No Wi-Fi adapter on this computer", "muted"))
        elif not data["enabled"]:
            rows.add(label("Wi-Fi is off", "muted"))
        elif not data["points"]:
            rows.add(label("No networks found yet", "muted"))
        for point in data["points"]:
            row = box(8, True)
            bars = "\u2582\u2584\u2586\u2588"[:1 + min(point["signal"] // 25, 3)]
            row.pack_start(label(point["name"], "accent" if point["used"] else None), True, True, 0)
            action = label("Connected", "muted") if point["used"] else button(
                "Connect", lambda p=point: pick(p), f"Connect to {point['name']}", "row")
            row.pack_end(action, False, False, 0)
            row.pack_end(label("\uf023" if point["security"] not in ("", "--") else "", "muted"), False, False, 0)
            row.pack_end(label(bars, "accent"), False, False, 0)
            rows.add(row)
        if data["wifi"]:
            for device in data["devices"]:
                if device["type"] == "wifi" and device["state"] == "connected":
                    rows.add(button("Disconnect Wi-Fi", lambda d=device["device"]: act(
                        "Disconnecting\u2026", lambda: net.nmcli("device", "disconnect", d)), css="row"))
        rows.show_all()
        # as tall as the list, scrolling past 300 px
        scroll.set_min_content_height(min(rows.get_preferred_height()[1], 300))
        shrink()

    def show(data):
        state["reading"] = False
        for widget in (switch, wifi_label, rescan):
            widget.set_visible(data["wifi"])
        state["switching"] = True
        switch.set_active(data["enabled"])
        state["switching"] = False
        active = [d for d in data["devices"] if d["state"] == "connected"]
        kinds = {"ethernet": "Wired", "wifi": "Wi-Fi"}
        link.set_text("\n".join(f"\u25cf {kinds[d['type']]}  {d['connection']}" for d in active) or "Not connected")
        if data != state["shown"] and not state["busy"]:
            state["shown"] = data
            fill(data)

    def refresh():
        interface, ip, received, sent = sysinfo.network()
        now, before = time.monotonic(), state["net"]
        seconds = max(now - state["time"], 0.1)
        address.set_text(f"{interface}   {ip or 'no address'}" if interface else "")
        if interface and interface == before[0]:
            traffic.set_text(f"Down {sysinfo.size(max(received - before[2], 0) / seconds)}/s    "
                             f"Up {sysinfo.size(max(sent - before[3], 0) / seconds)}/s")
        if seconds >= 1:
            state["net"], state["time"] = (interface, ip, received, sent), now
        if not state["reading"]:
            state["reading"] = True
            background(net.snapshot, show)
        return True

    def first_show():
        ask.hide()
        message.hide()
        refresh()

    GLib.idle_add(first_show)       # after show_all(), which would reveal the password box
    GLib.timeout_add_seconds(3, refresh)
    return root


def calendar_panel():
    root = box(10)
    root.set_size_request(340, -1)
    clock, day, japanese = label(css="clock", xalign=0.5), label(xalign=0.5), label(css="accent", xalign=0.5)
    for child in (clock, day, japanese):
        root.add(child)
    calendar = Gtk.Calendar()
    calendar.get_accessible().set_name("Calendar")
    root.add(calendar)

    def go_today():
        today = datetime.date.today()
        calendar.select_month(today.month - 1, today.year)  # GTK months start at 0
        calendar.select_day(today.day)

    root.add(button("Today", go_today, css="primary"))
    shown = {"date": None}

    def refresh():
        now = datetime.datetime.now()
        clock.set_text(now.strftime("%I:%M:%S %p"))
        if shown["date"] != now.date():
            shown["date"] = now.date()
            day.set_text(now.strftime("%A, %B %d, %Y"))
            japanese.set_text(kanji(now.date()))
            go_today()
        return True

    refresh()
    GLib.timeout_add_seconds(1, refresh)
    return root


def card(parent, title):
    content = box(10, css="card")
    content.add(label(title, "title"))
    parent.add(content)
    return content


def system_window():
    columns = box(14, True)
    columns.set_homogeneous(True)
    left, right = box(14), box(14)
    columns.pack_start(left, True, True, 0)
    columns.pack_start(right, True, True, 0)

    def value_label(css=None):
        item = label(css=css)
        item.set_ellipsize(Pango.EllipsizeMode.NONE)
        item.set_line_wrap(True)
        item.set_line_wrap_mode(Pango.WrapMode.WORD_CHAR)
        item.set_max_width_chars(30)
        return item

    details = card(left, "This PC")
    grid = Gtk.Grid(column_spacing=14, row_spacing=6)
    rows = sysinfo.about() + [("Uptime", "")]
    for index, (name, value) in enumerate(rows):
        key, item = label(name, "muted"), value_label()
        key.set_valign(Gtk.Align.START)
        item.set_text(value or "no data")
        grid.attach(key, 0, index, 1, 1)
        grid.attach(item, 1, index, 1, 1)
    uptime = item
    details.add(grid)

    storage = card(left, "Storage")
    drives = [(mount, meter(storage, f"{mount}  ({device})")) for mount, device in
              sysinfo.disks(sysinfo.read("/proc/mounts") or "")]

    load = card(right, "Now")
    processor = meter(load, "Processor")
    memory = meter(load, "Memory")
    swap = meter(load, "Swap")
    graphics = meter(load, "Graphics")
    video = meter(load, "Video memory")

    net = card(right, "Network")
    link, traffic = value_label(), value_label("muted")
    net.add(link)
    net.add(traffic)

    busiest = card(right, "Using the most memory")
    process_rows = []
    for _ in range(7):
        row = box(8, True)
        name, used = label(), label(css="muted", xalign=1)
        row.pack_start(name, True, True, 0)
        row.pack_end(used, False, False, 0)
        busiest.add(row)
        process_rows.append((name, used))

    last = {"cpu": sysinfo.cpu_times(sysinfo.read("/proc/stat")), "net": sysinfo.network(), "time": time.monotonic()}

    def degrees(value):
        return "" if value is None else f"{value:.0f} \u00b0C"

    def share(update, used, total, extra=""):
        if used is None or not total:
            update(None, extra)
        else:
            update(100 * used / total, f"{sysinfo.size(used)} of {sysinfo.size(total)}")

    def refresh():
        times = sysinfo.cpu_times(sysinfo.read("/proc/stat"))
        processor(sysinfo.cpu_percent(last["cpu"], times), degrees(sysinfo.temperature("k10temp")))
        info = sysinfo.meminfo(sysinfo.read("/proc/meminfo") or "")
        share(memory, info.get("MemTotal", 0) - info.get("MemAvailable", 0), info.get("MemTotal"))
        share(swap, info.get("SwapTotal", 0) - info.get("SwapFree", 0), info.get("SwapTotal"), "no swap")
        busy, used, total = sysinfo.gpu()
        graphics(busy, degrees(sysinfo.temperature("amdgpu")))
        share(video, used, total)
        for mount, update in drives:
            usage = sysinfo.disk_usage(mount)
            share(update, usage and usage.used, usage and usage.total)
        interface, address, received, sent = sysinfo.network()
        now = time.monotonic()
        seconds = max(now - last["time"], 0.1)
        if interface:
            link.set_text(f"{interface}   {address or 'no address'}")
            same = interface == last["net"][0]
            down = (received - last["net"][2]) / seconds if same else 0
            up = (sent - last["net"][3]) / seconds if same else 0
            traffic.set_text(f"Down {sysinfo.size(max(down, 0))}/s    Up {sysinfo.size(max(up, 0))}/s")
        else:
            link.set_text("Offline")
            traffic.set_text("")
        processes = sysinfo.top_processes()
        for index, (name, used_label) in enumerate(process_rows):
            process, rss = processes[index] if index < len(processes) else ("", 0)
            name.set_text(process)
            used_label.set_text(sysinfo.size(rss) if process else "")
        uptime.set_text(sysinfo.duration(float((sysinfo.read("/proc/uptime") or "0").split()[0])))
        last.update(cpu=times, net=(interface, address, received, sent), time=now)
        return True

    # Last card of each column stretches so both reach the bottom edge, rows spread evenly.
    for column, last_card in ((left, storage), (right, busiest)):
        column.set_child_packing(last_card, True, True, 0, Gtk.PackType.START)
        for row in last_card.get_children()[1:]:
            last_card.set_child_packing(row, True, False, 0, Gtk.PackType.START)

    refresh()
    GLib.timeout_add_seconds(2, refresh)
    scroll = Gtk.ScrolledWindow()
    scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
    scroll.add(columns)
    return scroll


WINDOWS = {"system": ("This PC", 1040, 718)}


def main(kind):
    # The program name becomes the window class that hyprland.lua matches.
    GLib.set_prgname(f"{kind}-window" if kind in WINDOWS else "panel")
    window = Gtk.Window()
    if kind in WINDOWS:
        title, width, height = WINDOWS[kind]
        window.set_title(title)
        window.set_default_size(width, height)
    else:
        GtkLayerShell.init_for_window(window)
        GtkLayerShell.set_namespace(window, "panel")
        GtkLayerShell.set_layer(window, GtkLayerShell.Layer.TOP)
        edges = [(GtkLayerShell.Edge.TOP, 8)]
        if kind in ("media", "network"):
            edges.append((GtkLayerShell.Edge.RIGHT, 16))  # the calendar stays centered under the clock
        for edge, margin in edges:
            GtkLayerShell.set_anchor(window, edge, True)
            GtkLayerShell.set_margin(window, edge, margin)
        GtkLayerShell.set_keyboard_mode(window, GtkLayerShell.KeyboardMode.ON_DEMAND)

    visual = window.get_screen().get_rgba_visual()
    if visual:
        window.set_visual(visual)
    css = Gtk.CssProvider()
    css.load_from_path(os.path.join(HERE, "style.css"))
    Gtk.StyleContext.add_provider_for_screen(
        Gdk.Screen.get_default(), css, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)

    frame = box(css="panel")
    window.add(frame)
    if kind == "system":
        frame.get_style_context().add_class("app")
        frame.pack_start(system_window(), True, True, 0)
    else:
        popups = {"media": media_panel, "calendar": calendar_panel, "network": network_panel}
        frame.add(popups[kind]())
    window.connect("key-press-event",
                   lambda _, e: Gtk.main_quit() if e.keyval == Gdk.KEY_Escape else False)
    window.connect("destroy", Gtk.main_quit)
    window.show_all()
    Gtk.main()


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in ("media", "calendar", "system", "network"):
        sys.exit("usage: panel.py media|calendar|system|network")
    main(sys.argv[1])
