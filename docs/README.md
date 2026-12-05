<p align="center">
  <img src="../.assets/nixos_logo.png" alt="NixOS logo" width="120" />
</p>

<h1 align="center">dotfiles</h1>

<p align="center">
  Personal NixOS, nix-darwin, and Home Manager configuration.
  Modular, reproducible, and built around flakes.
</p>

![Desktop screenshot](../.assets/Screenshot_2026-07-04_10-16-06.png-region.png)

## Foreword

This is a personal system configuration. It is useful as a reference, but it is not meant to be
cloned and switched blindly. Host names, disks, secrets, keys, and hardware assumptions are specific
to my machines.

Encrypted secrets are required for most real deployments. Read the docs before reusing any module.

## What's Inside

- NixOS, nix-darwin, WSL, and Home Manager configurations
- Reusable modules for desktop, networking, hardware, security, and services
- SOPS-managed secrets for users, hosts, and self-hosted services
- Declarative disks with Disko and installer-oriented host layouts
- Wayland desktops with Hyprland, Niri, shells, themes, and tools

## Common Commands

Run commands from the repository root.

```bash
nix run .#rebuild -- switch <host>
nix run .#rebuild -- test <host>  # NixOS only
nix run .#deploy -- <host>
nix run .#check
just fmt
```

Each project CLI lives in its own flake-parts module under `apps/` (e.g. `apps/deploy.nix`).
`apps/default.nix` discovers the modules; `apps/util.nix` provides their shared `mkApp` helper.
Reusable scripts stay under `scripts/`. The existing `just` commands remain shortcuts for these
apps. See the [deployment guide](src/content/docs/operations/deployment.md) for arguments and
required Nix features.

On the Linux host with the `windows11` domain in `qemu:///system`:

```bash
nix run .#windows             # open the viewer, starting or resuming the VM if needed
nix run .#windows -- status
nix run .#windows -- stop 60  # graceful shutdown; never forces power off on timeout
```

`just windows`, `just windows-status`, and `just windows-stop [seconds]` remain available.

## Tests

Python tests, shell regression scripts and Nix fixtures live in `tests/`. The entry point is
`tests/run-tests.sh`; `flake/tests.nix` provides the pinned test shell and sandboxed flake check.

```bash
nix run .#regression
nix run .#regression -- integration
```

Integration mode requires an x86_64-linux builder with VM support for the Pingvin Quadlet test. It
also checks real proxy binaries, isolated routing and backup fixtures; it does not activate the host
configuration.

## Chromium Extension Updates

The **Update Chromium extensions** GitHub Action runs daily and supports manual dispatch. It opens a
PR updating extension versions and SHA-256 hashes in
`users/johnson/home/gui/browsers/chromium-extensions.json`. Enable GitHub Actions pull request
creation in repository settings. Review updates before merging; Chrome Web Store download URLs are
mutable. Extensions returning HTTP 204 retain their existing pins with a warning; other download or
validation errors abort the update without writing changes.

To run locally:

```bash
python3 scripts/update-chromium-extensions.py
python3 -m unittest discover -s tests -v
```

## Docs

Please read the [documentation](https://gandharikos.github.io/dotfiles/). This directory contains
repository guides, including:

- [Standalone Neovim: native editing and repository search](nvim.md)
- [AI CLI configuration ownership and migration](ai-cli.md)
- [Network ownership, diagnostics and rollback gates](networking.md)
- [Shared proxy profile](proxy/shared-profile.md)
- [Heimdall gateway deployment record](heimdall/minimal.md)
- [Heimdall full-LAN gateway cutover](heimdall/lan-gateway.md)
- [Heimdall AdGuard Home filtering](heimdall/adguardhome.md)
- [Heimdall restart acceptance and LAN readiness](heimdall/reboot-validation.md)
- [Heimdall's retired Tailnet exit and current role](heimdall/exit-node.md)
- [dae profile and backend boundaries](proxy/dae.md)
- [ymir sing-box deployment](proxy/ymir-sing-box.md)
- [ymir Mihomo alternative](proxy/ymir-mihomo.md)

Keep new and updated human-facing documentation under `docs/`, including this README. Do not add
separate guides to the repository root, `hosts/`, `modules/`, or `config/`. Existing agent
instruction files, template READMEs, and Markdown consumed as runtime configuration retain their
required locations.

## License

See [`LICENSE`](../LICENSE).
