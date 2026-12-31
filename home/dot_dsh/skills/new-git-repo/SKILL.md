---
name: new-git-repo
description: Create a new ghq-managed Git repository from an empty project folder to a clean, pushed working tree — ghq create, scaffold, signed conventional first commit, gh repo create + push, feature branch, tests, PR, merge, sync main and clean worktree. Use when the user asks to start a new repo or project, to create a project with ghq, to git init a new folder, to scaffold a new codebase, or to set up a brand-new GitHub repository — even if they only name a folder or say "new project".
whenToUse: New repository, new project folder, ghq create, git init, scaffold a repo, new GitHub repository, first PR.
---

# New Git repository — ghq → clean pushed working tree

Scope: a new project folder → a ghq-managed local repository under
`~/dev/src/<host>/<owner>/<repo>` → GitHub → a feature branch with a signed
commit, tests, PR, merge and a clean `main` worktree.

The dotfiles' **global** Git config already covers this repository — do not
write repo-local identity, signing or hook settings: `init.defaultBranch=main`,
`commit.gpgsign=true` (`gpg.format=ssh`), `user.useConfigOnly`,
`core.hooksPath=~/.config/git/hooks`, `core.excludesFile`, `commit.template`,
`pull.ff=true`, `push.autoSetupRemote=true`.

## A. Create the ghq-managed local repository

Use the GitHub owner explicitly. `ghq create myproj` would derive the owner
from the OS user (`github.com/ca/myproj`); use `ca971/myproj`:

```sh
ghq create ca971/myproj
cd "$(ghq root)/github.com/ca971/myproj"
git branch --show-current          # main
ghq list --full-path -e ca971/myproj
```

`ghq create` only creates and initializes the local repository; it does not
create the GitHub remote. `mkproj` was removed — do not recreate project
folders outside the ghq root.

## B. Signing check

```sh
git signing-doctor        # must end with "Git signing OK"
```

If the agent has no key (TTL 8h expired): `git signing-load`.

## C. Scaffold and first commit on `main`

Scaffold only what you will maintain: `README.md`, `.gitignore`, optionally
`LICENSE` (only if the user chose one), plus `assets/gitattributes` →
`.gitattributes` and `assets/editorconfig` → `.editorconfig`. Details and a
README skeleton: `references/scaffold.md`. No secrets: the pre-commit hook
runs gitleaks on the first commit.

```sh
git add -A
git commit -m "chore: initial commit"
git log --show-signature -1     # Good "git" signature … ED25519
```

## D. Create the GitHub repository and push `main`

```sh
gh repo create ca971/myproj --private --source=. --remote=origin --push \
  --description "<one line>"
```

Use `--public` only if the user asked. This adds `origin`, pushes `main` and
sets upstream. The pre-push hook may ask for a confirmation on `main`; answer
yes (non-interactive: `GITHOOKS_ALLOW_PROTECTED_PUSH=1 gh repo create …`).
Then harden the repo with `references/hardening.md`.

## E. Feature branch, implementation, tests and commit

```sh
git switch -c feat/initial
# implement the first feature and its tests
# run the project's test command (e.g. just test / make test / npm test)
git diff --check
git add <explicit paths>
git commit -m "feat: <subject>"
git log --show-signature -1
```

Never claim tests passed without running them. A brand-new project must
define a real test command (or document that no test harness exists yet);
`git diff --check` is only a whitespace gate.

## F. Push and open the PR

```sh
git push -u origin feat/initial
gh pr create --base main --head feat/initial \
  --title "feat: <subject>" \
  --body "What changed and what was tested."
```

SSH push uses the YubiKey FIDO2 key (PIN + touch); HTTPS with the `gh`
credential helper is an alternative. If the repo is protected, required
checks must be green before merge — never force-push `main`.

## G. Watch checks, fix, merge

```sh
gh pr checks <number> --watch --interval 30
# fix failures, commit, push the same branch, re-watch
gh pr merge <number> --merge --delete-branch
```

For the dotfiles repo itself the required checks are `check`,
`check (arm64)`, `check (macOS)`, `check (Windows)` and
`clean-room (Windows)`; path-filtered checks (BSD, Linux clean-room, WSL,
Neovim) run only when relevant paths change. New project repos may have no
protection yet: still wait for CI and use the normal merge flow.

## H. Sync `main` and obtain a clean worktree

```sh
git switch main
git pull --ff-only
git branch -d feat/initial       # only if gh did not delete it locally
git status --short --branch      # ## main...origin/main
git branch -vv                   # main tracks origin/main
git worktree list                # only the main worktree
```

If SSH fetch is unavailable because the YubiKey is not inserted, use the
short-lived `gh` token over HTTPS without changing the stored remote:

```sh
git -c credential.helper= -c 'credential.helper=!gh auth git-credential' \
  pull https://github.com/ca971/<repo>.git main --ff-only
```

If `origin/main` is stale after a merge, repair the tracking ref explicitly
(`git update-ref refs/remotes/origin/main <merge-sha>`) and verify with
`git status --short --branch`. The final state must be:

```text
## main...origin/main
```

with an empty `git status --porcelain`, no leftover feature branch and no
untracked files.

## I. Final verification

```sh
gh repo view ca971/myproj --json name,visibility,defaultBranchRef
ghq list --full-path -e ca971/myproj
git status
git worktree list
```

- [ ] `ghq create ca971/<name>` under `~/dev/src/github.com/ca971/<name>`
- [ ] `git signing-doctor` OK (else `git signing-load`)
- [ ] README / .gitignore (+ LICENSE if chosen) committed on `main`
- [ ] first commit signed + conventional
- [ ] `gh repo create … --source=. --remote=origin --push`
- [ ] feature branch `feat/...`, tests run, signed conventional commit
- [ ] PR opened, checks watched and green, merged, branch deleted
- [ ] `main` synced, `git status` clean and tracking `origin/main`
- [ ] hardening applied (`references/hardening.md`)

## Gotchas

- The `pre-push` hook asks for a `/dev/tty` confirmation when pushing to a
  protected branch (`main`). Answer yes; non-interactive:
  `GITHOOKS_ALLOW_PROTECTED_PUSH=1 git push …`.
- The `commit-msg` hook enforces conventional commits
  (`feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert|release`),
  subject ≤ 72 chars.
- `gh repo create --source=.` needs at least one local commit and cannot be
  combined with `--gitignore/--license/--add-readme` — write the files first.
- The signing key lives in the agent with an 8h TTL. After expiry a commit
  asks for the key passphrase (and fails non-interactively) → `git signing-load`.
- Hooks are global (`core.hooksPath`): nothing to install per repository;
  `git hooks --check` confirms it is active.
- Direct pushes to `main` are rejected on protected repos; the dotfiles flow
  is branch → PR — see `~/dev/src/github.com/ca971/dotfiles/docs/WORKFLOW.md`.
- `mkproj` was removed from zsh, fish, Nushell and PowerShell; use
  `ghq create ca971/<name>` so the checkout lands in the ghq tree.

## References

- `references/scaffold.md` — what to write in the repo (files, README skeleton).
- `references/hardening.md` — `gh repo edit` / `gh api` hardening commands.
- `assets/gitattributes`, `assets/editorconfig` — copy into the new repo.
- `~/dev/src/github.com/ca971/dotfiles/docs/WORKFLOW.md` — the dotfiles change workflow (branch → PR → CI).
