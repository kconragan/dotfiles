#!/usr/bin/env bash

ACTIVE=$(ip link show type wireguard 2>/dev/null | awk -F: '/^[0-9]/{gsub(/ /,"",$2); print $2}' | head -n1)

if [ -n "$ACTIVE" ]; then
  nmcli connection down "$ACTIVE"
else
  nmcli connection up proton-fast
fi

pkill -RTMIN+11 waybar
