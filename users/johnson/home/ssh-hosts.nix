{
  config,
  osConfig,
  lib,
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

        "192.168.*" = {
          ForwardAgent = mkDefault true;
        };

        "eir" = {
          HostName = mkDefault "eir.local";
          ForwardAgent = mkDefault true;
        };

        # LAN management must not depend on short-name DNS or Tailnet SSH checks.
        "heimdall" = {
          HostName = mkDefault "192.168.8.2";
        };

        "tyr" = {
          HostName = mkDefault "tyr.local";
          ForwardAgent = mkDefault true;
        };

        "sigurd" = {
          HostName = mkDefault "sigurd.local";
          ForwardAgent = mkDefault true;
        };

        "ymir" = {
          HostName = mkDefault "ymir";
          Port = mkDefault 2222;
          ForwardAgent = mkDefault true;
        };

        "loki" = {
          HostName = mkDefault "localhost";
          Port = mkDefault 10022;
          User = mkDefault "johnson";
          StrictHostKeyChecking = mkDefault "no";
          UserKnownHostsFile = mkDefault "/dev/null";
        };

        "nidhogg" = {
          HostName = mkDefault "nidhogg.local";
          ForwardAgent = mkDefault true;
        };

        "athena" = {
          HostName = mkDefault "159.69.182.58";
          User = mkDefault "johnson";
          ForwardAgent = mkDefault true;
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
