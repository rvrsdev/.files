#!/usr/bin/env fish
# Eco / normal power mode for laptops. Does nothing on PCs without a battery.
#
# usage: power-mode.fish apply | plug | toggle | status | boot
#   boot    run once at login: pick the mode from the power source
#   plug    power source changed (called by power-watch.fish): back to automatic
#   toggle  manual switch (Waybar button); stays until the next plug/unplug
#   apply   re-apply the current decision
#   status  print JSON for the Waybar button
#
# Eco mode: power-saver profile, laptop screen at about 60 Hz, no animations or blur,
# faster screen lock (hypridle-eco.conf) and a static wallpaper.
# Normal mode restores all of that, including the screen mode that was active before eco.

set cfg ~/.config/hypr
set run (test -n "$XDG_RUNTIME_DIR"; and echo $XDG_RUNTIME_DIR; or echo /tmp)/hypr-power
set flag $run/eco-active          # exists while eco mode is on
set override $run/override        # contains "eco" or "full" after a manual switch
set panel_state $run/panel.json   # screen mode saved before eco
mkdir -p $run

# True when a laptop battery exists
function has_battery
    for b in /sys/class/power_supply/BAT*
        test -e $b; and return 0
    end
    return 1
end

# True when a charger is plugged in (the adapter is called ACAD, AC or ADP1 depending on the laptop)
function ac_online
    for ps in /sys/class/power_supply/*
        set type (cat $ps/type 2>/dev/null)
        if test "$type" = Mains -o "$type" = USB
            test (cat $ps/online 2>/dev/null) = 1; and return 0
        end
    end
    return 1
end

# Change the mode of the laptop screen: name width height refresh x y scale
function set_panel_mode
    set mode (printf '%sx%s@%s' $argv[2] $argv[3] $argv[4])
    set pos (printf '%sx%s' $argv[5] $argv[6])
    hyprctl eval "hl.monitor({ output = \"$argv[1]\", mode = \"$mode\", position = \"$pos\", scale = $argv[7] })" >/dev/null
end

if not has_battery
    test "$argv[1]" = status; and echo '{"text":""}'
    exit 0
end

if test "$argv[1]" = status
    if test -f $flag
        if test -f $override
            echo '{"text":"[ECO]","tooltip":"Eco mode (manual). Click to switch to normal","class":"eco"}'
        else
            echo '{"text":"[ECO]","tooltip":"Eco mode (automatic, on battery). Click to switch to normal","class":"eco"}'
        end
    else
        if test -f $override
            echo '{"text":"[FULL]","tooltip":"Normal mode (manual). Click to switch to eco","class":"full"}'
        else
            echo '{"text":"[FULL]","tooltip":"Normal mode (automatic). Click to switch to eco","class":"full"}'
        end
    end
    exit 0
end

switch "$argv[1]"
    case boot
        rm -f $flag $override
    case plug
        rm -f $override
    case toggle
        if test -f $flag
            echo full > $override
        else
            echo eco > $override
        end
end

# Decide which mode we want: a manual choice wins, otherwise follow the power source
set want_eco 0
if test -f $override
    test (cat $override) = eco; and set want_eco 1
else if not ac_online
    set want_eco 1
end

set is_eco 0
test -f $flag; and set is_eco 1

if test "$argv[1]" != boot; and test $is_eco -eq $want_eco
    pkill -RTMIN+10 waybar
    exit 0
end

# The built-in laptop screen is the monitor whose name starts with eDP
set panel (hyprctl monitors -j 2>/dev/null | jq -c '[.[] | select(.name | test("^eDP"))][0] // empty')

if test $want_eco -eq 1
    touch $flag
    type -q powerprofilesctl; and powerprofilesctl set power-saver
    if test -n "$panel"
        # Remember the current mode once, so normal mode can restore exactly this
        test -f $panel_state; or echo $panel | jq -c '{name:.name, w:.width, h:.height, hz:.refreshRate, x:.x, y:.y, scale:.scale}' > $panel_state
        # Lowest refresh rate of at least 59 Hz at the current resolution
        set low (echo $panel | jq -r '((.width|tostring) + "x" + (.height|tostring) + "@") as $p | [.availableModes[] | select(startswith($p)) | sub("^.*@"; "") | sub("Hz$"; "") | tonumber | select(. >= 59)] | min // empty')
        if test -n "$low"
            set_panel_mode (echo $panel | jq -r '.name, .width, .height') $low (echo $panel | jq -r '.x, .y, .scale')
        end
    end
    hyprctl eval 'hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false } } })' >/dev/null
    pkill -x hypridle
    setsid hypridle -c $cfg/hypridle-eco.conf >/dev/null 2>&1 &
    test "$argv[1]" != boot; and notify-send -t 2000 Power "Eco mode ON"
else
    rm -f $flag
    test "$argv[1]" != boot; and type -q powerprofilesctl; and powerprofilesctl set balanced
    if test -f $panel_state
        set_panel_mode (jq -r '.name, .w, .h' $panel_state) (printf '%.2f' (jq -r '.hz' $panel_state)) (jq -r '.x, .y, .scale' $panel_state)
        rm -f $panel_state
    end
    hyprctl eval 'hl.config({ animations = { enabled = true }, decoration = { blur = { enabled = true } } })' >/dev/null
    pkill -x hypridle
    setsid hypridle -c $cfg/hypridle.conf >/dev/null 2>&1 &
    test "$argv[1]" != boot; and notify-send -t 2000 Power "Normal mode"
end

~/.config/hypr/scripts/wallpaper.fish apply
pkill -RTMIN+10 waybar
