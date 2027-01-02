<!--
@file        docs/QUICKSTART.md
@description Five-minute path from a fresh clone to a verified, recoverable
              workstation.
@author      ca971
@license     MIT
@since       2027-01-02
@see         README.md, docs/BACKUP.md, docs/DEV-ENVIRONMENT.md
-->

# Quickstart: clone, apply, verify, recover

This is the shortest supported path for a new machine. The full model and
every platform-specific detail remain in [README.md](../README.md),
[PLATFORMS.md](PLATFORMS.md) and [BACKUP.md](BACKUP.md).

## 1. Clone and bootstrap

macOS/Linux/BSD:

```sh
git clone https://github.com/ca971/dotfiles.git ~/dev/src/github.com/ca971/dotfiles
cd ~/dev/src/github.com/ca971/dotfiles
./install.sh
```

Windows PowerShell:

```powershell
git clone https://github.com/ca971/dotfiles.git $HOME\dev\src\github.com\ca971\dotfiles
cd $HOME\dev\src\github.com\ca971\dotfiles
.\install.ps1
```

Use `DOTFILES_SKIP_PACKAGES=1` (or `./install.sh --fast`) when packages are
managed separately. The bootstrap is idempotent and never overwrites an
existing `local/` override.

## 2. Prove the environment

```sh
just doctor
just check
```

`just doctor` checks generated files, local permissions, package state, age
identity/signing readiness, timers and backup freshness (non-fatal warning for
backup health). `just check` is the full local contract: ShellCheck, shfmt,
docs validation, Bats, Neovim, terminal/herdr checks and smoke tests.

For a non-interactive check without the age identity:

```sh
DOTFILES_SKIP_ENCRYPTED=1 just doctor
```

## 3. Restore the secrets and backups

The age identity is the one secret that cannot be regenerated. Restore it from
Proton Pass to `~/.config/age/dotfiles-yubikey.txt` (mode `600`), or rebuild it
from a plugged YubiKey:

```sh
just restore-age-identity
```

Configure the `pcloud:` rclone remote (see
[BACKUP.md](BACKUP.md#regenerating-the-rclone-pcloud-token)), then:

```sh
just restore-ai --drill
just restore-local-drill
just backup-health
```

For a real restore, use `just restore-ai --target DIR ...` and
`just restore-local` (see their `--help`). For a full proof without touching
the live home:

```sh
just backup-drill
```

The drill decrypts the latest AI and local runs with the recovery identity
and writes `~/.local/state/dotfiles/backup/last-drill.json`.

For the guided one-command recovery path on a fresh machine:

```sh
just recover --dry-run
just recover --with-secrets
just recover --with-secrets --force --apply
```

`just recover` restores the local overrides and AI config/state (optionally
secrets) from pCloud using the recovery identity. `--force` allows overwriting
existing paths, and `--apply` runs `just apply` and `just doctor` afterwards.

To simulate total loss without touching the live home:

```sh
just recovery-drill
```

It restores the latest local overrides and AI config/state into a temporary
home, compares the restored local files with the live `local/` when present,
and records `~/.local/state/dotfiles/backup/last-recovery-drill.json`.

## 4. Keep it healthy

```sh
just backup-ai-schedule
just backup-local-schedule
just backup-drill-schedule
just backup-health --json
```

The timers run the daily AI/local backups at 10:30, the weekly AI prune on
Sunday at 11:00 and the weekly restore + full recovery drill on Sunday at
12:00 (local time).
Set `BACKUP_ALERT_WEBHOOK` to receive failures outside the desktop, and
`BACKUP_SECONDARY_REMOTE` / `LOCAL_BACKUP_SECONDARY_REMOTE` to mirror to an
independent second destination.

## 5. Update safely

```sh
dot update --dry-run
dot update
dot update --rollback
```

`dot update` fast-forwards a clean branch, regenerates when definitions
changed, applies and runs doctor. If any post-merge step fails it automatically
restores the previous commit and configuration; `--rollback` does the same on
demand.

## Where to go next

- [DEV-ENVIRONMENT.md](DEV-ENVIRONMENT.md) — `~/dev` workspace layout and
  toolchains.
- [WORKFLOW.md](WORKFLOW.md) — edit, validate, deliver and clean the tree.
- [SECRETS.md](SECRETS.md) and [YUBIKEY.md](YUBIKEY.md) — identity and
  hardware-key runbooks.
- [THREAT-MODEL.md](THREAT-MODEL.md) — assets, adversaries and residual risk.
