<!--
@file        docs/YUBIKEY.md
@description Hardware-key (YubiKey 5C NFC) identity runbook: FIDO2 SSH keys,
              age identity and the verification/rotation procedure.
@author      ca971
@license     MIT
@since       2026-12-24
@see         docs/SSH-AGENT.md, docs/SECRETS.md, docs/GIT-CONFIG.md
-->

# YubiKey identity runbook (two YubiKey 5C NFC)

The two YubiKey 5C NFC keys are the hardware identity for everything that is
identity or secret material: SSH authentication, Git commit signing, the age
identity and (optionally) the GPG subkeys. Both keys are enrolled for every
role: the second one is the backup and is stored separately.

The enrollment is interactive (PIN + touch), so it is run manually from a
terminal on the machine; the repository provides the procedure and the
`just yubikey-status` check.

## Prerequisites

- OpenSSH with FIDO2 support: `ssh -Q key | grep sk-ssh-ed25519`.
- `libfido2` (macOS: `brew install libfido2`), `yubikey-manager` (`ykman`) is
  optional for detection.
- Both YubiKeys, a PIN set on each (PIV PIN and FIDO2 PIN).

## 1. SSH: one FIDO2 key per YubiKey

Generate a resident, PIN-verified `ed25519-sk` credential on each key:

```sh
# key 1 (primary)
ssh-keygen -t ed25519-sk -O resident -O verify-required \
  -C "$(git config user.email) yubikey-1" -f ~/.ssh/keys/id_yubikey_1
# key 2 (backup)
ssh-keygen -t ed25519-sk -O resident -O verify-required \
  -C "$(git config user.email) yubikey-2" -f ~/.ssh/keys/id_yubikey_2
```

`-O resident` stores the credential on the YubiKey itself (it can be
re-discovered with `ssh-add -K`), `-O verify-required` asks for the PIN.

Register **both** public keys:

- GitHub → Settings → SSH and GPG keys → add `id_yubikey_1.pub` and
  `id_yubikey_2.pub` as **Authentication Keys** and as **Signing Keys**.
- `~/.ssh/allowed_signers`: add one line per key (the public key blob and the
  email used for signing).
- The YubiKeys are the **root** signing identity: `git yktag <tag> ...` and
  `git ykcommit ...` sign tags/releases and critical commits with
  `id_yubikey_1` (the second key is the fallback; switch when the first is
  lost or rotated). Daily commits use the software ed25519 key
  (`user.signingkey`), see [`GIT-CONFIG.md`](GIT-CONFIG.md).

On **macOS** the Apple `ssh-agent` cannot sign with FIDO2 `sk-` keys, and
`/usr/bin/ssh-keygen` has no security-key provider: keep the sk key **out of
the agent** and let `ssh-keygen` talk to the YubiKey directly (PIN + touch).
`gpg.ssh.program = ssh-keygen` resolves to the Homebrew OpenSSH in PATH,
which carries the FIDO2 provider. `git signing-load` skips the agent for sk
keys on Darwin.

On Linux the agent can sign with sk keys; load one for the day:

```sh
ssh-add -t 8h ~/.ssh/keys/id_yubikey_1   # touch + PIN
ssh-add -l                           # sk-ssh-ed25519@openssh.com entry
```

`git signing-load` reads `user.signingkey` and uses `ssh-add -t` (see
[SSH-AGENT.md](SSH-AGENT.md)). If an automated agent cannot push over SSH,
ask the user to activate the connection with `git-ssh-auth`
(default `8h`; optional OpenSSH duration such as `git-ssh-auth 12h`; FIDO2
PIN + touch), then retry; do not silently fall back to HTTPS.

## 2. age identity on the YubiKey

`age` supports hardware-backed identities through plugins. The PIV applet
route is `age-plugin-yubikey`:

```sh
brew install age-plugin-yubikey ykman        # or cargo install age-plugin-yubikey
age-plugin-yubikey --list
age-plugin-yubikey --generate --name dotfiles --touch-policy cached
```

