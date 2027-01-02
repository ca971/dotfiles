<!--
@file        docs/BACKUP.md
@description Backup v2 architecture: declarative AI datasets, pCloud via
              rclone, age/YubiKey encryption, recovery key, GFS retention,
              scheduling, restore and verification.
@author      ca971
@license     MIT
@since       2026-12-31
@see         definitions/backup.toml, scripts/backup.py, docs/AI-BACKUP.md
-->

# Backup architecture

All dotfiles backups are encrypted client-side with **age** and stored in the
pCloud folder `dotfiles-backup`, reached through the native rclone backend
`pcloud:` (US region). The macOS mount `~/pCloud Drive/dotfiles-backup` is only
a local view; scheduled jobs and servers use `pcloud:dotfiles-backup` directly
and therefore need no pCloud Drive client. The special `pCloud Backup` folder
is managed by pCloud and rejects writes through the API (`You can't create
folders/place items in backup folders`), so it is not a backup target.

## Model

| Dataset | Contents | Retention |
| --- | --- | --- |
| `ai-config` | harness config, skills, prompts, memory, presets, plugin metadata | GFS 14 daily / 8 weekly / 12 monthly |
| `ai-state` | sessions, histories, state databases, attachments | GFS 7 daily / 4 weekly / 6 monthly |
| `ai-secrets` | harness credentials and `.env` files | GFS 14 daily / 8 weekly / 12 monthly |
| `local` | machine-local overrides (`local/`) | GFS 14 daily / 8 weekly / 12 monthly |

`definitions/backup.toml` is the single source of truth for datasets,
harness adapters and exclusions. Every adapter is an allowlist: runtimes,
caches, logs, downloaded plugins, `node_modules`, `*.sock` and internal
backup directories are excluded by default. Adding a harness means adding an
adapter and a fixture test, not editing the engine.

Adapters currently cover **DeepSeek Harness** (`.dsh`), **Codex** (`.codex`),
**Claude Code** (`.claude`, `.claude.json`), **Hermes** (`.hermes`),
**OpenCode** (`.config/opencode`, `.local/share/opencode`,
`.local/state/opencode`), **Pi** (`.pi/agent`), **Gemini** (`.gemini`),
**Cursor** (`.cursor`) and the legacy shared AI config under
`.dotfiles-v2-archive/`.

DSH sessions are archived from the whole `~/.dsh/sessions` tree. This
includes the DSH `dotfiles` workspace log (the merged
`session-6eeee0a8-323d-4eb5-8450-01c82c856260` session currently stored under
the historical project directory `--Users-ca-Projects-ai-lab-deepseek--`);
`~/.dsh/storages/workspace.json` preserves the workspace-to-session mapping.
`~/.dsh/dsh-runtimes`, `~/.dsh/backups`, caches, logs and `tools` are never
included.

Plugin/addon inventories are kept with the harness configs (for example
Hermes `plugins/`, OpenCode `plugins/`, Pi `extensions/`, Gemini
`config/plugins/`, Cursor `extensions.json`, Claude plugin cache metadata,
and DSH profile/plugin manifests). Downloaded plugin binaries and caches are
reinstalled rather than archived; plugin credentials live in `ai-secrets`
and are restored only with `--with-secrets`.

## Remote layout

```text
pcloud:dotfiles-backup/
└── machines/<machine-id>/
    ├── ai-config/<local-stamp>/
    │   ├── config.tar.gz.age
    │   ├── manifest.json.age
    │   ├── SHA256SUMS
    │   └── _SUCCESS
    ├── ai-state/<local-stamp>/state.tar.gz.age ...
    ├── ai-secrets/<local-stamp>/secrets.tar.gz.age ...
    └── local/<local-stamp>/
        ├── local-overrides.tar.gz.age
        ├── local-overrides.tar.gz.age.sha256
        └── _SUCCESS
```

`<machine-id>` is stable per machine (stored in
`~/.local/state/dotfiles/machine-id`, overridable with `BACKUP_MACHINE_ID`).
Each archive is an age-encrypted tar.gz; `manifest.json.age` records the
dataset, source paths, harnesses, dotfiles commit, size and SHA-256.
`SHA256SUMS` covers the ciphertext, and `_SUCCESS` is uploaded last as the
commit marker. Restore and prune only consider complete runs.

The `local` dataset is created by `just backup-local`: it is encrypted and
verified locally with the age/YubiKey identity before upload to pCloud, then
the archive and checksum are copied and `_SUCCESS` is written last. Its
local-time stamp follows the same format as the AI datasets. `just
restore-local-drill` and `just restore-local` download the newest complete
pCloud run; the legacy `LOCAL_BACKUP_DIR` flat layout remains available for
offline tests.

