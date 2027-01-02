<!--
@file        AGENTS.md
@description Operating rules and contribution conventions for maintainers
              and agents working in this repository.
@author      ca971
@license     MIT
@since       2026-12-17
@see         README.md, MEMORY.md, docs/ARCHITECTURE.md, docs/CHEATSHEET.md
-->

# AGENTS.md — operating rules

This repository is the v3 rebuild of my dotfiles: a portable, chezmoi-managed
workstation configuration with typed shell definitions, isolated tests and
clean-room validation. The archived v1 and v2 trees live at
`~/dotfiles-v1-archive` and `~/.dotfiles-v2-archive`; they are read-only
references and must never be modified.

The user writes French and expects direct, honest technical assessment. Explain
what changed and what was tested; do not conceal uncertainty or overstate
validation. Repository documentation and code identifiers are in English.

## Priorities

1. System and user instructions.
2. Behaviour actually enforced by `justfile`, tests, CI and hooks.
3. This file and `MEMORY.md`.
4. Narrative documentation in `README.md` and `docs/`.

If code and documentation disagree, fix the code or the documentation — do not
pretend the disagreement does not exist. Record durable decisions and open
work in `MEMORY.md`.

## Start here

- Read this file, then [`MEMORY.md`](MEMORY.md) and
  [`docs/CHEATSHEET.md`](docs/CHEATSHEET.md).
- `MEMORY.md` is the curated cross-AI handoff at the repository root. The old
  `docs/AI-MEMORY.md` path is kept as a compatibility symlink; update the root
  file when project state, architecture or policy changes.
- Canonical checkout: `~/dev/src/github.com/ca971/dotfiles` (ghq root
  `~/dev/src`, worktrees under `~/dev/worktrees`). `~/dotfiles` is a temporary
  compatibility symlink for sessions started before the move; prefer the
  canonical path or `$DOTFILES_DIR`.
- For details read [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md),
  [`docs/SSOT.md`](docs/SSOT.md), [`docs/AUDIT.md`](docs/AUDIT.md) and
  [`docs/CONFIG-INVENTORY.md`](docs/CONFIG-INVENTORY.md).
- Check live state before trusting a snapshot:

```sh
cd ~/dev/src/github.com/ca971/dotfiles
git status --short --branch
git log -5 --oneline
just doctor
just check
```

- Before a handoff, run `just backup-ai`. The archive contains raw DeepSeek
  Harness sessions and is sensitive; keep it encrypted and never commit it.
  See [`docs/AI-BACKUP.md`](docs/AI-BACKUP.md).
- The gitignored `local/` overrides are covered by `just backup-local`; after
  editing them, re-run it and `just restore-local-drill`. See
  [`docs/LOCAL-BACKUP.md`](docs/LOCAL-BACKUP.md).

## Commands

`justfile` is the only task interface. Do not add a Makefile or a second task
runner.

```sh
just plan        # read-only chezmoi diff against the repository
just apply       # apply managed files to the live home
just generate    # regenerate tracked SSOT outputs
just check       # ShellCheck + shfmt + full Bats suite + nvim-check
just test        # Bats suite only
just lint        # ShellCheck + shfmt only
just nvim-check  # Neovim core tests + StyLua + luacheck when installed
just terminal-check # Ghostty/WezTerm validation + StyLua + luacheck
just herdr-check # Validate the tracked Herdr configuration
just smoke       # interactive zsh PTY smoke + headless Neovim smoke
just security    # Trivy working tree + gitleaks history
just lock-check  # repository and deployed global mise lockfiles
just doctor      # syntax, permissions, drift, locks, applied state
just startup     # shell startup budget measurements
just cheatsheet  # deployed quick reference
just backup-ai   # encrypted AI handoff backup
just backup-local # encrypted backup of the local/ overrides
just backup-local-schedule --status # inspect the daily local backup timer
just backup-drill        # run AI + local restore drills with recovery identity
just backup-health       # report backup freshness and last drill
just recover --dry-run   # preview guided local + AI restore from pCloud
just recovery-drill      # restore local + AI into a temporary home
just security-rotation-check # verify age/YubiKey/recovery identities and recipients
just backup-local-prune --keep 10 --dry-run # preview backup retention
just restore-local-drill # verify the newest local backup against live local/
```

Other recipes include `just audit-local`, `just install-nix`,
`just install-pcloud`, `just install-flatpak-apps`, `just install-hermes` and
`just security-history`; see `justfile`.

