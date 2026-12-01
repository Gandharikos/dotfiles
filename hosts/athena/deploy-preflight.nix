{ lib, pkgs, ... }:
{
  # Preflight only: this key cannot open a shell, forward sockets or activate a generation.
  users.groups.deploy = { };
  users.users.deploy = {
    isSystemUser = true;
    group = "deploy";
    shell = pkgs.bash;
    openssh.authorizedKeys.keys =
      let
        probe = pkgs.writeShellScript "athena-deploy-preflight" ''
          set -eu
          ${pkgs.coreutils}/bin/id -un
          exec ${pkgs.coreutils}/bin/readlink -e /run/current-system
        '';
      in
      [
        ''restrict,command="${probe}" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMuer/ApFv9aaWNzCK6KJZDvfhcvL6vP5ciBp1ywRO5V github-actions:athena''
      ];
  };
  services.openssh.settings.AllowUsers = lib.mkAfter [ "deploy" ];
}
