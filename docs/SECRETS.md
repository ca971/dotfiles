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

## Env vault — single source of truth for local env and secrets

`~/.config/secrets/vault.age` is the one place for machine-local environment
variables and API keys (AI providers, data providers, `BTC_*` settings…). It is
an age-encrypted dotenv file; the chezmoi source is
`home/dot_config/private_secrets/private_vault.age` (`private_` → 600). The recipients
are the two YubiKey PIV identities (`~/.config/age/dotfiles-yubikey.txt.recipients`).
Unlike the `encrypted_*.age` targets, chezmoi does **not** decrypt it: it is
managed as a normal private file and only `dot-secrets` decrypts it.

### Unlock model

The plaintext never rests in the home directory. `dot-secrets unlock` decrypts
with the YubiKey (PIV PIN + touch) and writes a 0600 session cache under
`$XDG_RUNTIME_DIR/dotfiles-secrets/` (Linux) or
`$TMPDIR/dotfiles-secrets-$UID/` (macOS/BSD). The cache has a TTL (default
8 h); the generated `env.sh` carries the expiry guard, so a stale cache stops
exporting anything.

```sh
dot-secrets unlock      # PIN PIV + touch → 8h session cache
dot-secrets status      # locked / unlocked, expiry
dot-secrets lock        # drop the cache now
```

Every shell hook loads the cache at startup: zsh (`~/.zshenv`) and bash
(`shells/shared/env.sh`) source `env.sh` directly; fish, nushell and PowerShell
call `dot-secrets export --shell fish|json`. Child processes inherit the
environment — **Neovim** (`vim.env`), **tmux**, **herdr** and any agent started
from the shell see the variables. A GUI-launched Neovim has no shell
environment, so `core/secrets.lua` reads the same session cache directly (fast
cache path, async CLI fallback only); `:AIStatus` / `:AIReload` show the vault
state and reload the AI keys. See `docs/NVIM.md`.

**A shell opened before the unlock keeps its old environment** — the cache is
read at shell startup, so `dot-secrets status` can say `unlocked` while
`env | grep API` is still empty in that terminal. In zsh, fish and bash the
`dot-secrets` shell wrapper reloads the variables into the current shell
right after a successful `unlock` (or `edit`), so no manual `eval` is needed:

```sh
dot-secrets unlock      # also exports the variables into this shell
```

The wrapper sets `DOTFILES_SECRETS_AUTOEXPORT=1` for the CLI, which suppresses
the "eval ..." hint because the reload follows immediately. Shells without a
wrapper (nushell, PowerShell), or an unlock done in another terminal, still
load the cache by hand:

```sh
eval "$(dot-secrets export)"     # zsh / bash — same variables as a new shell
```

or simply open a new shell (`exec zsh`). `dot-secrets status` prints this
reminder when the cache is unlocked but the calling shell has none of the
vault variables.

```sh
dot-secrets list        # variable names only (never values)
dot-secrets get NAME    # one value
dot-secrets run -- cmd  # run a command with the vault env
dot-secrets edit        # decrypt → $EDITOR → validate → re-encrypt
dot-secrets check       # validate the vault format
```

### Rebuilding the age identity from a YubiKey

The identity file `~/.config/age/dotfiles-yubikey.txt` contains only public
`AGE-PLUGIN-YUBIKEY-…` references; the private key stays in the YubiKey PIV
slot. On a new machine, plug a YubiKey that holds a dotfiles identity and run:

```sh
just restore-age-identity        # or: dot-secrets restore-identity
just restore-age-identity --check
```

The script calls `age-plugin-yubikey --identity` and `--list`, merges any
existing lines with the connected key(s), writes the identity and recipients
files with mode 600, and is safe to re-run for the backup YubiKey. If no
YubiKey is available, the identity cannot be reconstructed from nothing:
restore the file from Proton Pass, then run `just apply` and
`dot-secrets unlock`. Never store the PIV private key or a passphrase in the
repository.

### Vault format

`NAME=VALUE` lines, `#` comments, values literal (no shell expansion). Use
`dot-secrets edit`: it validates the syntax, re-encrypts to the YubiKey
recipients, refreshes an open session cache and runs `chezmoi add` when
chezmoi is available. The vault is one file for **both** secrets and
non-secret local env (`STARSHIP_THEME`, `BTC_*`…).

