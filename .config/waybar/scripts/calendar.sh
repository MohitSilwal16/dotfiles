#!/usr/bin/env bash
# Toggle the popup calendar from the Waybar clock / SUPER + C.
# First click opens it, clicking again closes it.

if ! command -v gsimplecal >/dev/null 2>&1; then
    notify-send "Calendar" $'gsimplecal is not installed.\nRun: sudo pacman -S gsimplecal' 2>/dev/null
    exit 0
fi

# If a click just dismissed the popup, do not re-open it from that same click.
stamp="${XDG_RUNTIME_DIR:-/tmp}/waybar-calendar.lastclose"
if [ -f "$stamp" ]; then
    last=$(cat "$stamp" 2>/dev/null || echo 0)
    now=$(date +%s%3N)
    if [ $((now - last)) -lt 600 ]; then
        exit 0
    fi
fi

if pgrep -x gsimplecal >/dev/null 2>&1; then
    pkill -TERM -x gsimplecal
else
    exec gsimplecal
fi
