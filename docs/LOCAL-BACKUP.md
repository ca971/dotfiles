<!--
@file        docs/LOCAL-BACKUP.md
@description Scope, encryption, operation, verification and restore drill for
              the machine-local dotfiles overrides in local/.
@author      ca971
@license     MIT
@since       2026-12-23
@see         bin/backup-local-overrides.sh, bin/restore-local-overrides.sh, docs/SECRETS.md
-->

# Local overrides backup

`local/` is gitignored and holds the machine-local overrides that chezmoi does
not manage. Losing the workstation would lose them, so they are backed up by an
age-encrypted archive.

## Scope

Included: everything under `local/` recursively (the single source of truth
for machine-local overrides):

- `local.env`, `local.zsh`, `local.bash`, `local.fish`, `local.ps1` — shell
  environment and interactive overrides;
- `ghostty/99-local.conf` — Ghostty overrides;
- `wezterm/settings.lua`, `colors.lua`, `keybindings.lua`, `themes.lua` — WezTerm
  overrides (and optional `wezterm/secrets.lua`);
- `README.md` and any local SSH fragments (`ssh_config_*.conf`) present.

Not included: the age identity itself (`~/.config/age/dotfiles-yubikey.txt`), SSH
private keys, `~/.config/git/local.gitconfig` (already an age-encrypted
chezmoi source), app login state and caches.

## Encryption

- Identity: `~/.config/age/dotfiles-yubikey.txt` — the same YubiKey plugin
  identity chezmoi uses (PIV PIN + touch).
- Recipients: `~/.config/age/dotfiles-yubikey.txt.recipients` (one per line,
  the two YubiKey recipients). A classic age identity falls back to
  `age-keygen -y`.
- Override the identity with `AGE_IDENTITY`.

## Destination

`~/Library/Mobile Documents/com~apple~CloudDocs/Backups/dotfiles/local-overrides`
when iCloud Drive is present, otherwise `~/Backups/dotfiles/local-overrides`.
Override with `LOCAL_BACKUP_DIR`.

Each archive is `local-overrides-<UTC stamp>.tar.gz.age` with a `.sha256`
sidecar for the ciphertext. Inside the archive: `local/` and `MANIFEST.sha256`
(SHA-256 of every file).

## Commands

| Command | What it does |
| --- | --- |
| `just backup-local` | Create an archive, decrypt and verify it (manifest + diff against the live `local/`), then publish atomically with mode 600. |
| `just restore-local-drill` | Decrypt the newest archive and compare it with the live `local/`; changes nothing. |
| `just restore-local --dry-run` | Verify the archive and list the files that would be restored. |
| `just restore-local --target DIR` | Restore into an empty directory. |
| `just restore-local --force` | Move a non-empty target to `<target>.bak.<stamp>` then restore. |
| `just restore-local --archive FILE` | Use a specific archive. |

The restore verifies the sidecar checksum, the age authentication and the
SHA-256 manifest before writing anything. Restored directories are mode 700
and files mode 600. See [LOCAL-OVERRIDES.md](LOCAL-OVERRIDES.md) for the SSOT
layout and `dot local` management commands.

## Fresh-machine restore

1. Clone the dotfiles and run `bootstrap.sh` (or `install.sh`).
2. Restore the age identity from Proton Pass to
   `~/.config/age/dotfiles-yubikey.txt` (mode 600) and run `just apply`.
3. Make the backup archive available: iCloud Drive syncs the default folder;
   otherwise copy the `local-overrides-*.tar.gz.age` and its `.sha256` sidecar
   from another backup copy.
4. Run `just restore-local-drill` to verify the archive against the freshly
   bootstrapped `local/` — it reports the file count.
5. Run `just restore-local` to write `local/` (use `--force` only if a
   previous `local/` exists and should be moved aside).
6. Start a new shell so the local overrides load, then run `just doctor`.

Target: a working workstation in under 30 minutes after the dotfiles clone and
identity restore. The archive is small (~20 KB); the slow part is the normal
bootstrap and apply.

## Operational notes

- Run `just backup-local` after editing any file in `local/`.
- Archives are kept under control with `just backup-local-prune` (dry-run by
  default; `--keep N` keeps the newest N, default 10, and `--yes` deletes the
  older archives with their `.sha256` sidecars). Only
  `local-overrides-*.tar.gz.age` files and sidecars are ever removed; other
  files in the backup folder are untouched.
- The identity is the recovery key: an archive without it is unrecoverable.
  Store it outside the workstation (Proton Pass).
- A backup that has never been decrypted is not verified:
  `just restore-local-drill` is the check. The Bats suite also exercises the
  round-trip with a disposable identity and a fake `local/`.
