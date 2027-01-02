<!--
@file        docs/CHEATSHEET.md
@description Practical quick reference for daily dotfiles workflows.
@author      ca971
@license     MIT
@since       2026-12-20
@see         README.md, docs/SSOT.md, docs/GIT-CONFIG.md, docs/GPG.md, docs/SECRETS.md
-->

# dotfiles cheat sheet

Repository: `~/dev/src/github.com/ca971/dotfiles` (`$DOTFILES_DIR`) · source root: `home/`

- Open anywhere: `dotfiles-cheatsheet`
- Search: `dotfiles-cheatsheet <pattern>`
- Plain output: `dotfiles-cheatsheet --plain`
- dot CLI reference and legacy audit: `dotfiles-cheatsheet --dot`
- List aliases and functions with descriptions: `dotfiles-aliases` (optional pattern; `--aliases`, `--functions`, `--shell zsh|fish`, `--json`)
- From the repo: `just cheatsheet`

`reload` reloads the current shell. Generated files are tracked: never edit
files marked as generated; change their SSOT and run `just generate`.

## Daily loop

| Command | Purpose |
| --- | --- |
| `cdz` | Jump to the dotfiles repository. |
| `just plan` | Review what chezmoi would change in `$HOME`. |
| `just apply` | Apply managed files from `home/` to `$HOME`. |
| `just doctor` | Check locks, permissions, generated files, applied state, Git hooks and signing/agent health. |
| `just check` | ShellCheck, shfmt, all Bats tests, `nvim-check`, `terminal-check`, `herdr-check` and `smoke`. |
| `just test` | Bats only. |
| `just lint` | ShellCheck and shfmt only. |
| `just nvim-check` | Neovim core tests, StyLua and luacheck (when installed). |
| `just terminal-check` | Ghostty/WezTerm validation, StyLua and optional luacheck. |
| `just herdr-check` | Validate the tracked Herdr configuration. |
| `just smoke` | Interactive zsh in a pseudo-terminal + headless Neovim startup smoke. |
| `just generate` | Regenerate files after editing `definitions/` or manifest sources. |
| `just security` | Trivy on the working tree plus gitleaks over all Git history. |
| `just security-history` | gitleaks over Git history only. |
| `just startup` | Measure zsh, Bash, Fish, Nushell and PowerShell startup against per-shell budgets. |
| `just lock-check` | Verify the repository and deployed global mise locks. |
| `just drift` | Report outdated Homebrew/mise tools and installed VS Code extension versions (read-only). |
| `just stale-report` | Read-only inventory of legacy dotfiles clones and stale state directories. |
| `just stale-clean [--yes]` | Dry-run (default) or remove the legacy paths from `docs/HYGIENE.md`. |

Typical edit loop:

```sh
just generate       # if definitions/ or manifests changed
just check
just plan
just apply
just doctor
```

The complete procedure — branch, signed commit, PR, CI, merge, sync, apply and
clean working tree — with the `atomic-chat` cask as a worked example is in
[`WORKFLOW.md`](WORKFLOW.md).

## Where a change belongs

| Want to change | Edit | Then |
| --- | --- | --- |
| An alias, its description or its gating | `definitions/aliases.toml` | `just generate` |
| An environment variable | `definitions/env.toml` | `just generate` |
| PATH candidates or their order | `definitions/path.toml` | `just generate` |
| Zsh init entries / plugins | `definitions/init.toml` / `definitions/plugins.toml` | `just generate` |
| Profile, feature or package source | `definitions/profiles.toml` / `manifests/sources/` | `just generate` |
| A file deployed to `$HOME` | `home/` | `just plan`, `just apply` |
| Git hooks | `home/dot_config/git/hooks/` | `just apply`, `git hooks --check` |
| Git config module | `home/dot_config/git/config.d/` | `just apply` |
| GPG config/keyring policy | `home/dot_local/share/private_gnupg/` + `docs/GPG.md` | `just apply`, verify |
| Age-encrypted secret | `home/.../encrypted_*.age` via `chezmoi add --encrypt` | see [SECRETS.md](SECRETS.md) |
| Zsh function library | `functions/` | `just check`, then `reload` |
| Tool integration | `tools/` | `just check`, then `reload` |
| tmux configuration | `home/dot_config/tmux/` | `just apply`, then reload tmux |
| Neovim configuration / host profiles | `home/dot_config/nvim/` / `definitions/profiles.toml` | `just nvim-check`, `just generate`, `just apply` |
| Ghostty / WezTerm configuration | `home/dot_config/ghostty/` / `home/dot_config/wezterm/` | `just terminal-check`, `just apply` |
| Herdr configuration | `home/dot_config/herdr/` | `just herdr-check`, `just apply` |
| gwq configuration | `home/dot_config/gwq/` | `just apply`, `gwq config list` |
| Docs and regression tests | `docs/` / `tests/` | `just check` |

