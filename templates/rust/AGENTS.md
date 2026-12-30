# Repository Guidelines

- Enter the reproducible toolchain via `nix develop` (or `direnv`) before running Cargo commands.
- Run `just check` for fast local verification and `nix flake check` for full sandboxed parity with
  CI.
- Run `just fmt` (or `nix fmt`) to format Rust, TOML, and Nix files.
- Keep `unsafe_code` forbidden and treat Clippy and Rustdoc warnings as errors.
- Keep `Cargo.lock` and `deny.toml` updated when adding dependencies; avoid unused dependencies
  (`cargo machete`).
