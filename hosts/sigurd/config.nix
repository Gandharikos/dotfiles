{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    (import ../common/disko/luks-btrfs-tmpfs.nix { })
  ];

  dot = {
    primaryUser = "johnson";
    kernel.tweaks.enable = false;
    boot = {
      secureBoot = false;
      tmpOnTmpfs = false;
      plymouth.enable = false;

      initrd = {
        tweaks.enable = true;
        optimizeCompressor = true;
      };
    };
    profiles = {
      gaming.enable = true;
      hardening.enable = true;
      virtualisation.enable = true;
    };
    services = {
      btrbk.enable = true;
      zram.enable = true;
      printing.enable = true;
      fwupd.enable = true;
    };
    persistence.enable = true;
    device = {
      cpu = "intel";
      gpu = "nvidia";
      capabilities = {
        bluetooth = true;
        printer = false;
        tpm = true;
      };
    };
  };
}
