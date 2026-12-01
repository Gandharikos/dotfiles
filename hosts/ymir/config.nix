{
  config,
  inputs,
  lib,
  self,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./asus-dialpad.nix
    inputs.vicinae.nixosModules.default
    (import ../common/disko/luks-btrfs-tmpfs.nix { })
  ];

  boot.lanzaboote = {
    # systemd-pcrlock limits measured-boot generations on the ESP to four.
    configurationLimit = 4;
    measuredBoot = {
      enable = true;
      pcrs = [
        0
        4
        7
      ];
    };
  };

  dot = {
    primaryUser = "johnson";
    networking = {
      proxy = {
        # Use the LAN's DHCP-provided gateway/DNS; retain the preset for optional reuse.
        enable = false;
        backend = "sing-box";
        autoStart = false;
        profile = {
          enable = true;
          secretsFile = "${self}/secrets/services/proxy.yaml";
          tailnet = {
            domain = "tail2cfd9e.ts.net";
            webUI.enable = true;
          };
        };
      };
      vpn.enable = false;
      tailscale = {
        role = "client";
        # Keep the system identity for inbound access, without a global VPN exit or DNS takeover.
        exitNode = "";
        acceptRoutes = false;
        acceptDns = false;
      };
    };
    users.johnson = {
      shell = "nushell";
      persistence.directories = [
        {
          directory = ".config/onedrive";
          mode = "0700";
        }
        "OneDrive"
      ];
    };
    security = {
      fixWebcam = true;
    };
    kernel.tweaks.enable = true;
    boot = {
      secureBoot = true;
      tmpOnTmpfs = false;
      # DISABLED: Potential conflict with NVIDIA/ASUS drivers
      plymouth.enable = false;

      initrd = {
        tweaks.enable = true;
        optimizeCompressor = true;
      };
    };
    services = {
      btrbk.enable = true;
      zram.enable = true;
      printing.enable = true;
      fwupd.enable = true;
      asus.enable = true;
      # The built-in ITE keyboard exposes a combined keyboard/mouse event device.
      kanata.keyboardDevices = [
        "/dev/input/by-id/usb-ITE_Tech._Inc._ITE_Device_8910_-event-mouse"
      ];
      keyd.keyboardIds = [ "0b05:19b6" ];
      logind.lidSwitchExternalPower = "ignore";
      logind.powerKey = "ignore";
    };
    gui.session.manager = "niri";
    profiles = {
      gaming.enable = true;
      laptop.enable = true;
      virtualisation.enable = true;
    };
    persistence.enable = true;
    device = {
      cpu = "amd";
      gpu = "nvidia";
      capabilities = {
        bluetooth = true;
        printer = false;
        tpm = true;
      };
      # ethernetDevices = [ "wlp2s0" ]; # ymir wifi device
      monitors = [
        {
          name = "eDP-1";
          resolution = "preferred";
          position = "auto";
          scale = 2.0;
        }
      ];
    };
    keyboard = {
      layout = "qwerty";
      backend = "keyd";
    };
  };

  # With no local proxy, use the active network's DHCP DNS, not shared public defaults.
  networking.nameservers = lib.mkForce [ ];
  services.resolved.settings.Resolve.FallbackDNS = [ ];

  nixporn.colorscheme = "solarized-osaka";

  services.onedrive.enable = true;
  # System-wide user units also run for lingering service accounts such as hermes.
  systemd.user.services = {
    onedrive-launcher.unitConfig.ConditionUser = config.dot.primaryUser;
    "onedrive@".unitConfig = {
      ConditionUser = config.dot.primaryUser;
      ConditionFileNotEmpty = "%h/.config/%i/refresh_token";
    };
  };

  home-manager.sharedModules = [
    {
      my.gui.apps.chromium.vaapiDriver = "radeonsi";
      my.gui.desktop.idle.suspend.enable = false;
      my.rex.service.tailscale.enable = true;
      programs.niri.settings.debug.render-drm-device = "/dev/dri/by-path/pci-0000:65:00.0-render";
    }
  ];
}
