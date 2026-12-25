<!--
@file        docs/SECRETS.md
@description Age-encrypted static secrets, identity boundary and bootstrap procedure.
@author      ca971
@license     MIT
@since       2026-12-20
@see         docs/CHEATSHEET.md, docs/AI-BACKUP.md, docs/CONFIG-INVENTORY.md
-->

# Secrets and age-encrypted dotfiles

The repository is public. `private_` in a chezmoi source name sets permissions;
it does **not** encrypt content. Static dotfile secrets use chezmoi's
`encrypted_*.age` sources, decrypted on apply with age. State, long-lived
identities and session credentials outside that narrow boundary stay local or
in their own encrypted backup.

## Age identity

- Identities: `~/.config/age/dotfiles-yubikey.txt` (mode `600`, parent
  directory `700`) holds two `AGE-PLUGIN-YUBIKEY-…` references — one per
  YubiKey 5C NFC (PIV slot, tagpq recipient, PIN once, touch cached). The key
  material never leaves the hardware; the file is only a reference.
- Public recipients: the managed `chezmoi.toml` `[age] recipients` list (two
  `age1tagpq1…` values). `~/.config/age/dotfiles-yubikey.txt.recipients` holds
  the same two recipients for `just backup-local`.
- `age-plugin-yubikey` must be installed (`brew install age-plugin-yubikey`).
  Decryption asks for the PIV PIN (once per session) and a touch.
- age tries identities in order and stops at the first error: put the plugged
  YubiKey's identity first in the file (the backup key is the second line).
- The old post-quantum file identity (`dotfiles-pq.txt`) is retired: it no
  longer decrypts the sources. Keep the file as an offline artifact only.
- The older `~/.config/age/keys.txt` is an X25519 legacy identity used only by
  `just backup-ai` (the AI memory archive). It is not used by chezmoi. Its
  migration to a post-quantum identity is a separate follow-up.

Generate a fresh identity if needed with `age-keygen -o PATH` (age 1.4's
default is post-quantum), then add its public recipient to
`~/.config/chezmoi/chezmoi.toml`.

## Configuration and bootstrap

The managed source is
`home/dot_config/chezmoi/private_chezmoi.toml` → `~/.config/chezmoi/chezmoi.toml`.
It contains only public configuration:

```toml
encryption = "age"
sourceDir = "~/dotfiles"

[age]
identities = ["~/.config/age/dotfiles-yubikey.txt"]
recipients = ["age1tagpq1…", "age1tagpq1…"]
```

`bootstrap.sh` seeds this config before the first `chezmoi apply`, because
decryption requires the age configuration to be readable first. If the age
identity is absent, bootstrap prints a warning, applies non-encrypted targets
with `--exclude encrypted`, and asks you to restore the identity and run
`just apply`. `just plan` and `just doctor` also verify only non-encrypted
targets when the identity is missing. CI and clean-rooms run without the
identity and use the same exclusion.

## Encrypted targets

| Target | Role |
| --- | --- |
| `~/.config/git/local.gitconfig` | Local Git name, email and signing key path |
| `~/.config/secrets/ai-keys.sh` | Legacy AI API-key environment file |

Their sources are `encrypted_private_*.age` files below `home/`. List them with
`chezmoi --source . managed --include encrypted`. Add or edit with chezmoi so
the ciphertext is always regenerated:

```sh
chezmoi --source . edit ~/.config/git/local.gitconfig
chezmoi --source . add --encrypt ~/.config/path/to/new-secret
```

`chezmoi edit` decrypts into an editor and re-encrypts on save. Check staged
files before committing; a plaintext secret in Git history is compromised even
if a later commit removes it.

## Portable public configs migrated with it

`bat/config`, `bottom/bottom.toml`, `btop/btop.conf`, `cmux/cmux.json`,
`fd/ignore`, `gh/config.yml`, `gh-dash/config.yml`, `k9s/aliases.yaml`,
`ripgrep/config` and `thefuck/settings.py` now follow `home/` like the rest of
the source tree. Gitleaks found no secrets in them at migration time.
The cmux file is JSONC, so its source is `private_cmux.json.tmpl` (a literal
template with no expressions) to keep the strict JSON hook from parsing it.
The four `~/.ssh/local.d/ssh_config_*.conf` fragments are also managed, as
private files; they are configuration, not private keys.

## Deliberately not managed

- **SSH private keys** and their passphrases: generate a per-machine key and
  register its public key; use the OS ssh-agent. Do not copy the ten existing
  private keys just to automate provisioning.
- **`~/.config/gh/hosts.yml`, `gcloud` credentials, Docker auth and similar
  login state**: reauthenticate with `gh auth login`, `gcloud auth login`, etc.
  They are device/session state and rotating them is safer than syncing them.
- **macOS Keychain**: the Git signing-key passphrase, GitHub auth token and
  other app secrets must be entered again.
- **`local/` overrides**: still gitignored and machine-local, but now covered
  by `just backup-local`: an age-encrypted, checksummed archive with a verified
  restore drill. See [`LOCAL-BACKUP.md`](LOCAL-BACKUP.md).
- **AI memory and histories** (`.dsh`, `.codex`, `.claude`, `.hermes`, ...):
  covered by `just backup-ai`, not dotfiles.
- **Large app state, caches and databases**: never copy them wholesale.

## New-machine procedure

1. Clone the dotfiles and run `bootstrap.sh` (or `install.sh`). Without the age
   identity it prepares everything non-encrypted and warns.
2. Install `age-plugin-yubikey`, plug a YubiKey and run
   `age-plugin-yubikey --identity`; write the two `AGE-PLUGIN-YUBIKEY-…`
   lines to `~/.config/age/dotfiles-yubikey.txt` (mode `600`) and the two
   recipients to `~/.config/age/dotfiles-yubikey.txt.recipients`.
3. Run `just apply`; `chezmoi` decrypts the two secret targets.
4. Restore the machine-local overrides: `just restore-local-drill`, then
   `just restore-local` (see [`LOCAL-BACKUP.md`](LOCAL-BACKUP.md)).
5. Reauthenticate and restore app-bound credentials: `git signing-load`,
   `gh auth login`, `gcloud auth login`, Docker login, Keychain entries.
6. Verify with `just doctor` and `just check`.

## Rotation and recovery

- Add a second recipient before relying on a single copy: both the primary and
  an offline recovery identity can decrypt. After changing recipients, use
  chezmoi's forget/re-add recipe from the official encryption FAQ to
  re-encrypt every `encrypted_*.age` file.
- If an identity may have leaked, rotate all secrets, generate a new age
  identity, update `[age]`, and re-encrypt. A public repository means old
  ciphertext must be assumed copied.
- Restore the identity in a disposable `HOME` and run `just apply` as a
  recovery drill; a backup that has never been decrypted is not verified.

See the official [chezmoi age guide](https://www.chezmoi.io/user-guide/encryption/age/)
and [encryption FAQ](https://www.chezmoi.io/faq/encryption/) for key rotation
mechanics.
