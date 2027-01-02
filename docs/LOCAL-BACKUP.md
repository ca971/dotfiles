<!--
@file        docs/LOCAL-BACKUP.md
@description Scope, encryption, operation, verification and restore drill for
              the machine-local dotfiles overrides in local/.
@author      ca971
@license     MIT
@since       2026-12-23
@see         bin/backup-local-overrides.sh, bin/restore-local-overrides.sh, docs/SECRETS.md, docs/BACKUP.md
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
  overrides (shells, Ghostty, WezTerm; secrets stay in `dot-secrets`);
- `README.md` and any local SSH fragments (`ssh_config_*.conf`) present.

Not included: the age identity itself (`~/.config/age/dotfiles-yubikey.txt`), SSH
private keys, `~/.config/git/local.gitconfig` (already an age-encrypted
chezmoi source), app login state and caches.

## Encryption

- Identity: `~/.config/age/dotfiles-yubikey.txt` — the same YubiKey plugin
  identity chezmoi uses (PIV PIN + touch).
- Recipients: the tracked `definitions/backup-recipients.txt` (two YubiKey
  recipients plus the offline recovery recipient), the machine-local
  `~/.config/age/dotfiles-yubikey.txt.recipients` and optional
  `~/.config/age/dotfiles-backup-recipients.txt`. This lets the recovery
  identity decrypt local archives for automated drills and disaster recovery.
  A classic age identity with no recipient files falls back to `age-keygen -y`.
- Override the identity with `AGE_IDENTITY`.

## Destination

By default the encrypted archive is uploaded to **pCloud**, like the AI backup:

```text
pcloud:dotfiles-backup/machines/<machine-id>/local/<local-stamp>/
├── local-overrides.tar.gz.age
├── local-overrides.tar.gz.age.sha256
└── _SUCCESS
```

`<machine-id>` is the same stable id used by the AI backup
(`~/.local/state/dotfiles/machine-id`, overridable with `BACKUP_MACHINE_ID`).
The stamp uses local time with a numeric UTC offset, for example
`2027-01-02T13-30-05+0100`. The archive and checksum are uploaded first, then
`_SUCCESS` is written last as the completion marker.

The tar payload is verified against the live `local/` before encryption. A
manual `just backup-local` run then decrypts the archive with the YubiKey
identity as an extra check; the scheduled run uses `--skip-decrypt-verify` and
relies on the ciphertext checksum, rclone verification and the manual restore
drill. `rclone` is required for the pCloud destination; set `BACKUP_REMOTE` or
`LOCAL_BACKUP_REMOTE` to override the remote for tests or another destination.

For offline/tests, set `LOCAL_BACKUP_DIR` to use the legacy flat local layout
(`local-overrides-<stamp>.tar.gz.age` and its `.sha256` sidecar). The old iCloud
mirror is no longer written by default.

## Commands

| Command | What it does |
| --- | --- |
| `just backup-local` | Create an archive, decrypt and verify it (manifest + diff against the live `local/`), then upload it to pCloud with a local stamp. |
| `just backup-local-schedule` | Install/status/uninstall the daily user timer (default 10:30 local time) for the pCloud local backup. |
| `just backup-drill` | Run the AI and local restore drills with the recovery identity (non-destructive). |
| `just backup-drill-schedule` | Install/status/uninstall the weekly Sunday 12:00 restore-drill timer. |
| `just backup-health [--json]` | Check backup freshness and the last drill; exit non-zero when degraded. |
| `just restore-local-drill` | Download the newest complete pCloud archive, decrypt it and compare it with the live `local/`. |
| `just restore-local --dry-run` | Verify the newest complete pCloud archive and list the files that would be restored. |
| `just restore-local --target DIR` | Restore into an empty directory. |
| `just restore-local --force` | Move a non-empty target to `<target>.bak.<stamp>` then restore. |
| `just restore-local --archive FILE` | Use a specific local archive file. |
| `just backup-local-prune` | Legacy/local `LOCAL_BACKUP_DIR` archives only: prune old flat archives and sidecars (dry-run by default). |
| `just backup-local-prune-schedule` | Install/status/uninstall the legacy local-directory prune timer. |

