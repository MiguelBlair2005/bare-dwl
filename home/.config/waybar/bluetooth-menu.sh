#!/usr/bin/env bash
# Bluetooth menu for waybar, driven by bemenu and bluetoothctl.

set -u

notify() {
    notify-send -a Bluetooth "Bluetooth" "$1" 2>/dev/null || true
}

if ! bluetoothctl show >/dev/null 2>&1; then
    notify "Bluetooth service is not running"
    exit 1
fi

powered=$(bluetoothctl show | awk -F': ' '/Powered:/ {print $2}')

items=()
actions=()

add_item() { items+=("$1"); actions+=("$2"); }

if [ "$powered" = "yes" ]; then
    add_item "Turn Bluetooth off" "power off"
    add_item "Scan for new devices" "scan"
    while IFS= read -r line; do
        mac=$(awk '{print $2}' <<<"$line")
        name=${line#Device "$mac" }
        if bluetoothctl info "$mac" | grep -q 'Connected: yes'; then
            add_item "$name (connected)" "disconnect $mac"
        else
            add_item "$name" "connect $mac"
        fi
    done < <(bluetoothctl devices Paired)
else
    add_item "Turn Bluetooth on" "power on"
fi

choice=$(printf '%s\n' "${items[@]}" | bemenu-themed -i -p "Bluetooth " -l 12 -c -W 0.3)
[ -n "${choice:-}" ] || exit 0

action=""
for i in "${!items[@]}"; do
    if [ "${items[$i]}" = "$choice" ]; then
        action=${actions[$i]}
        break
    fi
done
[ -n "$action" ] || exit 0

read -r cmd arg <<<"$action"

case "$cmd" in
    power)
        if [ "$arg" = "on" ]; then
            rfkill unblock bluetooth 2>/dev/null || true
        fi
        if bluetoothctl power "$arg" >/dev/null 2>&1; then
            notify "Bluetooth $arg"
        else
            notify "Could not turn Bluetooth $arg"
        fi
        ;;
    connect|disconnect)
        if timeout 30 bluetoothctl "$cmd" "$arg" 2>/dev/null | grep -q 'successful'; then
            notify "Device ${cmd}ed"
        else
            notify "Failed to $cmd device"
        fi
        ;;
    scan)
        notify "Scanning for 10 seconds..."
        bluetoothctl --timeout 10 scan on >/dev/null 2>&1
        paired_macs=$(bluetoothctl devices Paired | awk '{print $2}' | tr '\n' ' ')
        discovered=()
        while read -r _ mac rest; do
            case " $paired_macs " in
                *" $mac "*) ;;
                *) discovered+=("$mac $rest") ;;
            esac
        done < <(bluetoothctl devices)
        if [ ${#discovered[@]} -eq 0 ]; then
            notify "No new devices found"
            exit 0
        fi
        labels=()
        for entry in "${discovered[@]}"; do
            labels+=("${entry#* } (${entry%% *})")
        done
        pick=$(printf '%s\n' "${labels[@]}" | bemenu-themed -i -p "Pair device " -l 12 -c -W 0.4)
        [ -n "${pick:-}" ] || exit 0
        mac=""
        for i in "${!labels[@]}"; do
            if [ "${labels[$i]}" = "$pick" ]; then
                mac=${discovered[$i]%% *}
                break
            fi
        done
        [ -n "$mac" ] || exit 0
        if timeout 30 bluetoothctl pair "$mac" 2>/dev/null | grep -q 'successful'; then
            if timeout 15 bluetoothctl trust "$mac" >/dev/null 2>&1 && timeout 30 bluetoothctl connect "$mac" >/dev/null 2>&1; then
                notify "Paired $pick"
            else
                notify "Pairing succeeded, connect failed"
            fi
        else
            notify "Pairing failed"
        fi
        ;;
esac
