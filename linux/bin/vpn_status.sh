#!/usr/bin/env bash

IFACE=$(ip link show type wireguard 2>/dev/null | awk -F: '/^[0-9]/{gsub(/ /,"",$2); print $2}' | head -n1)

case "$IFACE" in
  proton-fast) echo '{"text":"󰒃","class":"fast","tooltip":"ProtonVPN: fast"}' ;;
  proton-p2p)  echo '{"text":"󰒃","class":"p2p","tooltip":"ProtonVPN: p2p"}' ;;
  *)           echo '{"text":"󰒃","class":"off","tooltip":"ProtonVPN: off"}' ;;
esac
