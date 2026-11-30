#!/usr/bin/env bash
set -euo pipefail

keys_dir=$1
# The recipe passes an absolute path; resolve it before changing directories.
keys_dir=$(cd -- "$keys_dir" && pwd)
ssh_dir=$HOME/.ssh
umask 077
work=$(mktemp -d)
staged=
trap 'rm -rf -- "$work"; if [[ -n $staged ]]; then rm -rf -- "$staged"; fi' EXIT
cd -- "$work"

ssh-keygen -K

fingerprint() {
  ssh-keygen -lf "$1" | awk '{print $2}'
}

matched=0
shopt -s nullglob
for recovered in "$work"/*.pub; do
  fp=$(fingerprint "$recovered")
  [[ -n $fp && -f ${recovered%.pub} ]] || continue
  for label in aegis janus mimir; do
    [[ $fp == "$(fingerprint "$keys_dir/id_$label.pub")" ]] || continue
    matched=1
    dest=$ssh_dir/id_$label
    if [[ -e $dest || -L $dest ]]; then
      printf 'Matched %s; leaving existing %s untouched.\n' "$label" "$dest"
      continue
    fi
    mkdir -p -- "$ssh_dir"
    staged=$(mktemp -d "$ssh_dir/.fido2-recovery.XXXXXXXX")
    install -m 600 "${recovered%.pub}" "$staged/id_$label"
    # Link into place without overwriting an existing handle.
    ln -- "$staged/id_$label" "$ssh_dir/"
    rm -rf -- "$staged"
    staged=
    printf 'Matched %s (%s); installed %s.\n' "$label" "$fp" "$dest"
  done
done

if ((! matched)); then
  printf 'No resident SSH credential matched the enrolled Aegis, Janus, or Mimir keys.\n' >&2
  exit 1
fi
