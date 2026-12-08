#!/usr/bin/env bash
# Atomically update subscription_url (and validated proxies-only subscription_nodes)
# in secrets/services/proxy.yaml without touching custom singbox_policy rules,
# then optionally deploy Heimdall and verify sing-box activation.
set -euo pipefail

if [[ -n ${FLAKE:-} ]]; then
  repo_root=$(cd -- "$FLAKE" && pwd)
else
  script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
  repo_root=$(cd -- "$script_dir/.." && pwd)
fi

host=heimdall
secrets_file=$repo_root/secrets/services/proxy.yaml
deploy=1
update_seed=1
nodes_file=
input_mode=prompt

usage() {
  cat <<'EOF'
Usage: set-subscription-url.sh [OPTIONS]

Atomically update subscription_url and subscription_nodes (proxies only, keeping
singbox_policy and controller_secret untouched) in secrets/services/proxy.yaml,
then deploy Heimdall and verify sing-box.

Options:
  --no-deploy        Only update secrets/services/proxy.yaml; skip deploy
  --url-only         Only update subscription_url (skip fetching/updating subscription_nodes)
  --nodes-file PATH  Read subscription YAML from a local file instead of downloading the URL
  --clipboard        Read the new URL from the macOS clipboard (pbpaste)
  --stdin            Read the new URL from standard input
  --host HOST        Target host to deploy and verify (default: heimdall)
  --file PATH        SOPS file to update (default: secrets/services/proxy.yaml)
  -h, --help         Show this help message
EOF
}

while (($#)); do
  case "$1" in
  --no-deploy)
    deploy=0
    shift
    ;;
  --url-only)
    update_seed=0
    shift
    ;;
  --nodes-file)
    (($# >= 2)) || {
      echo 'Missing value for --nodes-file' >&2
      exit 2
    }
    nodes_file=$2
    shift 2
    ;;
  --clipboard)
    input_mode=clipboard
    shift
    ;;
  --stdin)
    input_mode=stdin
    shift
    ;;
  --host)
    (($# >= 2)) || {
      echo 'Missing value for --host' >&2
      exit 2
    }
    host=$2
    shift 2
    ;;
  --file)
    (($# >= 2)) || {
      echo 'Missing value for --file' >&2
      exit 2
    }
    secrets_file=$2
    shift 2
    ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    echo "Unexpected argument: $1 (do not pass the subscription URL on the command line)" >&2
    usage >&2
    exit 2
    ;;
  esac
done

if ((! update_seed)) && [[ -n $nodes_file ]]; then
  echo '--url-only and --nodes-file cannot be combined.' >&2
  exit 2
fi

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    printf 'Missing required command: %s\n' "$1" >&2
    exit 1
  }
}

require_cmd sops
require_cmd jq
if ((update_seed)) && [[ -z $nodes_file ]]; then
  require_cmd curl
fi
if ((deploy)); then
  require_cmd nix
  require_cmd ssh
fi
if [[ $input_mode == clipboard ]]; then
  require_cmd pbpaste
fi

if [[ ! -f $secrets_file ]]; then
  printf 'Secrets file not found: %s\n' "$secrets_file" >&2
  exit 1
fi
if [[ -n $nodes_file && ! -f $nodes_file ]]; then
  printf 'Nodes file not found: %s\n' "$nodes_file" >&2
  exit 1
fi

url=
case "$input_mode" in
prompt)
  if [[ ! -t 0 ]]; then
    echo 'Interactive prompt requires a TTY (use --stdin or --clipboard instead).' >&2
    exit 2
  fi
  IFS= read -r -s -p 'New subscription URL (hidden): ' url
  printf '\n' >&2
  ;;
clipboard)
  url=$(pbpaste)
  ;;
stdin)
  IFS= read -r url || true
  ;;
esac

# Strip a single trailing CR/LF from pasted/piped input, then validate strictly.
url=${url%$'\n'}
url=${url%$'\r'}

if [[ -z $url ]]; then
  echo 'Subscription URL must not be empty.' >&2
  exit 2
