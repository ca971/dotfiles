# Agent Skills format — DSH + agentskills.io

Sources: the Agent Skills specification (agentskills.io/specification) and the
DSH skill subsystem documentation (installed DSH version).

## Layout

```
skill-name/
├── SKILL.md          # required: YAML frontmatter + instructions
├── scripts/          # optional: executable code
├── references/       # optional: documentation loaded on demand
└── assets/           # optional: templates, data, images
```

## SKILL.md frontmatter

| Field | Required | Constraints |
|---|---|---|
| `name` | yes | ≤ 64 chars; `a-z`, `0-9`, `-` only; no leading/trailing `-`; no `--`; **must equal the directory name** |
| `description` | yes | 1–1024 chars; describes what it does **and when to use it** |
| `license` | no | license name or bundled license file |
| `compatibility` | no | ≤ 500 chars (environment requirements) |
| `metadata` | no | map string → string |
| `allowed-tools` | no | space-separated tool names (experimental) |
| `whenToUse` | DSH | optional routing hint — **not** shown in the DSH catalog |
| `disable-model-invocation` | DSH | `true` → hidden from model catalogs |
| `user-invocable` | DSH | `false` → hidden from human-facing commands |

The body is free-form Markdown (step-by-step instructions, examples, edge cases).

## Where DSH finds skills (rank order)

| Rank | Source | Root |
|---|---|---|
| 100 | project-dsh | `<projectRoot>/.dsh/skills` |
| 200 | project-agents | `<projectRoot>/.agents/skills` |
| 300 | custom | `Config.customSkillDirs` |
| 400 | user-dsh | `~/.dsh/skills` |
| 500 | user-agents | `~/.agents/skills` |

- project root = nearest ancestor containing `.git`, else the cwd;
- a root is scanned at its **top level only**: directory bundle
  `<name>/SKILL.md` or flat `<name>.md`; nested `**/SKILL.md` is not discovered;
- duplicate names: the nearest scope layer wins; inside a layer the rank order
  decides, then provider order;
- the session **catalog contains only `name` + `description`** — no body, no
  path, no `whenToUse` (so the description must carry the "when");
- loading a skill re-reads the current file: body edits need no restart and the
  watcher picks up SKILL.md changes;
- relative references in the body resolve from the skill directory
  (`resourceBase`): `references/x.md`, `scripts/y.py`, `assets/z`.

## Progressive disclosure

1. **metadata** (`name` + `description`, ~100 tokens) — always in the catalog;
2. **SKILL.md body** (< 500 lines, < ~5000 tokens) — loaded when the skill is used;
3. **resources** — `scripts/`, `references/`, `assets/` loaded on demand.

## Validation

```sh
python3 scripts/validate_skill.py <skill-dir>        # one skill
python3 scripts/validate_skill.py <skills-root>      # every child skill
```
