{
  perSystem =
    { mkApp, pkgs, ... }:
    {
      apps.bootstrap = mkApp {
        name = "bootstrap";
        description = "Restore a dotfiles SSH host key locally or on an authenticated SSH target";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.openssh
          pkgs.sops
        ];
        text = ''
          usage() { echo 'Usage: bootstrap [HOST [[USER@]TARGET]]'; }
          case "''${1:-}" in
            -h|--help) usage; exit 0 ;;
          esac
          if (( $# > 2 )); then usage >&2; exit 2; fi
          user=$(id -un)
          host=''${1-$(hostname -s)}
          remote=()
          if (( $# == 2 )); then
            target=$2
            if [[ $target != *@* ]]; then target="$user@$target"; fi
            remote=("$target")
          fi
          exec ${pkgs.bash}/bin/bash ${../scripts/bootstrap-ssh-keys.sh} \
            "''${FLAKE:-.}/secrets/$user/core" "$host" "''${remote[@]}"
        '';
      };
    };
}
