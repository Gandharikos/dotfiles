{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.modules) mkForce mkIf;
  # Shared guest policy; provider profiles own uplinks and hosts own disk layouts.
  inherit (config.dot.profiles.cloud) enable oracle;
in
{
  config = mkIf enable {
    assertions = [
      {
        assertion = config.dot.profiles.server.enable;
        message = "dot.profiles.cloud.enable requires dot.profiles.server.enable.";
      }
      {
        assertion = config.dot.profiles.headless.enable;
        message = "dot.profiles.cloud.enable requires dot.profiles.headless.enable.";
      }
    ];

    dot.device.capabilities.yubikey = lib.mkDefault false;
    dot.profiles = {
      server.enable = lib.mkDefault true;
      headless.enable = lib.mkDefault true;
    };

    services = {
      qemuGuest.enable = true;
      # Virtual disks expose no SMART data; the provider manages device firmware.
      smartd.enable = mkForce false;
      fwupd.enable = mkForce false;
    };

    # Omit the generic firmware bundle. Revisit for guests with PCI passthrough.
    hardware.enableRedistributableFirmware = mkForce false;

    # Guest-agent password resets (e.g. Hetzner's panel) need chpasswd from shadow.
    systemd.services.qemu-guest-agent.path = [ pkgs.shadow ];

    boot = {
      # Leave partition sizing to the declared disk layout.
      growPartition = false;
      # Provider uplink rules can match legacy names such as eth0.
      kernelParams = [ "net.ifnames=0" ];
      # Allow routed workloads (e.g. containers and exit nodes) on both stacks.
      kernel.sysctl = {
        "net.ipv4.ip_forward" = true;
        "net.ipv6.conf.all.forwarding" = true;
      };
      initrd = {
        availableKernelModules = [
          "9p"
          "9pnet_virtio"
          "ata_piix"
          "uhci_hcd"
          "virtio_blk"
          "virtio_mmio"
          "virtio_net"
          "virtio_pci"
          "virtio_scsi"
          "xen_blkfront"
        ]
        ++ lib.optionals (!oracle.enable) [ "vmw_pvscsi" ];
        kernelModules = [
          "nvme"
          "virtio_balloon"
          "virtio_console"
          "virtio_gpu"
          "virtio_rng"
        ];
      };
      # These profiles use BIOS GRUB and do not need to discover other OSes.
      loader.grub = {
        efiSupport = mkForce false;
        useOSProber = mkForce false;
      };
    };
  };
}
