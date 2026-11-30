{ lib, ... }:
let
  device = "/dev/vda";
in
{
  imports = [
    (import ../common/disko/bios-ext4.nix { inherit device; })
    ./applications.nix
  ];

  dot = {
    primaryUser = "johnson";
    # Do not install personal credentials on a public application server.
    yubikey.enable = false;
    users.johnson.home.my = {
      atuin.enable = lib.mkForce false;
      git.enable = lib.mkForce false;
    };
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
    };
    persistence.enable = false;
    networking = {
      enableIPv6 = true;
      vpn.enable = false;
      # Application host, not a gateway. Enroll once; tailscaled persists the node identity.
      tailscale = {
        enable = true;
        role = "client";
        autoConnect = false;
        acceptDns = false;
        acceptRoutes = false;
      };
    };
  };

  networking.nameservers = [
    "1.1.1.1"
    "9.9.9.9"
  ];
}
