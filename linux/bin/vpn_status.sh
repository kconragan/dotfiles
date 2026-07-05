#!/usr/bin/env bash

ACTIVE=$(nmcli -t -f name,type connection show --active | grep ':wireguard' | grep '^proton-' | cut -d: -f1)

case "$ACTIVE" in
  proton-fast) echo '{"text":"󰒃","class":"fast","tooltip":"ProtonVPN: fast"}' ;;
  proton-p2p)  echo '{"text":"󰒃","class":"p2p","tooltip":"ProtonVPN: p2p"}' ;;
  *)           echo '{"text":"󰒃","class":"off","tooltip":"ProtonVPN: off"}' ;;
esac
