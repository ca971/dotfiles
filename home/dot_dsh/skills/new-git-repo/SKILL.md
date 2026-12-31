---
name: new-git-repo
description: Create a new Git repository from an empty project folder to a clean, pushed working tree — git init on main, scaffold, signed conventional first commit, gh repo create + push, repository hardening. Use when the user asks to start a new repo or project, to git init a new folder, to scaffold a new codebase, or to set up a brand-new GitHub repository — even if they only name a folder or say "new project".
whenToUse: New repository, new project folder, git init, scaffold a repo, new GitHub repository.
---

# New Git repository — empty folder → clean working tree

Scope: a new project folder (or a folder about to exist) → a clean working
tree whose first commit is signed and pushed to GitHub.

The dotfiles' **global** Git config already covers this repository — do not
write repo-local identity, signing or hook settings: `init.defaultBranch=main`,
`commit.gpgsign=true` (`gpg.format=ssh`), `user.useConfigOnly`,
`core.hooksPath=~/.config/git/hooks`, `core.excludesFile`, `commit.template`,
`pull.ff=true`, `push.autoSetupRemote=true`.

## Workflow

1. **Folder + repo**
   ```sh
   mkdir -p ~/dev/src/<name> && cd ~/dev/src/<name>
   git init -b main
   ```
   `~/dev/` is the `proj`/`mkproj` convention; the name is kebab-case.

2. **Signing check**
   ```sh
   git signing-doctor        # must end with "Git signing OK"
   ```
   If the agent has no key (TTL 8h expired): `git signing-load`.

3. **Scaffold the minimum** — only what you will maintain: README.md,
   .gitignore, optionally LICENSE (only if the user chose one), plus
   `assets/gitattributes` → `.gitattributes` and `assets/editorconfig` →
   `.editorconfig`. Details and README skeleton: `references/scaffold.md`.
   No secrets: the pre-commit hook runs gitleaks on the first commit.

4. **First commit** (signed + conventional)
   ```sh
   git add -A
   git commit -m "chore: initial commit"
   git log --show-signature -1     # Good "git" signature … ED25519
   ```

5. **GitHub repository**
   ```sh
   gh repo create <name> --private --source=. --remote=origin --push \
     --description "<one line>"
   ```
   `--public` only if the user asked. This adds `origin`, pushes `main` and
   sets upstream. Then harden the repo: `references/hardening.md`.

6. **Verify**
   ```sh
   git status                 # On branch main — nothing to commit, working tree clean
   git branch -vv             # main … [origin/main]
   gh repo view --json name,visibility,defaultBranchRef
   ```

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
- Direct pushes to `main` are allowed (with the confirmation above); the
  dotfiles flow is branch → PR — see `~/dev/src/github.com/ca971/dotfiles/docs/WORKFLOW.md`.

## Verification checklist

- [ ] `git init -b main` in the new folder
- [ ] `git signing-doctor` OK (else `git signing-load`)
- [ ] README / .gitignore (+ LICENSE if chosen) committed
- [ ] first commit signed + conventional
- [ ] `gh repo create … --source=. --remote=origin --push`
- [ ] hardening applied (`references/hardening.md`)
- [ ] `git status` clean, `main` tracks `origin/main`

## References

- `references/scaffold.md` — what to write in the repo (files, README skeleton).
- `references/hardening.md` — `gh repo edit` / `gh api` hardening commands.
- `assets/gitattributes`, `assets/editorconfig` — copy into the new repo.
- `~/dev/src/github.com/ca971/dotfiles/docs/WORKFLOW.md` — the dotfiles change workflow (branch → PR → CI).
