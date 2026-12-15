{
  lib,
  config,
  ...
}:
let
  inherit (lib.modules) mkIf mkDefault;
  inherit (lib.options) mkEnableOption;
  cfg = config.dot.boot;
in
{
  options.dot.boot.memtest = {
    enable = mkEnableOption "memtest86+";
  };

  config = mkIf (cfg.loader == "systemd-boot") {
    boot.loader.systemd-boot = {
      enable = mkDefault true;
      configurationLimit = 15; # prevent "too many" configuration from showing up on the boot menu
      consoleMode = mkDefault "max"; # the default is "keep"

      # Fix a security hole. See desc in nixpkgs/nixos/modules/system/boot/loader/systemd-boot/systemd-boot.nix
      editor = false;
      memtest86.enable = cfg.memtest.enable;
    };
  };
}
