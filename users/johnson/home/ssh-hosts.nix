{
  config,
  osConfig,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.modules) mkDefault mkIf mkMerge;
  inherit (config.home) homeDirectory;
  cfg = config.my.ssh;
  yubikeys = osConfig.dot.yubikey.names;
  secretsCore = lib.dot.getFile "secrets/johnson/core";
  hasSecretsCore = builtins.pathExists secretsCore;
  keysDir = secretsCore + "/keys";
  identifyYubikey = keysDir + "/identify-yubikey.sh";
  identityFiles = map (name: "${homeDirectory}/.ssh/id_${name}") yubikeys;
  lokiKnownHosts = pkgs.writeText "loki-known-hosts" (
    "[localhost]:10022 " + lib.trim (builtins.readFile (secretsCore + "/loki.pub")) + "\n"
  );
in
{
  config = mkIf cfg.enable (mkMerge [
    {
      programs.ssh.settings = {
        "*" = mkIf cfg.enableFido2 {
          IdentityFile = mkDefault identityFiles;
          IdentitiesOnly = mkDefault true;
          AddKeysToAgent = mkDefault "no";
        };

        "eir" = {
          HostName = mkDefault "eir.local";
        };

        # LAN management must not depend on short-name DNS or Tailnet SSH checks.
        "heimdall" = {
          HostName = mkDefault "192.168.8.2";
        };

        "tyr" = {
          HostName = mkDefault "tyr.local";
        };

        "sigurd" = {
          HostName = mkDefault "sigurd.local";
        };

        "ymir" = {
          HostName = mkDefault "ymir";
          Port = mkDefault 2222;
        };

        "loki" = {
          HostName = mkDefault "localhost";
          Port = mkDefault 10022;
          User = mkDefault "johnson";
          StrictHostKeyChecking = mkDefault "yes";
          UserKnownHostsFile = mkDefault "${lokiKnownHosts}";
          GlobalKnownHostsFile = mkDefault "none";
          UpdateHostKeys = mkDefault false;
        };

        "nidhogg" = {
          HostName = mkDefault "nidhogg.local";
        };

        "athena" = {
          HostName = mkDefault "159.69.182.58";
          User = mkDefault "johnson";
        };

        "freyr" = {
          HostName = mkDefault "204.11.1.242";
          User = mkDefault "johnson";
        };

        "github.com" = {
          HostName = mkDefault "github.com";
          User = mkDefault "git";
        };
      };
    }

    (mkIf cfg.enableFido2 {
      home.file = mkMerge [
        (lib.optionalAttrs (hasSecretsCore && builtins.pathExists identifyYubikey) {
          ".local/bin/identify-yubikey" = {
            source = identifyYubikey;
            executable = true;
          };
        })

        (
          yubikeys
          |> map (
            name:
            let
              pubKeyPath = keysDir + "/id_${name}.pub";
            in
            if hasSecretsCore && builtins.pathExists pubKeyPath then
              {
                name = ".ssh/id_${name}.pub";
                value.source = pubKeyPath;
              }
            else
              null
          )
          |> builtins.filter (x: x != null)
          |> builtins.listToAttrs
        )
      ];
    })
  ]);
}
