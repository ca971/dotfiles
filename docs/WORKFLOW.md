<!--
@file        docs/WORKFLOW.md
@description Step-by-step change workflow: from editing a dotfile to a clean
              working tree, with the atomic-chat cask as a worked example.
@author      ca971
@license     MIT
@since       2026-12-26
@see         docs/CHEATSHEET.md, docs/SSOT.md, docs/COMMANDS.md
-->

# Change workflow — from an edit to a clean working tree

Every change follows the same loop:

```
branch → edit the source of truth → regenerate → check → signed commit
       → push → PR → CI → merge → sync main → apply → doctor → git status clean
```

Do not commit until the user gives explicit green light to commit and push.
Once that green light is given, run the complete loop without asking again at
each step: focused signed commits, push over SSH, PR, required checks, merge,
sync `main`, and a clean local repository working tree. Stop only for a concrete blocker (for
example SSH authentication: ask the user to run `git-ssh-auth` (default `8h`;
optional duration), then resume; or failing checks/protection rules).

The worked example below adds the **`atomic-chat` cask** so that a new machine
installs it automatically.

## New repository (ghq → clean worktree)

Starting a **brand-new** repository uses `ghq create` so the checkout lands
in the canonical ghq tree. The DSH skill **`new-git-repo`** covers the same
flow (`~/.dsh/skills/new-git-repo/SKILL.md`, source
`home/dot_dsh/skills/new-git-repo/SKILL.md`).

```sh
# 1. local ghq-managed repo (explicit GitHub owner)
ghq create ca971/myproj
cd "$(ghq root)/github.com/ca971/myproj"

# 2. signing key (TTL 8h)
git signing-doctor || git signing-load

# 3. scaffold README.md, .gitignore, optional LICENSE/.gitattributes/.editorconfig
git add -A
git commit -m "chore: initial commit"

# 4. create GitHub repo and push main
gh repo create ca971/myproj --private --source=. --remote=origin --push \
  --description "My project"

# 5. first feature on a branch
git switch -c feat/initial
# edit + add real tests, then run them (just test / make test / npm test)
git add <explicit paths>
git commit -m "feat: initial feature"

# 6. push and open PR
git push -u origin feat/initial
gh pr create --base main --head feat/initial --title "feat: initial feature" --body "…"
gh pr checks <number> --watch --interval 30

# 7. merge and sync local main
gh pr merge <number> --merge --delete-branch
git switch main
git pull --ff-only
git branch -d feat/initial        # only if gh left it locally

# 8. final clean-worktree check
git status --short --branch       # ## main...origin/main
git branch -vv                    # main tracks origin/main
git worktree list                 # only the main worktree
gh repo view ca971/myproj --json name,visibility,defaultBranchRef
ghq list --full-path -e ca971/myproj
```

`--private` is the default; use `--public` only if intended. `ghq create
myproj` without the owner would use the OS user (`github.com/ca/myproj`).
`mkproj` has been removed; do not create projects outside the ghq root.
The pre-push hook may ask for confirmation on `main`
(`GITHOOKS_ALLOW_PROTECTED_PUSH=1` when non-interactive), and `gh repo create
--source=.` requires a local commit and cannot be combined with
`--gitignore`/`--license`/`--add-readme`. See the skill for hardening,
gotchas and the verification checklist.

## 0. Prerequisites

```sh
cd ~/dev/src/github.com/ca971/dotfiles
git switch main && git pull --ff-only
ssh-add -l || git signing-load     # daily signing key (ed25519, TTL 8h)
```

`git signing-load` reads the passphrase from the login Keychain
(`dotfiles.git-signing`) and loads the key into the agent: commits are then
signed without any prompt. If the agent has expired you will see it with
`ssh-add -l` (empty) — reload it. The env vault is only needed when a change
touches a vault value: `dot-secrets status` / `dot-secrets unlock` (YubiKey
PIV PIN + touch), then `exec zsh` to load the new variables.

## 1. Create a branch

```sh
git switch -c feat/cask-atomic-chat
```

## 2. Edit the **source of truth**

The source for Homebrew formulae and casks is
**`manifests/sources/Brewfile`** — not `manifests/Brewfile`, which is
*generated* for the active host profile (`workstation` here).

Add the line in alphabetical order (the generator preserves source order; it
does not sort):

```diff
 cask "anythingllm" # @profiles: workstation
 cask "arc" # @profiles: workstation
+cask "atomic-chat" # @profiles: workstation
 cask "brave-browser" # @profiles: workstation
```

Rules:

- the `# @profiles:` tag is **mandatory** — `workstation` is this Mac's active
  profile; use `minimal server workstation` for every profile. Unknown profiles
  are rejected by the generator;
- check the exact cask token first: `brew info --cask atomic-chat`;
- duplicate entries in the selected profile are rejected.

## 3. Regenerate

```sh
just generate
git diff --stat          # 2 files: manifests/sources/Brewfile + manifests/Brewfile
```

`just generate` rewrites the tracked generated views (`manifests/Brewfile` now
contains `cask "atomic-chat"`). Never edit a generated file by hand:
`just doctor` runs `scripts/generate.py --check` and reports the drift.

## 4. Check

```sh
just check
```

Runs ShellCheck/shfmt, `docs-check`, the full Bats suite (360 tests), `nvim-check`,
`terminal-check`, `herdr-check` and the smoke tests. `just doctor` additionally
checks generated files, locks, permissions, `brew bundle check`, chezmoi verify
and the signing health.

## 5. Commit (signed)

```sh
git add manifests/sources/Brewfile manifests/Brewfile
git commit -m "feat(packages): add atomic-chat cask"
```

The commit is signed automatically by the daily ed25519 key loaded in the agent
(see step 0; if the agent expired: `git signing-load`). The pre-commit hook
runs gitleaks, shellcheck, shfmt and friends.

