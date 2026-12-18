#!/usr/bin/env bash
# Waybar bell menu for mako: per-notification actions, do-not-disturb, restore.

set -u

if ! timeout 5 makoctl mode >/dev/null 2>&1; then
    printf '%s\n' "Notifications unavailable" | bemenu-themed -i -p "Notifications " -l 3 -c -W 0.5 >/dev/null
    exit 0
fi

visible=$(timeout 5 makoctl list -j 2>/dev/null)
history=$(timeout 5 makoctl history -j 2>/dev/null)
mode=$(timeout 5 makoctl mode 2>/dev/null)
first_history_id=$(printf '%s' "$history" | jq -r '.[0].id // empty' 2>/dev/null)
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
    last=$(printf '%s' "$history" | jq -r '.[0] | "\(.app_name // "?" | gsub("\n"; " ")): \(.summary // "" | gsub("\n"; " "))"')
    last=${last:0:70}
    add "Restore last of $n_history in history: $last" "restore"
fi

while IFS=$'\t' read -r id label; do
    label=${label:0:70}
    [ -n "$id" ] && add "$label (#$id)" "dismiss -n $id"
done < <(printf '%s' "$visible" | jq -r '.[] | "\(.id)\t\(.app_name // "?" | gsub("\n"; " ")): \(.summary // "" | gsub("\n"; " "))"')

[ ${#items[@]} -gt 0 ] || exit 0

sel=$(printf '%s\n' "${items[@]}" | bemenu-themed -i -p "Notifications " -l 12 -c -W 0.5)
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
if [ ${#args[@]} -gt 0 ]; then
    stale_restore=0
    if [ "${args[0]:-}" = "restore" ]; then
        current_first=$(timeout 5 makoctl history -j 2>/dev/null | jq -r '.[0].id // empty' 2>/dev/null)
        if [ "$current_first" != "$first_history_id" ]; then
            stale_restore=1
            notify-send -a Notifications "Menu outdated" "The newest notification changed while the menu was open" 2>/dev/null || true
        fi
    fi
    if [ "$stale_restore" = 0 ]; then
        timeout 30 makoctl "${args[@]}" || notify-send -a Notifications "Action failed" "The notification action failed" 2>/dev/null || true
    fi
fi
pgrep -x waybar >/dev/null 2>&1 && pkill -RTMIN+8 waybar || true
