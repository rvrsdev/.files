#!/usr/bin/env bash
# Waybar module: Wi-Fi hotspot through NetworkManager (no sudo needed).
#
# usage: hotspot.sh          print the status for Waybar (never changes anything)
#        hotspot.sh toggle   turn the hotspot on or off
#
# The name and password are read from ~/.config/waybar/hotspot.conf (not in git), one
# setting per line. Spaces and special characters are fine, no quotes needed:
#     SSID=My Hotspot
#     PASSWORD=at least 8 characters
# The password must have 8 to 63 characters. If the file does not exist, it is created
# with a random password, which is shown once in a notification.
#
# The hotspot is never started automatically: it is created when you click and
# removed again when you switch it off. With a single Wi-Fi card the computer
# itself is disconnected from Wi-Fi while the hotspot is on, so the internet
# you share should come from a cable (Ethernet) or a mobile modem.

CON="Hyprland-Hotspot"
CONF="$HOME/.config/waybar/hotspot.conf"

wifi_if=$(nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2 == "wifi" {print $1; exit}')
if [[ -z "$wifi_if" ]]; then
    printf '{"text":""}\n'   # no Wi-Fi card: hide the module
    exit 0
fi

is_active() {
    nmcli -t -f NAME connection show --active 2>/dev/null | grep -qxF "$CON"
}

# Reads SSID and PASSWORD from the config file (as plain text, never run as a script).
# Creates the file with a random password when it does not exist.
# Returns 1 and shows a message when the settings are not valid.
load_config() {
    local key value
    SSID="Hyprland-Hotspot"
    PASSWORD=""
    GENERATED=0
    if [[ -f "$CONF" ]]; then
        # || [[ -n "$key" ]] processes a last line without a trailing newline,
        # and the \r is stripped in case the file was saved with CRLF endings.
        while IFS='=' read -r key value || [[ -n "$key" ]]; do
            value="${value%$'\r'}"
            case "$key" in
                SSID)     SSID="$value" ;;
                PASSWORD) PASSWORD="$value" ;;
            esac
        done < "$CONF"
    else
        PASSWORD=$(tr -dc 'A-Za-z0-9' < /dev/urandom | head -c 12)
        GENERATED=1
        (umask 077; printf 'SSID=%s\nPASSWORD=%s\n' "$SSID" "$PASSWORD" > "$CONF")
    fi
    if [[ ${#PASSWORD} -lt 8 || ${#PASSWORD} -gt 63 ]]; then
        notify-send -u critical Hotspot "The password in $CONF must have 8 to 63 characters"
        return 1
    fi
    if [[ -z "$SSID" || ${#SSID} -gt 32 ]]; then
        notify-send -u critical Hotspot "The name (SSID) in $CONF must have 1 to 32 characters"
        return 1
    fi
}

if [[ "$1" == "toggle" ]]; then
    if is_active; then
        nmcli connection down "$CON" >/dev/null 2>&1
        nmcli connection delete "$CON" >/dev/null 2>&1
        notify-send -t 2000 Hotspot "Hotspot off"
    else
        load_config || exit 1
        nmcli connection delete "$CON" >/dev/null 2>&1
        if nmcli device wifi hotspot ifname "$wifi_if" con-name "$CON" ssid "$SSID" password "$PASSWORD" >/dev/null 2>&1; then
            # Never reconnect by itself after a reboot or a Wi-Fi restart
            nmcli connection modify "$CON" connection.autoconnect no >/dev/null 2>&1
            if (( GENERATED )); then
                notify-send -t 8000 Hotspot "On: $SSID"$'\n'"Password: $PASSWORD"
            else
                notify-send -t 2500 Hotspot "On: $SSID"
            fi
        else
            notify-send -u critical Hotspot "Could not start the hotspot"
        fi
    fi
    exit 0
fi

if is_active; then
    printf '{"text":"HOTSPOT [ON]","alt":"active","tooltip":"Hotspot active. Click to turn off"}\n'
else
    printf '{"text":"HOTSPOT [OFF]","alt":"inactive","tooltip":"Hotspot off. Click to turn on"}\n'
fi
