# Best practices for skill creators

Distilled from the Agent Skills best-practices guide (agentskills.io) and
Anthropic's skill-creator.

## Start from real expertise

A skill written from generic model knowledge is vague. Build it from a real
task: the steps that worked, the corrections the user made, the input/output
formats, the project-specific conventions. Existing docs, runbooks, configs and
commit history are good raw material.

## Refine with real execution

Run the skill on real prompts, read the **transcripts** (not only the outputs)
and feed what you see back: what triggered falsely, what was missed, what was
wasted. Even one execute-then-revise pass improves quality a lot.

## Spend context wisely

- **Add what the agent lacks, omit what it knows.** Skip explanations of what a
  PDF is, how HTTP works, what a migration does. Keep project-specific
  conventions, non-obvious edge cases, the exact tools to use.
- **Coherent units.** One skill = one unit of work that composes with others.
  Too narrow → several skills load for one task; too broad → imprecise triggering.
- **Moderate detail.** Concise stepwise guidance + a working example beats
  exhaustive documentation.
- **Progressive disclosure.** SKILL.md < 500 lines; move detail to
  `references/` and say *when* to read it ("read references/api-errors.md when
  the API returns a non-200").

## Calibrate control

- **Match specificity to fragility.** Flexible work → explain *why*, let the
  agent decide. Fragile sequence → give the exact command.
- **Defaults, not menus.** Pick one default; mention the alternative briefly.
- **Procedures over declarations.** Teach *how to approach* a class of
  problems, not the answer for one instance.

## Patterns that work

- **Gotchas** — environment-specific facts that defy assumptions; the highest
  value content. Add every correction the user makes.
- **Templates** — a concrete output template beats prose about the format.
- **Checklists** — for multi-step workflows with gates.
- **Validation loops** — do, validate, fix, repeat until it passes.
- **Plan-validate-execute** — for batch/destructive operations.
- **Bundle scripts** — when the agent rebuilds the same logic every run, write
  it once in `scripts/`.

## Style

Imperative form. Explain the why rather than shouting MUST/ALWAYS. Be general
(the skill will be used on many prompts), not overfit to the examples you
tested. Keep the description factual and specific, with the user's own words.
