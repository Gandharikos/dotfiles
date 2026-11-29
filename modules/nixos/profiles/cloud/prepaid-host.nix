{ config, lib, ... }:
let
  cfg = config.dot.profiles.cloud.prepaidHost;
in
{
  options.dot.profiles.cloud.prepaidHost = {
    bootDevice = lib.mkOption {
      type = lib.types.str;
      description = "Disk on which to install BIOS GRUB.";
    };
    interface = lib.mkOption {
      type = lib.types.str;
      default = "eth0";
      description = "Public uplink interface.";
    };
    addresses = lib.mkOption {
      type = lib.types.nonEmptyListOf lib.types.str;
      description = "Static uplink addresses with prefix lengths.";
    };
    gateways = lib.mkOption {
      type = lib.types.nonEmptyListOf lib.types.str;
      description = "Default gateways reachable on the uplink.";
    };
  };

  config = lib.mkIf cfg.enable {
    dot.boot = {
      loader = "grub";
      secureBoot = false;
      grub.devices = [ cfg.bootDevice ];
      plymouth.enable = lib.mkForce false;
    };
    networking = {
      networkmanager.enable = false;
      usePredictableInterfaceNames = false;
      useDHCP = false;
      dhcpcd.enable = false;
    };
    systemd.network.networks."10-uplink" = {
      matchConfig.Name = cfg.interface;
      address = cfg.addresses;
      networkConfig = {
        DHCP = "no";
        IPv6AcceptRA = false;
      };
      routes = map (gateway: { Gateway = gateway; }) cfg.gateways;
    };
  };
}
