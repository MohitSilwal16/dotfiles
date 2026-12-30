#!/usr/bin/env bash
# Runs on every left-click (non-consuming Hyprland bind).
# Closes the gsimplecal popup only if the click landed outside of it,
# so hovering out of the popup never closes it.

pgrep -x gsimplecal >/dev/null 2>&1 || exit 0

pos=$(hyprctl cursorpos 2>/dev/null) || exit 0

inside=$(hyprctl clients -j 2>/dev/null | python3 -c '
import json, sys

cx, cy = (int(v) for v in sys.argv[1].split(","))

for c in json.load(sys.stdin):
    if c.get("class") == "gsimplecal":
        x, y = c["at"]
        w, h = c["size"]
        print("yes" if x <= cx < x + w and y <= cy < y + h else "no")
        break
else:
    print("yes")  # window vanished mid-check, leave it alone
' "$pos")

if [ "$inside" = "no" ]; then
    # Remember when it was dismissed so the clock click that caused this
    # does not immediately re-open it.
    date +%s%3N > "${XDG_RUNTIME_DIR:-/tmp}/waybar-calendar.lastclose" 2>/dev/null
    pkill -TERM -x gsimplecal
fi
