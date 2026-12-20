<!--
@file        docs/GIT-CONFIG.md
@description Modular global Git configuration, identity and safety choices.
@author      ca971
@license     MIT
@since       2026-12-20
@see         home/dot_gitconfig.tmpl, docs/GIT-HOOKS.md
-->

# Git configuration

## Modular layout

`~/.gitconfig` is now a small root that includes the private identity file and
the managed modules in `~/.config/git/config.d/`:

```text
~/.gitconfig
  ├─ ~/.config/git/local.gitconfig          private identity (not managed)
  ├─ config.d/10-signing.gitconfig           signing, commit/tag, integrity
  ├─ config.d/20-core.gitconfig              core, network, branch, merge
  ├─ config.d/30-ui.gitconfig                diff, delta, log, status, colors
  ├─ config.d/40-services.gitconfig          credentials and URL shortcuts
  ├─ config.d/50-maintenance.gitconfig       submodules, LFS, GC
  └─ config.d/60-aliases.gitconfig           aliases
```

The source lives in `home/dot_config/git/config.d/`. Chezmoi deploys it; edit
the source and run `just apply`, never edit `~/.config/git/config.d/` directly.
`40-services.gitconfig.tmpl` keeps the macOS-only `osxkeychain` helper guarded
by a chezmoi template.

The identity stays private in `~/.config/git/local.gitconfig` (mode `0600`) and
is included unconditionally. `user.useConfigOnly = true` prevents Git from
inventing an identity when that file is missing. Per-repository identity
belongs in the repository's local config (`git config --local user.email ...`);
there are no longer duplicate `includeIf` entries for `~/Projects` and `~/OSS`,
and no include for the absent `work.gitconfig`.

## Policy corrections

The previous combination `pull.rebase = true` with `pull.ff = only` meant that
a diverged `git pull` aborted with “Not possible to fast-forward” instead of
rebasing. The global policy is now `pull.rebase = true` without `pull.ff =
only`; `git pull` rebases as intended. `push.default = simple` replaces
`current`, so an upstream with a different name is respected.

Other settings keep their original intent: signed commits and tags, SSH
signing, `merge.conflictstyle = zdiff3`, rerere, autosquash/autostash,
commit-graph, pruning, maintenance and the global `core.hooksPath`.

## Safer aliases

Destructive aliases now require an explicit confirmation through
`~/.local/bin/git-confirm`:

- `git hard` — `git reset --hard HEAD`;
- `git nuke` / `git nevermind` — reset + clean;
- `git clean-all` — clean + reset.

`git-confirm` prints the exact command, accepts only `y`/`yes`, and cancels
otherwise. `git wip` now requires explicit paths instead of staging the whole
working tree with `git add -A`. `git deploy` pushes the current branch instead
of hardcoding `origin main` and sleeping; `git prm` no longer forces squash;
`git gone` uses `git branch -d` rather than `-D`.

`delta.hyperlinks-file-link-format` now uses a neutral
`file://{path}#L{line}` link instead of a `vscode://` URL inconsistent with
the configured `nvim` editor.

## Diagnostics and tests

```sh
git config --show-origin --get-all include.path
git config --list --show-origin
git hard          # prompts before resetting
just check
```

`tests/git.bats` covers the include graph, policy values, the confirmation
wrapper and the alias safety checks.
