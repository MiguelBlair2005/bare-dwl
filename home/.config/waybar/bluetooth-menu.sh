#!/usr/bin/env bash
# Bluetooth menu for waybar, driven by bemenu and bluetoothctl.

set -u

notify() {
    notify-send -a Bluetooth "Bluetooth" "$1" 2>/dev/null || true
}

show_out=$(timeout 5 bluetoothctl show 2>/dev/null)
if [ -z "$show_out" ]; then
    notify "Bluetooth service is not running"
    exit 1
fi

powered=$(printf '%s\n' "$show_out" | awk -F': ' '/Powered:/ {print $2}')

items=()
actions=()

add_item() { items+=("$1"); actions+=("$2"); }

if [ "$powered" = "yes" ]; then
    add_item "Turn Bluetooth off" "power off"
    add_item "Scan for new devices" "scan"
    while IFS= read -r line; do
        mac=$(awk '{print $2}' <<<"$line")
        name=${line#Device "$mac" }
        if timeout 5 bluetoothctl info "$mac" 2>/dev/null | grep -q 'Connected: yes'; then
            add_item "$name [$mac] (connected)" "disconnect $mac"
        else
            add_item "$name [$mac]" "connect $mac"
        fi
    done < <(timeout 5 bluetoothctl devices Paired 2>/dev/null)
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
        if timeout 15 bluetoothctl power "$arg" >/dev/null 2>&1; then
            notify "Bluetooth $arg"
        else
            notify "Could not turn Bluetooth $arg"
        fi
        ;;
    connect|disconnect)
        out=$(timeout 30 bluetoothctl "$cmd" "$arg" 2>/dev/null); rc=$?
        if [ $rc -eq 0 ] && printf '%s\n' "$out" | grep -q 'successful'; then
            notify "Device ${cmd}ed"
        else
            notify "Failed to $cmd device"
        fi
        ;;
    scan)
        notify "Scanning for 10 seconds..."
        bluetoothctl --timeout 10 scan on >/dev/null 2>&1
        paired_macs=$(timeout 5 bluetoothctl devices Paired 2>/dev/null | awk '{print $2}' | tr '\n' ' ')
        discovered=()
        while read -r _ mac rest; do
            case " $paired_macs " in
                *" $mac "*) ;;
                *) discovered+=("$mac $rest") ;;
            esac
        done < <(timeout 10 bluetoothctl devices 2>/dev/null)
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
        pair_out=$(timeout 30 bluetoothctl pair "$mac" 2>/dev/null); pair_rc=$?
        if [ $pair_rc -eq 0 ] && printf '%s\n' "$pair_out" | grep -q 'successful'; then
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
