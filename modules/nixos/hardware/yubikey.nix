{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.modules) mkIf mkForce;
in
{
  config = mkIf config.dot.device.capabilities.yubikey {
    hardware.gpgSmartcards.enable = true;

    environment.systemPackages = [
      pkgs.yubioath-flutter
    ];

    # Yubikey required services and config. See Dr. Duh NixOS config for
    # reference
    services = {
      pcscd.enable = true;
      udev.packages = [ pkgs.yubikey-personalization ];
    };

    programs = {
      ssh.startAgent = mkForce false;

      gnupg.agent.enable = mkForce true;

      # YubiKey touch detector - shows notification when YubiKey needs touch
      # Official nixpkgs module: nixos/modules/programs/yubikey-touch-detector.nix
      yubikey-touch-detector.enable = true;
    };
  };
}
