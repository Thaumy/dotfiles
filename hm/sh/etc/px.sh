#!/usr/bin/env bash

SERVICE="dae.service"

case "$1" in
on) sudo systemctl start "$SERVICE" ;;
off) sudo systemctl stop "$SERVICE" ;;
r) sudo systemctl restart "$SERVICE" ;;
reset) sudo systemctl reset-failed "$SERVICE" ;;
"") : ;;
*)
  echo "arg: {on|off|r|reset}" >&2
  exit 2
  ;;
esac

if [[ "$(systemctl is-active "$SERVICE")" == "active" ]]; then
  TIME=$(date -d "$(systemctl show -p ActiveEnterTimestamp --timestamp=unix --value "$SERVICE")" +"%y-%m-%d %H:%M:%S")
  PID=$(systemctl show -p MainPID --value "$SERVICE")
  echo -e "proxy \e[32m● ON\e[0m at $TIME, pid $PID"
else
  TIME=$(date -d "$(systemctl show -p InactiveEnterTimestamp --timestamp=unix --value "$SERVICE")" +"%y-%m-%d %H:%M:%S")
  echo -e "proxy \e[31m● OFF\e[0m at $TIME"
fi
