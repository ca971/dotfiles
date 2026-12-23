<!--
@file        docs/AI-REVIEW.md
@description Privacy review inventory for the AI configuration and memory that
              still lives outside the v3 dotfiles repository (audit H6).
@author      ca971
@license     MIT
@since       2026-12-23
@see         docs/AI-BACKUP.md, docs/SECRETS.md, docs/AUDIT.md
-->

# AI configuration privacy review (H6)

The AI configuration and memory still live outside the v3 dotfiles repository.
They are covered by the encrypted AI backup (`just backup-ai`, see
[`AI-BACKUP.md`](AI-BACKUP.md)); this page is the **inventory needed to decide**
whether any of it should be adopted into v3. No decision has been taken yet.

## What exists today (2026-12-23)

| Path | Size | Content | Sensitivity |
| --- | ---: | --- | --- |
| `~/.dotfiles-v2-archive/config/ai/` | 36 KB | `claude/config.yaml`, `codex/config.yaml`, `hermes/config.yaml`, `opencode/config.yaml`, `shared/{AGENT,MEMORY,USER,SOUL,CLAUDE}.md` | Personal memory and prompts |
| `~/.dotfiles-v2-archive/skills/` | 20 MB | skill definitions, generated skills, `generate.py` | Mixed: some code, some personal content |
| `~/.codex/` | 522 MB | `config.toml` (2.5 KB), `AGENT.md`, `MEMORY.md`, `hooks.json`, memories, sessions, plugins, sqlite state | Memory, sessions, possible credentials |
| `~/.hermes/` | 13 GB | `config.yaml` (15 KB), `auth.json` (2.3 KB), state, caches, installs | Auth tokens, memory, large runtime |
| `~/.claude/` and `~/.claude.old/` | 15 MB | `settings.json`, hooks, projects, sessions, plugins | Project content, sessions |
| `~/.dsh/` | 1.9 GB | `.credentials.yaml` (0.9 KB), agent presets, sessions, storages, profiles | Credentials, transcripts |

Only small configuration files are candidates for the repository; the bulk is
runtime state, transcripts, caches and credentials.

## Candidate files (small, config only)

- `.dotfiles-v2-archive/config/ai/*/config.yaml` — tool configuration.
- `.codex/config.toml`, `.codex/hooks.json` — Codex configuration.
- `.claude/settings.json`, `.claude/hooks/` — Claude settings.
- `.hermes/config.yaml` — Hermes configuration.
- Shared prompt files (`AGENT.md`, `CLAUDE.md`, `SOUL.md`) — personal content;
  review before publishing.

## Must stay outside the repository

- `~/.hermes/auth.json`, `~/.dsh/.credentials.yaml`, any `.env`, tokens.
- Memories (`MEMORY.md`, `USER.md`, `memories*`, sqlite databases).
- Sessions and transcripts (`sessions/`, `projects/`).
- Caches, installs, logs and large runtime directories.

## Recommendation

Keep the AI configuration outside v3 for now. The encrypted backup is the
correct recovery path. If part of it is adopted later, start with the small
config files above after removing personal values, and keep every secret and
every memory/session file out of Git. This is a privacy decision, not a
technical blocker.

## Decision

Status: **pending** — owner decision. The technical backup and restore are in
place and verified.
