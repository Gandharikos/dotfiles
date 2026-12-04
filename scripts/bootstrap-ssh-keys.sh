#!/usr/bin/env bash
set -euo pipefail
umask 077

if [[ $# -lt 2 || $# -gt 3 || ! $2 =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ || $2 == id_ed25519 ]]; then
  echo "Usage: bootstrap-ssh-keys.sh <core-secret-directory> <host> [user@target]" >&2
  exit 2
fi
core=$1
host=$2
remote=${3:-}
if (($# == 3)); then
  target_pattern='^[a-zA-Z0-9_][a-zA-Z0-9._-]*@([a-zA-Z0-9][a-zA-Z0-9._-]*|\[[0-9a-fA-F:]+\])$'
  if [[ ! $remote =~ $target_pattern ]]; then
    echo "Invalid SSH destination" >&2
    exit 2
  fi
fi
work=$(mktemp -d)
remote_staged=
host_staged=
cleanup() {
  rm -rf -- "$work"
  if [[ -n $remote_staged ]]; then
    ssh -- "$remote" "rm -f '$remote_staged/host-key' '$remote_staged/host-key.pub'; rmdir '$remote_staged'" || true
  fi
  if [[ -n $host_staged ]]; then
    sudo rm -rf -- "$host_staged"
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

validate_key() {
  local private=$1 public=$2 label=$3
  local actual_type actual_key expected_type expected_key _
  if ! ssh-keygen -y -P '' -f "$private" >"$private.pub"; then
    echo "Invalid $label private key; existing keys were not changed" >&2
    return 1
  fi
  read -r actual_type actual_key _ <"$private.pub"
  read -r expected_type expected_key _ <"$public"
  if [[ $actual_type != ssh-ed25519 || "$actual_type $actual_key" != "$expected_type $expected_key" ]]; then
    echo "$label key does not match its repository public key; existing keys were not changed" >&2
    return 1
  fi
}

# Bootstrap only the machine's server identity.
sops -d --extract '["data"]' "$core/$host.yaml" >"$work/host-key"
validate_key "$work/host-key" "$core/$host.pub" host
if [[ -n $remote ]]; then
  candidate=$(ssh -- "$remote" 'mktemp -d /tmp/garden-hostkey.XXXXXXXX')
  [[ $candidate =~ ^/tmp/garden-hostkey\.[a-zA-Z0-9]{8}$ ]] || exit 1
  remote_staged=$candidate
  scp -- "$work/host-key" "$work/host-key.pub" "$remote:$remote_staged/"
  ssh -t -- "$remote" "sudo install -d -m 755 /etc/ssh &&
    sudo install -m 600 '$remote_staged/host-key' /etc/ssh/ssh_host_ed25519_key &&
    sudo install -m 644 '$remote_staged/host-key.pub' /etc/ssh/ssh_host_ed25519_key.pub &&
    sudo install -d -m 755 -o \"\$(id -un)\" -g users \"/nix/var/nix/profiles/per-user/\$(id -un)\""
  exit 0
fi
sudo -v

sudo install -d -m 755 /etc/ssh
if sudo test -d /etc/ssh/ssh_host_ed25519_key || sudo test -d /etc/ssh/ssh_host_ed25519_key.pub; then
  echo "A key destination is a directory; refusing to replace it" >&2
  exit 1
fi

# Stage on each destination filesystem so replacement is an atomic rename.
host_staged=$(sudo mktemp -d /etc/ssh/.bootstrap-ssh.XXXXXX)
sudo install -m 600 "$work/host-key" "$host_staged/ssh_host_ed25519_key"
sudo install -m 644 "$core/$host.pub" "$host_staged/ssh_host_ed25519_key.pub"

sudo mv -f -- "$host_staged/ssh_host_ed25519_key.pub" /etc/ssh/ssh_host_ed25519_key.pub
sudo mv -f -- "$host_staged/ssh_host_ed25519_key" /etc/ssh/ssh_host_ed25519_key
echo "SSH host key validated and installed"
