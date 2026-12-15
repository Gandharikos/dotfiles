_: {
  nixpkgs-fixes = _final: prev: {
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
  };
}
