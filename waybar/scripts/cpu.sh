#!/usr/bin/env bash
# Waybar module: CPU usage and temperature.
# Usage is calculated from /proc/stat between two runs of this script
# (the previous values are kept in a small file), so no extra process is needed.
# Temperature: AMD (k10temp, zenpower) or Intel (coretemp).

cache="${XDG_RUNTIME_DIR:-/tmp}/waybar-cpu.prev"

read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
total=$((user + nice + system + idle + iowait + irq + softirq + steal))
idle_all=$((idle + iowait))

usage=0
if [[ -f "$cache" ]]; then
    read -r prev_total prev_idle < "$cache"
    dt=$((total - prev_total))
    di=$((idle_all - prev_idle))
    if (( dt > 0 )); then
        usage=$(( 100 * (dt - di) / dt ))
    fi
fi
echo "$total $idle_all" > "$cache"

temp="N/A"
for hwmon in /sys/class/hwmon/hwmon*; do
    case "$(cat "$hwmon/name" 2>/dev/null)" in
        k10temp|zenpower|coretemp)
            raw=$(cat "$hwmon/temp1_input" 2>/dev/null)
            [[ -n "$raw" ]] && temp="$((raw / 1000))"
            break
            ;;
    esac
done

class="normal"
if [[ "$usage" -ge 90 || ( "$temp" != "N/A" && "$temp" -ge 90 ) ]]; then
    class="critical"
elif [[ "$usage" -ge 70 || ( "$temp" != "N/A" && "$temp" -ge 75 ) ]]; then
    class="warning"
fi

printf '{"text":"cpu %s%% %s°","tooltip":"Usage: %s%% | Temp: %s°C","class":"%s"}\n' \
    "$usage" "$temp" "$usage" "$temp" "$class"
