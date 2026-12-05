"""Self-check: every popup builds. Needs a running desktop session (GTK display)."""
import sys

sys.dont_write_bytecode = True

import panel

panel.media_panel()
panel.calendar_panel()
panel.network_panel()
print("ok")
