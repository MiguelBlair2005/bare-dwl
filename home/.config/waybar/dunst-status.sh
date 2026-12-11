#!/bin/bash
# Waybar bell: shows dunst pending/history counts. Grey-theme friendly.
paused=$(dunstctl is-paused 2>/dev/null)
waiting=$(dunstctl count waiting 2>/dev/null)
displayed=$(dunstctl count displayed 2>/dev/null)
history=$(dunstctl count history 2>/dev/null)
waiting=${waiting:-0}; displayed=${displayed:-0}; history=${history:-0}
pending=$((waiting + displayed))
if [ "$paused" = "true" ]; then
  echo "{\"text\":\"🔕 $history\",\"class\":\"paused\",\"tooltip\":\"Do-not-disturb ON | $history in history\\nLeft: replay last | Right: unmute | Middle: dismiss all\"}"
elif [ "$pending" -gt 0 ]; then
  echo "{\"text\":\"🔔 $pending\",\"class\":\"active\",\"tooltip\":\"$pending pending | $history in history\\nLeft: pop history | Right: mute | Middle: dismiss all\"}"
else
  echo "{\"text\":\"🔔 $history\",\"class\":\"idle\",\"tooltip\":\"$history in history\\nLeft: replay last | Right: mute | Middle: dismiss all\"}"
fi
