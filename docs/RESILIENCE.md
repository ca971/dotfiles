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
- **2 different media**: the machine plus an external disk (Time Machine) and
  the iCloud folder.
- **1 off-site**: the encrypted archives in
  `~/Library/Mobile Documents/com~apple~CloudDocs/Backups/dotfiles/`.

What is backed up by the dotfiles themselves:

| Data | Command | Where |
| --- | --- | --- |
| AI memory / config | `just backup-ai` | age archive in pCloud (`docs/BACKUP.md`, `docs/AI-BACKUP.md`) |
| `local/` overrides | `just backup-local` | age archive in `pcloud:dotfiles-backup/machines/<machine-id>/local/<local-stamp>/` (`docs/LOCAL-BACKUP.md`) |
| Encrypted chezmoi sources | git + `~/.config/age/` | GitHub (ciphertext) |
| Age identity | manual | Proton Pass (offline) |
| YubiKey credentials | both keys enrolled | key 2 kept offline (`docs/YUBIKEY.md`) |

The daily 10:30 timer installed by `just backup-local-schedule` creates the
pCloud `local/` archive; restore drills remain manual with the YubiKey.

The age identity file is the one thing that cannot be re-created: keep a copy
in Proton Pass and on paper, never in the repository.

## Restore drills

Run them regularly, not only after a failure:

```sh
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
- **GPG**: rotate the subkeys and re-import the public key into
  `docs/GPG.md`'s trusted set.
- **GitHub tokens**: `gh auth login` again; no token is stored in the repo.

After every rotation: run `just doctor`, `just check` and
`git signing-doctor --github`, and confirm the backup archives still decrypt.
