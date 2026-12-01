#!/usr/bin/env bash
# Hash the new runtime store objects, not builder-specific timestamps or signatures.
set -euo pipefail
export LC_ALL=C
base=${1:?expected baseline store path}
trial=${2:?expected candidate store path}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for root in "$base" "$trial"; do
  [[ $root =~ ^/nix/store/[a-z0-9]{32}-nixos-system-athena-[^/]+$ ]]
done
nix-store -qR "$base" | sort -u >"$tmp/base"
nix-store -qR "$trial" | sort -u >"$tmp/trial"
comm -13 "$tmp/base" "$tmp/trial" >"$tmp/new"
mapfile -t new <"$tmp/new"
((${#new[@]} > 0))
# Include both endpoints so a receipt cannot be reused for a different transition.
nix path-info --json --json-format 1 "${new[@]}" | jq -ceS --arg base "$base" --arg trial "$trial" '
  select(has($trial) and all(.[]; (.narHash | type) == "string" and (.references | type) == "array"))
  | {base: $base, trial: $trial, new: with_entries(.value |= {narHash, references: (.references | sort)})}
' | sha256sum | cut -d ' ' -f 1
