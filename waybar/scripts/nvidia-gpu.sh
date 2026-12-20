#!/usr/bin/env bash
# Waybar module: NVIDIA GPU usage, temperature and VRAM in use. Hidden when there is no NVIDIA GPU.
# The text shows: usage, temperature and used VRAM in GB. The tooltip has the total VRAM and the percentage.
# The color turns to warning at 75 degrees or 85% VRAM and to critical at 90 degrees or 95% VRAM.

# Find the NVIDIA GPU on the PCI bus (vendor 0x10de, display class 0x03xxxx)
dev=""
for d in /sys/bus/pci/devices/*; do
    [[ "$(cat "$d/vendor" 2>/dev/null)" == "0x10de" ]] || continue
    [[ "$(cat "$d/class" 2>/dev/null)" == 0x03* ]] || continue
    dev="$d"
    break
done
if [[ -z "$dev" ]]; then
    printf '{"text":""}\n'
    exit 0
fi

if ! command -v nvidia-smi &>/dev/null; then
    printf '{"text":"nv n/a","tooltip":"nvidia-smi not found","class":"normal"}\n'
    exit 0
fi

# If the GPU is asleep, do not wake it up by calling nvidia-smi
if [[ "$(cat "$dev/power/runtime_status" 2>/dev/null)" == "suspended" ]]; then
    printf '{"text":"nv sleep","tooltip":"NVIDIA GPU is asleep (saving battery)","class":"normal"}\n'
    exit 0
fi

# usage, temperature, VRAM used (MiB), VRAM total (MiB), name (last, because it contains spaces)
IFS=, read -r usage temp vram_used vram_total name < <(
    nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,name \
               --format=csv,noheader,nounits 2>/dev/null | sed 's/, */,/g'
)
usage="${usage%%.*}"
temp="${temp%%.*}"
# nvidia-smi prints errors to stdout, so a driver failure would otherwise end up
# parsed as the usage value and shown in the bar. Accept numbers only.
if [[ ! "$usage" =~ ^[0-9]+$ ]]; then
    printf '{"text":"nv n/a","tooltip":"nvidia-smi failed","class":"normal"}\n'
    exit 0
fi

class="normal"
if [[ -n "$temp" && "$temp" -ge 90 ]]; then
    class="critical"
elif [[ -n "$temp" && "$temp" -ge 75 ]]; then
    class="warning"
fi

vram_used_g=$(awk -v v="$vram_used" 'BEGIN {printf "%.1f", v / 1024}')
vram_total_g=$(awk -v v="$vram_total" 'BEGIN {printf "%.1f", v / 1024}')
vram_pct=$(awk -v u="$vram_used" -v t="$vram_total" 'BEGIN {if (t > 0) printf "%d", 100 * u / t; else print 0}')

# A full VRAM raises the warning level too
if [[ "$vram_pct" -ge 95 ]]; then
    class="critical"
elif [[ "$vram_pct" -ge 85 && "$class" == "normal" ]]; then
    class="warning"
fi

printf '{"text":"nv %s%% %s°","tooltip":"%s | Usage: %s%% | Temp: %s°C | VRAM: %s / %s G (%s%%)","class":"%s"}\n' \
    "$usage" "$temp" "$name" "$usage" "$temp" "$vram_used_g" "$vram_total_g" "$vram_pct" "$class"
