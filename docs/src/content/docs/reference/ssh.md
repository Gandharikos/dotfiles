---
title: SSH
description: SSH and YubiKey FIDO2 notes.
---

Garden authorizes Johnson's three existing YubiKey-backed FIDO2 public keys independently.

## Enable SSH

In a host configuration:

```nix
{
  home-manager.users.johnson.my.ssh = {
    enable = true;
    enableFido2 = true;
  };
}
```

Inside a Home Manager module, use `my.ssh` directly. The shared options live in
`users/johnson/home/cli/security/ssh.nix`; personal hosts and keys live in
`users/johnson/home/ssh-hosts.nix`.

When FIDO2 is enabled, the client selects existing key handles by label. On operator machines each
handle must match its tracked public key. Hardware is only needed on the client.

## Verify

```bash
ssh -G github.com | grep identityfile
ssh -T git@github.com
```

## Generate FIDO2 Keys

```bash
ssh-keygen -t ed25519-sk -O resident -O verify-required -C "johnson@mimir" -f ~/.ssh/id_mimir
```

For the full operational guide, see `docs/SSH_CONFIG.md`.
