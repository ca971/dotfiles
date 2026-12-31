<!--
@file        docs/SKILLS.md
@description DeepSeek Harness Agent Skills shipped by the dotfiles.
@author      ca971
@license     MIT
@since       2026-12-26
@see         docs/WORKFLOW.md, docs/COMMANDS.md
-->

# DSH Agent Skills

The dotfiles ship DeepSeek Harness skills, managed by chezmoi:

- **source** `home/dot_dsh/skills/<name>/` → **target** `~/.dsh/skills/<name>/`
  (the `user-dsh` root, rank 400; project roots `.dsh/skills` and
  `.agents/skills` win over it);
- DSH puts only **name + description** in the session catalog; the body loads
  when the skill is used; `references/`, `scripts/`, `assets/` load on demand;
- a skill is a folder: `SKILL.md` (YAML frontmatter + instructions) plus
  optional `references/`, `scripts/`, `assets/`.

## Skills

| Skill | What it does |
|---|---|
| [`new-git-repo`](../home/dot_dsh/skills/new-git-repo/SKILL.md) | `ghq create` → GitHub → feature branch → tests → PR → merge → synced clean worktree: scaffold, signing check, signed conventional commits, `gh repo create --source --push`, hardening. |
| [`skill-creator`](../home/dot_dsh/skills/skill-creator/SKILL.md) | Create, revise, validate and optimize DSH skills: format, writing guidance, testing with subagents, description tuning. |

## Add or change a skill

1. Edit `home/dot_dsh/skills/<name>/SKILL.md` (+ `references/`, `scripts/`,
   `assets/`).
2. Validate:
   ```sh
   python3 home/dot_dsh/skills/skill-creator/scripts/validate_skill.py \
     home/dot_dsh/skills/<name>
   ```
3. `just check`, then commit / PR / merge — see [`WORKFLOW.md`](WORKFLOW.md).
4. `just apply` deploys it; verify with the `skill` tool (`skill <name>`) and
   the session catalog. While developing, a manual copy to
   `~/.dsh/skills/<name>/` is fine.

## Format (agentskills.io + DSH)

- `name` — kebab-case, ≤ 64 chars, **equals the directory name**.
- `description` — 1..1024 chars: what it does **and when to use it**. It is the
  only routing text DSH shows in the catalog, so the trigger words live here.
- `whenToUse` (optional DSH hint), `disable-model-invocation`,
  `user-invocable`, `license`, `compatibility` (≤ 500), `metadata`.
- body < 500 lines; progressive disclosure; references one level deep.
- roots are scanned at their top level only (`<name>/SKILL.md` or `<name>.md`);
  nested `**/SKILL.md` is not discovered.
- editing `SKILL.md` is picked up live by the watcher (no restart).

The validator checks frontmatter, name/directory match, lengths, unknown keys,
missing relative references and body length.
