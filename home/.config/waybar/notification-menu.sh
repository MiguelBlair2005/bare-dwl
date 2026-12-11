#!/usr/bin/env bash
# Waybar bell menu for mako: per-notification actions, do-not-disturb, restore.

set -u

visible=$(makoctl list -j 2>/dev/null)
history=$(makoctl history -j 2>/dev/null)
mode=$(makoctl mode 2>/dev/null)
n_visible=$(printf '%s' "$visible" | jq 'length' 2>/dev/null)
n_history=$(printf '%s' "$history" | jq 'length' 2>/dev/null)
n_visible=${n_visible:-0}
n_history=${n_history:-0}

items=()
actions=()
add() { items+=("$1"); actions+=("$2"); }

if printf '%s\n' "$mode" | grep -qx 'do-not-disturb'; then
    add "Do not disturb: ON" "mode -t do-not-disturb"
else
    add "Do not disturb: OFF" "mode -t do-not-disturb"
fi

[ "$n_visible" -gt 0 ] && add "Dismiss all visible ($n_visible)" "dismiss -a"

if [ "$n_history" -gt 0 ]; then
    last=$(printf '%s' "$history" | jq -r '.[0] | "\(.app_name // "?"): \(.summary // "")"')
    add "Restore last: $last" "restore"
fi

while IFS=$'\t' read -r id label; do
    [ -n "$id" ] && add "$label" "dismiss -n $id"
done < <(printf '%s' "$visible" | jq -r '.[] | "\(.id)\t\(.app_name // "?"): \(.summary // "" | gsub("\n"; " "))"')

[ ${#items[@]} -gt 0 ] || exit 0

sel=$(printf '%s\n' "${items[@]}" | bemenu-themed -i -p "Notifications " -l 12 -c -W 0.3)
[ -n "$sel" ] || exit 0

idx=-1
for i in "${!items[@]}"; do
    if [ "${items[$i]}" = "$sel" ]; then
        idx=$i
        break
    fi
done
[ "$idx" -ge 0 ] || exit 0

read -r -a args <<< "${actions[$idx]:-}"
[ ${#args[@]} -gt 0 ] && makoctl "${args[@]}"
pkill -RTMIN+8 waybar
