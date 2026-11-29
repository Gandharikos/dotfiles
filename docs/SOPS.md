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

| Home Manager data                            | Authorized devices (plus OpenPGP recovery) |
| -------------------------------------------- | ------------------------------------------ |
| `cli.yaml` (Atuin, GitHub and Forgejo)       | eir, tyr, ymir, sigurd, nidhogg, freyr     |
| `u2f.yaml` (local PAM enrollment)            | eir, tyr, ymir, sigurd, freyr              |
| `default.yaml`, `github-copilot`, `wakatime` | eir, tyr, ymir, sigurd, nidhogg            |
| `spotify-player`                             | eir, tyr, ymir, sigurd                     |

The inactive `codeium` and `supermaven` user archives retain their legacy recipients.

### System services

Each service file also has the operator's YubiKey OpenPGP recovery recipient. New service files
start with recovery access only. Add a host to the matching rule when enabling a consumer on it.

| Files under `secrets/services/`                                                                                   | Host recipients                                   |
| ----------------------------------------------------------------------------------------------------------------- | ------------------------------------------------- |
| `adguardhome.yaml`, `proxy.yml`                                                                                   | heimdall                                          |
| `calibre.yaml`, `forgejo.yaml`, `kanidm.yaml`, `linkwarden.yaml`, `mailserver.yaml`, `restic.yaml`, `rsshub.yaml` | athena                                            |
| `mullvad.yaml`                                                                                                    | nidhogg, sigurd                                   |
| `tailscale.yaml` (automatic enrollment)                                                                           | eir, tyr, ymir, sigurd, nidhogg, athena, heimdall |
| `cloudflare.yaml`, `tailscale-admin.yaml` (operator API tokens)                                                   | recovery only                                     |

Before enabling the staged self-hosted applications on Freyr, add Freyr to the rules for Calibre,
Kanidm, Linkwarden, Restic and RSSHub and rewrap those five files. Forgejo on Freyr consumes its
OAuth credential from `kanidm.yaml`. The Actions runner token in `forgejo.yaml` belongs to Athena.

When removing a recipient, update both the creation rule and the encrypted file, then rotate its
SOPS data key. Git history and old system generations retain older ciphertext. To revoke an issued
application credential, rotate it at the service as well.

## Bootstrap a host

`just bootstrap <host>` restores the named host key from its encrypted escrow after checking it
against the tracked public key. `just bootstrap-remote <host> <target>` does the same over an
already authenticated SSH connection to a Linux target. Confirm its existing host fingerprint out of
band before sending an escrowed host key. Both flows leave the user's SSH directory alone. On a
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
SOPS_AGE_KEY_FILE=/run/secrets/johnson-home-age sops decrypt secrets/johnson/cli.yaml >/dev/null
```

On Linux check the user `sops-nix.service`. On macOS check the `org.nix-community.home.sops-nix`
LaunchAgent. Keep the previous system generation and its original encrypted data available until
login and user services have passed. Review user-maintained authorized_keys, third-party services
and the CI `DEPLOY_SSH_KEY` separately before retiring any live copies of the legacy key. Bootstrap
does not delete operator-owned keys.
