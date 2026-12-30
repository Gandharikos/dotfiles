{
  description = "A batteries-included Rust project template";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    advisory-db = {
      url = "github:rustsec/advisory-db";
      flake = false;
    };

    crane.url = "github:ipetkov/crane";

    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      advisory-db,
      crane,
      git-hooks,
      rust-overlay,
      ...
    }:
    let
      supportedSystems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-darwin"
        "x86_64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
      cargoToml = builtins.fromTOML (builtins.readFile ./Cargo.toml);
      projects = forAllSystems (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ (import rust-overlay) ];
          };
          inherit (pkgs) lib;
          toolchainFor = p: p.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml;
          rustToolchain = toolchainFor pkgs;
          craneLib = (crane.mkLib pkgs).overrideToolchain toolchainFor;
          unfilteredRoot = ./.;
          src = lib.cleanSourceWith {
            src = unfilteredRoot;
            filter =
              path: type:
              (craneLib.filterCargoSources path type)
              || (builtins.baseNameOf path == "clippy.toml")
              || (builtins.baseNameOf path == "rustfmt.toml");
          };
          commonArgs = {
            inherit src;
            strictDeps = true;
            buildInputs = lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
              pkgs.libiconv
            ];
          };
          cargoArtifacts = craneLib.buildDepsOnly commonArgs;
          package = craneLib.buildPackage (
            commonArgs
            // {
              inherit cargoArtifacts;
              doCheck = false;
            }
          );
          preCommitCheck = git-hooks.lib.${system}.run {
            src = unfilteredRoot;
            hooks = {
              check-added-large-files.enable = true;
              check-case-conflicts.enable = true;
              check-merge-conflicts.enable = true;
              clippy = {
                enable = true;
                package = rustToolchain;
                stages = [ "pre-push" ];
              };
              deadnix.enable = true;
              end-of-file-fixer.enable = true;
              mixed-line-endings.enable = true;
              nixfmt.enable = true;
              rustfmt = {
                enable = true;
                package = rustToolchain;
              };
              statix.enable = true;
              taplo.enable = true;
              trim-trailing-whitespace.enable = true;
              typos.enable = true;
            };
          };
        in
        {
          inherit
            cargoArtifacts
            craneLib
            package
            pkgs
            preCommitCheck
            rustToolchain
            src
            ;

          audit = craneLib.cargoAudit {
            src = unfilteredRoot;
            inherit advisory-db;
          };
          clippy = craneLib.cargoClippy (
            commonArgs
            // {
              inherit cargoArtifacts;
              cargoClippyExtraArgs = "--all-targets --all-features -- --deny warnings";
            }
          );
          deny = craneLib.cargoDeny {
            src = unfilteredRoot;
          };
          doc = craneLib.cargoDoc (
            commonArgs
            // {
              inherit cargoArtifacts;
              cargoDocExtraArgs = "--no-deps --all-features";
              env.RUSTDOCFLAGS = "--deny warnings";
            }
          );
          doc-tests = craneLib.cargoDocTest (
            commonArgs
            // {
              inherit cargoArtifacts;
            }
          );
          format = craneLib.cargoFmt { inherit src; };
          machete =
            pkgs.runCommand "${cargoToml.package.name}-machete"
              {
                nativeBuildInputs = [ pkgs.cargo-machete ];
              }
              ''
                cargo-machete ${src}
                touch "$out"
              '';
          nextest = craneLib.cargoNextest (
            commonArgs
            // {
              inherit cargoArtifacts;
              partitions = 1;
              partitionType = "count";
              cargoNextestExtraArgs = "--no-tests=pass";
            }
          );
        }
      );
    in
    {
      packages = forAllSystems (
        system:
        let
          project = projects.${system};
        in
        {
          sample-rust = project.package;
          default = project.package;
        }
      );

      apps = forAllSystems (system: {
        default = {
          type = "app";
          program = "${self.packages.${system}.default}/bin/${cargoToml.package.name}";
          meta.description = "Run the Rust application";
        };
      });

      checks = forAllSystems (
        system:
        let
          project = projects.${system};
        in
        {
          inherit (project)
            audit
            clippy
            deny
            doc
            doc-tests
            format
            machete
            nextest
            package
            ;
          pre-commit-check = project.preCommitCheck;
        }
      );

      devShells = forAllSystems (
        system:
        let
          project = projects.${system};
          inherit (project) pkgs;
          inherit (pkgs) lib;
        in
        {
          default = project.craneLib.devShell {
            checks = self.checks.${system};

            packages =
              project.preCommitCheck.enabledPackages
              ++ [
                pkgs.bacon
                pkgs.cargo-audit
                pkgs.cargo-deny
                pkgs.cargo-edit
                pkgs.cargo-expand
                pkgs.cargo-llvm-cov
                pkgs.cargo-machete
                pkgs.cargo-nextest
                pkgs.just
                pkgs.taplo
              ]
              ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
                pkgs.clang
                pkgs.mold
              ];

            env = {
              RUST_SRC_PATH = "${project.rustToolchain}/lib/rustlib/src/rust/library";
            }
            // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
              CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER = "${pkgs.clang}/bin/clang";
              CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_RUSTFLAGS = "-C link-arg=-fuse-ld=${pkgs.mold}/bin/mold";
              CARGO_TARGET_AARCH64_UNKNOWN_LINUX_GNU_LINKER = "${pkgs.clang}/bin/clang";
              CARGO_TARGET_AARCH64_UNKNOWN_LINUX_GNU_RUSTFLAGS = "-C link-arg=-fuse-ld=${pkgs.mold}/bin/mold";
            };

            shellHook = ''
              ${project.preCommitCheck.shellHook}
              echo "Rust $(rustc --version | cut -d' ' -f2) development environment"
              echo "Run 'just check' to format, lint, audit, and test the project."
            '';
          };
        }
      );

      formatter = forAllSystems (
        system:
        let
          project = projects.${system};
          inherit (project.preCommitCheck.config) package configFile;
        in
        project.pkgs.writeShellScriptBin "sample-rust-format" ''
          exec ${project.pkgs.lib.getExe package} run --all-files --config ${configFile}
        ''
      );
    };
}
