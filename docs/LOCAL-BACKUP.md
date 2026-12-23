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

Included: everything under `local/` (currently 10 files, ~72 KB):

- `local.env`, `local.zsh`, `local.bash`, `local.fish` — machine-local shell
  environment and interactive overrides;
- `secrets.zsh` — interactive secrets;
- `ssh_config_*.conf` — local SSH host fragments;
- `gitconfig.local` — legacy local Git identity created by `tools/git.zsh`.

Not included: the age identity itself (`~/.config/age/dotfiles-pq.txt`), SSH
private keys, `~/.config/git/local.gitconfig` (already an age-encrypted
chezmoi source), app login state and caches.

## Encryption

- Identity: `~/.config/age/dotfiles-pq.txt` — the same post-quantum hybrid
  identity chezmoi uses. Restore it from Proton Pass before decrypting.
- Single recipient derived from that identity (`age-keygen -y`). age 1.4
  refuses to mix post-quantum and classic recipients, so no SSH recipient is
  added here (unlike `just backup-ai`, which uses the legacy X25519 key).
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
SHA-256 manifest before writing anything. Restored files are mode 600.

## Fresh-machine restore

1. Clone the dotfiles and run `bootstrap.sh` (or `install.sh`).
2. Restore the age identity from Proton Pass to
   `~/.config/age/dotfiles-pq.txt` (mode 600) and run `just apply`.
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
- Archives accumulate in the backup folder; keep the newest few and prune the
  rest by hand (no automatic retention is implemented).
- The identity is the recovery key: an archive without it is unrecoverable.
  Store it outside the workstation (Proton Pass).
- A backup that has never been decrypted is not verified:
  `just restore-local-drill` is the check. The Bats suite also exercises the
  round-trip with a disposable identity and a fake `local/`.
