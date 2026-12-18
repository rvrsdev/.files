#!/usr/bin/env bash
# Waybar module: Syncthing status. Click opens the web UI in the browser.
# Hidden when syncthing is not running.

if pgrep -x syncthing >/dev/null 2>&1; then
    printf '{"text":"SYNC [ON]","tooltip":"Syncthing running. Click to open the web UI","class":"on"}\n'
else
    printf '{"text":""}\n'
fi
