#!/usr/bin/env bash
# Clipboard — SUPER+V opens, SUPER+V again closes.
# ⏎ copy · alt+d delete · "Clear history" row wipes
set -u

THEME="$HOME/.config/rofi/clipboard.rasi"
GEN="$HOME/.config/rofi/clipboard.sh"
PIDFILE="/tmp/rofi-clipboard.pid"
CACHE_DIR="/tmp/rofi-clipboard-thumbs"
TAB=$'\t'

close_ui() { rm -f "$PIDFILE"; }

# ---- toggle off -----------------------------------------------------------
if pgrep -x rofi >/dev/null 2>&1; then
    if [ -f "$PIDFILE" ]; then
        pid="$(cat "$PIDFILE" 2>/dev/null || true)"
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            kill "$pid" 2>/dev/null || true
        else
            pkill -x rofi 2>/dev/null || true
        fi
        close_ui
    else
        pkill -x rofi 2>/dev/null || true
    fi
    exit 0
fi

if [ -f "$PIDFILE" ]; then
    pid="$(cat "$PIDFILE" 2>/dev/null || true)"
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
        kill "$pid" 2>/dev/null || true
        close_ui
        exit 0
    fi
    close_ui
fi

trap close_ui EXIT
chmod +x "$GEN" 2>/dev/null || true

# ---- list ----------------------------------------------------------------
list_file="$(mktemp)"
out_file="$(mktemp)"
bash "$GEN" > "$list_file"

cat "$list_file" | rofi -dmenu -i \
    -theme "$THEME" \
    -show-icons -markup-rows \
    -no-fixed-num-lines \
    -display-columns 2 -display-column-separator "$TAB" \
    -mesg "⏎ copy   ·   alt+d delete" \
    -kb-custom-1 "Alt+d" \
    > "$out_file" &
rofi_pid=$!
echo "$rofi_pid" > "$PIDFILE"
wait "$rofi_pid"
rofi_exit=$?

chosen="$(cat "$out_file" 2>/dev/null || true)"
rm -f "$out_file" "$list_file"
close_ui
trap - EXIT

# id is the first tab-separated field of the selected row
sel_id="${chosen%%$TAB*}"
[ "$sel_id" = "$chosen" ] && sel_id=""

clear_history() {
    cliphist wipe 2>/dev/null || true
    rm -f "$CACHE_DIR"/thumb-*.png 2>/dev/null
}

# ---- clear history: the row itself ---------------------------------------
if [ "$sel_id" = "__CLEAR_ALL__" ]; then
    clear_history
    exit 0
fi

# ---- cancel --------------------------------------------------------------
[ "$rofi_exit" -eq 1 ] && exit 0
[ -z "$sel_id" ] && exit 0

# ---- delete one, then reopen --------------------------------------------
if [ "$rofi_exit" -eq 10 ]; then
    if [ "$sel_id" != "empty" ]; then
        printf '%s' "$sel_id" | cliphist delete 2>/dev/null || true
        rm -f "$CACHE_DIR/thumb-${sel_id}.png" 2>/dev/null
    fi
    sleep 0.1
    exec bash "$0"
fi

# ---- copy ---------------------------------------------------------------
[ "$sel_id" = "empty" ] && exit 0

tmp="$(mktemp)"
if cliphist decode "$sel_id" > "$tmp" 2>/dev/null; then
    mime="$(file -b --mime-type "$tmp" 2>/dev/null || echo text/plain)"
    if [[ "$mime" == image/* ]]; then
        wl-copy --type "$mime" < "$tmp" 2>/dev/null || wl-copy < "$tmp" 2>/dev/null || true
    else
        wl-copy < "$tmp" 2>/dev/null || true
    fi
else
    cliphist decode "$sel_id" 2>/dev/null | wl-copy 2>/dev/null || true
fi
rm -f "$tmp"
