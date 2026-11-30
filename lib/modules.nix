{ lib, ... }:
let
  inherit (lib.attrsets) recursiveUpdate;
  inherit (lib.options) mkEnableOption mkOption mkPackageOption;
  inherit (lib.types)
    bool
    enum
    port
    str
    ;

  mkProgram =
    pkgs: name: extraConfig:
    recursiveUpdate {
      enable = mkEnableOption "Enable ${name}";
      package = mkPackageOption pkgs name { };
    } extraConfig;

  mkGatusEndpoint = name: service: {
    inherit name;
    url = "${service.scheme}://${service.host}:${toString service.port}";
    interval = "1m";
    conditions = [ "[STATUS] < 500" ];
  };

  mkSelfhostedServiceOptions =
    {
      config,
      name,
      defaultPort,
      displayName ? name,
      subdomain ? displayName,
      defaultEnable ? config.dot.profiles.selfhosted.enable,
      scheme ? "http",
    }:
    let
      cfg = config.dot.selfhosted.services.${name};
    in
    {
      enable = mkEnableOption displayName // {
        default = defaultEnable;
      };
      host = mkOption {
        type = str;
        default = "127.0.0.1";
        description = "Address ${displayName} listens on.";
      };
      port = mkOption {
        type = port;
        default = defaultPort;
        description = "Port ${displayName} listens on.";
      };
      subdomain = mkOption {
        type = str;
        default = subdomain;
        description = "Local subdomain used by the reverse proxy.";
      };
      scheme = mkOption {
        type = enum [
          "http"
          "https"
        ];
        default = scheme;
        description = "Scheme used by the reverse proxy to reach ${displayName}.";
      };
      hostName = mkOption {
        type = str;
        default = "${cfg.subdomain}.${config.dot.selfhosted.domain}";
        description = "Local host name used by the reverse proxy.";
      };
      localHostAlias = mkOption {
        type = bool;
        default = true;
        description = "Whether this service host name is mapped to localhost on the host machine.";
      };
    };

  mkSelfhostedExportPackage =
    pkgs:
    pkgs.writeShellApplication {
      name = "selfhosted-export";
      runtimeInputs = with pkgs; [
        coreutils
        gnugrep
        gnutar
        postgresql
        systemd
        util-linux
        zstd
      ];
      text = ''
        if [ "$(id -u)" != 0 ]; then
          echo "selfhosted-export must be run as root" >&2
          exit 1
        fi

        output="''${1:-/var/backup/selfhosted/selfhosted-$(date -u +%Y%m%dT%H%M%SZ).tar.zst}"
        workdir="$(mktemp -d)"
        output_tmp=""
        trap 'rm -rf -- "$workdir"; if [ -n "$output_tmp" ]; then rm -f -- "$output_tmp"; fi' EXIT

        mkdir -p "$(dirname "$output")" "$workdir/postgresql" "$workdir/var/lib"
        output_tmp="$(mktemp "$output.XXXXXX")"

        if systemctl is-active --quiet postgresql.service; then
          runuser -u postgres -- pg_dumpall \
            | zstd -T0 -19 -o "$workdir/postgresql/all.sql.zst" > /dev/null
          runuser -u postgres -- pg_dumpall --globals-only | tee "$workdir/postgresql/globals.sql" > /dev/null
          runuser -u postgres -- psql -Atqc "SELECT datname FROM pg_database WHERE datname IN ('miniflux', 'vaultwarden', 'wakapi', 'linkwarden', 'roundcube', 'paperless', 'dawarich', 'immich', 'outline')" \
            | while IFS= read -r database; do
                [ -n "$database" ] || continue
                runuser -u postgres -- pg_dump --format=custom "$database" \
                  | tee "$workdir/postgresql/$database.dump" > /dev/null
              done
        fi

        for directory in actual caddy calibre-web dawarich fava filebrowser forgejo gatus immich kanidm linkwarden mailserver miniflux ntfy-sh outline paperless roundcube vaultwarden wakapi; do
          if [ -e "/var/lib/$directory" ]; then
            tar -C /var/lib -cpf "$workdir/var/lib/$directory.tar" "$directory"
          fi
        done

        # Taildrop sends this export, not the Restic repository. On the Seafile
        # host include its logical DB dump and files, never the live MariaDB tree.
        if [ -s /var/lib/seafile/backup/seafile.sql.zst ]; then
          tar -C /var/lib --exclude=seafile/mysql -cpf "$workdir/var/lib/seafile.tar" seafile
        fi

        tar -C "$workdir" --zstd -cpf "$output_tmp" .
        zstd -q -t "$output_tmp"
        mv -- "$output_tmp" "$output"
        output_tmp=""
        echo "$output"
      '';
    };

  mkSelfhostedTaildropPackage =
    pkgs: config:
    let
      cfg = config.dot.selfhosted;
      target = "${cfg.backups.taildrop.target}:";
    in
    pkgs.writeShellApplication {
      name = "selfhosted-taildrop-backup";
      runtimeInputs = with pkgs; [
        coreutils
        tailscale
      ];
      text = ''
        if [ "$(id -u)" != 0 ]; then
          echo "selfhosted-taildrop-backup must be run as root" >&2
          exit 1
        fi

        timestamp="$(date -u +%Y%m%dT%H%M%SZ)"

        send_file() {
          local source="$1"
          local name="$2"

          if [ ! -s "$source" ]; then
            echo "missing or empty backup artifact: $source" >&2
            return 1
          fi

          tailscale file cp --update-interval=0 --name "$name" "$source" "${target}"
        }

        send_file "${cfg.backups.exportDir}/selfhosted-latest.tar.zst" "$timestamp-${config.networking.hostName}-selfhosted.tar.zst"
        send_file "${cfg.backups.postgresqlDumpFile}" "$timestamp-${config.networking.hostName}-postgresql.sql.zst"
      '';
    };
in
{
  inherit
    mkProgram
    mkGatusEndpoint
    mkSelfhostedExportPackage
    mkSelfhostedServiceOptions
    mkSelfhostedTaildropPackage
    ;
}
