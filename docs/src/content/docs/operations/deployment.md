---
title: Deployment
description: Build, switch, and remote deployment commands.
---

Run the project apps from the dotfiles checkout. Direct `nix run` commands need `nix-command`,
`flakes`, and `pipe-operators` enabled; the `just` shortcuts set these features for you.

## Build Without Activation

Use the appropriate platform output:

```bash
nix build --no-link .#nixosConfigurations.<host>.config.system.build.toplevel
nix build --no-link .#darwinConfigurations.<host>.system
```

## Local Rebuilds

```bash
nix run .#rebuild -- switch <host>
nix run .#rebuild -- boot <host>   # NixOS only
nix run .#rebuild -- test <host>   # NixOS only
nix run .#rebuild -- rollback
```

`switch`, `boot`, and `test` default to the local short hostname; set `FLAKE` to override the flake
reference. `rollback` uses the local system profile instead. Existing `just switch`, `just boot`,
`just test`, and `just rollback` shortcuts forward additional rebuild arguments unchanged.

On NixOS, `just test` builds and activates the configuration temporarily without making it the boot
default. It can restart services and interrupt networking: it is not a build-only check. Build and
review the changes first, then follow the network recovery gates before a network-related
activation. Use the Darwin build command above for build-only validation on macOS.

## Home Manager and existing Git settings

Home Manager manages `$XDG_CONFIG_HOME/git/config` and leaves `~/.gitconfig` alone. Git reads both
global files; for single-valued settings the latter takes precedence. If a managed setting appears
ineffective, inspect its origin locally (e.g. `git config --show-origin --get core.editor`) and
reconcile the conflicting entry rather than deleting the file during activation.

## Darwin Host Profiles

`tyr` uses the desktop profile with GUI configuration, Karabiner keyboard remapping, and the
Tokyonight theme. The minimal profile is disabled, so the full Home Manager defaults and Homebrew
package lists, automatic upgrades and `zap` cleanup apply on its next activation.

For a minimal host, `dot.profiles.minimal.enable = true` omits development environments and optional
tools. GUI configuration and keyboard remapping are separate settings; macOS itself, Remote Login
and Screen Sharing are not disabled by `dot.profiles.graphical.enable = false`.

On minimal Darwin hosts, the shared Homebrew module contributes no formulae or casks and disables
activation-time upgrades and cleanup. Homebrew and its pinned taps remain available. Existing
applications and their data are intentionally retained; this is not an uninstall or disk-cleanup
operation. Other modules can still add Homebrew packages. Non-minimal hosts retain their existing
package lists, upgrades and `zap` cleanup policy.

Build before activation:

```bash
nix --extra-experimental-features pipe-operators build --no-link .#darwinConfigurations.tyr.system
```

Restoring the desktop profile does not change `tyr`'s Tailscale role or advertised subnet. They are
not proof of deployment or successful remote forwarding. Review the generated activation and
preserve a recovery path before switching a headless host.

## Karabiner Keyboard Scope

Karabiner requires a writable `~/.config/karabiner/karabiner.json` to save safely. Home Manager
installs the generated JSON as a regular, user-owned file with mode `0600`, using an atomic
replacement after link activation, rather than a symlink into the read-only Nix store. GUI edits
work between rebuilds; each Home Manager activation reapplies the Nix settings. Keep permanent
mapping changes in Nix. Do not recreate the old `xdg.configFile` declaration for this path.

Karabiner's shared configuration is defined in `modules/darwin/karabiner/config.nix`; the module in
`modules/darwin/karabiner/default.nix` serializes it to JSON for Home Manager.
`dot.services.karabiner.configFile` now expects a Nix function accepting `devices`, not a JSON file.

Every complex-modification manipulator is restricted to the built-in keyboard or an explicitly
listed external keyboard. Existing Tab-layer conditions remain in effect. Other external keyboards
do not receive these mappings. This is a remapping filter, not a promise that Karabiner never opens
other devices.

`hosts/eir/config.nix` registers the currently detected HHKB Hybrid Bluetooth identity:

```nix
dot.services.karabiner.devices = [
  { vendorId = 1278; productId = 33; }
];
```

The default list is empty (built-in keyboards only). Obtain IDs from Karabiner-EventViewer or
`karabiner_cli --list-connected-devices`; add another entry if USB reports different IDs. Matching
uses vendor/product IDs, so another keyboard with the same IDs also matches.

