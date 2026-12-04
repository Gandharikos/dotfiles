# SOPS and access bootstrap

Garden uses three independent YubiKey credentials for Johnson's interactive SSH access. OpenSSH
server identity, system secret decryption and Home Manager secret decryption are configured
separately.

| Material                                                        | Installed for                                         | Purpose                                                                            |
| --------------------------------------------------------------- | ----------------------------------------------------- | ---------------------------------------------------------------------------------- |
| Three FIDO2 public keys in `secrets/johnson/core/keys/`         | Johnson's managed authorized keys                     | Login with aegis, janus or mimir using the corresponding local handle and hardware |
| Machine's Ed25519 SSH host key                                  | root                                                  | Identify the server and decrypt its system SOPS files                              |
| Native age identity in `secrets/johnson/identities/<host>.yaml` | johnson, mode 0400 at `/run/secrets/johnson-home-age` | Decrypt that device's Home Manager files                                           |
| Operator's OpenPGP recipient                                    | Offline recovery                                      | Recover machine-specific envelopes and maintain encrypted files                    |

The host key unlocks the device's encrypted age identity during system activation. Home Manager
reads the runtime identity on Linux and macOS. It never needs read access to the private SSH host
key. Hosts without Home Manager secrets need no user identity.

## Which files each device can read

The creation rules in `.sops.yaml` and the recipients on each encrypted file must agree.

All application credentials are SOPS YAML files under `secrets/johnson/credentials/`. Whole-file
secrets use a `data` field so Home Manager installs exactly the original file contents. Local PAM
enrollment stays in `secrets/johnson/u2f.yaml`.

| Home Manager data                                                                      | Authorized devices (plus OpenPGP recovery) |
| -------------------------------------------------------------------------------------- | ------------------------------------------ |
| `credentials/{atuin,github,forgejo}.yaml`                                              | eir, tyr, ymir, sigurd, nidhogg, freyr     |
| `u2f.yaml` (local PAM enrollment)                                                      | eir, tyr, ymir, sigurd, freyr              |
| `credentials/{github-copilot,gmail,google-ai,openrouter,spotify,tavily,wakatime}.yaml` | eir, tyr, ymir, sigurd, nidhogg            |
| `credentials/spotify-player.yaml`                                                      | eir, tyr, ymir, sigurd                     |

No current SOPS rule uses the legacy user SSH-derived age recipient. Check undeclared hosts and
external Git accounts separately before retiring the old SSH key, and revoke or rotate any
still-valid credentials it could decrypt from Git history.

### System services

Each service file also has the operator's YubiKey OpenPGP recovery recipient. New service files
start with recovery access only. Add a host to the matching rule when enabling a consumer on it.

| Files under `secrets/services/`                                 | Host recipients                                   |
| --------------------------------------------------------------- | ------------------------------------------------- |
| `adguardhome.yaml`, `proxy.yaml`                                | heimdall                                          |
| `calibre.yaml`, `kanidm.yaml`, `linkwarden.yaml`, `rsshub.yaml` | freyr                                             |
| `mailserver.yaml`                                               | athena                                            |
| `restic.yaml`                                                   | athena, freyr                                     |
| `mullvad.yaml`                                                  | nidhogg, sigurd                                   |
| `tailscale.yaml` (automatic enrollment)                         | eir, tyr, ymir, sigurd, nidhogg, athena, heimdall |
| `cloudflare.yaml`, `forgejo.yaml`, `tailscale-admin.yaml`       | recovery only                                     |

Forgejo on Freyr consumes its OAuth credential from `kanidm.yaml`. The Actions runner token in
`forgejo.yaml` is not installed by any current host module.

When removing a recipient, update both the creation rule and the encrypted file, then rotate its
SOPS data key. Git history and old system generations retain older ciphertext. To revoke an issued
application credential, rotate it at the service as well.

## Kanidm administrator recovery on Freyr

`secrets/services/kanidm.yaml` holds OAuth client secrets. Kanidm's NixOS startup hook provisions
the directory and its clients once, after the enabled generators have written their client secrets.
The hook generates a fresh `idm_admin` password on each Kanidm service start. That credential has no
automatic expiry between starts. The `admin` account is reserved for local recovery.

