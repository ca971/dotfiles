<!--
@file        docs/GIT-HOOKS.md
@description Single-source Git hooks, their activation and their maintenance.
@author      ca971
@license     MIT
@since       2026-12-19
@see         home/dot_config/git/hooks/, home/dot_gitconfig.tmpl,
             home/dot_local/bin/executable_git-hooks
-->

# Git hooks

## One active source

```text
~/dev/src/github.com/ca971/dotfiles/home/dot_config/git/hooks/     source (chezmoi, executable_* names)
                  │
                  │  just apply
                  ▼
~/.config/git/hooks/                       active directory
                  ▲
                  │  core.hooksPath = ~/.config/git/hooks (global ~/.gitconfig)
                  │
every Git repository, existing or created later
```

The managed hooks have one authoring source: `home/dot_config/git/hooks/` in
this repository. Chezmoi deploys them to `~/.config/git/hooks/`, and the global
Git configuration selects that directory with `core.hooksPath`. Git then runs
the hooks from this central directory for every repository; it does **not**
need copies in a repository's `.git/hooks/` directory.

`git hooks` (implemented by `~/.local/bin/git-hooks`) prints the effective
configuration for the current repository, `git hooks --check` validates it and
`git hooks --all` runs the pre-commit checker set on every file in HEAD.

## The four locations

| Location | Role |
| --- | --- |
| `~/dev/src/github.com/ca971/dotfiles/home/dot_config/git/hooks/` | Canonical source. Edit here, then run `just apply`. Files use the chezmoi `executable_` prefix. |
| `~/.config/git/hooks/` | Deployed, active directory. Never edit it directly: the next apply overwrites it. |
| `<repo>/.git/hooks/` | Git's default fallback location. Ignored while `core.hooksPath` is set; Git may leave `*.sample` files there. |
| `~/dev/github/git-templates/` and `~/.git-templates/` | Legacy template-machine copies. Retired; not used by the active configuration. |

`init.templateDir` must remain unset. A template directory copies files into
each new repository, which is exactly the drift this architecture avoids.

## Why `core.hooksPath` instead of `init.templateDir`

- **One copy, one update.** Editing the dotfiles and applying them updates every
  repository at once. There is no per-repository stale copy to update.
- **Immediate coverage.** Existing clones use the hooks too, not only repositories
  created after the template was installed.
- **No silent drift.** There is nothing to re-copy after `git init` or a template
  change. `git hooks --check` detects inactive copies and template settings.
- **Safer defaults.** Repository-local hooks do not run behind your back while
  the global hook path is active. A repository can still opt in explicitly with
  its own local `core.hooksPath` (see below).

## What happens on `git init`

```sh
git init my-repo
cd my-repo
git rev-parse --git-path hooks   # -> ~/.config/git/hooks (absolute path)
git hooks --check                # -> Git hooks OK: 4 managed hooks ...
```

`git init` creates the normal `.git/hooks/*.sample` files, but no managed hook
files. That is expected: Git resolves `core.hooksPath` first, so the next
`git commit`, `git push` or merge invokes the central hooks directly.

## Installed hooks

| Hook | When | Purpose |
| --- | --- | --- |
| `commit-msg` | On commit | Validate Conventional Commits and message formatting. Merge, revert and fixup messages are exempt. |
| `pre-commit` | On commit | Check staged contents only: regex credentials, gitleaks staged scan, backup files, large files, conflict markers, trailing whitespace and enabled language checks. |
| `pre-push` | On push | Validate pushed refs, WIP/fixup commits and protected-branch confirmation, then re-run the full `pre-commit` checker set on each pushed snapshot; also checks tag/version rules. |
| `post-merge` | After merge/pull | Print the changed-area, lockfile, workflow, version and next-action summary. |
| `_lib.sh` | Shared | Colors, config lookup, skip logic and checker registry. |

The hooks and their tests live in `home/dot_config/git/hooks/` and
`tests/hooks.bats`. The Git configuration tests live in `tests/git.bats`.

## Configuration and skipping

