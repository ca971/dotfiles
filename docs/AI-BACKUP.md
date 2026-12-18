<!--
@file        docs/AI-BACKUP.md
@description Scope, encryption, operation, and restore procedure for the AI
              memory backup.
@author      ca971
@license     MIT
@since       2026-12-18
@see         bin/backup-ai-memory.sh, README.md
-->

# AI memory backup

The AI configuration and its shared memory intentionally stay outside the v3
repository, but they need a recoverable copy. The backup is created by
[`bin/backup-ai-memory.sh`](../bin/backup-ai-memory.sh) and can be run with:

```sh
just backup-ai
```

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

Large, reproducible, or secret-irrelevant data is excluded: tool installs,
runtimes, caches, plugin checkouts, logs, sockets, and the large Hermes agent
runtime. The backup includes secrets such as `.env` and model/tool
configuration, so the archive must remain private.

## Encryption and destination

The archive is encrypted with [`age`](https://age-encryption.org/) to two
recipients:

- the public key derived from `~/.config/age/keys.txt`;
- the SSH public key at `~/.ssh/id_ed25519.pub`, when present.

The default destination is:

```text
~/Library/Mobile Documents/com~apple~CloudDocs/Backups/dotfiles/ai-memory
```

with a fallback to `~/Backups/dotfiles/ai-memory` when iCloud Drive is not
available. Override the destination with `AI_BACKUP_DIR`. The output is written
to a temporary file, decrypted and listed for verification, and only then moved
into place with mode `600`.

The age identity and the SSH private key are the recovery keys. Store at least
one of them outside the workstation; an encrypted archive without a private
key is unrecoverable.

## Restore

Restore into a temporary directory first and inspect the contents:

```sh
work=$(mktemp -d)
age -d -i ~/.config/age/keys.txt \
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
