---
name: skill-creator
description: Create, revise, validate and optimize DeepSeek Harness Agent Skills (SKILL.md bundles). Use when the user wants a new skill, wants to turn a workflow into a skill, to edit or restructure an existing skill, to write or sharpen a skill description so it triggers on the right prompts, or to validate a skill bundle.
whenToUse: New skill, turn a workflow into a skill, edit/audit/optimize an existing skill, write a description, validate a skill bundle.
---

# Skill creator (DSH)

A skill is a folder with a `SKILL.md` (YAML frontmatter + instructions) and
optional `scripts/`, `references/`, `assets/`. DSH puts only **name +
description** in the session catalog; the body loads when the skill is used;
resources load on demand. This skill is the working loop: capture intent →
draft → test → improve → sharpen the description → validate → deploy.

Adapted for DSH from Anthropic's `skill-creator` (Apache-2.0) and the Agent
Skills specification (agentskills.io).

## 1. Capture intent

- Prefer the conversation as source material: the workflow that was just done,
  the corrections the user made, the formats that were observed. Real
  expertise beats generic advice.
- Ask only what you cannot infer: what should the skill enable? when must it
  trigger (the user's phrases)? what is the output format? is it testable?
- Check for overlap first: `ls ~/.dsh/skills .dsh/skills 2>/dev/null` and read
  the closest existing skill.

## 2. Write SKILL.md

Frontmatter (DSH + agentskills.io):

- `name` — kebab-case, ≤ 64 chars, must equal the directory name.
- `description` — ≤ 1024 chars, the **only routing text** DSH shows in the
  catalog. Put what it does **and when to use it**: trigger words, synonyms,
  the user's own phrasings. A slightly "pushy" phrasing ("use when…, even if…")
  helps triggering; there is no separate when-to-use field in the catalog.
- `whenToUse` — optional routing hint (not shown in the DSH catalog).
- `license`, `compatibility` (≤ 500), `metadata` — optional.
- `disable-model-invocation: true` / `user-invocable: false` — optional policy.

Body: keep it under ~500 lines. Imperative form. Explain *why* instead of
shouting MUST. Add only what the agent would not know — cut generic knowledge.
Give defaults, not menus. Put environment-specific corrections in a **Gotchas**
section, output shapes in templates, multi-step work in checklists.

## 3. Bundle resources (progressive disclosure)

- `scripts/` — deterministic code, run without loading it into context.
- `references/` — docs loaded on demand; say **when** to read them.
- `assets/` — templates, data files.
- Reference files one level deep, relative to the skill root
  (`references/<file>.md`, `scripts/<script>.py`).

## 4. Test and iterate

- Write 2–3 realistic prompts a user would actually type → `evals/evals.json`.
- Run a subagent **with** the skill (tell it the SKILL.md path) and a baseline
  without it; compare outputs and read the transcripts, not just the results.
- Wasted steps → cut or sharpen the instruction. Every correction the user
  makes → add it to Gotchas. Repeat until the user is satisfied.
- See `references/evaluation.md` for the workspace shape.

## 5. Sharpen the description

- Generate ~20 trigger queries: 8–10 should-trigger (formal, casual, no
  keyword), 8–10 near-miss should-not-trigger.
- Rewrite the description around the phrases that must trigger; keep it
  factual and specific; mention synonyms.
- Re-check: the description **alone** should tell an agent when to load it.

## 6. Validate and deploy

- Run `python3 scripts/validate_skill.py <skill-dir>` (frontmatter, name,
  description length, links, size).
- In the dotfiles the source of truth is `~/dev/src/github.com/ca971/dotfiles/home/dot_dsh/skills/<name>/`
  → chezmoi deploys to `~/.dsh/skills/<name>/` (`just apply`). Editing the
  deployed copy only is lost on the next apply.
- Verify: the `skill` tool loads it by name, and it appears in the session
  catalog (name + description). Then commit via `~/dev/src/github.com/ca971/dotfiles/docs/WORKFLOW.md`.

## Checklist

- [ ] name kebab-case == directory name
- [ ] description ≤ 1024, says what **and** when (trigger words)
- [ ] body < 500 lines, no generic advice, gotchas included
- [ ] references, scripts, assets cited with "when to read/run"
- [ ] tested with 2–3 realistic prompts; corrections added to Gotchas
- [ ] `validate_skill.py` passes
- [ ] deployed to `~/.dsh/skills/<name>/SKILL.md`; `skill <name>` loads it

## References

- `references/spec.md` — DSH + Agent Skills format (fields, roots, loading).
- `references/best-practices.md` — writing guidance.
- `references/evaluation.md` — test loop with DSH subagents.
- `scripts/validate_skill.py` — validator (a directory or a skills root).
- `assets/SKILL.md.template` — starting skeleton.
