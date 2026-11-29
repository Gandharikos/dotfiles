{
  pkgs,
  lib,
  config,
  ...
}:
let
  inherit (lib.lists) optionals;
  isGui = config.dot.profiles.graphical.enable;
in
{
  networking.networkmanager = {
    enable = lib.mkDefault true;
    plugins = with pkgs; optionals isGui [ networkmanager-openvpn ];
    dns = "systemd-resolved";
    unmanaged = [
      "interface-name:br-*"
      "interface-name:rndis*"
    ]
    ++ optionals config.dot.networking.tailscale.enable [ "interface-name:tailscale*" ]
    ++ optionals config.dot.virtualisation.podman.enable [
      "interface-name:docker*"
      "interface-name:podman*"
      "interface-name:cni-podman*"
    ]
    # ++ optionals config.dot.virtualisation.kvm.enable [
    #   "interface-name:virbr*"
    # ]
    ++ optionals config.dot.virtualisation.waydroid.enable [
      "interface-name:waydroid*"
    ];

    wifi = {
      # this can be iwd or wpa_supplicant, use wpa_s until iwd support is stable
      backend = "iwd";
      powersave = config.dot.profiles.laptop.enable;

      # MAC address randomization of a Wi-Fi device during scanning
      # This is a privacy feature that prevents tracking of devices by their MAC address
      scanRandMacAddress = true;
    };

    # ethernet.macAddress = mkIf isServer "random";
  };

  programs.nm-applet.enable = isGui;
}