- `just apply` changes the live user environment. Only use it when the user
  asks or when following the normal deployment workflow after `just plan`.
- Testing must never run the real package installers (`brew`, `apt`, `dnf`,
  `pacman`, `uv`); use the fake-command test pattern or the documented
  `DOTFILES_SKIP_*` gates (`DOTFILES_SKIP_PACKAGES=1`, `DOTFILES_SKIP_NIX=1`,
  `DOTFILES_SKIP_HERMES=1`, `DOTFILES_SKIP_PCLOUD=1`,
  `DOTFILES_SKIP_FLATPAK=1`).
- Prefer the checked helpers: `git hooks`, `git signing-doctor`,
  `git signing-load`, `pathshow`, `dotfiles-cheatsheet` and the `dot` CLI.

## Architecture and ownership

- `home/` is the chezmoi source root. Deploy with `just apply`; preview with
  `just plan`.
- Chezmoi file naming is semantic: `dot_` gives a leading dot, `private_` marks
  private files and `executable_` is required for a target executable bit.
- `home/dot_config/{git,tmux,tpm}/` contains public configuration;
  `home/private_dot_ssh/` stays private.
- `home/dot_config/git/config.d/` holds the six Git config modules;
  `~/.gitconfig` is a thin include root. The local identity lives in
  `~/.config/git/local.gitconfig`, deployed from an age-encrypted source.
- `home/dot_config/mise/` is the global workstation mise configuration.
  The repository's own toolchain is `.mise.toml` plus `mise.lock`.
- `home/dot_config/nvim/` is the canonical Neovim configuration, migrated from
  the archived `nvim-enterprise` repository. Its test suite is in
  `home/dot_config/nvim/tests/`; never restore a separate clone or installer.
  The active host profile is generated into
  `home/dot_config/nvim/lua/generated/host_profile.lua`; change the profile in
  `definitions/profiles.toml`, then run `just generate` and `just apply`.
- `home/dot_config/herdr/config.toml` is the canonical Herdr config; Herdr is a
  mise tool in the `ai` feature (workstation). `tools/herdr.zsh` owns the
  cached zsh completion and `home/dot_local/bin/executable_herdr-move-workspace`
  reorders workspaces through the socket API. Installed plugin registry and
  plugin configs are global runtime state under `~/.config/herdr/`; their
  keybindings are tracked in the config. Do not add agent integration outputs
  to this repo.
- `home/dot_config/gwq/config.toml` is the canonical gwq config; gwq is a
  mise tool in the `dev` feature via the aqua backend alias in
  `home/dot_config/mise/config.toml`. `tools/gwq.zsh` caches its zsh completion
  and shell integration. Git worktrees live outside the repo under
  `~/dev/worktrees`; `.gwq.toml` files are untrusted local inputs.
- `home/dot_config/ghostty/` and `home/dot_config/wezterm/` are the canonical
  terminal configurations. Their package entries remain workstation-only.
  Ghostty has the `conf.d/` modules, theme engine and sync script; WezTerm has
  `wezterm.lua` plus its `core/`, `bar/`, `events/`, `highlights/`, `lib/`,
  `themes/`. Machine-local WezTerm overrides live only in
  `local/wezterm/` (SSOT, gitignored); never track
  `home/dot_config/wezterm/local/` or `home/dot_config/ghostty/conf.d/99-local.conf`.
  Ghostty's palette is generated from `theme/active.lua` into
  `conf.d/20-colors.conf`; never add a `theme =` override while this generated
  palette exists. Terminal fonts are generated from
  `definitions/terminal-fonts.toml` (Ghostty `10-font.conf`, WezTerm
  `core/font_spec.lua`); font faces must match `ghostty +list-fonts`.
- `definitions/*.toml` is the single source of truth for aliases,
  environment, PATH candidates, init, plugins and profiles.
  `scripts/generate.py` writes the tracked generated zsh fragments, shared and
  generated PATH lists, mise profile, uv tool manifest and active package/app
  manifests. **Never hand-edit generated files**: change the definition, run
  `just generate`, then commit both the definition and its outputs.
- `compat/` contains frozen v1 compatibility assets consumed by secondary
  shells and the zsh theme. It is not produced by `scripts/generate.py`.
