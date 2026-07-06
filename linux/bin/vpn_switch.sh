#!/usr/bin/env bash

ACTIVE=$(ip link show type wireguard 2>/dev/null | awk -F: '/^[0-9]/{gsub(/ /,"",$2); print $2}' | head -n1)

if [ "$ACTIVE" = "proton-fast" ]; then
  nmcli connection down proton-fast
  nmcli connection up proton-p2p
elif [ "$ACTIVE" = "proton-p2p" ]; then
  nmcli connection down proton-p2p
  nmcli connection up proton-fast
else
  nmcli connection up proton-p2p
fi

pkill -RTMIN+11 waybar
