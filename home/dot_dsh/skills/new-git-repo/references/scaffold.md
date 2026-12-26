# Scaffold for a new repository

Write only what you will actually maintain. The global `.gitignore` already
covers `.DS_Store`, `.env`, editor backups and similar noise.

| File | When |
|---|---|
| `README.md` | always — title, one line, quickstart |
| `.gitignore` | always — stack-specific (`node_modules/`, `.venv/`, `target/`…) |
| `.gitattributes` | copy `assets/gitattributes` |
| `.editorconfig` | copy `assets/editorconfig` |
| `LICENSE` | only if the user chose one |
| `.github/workflows/ci.yml` | when the stack has tests |
| `.github/dependabot.yml` | optional |
| `.env.example` | optional — never `.env` |

## README skeleton

```markdown
# <name>

<one-line description>

## Quickstart

```sh
<install / run>
```

## Development

<tests, lint, layout — only if they exist>
```

## .gitignore

Start from the stack's canonical template (github/gitignore) and add only what
is specific. Do not add `.env` — the global ignore already covers it.

## CI / dependencies

Add `.github/workflows/ci.yml` and `.github/dependabot.yml` when the stack has
tests or dependencies. A minimal workflow: checkout, install the toolchain,
run the tests. Keep it in the stack's own tooling (no invented commands).
