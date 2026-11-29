let
  device = "/dev/vda";
in
{
  imports = [ (import ../common/disko/bios-ext4.nix { inherit device; }) ];

  # Bootstrap generation: no production writers, runners or mail identities.
  dot = {
    primaryUser = "johnson";
    profiles = {
      minimal.enable = true;
      cloud = {
        enable = true;
        provider = "prepaidHost";
        prepaidHost = {
          bootDevice = device;
          addresses = [
            "204.11.1.242/24"
            "2a13:7e80:0:8ff::/64"
          ];
          gateways = [
            "204.11.1.1"
            "fe80::1"
          ];
        };
      };
    };
    device = {
      cpu = "vm-amd";
      gpu = null;
      hasTPM = false;
      hasBluetooth = false;
      hasPrinter = false;
    };
    persistence.enable = false;
    networking = {
      enableIPv6 = true;
      # Bootstrap before enrolling this host as a SOPS recipient.
      vpn.enable = false;
      tailscale.enable = false;
    };
    selfhosted.enable = false;
    selfhosted.services.mailserver.enable = false;
  };

  networking.nameservers = [
    "1.1.1.1"
    "9.9.9.9"
  ];
}
