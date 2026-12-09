{
  config,
  lib,
  pkgs,
  self,
  ...
}:
let
  seafileContainers = [
    "seafile"
    "seafile-db"
    "seafile-memcached"
  ];
in
{
  networking.domain = "huwenqiang.dev";
  services.resolved.settings.Resolve.DNSSEC = true;
  # Preserve the public key pinned by the inbound SMTP TLSA records.
  security.acme.certs."mx.huwenqiang.dev".extraLegoRenewFlags = [ "--reuse-key" ];
  dot.virtualisation.podman.enable = true;
  # Podman checks for tunables/global here before emitting its AppArmor profile;
  # the parser's store include path alone does not satisfy that check.
  security.apparmor.includes."tunables/global" = ''
    include "${pkgs.apparmor-profiles}/etc/apparmor.d/tunables/global"
  '';
  security.apparmor.policies.freyr-container = {
    path = ./container.apparmor;
    state = "enforce";
  };
  virtualisation.oci-containers.containers = lib.genAttrs seafileContainers (_: {
    extraOptions = [ "--security-opt=apparmor=freyr-container" ];
  });
  # Without the parser on its unit PATH Podman reports AppArmor as disabled.
  systemd.services =
    lib.genAttrs (map (name: "podman-${name}") (seafileContainers ++ [ "pingvin-share" ]))
      (_: {
        path = [ pkgs.apparmor-parser ];
        after = [ "apparmor.service" ];
        requires = [ "apparmor.service" ];
      });
  dot.profiles.selfhosted.enable = true;
  dot.selfhosted = {
    reverseProxy = "caddy";
    monitoring = "gatus";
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
      health.diskPaths = [ "/" ];
      taildrop = {
        enable = true;
        target = "tyr";
      };
    };
    services = {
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
      rsshub = {
        enable = true;
        localHostAlias = false;
      };
      calibre.enable = true;
      seafile.enable = true;
      pingvinShare = {
        enable = true;
        appArmorProfile = "freyr-container";
      };
      outline.enable = true;
      actual.enable = true;
      dawarich.enable = true;
      fava.enable = true;
      copyparty.enable = true;
      homepage.enable = true;
      paperless.enable = true;
      immich.enable = true;
      blog.enable = true;
      notes.enable = false;
      vikunja.enable = false;
      grafana.enable = true;
      prometheus.enable = true;
      loki.enable = true;
    };
  };
  sops.secrets.rsshub-access-key = {
    sopsFile = "${self}/secrets/services/rsshub.yaml";
    key = "access-key";
  };
  sops.templates.rsshub-env = {
    content = "ACCESS_KEY=${config.sops.placeholder.rsshub-access-key}\n";
    restartUnits = [ "rsshub.service" ];
  };
  services.rsshub.secretFiles = [ config.sops.templates.rsshub-env.path ];
  services.forgejo.settings.actions.ENABLED = true;
}
