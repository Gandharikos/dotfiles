{ config, lib, ... }:
let
  inherit (lib.modules) mkDefault mkIf;
  inherit (lib.options) mkOption;
  inherit (lib.types) str;
  cfg = config.dot.profiles.cloud.upcloud;
in
{
  options.dot.profiles.cloud.upcloud = {
    bootDevice = mkOption {
      type = str;
      default = "/dev/vda";
      description = "Disk device where GRUB should be installed.";
    };
  };

  config = mkIf cfg.enable {
    dot = {
      device = {
        cpu = mkDefault "vm-intel";
        gpu = mkDefault null;
      };
      boot = {
        loader = mkDefault "grub";
        grub.devices = mkDefault [ cfg.bootDevice ];
      };
    };
  };
}
