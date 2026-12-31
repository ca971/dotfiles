<!--
@file        docs/AI-BACKUP.md
@description Scope, encryption, operation and restore procedure for the
              encrypted AI memory and harness backup.
@author      ca971
@license     MIT
@since       2026-12-18
@see         docs/BACKUP.md, definitions/backup.toml, scripts/backup.py
-->

# AI memory backup

The AI environment is backed up by [`scripts/backup.py`](../scripts/backup.py)
through [`bin/backup-ai-memory.sh`](../bin/backup-ai-memory.sh). The full
architecture is documented in [`BACKUP.md`](BACKUP.md).

```sh
just backup-ai
```

## Scope

The backup is split into three encrypted datasets:

- **`ai-config`** — harness configs, skills, prompts, memory, presets,
  plugin metadata and shared AI config under `.dotfiles-v2-archive/config/ai`
  and `.dotfiles-v2-archive/skills`;
- **`ai-state`** — sessions, histories, state databases and attachments;
- **`ai-secrets`** — credentials and `.env` files, restored only with
  `--with-secrets`.

Harnesses covered: DeepSeek Harness, Codex, Claude Code, Hermes, OpenCode,
Pi, Gemini, Cursor and legacy shared AI config. Runtimes, caches, logs,
downloaded plugins, `node_modules` and internal backup directories are
excluded.

DeepSeek Harness history lives under `~/.dsh/sessions` (one
`session.v4.jsonl.zstd` per session). The whole tree is included, so the DSH
`dotfiles` workspace session and every other workspace are archived;
`~/.dsh/storages/workspace.json` keeps the workspace mapping.
`~/.dsh/dsh-runtimes` and `~/.dsh/backups` are deliberately excluded.

## Encryption and destination

Archives are encrypted client-side with age to the recipients in
`definitions/backup-recipients.txt` (the two YubiKey PIV `tagpq` recipients
and the offline recovery recipient). Scheduled jobs only need those public
keys, so they can run on a server or container without a YubiKey. Restores and
interactive verification need the YubiKey PIN + touch, or the offline recovery
key (`~/.config/age/dotfiles-recovery.txt`, never in Git or pCloud).

Destination: `pcloud:dotfiles-backup/machines/<machine-id>/...` via the
native rclone pCloud backend (US region). The old iCloud destination is
legacy; do not write new archives there.

## Commands

```sh
just backup-ai                       # create/upload/verify the AI bundle
just backup-ai-list                  # list complete remote runs
just backup-ai-status                # last local success per dataset
just backup-ai-prune --dry-run       # preview GFS retention
just backup-ai-prune --yes           # apply GFS retention
just restore-ai --drill              # decrypt, list and verify latest
just restore-ai --target DIR --harness dsh --with-secrets
just backup-ai-schedule --dry-run    # preview daily + weekly timers
just backup-ai-schedule              # install launchd/systemd timers
```

See [`BACKUP.md`](BACKUP.md#regenerating-the-rclone-pcloud-token) for the
rclone pCloud token rotation procedure.

The backup verifies ciphertext SHA-256, the rclone copy and the `_SUCCESS`
commit marker on every run. A full restore drill requires the YubiKey (or
recovery identity) and is intentionally interactive. On a fresh machine,
bootstrap the dotfiles first so mise installs the harnesses, then restore the
AI config/state from the latest complete pCloud run.