Machine-local values belong in `local/local.env` (gitignored), not in generated
files. Private Git identity is `~/.config/git/local.gitconfig`; its template is
`docs/gitconfig.local.example`. Never edit `home/dot_config/zsh/generated/`.

## Bootstrap and profiles

```sh
curl -fsSL https://raw.githubusercontent.com/ca971/dotfiles/main/install.sh | bash
# or from a checkout:
sh bootstrap.sh
```

Replay parts without a full bootstrap:

```sh
just packages
just install-nix
just install-nix-trust
just install-pcloud
just install-flatpak-apps
just install-hermes
```

Profiles: `minimal` (core), `server` (core + diagnostics), `workstation`
(default, all features: `core dev devops data ai diagnostics personal`).

```sh
DOTFILES_PROFILE=server just generate
DOTFILES_PROFILE=minimal DOTFILES_FEATURES="dev ai" just generate
DOTFILES_SKIP_PACKAGES=1 sh bootstrap.sh
```

Profiles are persistent through `definitions/profiles.toml`; an environment
override applies to that one generation. Pass the same override to
`just check` when validating it.

## Shell, PATH and helpers

Primary shell is zsh; Bash, Fish and Nushell consume generated adapters (see
[SHELLS.md](SHELLS.md) for the support contract).
`reload` starts a fresh login shell. `pathshow` prints the PATH as a readable
table; `pathshow --check` fails on duplicates, missing, empty or relative
entries; `--raw` keeps the original colon-separated value.

```sh
pathshow
pathshow --check
zsh-update-check       # git fetch -n, plugins, mise outdated
zsh-update all         # config, SSOT, plugins, tools and system
zsh-update ssot        # regenerate only
zsh-update system      # system packages only
load-tool <tool>       # force a lazy integration
```

Useful shell helpers:

| Command | Purpose |
| --- | --- |
| `proj` | FZF project jump across `~/dev` projects. |
| `fcd`, `recent`, `upfind`, `cdroot`, `dstack`, `back` | Navigation helpers. |
| `extract <archive>`, `compress`, `archive_list`, `archive_info` | Archive helpers. |
| `psfind`, `pskill`, `procs`, `overview`, `env_summary` | Process/system inspection. |
| `cache_clean` | Show sizes and clean common caches. |
| `mkdir -pv`, `cp -iv`, `mv -iv`, `rm -iv` | Safe defaults from generated aliases. |
| `dotfiles-aliases [pattern]` | List aliases and zsh/fish functions with their descriptions; filter by name or description. |
| `dot theme <name>` | Switch the Starship theme for this shell and its children. |
| `dot status`, `dot doctor`, `dot check`, `dot plan`, `dot apply`, `dot generate`, `dot update` | v3 `dot` shortcuts; `dot update` fetches, fast-forwards, regenerates if needed, applies and verifies. |
| `dot <TAB>` | Complete the v3 `dot` commands and `theme`/`pathshow` actions (zsh; see [DOT.md](DOT.md)). |

### zoxide completion

`z <TAB>` now mixes local child directories with paths saved in the zoxide
database (frecency ranked, current directory excluded).

```sh
z <TAB>                 # local dirs + saved paths
z Proj<TAB>             # complete to /Users/ca/dev
z Proj<SPACE><TAB>      # native zoxide interactive picker for "Proj"
zz                      # interactive picker for the whole database
ztop [n]                # list the top ranked directories with scores
```

The merged completer reuses the native `local directory` group and adds at
most 25 saved paths by default (`ZOXIDE_COMPLETION_LIMIT` overrides this) so the
native zsh menu stays below its listing threshold. Zoxide's generated
completer still handles the other argument positions and the Space-Tab picker.

