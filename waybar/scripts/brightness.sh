#!/usr/bin/env bash
# Waybar module: screen brightness in percent. Works with any backlight (needs brightnessctl).
pct=$(brightnessctl -m -c backlight 2>/dev/null | awk -F, 'NR==1 {gsub("%", "", $4); print $4}')
if [[ -z "$pct" ]]; then
    printf '{"text":""}\n'   # no backlight (desktop PC): hide the module
    exit 0
fi
printf '{"text":"brt %d%%","tooltip":"Brightness: %d%%"}\n' "$pct" "$pct"
