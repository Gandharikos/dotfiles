{
  perSystem =
    { mkApp, pkgs, ... }:
    {
      apps.deploy = mkApp {
        name = "deploy";
        description = "Deploy a dotfiles NixOS host over SSH";
        runtimeInputs = [
          pkgs.nixos-rebuild-ng
          pkgs.openssh
        ];
        text = ''
          usage() { echo 'Usage: deploy HOST [ACTION [NIXOS-REBUILD-ARG...]]'; }
          case "''${1:-}" in
            -h|--help) usage; exit 0 ;;
            ""|-*) usage >&2; exit 2 ;;
          esac
          host=$1
          shift
          action=''${1:-switch}
          if (( $# )); then shift; fi
          exec ${pkgs.bash}/bin/bash ${../scripts/deploy-nixos.sh} "''${FLAKE:-.}#$host" "$host" "$action" "$@"
        '';
      };
    };
}