### Herdr

```sh
herdr                    # create/attach the persistent server
# prefix = Ctrl+Space or Ctrl+B, then ?
# prefix + d / q         # detach (agents keep running)
# prefix + g             # lazygit pane
# prefix + alt + g       # lazygit popup
# prefix + o             # open current directory
# prefix + u             # session navigator
# prefix + b             # toggle sidebar (starts collapsed)
# prefix + shift + h/j/k/l # resize pane
# Ctrl+Alt+H/J/K/L       # focus pane
# Ctrl+Shift+[ / ]       # previous/next workspace
# Ctrl+Alt+Shift+Up/Down # move workspace
herdr server reload-config

# plugin actions (marketplace is the web index herdr.dev/tui/plugins)
# prefix + alt + p       # Plugin Manager: m marketplace, / search, Enter install
# prefix + alt + r       # reviewr: toggle diff review
# prefix + f / shift+f   # file viewer: split / tab
# prefix + alt + k       # herdr-bar: fuzzy jump
# prefix + a             # annotate selection; prefix+m manages annotations
# prefix + d / q         # detach; `herdr server stop` stops server and panes
```

The config lives in `~/.config/herdr/config.toml`; see [HERDR.md](HERDR.md).

### gwq

```sh
gwq add -b feature/new-ui # create; auto-cd via shell integration
gwq add main             # existing branch
gwq cd                   # fuzzy-pick a worktree
gwq list -g              # all worktrees
gwq status --watch       # live dashboard
gwq exec feature/new-ui -- npm test
gwq remove -b feature/new-ui
```

Worktrees: `~/dev/worktrees/<host>/<owner>/<repo>=<branch>`. Global config:
`~/.config/gwq/config.toml`; per-repo `.gwq.toml` is untrusted and prompts via
gwq's trust gate. See [GWQ.md](GWQ.md).

## Git, GitHub and hooks

- Never commit without the user's explicit green light. Once the green light
  to commit and push is given, continue through signed commits, SSH push, PR,
  checks, merge, `main` sync and a clean local repository working tree without
  asking again at each step.
- `git cheatsheet` — full interactive Git alias reference.
- `git cheatsheet -s` — short reference; `git cheatsheet -f` — fzf search;
  `git cheatsheet <query>` — grep.
- `git hooks` — effective hooks directory/source; `git hooks --check` — health;
  `git hooks --all` — run the pre-commit checks over the entire `HEAD` snapshot;
  `git hooks --formatters` — formatter commands and lint-only extensions.
- Hooks are in `~/.config/git/hooks/`: commit-msg (Conventional Commits),
  pre-commit (staged snapshot), pre-push (revalidate pushed snapshots),
  post-merge (summary).
- Git config is modular under `~/.config/git/config.d/`. See
  [GIT-CONFIG.md](GIT-CONFIG.md) and [GIT-HOOKS.md](GIT-HOOKS.md).
- Destructive confirmation examples: `git hard`, `git nuke`; use
  `git wip <path>...` with explicit paths.
- `git pull` rebases; `push.default=simple`; `user.useConfigOnly=true`.

GitHub CLI aliases: `ghpr`, `ghprv`, `ghprl`, `ghi`, `ghil`, `ghrepo`, `ghclone`.
Use `gh auth status` to check the expiring token and its scopes.

## SSH, signatures and the agent

macOS uses only the launchd `com.openssh.ssh-agent`. Do not start a shell-owned
`ssh-agent -s` on macOS. The signing key is dedicated and loaded with a TTL:

```sh
git signing-load                  # load with 8h TTL
git signing-load --ttl 2h
git signing-load --reload         # reapply TTL
git signing-doctor --agent        # socket, identity count, key usable
git signing-doctor --github       # + GitHub signing key / auth separation
git signing-doctor --agent --github
git-ssh-auth                       # activate SSH push auth: default ControlPersist=8h
git-ssh-auth 30m                   # optional OpenSSH duration
git-ssh-auth 1h30m
```

If an agent cannot push over SSH, ask the user to run `git-ssh-auth` (PIN
FIDO2 + touch; default `8h`, optional duration such as `git-ssh-auth 12h`),
then retry `git push`; do not silently use HTTPS/`gh`. `ControlPersist` is an
idle timeout; an existing master keeps its original value until
`ssh -O exit github.com` recreates it.

