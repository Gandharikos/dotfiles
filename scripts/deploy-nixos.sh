#!/usr/bin/env bash
# Deploy an explicit flake output to an SSH target, then compare the active closures.
set -euo pipefail

flake=$1
target=$2
action=$3
shift 3
build_host_args=()
if [[ -n ${BUILD_HOST:-} ]]; then
  build_host_args=(--build-host "$BUILD_HOST")
fi

current_system() {
  ssh -q -- "$target" 'readlink -e /run/current-system || true'
}

before=$(current_system)
nixos-rebuild "$action" --flake "$flake" --target-host "$target" \
  "${build_host_args[@]}" --use-substitutes --use-remote-sudo --log-format internal-json "$@"
if ! after=$(current_system) || [[ -z $after ]]; then
  printf '%s: %s completed, but the active closure could not be verified; reconnect and check before retrying.\n' \
    "$target" "$action" >&2
  exit 4
fi

if [[ -n $before && $before != "$after" ]]; then
  printf '\n===== %s (%s) =====\n' "$target" "$action"
  ssh -- "$target" TERM=xterm-256color nix store diff-closures "$before" "$after" || true
fi
