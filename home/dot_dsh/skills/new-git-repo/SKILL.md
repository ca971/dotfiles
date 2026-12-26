---
name: new-git-repo
description: Create a new Git repository from an empty project folder to a clean working tree — git init on main, scaffold, signed conventional initial commit, gh repo create + push, repository settings, verification.
whenToUse: Use when the user asks to create or start a new Git repository or project folder that should become a repo, from the empty directory to a clean working tree.
---

# New Git repository — empty folder → clean working tree

The dotfiles' **global** Git configuration already applies to every new repo:
do not copy it repo-locally. `init.defaultBranch=main`,
`commit.gpgsign=true` + `gpg.format=ssh`, `user.useConfigOnly=true`,
`core.hooksPath=~/.config/git/hooks`, `core.excludesFile=~/.config/git/ignore`,
`commit.template=~/.config/git/commit-template`, `pull.ff=true`,
`push.autoSetupRemote=true`.

## 0. Decide (ask only what you cannot infer)

- name → kebab-case, folder `~/Projects/<name>` (the `proj`/`mkproj` convention);
- visibility → **private** unless the user says public;
- license → only if the user chooses one;
- stack → `.gitignore` and CI template;
- one-line description.

## 1. Folder + repository

```sh
mkdir -p ~/Projects/<name> && cd ~/Projects/<name>
git init -b main
git status                     # On branch main — No commits yet
```

`git init` alone already yields `main` (`init.defaultBranch`). No
`git config --local` is needed for identity, signing or hooks.

## 2. Check the signing setup

```sh
git signing-doctor             # must end with "Git signing OK"
```

If the agent has no key (TTL 8h expired): `git signing-load`. The daily
ed25519 key is `~/.ssh/keys/id_signing_ed25519` (passphrase in the Keychain);
the YubiKey sk keys stay the root identity (tags/releases).

## 3. Scaffold — only what you will maintain

- `README.md` — title, one-line description, quickstart;
- `.gitignore` — stack-specific (the global ignore already covers `.DS_Store`,
  `.env`, editor backups…);
- `LICENSE` — only if the user chose one;
- `.editorconfig`, `.gitattributes` (`* text=auto eol=lf`, lockfiles
  `linguist-generated`);
- optional: `justfile`, `.github/workflows/ci.yml`,
  `.github/dependabot.yml`, `.env.example` (never `.env`).

No secrets in the tree — the pre-commit hook runs gitleaks on the first commit.

## 4. First commit (signed, conventional)

```sh
git add -A
git commit -m "chore: initial commit"
git log --show-signature -1     # Good "git" signature … ED25519
```

- `commit-msg` hook enforces conventional commits
  (`feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert|release`),
  subject ≤ 72 chars;
- `pre-commit` runs gitleaks, shellcheck/shfmt, prettier, ruff, taplo,
  fish_indent… (missing tools are skipped).

## 5. Create the GitHub repository and push

```sh
gh auth status
gh repo create <name> --private --source=. --remote=origin --push \
  --description "<one line>"
```

- `--public` only if the user asked. This adds `origin`, pushes `main` and sets
  upstream. Manual equivalent: `git remote add origin … && git push -u origin main`.
- the `pre-push` hook asks to confirm a push to a protected branch (`main`) on
  `/dev/tty` — answer yes; non-interactive: `GITHOOKS_ALLOW_PROTECTED_PUSH=1 git push …`.

## 6. Harden and automate (recommended)

```sh
gh repo edit --add-topic <topic> --enable-auto-merge=true --delete-branch-on-merge=true
gh repo edit --enable-secret-scanning=true --enable-secret-scanning-push-protection=true
gh api -X PUT repos/<owner>/<name>/vulnerability-alerts
gh api -X PUT repos/<owner>/<name>/automated-security-fixes
```

- optional: require signed commits on `main`
  (`gh api -X POST repos/<owner>/<name>/branches/main/protection/required_signatures`);
- add `.github/workflows/ci.yml` and `.github/dependabot.yml` when the stack
  has tests.

## 7. Verify — clean working tree

```sh
git status              # On branch main — nothing to commit, working tree clean
git log --oneline -1
git remote -v
git branch -vv          # main … [origin/main]
gh repo view --json name,visibility,defaultBranchRef
```

## Checklist

- [ ] folder created, `git init -b main`
- [ ] `git signing-doctor` OK (else `git signing-load`)
- [ ] README + .gitignore (+ LICENSE if chosen) committed
- [ ] first commit signed and conventional
- [ ] `gh repo create … --source=. --remote=origin --push`
- [ ] description, topics, auto-merge, secret scanning, alerts
- [ ] `git status` clean, `main` tracks `origin/main`

## Related

- Dotfiles change workflow: `~/dotfiles/docs/WORKFLOW.md`
- Git config: `~/dotfiles/docs/GIT-CONFIG.md` · hooks: `docs/GIT-HOOKS.md`
- Signing: `docs/YUBIKEY.md` · secrets vault: `docs/SECRETS.md`