- `manifests/` holds profile-filtered package snapshots (Homebrew, Mac App
  Store, VS Code, Debian/Fedora/Arch packages and uv). Read
  `docs/PACKAGE-OWNERSHIP.md` before changing ownership.
- `local/` is gitignored and is the single source of truth (SSOT) for
  machine-local overrides (shell hooks, `ghostty/99-local.conf`,
  `wezterm/*.lua`); it is the highest priority environment source. Never version
  machine-local files; see `docs/LOCAL-OVERRIDES.md` and `dot local`.
- `shells/` and the generated Fish/Nushell/PowerShell files are part of the
  secondary-shell support. zsh remains the primary interactive shell; add or
  extend other shells only when they are actually used and tested.
- `functions/`, `tools/` and `themes/` contain reusable shell functions, tool
  integrations and Starship themes/configuration. Keep each concern in its
  owning directory instead of duplicating logic.
- `scripts/` holds installers, the generator and maintenance helpers;
  `tests/` holds Bats tests; `docs/` holds reference material.
- `.github/workflows/` holds CI and the three clean-room validations.
- Keep the one-responsibility-per-file style and prefer adding a small helper
  over growing an unrelated file. Generated outputs still belong to their
  owning generator.

## Security and privacy

- Never put secrets, tokens, private keys, logs or shell history in the
  repository in plaintext. Only narrow `encrypted_*.age` chezmoi sources may
  contain static secrets; the age identity stays outside Git. See
  [`docs/SECRETS.md`](docs/SECRETS.md).
- SSH private keys, signing material, gh/cloud sessions, Keychain items and
  machine-local overrides are deliberately not copied into the repo.
- The AI memory backup contains secrets. Keep it encrypted; never commit it.
- `local/` (recursively: directories 700, files 600/400) and local Git identity
  files must remain unreadable to group/others; `just audit-local` checks this
  and is part of `just doctor`. `just local-validate` also checks syntax.
- Never start, stop or reload the live tmux server from tests. Tests use
  isolated HOME/XDG directories and never touch the live environment, tmux
  server or archived v1/v2 trees.
- Never run `chezmoi apply` against the live `$HOME` while testing. Use a
  temporary HOME and XDG directories (the Bats helpers provide this).
- Never commit, push or rewrite history without the user's explicit green
  light. Once the user gives the green light to commit and push, execute the
  full delivery procedure below without asking again at each step, until the
  local repository working tree is clean. Never force-push `main`.

## Git hooks, SSH and signing

- Git hooks have one authoring source: `home/dot_config/git/hooks/`.
  Chezmoi deploys them to `~/.config/git/hooks/`, and global
  `core.hooksPath` makes every repository use that directory.
- Do not copy hooks into `.git/hooks`, do not set `init.templateDir`, and do
  not revive the old `ca971/git-templates` flow. Run `git hooks --check`;
  `git hooks --all` checks every file in HEAD.
- The hook engine is Bash 3.2-compatible because macOS `/bin/bash` is old;
  keep it that way. Pre-commit works on the staged snapshot; pre-push
  revalidates pushed snapshots and asks for confirmation on protected
  branches. Optional checks are documented in `docs/GIT-HOOKS.md`.
- On macOS the launchd `com.openssh.ssh-agent` is the only SSH agent. Do not
  reintroduce a shell-owned `ssh-agent` or the oh-my-zsh ssh-agent plugin.
  On Linux the zprofile fallback starts an agent with an 8h TTL.
- Load the signing key with `git signing-load` (default TTL 8h; `--reload` to
  reset) and verify with `git signing-doctor --agent`. Do not start or kill the
  launchd agent. Authentication keys are loaded on demand; see
  [`docs/SSH-AGENT.md`](docs/SSH-AGENT.md).
- Git commit/tag signing is SSH. GPG is verification-only (GitHub web-flow
  trust, no personal private key, no `enable-ssh-support`); see
  [`docs/GPG.md`](docs/GPG.md).
- Access GitHub over SSH when possible. Authentication uses the YubiKey FIDO2
  `sk-` keys directly (PIN FIDO2 + touch); never add those keys to the Apple
  ssh-agent. If an automated or non-interactive session cannot push over SSH,
  do not silently fall back to HTTPS/`gh`: ask the user to activate the SSH
  connection in their interactive terminal with `git-ssh-auth`
  (default 8h; an optional OpenSSH duration such as `git-ssh-auth 12h` is
  accepted; enter the FIDO2 PIN and touch the YubiKey; expect `Hi ca971!`),
  then retry the push. Give the user that exact command. Only use HTTPS with the expiring
  `gh` token when the user explicitly authorizes that fallback for that push.
  Do not change the stored remote URL or create a plaintext token file.
