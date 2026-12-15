#!/usr/bin/env fish
# Re-applies the XWayland primary screen whenever a monitor is plugged in
test -n "$XDG_RUNTIME_DIR"; or exit 0
set sock $XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock
socat -u UNIX-CONNECT:$sock - | while read -l line
    string match -q 'monitoradded*' -- $line; or continue
    sleep 2
    ~/.config/hypr/scripts/xwayland-primary.fish
end
