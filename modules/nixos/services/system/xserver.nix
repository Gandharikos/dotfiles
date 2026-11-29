{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib.modules) mkIf mkDefault;
  inherit (config.dot.profiles) graphical;
in
{
  config = mkIf graphical.enable {
    services.xserver = {
      enable = mkDefault false;
      desktopManager.xterm.enable = mkDefault false;

      excludePackages = [ pkgs.xterm ];
    };
  };
}
