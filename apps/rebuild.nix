{
  perSystem =
    {
      mkApp,
      pkgs,
      inputs',
      ...
    }:
    let
      darwin = pkgs.stdenv.hostPlatform.isDarwin;
    in
    {
      apps.rebuild = mkApp {
        name = "rebuild";
        description = "Rebuild or roll back the local dotfiles system";
        runtimeInputs = pkgs.lib.optional (!darwin) pkgs.nixos-rebuild-ng;
        text = ''
          usage() {
            echo 'Usage: rebuild ${
              if darwin then "switch" else "{switch|boot|test}"
            } [HOST] [ARG...] | rebuild rollback [ARG...]'
          }
          goal=''${1:-}
          case "$goal" in
            -h|--help) usage; exit 0 ;;
            ${if darwin then "switch" else "switch|boot|test"}|rollback) shift ;;
            *) usage >&2; exit 2 ;;
          esac
          if [[ ''${1:-} == --help || ''${1:-} == -h ]]; then usage; exit 0; fi
          if [[ $goal == rollback ]]; then
            args=(switch --rollback)
          else
            if [[ $# -gt 0 && $1 != -* ]]; then
              host=$1
              shift
            else
              host=$(hostname -s)
            fi
            args=("$goal" --flake "''${FLAKE:-.}#$host")
          fi
        ''
        + (
          if darwin then
            ''
              if [[ -x /run/current-system/sw/bin/darwin-rebuild ]]; then
                darwin_rebuild=/run/current-system/sw/bin/darwin-rebuild
              else
                darwin_rebuild=${pkgs.lib.getExe' inputs'.darwin.packages.darwin-rebuild "darwin-rebuild"}
              fi
              exec sudo --preserve-env=NIX_CONFIG "$darwin_rebuild" "''${args[@]}" "$@"
            ''
          else
            ''
              exec nixos-rebuild "''${args[@]}" --elevate run0 --no-reexec "$@"
            ''
        );
      };
    };
}
