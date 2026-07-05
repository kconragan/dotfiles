#!/usr/bin/env bash

ACTIVE=$(nmcli -t -f name,type connection show --active | grep ':wireguard' | grep '^proton-' | cut -d: -f1)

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
