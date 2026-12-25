<!--
@file        docs/AI-BACKUP.md
@description Scope, encryption, operation, and restore procedure for the AI
              memory backup.
@author      ca971
@license     MIT
@since       2026-12-18
@see         bin/backup-ai-memory.sh, MEMORY.md, README.md
-->

# AI memory backup

The AI configuration and its shared memory intentionally stay outside the v3
repository, but they need a recoverable copy. The backup is created by
[`bin/backup-ai-memory.sh`](../bin/backup-ai-memory.sh) and can be run with:

```sh
just backup-ai
```

The machine-local `local/` overrides have a separate encrypted backup and
restore drill: see [`LOCAL-BACKUP.md`](LOCAL-BACKUP.md).

## Scope

The archive keeps:

- shared AI configuration and memory under
  `~/.dotfiles-v2-archive/config/ai`;
- skill definitions under `~/.dotfiles-v2-archive/skills`;
- Codex configuration, memories, sessions, and small state databases under
  `~/.codex`;
- Hermes configuration, memories, skills targets, and state databases under
  `~/.hermes`;
- Claude project, agent, history, and configuration data under `~/.claude` and
  `~/.claude.old`.
- DeepSeek Harness history under `~/.dsh`: all compressed session transcripts
  (`sessions/`), attachments, storages, agent presets and profile configs.

Large, reproducible, or secret-irrelevant data is excluded: tool installs,
runtimes, caches, plugin checkouts, logs, sockets, and the large Hermes agent
runtime. For `.dsh` the pnpm store, `cache/`, `logs/`, `tools/`, profile
`node_modules/` and plugin-manager logs are excluded. The backup includes
secrets such as `.env`, `.dsh/.credentials.yaml` and model/tool configuration,
so the archive must remain private.

## DeepSeek Harness transcripts

Each session lives at:

```text
~/.dsh/sessions/<project>/<session-id>/session.v4.jsonl.zstd
```

The file is an append-only stream of zstd-compressed JSON lines. The first
event is the session header (`id`, `createdAt`, `cwd`); later events include
`user/message`, `assistant/message`, tool calls/results and job records.
The curated cross-AI handoff is [`MEMORY.md`](../MEMORY.md); the raw
transcripts in this backup are the complete source of history.

Read user messages from one transcript:

```sh
zstd -dc "$HOME/.dsh/sessions/<project>/<session-id>/session.v4.jsonl.zstd" |
  jq -r 'select(.type == "user/message" and .data.source.kind == "user")
         | .data.content[]?.text // empty'
```

Copy the raw sessions out of a decrypted archive without extracting directly
over `$HOME`. Treat every transcript as private: it can contain prompts, tool
output, paths and credentials. Run `just backup-ai` after meaningful work so
the latest session frames are included.

## Encryption and destination

The archive is encrypted with [`age`](https://age-encryption.org/) to the
post-quantum recipients in `~/.config/age/dotfiles-yubikey.txt.recipients`
(the two YubiKey `age1tagpq1…` hybrid ML-KEM-768 + P-256 recipients, the same
ones chezmoi uses). A classic age identity falls back to `age-keygen -y`.
age refuses to mix classic and post-quantum recipients, so no SSH recipient is
added.

The default destination is:

```text
~/Library/Mobile Documents/com~apple~CloudDocs/Backups/dotfiles/ai-memory
```

with a fallback to `~/Backups/dotfiles/ai-memory` when iCloud Drive is not
available. Override the destination with `AI_BACKUP_DIR`. The output is written
to a temporary file, decrypted and listed for verification, and only then moved
into place with mode `600`.

The recovery keys are the two YubiKeys (PIV PIN + touch). Keep the backup
key offline; an encrypted archive without a YubiKey is unrecoverable.

## Restore

Restore into a temporary directory first and inspect the contents:

```sh
work=$(mktemp -d)
age -d -i ~/.config/age/dotfiles-yubikey.txt \
  ~/Library/Mobile\ Documents/com~apple~CloudDocs/Backups/dotfiles/ai-memory/ai-memory-*.tar.gz.age \
  | tar -xzf - -C "$work"
find "$work" -maxdepth 3 -type f
```

Copy only the files that should be restored. Do not extract directly over
`$HOME` without reviewing the archive.

## Operational notes

- SQLite databases are copied while the AI tools may be running; close the
  relevant tools before taking a backup if a consistent database snapshot is
  required.
- The backup is not scheduled. Run it manually before upgrades or before moving
  to another machine.
- The v1 archive is not part of this backup; it remains a separate historical
  reference.
