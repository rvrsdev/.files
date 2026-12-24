#!/usr/bin/env bash
# Waybar module: passwordless sudo (NOPASSWD) toggle.
#
# usage: sudo-toggle.sh          print the status for Waybar (never changes anything)
#        sudo-toggle.sh toggle   turn passwordless sudo on or off
#
# The toggle is a one-line drop-in in /etc/sudoers.d:
#     <user> ALL=(ALL:ALL) NOPASSWD: ALL
# Turning it on asks for your password once in the polkit dialog (pkexec), or runs
# silently if you used sudo recently. Turning it off is always silent, because
# passwordless sudo is still active at that moment. The file is checked with
# visudo before it is put in place, so a broken rule can never lock you out.

FILE="/etc/sudoers.d/010-nopasswd-toggle"

if ! command -v sudo >/dev/null 2>&1 || ! command -v pkexec >/dev/null 2>&1; then
    printf '{"text":""}\n'   # no sudo or polkit agent: hide the module
    exit 0
fi

# The status goes through sudo because /etc/sudoers.d is not readable by users.
# When the file exists, passwordless sudo is on and sudo -n runs without a prompt.
is_on() {
    sudo -n /usr/bin/test -f "$FILE" 2>/dev/null
}

# Runs a command as root: silently with sudo when no password is needed
# (passwordless sudo, or a sudo timestamp from a recent command), otherwise
# through the polkit password dialog.
as_root() {
    if sudo -n true 2>/dev/null; then
        sudo -n "$@"
    else
        pkexec "$@"
    fi
}

# 126 is pkexec's code for a dismissed password dialog
report_failure() {
    if [[ "$1" -eq 126 ]]; then
        notify-send -t 2500 "Passwordless sudo" "Cancelled"
    else
        notify-send -u critical "Passwordless sudo" "Could not do that, nothing was changed"
    fi
}

enable() {
    local user tmp rc
    user=$(id -un)
    tmp="/etc/sudoers.d/.010-nopasswd-toggle.tmp.$$"   # the leading dot hides it from sudo
    as_root /usr/bin/bash -c '
        set -e
        trap "rm -f \$2" EXIT
        mkdir -p /etc/sudoers.d
        grep -q "includedir /etc/sudoers.d" /etc/sudoers || {
            echo "/etc/sudoers has no includedir line for /etc/sudoers.d" >&2
            exit 1
        }
        printf "%s ALL=(ALL:ALL) NOPASSWD: ALL\n" "$1" > "$2"
        chown root:root "$2"
        chmod 0440 "$2"
        visudo -cf "$2" >/dev/null
        mv -f "$2" "$3"
    ' sh "$user" "$tmp" "$FILE"
    rc=$?
    if (( rc == 0 )); then
        notify-send -t 2500 "Passwordless sudo" "On: sudo never asks for a password"
    else
        report_failure "$rc"
    fi
    return "$rc"
}

disable() {
    local rc
    as_root /usr/bin/rm -f "$FILE"
    rc=$?
    if (( rc == 0 )); then
        notify-send -t 2000 "Passwordless sudo" "Off: sudo asks for the password again"
    else
        report_failure "$rc"
    fi
    return "$rc"
}

if [[ "$1" == "toggle" ]]; then
    if is_on; then
        disable
    else
        enable
    fi
    pkill -RTMIN+8 waybar
    exit 0
fi

if is_on; then
    printf '{"text":"sudo on","tooltip":"Passwordless sudo is ON: sudo never asks for a password. Click to turn it off","class":"on"}\n'
else
    printf '{"text":"sudo off","tooltip":"Passwordless sudo is OFF: sudo asks for a password. Click to turn it on","class":"off"}\n'
fi