- Never commit private keys, tokens or raw logs. Public signing material and
  documentation are fine.

## Validation and CI

Run from the repository root:

```sh
just generate        # only when definitions/generated inputs changed
just check           # ShellCheck, shfmt, docs-check, 382 Bats tests, nvim-check, terminal-check, herdr-check, smoke
DOTFILES_SKIP_ENCRYPTED=1 just doctor  # non-interactive verify without the age/YubiKey PIN
just security        # Trivy + gitleaks
just lock-check      # mise.lock consistency
just doctor          # full applied-state verification (after apply if relevant)
just startup         # after a startup-affecting change
git hooks --check
git signing-doctor --if-configured --agent
```

- Tests use a temporary HOME and XDG directories, never the live environment.
  They must not invoke real package managers; skip gates are listed above.
- The Bats suite currently has **382 tests**. If you add one, update the counts
  in README/MEMORY where applicable.
- `just check` is deliberately broad; on this machine it can take several
  minutes. Do not report it as passed without running it.
- `just nvim-check` runs the embedded Neovim core tests, StyLua and luacheck.
  The full plugin integration test is
  `cd home/dot_config/nvim && bash tests/integration.sh`; it needs network and
  the tools it checks for. Nvim's own rulebook is archived with the source
  repository; keep the 800-line Lua file limit and the existing module facades.
- `just terminal-check` validates the WezTerm Lua tree and runs the native
  Ghostty/WezTerm config validators when present. The CI-safe test is the Bats
  deployment check; the native apps are optional locally.
- `just herdr-check` runs `herdr config check` with
  `HERDR_CONFIG_PATH` pointed at the tracked config. Herdr is installed by mise
  through the `ai` feature; `tools/herdr.zsh` caches its zsh completion. Agent
  lifecycle/session hooks are installed per agent with `herdr integration
  install <agent>` and live in the agent's own config (see `docs/HERDR.md`).
- CI and clean-room workflows:

| Workflow | Triggers | What it proves |
| --- | --- | --- |
| `CI` (`ci.yml`) | push, PR, manual | Ubuntu: `just check`, `just security`, `just lock-check` |
| `macOS` (`macos.yml`) | push, PR, weekly, manual | `just check`, `just lock-check` on macOS |
| `Linux clean-room` | PR (path-filtered), weekly, manual | fresh Debian, Fedora and Arch bootstrap + doctor/locks/startup |
| `macOS clean-room` | weekly, manual | isolated macOS `install.sh`, full or smoke plus doctor/locks/startup |

- `main` is protected by the active **"main protection" ruleset** (id
  30867466, target `refs/heads/main`): deletion and non-fast-forward
  (force-push) are blocked, a pull request is required (0 approving reviews),
  and the required statuses are `check`, `check (arm64)`, `check (macOS)`,
  `check (Windows)` and `clean-room (Windows)` — the jobs that run on every
  PR. `strict=false`: still keep the branch current with `main` before
  merging. The path-filtered checks (BSD, Linux clean-room, WSL, Neovim) are
  not required because they do not run on every PR.
- The owner account (`ca971`, GitHub user id 15018684) is in the ruleset
  bypass list with `bypass_mode = "pull_request"` ("For pull requests only"):
  direct pushes to `main` are rejected for everyone; the owner can bypass the
  required checks only by opening a pull request and merging it with the
  bypass ("Merge without waiting for requirements to be met"). Treat that as
  the emergency escape hatch, not the normal flow.
- Rulesets and classic branch protection rules layer: every applicable rule
  is enforced, so a ruleset bypass does not override a classic protection
  rule. The classic protection on `main` was removed when the ruleset was
  created; do not re-add it without adjusting the ruleset.
- The required macOS check uses the `macos-15` label; `macos-latest` jobs were
  repeatedly stuck in the runner queue. GitHub can still cancel a queued job
  after about 15 minutes; rerun the failed job before changing code.
- GitHub Actions are pinned to commit SHAs, clean-room images and tool
  downloads to digests/checksums, and Dependabot is grouped weekly. Keep this
  supply-chain discipline.
- The CI workflow also runs `just security` (Trivy working tree + gitleaks Git
  history) and `just lock-check`. Clean-room workflows carry extra environment
  gates; do not weaken them to make a test pass.

