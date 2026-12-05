# shellcheck shell=bash
# Packaged with strict shell options and runtime dependencies by writeShellApplication.
if [ "$(id -u)" != 0 ]; then
  echo "selfhosted-export must be run as root" >&2
  exit 1
fi

output="${1:-/var/backup/selfhosted/selfhosted-$(date -u +%Y%m%dT%H%M%SZ).tar.zst}"
workdir="$(mktemp -d)"
output_tmp=""
trap 'rm -rf -- "$workdir"; if [ -n "$output_tmp" ]; then rm -f -- "$output_tmp"; fi' EXIT

mkdir -p "$(dirname "$output")" "$workdir/postgresql" "$workdir/var/lib"
output_tmp="$(mktemp "$output.XXXXXX")"

# Scheduled Restic backups already made and validated the full dump.
dump=${2:-}
if [ -n "$dump" ]; then
  zstd -q -t -- "$dump"
  cp -- "$dump" "$workdir/postgresql/all.sql.zst"
fi

if systemctl is-active --quiet postgresql.service; then
  if [ -z "$dump" ]; then
    runuser -u postgres -- pg_dumpall |
      zstd -T0 -19 -o "$workdir/postgresql/all.sql.zst" >/dev/null
  fi
  runuser -u postgres -- pg_dumpall --globals-only | tee "$workdir/postgresql/globals.sql" >/dev/null
  runuser -u postgres -- psql -Atqc "SELECT datname FROM pg_database WHERE datname IN ('miniflux', 'vaultwarden', 'wakapi', 'linkwarden', 'roundcube', 'paperless', 'dawarich', 'immich', 'outline')" |
    while IFS= read -r database; do
      [ -n "$database" ] || continue
      runuser -u postgres -- pg_dump --format=custom "$database" |
        tee "$workdir/postgresql/$database.dump" >/dev/null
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

if [ -s "$SELFHOSTED_PORTABLE_PATHS" ]; then
  tar -C / -cpf "$workdir/portable.tar" --verbatim-files-from --files-from "$SELFHOSTED_PORTABLE_PATHS"
fi

tar -C "$workdir" --zstd -cpf "$output_tmp" .
zstd -q -t "$output_tmp"
mv -- "$output_tmp" "$output"
output_tmp=""
echo "$output"
