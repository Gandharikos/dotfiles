---
title: Desktop
description: Desktop stack and visual configuration.
---

The desktop layer is Wayland-first and centered around reusable Home Manager and NixOS modules.

## VSCodium extensions

Home Manager links `~/.vscode-oss/extensions` to the extensions declared in
`users/johnson/home/gui/editors/vscode.nix`. Leave an existing managed symlink in place during
rebuilds. If the first activation reports that a local extensions directory already exists, close
VSCodium, move that directory to an unused backup path, and retry. Add any extensions you want to
keep to the Nix list; do not copy them into the read-only link target.

## Window Managers

- Hyprland
- Niri
- COSMIC-related modules where useful

Window manager configuration lives under:

```text
users/johnson/home/gui/desktop/wayland/wms/
modules/nixos/gui/desktop/wayland/wms/
```

## AeroSpace on macOS

`eir` uses Rex as its terminal launcher and Google Chrome as its browser launcher. Both apps must
already be installed on macOS; launchers resolve their bundle IDs rather than a version-specific
application name. AeroSpace's terminal shortcut uses the configured terminal command, and newly
detected Rex and Chrome windows go to workspace 1. Rex windows are explicitly set to tiling:
AeroSpace can classify its standard window as a dialog and otherwise leave it floating. Existing
windows are not changed by editing or reloading the configuration; use
`aerospace layout --window-id <id> tiling` to restore an existing Rex window. `TERMINAL` and
`BROWSER` point to launch scripts that forward arguments to `open -b`; Rex launch arguments are
macOS open targets, not terminal `-e` commands. The Rex CLI remains available separately. macOS
default-browser associations are not overwritten by this configuration; select Chrome in System
Settings if needed.

`tyr` keeps Ghostty as its default terminal. On macOS, the terminal command uses
`/usr/bin/open -n -b com.mitchellh.ghostty` to open the Homebrew app, avoiding the GTK/Wayland build
dependencies of `pkgs.ghostty`. Linux retains the Nix-packaged Ghostty command and its `+new-window`
argument.

The Darwin AeroSpace module corrects a path bug in the pinned Home Manager module: stripping the
home directory from `xdg.configHome` leaves a leading slash, which Putter interprets as a root path
such as `/.config/aerospace/aerospace.toml`. The local target override keeps the configuration under
the configured XDG directory without changing its generated contents or reload hook. Putter remains
enabled; no root-directory permission changes are needed.

Validate application defaults, macOS/Linux Ghostty commands, the default and custom XDG paths, and
XDG-disabled mode:

```sh
nix --extra-experimental-features pipe-operators eval --impure --json \
  --file tests/aerospace.nix
```

## tyr Desktop Inside Rex

`tyr` installs `pkgs.dot.krd`, pinned to the upstream `0.3.0` universal macOS release with a fixed
SHA-256. This is a Nix-packaged binary, not a Homebrew package or an activation-time download. `krd`
requires macOS 14+ on the captured host; Linux can be a viewer through SSH and a terminal supporting
Kitty graphics, but cannot be the captured host. Neither eir nor the Linux hosts install it by
default.

After a separately approved tyr activation, run this from a local Rex pane on eir:

```bash
ssh -t tyr '/run/current-system/sw/bin/krd --mirror --fps 20'
```

