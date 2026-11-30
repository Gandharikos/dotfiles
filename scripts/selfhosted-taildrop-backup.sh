# shellcheck shell=bash
# SELFHOSTED_* values are supplied by the package's runtimeEnv.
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

  tailscale file cp --update-interval=0 --name "$name" "$source" "$SELFHOSTED_TAILDROP_TARGET:"
}

send_file "$SELFHOSTED_EXPORT_DIR/selfhosted-latest.tar.zst" "$timestamp-$SELFHOSTED_HOST_NAME-selfhosted.tar.zst"
send_file "$SELFHOSTED_POSTGRESQL_DUMP" "$timestamp-$SELFHOSTED_HOST_NAME-postgresql.sql.zst"
