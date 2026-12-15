#!/usr/bin/env fish
# Screenshots with grim (capture), slurp (area selection) and satty (editor).
#
# usage: screenshot.fish region | screen
#   region  select an area. The image is copied to the clipboard right away and opens
#           in satty so you can draw on it. Nothing is saved unless you press Ctrl+S
#           in satty. Enter copies the edited image and closes the editor.
#   screen  capture the monitor that has the focus, copy it to the clipboard and save
#           it. No editor.
#
# Saved files go to ~/Pictures/Screenshots. satty is configured in ~/.config/satty/config.toml.
# Errors of this script and of the programs it starts are written to
# $XDG_RUNTIME_DIR/screenshot.log (cat it when something does not work).

set dir ~/Pictures/Screenshots
set log (test -n "$XDG_RUNTIME_DIR"; and echo $XDG_RUNTIME_DIR; or echo /tmp)/screenshot.log
mkdir -p $dir

# grim sometimes hangs on newer Hyprland versions, so it gets a time limit and a few retries
function run_grim
    for attempt in 1 2 3
        timeout 3 grim $argv
        and return 0
        test $status -eq 124   # 124 = timed out, try again; any other error stops
        or return 1
    end
    return 1
end

begin
    echo "--- "(date +%T)" screenshot.fish $argv[1]" >&2
    switch "$argv[1]"
        case region
            set area (slurp -d)
            or exit 0   # selection cancelled with Escape
            set tmp (mktemp --suffix=.png)
            if not run_grim -g "$area" $tmp
                rm -f $tmp
                notify-send -u critical Screenshot "grim failed, see $log"
                exit 1
            end
            wl-copy -t image/png < $tmp
            if type -q satty
                # %Y... are filled in by satty when you save
                satty --filename $tmp --output-filename "$dir/screenshot-%Y-%m-%d_%H%M%S.png"
            else
                notify-send -t 2000 Screenshot "Copied to the clipboard"
            end
            rm -f $tmp
        case screen
            set mon (hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')
            set name screenshot-(date +%Y-%m-%d_%H%M%S).png
            if not run_grim -o "$mon" $dir/$name
                notify-send -u critical Screenshot "grim failed, see $log"
                exit 1
            end
            wl-copy -t image/png < $dir/$name
            notify-send -t 2500 Screenshot "Saved and copied: $name"
        case '*'
            echo "usage: screenshot.fish region | screen" >&2
            exit 1
    end
end 2>>$log