After a reboot or TTL expiry, run `git signing-load` again. Authentication uses
the YubiKey sk keys directly (PIN FIDO2 + touch); they are never loaded in the
Apple ssh-agent (`AddKeysToAgent no`). `ssh-add -D` unloads all identities.
`launchctl getenv SSH_AUTH_SOCK` shows the launchd socket.

`~/.config/git/local.gitconfig` stores identity and the signing key path and is
deployed from an age-encrypted chezmoi source; `~/.ssh/allowed_signers` is the
public trust list. See [SSH-AGENT.md](SSH-AGENT.md),
[GIT-CONFIG.md](GIT-CONFIG.md) and [SECRETS.md](SECRETS.md).

### GPG verification

GnuPG verifies OpenPGP signatures only (notably GitHub web-flow merge
commits). Git commit/tag signing remains SSH.

- `git log --show-signature` must report `Good signature from "GitHub
  <noreply@github.com>" [ultimate]` for GitHub merges, alongside SSH
  `Good "git" signature` for local commits.
- If a merge says `Can't check signature: No public key`, reimport GitHub's
  web-flow bundle: see [GPG.md](GPG.md#restore-the-github-web-flow-trust).
- `gpg --list-secret-keys` is intentionally empty. The keyring has only public
  keys; `~/.gnupg` is a symlink to `~/.local/share/gnupg`.
- Keep GnuPG Homebrew only; do not re-enable `enable-ssh-support` in
  `gpg-agent.conf`.

### Encrypted dotfile secrets

- `private_` sets permissions only; real secrets use `encrypted_*.age` with
  age. `~/.config/age/dotfiles-yubikey.txt` is the identity and must stay outside
  Git (store it in Proton Pass).
- The config is `~/.config/chezmoi/chezmoi.toml` (managed).
- Without the age identity, bootstrap/`just plan`/`just doctor` skip encrypted
  targets; restore the identity then run `just apply`.
- `chezmoi --source . managed --include encrypted` lists the encrypted targets.
- `chezmoi --source . edit <target>` re-encrypts after editing;
  `chezmoi --source . add --encrypt <path>` adds a new one. See
  [SECRETS.md](SECRETS.md).

## tmux

Prefix: `C-Space` (`Ctrl-Space`). `prefix h` opens the full tmux cheat sheet;
`prefix r` reloads the config; `prefix j` opens the project sessionizer;
`prefix s` opens the session picker. `tks` saves resurrect state and stops
the server. See `home/dot_config/tmux/CHEATSHEET.md` for the complete list.

## AI, backups and maintenance

- `just backup-ai` — create and verify the encrypted AI memory backup,
  including the raw DeepSeek Harness session transcripts.
- `just backup-local` — encrypt, verify and upload the `local/` overrides to pCloud with a local stamp.
- `just backup-local-schedule` — install/inspect the daily 10:30 timer for the pCloud local backup.
- `just backup-drill` — run AI and local restore drills with the recovery identity.
- `just backup-drill-schedule` — install/inspect the weekly Sunday 12:00 restore-drill timer.
- `just backup-health [--json]` — check backup freshness and the last drill.
- `just recover [--dry-run] [--with-secrets] [--force] [--apply]` — guided restore of local overrides and AI config/state from pCloud.
- `just recovery-drill` — restore local + AI into a temporary home and verify total-loss recovery.
- `just security-rotation-check [--json]` — verify age/YubiKey/recovery identities, permissions and tracked recipients.
- `just release --tag vX.Y.Z [--dry-run]` — validate and publish a signed tag/release from clean `main`.
- `just restore-local-drill` — download/decrypt the newest pCloud `local/` run and verify it against live `local/`.
- `just restore-local [--dry-run] [--force]` — restore the local overrides.
- `just install-hermes` — retry the `ai`-gated Hermes Agent install.
- `python3 ~/dev/src/github.com/ca971/dotfiles/bin/ollama-sync.py --dry-run` — inspect the Ollama sync.
- `just audit-local` — check permissions of `local/` and private Git identity.
- `just security` / `just security-history` — secret and history scans.
- Global mise tasks: `mise run lint-all`, `mise run format-all`,
  `mise run audit-security` (use `--fix` / `--strict` where supported).

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Generated files reported stale | `just generate`, then `just check`. |
| `just doctor` reports applied drift | `just plan`, then `just apply`. |
| Git hooks path wrong or copied | `git hooks --check`; never recreate `.git/hooks` copies. |
| `git commit` says signing key missing | `git signing-load`, then `git signing-doctor --agent`. |
| `git log --show-signature` says `Can't check signature: No public key` | Reimport GitHub web-flow (see [GPG.md](GPG.md#restore-the-github-web-flow-trust)). |
| Bootstrap/plan/doctor says the age identity is missing | Restore `~/.config/age/dotfiles-yubikey.txt` (600) from Proton Pass, then `just apply`. |
| Proton Pass CLI says `CLI access is not included in your current plan` | The CLI needs a Pass Plus plan; use the Proton Pass app for the age identity. |
| SSH asks for a PIN/touch on push | Expected: the YubiKey sk key (PIN FIDO2 + touch). |
| PATH warnings | `pathshow --check`; edit `definitions/path.toml`, then `just generate`. |
| Shell startup budget | `just startup`. |
| Local file permissions | `just audit-local`. |
| Lost SSH agent socket | Open a new login shell; `zprofile` recovers `launchctl getenv SSH_AUTH_SOCK`. |

## Documentation map

- [README.md](../README.md) — overview, bootstrap, profiles and daily commands.
- [GIT-HOOKS.md](GIT-HOOKS.md) — hook architecture and pre-push revalidation.
- [GIT-CONFIG.md](GIT-CONFIG.md) — modular Git config, signing and aliases.
- [SSH-AGENT.md](SSH-AGENT.md) — launchd agent, TTL loading and cleanup.
- [SHELLS.md](SHELLS.md) — secondary-shell support contract, sources and scorecard.
- [DOT.md](DOT.md) — legacy `dot` CLI audit, scorecard and complete command reference.
- [GPG.md](GPG.md) — GnuPG verification, GitHub web-flow trust and recovery.
- [SECRETS.md](SECRETS.md) — age-encrypted secrets, identity boundary and new-machine recovery.
- [SSOT.md](SSOT.md) — definitions, generated outputs and precedence.
- [NVIM.md](NVIM.md) — embedded Neovim configuration, shared host profiles and validation.
- [TERMINALS.md](TERMINALS.md) — Ghostty and WezTerm configuration ownership and validation.
- [GHOSTTY-AUDIT.md](GHOSTTY-AUDIT.md) — Ghostty 1.4.0 audit scorecard and fixes.
- [WEZTERM-AUDIT.md](WEZTERM-AUDIT.md) — WezTerm audit scorecard and fixes.
- [TMUX-AUDIT.md](TMUX-AUDIT.md) — Tmux 3.8 audit scorecard and fixes.
- [BAT-AUDIT.md](BAT-AUDIT.md) — bat 0.27 audit scorecard and themes.
- [BTOP-AUDIT.md](BTOP-AUDIT.md) — btop 1.4.8 audit scorecard and themes.
- [HERDR.md](HERDR.md) — Herdr installation, config, shell completion and agent hooks.
- [GWQ.md](GWQ.md) — gwq worktree configuration, shell integration and workflows.
- [ARCHITECTURE.md](ARCHITECTURE.md) — boundaries and design decisions.
- [AUDIT.md](AUDIT.md) — security/validation history and open findings.
- [PACKAGE-OWNERSHIP.md](PACKAGE-OWNERSHIP.md) — package ownership.
- [AI-BACKUP.md](AI-BACKUP.md) — encrypted AI memory backup.
- [LOCAL-BACKUP.md](LOCAL-BACKUP.md) — encrypted local overrides backup and restore drill.
- [AI-REVIEW.md](AI-REVIEW.md) — privacy review inventory for the AI configuration (H6).
- [HYGIENE.md](HYGIENE.md) — legacy dotfiles state inventory and cleanup (M5).
- [MEMORY.md](../MEMORY.md) — curated handoff memory for future AI collaborators.
- `home/dot_config/tmux/CHEATSHEET.md` — complete tmux reference.