A repository can opt into settings with a root `.githooks.conf`; see
`home/dot_config/git/hooks/_lib.sh` for all sections and keys. Priority is:
environment variable, then `.githooks.conf`, then default.
`enable` and `disable` accept comma-separated names, optionally with spaces;
the `#` starts an inline comment.

This repository ships a root `.githooks.conf` with
`[pre-push] verify_signatures = true`, so pushes must contain verified signed
commits. Other repositories still default to `false` unless they opt in.

```ini
[global]
skip_all = false
strict = false

[pre-commit]
enable = shellcheck,json-syntax
timeout_seconds = 300

[commit-msg]
subject_max_length = 72

[pre-push]
version_file = lua/core/version.lua
changelog_file = CHANGELOG.md
protected_branches = main|master|production|release|staging
verify_signatures = false
```

When an enabled checker matches staged files but its tool is missing, the
hook now reports `skipped` and the final summary counts it. To turn these
missing tools into errors, enable strict mode:

```ini
[global]
strict = true
```

`[pre-commit] strict = true` or the environment variables `GITHOOKS_STRICT=1`
and `GITHOOKS_PRE_COMMIT_STRICT=1` override it for one invocation. The summary
line reports how many checks passed, warned or were skipped.
For deterministic diagnostics, `GITHOOKS_MISSING_TOOLS=shellcheck,ruff` makes
`command_exists` treat those tools as unavailable.

`[pre-commit] timeout_seconds` puts a wall-clock limit around each checker
invocation (default 300 s; `0` disables it). GNU `timeout`, `gtimeout` or a
Perl alarm fallback is used depending on the platform. A timeout is reported
as a checker failure instead of hanging the hook.

`gitleaks` is part of the global DevSecOps mise toolchain and runs as the
`gitleaks` checker:

```sh
gitleaks git "$REPO_ROOT" --staged --no-banner --redact --exit-code 1
```

The regex scanner remains as a dependency-free fallback. Disable the tool
with `disable = gitleaks`; under strict mode a missing gitleaks is an error
like any other missing checker tool.

### Formatter failures and the staged snapshot

`pre-commit` checks the content that is in the Git index, not the working
tree. A formatter such as StyLua therefore has to run on the staged files and
then those files must be re-staged:

```sh
git diff --cached --name-only -z '*.lua' | xargs -0 stylua
git diff --cached --name-only -z '*.lua' | xargs -0 git add --
git commit
```

If the working tree has been formatted but `git status` still shows `AM`
(added to the index, modified in the worktree), the old unformatted snapshot
is still what the hook sees. The StyLua failure message prints the same
re-staging hint and uses NUL-delimited paths so filenames with spaces are
safe.

### pre-push revalidation

`pre-push` reuses the `pre-commit` hook instead of maintaining a second list of
language checkers. For every unique pushed SHA it creates a temporary
worktree, resets that worktree's `HEAD` to the comparison baseline while
leaving its index at the pushed tree, and runs `git hook run pre-commit`. The
worktree is removed on exit. The comparison baseline is the remote SHA when
known, otherwise the newest merge-base with a remote-tracking branch, the
parent of the oldest pushed commit, or finally an empty-tree commit.

This means the pushed snapshot receives the same checks and configuration as a
commit (`[pre-commit]`, `[global] strict`, `enable`/`disable`, missing-tool
reporting). The original repository's `.githooks.conf` is passed through, and
the working tree is never used as the snapshot.

`pre-push` honours `SKIP_PRE_PUSH`, `SKIP_HOOKS` and `[pre-push] skip`.
`version_file`, `changelog_file` and `protected_branches` are configurable;
when the version or changelog file is absent on a tag, the hook prints an
informational skip instead of a warning. An empty value disables the
corresponding check.

### Commit signatures

`[pre-push] verify_signatures = true` (or
`GITHOOKS_PRE_PUSH_VERIFY_SIGNATURES=1`) requires every pushed commit to have
`%G? = G`. Unsigned (`N`) and unverifiable (`E`) commits are reported and
blocked. It is disabled by default because merge commits created by GitHub
and unsigned contributions are common.

Common bypasses:

