#!/usr/bin/env bash
# Tokyo Night power menu — vertical icon+label list, toggle-aware.
# Launch via SUPER+M (hyprland) or the waybar Power icon.
# Pressing the key again (or clicking the icon) closes the open menu.

THEME="$HOME/.config/rofi/powermenu.rasi"
PIDFILE="/tmp/powermenu.pid"

# --- Toggle: if a menu is already open, close it and exit. ---
# We mark our rofi with a unique window class so we can target it precisely.
if pgrep -x rofi >/dev/null 2>&1; then
  pkill -x rofi 2>/dev/null
  rm -f "$PIDFILE"
  exit 0
fi

cleanup() { rm -f "$PIDFILE" "$OUT"; }
trap cleanup EXIT

# Icon + label rows (glyphs from JetBrains Mono Nerd Font)
lock="󰌾  Lock"
sleep="󰒲  Sleep"
logout="󰍃  Logout"
reboot="  Reboot"
shutdown="  Shutdown"

options="$lock\n$sleep\n$logout\n$reboot\n$shutdown"

uptime_str="$(uptime -p 2>/dev/null | sed 's/^up //')"
header="󰔟  Uptime: ${uptime_str:-unknown}"

OUT="$(mktemp)"
echo -e "$options" | rofi -dmenu -i -p "$header" -theme "$THEME" > "$OUT" &
echo $! > "$PIDFILE"
wait
chosen="$(cat "$OUT")"

confirm_action() {
  local ans
  ans="$(echo -e "Yes\nNo" | rofi -dmenu -i -p "Are you sure?" -theme "$THEME")"
  [ "$ans" = "Yes" ]
}

case "$chosen" in
  "$lock")     hyprlock ;;
  "$sleep")    systemctl suspend ;;
  "$logout")   confirm_action && hyprctl dispatch 'hl.dsp.exit()' ;;
  "$reboot")   confirm_action && systemctl reboot ;;
  "$shutdown") confirm_action && systemctl poweroff ;;
esac
