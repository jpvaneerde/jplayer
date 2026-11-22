#!/usr/bin/env bash
# Every minute (jplay-net-check.timer): can the Pi still reach its router? A Pi whose Wi-Fi chip has hung is still
# running, so the hardware watchdog never fires, but nobody can reach it (journal: "brcmf_run_escan: error (-52)").
# Missed checks in a row -> what is done:
#    2  Wi-Fi switched off and on again (only when the connection to the router is Wi-Fi)
#    5  the Wi-Fi driver reloaded (brcmfmac, the Pi's own chip)
#   10  restart the Pi - at most once an hour, and not in the first 5 minutes after a start, so it can't loop
# Everything done is written to the journal and to STATE/network-events.log (which survives a restart).
set -uo pipefail
STATE_DIR="${STATE_DIR:-/var/lib/jplay}"
LOG="$STATE_DIR/network-events.log"
FAILS="${NET_FAILS_FILE:-/run/jplay-net-fails}"
LAST_REBOOT="$STATE_DIR/network-reboot"
PING="${PING:-ping}"

say() {  # journal + log file
  logger -t jplay-net -p user.warning "$*"
  mkdir -p "$STATE_DIR"
  echo "$(date +%s) $*" >> "$LOG"
  tail -n 200 "$LOG" > "$LOG.tmp" && mv -f "$LOG.tmp" "$LOG"
  chmod 644 "$LOG"
}

route="$(ip route show default 2>/dev/null | head -n1)"
gw="$(awk '{for (i = 1; i < NF; i++) if ($i == "via") { print $(i + 1); exit }}' <<<"$route")"
dev="$(awk '{for (i = 1; i < NF; i++) if ($i == "dev") { print $(i + 1); exit }}' <<<"$route")"

if [[ -n "$gw" ]] && "$PING" -c 2 -W 2 -q "$gw" >/dev/null 2>&1; then
  if [[ -f "$FAILS" ]]; then
    n="$(cat "$FAILS" 2>/dev/null || echo 0)"
    (( n >= 2 )) && say "network is back after $n missed checks"
    rm -f "$FAILS"
  fi
  exit 0
fi

n=$(( $(cat "$FAILS" 2>/dev/null || echo 0) + 1 ))
echo "$n" > "$FAILS"
wifi=0
[[ -z "$dev" || "$dev" == wl* ]] && wifi=1       # no route at all: the Wi-Fi is the likely culprit too

if (( n == 2 )) && (( wifi )) && command -v nmcli >/dev/null; then
  say "no answer from the router ($n checks): switching Wi-Fi off and on"
  nmcli radio wifi off; sleep 3; nmcli radio wifi on
elif (( n == 5 )) && (( wifi )); then
  say "no answer from the router ($n checks): reloading the Wi-Fi driver"
  modprobe -r brcmfmac 2>/dev/null; sleep 2; modprobe brcmfmac 2>/dev/null
  nmcli radio wifi on 2>/dev/null
elif (( n >= 10 )); then
  up="$(cut -d. -f1 "${UPTIME_FILE:-/proc/uptime}")"
  last="$(cat "$LAST_REBOOT" 2>/dev/null || echo 0)"
  now="$(date +%s)"
  if (( up > 300 )) && (( now - last > 3600 )); then
    say "no answer from the router ($n checks): restarting the Pi"
    echo "$now" > "$LAST_REBOOT"
    rm -f "$FAILS"
    systemctl reboot
  fi
fi