```sh
SKIP_HOOKS=1 git commit -m "chore: ..."   # skip every hook (also GITHOOKS_SKIP=1)
SKIP_PRE_COMMIT=1 git commit -m "fix: ..." # skip one hook
git commit --no-verify                      # Git-native skip
git push --no-verify                        # Git-native skip
GITHOOKS_ALLOW_PROTECTED_PUSH=1 git push    # explicit non-interactive protected push
```

## Per-repository override

The central path is a global default. A repository can override it locally:

```sh
# Use that repository's own .git/hooks directory instead
git config --local core.hooksPath .git/hooks

# Or point at a tracked project hook directory
git config --local core.hooksPath .githooks

# Return to the central managed hooks
git config --local --unset core.hooksPath
```

After setting a local override, `git hooks` shows it and `git hooks --check`
fails by design because the central managed hooks are no longer active. To
disable hooks for a single command without changing configuration, use
`git ... --no-verify`.

## Maintenance and diagnostics

```sh
git hooks                 # effective path, source, hook inventory and overrides
git hooks --check         # non-zero on a missing hook, override, templateDir or stale copy
git hooks --all           # run pre-commit checkers on every file in HEAD
git hooks --formatters    # formatter commands and lint-only extensions
git config --show-origin --get core.hooksPath
git rev-parse --git-path hooks
just apply                # deploy the source after editing a hook
just check                # ShellCheck, shfmt and the hooks tests
just doctor               # includes git hooks --check
```

`git hooks --all` is the all-files equivalent for this hook suite. It checks
the committed `HEAD` snapshot (not untracked or uncommitted files) through a
temporary worktree, then removes it. Use `just check` or stage files and run
`pre-commit` for the working tree.

`git hooks --formatters` prints the formatter command for each extension that
the pre-commit hook knows. Formatters (Lua/StyLua, Python/Ruff with Black
fallback, TOML/Taplo, Prettier for JS/TS, CSS, HTML, JSON and Vue/Handlebars,
clang-format for C/C++, shfmt for sh/bash, fish_indent for Fish, Go/gofmt,
Rust/rustfmt, Terraform) rewrite the worktree; re-stage the file afterwards.
ShellCheck, yamllint, JSON syntax, markdownlint, stylelint and hadolint remain
as additional lint/syntax checks. The command is available from any Git work
tree and reflects the same extension list used by the hook.

Markdown and YAML are deliberately not sent through Prettier yet: 21 existing
documentation/config files are not Prettier-formatted, so enabling those types
would require a separate, large reformat. `.zsh` stays on ShellCheck only
(shfmt is exposed for sh/bash, as in the Neovim sh language pack); Svelte and
Astro need extra Prettier plugins and remain editor-side.

Prettier, clang-format and shfmt are installed by the global mise toolchain;
`fish_indent` is a builtin of the pinned Fish 4.9.3, so the generator and hook
invoke it through `fish -c` (the Linux Fish tarball has no separate binary).
shfmt reads the repository `.editorconfig` snapshot: the dotfiles file sets
`switch_case_indent = true` for sh/bash/zsh.

To change a hook, edit its `home/dot_config/git/hooks/executable_*` source (or
`_lib.sh`), run `just apply`, and commit the source through the normal PR flow.
Never patch `~/.config/git/hooks/` or recreate per-repository copies.

On 2026-12-19 the old copies were removed from the local repositories after an
archive was written to
`~/.local/state/dotfiles/legacy-git-hooks-20261219.tar.gz`. The old
`ca971/git-templates` repository is deprecated; do not run its installer.

## Parallelism and migration assessment

Timeouts now bound individual checker calls. The engine is still sequential:
the checker result counters and output ordering are Bash-local, so naïve
background jobs would need result aggregation and deterministic output
rewriting. That refactor was deliberately left out of the timeout patch.

`lefthook` and `pre-commit` are the two realistic migration candidates.
`lefthook` offers parallel jobs and a clear top-level hook runner;
`pre-commit` offers isolated tool environments and a mature all-files model.
Both would require translating the custom behaviors this suite relies on
(staged-index snapshots, pushed-tree revalidation, protected-branch `/dev/tty`
confirmation, `.githooks.conf`, skip/strict semantics). That migration is
deferred until the checker matrix actually needs that throughput; the current
incremental approach keeps the tested behavior intact.
