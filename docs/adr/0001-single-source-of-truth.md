# ADR 0001 — Definitions are the single source of truth

- Status: accepted
- Date: 2026-12-17

## Context

Environment variables, aliases, PATH candidates, plugins and package manifests
were duplicated across zsh, bash, fish, nushell and PowerShell files.

## Decision

`definitions/*.toml` is the single source; `scripts/generate.py` renders every
shell-native file and the manifests. Generated files carry a header and are
checked with `--check` in `just check`.

## Consequences

Editing a generated file is a CI failure; edit the definition and run
`just generate`. The generator is the only place that knows the profile
selection and the `@profiles` tags.
