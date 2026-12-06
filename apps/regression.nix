{
  perSystem =
    { mkApp, pkgs, ... }:
    {
      apps.regression = mkApp {
        name = "regression";
        description = "Run dotfiles regression tests in the pinned test shell";
        runtimeInputs = [ pkgs.nix ];
        text = ''
          if [[ ''${1:-} == --help || ''${1:-} == -h ]]; then
            echo 'Usage: regression [unit|config|integration]'
            exit 0
          fi
          cd -- "''${FLAKE:-.}"
          exec nix develop .#tests --command bash tests/run-tests.sh "$@"
        '';
      };
    };
}