New stamps use the machine's local time with a numeric UTC offset, for example
`2027-01-01T10-30-05+0100` (filesystem-safe, without colons). Legacy UTC stamps
such as `20270101T093005Z` remain valid for `status`, `list`, `prune`, and
`restore`; ordering is based on the parsed instant, so mixed old and new runs
sort chronologically rather than lexicographically.

## Encryption and keys

- Public recipients are tracked in `definitions/backup-recipients.txt`:
  the two YubiKey PIV `tagpq` recipients plus the offline recovery recipient.
  They are public keys, not secrets. `~/.config/age/dotfiles-yubikey.txt.recipients`
  and `~/.config/age/dotfiles-backup-recipients.txt` are also read when present.
- Scheduled backups only need public recipients: they encrypt without a
  YubiKey and run on servers/containers.
- The recovery private key lives at `~/.config/age/dotfiles-recovery.txt`
  (mode 600) and must be stored offline in Proton Pass/paper. It is never
  committed, never written to pCloud and never included in a backup. It is
  used only for headless/emergency restores; set `AGE_IDENTITY` to use it.
- YubiKey decryption asks for the PIV PIN and a touch. Automatic verification
  therefore checks transport integrity (SHA-256, rclone check, manifest,
  `_SUCCESS`); a full decrypt/list/restore drill is run interactively with a
  YubiKey or the recovery key.
- The rclone OAuth token lives in `~/.config/rclone/rclone.conf` (mode 600)
  or is injected through a secret manager on servers. It is not in the repo
  and not in the backup.

### Regenerating the rclone pCloud token

If the pCloud token expires, is revoked, or was exposed in a terminal/log,
rotate it with an OAuth reconnect on the workstation:

```sh
rclone config reconnect pcloud:
```

rclone opens the pCloud authorization page again and rewrites the `token`
entry in `~/.config/rclone/rclone.conf`. Verify the remote and the target:

```sh
rclone lsd pcloud: | grep dotfiles-backup
rclone lsf --dirs-only pcloud:dotfiles-backup/
```

For a headless server, run `rclone authorize "pcloud"` on a workstation with
a browser and paste the resulting token into `rclone config` on the server,
or provision `rclone.conf` from the password manager; never commit it. Note
that `rclone config create` may print the token to the terminal — if that
output was captured in a transcript, rotate it with `rclone config reconnect
pcloud:`.

## Commands

```sh
just backup-ai                         # create config, state and secrets archives
just backup-ai-list                    # list remote runs and completion markers
just backup-ai-status                  # last local success per dataset
just backup-ai-prune --dry-run         # preview GFS deletion
just backup-ai-prune --yes             # apply GFS deletion
just restore-ai --drill                # download + decrypt + list (no writes)
just restore-ai --target DIR --harness dsh --with-secrets
just restore-ai --target DIR --force   # restore into an existing target
just backup-ai-schedule --dry-run      # preview launchd/systemd timers
just backup-ai-schedule                # install daily backup + weekly prune
just backup-local                      # encrypt, verify and upload local/ to pCloud
just backup-local-schedule --dry-run   # preview the daily local backup timer
just backup-local-schedule             # install the daily 10:30 local timer
just backup-drill                      # decrypt-verify latest AI + local runs
just backup-drill-schedule             # install the weekly Sunday 12:00 drill
just backup-health [--json]            # freshness of AI, local and last drill
just recover [--dry-run]               # guided restore of local + AI from pCloud
just recovery-drill                    # total-loss restore into a temporary home
just restore-local-drill               # download/decrypt the newest local/ run
just restore-local --dry-run           # show what a local/ restore would do
```

### Health, drills and alerts

`just backup-health` reports the freshness of the latest AI run, the latest
local run and the last restore drill. It exits non-zero when one is missing,
failed or older than its threshold (26 hours for backups, 8 days for drills by
default; override with `BACKUP_MAX_AGE_HOURS` / `BACKUP_DRILL_MAX_AGE_DAYS`).
`--json` prints a machine-readable report and `--warn-only` is used by
`just doctor` so a fresh machine still completes doctor. `--alert` sends the
configured notification when degraded. `--check-timers` additionally requires
the AI, AI-prune, local and drill launchd/systemd timers to be installed;
`just doctor` runs the health check with `--check-timers` as a warning.

`just backup-drill` runs both restore drills non-destructively with the
recovery identity by default (`~/.config/age/dotfiles-recovery.txt`, or
`AGE_IDENTITY` if set). It records the result in
`~/.local/state/dotfiles/backup/last-drill.json`, sends an alert on failure,
and exits non-zero if either the AI or local drill fails. The weekly timer
installed by `just backup-drill-schedule` runs the decrypt/list drill followed
by the temporary-home full recovery drill (`backup-drill-all.sh`) on Sunday at
**12:00** with `--if-due-days 7`, so a laptop that was off catches up at the
next login and already-recent successful drills are skipped.