Before the first switch, sign in as `johnson` with a passkey in a fresh session and verify the
delegated Kanidm administration privileges you actually need. Garden declares application groups for
Johnson. Kanidm administration rights require their own verification. Confirm access to Freyr's
privileged console independently of Kanidm and keep that session open.

After switching, confirm that `kanidm.service` completed startup and test an existing OAuth login.
The new configuration leaves the old `admin` password valid in the directory until you rotate it.
From the trusted console, use the running server's `kanidmd` binary as root or as the `kanidm` user.
To retire the old password without retaining the generated replacement:

```sh
kanidmd scripting recover-account -c /etc/kanidm/server.toml admin >/dev/null
```

Check its exit status. The same local recovery mechanism remains available during an emergency. An
older system generation can reinstall both historical passwords when Kanidm starts. After a rollback
and a subsequent switch forward, repeat the rotation. See the
[Kanidm recovery documentation](https://kanidm.github.io/kanidm/stable/server_configuration.html#default-admin-accounts).

## Bootstrap a host

From the dotfiles checkout, `nix run .#bootstrap -- <host>` validates the escrowed key against the
tracked public key and installs it **locally**. Omitting `<host>` selects the local short hostname.
To install on a remote Linux machine instead, use `nix run .#bootstrap -- <host> <user@target>`. A
bare target uses the current username for SSH. In both modes the escrow directory is
`secrets/<local-user>/core` under the checkout (override the checkout directory with `FLAKE`).
`just bootstrap` and `just bootstrap-remote <host> <target>` remain shortcuts.

Use an already authenticated SSH connection to the target. Confirm its existing host fingerprint out
of band before sending an escrowed host key. Both flows leave the user's SSH directory alone. On a
fresh installation use the installer/console or an explicitly authorized operator key for the
initial connection.

Use these recipes only for a machine with a matching escrow pair. A machine enrolled with an
existing host identity (e.g. Freyr) keeps that identity. On tmpfs-root hosts the running system uses
`/persist/etc/ssh`; bootstrap writes `/etc/ssh` for initial installation. For an existing persistent
installation verify the active host identity at the configured persistent path before switching. Do
not bootstrap again solely to migrate Home Manager.

## Enroll a new Home Manager device

1. Verify the actual host public key over the console or another trusted channel. Register its
   SSH-derived age recipient under a unique host alias in `.sops.yaml`.
2. Add an exact rule for `secrets/johnson/identities/<host>.yaml` above the personal catch-all. Set
   recipients to that host and operator OpenPGP only. On the trusted operator machine generate one
   fresh native age identity directly into its encrypted envelope. Substitute the new host name
   below and use a new destination (do not replace an existing identity).

   ```bash
   set -o pipefail
   envelope=secrets/johnson/identities/NEW-HOST.yaml
   test ! -e "$envelope" && age-keygen | jq -Rs '{identity: .}' |
     sops encrypt --input-type json --output-type yaml --filename-override "$envelope" --output "$envelope"
   ```

3. Register the **public** age recipient printed by age-keygen as an `hm_<host>` alias. Add it only
   to the user files this Home Manager configuration consumes. With an existing authorized identity,
   run `sops updatekeys -y <file>` for each affected file. Include the new encrypted envelope in the
   Git flake source.
4. For device removal, remove its recipients and rotate SOPS data keys for the affected files.
   Invalidate any application credential the former device must no longer use.

## First switch and rollback

Before a future switch, keep a console or current admin session open. Test each physical key
separately against the current server (see `docs/SSH_CONFIG.md`) and compare the target's actual
host recipient with its identity-envelope recipient. After switching, check that Johnson can read
the user age identity and decrypt a file intended for this host:

```bash
test -r /run/secrets/johnson-home-age
SOPS_AGE_KEY_FILE=/run/secrets/johnson-home-age sops decrypt secrets/johnson/credentials/atuin.yaml >/dev/null
```

On Linux check the user `sops-nix.service`. On macOS check the `org.nix-community.home.sops-nix`
LaunchAgent. Keep the previous system generation and its original encrypted data available until
login and user services have passed. Review user-maintained authorized_keys, third-party services
and the CI `DEPLOY_SSH_KEY` separately before retiring any live copies of the legacy key. Bootstrap
does not delete operator-owned keys.
