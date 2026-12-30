# Rust Nix project template

A batteries-included Rust 2024 application with a pinned Nix development environment, Crane builds,
`cargo-nextest`, `cargo-deny`, `cargo-audit`, `cargo-machete`, `mold` linking on Linux, direnv, Git
hooks, and cached multi-platform GitHub Actions. Nix and `rust-toolchain.toml` select the same Rust
toolchain.

## Create a project

With standard Nix flakes:

```console
nix flake init -t ~/.dotfiles#rust
git init
git add .
direnv allow
```

Or interactively with Omnix (renames `sample-rust` and `sample_rust` automatically):

```console
om init ~/.dotfiles#rust -o my-project
```

## Develop

```console
nix develop
just check
just fmt
just test
just cov
just install
just watch
```

The development shell uses `craneLib.devShell` and installs Rust, `rust-analyzer`, `just`, `bacon`,
`cargo-nextest`, `cargo-deny`, `cargo-audit`, `cargo-machete`, `cargo-edit`, `cargo-expand`,
`cargo-llvm-cov`, `taplo`, `mold` (on Linux), and the configured Git hooks.

## Build and run with Nix

```console
nix build
nix run
nix run . -- --version
nix flake check
nix fmt
```

Crane builds dependencies separately from the application, so source-only changes reuse the cached
dependency build. `nix flake check` runs the package build (`doCheck = false` to avoid duplicate
test runs), `cargo-nextest`, doctests, `cargo-clippy`, `cargo-doc`, `cargo-fmt`, `cargo-deny`,
`cargo-audit`, `cargo-machete`, and Git hooks. Add native libraries shared by the package and
development shell to `commonArgs` in `flake.nix`.
