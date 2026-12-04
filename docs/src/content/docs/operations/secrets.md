---
title: Secrets
description: SSH host escrow and per-device Home Manager decryption.
---

System SOPS uses the machine's SSH host key. On devices with Home Manager secrets it installs one
native age identity for Johnson at `/run/secrets/johnson-home-age` (0400). The device can decrypt
only user files addressed to that age recipient. Operator OpenPGP provides recovery. Service-secret
recipients are defined separately in `.sops.yaml`.

`nix run .#bootstrap -- <host>` restores an escrowed machine identity locally. Add a second
argument, `<user@target>`, to restore it remotely over an authenticated SSH connection. Both
validate the host key before installation. Johnson logs in with an independently authorized YubiKey.
See the repository guide `docs/SOPS.md` for the recipient matrix, new-device enrollment, validation
and rollback.
