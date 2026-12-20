#!/usr/bin/env bash
# Waybar module: start/stop a screen recording with wf-recorder.
# Recordings are saved in ~/Videos/Recordings.

RECORDINGS_DIR="$HOME/Videos/Recordings"
mkdir -p "$RECORDINGS_DIR"

status() {
    if pgrep -x wf-recorder &>/dev/null; then
        printf '{"text":"●rec","tooltip":"Recording — click to stop","class":"recording"}\n'
    else
        printf '{"text":"rec","tooltip":"Click to start recording","class":"stopped"}\n'
    fi
}

case "$1" in
    toggle)
        if pgrep -x wf-recorder &>/dev/null; then
            pkill -INT wf-recorder
            sleep 0.5
        else
            OUTPUT="$RECORDINGS_DIR/$(date +%Y%m%d_%H%M%S).mp4"
            wf-recorder -f "$OUTPUT" &
        fi
        # Signal waybar to refresh this module
        pkill -RTMIN+9 waybar
        ;;
    *)
        status
        ;;
esac
