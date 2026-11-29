{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib.options) mkEnableOption;
  inherit (lib.modules) mkIf;
  inherit (config.dot.gui) session;
  cfg = session.niri;
in
{
  options.dot.gui.session.niri = {
    enable = mkEnableOption "Enable Niri" // {
      default = session.wayland.enable && session.manager == "niri";
      internal = true;
      readOnly = true;
    };
  };

  config = mkIf cfg.enable {
    programs.niri = {
      enable = true;
      package = pkgs.niri;
    };

    programs.uwsm.waylandCompositors.niri = {
      prettyName = "niri";
      comment = "Niri compositor managed by UWSM";
      binPath = "/run/current-system/sw/bin/niri";
      extraArgs = [ "--session" ];
    };
  };
}
