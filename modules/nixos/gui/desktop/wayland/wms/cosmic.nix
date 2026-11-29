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
  cfg = session.cosmic;
in
{
  options.dot.gui.session.cosmic = {
    enable = mkEnableOption "Enable Hyprland" // {
      default = session.wayland.enable && session.manager == "cosmic";
      internal = true;
      readOnly = true;
    };
  };

  config = mkIf cfg.enable {
    services.desktopManager.cosmic.enable = true;

    environment.cosmic.excludePackages = [
      pkgs.cosmic-edit
      pkgs.cosmic-term
      pkgs.cosmic-store
    ];

    dot.gui.login.default = "cosmic-greeter";
  };
}
