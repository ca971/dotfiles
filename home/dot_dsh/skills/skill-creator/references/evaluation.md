# Testing a skill (DSH adaptation)

No Claude-Code eval tooling here: use DSH subagents (or simulate inline when
they are not available).

## 1. Prompts

Write 2–3 realistic prompts a user would actually type — including the casual,
partial ones. Save them:

```json
{
  "skill_name": "example-skill",
  "evals": [
    {"id": 0, "prompt": "user's task prompt", "expected_output": "what a good result looks like", "files": []}
  ]
}
```

## 2. Run with and without the skill

Workspace sibling to the skill directory:

```
<skill-name>-workspace/iteration-1/
├── eval-0/
│   ├── with_skill/outputs/
│   └── without_skill/outputs/
└── eval-1/…
```

- with skill: "Read <skill-path>/SKILL.md and follow it. Task: <prompt>.
  Save outputs to …".
- baseline: same prompt, no skill path.
- run both in the same turn (subagent tool) so they finish together.
- read the **transcripts**: wasted steps, wrong turns, instructions that did
  not apply → the skill is too vague or too broad.

## 3. Grade and iterate

- compare outputs against `expected_output`; for checkable things write a
  script rather than eyeballing.
- record every user correction in the skill's Gotchas.
- apply the improvements, run iteration-2 (keep the previous iteration for
  comparison), repeat until the user is satisfied.

## 4. Triggering (description) test

- write ~20 queries: 8–10 should-trigger (formal, casual, no keyword) and 8–10
  near-miss should-not-trigger.
- show a subagent only the `name + description` catalog line and the query,
  ask: "would you load this skill?". Measure the hit rate.
- rewrite the description around the phrases that must trigger; re-run.

## 5. Done

- `python3 scripts/validate_skill.py <skill-dir>` passes;
- the skill is deployed (`~/.dsh/skills/<name>/SKILL.md`) and `skill <name>`
  loads it;
- the dotfiles change is committed (docs/WORKFLOW.md).
