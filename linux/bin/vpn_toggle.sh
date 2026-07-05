#!/usr/bin/env bash

ACTIVE=$(nmcli -t -f name,type connection show --active | grep ':wireguard' | grep '^proton-' | cut -d: -f1)

if [ -n "$ACTIVE" ]; then
  nmcli connection down "$ACTIVE"
else
  nmcli connection up proton-fast
fi

pkill -RTMIN+11 waybar
