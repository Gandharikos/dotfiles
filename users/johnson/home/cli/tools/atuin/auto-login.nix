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
  inherit (lib.modules) mkIf;
  inherit (lib.meta) getExe getExe';
  inherit (config.home) homeDirectory;
  atuin' = getExe pkgs.atuin;
  cat' = getExe' pkgs.coreutils "cat";
  mkdir' = getExe' pkgs.coreutils "mkdir";
  syncAddress = config.programs.atuin.settings.sync_address;
  nameSecret = config.sops.secrets.atuin_name.path;
  passwordSecret = config.sops.secrets.atuin_password.path;
  keysSecret = config.sops.secrets.atuin_keys.path;
  atuinAutoLoginScript = pkgs.writeShellScript "atuin-auto-login.sh" ''
    #!/usr/bin/env bash
    set -euo pipefail
    if [ ! -f ${nameSecret} ] || [ ! -f ${passwordSecret} ] || [ ! -f ${keysSecret} ]; then
      echo "atuin auto-login skipped: sops secrets not present"
      exit 0
    fi

    DATA_DIR="${homeDirectory}/.local/share/atuin"
    MARKER_FILE="$DATA_DIR/.auto-login-target"
    EXPECTED_USER="$(${cat'} ${nameSecret})"
    EXPECTED_TARGET="${syncAddress}|$EXPECTED_USER"

    if [ -e "$MARKER_FILE" ] && [ "$(${cat'} "$MARKER_FILE")" = "$EXPECTED_TARGET" ]; then
      exit 0
    fi

    ${mkdir'} -p "$DATA_DIR"
    echo "Logging into atuin (${syncAddress})"
    ${atuin'} logout >/dev/null 2>&1 || true
    if ${atuin'} login \
      -u "$EXPECTED_USER" \
      -p "$(${cat'} ${passwordSecret})" \
      -k "$(${cat'} ${keysSecret})"; then
      printf '%s\n' "$EXPECTED_TARGET" > "$MARKER_FILE"
    else
      echo "warning: atuin auto-login failed; will retry on next switch" >&2
    fi
  '';
in
{
  options.my.atuin = {
    autoLogin = mkEnableOption "atuin auto login";
  };

  config = mkIf (cfg.enable && cfg.autoLogin) {
    sops.secrets = lib.genAttrs [ "atuin_name" "atuin_password" "atuin_keys" ] (_: {
      sopsFile = "${self}/secrets/${config.my.name}/credentials/atuin.yaml";
    });

    home.activation.atuinAutoLogin = lib.hm.dag.entryAfter [ "sops-nix" "writeBoundary" ] ''
      ${atuinAutoLoginScript}
    '';
  };
}
