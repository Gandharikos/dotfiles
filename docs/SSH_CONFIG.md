# SSH Configuration with YubiKey FIDO2

## Overview

Home Manager SSH configuration supporting:

- Three explicitly authorized Garden login keys (aegis, janus and mimir)
- YubiKey FIDO2 hardware authentication
- No SSH agent forwarding or GPG-backed SSH authentication by default
- Per-host OpenPGP socket forwarding is independent of SSH authentication
- Pre-configured host aliases

## NixOS server policy

The shared OpenSSH server refuses SSH agent forwarding (`ssh -A`). It allows remote Unix-socket
forwarding (`RemoteForward`) for OpenPGP, but denies local forwarding to server-side Unix sockets.
Native sshd listens on port 22. For FIDO keys it requires both user presence and user verification;
individual authorized keys cannot waive the presence check with `no-touch-required`. This does not
exclude ordinary public keys or configure Tailscale SSH. Use `ssh ymir` on the LAN (`ymir.local`)
and `tailscale ssh ymir` on the Tailnet; there is no alternate native SSH port.

Before activating on `ymir`, have a working local console and the previous generation available. Use
a test activation first. From another device, open fresh, non-multiplexed connections
(`ssh -S none`): test native LAN login with both primary and spare keys, then test Tailscale SSH
separately. Port 2222 should no longer listen. Check the OpenPGP forward if used. If any required
path fails, restore the previous generation from the console rather than switching permanently.

## Quick Start

### Step 1: Configure YubiKeys

YubiKey names and serial numbers are defined together in `modules/common/dot/yubikey.nix`:

```nix
dot.device = {
  capabilities.yubikey = true;
  yubikeys = {
    aegis.serial = "29642951";
    janus.serial = "30805408";
    mimir.serial = "32226619";
  };
};
```

### Step 2: Enable SSH Configuration

In a host configuration, set the Home Manager options for the user:

```nix
{
  home-manager.users.johnson = {
    my.ssh = {
      enable = true;
      enableFido2 = true;
    };
    my.security.gpg = {
      enable = true;
      enableSshSupport = false;
    };
  };
}
```

Inside a Home Manager module under `users/johnson/home/`, use `my.ssh` and `my.security.gpg`
directly. The `dot.device.yubikeys` label configuration above remains a system option.

### Step 3: Rebuild System

```bash
cd ~/.dotfiles
just switch
```

### Step 4: Verify Configuration

```bash
# Check which identity matches the inserted card
ssh -G github.com | grep identityfile

# Test SSH connection
ssh -T git@github.com
```

---

## Configuration Options

### Option 1: FIDO2 Only (Maximum Security)

```nix
my.ssh.enableFido2 = true;
```

**Characteristics:**

- ⭐⭐⭐⭐⭐ Maximum security
- ⚠️ Must have YubiKey to SSH
- SSH uses `dot.device.yubikeys` to match the inserted card's serial to `~/.ssh/id_<name>`.
- It does not try other handles or fall back to a default software SSH key.

### Clients without local hardware

When managed SSH is enabled and `my.ssh.enableFido2 = false` (the default when
`dot.device.capabilities.yubikey = false`), the client uses `~/.ssh/id_ed25519` as its default
identity file. Provision that key on the client and authorize its public key only on the
destinations that need it. This option does not install a private key or change Garden's server-side
authorized keys. Server-side hardware support is not required to verify a FIDO2 SSH signature.

## Generate a new FIDO2 key only when replacing hardware

### SSH PIN prompts on NixOS desktops

Graphical NixOS hosts use the configured OpenSSH askpass helper with `SSH_ASKPASS_REQUIRE=prefer`. A
local terminal with `WAYLAND_DISPLAY` or `DISPLAY` prefers a dialog; an interactive TTY or an SSH
session without a display still prompts in the terminal. The display environment belongs to the
client, not the destination host. After switching, start a fresh login session to pick up the
variables. This does not configure GPG pinentry or change SSH authentication methods.

### Generate keys for each YubiKey