fi
if [[ $url != https://* ]]; then
  echo 'Subscription URL must start with https://.' >&2
  exit 2
fi
if [[ $url =~ [[:space:][:cntrl:]] ]]; then
  echo 'Subscription URL must not contain whitespace or control characters.' >&2
  exit 2
fi

umask 077
workdir=$(mktemp -d)
tmp_sops=
cleanup() {
  rm -rf -- "$workdir"
  if [[ -n $tmp_sops && -e $tmp_sops ]]; then
    rm -f -- "$tmp_sops"
  fi
}
trap cleanup EXIT

run_python_yaml() {
  if command -v python3 >/dev/null 2>&1 && python3 -c 'import yaml' >/dev/null 2>&1; then
    python3 "$@"
  else
    require_cmd nix
    nix develop "$repo_root#tests" --command python3 "$@"
  fi
}

nodes_yaml=$workdir/nodes.yaml
if ((update_seed)); then
  raw_sub=$workdir/raw.yaml
  if [[ -n $nodes_file ]]; then
    cp -- "$nodes_file" "$raw_sub"
  else
    echo 'Downloading subscription to validate nodes...'
    # Pass the URL via curl stdin config so it never appears in process listings.
    url_json=$(printf '%s' "$url" | jq -Rs .)
    if ! printf 'url = %s\n' "$url_json" | curl \
      --fail \
      --silent \
      --show-error \
      --location \
      --max-redirs 5 \
      --proto '=https' \
      --proto-redir '=https' \
      --connect-timeout 10 \
      --max-time 60 \
      --max-filesize 2097152 \
      --user-agent 'ClashMeta/1.19.33' \
      --config - \
      --output "$raw_sub"; then
      echo 'Failed to download subscription; secrets file was not modified.' >&2
      exit 1
    fi
    unset url_json
  fi

  # Extract only proxies: and validate against sing-box-subscription.py rules.
  run_python_yaml - "$raw_sub" "$nodes_yaml" \
    "$repo_root/config/sing-box/config.json" \
    "$repo_root/config/sing-box/policy.yml" <<'PY'
import json
import sys
from pathlib import Path
import yaml

raw_path, out_path, base_path, policy_path = (Path(p) for p in sys.argv[1:5])

base = json.loads(base_path.read_text(encoding="utf-8"))
policy = yaml.safe_load(policy_path.read_text(encoding="utf-8")) or {}
reserved = {o["tag"] for o in base.get("outbounds", []) if isinstance(o, dict) and "tag" in o}
reserved |= {g["tag"] for g in policy.get("groups", []) if isinstance(g, dict) and "tag" in g}

try:
    doc = yaml.safe_load(raw_path.read_text(encoding="utf-8-sig"))
except (OSError, UnicodeError, yaml.YAMLError):
    raise SystemExit("Invalid subscription YAML; secrets file was not modified.") from None

if not isinstance(doc, dict) or not isinstance(doc.get("proxies"), list):
    raise SystemExit("Expected a Clash YAML document with a proxies list.")
nodes = doc["proxies"]
if not nodes:
    raise SystemExit("Empty subscriptions are not allowed.")

allowed = {
    "name",
    "type",
    "server",
    "port",
    "password",
    "sni",
    "skip-cert-verify",
    "udp",
    "alpn",
    "tfo",
}
used = set(reserved)
for node in nodes:
    if not isinstance(node, dict) or node.get("type") != "trojan":
        raise SystemExit("This profile only supports Trojan nodes; refusing to update.")
    if set(node) - allowed:
        raise SystemExit("Unsupported Trojan options found; refusing to update.")
    for field in ("name", "server", "password"):
        if not isinstance(node.get(field), str) or not node[field]:
            raise SystemExit("Missing or invalid Trojan field; refusing to update.")
    if node["name"] in used:
        raise SystemExit("Duplicate or reserved node name; refusing to update.")
    used.add(node["name"])
    port = node.get("port")
    if type(port) is not int or not 1 <= port <= 65535:
        raise SystemExit("Invalid Trojan port; refusing to update.")
    for field in ("skip-cert-verify", "udp", "tfo"):
        if field in node and type(node[field]) is not bool:
            raise SystemExit("Invalid Trojan boolean option; refusing to update.")
    if "sni" in node and (not isinstance(node["sni"], str) or not node["sni"]):
        raise SystemExit("Invalid Trojan SNI; refusing to update.")
    if "alpn" in node and (
        not isinstance(node["alpn"], list)
        or not all(isinstance(x, str) and x for x in node["alpn"])
    ):
        raise SystemExit("Invalid Trojan ALPN; refusing to update.")

out_path.write_text(
    yaml.safe_dump({"proxies": nodes}, allow_unicode=True, sort_keys=False),
    encoding="utf-8",
)
print(f"Validated {len(nodes)} Trojan nodes (stripped all upstream rules/DNS).")
PY
fi

# Atomically update secrets_file via a same-directory temporary copy so a failure
# midway never leaves subscription_url and subscription_nodes out of sync.
secrets_dir=$(cd -- "$(dirname -- "$secrets_file")" && pwd)
orig_mode=$(stat -c '%a' "$secrets_file" 2>/dev/null || stat -f '%Lp' "$secrets_file")
tmp_sops=$(mktemp "$secrets_dir/.proxy-update.XXXXXXXX")
cp -- "$secrets_file" "$tmp_sops"

# Pass JSON-encoded values via stdin so secrets never appear in process arguments.
printf '%s' "$url" |
  jq -Rs . |
  sops set --input-type yaml --output-type yaml --idempotent --value-stdin "$tmp_sops" '["subscription_url"]'
unset url

if ((update_seed)); then
  jq -Rs . <"$nodes_yaml" |
    sops set --input-type yaml --output-type yaml --idempotent --value-stdin "$tmp_sops" '["subscription_nodes"]'
fi

chmod "$orig_mode" "$tmp_sops"
mv -f -- "$tmp_sops" "$secrets_file"
tmp_sops=

if ((update_seed)); then
  printf 'Atomically updated subscription_url and subscription_nodes in %s.\n' "$secrets_file"
else
  printf 'Atomically updated subscription_url in %s.\n' "$secrets_file"
fi

if ((! deploy)); then
  echo 'Skipped deploy (--no-deploy).'
  exit 0
fi

printf 'Deploying %s...\n' "$host"
nix run "$repo_root#deploy" -- "$host" switch

if ((update_seed)); then
  printf 'Verifying sing-box.service on %s...\n' "$host"
  ssh -- "$host" 'systemctl is-active --quiet sing-box.service'
  printf 'Done: %s deployed and sing-box active with updated nodes.\n' "$host"
else
  printf 'Refreshing sing-box-subscription.service on %s...\n' "$host"
  ssh -- "$host" 'sudo systemctl start sing-box-subscription.service && systemctl is-active --quiet sing-box.service'
  printf 'Done: %s deployed and sing-box subscription refreshed.\n' "$host"
fi
