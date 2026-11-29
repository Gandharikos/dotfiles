{ lib, ... }:
{
  imports = lib.dot.scanPaths ./.;

  options.dot.profiles = {
    server.enable = lib.mkEnableOption "server role";
    virtualisation.enable = lib.mkEnableOption "host tooling for Docker, QEMU, LXD and Waydroid";
    workstation.enable = lib.mkEnableOption "workstation role";
  };
}