### What replaced what

- `local/secrets.zsh` (interactive zsh only) — removed.
- `~/.config/secrets/ai-keys.sh` (legacy, never sourced) — removed.
- the `export`s of `local/local.env` — moved into the vault; the file now only
  carries local shell functions.
- Neovim's `.env` loading was removed: `core/secrets.lua` now takes the AI
  provider keys from the dot-secrets session cache (or inherits them from the
  shell), exposes `:AIStatus` / `:AIReload` and never calls the CLI
  synchronously — see `docs/NVIM.md`.
- WezTerm's `local/secrets.lua` support was removed: `lib/secrets.lua` reads the
  same dot-secrets session cache (`env.json`) and still lets `WEZTERM_*`
  environment variables override it. A local `secrets.lua` is rejected by
  `scripts/validate-local-overrides.sh`.

## Audit and intrusion check

`dot-secrets audit` is the first stop when the vault may have been touched:

```text
vault        : ~/.config/secrets/vault.age — 5702 bytes, mode 600, sha256 …
ciphertext   : age ✓
recipients   : 2
source       : identical to the chezmoi source ✓
last commit  : <hash> <date> <subject>
signature    : good ✓
secrets dir  : mode 700 ✓
cache        : unlocked — 15 vars, expires in 109m   (or: locked)
leaks        : 0
dot-secrets: audit OK
```

It checks: vault mode 600 and age header, recipient count, deployed vault ==
`~/dev/src/github.com/ca971/dotfiles/home/dot_config/private_secrets/private_vault.age`, the last git
commit touching it is signed, `~/.config/secrets` is 700, cache files are 600,
and it greps the shell history files for plaintext copies of any unlocked
value.

Manual checks, in order:

```sh
git -C ~/dev/src/github.com/ca971/dotfiles log --show-signature --stat -- home/dot_config/private_secrets/private_vault.age
cmp ~/.config/secrets/vault.age ~/dev/src/github.com/ca971/dotfiles/home/dot_config/private_secrets/private_vault.age
dot-secrets list | wc -l          # 15 expected names
ls -ld ~/.config/secrets; ls -l "$TMPDIR/dotfiles-secrets-$(id -u)"
git -C ~/dev/src/github.com/ca971/dotfiles status --short  # unexpected local changes?
```

A re-encryption (different age nonce, same plaintext) is what `dot-secrets
edit` does on every save: compare the old and new plaintext to be sure:

```sh
git show <old>:home/dot_config/private_secrets/private_vault.age >/tmp/old.age
age -d -i ~/.config/age/dotfiles-yubikey.txt /tmp/old.age | sort >/tmp/old.txt
dot-secrets export --shell json | jq -S . >/tmp/new.json   # after unlock
```

If something is unexpected: `dot-secrets lock`, rotate the API keys at the
providers (new keys → `dot-secrets edit` → commit), review GitHub SSH keys and
sessions, check `last` / `log show` for logins, and rotate the age identity.

Protection in place: ciphertext only in git (age, YubiKey PIV recipients),
plaintext only in the 0600 session cache (`$TMPDIR/dotfiles-secrets-$UID/`,
TTL 8 h, `dot-secrets lock` drops it), `~/.config/secrets` mode 700, no secret
in `argv` (TwelveData key on stdin), gitleaks pre-commit, signed commits.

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
sourceDir = "~/dev/src/github.com/ca971/dotfiles"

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
| `~/.config/secrets/vault.age` | Env vault (age ciphertext; decrypted by `dot-secrets`, not chezmoi) |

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
3. Run `just apply`; `chezmoi` decrypts the `encrypted_*.age` targets and
   deploys `~/.config/secrets/vault.age`.
4. Run `dot-secrets unlock` (YubiKey PIV PIN + touch) to open the env vault.
5. Restore the machine-local overrides: `just restore-local-drill`, then
   `just restore-local` (see [`LOCAL-BACKUP.md`](LOCAL-BACKUP.md)).
6. Reauthenticate and restore app-bound credentials: `git signing-load`,
   `gh auth login`, `gcloud auth login`, Docker login, Keychain entries.
7. Verify with `just doctor` and `just check`.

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
