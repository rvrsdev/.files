#!/usr/bin/env bash
# Power menu in rofi (Super+M and the [PWR] button in Waybar).
# Pressing the key again while the menu is open closes it. The menu is
# matched by its theme, so an open launcher or clipboard rofi is left alone.
if pgrep -f "power-menu.rasi" > /dev/null; then
    hyprctl dispatch 'hl.dsp.send_shortcut({ mods = "", key = "Escape" })'
    exit 0
fi

options="Lock\nLogout\nSuspend\nHibernate\nReboot\nShutdown"
chosen=$(echo -e "$options" | rofi -dmenu -i -theme ~/.config/rofi/power-menu.rasi)

case "$chosen" in
    "Lock") hyprlock ;;
    "Logout") hyprctl dispatch 'hl.dsp.exit()' ;;
    "Suspend") systemctl suspend ;;
    "Hibernate") systemctl hibernate ;;
    "Reboot") systemctl reboot ;;
    "Shutdown") systemctl poweroff ;;
    *) exit 0 ;;
esac