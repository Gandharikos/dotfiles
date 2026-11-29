{ config, lib, ... }:
{
  imports = lib.dot.scanPaths ./.;

  options.dot.profiles = {
    selfhosted.enable = lib.mkEnableOption "self-hosted services";
    server.enable = lib.mkEnableOption "server role";
    virtualisation.enable = lib.mkEnableOption "host tooling for Docker, QEMU, LXD and Waydroid";
    workstation.enable = lib.mkEnableOption "workstation role";
  };

  config = lib.mkIf config.dot.profiles.selfhosted.enable {
    dot.profiles.server.enable = lib.mkDefault true;
    assertions = [
      {
        assertion = config.dot.profiles.server.enable;
        message = "dot.profiles.selfhosted.enable requires dot.profiles.server.enable.";
      }
    ];
  };
}