One identity per YubiKey: `dotfiles-1` (serial 41177626) and `dotfiles-2`
(serial 41177625). The two `AGE-PLUGIN-YUBIKEY-…` references live in
`~/.config/age/dotfiles-yubikey.txt`; the two `age1tagpq1…` recipients in
`chezmoi.toml` `[age] recipients` and in
`~/.config/age/dotfiles-yubikey.txt.recipients` (for `just backup-local`).

age tries identities in order and stops at the first error, so the plugged
YubiKey's line must be first in the identity file (dotfiles-1 is first; with
the backup key, swap the lines). The retired post-quantum identity
(`dotfiles-pq.txt`) no longer decrypts the sources.

To rebuild the identity references on a new machine (or after reinstalling),
plug each YubiKey in turn and run:

```sh
just restore-age-identity     # merges age-plugin-yubikey --identity/--list
just restore-age-identity --check
```

Without a YubiKey, restore `~/.config/age/dotfiles-yubikey.txt` from Proton
Pass; the script never invents or exports private key material.

## 3. GPG (optional)

The OpenPGP applet can hold the GPG subkeys (`gpg --card-status`,
`gpg --edit-card` → `keytocard`). Use `age-plugin-yubikey` for the age path;
GPG is only needed for the few services that still require it.

## 4. Verify

```sh
just yubikey-status          # FIDO2 support, keys, allowed_signers, agent
git signing-doctor --github  # GitHub signing keys and the active allowed_signers
ssh-add -l                   # the sk- key is loaded
echo test | ssh-keygen -Y sign -n git -f ~/.ssh/keys/id_yubikey_1.pub   # touch
```

`just doctor` runs `scripts/yubikey-status.sh`; it never fails on a machine
without a YubiKey (CI clean-rooms), it only reports.

## 5. Loss, backup and rotation

- Both keys are enrolled for every role. Keep key 2 offline in a safe place.
- Lost key: remove its public key from GitHub, `allowed_signers` and
  `user.signingkey`, then enroll a replacement on the spare YubiKey.

### Signing with the backup YubiKey (key 1 lost or unavailable)

Daily commits use the software key (`user.signingkey` =
`id_signing_ed25519.pub`) and keep working without any YubiKey. The root
signatures (`git yktag` / `git ykcommit`) default to `id_yubikey_1.pub`; pick
the backup key with `GIT_YUBIKEY_KEY` (or pass `-c user.signingkey=…`
explicitly):

```sh
GIT_YUBIKEY_KEY=id_yubikey_2 git ykcommit -m "fix: critical change"
GIT_YUBIKEY_KEY=id_yubikey_2 git yktag v1.2.3 -m "release v1.2.3"
git -c user.signingkey=$HOME/.ssh/keys/id_yubikey_2.pub commit -S -m "…"
git -c user.signingkey=$HOME/.ssh/keys/id_yubikey_2.pub tag -s v1.2.3 -m "…"
```

`id_yubikey_2.pub` is already in `~/.ssh/allowed_signers` (`namespaces="git"`)
and registered on GitHub as a signing key (`yubikey-2`), so signatures verify
locally (`git log --show-signature`, `git tag -v`) and on GitHub. SSH
authentication to GitHub falls back automatically — `~/.ssh/config.d/10-github.conf`
lists `id_yubikey_1` then `id_yubikey_2`; `Host github-fallback` forces key 2.
For the age identity, put the `dotfiles-2` line first in
`~/.config/age/dotfiles-yubikey.txt` (age stops at the first error). Remove the
lost key from GitHub (authentication and signing), from `allowed_signers`, from
`~/.ssh/config.d/10-github.conf` and from any `user.signingkey`; then enroll a
replacement on the spare YubiKey.
- Rotation: generate a new credential on both keys, register both, switch
  `user.signingkey`, replace the active allowed-signers line, run
  `git signing-doctor --github`, then retire the old GitHub key.
- The passphrase-free FIDO2 credential is protected by the PIN and the
  physical touch; never store the `.pub` private half elsewhere.

See [`SSH-AGENT.md`](SSH-AGENT.md), [`GIT-CONFIG.md`](GIT-CONFIG.md) and
[`SECRETS.md`](SECRETS.md).
