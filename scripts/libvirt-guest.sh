#!/usr/bin/env bash
# URI DOMAIN {open [VIEWER_ARG...] | status | stop [TIMEOUT_SECONDS]}
set -euo pipefail

uri=$1 domain=$2 action=$3
shift 3
virsh_cmd=(virsh --connect "$uri")
state() { LC_ALL=C "${virsh_cmd[@]}" domstate "$domain"; }

case "$action" in
open)
  current=$(state)
  case "$current" in
  running) ;;
  paused) "${virsh_cmd[@]}" resume "$domain" ;;
  'shut off' | crashed) "${virsh_cmd[@]}" start "$domain" ;;
  *)
    echo "Cannot open $domain while it is $current" >&2
    exit 1
    ;;
  esac
  exec virt-viewer --connect "$uri" "$@" --domain-name "$domain"
  ;;
status)
  current=$(state)
  "${virsh_cmd[@]}" dominfo "$domain"
  echo
  "${virsh_cmd[@]}" domblkinfo "$domain" --all --human
  if [[ $current == running ]]; then
    echo
    "${virsh_cmd[@]}" domifaddr "$domain" --source lease --full
  fi
  ;;
stop)
  timeout=${1-60}
  if [[ ! $timeout =~ ^[0-9]+$ ]]; then
    echo 'Timeout must be a nonnegative number of seconds' >&2
    exit 2
  fi
  current=$(state)
  case "$current" in
  'shut off')
    echo "$domain is already shut off"
    exit 0
    ;;
  paused) "${virsh_cmd[@]}" resume "$domain" ;;
  running) ;;
  *)
    echo "Cannot gracefully stop $domain while it is $current" >&2
    exit 1
    ;;
  esac
  mode=acpi
  if "${virsh_cmd[@]}" qemu-agent-command "$domain" '{"execute":"guest-ping"}' >/dev/null 2>&1; then
    mode=agent
  fi
  "${virsh_cmd[@]}" shutdown "$domain" --mode "$mode"
  for ((seconds = 0; seconds < 10#$timeout; seconds++)); do
    if [[ $(state) == 'shut off' ]]; then
      echo "$domain shut down cleanly"
      exit 0
    fi
    sleep 1
  done
  echo "$domain did not shut down within ${timeout}s; it was not force-stopped" >&2
  exit 1
  ;;
*)
  echo "Unknown guest action: $action" >&2
  exit 2
  ;;
esac
