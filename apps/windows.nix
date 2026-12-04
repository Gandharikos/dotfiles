{
  perSystem =
    { mkApp, pkgs, ... }:
    {
      apps = pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        windows = mkApp {
          name = "windows";
          description = "Open, inspect, or gracefully stop the Windows 11 libvirt guest";
          runtimeInputs = [
            pkgs.libvirt
            pkgs.virt-viewer
            pkgs.coreutils
          ];
          text = ''
            usage() { echo 'Usage: windows [open | status | stop [TIMEOUT_SECONDS]]'; }
            action=''${1-open}
            if (( $# )); then shift; fi
            case "$action" in
              -h|--help) usage; exit 0 ;;
              open|status) if (( $# )); then usage >&2; exit 2; fi ;;
              stop) if (( $# > 1 )); then usage >&2; exit 2; fi ;;
              *) usage >&2; exit 2 ;;
            esac
            if [[ $action == open ]]; then
              set -- --attach --reconnect --full-screen --auto-resize=always \
                --hotkeys=toggle-fullscreen=shift+f11,release-cursor=ctrl+alt
            fi
            exec ${pkgs.bash}/bin/bash ${../scripts/libvirt-guest.sh} qemu:///system windows11 "$action" "$@"
          '';
        };
      };
    };
}
