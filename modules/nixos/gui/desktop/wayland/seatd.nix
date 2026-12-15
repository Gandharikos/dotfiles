{
  config,
  lib,
  ...
}:
let
  inherit (lib.modules) mkIf;
  enable = config.dot.gui.session.wayland.enable && !config.services.desktopManager.cosmic.enable;
in
{
  config = mkIf enable {
    services.seatd = {
      enable = true;
      group = "wheel";
    };
  };
}
