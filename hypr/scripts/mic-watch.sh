#!/usr/bin/env bash
# Watches the default microphone and follows the headphones: when they are
# plugged in, the headset mic becomes the default input; when they are
# unplugged, back to the previous mic. Newly connected Bluetooth/USB headset
# mics are picked too. Sends a notification on every microphone change.
# Started from hypr/autostart.lua.
#
# How "headphones present" is detected, in order of trust:
#   1. The headset mic ports of the default source report availability:
#      any "yes" -> present, all "no" -> absent.
#   2. Unknown (common on codecs like ALC256): the combo jack carries mic and
#      headphones together, so the sibling sink (same ALSA card id) tells the
#      state — its speaker port goes "not available" while the jack is
#      occupied, and its headphones port goes "not available" when the jack
#      is empty.
# WirePlumber usually switches the active port itself; this script notifies
# about the transition and only fixes the port when that did not happen.
# Nothing is machine-specific: ports are classified by type and name.

notify() {
    notify-send -a mic-watch -u normal "$1" "$2"
}

# The pactl block of one source/sink (the paragraph whose Name: matches)
device_block() {
    pactl list "${1}s" 2>/dev/null | awk -v RS='' -v s="$2" '$0 ~ ("Name: " s "\n")'
}

# Ports of a device block as "name|type|priority|availability|description"
# lines. pactl renders availability as "available", "not available" or
# "availability unknown" depending on the state.
device_ports() {
    awk '
        /^[[:space:]]*[a-z0-9-]+: .*\((type:|availability)/ {
            line = $0
            sub(/^[[:space:]]*/, "", line)
            name = line; sub(/:.*/, "", name)
            rest = line; sub(/^[^:]+: /, "", rest)
            desc = rest; sub(/ \(type:.*/, "", desc)
            type = ""; prio = 0; avail = ""
            if (index(rest, "not available"))          avail = "no"
            else if (index(rest, "availability unknown")) avail = "unknown"
            else if (index(rest, "available"))          avail = "yes"
            if (match(rest, /type: [A-Za-z]+/))
                type = substr(rest, RSTART + 6, RLENGTH - 6)
            if (match(rest, /priority: [0-9]+/))
                prio = substr(rest, RSTART + 10, RLENGTH - 10) + 0
            print name "|" type "|" prio "|" avail "|" desc
        }
    ' <<<"$1"
}

handle() {
    (( $(date +%s) < cooldown_until )) && return

    # ── 1. Newly connected Bluetooth/USB headset mics: make them the default ──
    local newcomer="" newcomer_desc=""
    while IFS=$'\t' read -r name desc; do
        [[ -z "$name" ]] && continue
        [[ "$name" == *.monitor ]] && continue
        if [[ -z "$known_sources" ]]; then
            known_sources+="$name"$'\n'      # first run: only record, no switching
            continue
        fi
        [[ "$known_sources" == *"$name"$'\n'* ]] && continue
        known_sources+="$name"$'\n'
        if [[ "$name" == bluez_source* || "$desc" == *[Hh]eadset* || \
              "$desc" == *[Hh]andsfree* || "$desc" == *[Hh]ands-free* || \
              "$desc" == *[Hh]eadphone* ]]; then
            newcomer="$name"
            newcomer_desc="$desc"
        fi
    done < <(pactl list sources 2>/dev/null | awk '
        /^Source #/ { if (name) print name "\t" desc; name=""; desc="" }
        /Name:/     { name=$2 }
        /Description:/ { sub(/^[^D]*Description: /, ""); desc=$0 }
        END { if (name) print name "\t" desc }
    ')
    if [[ -n "$newcomer" ]]; then
        if pactl set-default-source "$newcomer"; then
            cooldown_until=$(( $(date +%s) + 2 ))
            last_source="$newcomer"
            notify "Microphone: $newcomer_desc" "New microphone connected — switched to it"
            return
        fi
    fi

    # ── 2. Notify when the default source itself changed ──────────────────────
    local src; src=$(pactl get-default-source 2>/dev/null) || return
    if [[ "$src" != "$last_source" ]]; then
        if [[ -n "$last_source" ]]; then
            local desc
            desc=$(device_block source "$src" | sed -n 's/^[[:space:]]*Description: //p')
            notify "Microphone changed" "${desc:-$src}"
        fi
        last_source="$src"
    fi

    # ── 3. Follow the headphones ──────────────────────────────────────────────
    local block; block=$(device_block source "$src")
    [[ -n "$block" ]] || return
    local active; active=$(awk '/Active Port:/ {print $3; exit}' <<<"$block")
    [[ -n "$active" ]] || return

    # Classify the ports of the default source
    local headset_port="" headset_avail="" headset_prio=0
    local fallback_port="" fallback_prio=-1
    local hs_total=0 hs_yes=0 hs_no=0
    local pname ptype prio avail pdesc
    while IFS='|' read -r pname ptype prio avail pdesc; do
        [[ -z "$pname" ]] && continue
        prio=${prio:-0}
        if [[ "$ptype" == Headset || "$pname" == *headset-mic* || "$pname" == *headphone-mic* ]]; then
            hs_total=$((hs_total + 1))
            [[ "$avail" == yes ]] && hs_yes=$((hs_yes + 1))
            [[ "$avail" == no ]]  && hs_no=$((hs_no + 1))
            # Prefer an available port, then the higher-priority one
            if [[ -z "$headset_port" || "$avail" == yes || \
                  ( "$headset_avail" != yes && "$prio" -gt "$headset_prio" ) ]]; then
                headset_port="$pname"; headset_avail="$avail"; headset_prio="$prio"
            fi
        else
            (( prio > fallback_prio )) && { fallback_port="$pname"; fallback_prio="$prio"; }
        fi
    done < <(device_ports "$block")
    (( hs_total == 0 )) && return   # no headset mic port on this source: nothing to follow

    local present="unknown"
    if (( hs_yes > 0 )); then present=1
    elif (( hs_no == hs_total )); then present=0
    else
        # Mic ports unknown: ask the sibling sink (same ALSA card) — its
        # speaker port is "not available" while the jack is occupied, and its
        # headphones port is "not available" when the jack is empty
        if [[ "$src" == alsa_input.* ]]; then
            local card_id sink_block
            card_id=$(sed -E 's/^alsa_input\.//; s/\.[^.]+$//' <<<"$src")
            sink_block=$(pactl list sinks 2>/dev/null | awk -v RS='' -v card="alsa_output.$card_id." 'index($0, card)')
            if [[ -n "$sink_block" ]]; then
                local hp_signal="" sp_signal="" spname sptype sprio savail sdesc
                while IFS='|' read -r spname sptype sprio savail sdesc; do
                    [[ -z "$spname" ]] && continue
                    if [[ "$sptype" == Headphones || "$spname" == *headphone* ]]; then
                        [[ "$savail" == yes ]] && hp_signal=1
                        [[ "$savail" == no ]]  && hp_signal=0
                    elif [[ "$sptype" == Speaker || "$spname" == *speaker* ]]; then
                        [[ "$savail" == no ]]  && sp_signal=1
                        [[ "$savail" == yes ]] && sp_signal=0
                    fi
                done < <(device_ports "$sink_block")
                [[ -n "$hp_signal" ]] && present=$hp_signal
                [[ -z "$hp_signal" && -n "$sp_signal" ]] && present=$sp_signal
            fi
        fi
    fi

    # Notify on jack transitions — whoever switched the port (WirePlumber or
    # this script), the user gets one notification per plug/unplug
    if [[ "$present" != "unknown" && "$present" != "$last_present" ]]; then
        local adesc
        adesc=$(grep -m1 "^[[:space:]]*${active}:" <<<"$block" \
                | sed -E 's/^[[:space:]]*[^:]+: //; s/ \(type:.*//')
        if [[ "$present" == 1 ]]; then
            notify "Microphone: headset" "Headphones connected — using the headset microphone"
        else
            notify "Microphone: ${adesc:-$active}" "Headphones unplugged"
        fi
        last_present="$present"
    fi

    # Fix the port only when the active one does not match the jack state
    local desired=""
    if [[ "$present" == 1 && -n "$headset_port" && "$active" != "$headset_port" ]]; then
        desired="$headset_port"
    elif [[ "$present" == 0 && -n "$headset_port" && "$active" == "$headset_port" ]]; then
        # Headphones unplugged: restore the mic used before, or the best one
        if [[ -n "$prev_port" && "$active" != "$prev_port" ]] && \
           device_ports "$block" | grep -q "^$prev_port|"; then
            desired="$prev_port"
        elif [[ -n "$fallback_port" ]]; then
            desired="$fallback_port"
        fi
    fi
    if [[ -n "$desired" && "$desired" != "$active" ]]; then
        if pactl set-source-port "$src" "$desired"; then
            cooldown_until=$(( $(date +%s) + 2 ))
            [[ "$desired" == "$headset_port" ]] && prev_port="$active"
        fi
    fi
}

last_source=""
known_sources=""
cooldown_until=0
prev_port=""
pactl_pid=""
last_present=""

# Evaluate the current state once at startup: last_present is remembered so
# the session starts quiet, and an inconsistent port is fixed right away
handle

# Take the event source down on exit (no orphaned pactl)
trap '[[ -n "$pactl_pid" ]] && kill "$pactl_pid" 2>/dev/null' EXIT

# React to source/sink/server/card events; other events (streams, clients)
# are noise. If pactl dies (PipeWire restart), start it again a second later.
# The coproc runs as a direct child, so handle() keeps its state here and the
# EXIT trap can always clean it up.
while :; do
    coproc PACTL { exec pactl subscribe 2>/dev/null; }
    pactl_pid="$PACTL_PID"
    while IFS= read -r line <&"${PACTL[0]}"; do
        case "$line" in
            *" on source"*|*" on sink"*|*" on server"*|*" on card"*) handle ;;
        esac
    done
    eval "exec ${PACTL[0]}<&-"
    wait "$pactl_pid" 2>/dev/null
    sleep 1
done