The restore verifies the sidecar checksum, the age authentication and the
SHA-256 manifest before writing anything. Restored directories are mode 700
and files mode 600. See [LOCAL-OVERRIDES.md](LOCAL-OVERRIDES.md) for the SSOT
layout and `dot local` management commands.

pCloud runs under the `local` dataset follow the GFS retention configured in
`definitions/backup.toml` and are pruned by `just backup-ai-prune` (and the
weekly AI prune schedule), which already includes the `local` dataset.

## Scheduling

`just backup-local-schedule` installs a user-level timer for a daily backup at
**10:30 local time** (launchd on macOS, systemd user timer on Linux; use
`--hour` and `--minute` to change it). The installed command is:

```sh
bin/backup-local-overrides.sh --once-per-day --skip-decrypt-verify
```

The timer uses `RunAtLoad` on macOS and `Persistent=true` on Linux so a laptop
that was off at 10:30 catches up at the next login. `--once-per-day` skips when
a successful backup is already recorded for the local day in
`~/.local/state/dotfiles/local-backup/last-success`.
The scheduled command also sets `BACKUP_ALERT_ON_FAILURE=1`, so a failed local
backup calls `bin/backup-alert.sh` (desktop notification and optional
`BACKUP_ALERT_WEBHOOK`).
Set `LOCAL_BACKUP_SECONDARY_REMOTE` (or `BACKUP_SECONDARY_REMOTE`) to mirror
every successful local run to a second rclone remote or local path; the
secondary receives the same archive, sidecar and `_SUCCESS`.

The scheduled run cannot enter the YubiKey PIV PIN or touch, so it verifies the
tar contents before encryption, the ciphertext SHA-256, the rclone copy and
`_SUCCESS`, but does not decrypt. `just restore-local-drill` remains the
interactive decrypt check. Use `just backup-local-schedule --status` to inspect
the timer and `--uninstall` to remove it.

The weekly `just backup-drill-schedule` timer runs both the AI and local
restore drills with the recovery identity by default and records the result in
`~/.local/state/dotfiles/backup/last-drill.json`. `just backup-health` reports
whether the latest local backup and drill are fresh.

## Fresh-machine restore

1. Clone the dotfiles and run `bootstrap.sh` (or `install.sh`).
2. Restore the age identity from Proton Pass to
   `~/.config/age/dotfiles-yubikey.txt` (mode 600) and run `just apply`.
3. Ensure `rclone` has the `pcloud:` remote configured (see
   [BACKUP.md](BACKUP.md#regenerating-the-rclone-pcloud-token)), or provide the
   legacy archive via `LOCAL_BACKUP_DIR`.
4. Run `just restore-local-drill` to verify the newest complete pCloud archive
   against the freshly bootstrapped `local/` — it reports the file count.
5. Run `just restore-local` to write `local/` (use `--force` only if a
   previous `local/` exists and should be moved aside).
6. Start a new shell so the local overrides load, then run `just doctor`.

Target: a working workstation in under 30 minutes after the dotfiles clone and
identity restore. The archive is small (~20 KB); the slow part is the normal
bootstrap and apply.

## Operational notes

- The daily 10:30 timer normally backs up `local/` automatically. Run
  `just backup-local` manually after editing `local/` when an immediate backup
  is wanted; manual runs still perform the full YubiKey decrypt verification.
- Scheduled runs verify the tar contents, ciphertext SHA-256, rclone copy and
  `_SUCCESS` without YubiKey interaction. A restore drill still needs the
  YubiKey PIV PIN + touch (or the recovery identity).
- Failed scheduled runs call `bin/backup-alert.sh`; `just backup-health`
  reports staleness or a failed/missing restore drill, and `just doctor`
  includes the report as a non-fatal warning.
- The legacy `LOCAL_BACKUP_DIR` layout is still supported for offline archives
  and tests. Its prune timer does not operate on pCloud.
- Best practice: keep the encrypted pCloud copy, a recoverable age identity
  (`just restore-age-identity` from a YubiKey or Proton Pass), and run
  `just restore-local-drill` periodically; follow 3-2-1.
- The identity is the recovery key: an archive without it is unrecoverable.
  Store it outside the workstation (Proton Pass).
- A backup that has never been decrypted is not verified:
  `just restore-local-drill` is the check. The Bats suite also exercises the
  round-trip with a disposable identity and a fake `local/` and pCloud remote.