Caps Lock and left Control share one helper: Ctrl immediately on press, Esc on solitary release
within 150 ms. Command/Option swaps, chords, punctuation and Tab-layer mappings are unchanged.

Validate without activation:

```bash
nix eval --impure --json --file tests/karabiner.nix
nix --extra-experimental-features pipe-operators build --no-link .#darwinConfigurations.eir.system
```

After switching, verify both keyboards with EventViewer and check that an unlisted external keyboard
remains unmapped. Repository evaluation does not prove that the running configuration has been
updated.

## Loki MicroVM on ymir

Loki explicitly enables `dot.profiles.microvm.enable` for its minimal guest policy. This is not
inferred from virtual hardware: general-purpose cloud guests do not inherit its boot, networking or
security settings. The `microvm.*` options still describe the VM itself.

`loki` is the stateless eBPF-learning MicroVM formerly named `mimir`. The old loki laptop
configuration has been removed. The VM retains its QEMU settings, machine ID, MAC, read-only store
share, and `127.0.0.1:10022` SSH forwarding. It is not a direct CI deployment target.

After a separately approved ymir activation, `just vm` defaults to loki and starts
`install-microvm-loki.service` followed by `microvm@loki.service`. Auto-start remains disabled. Run
`ssh loki` on ymir to reach the guest. There is no `mimir` host or SSH alias compatibility entry.
Before starting the renamed guest, ensure the old `microvm@mimir.service` is stopped: the two names
must not run together because they share the same identity and forwarded port. Repository edits do
not stop the old VM, rename runtime state directories, or delete VM data.

The retired laptop's `secrets/johnson/core/loki.yaml`, `loki.pub`, and SOPS recipient remain for
recovery only; they are not assigned to the MicroVM. Do not use them to bootstrap the new guest's
SSH host identity. The YubiKey named `mimir` and the Grafana Loki service are unrelated and
unchanged.

## Remote Deployment

```bash
nix run .#deploy -- <host> [action] [nixos-rebuild arguments...]
# Equivalent shortcut:
just deploy <host>
```

`host` is both the NixOS configuration name and the SSH destination. The default action is `switch`;
use `test` for temporary activation. Set `BUILD_HOST` to build on a different machine, or `FLAKE` to
deploy a different flake reference (default: `.`). The app compares `/run/current-system` on the
remote before and after the rebuild and prints a closure diff if it changed. Exit `4` with a
completion warning means `nixos-rebuild` succeeded but the post-deployment SSH query could not
verify the active closure. Reconnect and check before retrying. GitHub's Deploy workflow runs the
checks on the same revision before invoking this app.

## Checks

```bash
nix run .#check
# Equivalent shortcut:
just check
```

This runs `nix flake check` with import-from-derivation disabled, `statix check .` if Statix is on
`PATH`, then the default regression suite in the pinned test shell. Extra arguments are passed only
to `nix flake check`. To check a different local checkout, set `FLAKE` to its directory.
`nix flake check` also includes the Python script regressions as a sandboxed check.

Run regressions separately:

```bash
nix run .#regression  # defaults to unit; equivalent to just regression
```

The pinned `tests` development shell supplies Python with PyYAML, Bash, jq, OpenSSH and Nix. The
default suite runs mocked Python tests and Nix configuration assertions for networking, WSL, proxy
backends/profiles and storage. It does not decrypt real secrets, activate configurations or restart
services. The three real sing-box/converter tests are explicitly skipped in this mode. Nix may still
fetch locked inputs or tools.

For the real-core/converter tests, isolated routing checks and backup preparation fixtures:

```bash
nix run .#regression -- integration
```

Integration mode currently requires x86_64 Linux. It builds the pinned binaries and backup fixture,
and uses an unprivileged user/network namespace for routing tests. It does not alter host routes or
live service data; disabled user namespaces cause a test failure rather than a silent skip. The
provider-seed test remains a separate fixture requiring a built seed-program argument.

CI runs flake checks and default regressions for pull requests and main-branch changes to Nix,
Python, shell scripts, config data and the justfile. Relevant changes are not skipped based on
commit-message prefixes.

## Formatting

```bash
just fmt
```

The formatter is defined by the flake and should be run before committing Nix changes.
