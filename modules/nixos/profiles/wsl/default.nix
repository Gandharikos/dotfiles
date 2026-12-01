{
  options,
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.modules) mkIf mkDefault mkForce;
in
{
  options.dot.profiles.wsl.enable = lib.mkOption {
    type = lib.types.bool;
    readOnly = true;
    internal = true;
    default = options ? wsl;
    description = "Whether the host imports the NixOS-WSL module.";
  };

  config = mkIf config.dot.profiles.wsl.enable {
    dot = {
      device = {
        gpu = null;
        cpu = null;
        capabilities = {
          tpm = false;
          yubikey = mkForce false;
        };
      };
      kernel.tweaks.enable = true;
      boot = {
        loader = "none";
        secureBoot = false;
        tmpOnTmpfs = true;
        plymouth.enable = false;

        initrd = {
          tweaks.enable = true;
          optimizeCompressor = true;
        };
      };
      profiles = {
        graphical.enable = mkDefault false;
        gaming.enable = mkForce false;
        hardening.enable = false;
        virtualisation.enable = mkForce false;
      };
      security.auditd.enable = true;
      virtualisation.docker.enable = config.dot.profiles.graphical.enable;
      services.oomd.enable = mkForce false;
      persistence.enable = mkForce false;
      # TODO: so many things rely on yubikey, so It should enable no WSL too
    };
    dot.users.${config.dot.primaryUser}.home.my.fastfetch.startOnLogin = mkDefault false;
    networking = {
      networkmanager.enable = mkForce false;
      nftables.enable = mkForce false;
      extraHosts = mkForce "";
    };
    # other
    services = {
      # that's not make sense on WSL
      smartd.enable = mkForce false;
      thermald.enable = mkForce false;
      resolved.enable = mkForce false;
      earlyoom.enable = mkForce false;
    };

    environment = {
      variables.BROWSER = mkForce "wsl-open";
      systemPackages = [ pkgs.wsl-open ];
    };

    boot.kernel.sysctl = mkForce { };
  };
}
