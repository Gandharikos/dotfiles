{
  inputs,
  osConfig,
  pkgs,
  lib,
  config,
  ...
}:
let
  hasSecrets = config.sops.secrets != { };
in
{
  imports = [
    inputs.sops.homeManagerModules.sops
  ];

  sops = {
    age.keyFile = lib.mkIf hasSecrets osConfig.sops.secrets.johnson-home-age.path;
  };

  # Multiple dependent services must not repeatedly start the completed installer.
  systemd.user.services.sops-nix = lib.mkIf (hasSecrets && pkgs.stdenv.hostPlatform.isLinux) {
    Service.RemainAfterExit = true;
  };

  # On first activation launchd may start the user agent before system SOPS publishes the key.
  launchd.agents.sops-nix = lib.mkIf (hasSecrets && pkgs.stdenv.hostPlatform.isDarwin) {
    config.KeepAlive = lib.mkForce { SuccessfulExit = false; };
    config.ThrottleInterval = 15;
  };

  # some security tools
  home.packages = with pkgs; [
    rage
    age
    sops
    rclone
    ssh-to-age
  ];
}
