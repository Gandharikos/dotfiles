{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.mux;
  enabled =
    cfg.autoStart
    && (
      (cfg.default == "herdr" && config.my.herdr.enable)
      || (cfg.default == "tuios" && config.my.tuios.enable)
    );
  # One guard for all four shells. Return to the login shell on detach.
  launch = pkgs.writeShellScript "start-terminal-workspace" ''
    [[ -t 0 ]] || exit 0
    for marker in HERDR_ENV HC_TERMINAL_ID TMUX TUIOS_ENV ZELLIJ_SESSION_NAME REX_SESSION \
      SSH_TTY SSH_CONNECTION SSH_CLIENT WSL_DISTRO_NAME INSIDE_EMACS EMACS VIM NVIM \
      INSIDE_PYCHARM ZED_TERMINAL; do
      [[ -z "''${!marker}" ]] || exit 0
    done
    case "$TERM_PROGRAM" in rex|vscode) exit 0 ;; esac
    exec ${lib.getExe pkgs.${cfg.default}}
  '';
in
{
  config = lib.mkIf enabled {
    programs = {
      fish.interactiveShellInit = "${launch}";
      bash.initExtra = ''
        if [[ $- == *i* ]]; then ${launch}; fi
      '';
      zsh.initContent = lib.mkBefore ''
        if [[ -o interactive ]]; then ${launch}; fi
      '';
      nushell.extraConfig = ''
        if $nu.is-interactive { ^${launch} }
      '';
    };
  };
}