The desktop is drawn inside the terminal pane, with keyboard and mouse input sent back over the same
SSH connection. Exit with `Ctrl-\`. No daemon, VNC server, new port, or automatic clipboard sharing
is configured. Test in a plain Rex pane before adding tmux or Zellij. tyr must have an available,
unlocked graphical session; this does not bypass FileVault's preboot unlock.

Screen Recording and Accessibility approvals remain manual and separate from installation. The
[upstream deployment guide](https://github.com/zzjcool/krd/blob/v0.3.0/docs/DEPLOY.md) reports that
on macOS 26+, screen capture launched through SSH needs Screen Recording permission for
`/usr/libexec/sshd-keygen-wrapper`, not just the krd binary. This grants capture access to processes
in that SSH context, so review the scope before enabling it. Reconnect after approval. When launched
from a local GUI terminal, the terminal app needs that permission. Follow the actual permission
prompts for Accessibility; viewing successfully does not prove input control works.

The package ad-hoc signs the binary with upstream's `com.kkrt.macdesk` identifier, without accessing
personal signing certificates or the Keychain. It is not a Developer ID signature or notarization.
Per-binary permissions may need renewed approval after a package upgrade or path change. Do not
modify binaries in the Nix store or automate TCC database edits.

Build and validate without activation or desktop capture:

```bash
nix --extra-experimental-features pipe-operators build --no-link .#krd .#krd.tests.version
nix --extra-experimental-features pipe-operators eval --impure --json --file tests/krd.nix
nix --extra-experimental-features pipe-operators build --no-link .#darwinConfigurations.tyr.system
```

A successful build or version check does not verify remote capture, input permissions, or
performance.

## Shells And Tools

The Wayland desktop includes launchers, idle handling, screenshot tools, desktop shell integrations,
terminals, browsers, editors, and GUI applications.

Important areas:

- `users/johnson/home/gui/desktop/wayland/`
- `users/johnson/home/gui/apps/`
- `users/johnson/home/gui/browsers/`
- `users/johnson/home/gui/terminals/`
- `users/johnson/home/theme/`

## JACK Audio on Linux

GUI-enabled NixOS hosts use PipeWire with PulseAudio and ALSA compatibility. JACK applications must
be launched with `pw-jack <program>`, provided by the configured PipeWire package's `jack` output.
This scopes JACK library overrides to that process instead of setting a global `LD_LIBRARY_PATH`
through the deprecated `services.pipewire.jack.enable` option.

## Fastfetch Startup

Enabling `my.fastfetch.enable` defaults `my.fastfetch.startOnLogin` to true. Bash, Zsh, Fish, and
Nushell run Fastfetch when starting interactively, including macOS and SSH sessions without
`DISPLAY` or a terminal multiplexer. Non-interactive scripts do not run it. Despite the option's
legacy name, this is not limited to login shells. Set `my.fastfetch.startOnLogin = false` to opt
out; the WSL profile keeps that explicit opt-out.

The startup hooks select a built-in ASCII logo inside tmux or Zellij to avoid image-protocol issues.
Other environments, including Rex and Herdr, retain the configured PNG logo. This changes only
automatic startup; manually running `fastfetch` or `fetch` still uses the configured logo.

Fastfetch also lists local IPv4 addresses with their interface names, excluding loopback. It does
not query a public-IP service or restrict results to the default route, which may belong to a VPN or
proxy TUN. Multiple interfaces can produce multiple lines.

## Fastfetch images

Home Manager selects `config/fastfetch/apple_pngs/` on Darwin and `config/fastfetch/pngs/` on Linux,
then builds the images into 512×512 RGBA PNGs, matching the original `Makima_nixos.png` canvas.
Images are scaled proportionally and centered with transparent padding; the source files are not
changed. ImageMagick is only a build dependency. Fastfetch randomly selects a generated image and
displays it 18 rows high with an explicit width of 40 columns. For Kitty graphics, specifying both
dimensions avoids cursor-position queries that can fail during shell startup and leave the image
overlapping the text. It uses Kitty graphics when Kitty, Ghostty, or Rex is enabled and Chafa
otherwise. Chafa options are emitted only for the Chafa mode, so image mode also works with macOS
Fastfetch builds that lack Chafa support.

Existing padding inside an image is retained, so the visible subject may still vary in size.

## Multiplexer Copy Mode

Press `Ctrl+A`, then `v`, to enter Copy Mode in Rex, Herdr, tmux or TUIOS. Rex uses its native Copy
Mode, not a Neovim popup. Reload the running Rex configuration with `rex config reload` after
activating a new Home Manager generation.

The Rex flake input tracks the upstream snapshot channel. Scheduled lock updates check that channel
daily (on its own or with the other inputs). This keeps builds reproducible until an update is
merged and applied; it does not update the separate macOS Rex app. To refresh only Rex locally, run
`nix flake update rex`.

## TUIOS

Non-minimal profiles also install `tuios` for manual use; Herdr remains the default. To auto-start
TUIOS instead, set `my.mux.default = "tuios"` with `my.mux.autoStart = true` (and
`my.tuios.enable = true`). Shells inside TUIOS, tmux, Herdr, Zellij, Rex, SSH or an editor skip the
workspace auto-start hook.

The Home Manager config uses TUIOS's tmux preset and lock mode. In terminal mode ordinary keys reach
the application. Press `Ctrl+A`, then an arrow to focus a pane, `d` to detach, or `v` for copy mode.
Review moves from `Ctrl+A`, `v` to `Ctrl+A`, `[`. Split right/down with the same layout keys as
Herdr: `l`/`j` on QWERTY or `o`/`e` on Colemak. Run `tuios keybinds list` to see the effective
chords; change managed bindings in `users/johnson/home/cli/mux/tuios.nix` rather than the settings
UI.

## Herdr smart quit

`Ctrl+Q` follows the tmux smart-quit behavior: forward the key to foreground Vim/Neovim (including
view/diff variants), otherwise close the current pane. This can terminate a running command or AI
tool; it is not limited to idle shells. Editor save/quit behavior is controlled by its own `Ctrl+Q`
mapping.

The binding in `users/johnson/home/cli/mux/herdr.nix` runs `scripts/herdr-smart-quit.sh`. It targets
the pane captured by Herdr in `HERDR_ACTIVE_PANE_ID`, even if focus changes while the command runs.
Failed queries, empty or malformed process information, and mismatched pane IDs never close a pane.
Only local foreground process names are inspected; an editor running behind SSH or a nested
multiplexer is not detected.

Validate without closing real panes:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover \
  -s tests -p 'test_herdr_smart_quit.py' -v
```

After activating the Home Manager configuration, reload Herdr with `prefix+Ctrl+R`.

## Theme

The active theme modules keep shell, terminal, GTK, Qt, editor, and CLI tools visually consistent.
Theme-specific files live under `users/johnson/home/theme/`.
