#!/usr/bin/env bash
# Clipboard list generator for rofi:
#   rofi -dmenu -show-icons -markup-rows -display-columns 2 -display-column-separator $'\t'
#
# Each row is  <id>\t<display>  so the id never has to be shown, yet rofi
# still hands it back with the selection. Text rows carry a transparent
# spacer icon so every row shares the same height and icon gutter; image
# rows put the real thumbnail in that slot.
set -u
export LC_ALL=C.UTF-8

CACHE_DIR="/tmp/rofi-clipboard-thumbs"
SPACER="$CACHE_DIR/spacer.png"
MAX_CHARS=62

mkdir -p "$CACHE_DIR"

# 32x32 fully transparent PNG — keeps the icon column aligned on text rows.
if [ ! -s "$SPACER" ]; then
    ffmpeg -v error -y -f lavfi -i "color=c=black:s=32x32:d=1" -frames:v 1 \
        -vf "colorchannelmixer=aa=0" -pix_fmt rgba "$SPACER" 2>/dev/null || true
    [ -s "$SPACER" ] || SPACER=""
fi

esc() {
    printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
}

# single line, collapsed whitespace, ellipsised
flatten() {
    local s
    s="$(printf '%s' "$1" | tr '\n\r\t' '   ' | sed -e 's/  */ /g' -e 's/^ //' -e 's/ $//')"
    if [ "${#s}" -gt "$MAX_CHARS" ]; then
        printf '%s…' "${s:0:$MAX_CHARS}"
    else
        printf '%s' "$s"
    fi
}

is_binary() { [[ "$1" == *"[[ binary data"* ]]; }

# drop thumbnails for entries that no longer exist
live_ids="$(mktemp)"
cliphist list 2>/dev/null | cut -f1 | sort -u > "$live_ids"
for f in "$CACHE_DIR"/thumb-*.png; do
    [ -e "$f" ] || continue
    fid="$(basename "$f" | sed 's/thumb-\(.*\)\.png/\1/')"
    grep -qx "$fid" "$live_ids" 2>/dev/null || rm -f "$f"
done
rm -f "$live_ids"

count="$(cliphist list 2>/dev/null | wc -l | tr -d ' ')"

if [ "${count:-0}" -eq 0 ]; then
    printf 'empty\tNothing copied yet\0icon\x1f%s\n' "$SPACER"
    exit 0
fi

while IFS=$'\t' read -r id preview; do
    [ -z "$id" ] && continue

    if is_binary "$preview"; then
        thumb="$CACHE_DIR/thumb-${id}.png"
        if [ ! -s "$thumb" ]; then
            raw="$(mktemp)"
            if cliphist decode "$id" 2>/dev/null > "$raw" && [ -s "$raw" ]; then
                ffmpeg -v error -y -i "$raw" -frames:v 1 \
                    -vf "scale=64:64:force_original_aspect_ratio=increase,crop=64:64" \
                    "$thumb" 2>/dev/null || rm -f "$thumb"
            fi
            rm -f "$raw"
        fi
        [ -s "$thumb" ] || thumb="$SPACER"
        printf '%s\tImage\0icon\x1f%s\n' "$id" "$thumb"
        continue
    fi

    text="$(flatten "$preview")"
    [ -z "$text" ] && text="Empty" || text="$(esc "$text")"
    printf '%s\t%s\0icon\x1f%s\n' "$id" "$text" "$SPACER"
done < <(cliphist list 2>/dev/null)

# A quiet blank row separates the destructive action from the entries.
printf ' \n'

# Quiet destructive action, last row.
printf '__CLEAR_ALL__\t<span foreground="#565F89">Clear history</span>\0icon\x1f%s\n' "$SPACER"