## Change protocol and PR flow

1. Make a small, focused change on a feature/fix/docs branch.
2. If `definitions/` changed, run `just generate`; generated files are tracked
   and must be committed with their definitions.
3. Run the relevant validation: usually `just check`, `just security`,
   `just lock-check`; use `just doctor` after `just apply` and `just startup`
   when startup performance is involved. Report exact results.
4. Update `README.md`/`docs/` and the root `MEMORY.md` when architecture or
   project state changes. Keep raw sessions out; they belong in the encrypted
   backup.
5. Keep the tree reviewable: stage explicit paths, avoid blind `git add -A`.
6. Never commit without the user's explicit green light. Once the green light
   to commit and push is given, run the complete delivery sequence without
   asking again at each step: split into focused signed Conventional Commits,
   push the branch over SSH, open the PR, wait for the required checks, merge
   through the normal PR flow, sync local `main`, and confirm the local
   repository working tree is clean. Stop only
   when blocked (for example SSH authentication: ask the user to run
   `git-ssh-auth` (default 8h; optional duration) in an interactive terminal
   with the FIDO2 PIN + touch, then resume; or failing checks/protection
   rules: report them). Do not silently switch to HTTPS.
7. Wait for the required checks (`check`, `check (arm64)`, `check (macOS)`,
   `check (Windows)`, `clean-room (Windows)`) to be green; the path-filtered
   checks (BSD, Linux clean-room, WSL, Neovim) run only when relevant paths
   change. `main` requires a pull request and blocks direct pushes and
   force-pushes; do not rewrite `main`. Merge PRs with the normal GitHub
   merge flow (`gh pr merge <n> --merge --delete-branch`), then sync local
   `main` without force-pushing it. The owner PR-only bypass is reserved for
   emergencies.
8. After merge, check the main CI and macOS runs. For a substantial session,
   run `just backup-ai`.

Typical delivery commands:

```sh
git switch -c docs/<topic>
git add <explicit paths>
git commit -m "docs: <subject>"
git push origin HEAD
gh pr checks <number> --watch --interval 30
gh pr merge <number> --merge --delete-branch
```

## Known pitfalls

- `just generate` must be re-run after definition changes; CI runs
  `scripts/generate.py --check` and will catch drift.
- Output from `just check` is long; keep the real return code. Do not treat a
  partial Bats run as the full suite.
- Do not replace the single hook source with `.git/hooks` or a template
  directory. Do not set a repository-local hook path that silently bypasses
  the global managed hooks.
- The global pre-commit hook's debug-marker detector has matched legitimate
  local helper names such as `dot`'s previous `die` helper when followed by a
  parenthesis (see commit `6768e2c`). Rename the helper rather than bypassing
  the hook. A similar guard applies to helper names matching the PHP dump
  pattern; prefer clear names such as `fail` or `append_*`.
- The SSH signing key has a TTL and is not auto-loaded. After a reboot/TTL
  expiry run `git signing-load`; check with `git signing-doctor --agent`.
  Tests must not assume an indefinitely loaded key.
- `macos-cleanroom.yml` is weekly/manual, not a required PR status; do not
  assume every PR ran it. `linux-cleanroom.yml` is path-filtered on PRs.
- A direct push to `main` is rejected by the `main protection` ruleset. If a
  change must land while a required check is unavailable, the owner can merge
  the pull request with the bypass from the GitHub UI (the bypass is
  pull-request-only); otherwise rerun the failed check. Do not disable the
  ruleset to work around it.
- The archived v1/v2 trees are read-only and outside this repo's change scope.
- If a conflict appears around `mise.lock`, verify with `just lock-check` and
  resolve from the defined toolchain rather than editing the lock blindly.
- Test failures caused by macOS agent/Keychain timing should be fixed by
  isolating the test; do not weaken live security settings.

## Definition of done

- The requested behaviour is implemented with a focused diff.
- Generated files were refreshed from their SSOT, not edited by hand.
- `just check`, `just security`, `just lock-check`, and `just doctor` are green
  when relevant; `just startup` is measured for startup changes.
- Docs, `README.md` counts and `MEMORY.md` reflect the new state.
- CI, macOS and Linux clean-room results are checked; required checks are green
  before merge and the post-merge main run is confirmed.
- No secret, private key, raw transcript or machine-local file is committed.
