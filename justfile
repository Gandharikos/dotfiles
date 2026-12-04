set shell := ["bash", "-c"]
export NIX_CONFIG := "extra-experimental-features = nix-command flakes pipe-operators"

flake := env('FLAKE', justfile_directory())
user := `whoami`

[private]
default:
    @just --list --unsorted

# ------------------------------------------------------------------------------
# rebuild
# ------------------------------------------------------------------------------

[group('rebuild')]
[no-exit-message]
[positional-arguments]
switch *args:
    nix run .#rebuild -- switch "$@"

[group('rebuild')]
[no-exit-message]
[positional-arguments]
boot *args:
    nix run .#rebuild -- boot "$@"

[group('rebuild')]
[no-exit-message]
[positional-arguments]
test *args:
    nix run .#rebuild -- test "$@"

[group('virtualization')]
[no-exit-message]
vm host="loki":
    sudo systemctl start "install-microvm-{{ host }}.service"
    sudo systemctl start "microvm@{{ host }}.service"

[group('rebuild')]
[no-exit-message]
[positional-arguments]
rollback *args:
    nix run .#rebuild -- rollback "$@"

[group('rebuild')]
[no-exit-message]
[positional-arguments]
deploy host action="switch" *args:
    nix run .#deploy -- "$@"

# ------------------------------------------------------------------------------
# virtualization
# ------------------------------------------------------------------------------

[group('virtualization')]
[no-exit-message]
windows:
    nix run .#windows -- open

[group('virtualization')]
[no-exit-message]
[positional-arguments]
windows-stop timeout="60":
    nix run .#windows -- stop "$1"

[group('virtualization')]
[no-exit-message]
windows-status:
    nix run .#windows -- status

# ------------------------------------------------------------------------------
# install
# ------------------------------------------------------------------------------

[group('install')]
[no-exit-message]
install host target *args:
    nixos-anywhere \
        --flake {{ flake }}#{{ host }} \
        --copy-host-keys \
        --build-on auto \
        {{ args }} \
        {{ target }}

[group('install')]
[no-exit-message]
disko host *args:
    sudo nix --extra-experimental-features "nix-command flakes" run github:nix-community/disko/latest#disko-install -- \
        --write-efi-boot-entries \
        --flake {{ flake }}#{{ host }} \
        {{ args }}

# ------------------------------------------------------------------------------
# dev
# ------------------------------------------------------------------------------

[group('dev')]
[no-exit-message]
[positional-arguments]
check *args:
    nix run .#check -- "$@"

[group('dev')]
[no-exit-message]
[positional-arguments]
regression mode="unit":
    nix run .#regression -- "$@"

[group('dev')]
[no-exit-message]
update *inputs:
    #!/usr/bin/env bash
    set -euo pipefail

    github_token="${GITHUB_TOKEN:-}"
    if [[ -z "$github_token" ]] && command -v gh >/dev/null; then
      github_token="$(gh auth token 2>/dev/null || true)"
    fi
    if [[ -n "$github_token" ]]; then
      export NIX_CONFIG="${NIX_CONFIG}"$'\n'"access-tokens = github.com=$github_token"
    fi

    nix flake update {{ inputs }} --flake {{ flake }}

[group('dev')]
[no-exit-message]
history:
    nix profile history --profile /nix/var/nix/profiles/system

[group('dev')]
[no-exit-message]
repl:
    nix repl {{ flake }}

[group('dev')]
[no-exit-message]
repl-host host=`hostname -s`:
    #!/usr/bin/env bash
    set -euo pipefail

    if [[ "{{ os() }}" == "macos" ]]; then
        nix repl {{ flake }}#darwinConfigurations.{{ host }}
    else
        nix repl {{ flake }}#nixosConfigurations.{{ host }}
    fi

[group('dev')]
[no-exit-message]
dev name="default":
    nix develop {{ flake }}#{{ name }}

# Enter a nix-community/nix-environments shell in the current directory.
[group('dev')]
[no-cd]
[no-exit-message]
[positional-arguments]
env name *args:
    nix develop --no-write-lock-file "github:nix-community/nix-environments#$1" "${@:2}"

[group('dev')]
[no-exit-message]
fmt:
    nix fmt

[group('dev')]
rm program:
    rm -rf "$HOME/.config/{{ program }}"

[group('dev')]
cfg program:
    just rm {{ program }}
    rsync -avz --copy-links config/{{ program }}/ "$HOME/.config/{{ program }}/"

[group('dev')]
add program:
    rm -rf config/{{ program }}/
    mv "$HOME/.config/{{ program }}" config/

# ------------------------------------------------------------------------------
# secret
# ------------------------------------------------------------------------------

[group('secret')]
[positional-arguments]
bootstrap host=`hostname -s`:
    bash "{{ flake }}/scripts/bootstrap-ssh-keys.sh" "{{ flake }}/secrets/{{ user }}/core" "$1"

[group('secret')]
[positional-arguments]
bootstrap-remote host ip:
    bash "{{ flake }}/scripts/bootstrap-ssh-keys.sh" "{{ flake }}/secrets/{{ user }}/core" "$1" "{{ user }}@$2"

# Recover an enrolled FIDO2 SSH handle from the inserted YubiKey.
[group('secret')]
recover-fido2-ssh:
    bash "{{ justfile_directory() }}/scripts/recover-fido2-ssh.sh" "{{ justfile_directory() }}/secrets/{{ user }}/core/keys"

# ------------------------------------------------------------------------------
# utils
# ------------------------------------------------------------------------------

alias fix := repair

[group('utils')]
[no-exit-message]
clean:
    sudo nix profile wipe-history --profile /nix/var/nix/profiles/system --older-than 7d

[group('utils')]
[no-exit-message]
gc:
    sudo nix-collect-garbage --delete-older-than 7d
    sudo nix store optimise

[group('utils')]
[no-exit-message]
gcroot:
    ls -al /nix/var/nix/gcroots/auto/

[group('utils')]
[no-exit-message]
reload:
    nix-direnv-reload

[group('utils')]
[no-exit-message]
verify:
    sudo nix store verify --all

[group('utils')]
[no-exit-message]
repair *paths:
    sudo nix store repair {{ paths }}
