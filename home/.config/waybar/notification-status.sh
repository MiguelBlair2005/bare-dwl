#!/bin/bash
# Waybar bell for mako: shows pending/history counts.
paused=false
makoctl mode 2>/dev/null | grep -qx 'do-not-disturb' && paused=true
pending=$(makoctl list -j 2>/dev/null | jq 'length')
history=$(makoctl history -j 2>/dev/null | jq 'length')
pending=${pending:-0}; history=${history:-0}
if [ "$paused" = "true" ]; then
  echo "{\"text\":\"🔕 $history\",\"class\":\"paused\",\"tooltip\":\"Do-not-disturb ON | $history in history\\nLeft: menu | Right: unmute | Middle: dismiss all\"}"
elif [ "$pending" -gt 0 ]; then
  echo "{\"text\":\"🔔 $pending\",\"class\":\"active\",\"tooltip\":\"$pending pending | $history in history\\nLeft: menu | Right: mute | Middle: dismiss all\"}"
else
  echo "{\"text\":\"🔔 $history\",\"class\":\"idle\",\"tooltip\":\"$history in history\\nLeft: menu | Right: mute | Middle: dismiss all\"}"
fi
