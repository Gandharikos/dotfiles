{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.modules) mkDefault mkForce mkIf;
in
{
  options.dot.profiles.microvm.enable =
    lib.mkEnableOption "minimal MicroVM guest policy (not for general-purpose cloud VMs)";

  config = mkIf config.dot.profiles.microvm.enable {
    dot = {
      profiles = {
        minimal.enable = mkDefault true;
        graphical.enable = mkForce false;
        hardening.enable = mkForce false;
      };

      kernel.tweaks.enable = mkDefault false;

      boot = {
        loader = mkDefault "none";
        secureBoot = mkDefault false;
        tmpOnTmpfs = mkDefault false;
        plymouth.enable = mkDefault false;

        initrd = {
          tweaks.enable = mkDefault false;
          optimizeCompressor = mkDefault false;
        };
      };

      device = {
        gpu = mkDefault null;
        capabilities = {
          bluetooth = mkDefault false;
          printer = mkDefault false;
          tpm = mkDefault false;
          yubikey = mkDefault false;
        };
      };

      keyboard = {
        layout = mkDefault "qwerty";
        backend = mkDefault null;
      };

      networking = {
        enableIPv6 = mkDefault false;
        tailscale.enable = mkForce false;
        vpn.enable = mkForce false;
      };

      security = {
        auditd.enable = mkForce false;
        apparmor.enable = mkForce false;
        clamav.enable = mkForce false;
      };

      services.zram.enable = mkDefault true;
    };

    environment.systemPackages = with pkgs; [
      curl
      git
      jq
      just
    ];

    services.smartd.enable = mkForce false;
  };
}
