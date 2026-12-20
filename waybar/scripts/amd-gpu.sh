#!/usr/bin/env bash
# Waybar module: AMD GPU usage and temperature. Hidden when there is no AMD GPU.

usage="N/A"
temp="N/A"

# Usage (percent) is exposed by the amdgpu driver
for card in /sys/class/drm/card*; do
    if [[ -f "$card/device/gpu_busy_percent" ]]; then
        usage=$(cat "$card/device/gpu_busy_percent" 2>/dev/null)
        break
    fi
done

# Temperature comes from the hwmon device named "amdgpu" (millidegrees)
for hwmon in /sys/class/hwmon/hwmon*; do
    if [[ "$(cat "$hwmon/name" 2>/dev/null)" == "amdgpu" ]]; then
        raw=$(cat "$hwmon/temp1_input" 2>/dev/null)
        [[ -n "$raw" ]] && temp="$((raw / 1000))"
        break
    fi
done

if [[ "$usage" == "N/A" && "$temp" == "N/A" ]]; then
    printf '{"text":""}\n'
    exit 0
fi

class="normal"
if [[ "$temp" != "N/A" && "$temp" -ge 95 ]]; then
    class="critical"
elif [[ "$temp" != "N/A" && "$temp" -ge 80 ]]; then
    class="warning"
fi

printf '{"text":"amd %s%% %s°","tooltip":"AMD GPU | Usage: %s%% | Temp: %s°C","class":"%s"}\n' \
    "$usage" "$temp" "$usage" "$temp" "$class"