```bash
# Generate FIDO2 resident keys
ssh-keygen -t ed25519-sk -O resident -O verify-required -C "johnson@aegis" -f ~/.ssh/id_aegis
ssh-keygen -t ed25519-sk -O resident -O verify-required -C "johnson@janus" -f ~/.ssh/id_janus
ssh-keygen -t ed25519-sk -O resident -O verify-required -C "johnson@mimir" -f ~/.ssh/id_mimir

# Each requires: Touch YubiKey → Enter PIN → Touch again

# Change YubiKey PIN (if still default 123456)
ykman fido access change-pin

# Copy public keys to project
cp ~/.ssh/id_{aegis,janus,mimir}.pub ~/.dotfiles/secrets/johnson/core/keys/

# Rebuild
cd ~/.dotfiles && just switch

# Add to servers
ssh-copy-id -i ~/.ssh/id_aegis.pub user@server
# Or batch add
~/.dotfiles/scripts/yubikey-ssh-setup.sh batch

# Add to GitHub
gh ssh-key add ~/.ssh/id_aegis.pub --title "YubiKey Aegis"
gh ssh-key add ~/.ssh/id_janus.pub --title "YubiKey Janus"
gh ssh-key add ~/.ssh/id_mimir.pub --title "YubiKey Mimir"
```

---

## YubiKey Management

### Your YubiKeys

| Name  | Serial   | Type            | Purpose         |
| ----- | -------- | --------------- | --------------- |
| aegis | 29642951 | YubiKey 5C Nano | Portable/Travel |
| janus | 30805408 | YubiKey 5 NFC   | Backup/Office   |
| mimir | 32226619 | YubiKey 5C NFC  | Primary/Daily   |

### Identify Current YubiKey

```bash
# Quick identification
identify-yubikey

# Manual check
ykman info | grep "Serial number"
```

### Switch YubiKey

Insert just the YubiKey you want to use. SSH checks its serial number without asking for a PIN and
only offers the corresponding local handle. With no recognized card, multiple cards, or a missing
handle, no FIDO2 identity is selected. Use `ssh -G sigurd | grep '^identityfile '` to check the
selection. `identityfile none` suppresses OpenSSH's default software key files.

---

## Pre-configured Hosts

The following host aliases are pre-configured:

```bash
ssh heimdall  # → heimdall.local:22 (home LAN management)
ssh loki      # → localhost:10022 (MicroVM, run on ymir)
ssh sigurd    # → sigurd.local
ssh ymir      # → ymir.local
ssh nidhogg   # → nidhogg.local

git clone git@github.com:user/repo.git  # GitHub
```

---

The `loki` alias now refers to the MicroVM formerly named `mimir`, not the retired laptop. Its
loopback endpoint is on ymir, so connect to ymir first before using this alias. Loki remains
stateless and generates fresh SSH host keys on boot; no image or escrow restore is required. The
YubiKey named `mimir` is unrelated and keeps its existing key names.

The client prompts on first use and records the accepted key in `~/.ssh/known_hosts_loki`. A changed
key is rejected. After an intentional fresh boot, verify the new fingerprint from a trusted guest
console (`ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub`), then remove the old entry with
`ssh-keygen -R '[localhost]:10022' -f ~/.ssh/known_hosts_loki` and reconnect. Do not accept a key
change based only on the fingerprint presented over the SSH connection.

The `heimdall` alias uses the LAN name `heimdall.local`, not Tailscale SSH. If mDNS is unavailable
on the home LAN, use `ssh -o HostName=192.168.8.2 -o StrictHostKeyChecking=yes heimdall` with the
previously verified IP host key. See the [LAN gateway record](heimdall/lan-gateway.md) for
activation scope.

## Usage Examples

### FIDO2 Mode (enableFido2 = true)

```bash
# Must have YubiKey
$ identify-yubikey
✓ Detected YubiKey: mimir ✓

$ ssh sigurd
→ Touch YubiKey
✅ Connected (using id_mimir FIDO2)

# Without YubiKey
$ ssh sigurd
❌ Failed: "No FIDO authenticator found"
```

### Check each physical key before a switch

Keep the current admin session open. On the operator workstation confirm each existing handle's
public fingerprint against its tracked public key. For resident credentials, run
`just recover-fido2-ssh` with one YubiKey inserted. The recipe downloads handles in a private
temporary directory, matches them against the tracked public keys, and installs only missing handles
in `~/.ssh/`. Repeat for each card you want to use. For non-resident credentials, restore the
original handle. The tracked .pub file alone does not sign. Test each card in turn using the
verified address/port of the same host:

```bash
ssh -F /dev/null -o IdentityAgent=none -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes \
    -i ~/.ssh/id_janus -p 22 johnson@HOST true
```

Repeat with `id_aegis` and `id_mimir`. This opens a fresh connection and offers just the named
handle. After cutover review any mutable authorized_keys and any CI credential authorized outside
Garden.

---

## Troubleshooting

### "sign_and_send_pubkey: signing failed for ED25519-SK"

