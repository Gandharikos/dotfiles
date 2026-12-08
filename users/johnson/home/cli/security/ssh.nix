{
  config,
  osConfig,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.modules) mkDefault mkIf mkMerge;
  inherit (lib.options) mkEnableOption mkOption;
  inherit (config.home) homeDirectory;
  cfg = config.my.ssh;
  inherit (cfg.gpgAgentForwarding) socketDir;
  localGpgAgentSocketDir =
    if pkgs.stdenv.hostPlatform.isDarwin then "${homeDirectory}/.gnupg" else socketDir;
  remoteGpgAgentSocket = "${socketDir}/S.gpg-agent";
  gpgAgentForwardingSettings = {
    RemoteForward = mkDefault "${remoteGpgAgentSocket} ${localGpgAgentSocketDir}/S.gpg-agent.extra";
    ExitOnForwardFailure = mkDefault true;
    StreamLocalBindUnlink = mkDefault true;
  };
  gpgAgentForwardingHosts =
    cfg.gpgAgentForwarding.hosts
    |> map (host: {
      name = host;
      value = gpgAgentForwardingSettings;
    })
    |> builtins.listToAttrs;
  yubikeys = osConfig.dot.device.yubikeys;
  secretsCore = lib.dot.getFile "secrets/johnson/core";
  hasSecretsCore = builtins.pathExists secretsCore;
  keysDir = secretsCore + "/keys";
  identifyYubikey = keysDir + "/identify-yubikey.sh";
  matchYubikey = pkgs.writeShellScript "ssh-match-yubikey" ''
    test -f "$HOME/.ssh/id_$1" &&
      test "$(${lib.getExe pkgs.yubikey-manager} list --serials)" = "$2"
  '';
  yubikeyMatches = lib.mapAttrs' (name: device: {
    name = "fido2-${name}";
    value = {
      header = ''Match exec "${matchYubikey} ${name} ${device.serial}"'';
      IdentityFile = mkDefault "${homeDirectory}/.ssh/id_${name}";
    };
  }) yubikeys;
in
{
  options.my.ssh = {
    enable = mkEnableOption "SSH configuration" // {
      default = osConfig.dot.profiles.hardening.enable;
    };

    enableFido2 = mkEnableOption "YubiKey FIDO2 SSH authentication" // {
      default = osConfig.dot.device.capabilities.yubikey;
      description = ''
        Enable YubiKey FIDO2 SSH authentication.
        Select the configured security-key handles for outgoing connections.
      '';
    };

    gpgAgentForwarding = {
      enable = mkEnableOption "GPG agent forwarding over SSH";

      hosts = mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "SSH host aliases that should forward the local GPG agent to the remote host.";
      };

      socketDir = mkOption {
        type = lib.types.str;
        default = "/run/user/1000/gnupg";
        description = "Runtime directory containing gpg-agent sockets on both local and remote hosts.";
      };
    };
  };

  config = mkIf cfg.enable (mkMerge [
    # ===================================================================
    # Base SSH configuration
    # ===================================================================
    {
      programs.ssh = {
        enable = true;
        enableDefaultConfig = false;

        settings = {
          "*" = {
            ServerAliveInterval = 180;
            ServerAliveCountMax = 3;

            # Suppress OpenSSH's fallback to software keys in FIDO2 mode.
            IdentityFile = mkDefault (if cfg.enableFido2 then "none" else "${homeDirectory}/.ssh/id_ed25519");
            PreferredAuthentications = mkIf cfg.enableFido2 (mkDefault "publickey");
            PubkeyAcceptedAlgorithms = mkIf cfg.enableFido2 (mkDefault "sk-ssh-ed25519@openssh.com");
            IdentitiesOnly = mkIf cfg.enableFido2 (mkDefault true);
            AddKeysToAgent = mkIf cfg.enableFido2 (mkDefault "no");
          };

          "eir" = {
            HostName = mkDefault "eir.local";
          };

          # Heimdall does not advertise mDNS; use its static LAN IP for management.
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
            HostName = mkDefault "ymir.local";
          };

          "loki" = {
            HostName = mkDefault "localhost";
            Port = mkDefault 10022;
            User = mkDefault "johnson";
            StrictHostKeyChecking = mkDefault "ask";
            UserKnownHostsFile = mkDefault "${homeDirectory}/.ssh/known_hosts_loki";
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
      };

      home.packages = with pkgs; [
        connect
      ];
    }

    (mkIf cfg.gpgAgentForwarding.enable {
      programs.ssh.settings = gpgAgentForwardingHosts;
    })

    # ===================================================================
    # FIDO2 configuration (when enabled)
    # ===================================================================
    (mkIf cfg.enableFido2 {
      programs.ssh.settings = yubikeyMatches;

      home.file = mkMerge [
        (lib.optionalAttrs (hasSecretsCore && builtins.pathExists identifyYubikey) {
          ".local/bin/identify-yubikey" = {
            source = identifyYubikey;
            executable = true;
          };
        })

        (
          builtins.attrNames yubikeys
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

      home.packages = with pkgs; [
        libfido2 # FIDO2 library and tools
        yubikey-manager # YubiKey configuration tool
      ];
    })
  ]);
}
