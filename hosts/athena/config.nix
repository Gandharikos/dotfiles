{
  config,
  lib,
  options,
  pkgs,
  ...
}:
let
  # New default-on applications must not turn Athena back into a second writer.
  mailServices = [
    "mailserver"
    "postgresql"
    "caddy"
  ];
  otherServices = lib.subtractLists mailServices (builtins.attrNames options.dot.selfhosted.services);
in
{
  imports = [
    (import ../common/disko/bios-ext4.nix {
      device = "/dev/sda";
      swapSize = "2G";
    })
    (import ./athena-volume.nix { })
  ];

  swapDevices = [
    {
      device = "/swapfile";
      size = 8192;
      priority = -3;
    }
  ];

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

  networking.domain = "huwenqiang.dev";
  services.resolved.settings.Resolve.DNSSEC = true;
  # The retired application databases are still present in this cluster.
  # Keep them readable by pg_dumpall without enabling their application services.
  services.postgresql = {
    extensions = ps: [
      ps.postgis
      ps.pgvector
      ps.vectorchord
    ];
    settings.shared_preload_libraries = "vchord.so";
  };
  # Preserve the public key pinned by the inbound SMTP TLSA records.
  security.acme.certs."mx.huwenqiang.dev".extraLegoRenewFlags = [ "--reuse-key" ];
  systemd.tmpfiles.rules = [ "L /var/backup - - - - /var/lib/selfhosted-backup/storage" ];

  dot = {
    primaryUser = "johnson";
    kernel.tweaks.enable = true;
    boot.initrd = {
      tweaks.enable = true;
      optimizeCompressor = false;
    };
    profiles = {
      cloud = {
        enable = true;
        provider = "hetzner";
        hetzner = {
          ipv4 = "159.69.182.58";
          ipv6 = "2a01:4f8:c015:cfa3::1";
        };
      };
      minimal.enable = true;
      selfhosted.enable = true;
    };
    networking = {
      enableIPv6 = true;
      tailscale = {
        enable = true;
        autoConnect = true;
        role = "exit-node";
        acceptRoutes = false;
        acceptDns = false;
      };
      vpn.enable = false;
    };
    persistence.enable = false;
    users.johnson.home.my = {
      direnv.enable = lib.mkForce false;
      atuin.enable = lib.mkForce false;
      fastfetch.enable = lib.mkForce false;
      git.enable = lib.mkForce false;
      neovim.enable = lib.mkForce false;
    };
    selfhosted = {
      reverseProxy = "caddy";
      backup = "restic";
      backups = {
        exportDir = "/var/lib/selfhosted-backup/storage/selfhosted";
        postgresqlDumpFile = "/var/lib/selfhosted-backup/storage/postgresql/all.sql.zst";
        restic.repository = "/var/lib/selfhosted-backup/storage/restic/selfhosted";
        extraPaths = [
          config.mailserver.storage.path
          config.mailserver.dkim.keyDirectory
          "/var/lib/acme"
        ];
        health.diskPaths = [
          "/"
          "/nix"
          "/var/lib"
        ];
        taildrop = {
          enable = true;
          target = "ymir";
        };
      };
      services =
        lib.genAttrs otherServices (_: {
          enable = false;
        })
        // {
          caddy.enable = true;
          postgresql.enable = true;
          mailserver = {
            enable = true;
            mtaSts.enable = true;
            delivery = {
              mode = "direct";
              relay = {
                host = "mail.smtp2go.com";
                port = 587;
                username = "huwenqiang.dev";
                passwordSecretKey = "replay_password";
              };
            };
          };
        };
    };
    services = {
      btrbk.enable = false;
      zram.enable = true;
    };
  };
}