## 6. Push

```sh
git push -u origin feat/cask-atomic-chat
```

`origin` is SSH (`git@github.com:ca971/dotfiles.git`) → the FIDO2 `sk-` key →
**PIN FIDO2 + touch**. If an automated session cannot authenticate, ask the
user to run `git-ssh-auth` in an interactive terminal (default `8h`; optional
duration such as `git-ssh-auth 12h`), enter the FIDO2 PIN and touch the
YubiKey, then retry the push. Do not silently fall back to HTTPS/`gh`; use
that only with explicit user approval.

## 7. Open the pull request

```sh
gh pr create --base main --head feat/cask-atomic-chat \
  --title "feat(packages): add atomic-chat cask" \
  --body "Adds the atomic-chat cask to the workstation profile."
```

## 8. Watch CI

```sh
gh pr checks <number> --watch --interval 30
```

The required checks on every PR are `check`, `check (arm64)`,
`check (macOS)`, `check (Windows)` and `clean-room (Windows)` — the jobs that
run on every PR. The path-filtered checks (BSD, Linux clean-room, WSL,
Neovim) only run when relevant paths change and are not required.

Known flakes: `curl: (22) ... 503` from raw.githubusercontent.com and macOS
runner capacity (`was not acquired by Runner`) → re-run the failed jobs:
`gh run rerun <run-id> --failed` (the `macOS capacity retry` workflow re-runs
capacity failures automatically, up to 6 attempts).

## 9. Merge

```sh
gh pr merge <number> --merge --delete-branch
```

`main` is protected by the active **`main protection` ruleset** (id 30867466,
target `refs/heads/main`): deletion and force-pushes are blocked, a pull
request is required (0 approving reviews) and the 5 required checks above must
be green (`strict=false`). Direct pushes to `main` are rejected. The owner
account (`ca971`, id 15018684) is in the bypass list with
`bypass_mode = "pull_request"` ("For pull requests only"): the emergency
escape hatch is to merge the PR from the GitHub UI with "Merge without waiting
for requirements to be met", not to push directly. Rulesets and classic branch
protection layer, so the classic protection was removed when the ruleset was
created (do not re-add it). Check the ruleset with:

```sh
gh api repos/ca971/dotfiles/rulesets/30867466 \
  --jq '.rules[].type, .bypass_actors[]'
```

## 10. Sync `main`

```sh
git switch main
git fetch --force https://github.com/ca971/dotfiles.git main:refs/remotes/origin/main
git merge --ff-only origin/main
```

## 11. Apply — `run_onchange` installs the cask

```sh
just apply
```

`chezmoi apply` asks for the YubiKey PIV PIN (age decryption). Because the
Brewfile hash changed, **`home/run_onchange_install-packages.sh.tmpl` is
re-run**: it calls `scripts/install-system-packages.sh` →
`brew bundle --file manifests/Brewfile` → the new cask is installed
(idempotent if you already installed it by hand).

Verify, then confirm the clean state:

```sh
brew list --cask atomic-chat
just doctor          # brew bundle check, generate --check, chezmoi verify…
git status           # → nothing to commit, working tree clean
```

`bootstrap.sh` sets `DOTFILES_BOOTSTRAP=1` (it runs the installers itself), so
on a fresh machine the cask comes from the explicit package phase — the
`run_onchange` script is skipped there. On a normal `just apply` it is the
script that installs new packages.

## Where a change belongs

| Want to change | Edit | Then |
| --- | --- | --- |
| A Homebrew formula/cask, MAS app, VS Code ext., apt/dnf/pacman/BSD package, Flatpak app | `manifests/sources/` | `just generate`, `just check` |
| An alias, env var, PATH entry, plugin, profile | `definitions/*.toml` | `just generate` |
| A file deployed to `$HOME` | `home/` | `just plan`, `just apply` |
| A zsh function | `functions/` | `just check`, then a new shell |
| A tool integration | `tools/` | `just check`, then `reload` |
| A git hook | `home/dot_config/git/hooks/` | `just apply`, `git hooks --check` |
| Git config module | `home/dot_config/git/config.d/` | `just apply` |
| An age-encrypted secret | `chezmoi add --encrypt` | see `docs/SECRETS.md` |
| A vault value | `dot-secrets edit` | commit `home/dot_config/private_secrets/private_vault.age` |
| Docs / tests | `docs/`, `tests/` | `just check` |

## Short version (copy-paste)

```sh
cd ~/dev/src/github.com/ca971/dotfiles && git switch main && git pull --ff-only
git switch -c feat/cask-atomic-chat
# edit manifests/sources/Brewfile
just generate && just check
git add -A && git commit -m "feat(packages): add atomic-chat cask"
git push -u origin feat/cask-atomic-chat
gh pr create --fill && gh pr checks --watch
gh pr merge --merge --delete-branch
git switch main && git pull --ff-only
just apply && just doctor && git status
```

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `ssh-add -l` is empty / commit wants the signing key | `git signing-load` (TTL 8h) |
| `dot-secrets: locked` and `btc-*` functions missing | `dot-secrets unlock`, then `exec zsh` |
| `just apply` asks for a PIN | YubiKey PIV PIN + touch (age identity) |
| `just doctor` reports generated drift | `just generate` |
| `git push` asks for a PIN | FIDO2 PIN + touch (sk SSH key) |
| CI `503` / macOS capacity | `gh run rerun <run-id> --failed` |
| `git status` not clean after merge | you are not on `main` or `origin/main` is stale → step 10 |

## Non-interactive verification

`DOTFILES_SKIP_ENCRYPTED=1 just doctor` verifies non-encrypted targets
only when the age identity or YubiKey PIN is unavailable (automation, CI).
