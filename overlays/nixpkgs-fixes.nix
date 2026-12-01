{ inputs, ... }:
{
  nixpkgs-fixes = final: prev: {
    pythonPackagesExtensions = (prev.pythonPackagesExtensions or [ ]) ++ [
      (_pythonFinal: pythonPrev: {
        mpv = pythonPrev.mpv.overridePythonAttrs (_old: {
          # python-mpv 1.0.8 has an environment-sensitive concurrency test that
          # fails under Python 3.14 in the Nix build sandbox.
          doCheck = false;
        });
      })
    ];

    # TODO: Recheck both Cabal bounds after the next nixpkgs update. Drop each
    # override once the unpatched package builds with the pinned GHC, then verify:
    # nix --extra-experimental-features pipe-operators build --no-link .#darwinConfigurations.eir.pkgs.hadolint
    haskellPackages = prev.haskellPackages.extend (
      _hsFinal: hsPrev: {
        language-docker = hsPrev.language-docker.overrideAttrs (
          old:
          prev.lib.optionalAttrs (old.version == "16.0.0") {
            # GHC in the pinned nixpkgs ships time-1.14; allow that series
            # without jailbreaking the rest of hadolint's parser dependencies.
            postPatch = (old.postPatch or "") + ''
              substituteInPlace language-docker.cabal \
                --replace-fail '>=1.12.2 && <1.14' '>=1.12.2 && <1.15'
            '';
          }
        );

        spdx = hsPrev.spdx.overrideAttrs (
          old:
          prev.lib.optionalAttrs (old.version == "1.1.0.1") {
            # The release lists Cabal-syntax 3.12 and 3.16 but skips GHC's 3.14.
            postPatch = (old.postPatch or "") + ''
              substituteInPlace spdx.cabal \
                --replace-fail '^>=3.12.1.0 || ^>=3.16.1.0' '^>=3.12.1.0 || ^>=3.14.2.0 || ^>=3.16.1.0'
            '';
          }
        );
      }
    );

    # Broot 1.61.0 declares its own --help in the generated Nu launcher. Nu 0.117
    # reserves that flag, so sourcing the launcher fails during shell startup.
    # Backport Canop/broot#1230's fix here to keep Home Manager's `br` integration unchanged.
    # Remove once nixpkgs ships the fix; verify `br --help` in a fresh Nu session.
    broot = prev.broot.overrideAttrs (
      old:
      prev.lib.optionalAttrs (old.version == "1.61.0") {
        patches = (old.patches or [ ]) ++ [
          (prev.fetchpatch {
            name = "broot-nushell-help.patch";
            url = "https://github.com/Canop/broot/commit/aeef8f2183d1811cb7a65c4cb539d48a10a1037d.patch";
            excludes = [ "CHANGELOG.md" ];
            hash = "sha256-HWrrq7hpEkfuwSEeUtF9G8E1vMg/YRgGj39SrciOknw=";
          })
        ];
      }
    );

    cargo-llvm-cov = prev.cargo-llvm-cov.overrideAttrs (_old: {
      # Tests segfault in the Nix build sandbox with rustc 1.99.0 / llvm 22.
      doCheck = false;
    });

    opencode = prev.opencode.overrideAttrs (
      old:
      prev.lib.optionalAttrs (old.version == "2.2.5") {
        # Backport nixpkgs c399e1b7fb90789e3e032784ef8ad98ba9907169:
        # Bun's dependency output needs separate Linux and Darwin hashes.
        node_modules = old.node_modules.overrideAttrs (_old: {
          outputHash =
            if prev.stdenv.hostPlatform.isLinux then
              "sha256-prx9dX7kUvs/E3zopkaPk5LXh3xJAy5sZeum/W8L7cA="
            else if prev.stdenv.hostPlatform.isDarwin then
              "sha256-dIveiaiPFGSItwLyeMuPDxTE9gpvvnlTCB/+nG24qCc="
            else
              throw "Unsupported OpenCode platform";
        });
      }
    );

    vulkan-validation-layers =
      (final.callPackage (inputs.nixpkgs + "/pkgs/by-name/vu/vulkan-validation-layers/package.nix") { })
      .overrideAttrs
        (old: {
          # 1.4.350.0 defaults UPDATE_DEPS=ON and tries to run git clone during
          # configure, even though nixpkgs already provides the required deps.
          cmakeFlags = (old.cmakeFlags or [ ]) ++ [ "-DUPDATE_DEPS=OFF" ];
        });
  };
}
