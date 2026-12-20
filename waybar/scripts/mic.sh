#!/usr/bin/env bash
# Waybar module: microphone state and volume.
# Click: mute/unmute. Scroll: volume. Right click: input settings (set in config.jsonc).

muted=$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null | grep -c '\[MUTED\]')

if [[ "$muted" -gt 0 ]]; then
    printf '{"text":"mic off","tooltip":"Microphone muted. Click: unmute | Scroll: volume | Right click: settings","class":"muted"}\n'
else
    vol=$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null | awk '{printf "%d", $2*100}')
    vol=${vol:-0}   # wpctl gave nothing (e.g. PipeWire restarting), do not print an empty volume
    printf '{"text":"mic %d%%","tooltip":"Microphone active. Click: mute | Scroll: volume | Right click: settings","class":"active"}\n' "$vol"
fi