**Cause:** YubiKey not touched or timeout

**Solution:**

1. Wait for YubiKey LED to blink
2. Touch the metal contact
3. Retry connection

### "Provider internal returned failure"

**Cause:** Wrong PIN or not set

**Solution:**

```bash
# Check FIDO2 info
ykman fido info

# Change PIN
ykman fido access change-pin

# If forgot PIN, reset (deletes all FIDO2 credentials)
ykman fido reset  # ⚠️ Use carefully
```

### "No FIDO device available"

**Cause:** YubiKey not detected

**Solution:**

```bash
# Check YubiKey
ykman list

# Check FIDO2 status
ykman fido info

# macOS: Check USB connection
system_profiler SPUSBDataType | grep -A 5 Yubikey

# Linux/NixOS: Restart pcscd
sudo systemctl restart pcscd
```

### SSH still uses GPG Agent

**Cause:** GPG SSH support not disabled

**Solution:**

```bash
# Ensure GPG config has
my.security.gpg.enableSshSupport = false;

# Restart GPG agent
gpgconf --kill gpg-agent
exec $SHELL

# Verify
echo $SSH_AUTH_SOCK  # Should not contain gpg-agent
```

---

## Security Best Practices

### 1. Change Default PIN

```bash
# Change FIDO2 PIN (default: 123456)
ykman fido access change-pin

# Use strong PIN (8+ digits)
```

### 2. Backup Strategy

- **Primary:** mimir (daily use)
- **Backup 1:** janus (office safe)
- **Backup 2:** aegis (home secure location)

### 3. Test All YubiKeys

```bash
# Ensure each YubiKey works
for key in aegis janus mimir; do
  echo "Test $key..."
  # Insert corresponding YubiKey
  read -p "Insert $key and press Enter"
  ssh -T git@github.com || echo "Failed!"
done
```

### 4. Regular Backups

```bash
# Backup public keys
mkdir -p ~/Documents/ssh-backups
cp ~/.ssh/id_*.pub ~/Documents/ssh-backups/
cp ~/.dotfiles/secrets/johnson/core/keys/id_*.pub ~/Documents/ssh-backups/

# Document YubiKey purposes
cat > ~/Documents/ssh-backups/mapping.txt <<EOF
aegis (29642951): Travel, temporary workstations
janus (30805408): Development servers, testing
mimir (32226619): Production servers, GitHub
EOF
```

---

## Files and Locations

`users/johnson/home/cli/security/ssh.nix` defines `my.ssh` options, host aliases, FIDO2 identity
selection, and GPG agent forwarding.

```
~/.dotfiles/
├── modules/common/dot/yubikey.nix         # YubiKey identifiers config
├── users/johnson/home/
│   └── cli/security/ssh.nix               # SSH options, host aliases, and keys
├── secrets/johnson/core/
│   ├── id_ed25519.pub                     # Retired login key (legacy recovery)
│   └── keys/
│       ├── id_aegis.pub                   # Aegis FIDO2 public key
│       ├── id_janus.pub                   # Janus FIDO2 public key
│       ├── id_mimir.pub                   # Mimir FIDO2 public key
│       ├── YUBIKEYS.md                    # YubiKey serial mapping
│       └── identify-yubikey.sh            # Identification script
├── scripts/yubikey-ssh-setup.sh           # Setup helper script
├── examples/ssh-config.nix                # Configuration examples
└── docs/SSH_CONFIG.md                     # This document

~/.ssh/
├── id_aegis.pub -> (nix store)            # Linked from nix store
├── id_janus.pub -> (nix store)            # Linked from nix store
├── id_mimir.pub -> (nix store)            # Linked from nix store
└── config                                 # Generated by Home Manager

~/.local/bin/
└── identify-yubikey                       # YubiKey ID helper
```

---

## Quick Reference

```bash
# Check configuration
ssh -G github.com | grep identityfile

# Identify YubiKey
identify-yubikey

# List loaded keys
ssh-add -L

# Test GitHub
ssh -T git@github.com

# Change YubiKey PIN
ykman fido access change-pin

# Setup helper
~/.dotfiles/scripts/yubikey-ssh-setup.sh help
```

---

## See Also

- **Configuration Example:** `examples/ssh-config.nix`
- **YubiKey Mapping:** `secrets/johnson/core/keys/YUBIKEYS.md`
- **Home Manager SSH Module:** `users/johnson/home/cli/security/ssh.nix`
- **Setup Script:** `scripts/yubikey-ssh-setup.sh`
