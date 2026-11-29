{
  lib,
  config,
  osConfig,
  pkgs,
  ...
}:
let
  inherit (lib.options) mkEnableOption;
  inherit (lib.modules) mkIf;
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  cfg = config.my.services.udiskie;
  enable = osConfig.dot.profiles.graphical.enable && cfg.enable && isLinux;
in
{
  options.my.services.udiskie = {
    enable = mkEnableOption "udiskie" // {
      default = true;
    };
  };

  config = mkIf enable {
    # auto mount usb drives
    services.udiskie.enable = true;
  };
}
