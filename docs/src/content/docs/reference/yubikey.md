---
title: YubiKey
description: Hardware-backed authentication notes.
---

YubiKeys are used for OpenPGP, SSH FIDO2 keys, sudo authentication, LUKS2, and age recovery
workflows.

## Local PAM authentication on NixOS

`dot.security.u2f.enable` defaults to `dot.device.capabilities.yubikey`. Hosts may disable PAM U2F
while keeping YubiKey tools, or enable it for a compatible non-Yubico key. When enabled, Home
Manager installs Johnson's SOPS-managed mapping at `~/.config/Yubico/u2f_keys`. The PAM control
stays `sufficient`; this does not require a second factor or change SSH key enrollment or LUKS
unlock.

## OpenPGP

Inspect card state:

```bash
gpg --card-status
```

Manage card settings:

```bash
gpg --card-edit
```

## FIDO2 PIN

```bash
ykman fido access change-pin
```

## SSH Key

```bash
ssh-keygen -t ed25519-sk -N "" -C "johnson@mimir" -f ~/.ssh/id_mimir
```

## LUKS2

```bash
sudo systemd-cryptenroll --fido2-device=auto /dev/<device>
```

For the original compact notes, see `docs/YUBIKEY.md`.
