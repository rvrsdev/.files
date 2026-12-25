#!/usr/bin/env bash
# Waybar module: start/stop a screen recording with wf-recorder.
# Recordings are saved in ~/Videos/Recordings.
#
# usage: recorder.sh          print the status for Waybar (never changes anything)
#        recorder.sh toggle   start/stop the quick recording: the whole screen, no audio
#        recorder.sh menu     pick the mode in rofi: the whole screen or a selected
#                             region, with the microphone or the desktop audio
#
# Left click toggles the quick recording, right click opens the menu (both are
# set in config.jsonc); while recording, either stops it. wf-recorder takes a
# single audio source, so the menu offers the microphone or the desktop audio,
# never both. The desktop audio is the monitor of the default sink.

RECORDINGS_DIR="$HOME/Videos/Recordings"
STATE="$HOME/.local/state/hypr/recorder-output"   # the file being recorded right now
mkdir -p "$RECORDINGS_DIR" "$(dirname "$STATE")"

is_active() {
    pgrep -x wf-recorder &>/dev/null
}

status() {
    if is_active; then
        printf '{"text":"●rec","tooltip":"Recording — click to stop","class":"recording"}\n'
    else
        printf '{"text":"rec","tooltip":"Click to record the screen | Right click: region and audio options","class":"stopped"}\n'
    fi
}

# Starts a recording: $1 = "screen" or "region", $2 = "" (no audio), "mic" or
# "desktop". The region is picked on screen with slurp; the desktop audio comes
# from the monitor of the default sink.
start() {
    local mode="$1" audio="$2" output geom sink label
    local args=()
    if [[ "$mode" == "region" ]]; then
        geom=$(slurp) || { notify-send -t 2500 Recorder "Cancelled"; return 1; }
        args+=(-g "$geom")
    fi
    if [[ "$audio" == "mic" ]]; then
        args+=(--audio)
    elif [[ "$audio" == "desktop" ]]; then
        sink=$(pactl get-default-sink 2>/dev/null)
        if [[ -z "$sink" ]]; then
            notify-send -u critical Recorder "No default audio sink found"
            return 1
        fi
        args+=("--audio=${sink}.monitor")
    fi
    output="$RECORDINGS_DIR/$(date +%Y%m%d_%H%M%S).mp4"
    printf '%s' "$output" > "$STATE"
    wf-recorder "${args[@]}" -f "$output" &
    sleep 0.5
    if ! is_active; then
        rm -f "$STATE"
        notify-send -u critical Recorder "Could not start the recording"
        return 1
    fi
    label="$mode"
    [[ -n "$audio" ]] && label="$label + $audio"
    notify-send -t 2500 Recorder "Recording: $label"
    pkill -RTMIN+9 waybar
}

# Stops the recording and waits for wf-recorder to finalize the file, so the
# notification can point at it.
stop() {
    local output i
    output=$(cat "$STATE" 2>/dev/null)
    pkill -INT wf-recorder
    for i in 1 2 3 4 5 6 7 8 9 10; do
        is_active || break
        sleep 0.5
    done
    rm -f "$STATE"
    if [[ -n "$output" && -f "$output" ]]; then
        notify-send -t 4000 Recorder "Saved: $(basename "$output")"
    fi
    pkill -RTMIN+9 waybar
}

# Rofi menu: pick the recording mode and start it right away.
menu() {
    local chosen
    chosen=$(printf '%s\n' \
        "screen" \
        "screen + mic" \
        "screen + desktop audio" \
        "region" \
        "region + mic" \
        "region + desktop audio" \
        | rofi -dmenu -i -p Recorder -theme ~/.config/rofi/power-menu.rasi) || return 0
    case "$chosen" in
        "screen")                  start screen "" ;;
        "screen + mic")            start screen mic ;;
        "screen + desktop audio")  start screen desktop ;;
        "region")                  start region "" ;;
        "region + mic")            start region mic ;;
        "region + desktop audio")  start region desktop ;;
    esac
}

case "$1" in
    toggle)
        if is_active; then stop; else start screen ""; fi
        ;;
    menu)
        if is_active; then stop; else menu; fi
        ;;
    *)
        status
        ;;
esac
