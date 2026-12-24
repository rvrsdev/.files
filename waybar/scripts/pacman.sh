#!/usr/bin/env bash
# Waybar module: number of pending updates (official + AUR).
# Needs pacman-contrib (checkupdates); AUR updates are counted when paru is installed.
official=0
aur=0
command -v checkupdates &>/dev/null && official=$(checkupdates 2>/dev/null | wc -l)
command -v paru &>/dev/null && aur=$(paru -Qua 2>/dev/null | wc -l)
count=$((official + aur))

if [[ "$count" -eq 0 ]]; then
    printf '{"text":"pkg ok","tooltip":"System up to date","class":"updated"}\n'
elif [[ "$count" -ge 50 ]]; then
    printf '{"text":"pkg %d","tooltip":"%d official + %d AUR updates available","class":"critical"}\n' "$count" "$official" "$aur"
elif [[ "$count" -ge 10 ]]; then
    printf '{"text":"pkg %d","tooltip":"%d official + %d AUR updates available","class":"warning"}\n' "$count" "$official" "$aur"
else
    printf '{"text":"pkg %d","tooltip":"%d official + %d AUR updates available","class":"normal"}\n' "$count" "$official" "$aur"
fi