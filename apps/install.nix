{
  perSystem =
    {
      mkApp,
      pkgs,
      inputs',
      ...
    }:
    let
      exe = pkgs.lib.getExe';
    in
    {
      apps.install = mkApp {
        name = "install";
        description = "Install a dotfiles NixOS host locally with Disko or remotely over SSH";
        runtimeInputs = [ ];
        text = ''
          usage() {
            echo 'Usage: install HOST [-- DISKO-ARG...] (installs on this Linux machine)'
            echo '       install HOST SSH-TARGET [NIXOS-ANYWHERE-ARG...]'
          }
          case "''${1:-}" in
            -h|--help) usage; exit 0 ;;
          esac
          if [[ ! ''${1:-} =~ ^[[:alnum:]][[:alnum:]_.-]*$ ]]; then usage >&2; exit 2; fi
          flake="''${FLAKE:-.}#$1"
          shift
          if (( $# )); then
            case "$1" in
              --) shift ;; # Remaining arguments are for local Disko.
              -h|--help) usage; exit 0 ;;
              ""|-*) usage >&2; exit 2 ;;
              *)
                target=$1
                shift
                exec ${exe inputs'.nixos-anywhere.packages.nixos-anywhere "nixos-anywhere"} \
                  --flake "$flake" --copy-host-keys --build-on auto "$@" --target-host "$target"
                ;;
            esac
          fi
        ''
        + (
          if pkgs.stdenv.hostPlatform.isLinux then
            ''
              exec sudo --preserve-env=NIX_CONFIG ${exe inputs'.disko.packages.disko-install "disko-install"} \
                --write-efi-boot-entries --flake "$flake" "$@"
            ''
          else
            ''
              echo 'Local Disko installation requires Linux' >&2
              exit 2
            ''
        );
      };
    };
}
