{
  config,
  inputs,
  lib,
  pkgs,
  self,
  ...
}:
let
  forgejo = config.dot.selfhosted.services.forgejo;
in
{
  imports = [
    (import ../common/disko/bios-ext4.nix {
      device = "/dev/sda";
      swapSize = "2G";
    })
    (import ./athena-volume.nix { })
  ];

  # Keep Nix evaluation from exhausting the small host during exceptional
  # workloads. zram remains the preferred swap device.
  swapDevices = [
    {
      device = "/swapfile";
      size = 8192;
      priority = -3;
    }
  ];

  # Athena is managed exclusively through flakes. Keeping every flake input in
  # the legacy NIX_PATH pulled multi-gigabyte desktop assets into this server's
  # system closure.
  nix = {
    nixPath = lib.mkForce [ ];
    registry = lib.mkForce {
      nixpkgs.flake = inputs.nixpkgs;
    };
  };

  networking.domain = "huwenqiang.dev";

  # Postfix DANE requires authenticated DNS answers from the local resolver.
  services.resolved.settings.Resolve.DNSSEC = true;

  # Keep the public key pinned by inbound SMTP TLSA records across renewals.
  security.acme.certs."mx.huwenqiang.dev".extraLegoRenewFlags = [ "--reuse-key" ];

  # Keep old backup paths usable for rollback and operator scripts after migration.
  systemd.tmpfiles.rules = [
    "L /var/backup - - - - /var/lib/selfhosted-backup/storage"
  ];

  sops.secrets.rsshub-access-key = {
    sopsFile = "${self}/secrets/services/rsshub.yaml";
    key = "access-key";
  };

  sops.templates.rsshub-env = {
    owner = "root";
    group = "root";
    mode = "0400";
    content = ''
      ACCESS_KEY=${config.sops.placeholder.rsshub-access-key}
    '';
    restartUnits = [ "rsshub.service" ];
  };

  services.rsshub.secretFiles = [ config.sops.templates.rsshub-env.path ];

  sops.secrets.forgejo-actions-runner-token = {
    sopsFile = "${self}/secrets/services/forgejo.yaml";
    key = "actions-runner-token";
    restartUnits = [ "forgejo-runner-athena.service" ];
  };

  services.forgejo.settings.actions.ENABLED = true;

  services.forgejo-runner = {
    package = pkgs.forgejo-runner;
    instances.athena = {
      enable = true;
      secrets.server.connections.default.token_url =
        config.sops.secrets.forgejo-actions-runner-token.path;
      settings = {
        server.connections.default = {
          url = "https://${forgejo.hostName}";
          uuid = "7bca46ac-0814-4cc3-b7a9-da1aef1564a1";
        };
        runner.labels = [
          "docker:docker://catthehacker/ubuntu:act-latest"
          "ubuntu-latest:docker://catthehacker/ubuntu:act-latest"
        ];
        container = {
          network = "host";
          options = "--add-host=${forgejo.hostName}:127.0.0.1";
        };
      };
    };
  };

  dot = {
    primaryUser = "johnson";
    virtualisation.podman.enable = true;
    users.johnson.home.my.direnv.enable = lib.mkForce false;
    kernel.tweaks.enable = true;

    boot = {
      initrd = {
        tweaks.enable = true;
        optimizeCompressor = false;
      };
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

    yubikey.enable = false;
    persistence.enable = false;
    users.johnson.home.my = {
      atuin.enable = lib.mkForce false;
      fastfetch.enable = lib.mkForce false;
      git.enable = lib.mkForce false;
      neovim.enable = lib.mkForce false;
    };
    selfhosted = {
      domain = "huwenqiang.dev";
      reverseProxy = "caddy";
      monitoring = "gatus";
      backup = "restic";
      backups = {
        exportDir = "/var/lib/selfhosted-backup/storage/selfhosted";
        postgresqlDumpFile = "/var/lib/selfhosted-backup/storage/postgresql/all.sql.zst";
        restic.repository = "/var/lib/selfhosted-backup/storage/restic/selfhosted";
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
      services.mailserver = {
        enable = true;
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
      services.rsshub = {
        enable = true;
        localHostAlias = false;
      };
      services.calibre.enable = true;
      services.seafile.enable = true;
      services.pingvinShare.enable = true;
      services.outline.enable = true;
      services.actual.enable = true;
      services.dawarich.enable = true;
      services.fava.enable = true;
      services.copyparty.enable = true;
      services.homepage.enable = true;
      services.paperless.enable = true;
      services.immich.enable = true;
      services.blog.enable = true;
      services.notes.enable = false;
      services.vikunja.enable = false;
      services.grafana.enable = true;
      services.prometheus.enable = true;
      services.loki.enable = true;
    };

    services = {
      btrbk.enable = false;
      zram.enable = true;
    };
  };
}