Backup and drill failures call `bin/backup-alert.sh`. It prints a diagnostic,
sends a desktop notification when `osascript`/`notify-send` is available, and
POSTs `title: message` as `text/plain` when `BACKUP_ALERT_WEBHOOK` is set. The
local backup timer enables failure alerts with `BACKUP_ALERT_ON_FAILURE=1`;
the AI wrapper alerts on any failed backup/prune/restore command. Set
`BACKUP_ALERT_TITLE` to customize the notification title.

For 3-2-1 resilience, set `BACKUP_SECONDARY_REMOTE` (or
`LOCAL_BACKUP_SECONDARY_REMOTE` for local only) to a second rclone remote or
local path. Every successful primary upload is copied, checked and committed
with `_SUCCESS` on the secondary too. The primary remains the default restore
source; to restore from the secondary set `BACKUP_REMOTE` (and for local
backups `LOCAL_BACKUP_REMOTE`) to that remote. An independent provider with
separate credentials is strongly preferred over a second folder on pCloud.

### Laptop scheduling and catch-up

The macOS LaunchAgents run the daily AI backup at **10:30**, the weekly AI
prune on Sunday at **11:00**, and the daily local-overrides backup at
**10:30**, plus the weekly restore drill on Sunday at **12:00**, with
`RunAtLoad` enabled. The installer defaults match those times.
A MacBook that is powered off at the scheduled time does not reliably replay a
missed calendar event, so the installed commands also carry guards:

- `backup --once-per-day` runs at login only when no successful backup has
  been recorded for the local day; otherwise it skips.
- `backup-local-overrides.sh --once-per-day` runs at login only when no
  successful local backup has been recorded for the local day; otherwise it
  skips. Scheduled local runs use `--skip-decrypt-verify` because they cannot
  enter the YubiKey PIV PIN or touch; the tar contents, ciphertext SHA-256,
  rclone copy and `_SUCCESS` are still verified, and the restore drill remains
  interactive.
- `prune --yes --if-due-days 7` runs at login only when the last applied prune
  is at least seven days old.
- `backup-drill.sh --if-due-days 7` runs at login only when the last successful
  restore drill is at least seven days old.

Thus a laptop that is off at 10:30 catches up on the first login of the day;
one that is merely asleep runs when macOS wakes and replays the missed event
when possible. Linux systemd timers use `Persistent=true` plus the same
guards. To move the AI schedule:

```sh
just backup-ai-schedule --hour 12 --minute 30 --prune-hour 13 --prune-minute 0
```

To move the local backup schedule:

```sh
just backup-local-schedule --hour 12 --minute 30
```

To move the restore drill schedule:

```sh
just backup-drill-schedule --weekday 0 --hour 12 --minute 0
```

Run `just backup-ai-schedule --status`, `just backup-local-schedule --status`
and `just backup-drill-schedule --status` to inspect the installed timers.

`restore-ai` defaults to `ai-config` and `ai-state`; `--with-secrets` adds
`ai-secrets`. A fresh machine should run the normal dotfiles bootstrap first
(so mise installs the harnesses), then restore its config/state from the
latest complete run. For a container, mount the age identity or recovery key
and the rclone configuration as secrets; never bake them into the image.

## Retention

GFS keeps the newest N archives, the newest archive of each of the last W
weeks and the newest archive of each of the last M months, always protecting
archives younger than `min_age_days` and the two newest complete runs. Prune
is dry-run unless `--yes` is given and only removes complete run directories
under the matching machine/dataset namespace. It never touches unrelated
pCloud files.

## Migration notes

- Existing iCloud archives are not copied to pCloud. Once the pCloud backup
  and a restore drill have succeeded, remove
  `~/Library/Mobile Documents/com~apple~CloudDocs/Backups/dotfiles/` and stop
  the old iCloud writers.
- `just backup-local` now writes the `local` dataset to pCloud. Its GFS
  retention is handled by `just backup-ai-prune` (and the weekly AI prune
  schedule), which already includes `local`. The daily local backup timer is
  installed separately with `just backup-local-schedule` at 10:30; its
  scheduled runs use `--once-per-day --skip-decrypt-verify`. The old
  `local.dotfiles.backup-prune` LaunchAgent only prunes the legacy flat
  `LOCAL_BACKUP_DIR` layout and can be removed with
  `just backup-local-prune-schedule --uninstall`.
- `just backup-ai` is the only AI backup entry point; the previous broad
  archive that included DSH runtimes and internal backups has been replaced.
