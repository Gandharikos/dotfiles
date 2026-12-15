{
  config,
  self,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.atuin;
  inherit (lib.options) mkEnableOption;
  inherit (lib.modules) mkIf mkMerge;
  inherit (lib.meta) getExe getExe';
  inherit (config.home) homeDirectory;
  inherit (pkgs.stdenv.hostPlatform) isLinux isDarwin;
  atuin' = getExe pkgs.atuin;
  cat' = getExe' pkgs.coreutils "cat";
  mkdir' = getExe' pkgs.coreutils "mkdir";
  rm' = getExe' pkgs.coreutils "rm";
  syncAddress = config.programs.atuin.settings.sync_address;
  atuinAutoLoginScript = pkgs.writeShellScript "atuin-auto-login.sh" ''
    #!/usr/bin/env bash
    set -euo pipefail
    DATA_DIR="${homeDirectory}/.local/share/atuin"
    SESSION_FILE="$DATA_DIR/session"
    MARKER_FILE="$DATA_DIR/.auto-login-target"
    EXPECTED_USER="$(${cat'} ${config.sops.secrets.atuin_name.path})"
    EXPECTED_TARGET="${syncAddress}|$EXPECTED_USER"

    if [ -e "$SESSION_FILE" ] && [ -e "$MARKER_FILE" ] && [ "$(${cat'} "$MARKER_FILE")" = "$EXPECTED_TARGET" ]; then
      echo "atuin session already matches $EXPECTED_TARGET"
      exit 0
    fi

    ${mkdir'} -p "$DATA_DIR"
    if [ -e "$SESSION_FILE" ]; then
      echo "Removing stale atuin session before re-login"
      ${rm'} -f "$SESSION_FILE"
    fi

    echo "Logging into atuin (${syncAddress})"
    ${atuin'} login \
      -u "$EXPECTED_USER" \
      -p "$(${cat'} ${config.sops.secrets.atuin_password.path})" \
      -k "$(${cat'} ${config.sops.secrets.atuin_keys.path})"
    printf '%s\n' "$EXPECTED_TARGET" > "$MARKER_FILE"
  '';
in
{
  options.my.atuin = {
    autoLogin = mkEnableOption "atuin auto login";
  };

  config = mkIf (cfg.enable && cfg.autoLogin) (mkMerge [
    {
      sops.secrets = lib.genAttrs [ "atuin_name" "atuin_password" "atuin_keys" ] (_: {
        sopsFile = "${self}/secrets/${config.my.name}/credentials/atuin.yaml";
      });
    }
    (mkIf isDarwin {
      launchd.agents.atuin-auto-login = {
        enable = true;
        config = {
          ProgramArguments = [ "${atuinAutoLoginScript}" ];
          RunAtLoad = true;
          KeepAlive = false;
          Requires = [
            "org.nix-community.home.sops-nix"
            "org.nix-community.home.atuin-daemon"
          ];
          ProcessType = "Background";
        };
      };
    })
    (mkIf isLinux {
      systemd.user.services.atuin-auto-login = {
        Unit = {
          Description = "automatic atuin login";
          Requires = [
            "sops-nix.service"
            "atuin-daemon.service"
          ];
        };

        Service = {
          Type = "oneshot";
          ExecStart = "${atuinAutoLoginScript}";
          Restart = "on-failure";
        };

        Install = {
          WantedBy = [ "default.target" ];
        };
      };
    })
  ]);
}
