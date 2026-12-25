#!/usr/bin/env fish
# Wallpaper manager: static images through hyprpaper, animated videos through mpvpaper.
#
# usage: wallpaper.fish next | toggle | apply | init
#   next    show the next wallpaper in order (image or video, depending on the mode)
#   toggle  switch between static and animated mode
#   apply   show the saved wallpaper (used at login and after power mode changes)
#   init    write hyprpaper.conf for the saved wallpaper (run before hyprpaper starts)
#
# Put images (jpg, png, webp) and videos (mp4, mkv, webm) in ~/Pictures/Wallpapers.
# The current choice is remembered in ~/.local/state/hypr/.
# Eco mode always uses the static image to save battery.

# test -n instead of set -q: a set-but-empty variable would make paths like /hypr
set state (test -n "$XDG_STATE_HOME"; and echo $XDG_STATE_HOME; or echo $HOME/.local/state)/hypr
set run (test -n "$XDG_RUNTIME_DIR"; and echo $XDG_RUNTIME_DIR; or echo /tmp)/hypr-power
set dir ~/Pictures/Wallpapers
set modefile $state/wallpaper-mode
set imgfile $state/current-wallpaper
set vidfile $state/current-video
mkdir -p $state

set images (find -L $dir -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) 2>/dev/null | sort)
set videos (find -L $dir -maxdepth 1 -type f \( -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.webm' \) 2>/dev/null | sort)

# Saved choices; fall back to the first file in the folder if the saved one is gone
set mode static
test -f $modefile; and set mode (cat $modefile)
test -f $run/eco-active; and set mode static

set img
test -f $imgfile; and set img (cat $imgfile)
if test -z "$img"; or not test -f "$img"
    set img
    test (count $images) -gt 0; and set img $images[1]
end

set vid
test -f $vidfile; and set vid (cat $vidfile)
if test -z "$vid"; or not test -f "$vid"
    set vid
    test (count $videos) -gt 0; and set vid $videos[1]
end

# No video available: stay in static mode
test "$mode" = animated; and test -z "$vid"; and set mode static

# `init` only prepares the hyprpaper config. It fails when there is no image,
# so the autostart line does not start hyprpaper for nothing.
if test "$argv[1]" = init
    test -n "$img"; or exit 1
    printf '%s\n' 'wallpaper {' '    monitor =' "    path = $img" '    fit_mode = cover' '}' 'splash = false' 'ipc = true' > ~/.config/hypr/hyprpaper.conf
    exit 0
end

function pick_next
    # first argument = current file, the rest = candidates; returns the next one in order
    set cur $argv[1]
    set list $argv[2..-1]
    set n (count $list)
    test $n -eq 0; and return 1
    # 0 when the current file is not in the list (deleted?): start over from the first
    set i (contains -i "$cur" $list)
    test -z "$i"; and set i 0
    echo $list[(math "($i % $n) + 1")]
end

switch "$argv[1]"
    case toggle
        if test "$mode" = static
            test -n "$vid"; or begin
                notify-send -t 2500 Wallpaper "No video found in $dir"
                exit 0
            end
            set mode animated
        else
            set mode static
        end
        echo $mode > $modefile
    case next
        if test "$mode" = static
            test (count $images) -gt 0; and set img (pick_next "$img" $images)
            test -n "$img"; and echo $img > $imgfile
        else
            test (count $videos) -gt 0; and set vid (pick_next "$vid" $videos)
            echo $vid > $vidfile
        end
end

if test "$mode" = static; and test -z "$img"
    notify-send -t 3000 Wallpaper "Put images in $dir"
    exit 0
end

set old (pgrep -x mpvpaper)
set oldsocks /tmp/mpvpaper-*.sock

# animated + "next" + player already running: just swap the video, no restart
if test "$mode" = animated; and test "$argv[1]" = next; and test -n "$old"
    for s in $oldsocks
        jq -nc --arg p $vid '{command:["loadfile",$p,"replace"]}' | socat - UNIX-CONNECT:$s
    end
    notify-send -t 1500 Wallpaper "Animated: "(basename $vid)
    exit 0
end

# Set the static image (retry until hyprpaper is up, needed right after login)
if test -n "$img"
    for i in (seq 20)
        hyprctl hyprpaper wallpaper ",$img,cover" >/dev/null 2>&1; and break
        sleep 0.5
    end
end

# Start the new player first (with a control socket), then remove the old one
if test "$mode" = animated
    for m in (hyprctl monitors -j | jq -r '.[].name')
        setsid mpvpaper -o "loop no-audio hwdec=auto panscan=1.0 input-ipc-server=/tmp/mpvpaper-$m-"(date +%s)".sock" $m $vid >/dev/null 2>&1 &
    end
    sleep 1.5
end
test -n "$old"; and kill -9 $old
test -n "$oldsocks"; and rm -f $oldsocks

# Only talk at login if the user changed something
if test -n "$argv[1]"; and test "$argv[1]" != apply
    if test "$mode" = animated
        notify-send -t 1500 Wallpaper "Animated: "(basename $vid)
    else
        notify-send -t 1500 Wallpaper "Static: "(basename $img)
    end
end
