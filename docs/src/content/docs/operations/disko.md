---
title: Disko
description: Declarative disk management notes.
---

Disk layouts are declared through Disko modules under `hosts/common/disko/` and host-specific
imports.

## Install Flow

1. Boot a NixOS installer.
2. Load the host disk configuration.
3. Run Disko to partition and mount filesystems.
4. Generate hardware configuration without filesystem entries.
5. Install using the host flake output.

## Useful Commands

Run Disko through the development shell command:

```bash
disko --mode disko --flake .#<host>
```

The first argument selects the host configuration. **Without an SSH target, installation runs on
this machine.** Both forms can erase disks: verify the target machine and disk IDs before running.

```bash
nix run .#install -- <host>               # on the target Linux installer
nix run .#install -- <host> <ssh-target>  # from a management machine
```

Local installation runs the flake-pinned `disko-install` with sudo and writes EFI boot entries. Put
`--` after `<host>` to pass local Disko options. Remote installation runs pinned `nixos-anywhere`
with `--copy-host-keys --build-on auto`; pass its options after `<ssh-target>`. Both select
`${FLAKE:-.}#<host>`. `just disko <host>` and `just install <host> <ssh-target>` remain shortcuts.

For older step-by-step notes, see `docs/DISKO.md`.
