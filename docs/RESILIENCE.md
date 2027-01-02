<!--
@file        docs/RESILIENCE.md
@description Backup 3-2-1 policy, restore drills and the key-rotation runbook.
@author      ca971
@license     MIT
@since       2026-12-24
@see         docs/AI-BACKUP.md, docs/LOCAL-BACKUP.md, docs/YUBIKEY.md
-->

# Resilience: backups and key rotation

## 3-2-1 rule

- **3 copies** of every secret that is not regenerable: the live copy, one
  local backup and one off-site copy.
- **2 different media**: the machine, an external disk (Time Machine), and
  the pCloud backup folder.
- **1 off-site**: the encrypted archives in `pcloud:dotfiles-backup`, with an
  optional independent second mirror via `BACKUP_SECONDARY_REMOTE` /
  `LOCAL_BACKUP_SECONDARY_REMOTE`.

What is backed up by the dotfiles themselves:

| Data | Command | Where |
| --- | --- | --- |
| AI memory / config | `just backup-ai` | age archive in pCloud (`docs/BACKUP.md`, `docs/AI-BACKUP.md`) |
| `local/` overrides | `just backup-local` | age archive in `pcloud:dotfiles-backup/machines/<machine-id>/local/<local-stamp>/` (`docs/LOCAL-BACKUP.md`) |
| Encrypted chezmoi sources | git + `~/.config/age/` | GitHub (ciphertext) |
| Age identity | manual | Proton Pass (offline) |
| YubiKey credentials | both keys enrolled | key 2 kept offline (`docs/YUBIKEY.md`) |

The daily 10:30 timer installed by `just backup-local-schedule` creates the
pCloud `local/` archive. The weekly Sunday 12:00 timer installed by
`just backup-drill-schedule` runs the non-destructive decrypt/list drills and
the temporary-home full recovery drill with the recovery identity;
`just backup-health` reports freshness and failed drills. Backup/drill
failures trigger a desktop notification and, when `BACKUP_ALERT_WEBHOOK` is
configured, a webhook alert.

The age identity file is the one thing that cannot be re-created: keep a copy
in Proton Pass and on paper, never in the repository.

## Restore drills

Run them regularly, not only after a failure:

```sh
just backup-drill              # run AI + local restore drills with recovery identity
just recovery-drill            # restore local + AI into a temporary home
just backup-health             # check freshness of backups and last drill
just restore-local-drill        # verify the latest pCloud local-overrides run against the live local/
just restore-local --dry-run    # show what a restore would do
just backup-ai                  # round-trip the AI backup (restore is documented in AI-BACKUP.md)
```

A clean-room `install.sh` run is the full-machine restore drill: the
clean-room workflows prove the dotfiles can be rebuilt from the repository.

## Key rotation

- **YubiKey / SSH signing**: generate a new credential on both keys, register
  both, switch `user.signingkey`, replace the active allowed-signers line,
  `git signing-doctor --github`, then retire the old GitHub key.
  See [`YUBIKEY.md`](YUBIKEY.md) and [`GIT-CONFIG.md`](GIT-CONFIG.md).
- **age**: `age-keygen` a new identity, re-encrypt the chezmoi sources and the
  backup archives, then remove the old identity from `~/.config/age/`.
- Run `just security-rotation-check` after any identity/recipient change and
  periodically to verify modes, the recovery recipient in
  `definitions/backup-recipients.txt`, and YubiKey recipients.
  `just doctor` includes the same check as a non-fatal warning.
- Add `--max-age-days 365` to flag a private age identity that has not been
  rotated for a year. This is a review signal, not an automatic rotation: a
  long-lived recovery key is acceptable when it is still held offline safely.
- **GPG**: rotate the subkeys and re-import the public key into
  `docs/GPG.md`'s trusted set.
- **GitHub tokens**: `gh auth login` again; no token is stored in the repo.

After every rotation: run `just doctor`, `just check` and
`git signing-doctor --github`, and confirm the backup archives still decrypt.
