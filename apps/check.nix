{
  perSystem =
    {
      config,
      mkApp,
      pkgs,
      ...
    }:
    {
      apps.check = mkApp {
        name = "check";
        description = "Check the dotfiles flake and run unit regressions";
        runtimeInputs = [
          pkgs.deadnix
          pkgs.nix
          pkgs.statix
        ];
        text = ''
          if [[ ''${1:-} == --help || ''${1:-} == -h ]]; then
            echo 'Usage: check [NIX-FLAKE-CHECK-ARG...]'
            exit 0
          fi
          cd -- "''${FLAKE:-.}"
          nix flake check --option allow-import-from-derivation false "$@" .
          statix check .
          deadnix --fail .
          FLAKE=. exec ${config.apps.regression.program} unit
        '';
      };
    };
}
