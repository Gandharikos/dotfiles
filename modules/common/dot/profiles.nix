{ config, lib, ... }:
let
  profiles = config.dot.profiles;
  inherit (lib.options) mkEnableOption;
in
{
  options.dot.profiles = {
    desktop.enable = lib.mkOption {
      type = lib.types.bool;
      internal = true;
      readOnly = true;
      default =
        profiles.graphical.enable
        && !profiles.laptop.enable
        && !(profiles.server.enable or false)
        && !(profiles.microvm.enable or false)
        && !(profiles.wsl.enable or false);
      description = "Whether this is a graphical desktop rather than a laptop, server, MicroVM or WSL guest.";
    };
    graphical.enable = mkEnableOption "graphical environment" // {
      default = true;
    };
    hardening.enable = mkEnableOption "security hardening defaults" // {
      default = true;
    };
    laptop.enable = mkEnableOption "laptop profile";
    minimal = {
      enable = mkEnableOption "minimal profile" // {
        default = false;
      };
    };
  };
}
