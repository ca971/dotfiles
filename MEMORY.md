<!--
@file        MEMORY.md
@description Curated project memory and operating context for future AI collaborators.
@author      ca971
@license     MIT
@since       2026-12-20
@see         AGENTS.md, docs/AI-BACKUP.md, docs/CHEATSHEET.md
-->

# Project memory for AI collaborators

This is the handoff memory for any AI that continues work on this dotfiles
repository. It records what was built, why decisions were made, how to verify
the current state, and where the raw conversation history is kept. Its
canonical location is the repository root (`MEMORY.md`); `docs/AI-MEMORY.md`
is kept as a compatibility symlink.

It is **curated memory**, not the raw transcript. The complete DeepSeek Harness
session history stays in `~/.dsh/sessions/` and is included in the encrypted
backup produced by `just backup-ai` (see [AI-BACKUP.md](docs/AI-BACKUP.md)).
Do not put raw transcripts, private keys, credentials or local identity files
in this repository.

## Read this first

1. [`AGENTS.md`](AGENTS.md) — boundaries and contribution rules.
2. [`CHEATSHEET.md`](docs/CHEATSHEET.md) — daily commands, change locations and troubleshooting.
3. This file.
4. [`ARCHITECTURE.md`](docs/ARCHITECTURE.md), [`SSOT.md`](docs/SSOT.md),
   [`AUDIT.md`](docs/AUDIT.md) for details and open findings.

Then check the live state instead of trusting a snapshot:

```sh
cd ~/dev/src/github.com/ca971/dotfiles
git status --short --branch
git log -5 --oneline
just doctor
just check
```

## Snapshot at the end of 2026-12-21

- Repository: `ca971/dotfiles`, branch `main`, current head `8ed8446`
  (PR #32). PR #12 added this memory file and DSH backup coverage, and PR #13
  rebuilt GPG verification. PR #14 added the age-encrypted secret model. The
  working tree was clean after each merge; PR #15 refreshed the cheat sheet
  with the GPG and age troubleshooting routes, and PR #16 started the
  secondary-shell rebuild (contract, tests, hooks, deduplication). PR #17
  added native Fish/Nu environments, portable alias generation and all-shell
  startup budgets. PR #18 integrated PowerShell 7 with a native profile,
  generated env/PATH and a lazy alias module. PR #19 completed the rebuild
  with generated Nushell aliases, readline polish and the final scorecard.
  PR #20 refactored the Starship prompt: one resolver for all five shells,
  explicit shell labels, right prompts, bounded timeouts, privacy defaults and
  render/invariant tests. PR #21 fixed the PowerShell case-collision that made
  `ls` use eza's recursive `--total-size`; PR #22 clarified the StyLua
  pre-commit re-stage hint. PR #23 added `git hooks --formatters` to list the
  hook formatter and lint-only commands from any Git work tree. PR #24 aligned
  the hook with the Neovim formatter map: Prettier for CSS/HTML/JSON/Vue/
  Handlebars, clang-format for C/C++, shfmt for sh/bash, fish_indent for Fish;
  Fish outputs are normalized at generation time. PR #25 added a Starship
  `custom.tmux` indicator (tmux icon, magnifier when the pane is zoomed) and
  replaced tmux's window-list zoom badge with the magnifier. PR #26 fixed the
  custom module token (`$custom`, not `$custom.tmux`) so tmux appears once and
  the Powerline separators stay continuous. PR #27 tuned the Powerline
  spacing: no trailing padding after tmux, a conditional space before the
  git-status badge and before the Lua icon. PR #28 audited the legacy local
  `~/bin/dot` CLI: 3/10, untracked/unexecutable, stale v1 paths, command
  injection via `zsh -ic`, unsafe unencrypted backups; recommended retirement
  and replacement by a tiny tracked v3 front end. At audit time, only the
  shell wrappers for `dot theme <name>`, interactive zsh `dot theme` and
  `dot cd` worked.
  Added `docs/DOT.md` and `dotfiles-cheatsheet --dot`. PR #29 added zsh
  completion `_dot` for the complete legacy surface (commands, aliases,
  nested actions and dynamic hosts/archives/refs/paths); it is explicitly
  compdef-registered after compinit to bypass the compdump cache. Zsh only.
  PR #30 replaced the legacy entry point with the tracked v3
  `home/dot_local/bin/executable_dot` (deployed at `~/.local/bin/dot`,
  version 3.1.0): status/info, doctor/check/plan/apply/generate delegation to
  just, theme list/preview, edit/path/cheatsheet, help/version. The completion
  was reshaped to that real surface. Topgrade's post-hook had hit a `chezmoi`
  prompt because `mise.lock` destination (18.29) was newer than tracked
  source (18.28); PR #31 accepted the destination: imported `mise.lock`,
  added the mycli 2.33.3 sidecar, removed 2.33.2 from source, re-applied and
  verified `just doctor` (13/13). PR #32 raised the flaky signing-load test
  TTL from 1s to 5s (sleep 6s) to stop macOS expiry races. The final
  documentation pass moved this memory to root `MEMORY.md` (with the old
  `docs/AI-MEMORY.md` path kept as a symlink), expanded `AGENTS.md` into the
  full operating rulebook, and updated the documentation links (PR #33).
- The v3 rebuild started with `00dc096` on 2026-12-17; all changes referenced
  below were merged through pull requests.
- Validation baseline: **186 Bats tests**, `just check`, `just doctor`
  (13 checks including signing/agent), and green CI, macOS and Linux clean-room
  Arch/Debian/Fedora runs. See [CHEATSHEET.md](docs/CHEATSHEET.md) for commands.
- Git hooks and SSH/signing state:
  - single source `home/dot_config/git/hooks/` via global `core.hooksPath`;
  - SSH signing with dedicated key `~/.ssh/id_signing_ed25519`
    (fingerprint `SHA256:MhkVe82or9pO8SexmmLl8hhdGJ5EKyuSB5Bla70cGwY`);
  - SSH agent policy: only launchd `com.openssh.ssh-agent` on macOS,
    signing key loaded with `git signing-load` (8h TTL), GitHub auth key
    loaded on demand with `ssh-add -t 8h ~/.ssh/id_github_ed25519`;
  - at handoff only the signing key was loaded; authentication key was not.
- GPG is verification-only: no GPG secret key, Homebrew GnuPG 2.5.24, one home
  (`~/.local/share/gnupg`, with `~/.gnupg` symlinked to it), and GitHub's
  web-flow key trusted ultimately. All 14 merges present at the audit verify
  `G`. See [GPG.md](docs/GPG.md).
- Static dotfile secrets use chezmoi `encrypted_*.age` files with a dedicated
  post-quantum age identity at `~/.config/age/dotfiles-yubikey.txt` (outside Git;
  must be copied to Proton Pass). The managed `chezmoi.toml` carries only the
  public recipient. Bootstrap/plan/doctor skip encrypted targets when the
  identity is absent. See [SECRETS.md](docs/SECRETS.md).
- GitHub CLI token is expiring/refreshable, with scopes
  `gist read:org repo workflow`; `admin:ssh_signing_key` and
  `admin:public_key` were removed. `admin:public_key` is only needed for
  `gh ssh-key` operations (`gh auth refresh -h github.com -s admin:public_key`).
- `main` requires the `check` and `check (macOS)` statuses and enforces them
  for administrators. Always use branch + PR; direct pushes are rejected.

## Working agreement

- The user writes French and expects direct, honest technical assessment.
  Do not conceal uncertainty or overstate validation.
- For a substantial design question: inspect the live files, reproduce claims
  where practical, give a critical recommendation, then wait for the agreed
  direction before changing the repository. Smaller fixes with a clear mandate
  can proceed directly.
- Never commit without the user's explicit green light. Once the green light
  to commit and push is given, execute the complete delivery procedure without
  asking again at each step: small focused signed conventional commits on a
  branch, tests, docs, push over SSH, PR, required CI/macOS/Linux clean-room
  checks, merge, `main` sync, and a clean local repository working tree. Stop
  only for a concrete blocker (SSH authentication, failing checks or
  protection rules).
- Do not push directly to `main`; use the normal PR flow.
- Prefer `just` recipes, `git hooks`, `git signing-doctor`, and the other
  checked helpers over ad-hoc commands. Never revive a second hook source,
  a second SSH agent manager, or hand-edit generated files.
- Tests must use isolated HOME/XDG directories and must not touch the live
  environment, tmux server, or archived v1/v2 trees.
- Verify, don’t assume: prefer measured results and reproducible checks to
  “should work”.

## Architecture invariants

- `home/` is the chezmoi source root. Deploy with `just apply`; preview with
  `just plan`. `home/dot_config/git/config.d/` holds the six Git config modules;
  `~/.gitconfig` is a thin include root; the local identity in
  `~/.config/git/local.gitconfig` is deployed from an age-encrypted source.
  See [SECRETS.md](docs/SECRETS.md).
- `definitions/*.toml` is the shell/environment/profile SSOT. `just generate`
  writes tracked generated files; read [SSOT.md](docs/SSOT.md) before editing them.
- Git hooks are one canonical Bash 3.2-compatible implementation in
  `home/dot_config/git/hooks/`, activated globally through `core.hooksPath`.
  There are no active `.git/hooks` copies and `init.templateDir` is unset.
  `git hooks --check` is the health check; `git hooks --all` checks `HEAD`.
- Git config adds safety rails: `user.useConfigOnly=true`,
  `push.default=simple`, `pull.rebase=true` without conflicting `pull.ff=only`,
  signed commits/tags, opt-in pre-push signature policy
  (`[pre-push] verify_signatures`, default `false`), and confirmed destructive
  aliases via `git-confirm`.
- SSH signing is dedicated and verified by `git signing-doctor`; the previous
  shared key is trusted only for history through
  `valid-before` in `allowed_signers`, not for new signatures.
- SSH agent ownership is platform-native: launchd on macOS, one validated
  state-file fallback with TTL on Linux. Do not start `ssh-agent -s` on macOS.
  See [SSH-AGENT.md](docs/SSH-AGENT.md).
- GPG is for external OpenPGP verification only; it has no personal private
  key and must not enable `enable-ssh-support`. GitHub web-flow trust, the
  web-flow import procedure, config and recovery are in [GPG.md](docs/GPG.md).
  Git commit/tag signing stays SSH.
- `private_` only sets modes. Age encryption protects the two small encrypted
  targets (`git/local.gitconfig`, `secrets/ai-keys.sh`) and the identity stays
  outside Git. SSH private keys, gh/cloud sessions, Keychain items and the
  `local/` overrides were deliberately not copied. See [SECRETS.md](docs/SECRETS.md).
- `gh` is authenticated with an expiring token; Git transport is SSH. SSH
  pushes use the YubiKey FIDO2 `sk-` keys directly (PIN FIDO2 + touch), never
  `ssh-add`. If an agent cannot authenticate a push over SSH, it must ask the
  user to run `git-ssh-auth` in an interactive terminal (default `8h`; optional
  OpenSSH duration such as `git-ssh-auth 12h`), touch the YubiKey, then retry.
  Do not silently fall back to HTTPS/`gh`; use that only with explicit user
  approval for the push.
- The repo is public. Public signing material and docs are fine; never commit
  private keys, plaintext tokens/secrets or raw logs. A narrow static secret
  set is allowed only as `encrypted_*.age` chezmoi sources; see
  [SECRETS.md](docs/SECRETS.md).

## Snapshot at 2026-12-22

- PR #34 makes the Neovim configuration canonical in this repository under
  `home/dot_config/nvim/`, delivered by chezmoi. The former
  `nvim-enterprise` repository is no longer an installation source and remains
  the source archive for review until it is archived.
- The active Neovim host profile follows the dotfiles profile: `scripts/generate.py`
  now writes `home/dot_config/nvim/lua/generated/host_profile.lua` (workstation
  by default); the former `default`, `jane` and `bly` namespaces were replaced
  by `workstation`, `server` and `minimal`.
- `neovim` and `stylua` are part of the repository dev toolchain, and
  `just nvim-check` runs the 16 Neovim core tests, StyLua and luacheck when
  installed. It is included in `just check`; the full Nvim integration test
  remains available in `home/dot_config/nvim/tests/integration.sh`.
- `just check` now has 273 Bats tests plus the embedded Nvim/terminal checks. README,
  SSOT, cheat sheet, AGENTS and `docs/NVIM.md` document the shared profile
  contract.

- PR #35 makes the Ghostty and WezTerm configurations canonical in
  `home/dot_config/ghostty/` and `home/dot_config/wezterm/`; their old
  standalone repositories (`ca971/ghostty-config` and
  `ca971/wezterm-enterprise`) are superseded. Ghostty's theme engine/sync
  script and tracked `conf.d/99-local.conf` are included; WezTerm's active
  non-secret `local/` overrides are tracked, while `local/secrets.lua` stays
  ignored. Both applications remain workstation-only package entries and have
  no per-profile variants.
- `just terminal-check` validates WezTerm Lua formatting/syntax plus the native
  Ghostty/WezTerm configuration validators. It is part of `just check`; the Bats
  config deployment test covers the chezmoi ownership and Ghostty includes.
- `tools/zoxide.zsh` now extends Zoxide's generated completion: `z <TAB>`
  merges local directories with frecency-ranked saved paths, while
  `z <SPACE><TAB>` keeps the native interactive Zoxide picker. The completion
  is re-registered after compinit resets; Bats count is now 205.
- Herdr is managed as a mise tool in the `ai` feature with a tracked
  `home/dot_config/herdr/config.toml`, a cached zsh completion in
  `tools/herdr.zsh`, and `just herdr-check`. The config uses Tokyo Night,
  `ctrl+space`/`ctrl+b` prefixes, prefix-free `ctrl+alt` bindings, a lazygit
  pane/popup, priority agent sorting, system notifications and agent restore.
  It was then enriched from craftzdog/dotfiles: window title, compact collapsed
  sidebar, Claude summary rows, bottom tab bar, tmux-style tab/workspace and
  split keys, native resize keys, open-directory command and a pane-history
  opt-in. `home/dot_local/bin/executable_herdr-move-workspace` reorders
  workspaces via the socket API; direct move keys are `ctrl+alt+shift+up/down`
  because Ghostty owns `ctrl+shift+up/down`.
- Six popular Herdr plugins are installed globally: `ray.plugin-manager`,
  `persiyanov.reviewr`, `annotate` (full), `herdr-file-viewer`,
  `herdr.auto-title` (stable) and `herdr-bar`. The plugin manager opens with
  `prefix+alt+p` for in-Herdr marketplace browsing/install; `prompt_new_tab_name`
  is false for Auto Title. Plugin action bindings live in the tracked config;
  plugin installations/state are outside the repo. Quit is `prefix+d` or
  `prefix+q` (detach); `herdr server stop` stops the server and panes.
- Ghostty was audited on 2026-12-22 against 1.4.0 (documented 9.5/10, from
  6.5 before). Fixed the stale Catppuccin palette vs active TokyoNight conflict
  by regenerating `conf.d/20-colors.conf` and removing `theme =` from
  `99-local.conf`; fixed nonexistent JetBrains font names and removed dead
  `Symbols Nerd Font Mono` maps; replaced deprecated/unknown options
  (`scrollback-limit-bytes`, `background-blur`, removed `bold-is-bright`).
  Added balanced/extended padding, WezTerm-like opacity/blur/size, quick-terminal
  tuning, notifications, SSH shell-integration features and command-palette
  binding. New Bats audit guard; total is now 192 tests. See
  `docs/GHOSTTY-AUDIT.md`.
- Bootstrap fast path added on 2026-12-23: `bootstrap.sh --fast` sets
  DOTFILES_PREREQUISITES_DONE=1 and DOTFILES_SKIP_PACKAGES=1 (skips
  prerequisites and all package phases; still runs mise install --locked and
  chezmoi apply). `--full` is the default. A Bats test checks the flag and
  ordering; total is now 205 tests.
- Supply-chain drift pass on 2026-12-23: workflow runner images pinned
  (ubuntu-24.04, macos-15); new `just drift` (scripts/drift-report.sh) prints
  outdated Homebrew/mise tools and installed VS Code extension versions.
  Homebrew/MAS/VS Code remain platform-managed (no lockfile possible).
- WinGet Configuration DSC (2026-12-25): generate.py renders
  manifests/winget-config.dsc.yaml from the winget manifest (WinGetPackage
  resources); docs/PLATFORMS.md mentions `winget configure`. Test count 225.
- Renovate config (2026-12-25): renovate.json (optional alternative to
  Dependabot, weekly, dependency dashboard). Provenance verification already
  on via github_attestations/node.verify. Brewfile.lock.json is not produced
  by Homebrew Bundle here (versions.snapshot.txt covers it).
- Mise lock bump workflow (2026-12-24): .github/workflows/mise-lock-bump.yml,
  weekly `mise lock --bump` -> PR chore/mise-lock-bump (contents/pull-requests
  write, persist-credentials true with a zizmor ignore). Test count 223.
- Per-host profiles (2026-12-24): definitions/hosts.toml maps short hostname
  to profile; generate.py precedence --profile > DOTFILES_PROFILE >
  hosts.toml > [meta] active; DOTFILES_HOSTNAME overrides hostname lookup.
- Leftovers (2026-12-24): `just sbom` (syft CycloneDX, gitignored file),
  docs/SHELLS.md plugin-manager maintenance note (zinit fallback antidote),
  test count 221.
- Per-module shell profiling (2026-12-24): scripts/profile-shell.sh uses a
  temp ZDOTDIR wrapper that loads zprof before .zshenv; `just profile-shell`
  prints the top functions (compinit ~12ms, _dotfiles_cached_init ~12ms,
  zinit ~15ms).
- Resilience docs (2026-12-24): docs/RESILIENCE.md — 3-2-1 backup policy,
  restore drills and key rotation (YubiKey/SSH, age, GPG). Test count 220.
- CI security lint (2026-12-24): actionlint 1.7.12 + zizmor 1.33.1 added to
  .mise.toml/mise.lock; `just lint-actions` wired into `just security`.
  Fixed zizmor findings: persist-credentials:false on all checkouts, template
  injection via CLEANROOM_MODE/WSL_BRANCH/JOB_STATUS env vars, SC2016 printf
  backticks, and a justified zizmor: ignore[dangerous-triggers] on workflow_run.
- starship powerline options (2026-12-28): DOTFILES_STARSHIP_PALETTE (5
  palettes: catppuccin_mocha default, macchiato, frappe, latte, tokyonight)
  and DOTFILES_STARSHIP_SEPARATOR (slant default, powerline, round) via
  themes/starship-render.sh; selector --print-config returns the variant;
  all shells use it.
- aliases/functions listing (2026-12-28): descriptions for all 297 aliases in
  definitions/aliases.toml; new dotfiles-aliases CLI (aliases + 115 zsh + 151
  fish functions, filter, --json), completion, tests/aliases.bats.
- taplo -> tombi (2026-12-30): nvim-lspconfig deprecated the taplo server
  (removed in 3.0.0) -> nvim lua/langs/toml.lua now uses lspconfig server
  `tombi` (cmd `tombi lsp`), mason `tombi`, conform `tombi`, keymaps tombi
  lint/format (taplo sort keymap removed), conversion yq/python3. Managed
  home/dot_config/tombi/config.toml + repo tombi.toml: string-quote-style
  preserve, schema.format.rules array-values-order/table-keys-order disabled
  -> all repo TOMLs pass `tombi format --check`. Repo tooling switched too:
  pre-commit hook, format-all task, git-hooks help, 20-tools.toml (tombi =
  latest, taplo removed), 30-task-templates tools, definitions/profiles.toml
  core tool, global mise.lock (-taplo +tombi, biome/hadolint kept). NOTE:
  `tombi format --diff` WRITES the file (it is not read-only). tombi 1.12.10.
  Follow-up: the warning persisted because (1) languages.enabled in nvim
  settings.lua did not include "toml" (langs/toml.lua never loaded) and
  (2) mason-lspconfig automatic_enable=true (specs in plugins/code/lsp/mason.lua
  and lspconfig.lua) auto-enabled every Mason-installed server (taplo still
  installed). Fix: toml enabled, automatic_enable=false in both specs,
  taplo={enabled=false} in langs/toml.lua and the lspconfig loop skips
  enabled=false entries; nvim headless now attaches only tombi.
- hermes update (2026-12-30): topgrade "03 - Hermes update" =
  "hermes update --yes && hermes plugins update --yes". hermes update failed
  with git ls-remote timeout: origin was SSH and the YubiKey ED25519-SK key
  needs a passphrase (Permission denied), HTTPS origin resolves v1.1.2; the
  repo is big (11.7MB ref advert, 351 tags) so network can exceed the
  hardcoded 60s timeout in hermes_cli/source_releases.py. Fixed remote
  (https://github.com/NousResearch/hermes-agent.git), updated v1.0.8 ->
  v1.1.2, plugins up to date. install-hermes-agent.sh pin v1.1.2 / commit
  d8778557d325 / installer sha256 3ed57075... and ensure_https_origin.
- test-home cache + workflow docs (2026-12-30): Bats setup_dotfiles now
  caches the chezmoi-applied HOME per repo state (HEAD + git status + diff
  hash) under ${TMPDIR}/dotfiles-test-home-cache-<uid> and copies it per test
  (cp -R 0.16s vs chezmoi apply 12s) -> macOS job should drop from ~16 min.
  docs/WORKFLOW.md + README.md document the main protection ruleset (id
  30867466, required checks, PR-only owner bypass); README Hermes pin fixed to
  v1.1.2. YubiKey_2 fallback: yktag/ykcommit honour GIT_YUBIKEY_KEY
  (default id_yubikey_1) -> GIT_YUBIKEY_KEY=id_yubikey_2 git ykcommit; both
  yubikey .pub are in allowed_signers + GitHub signing keys; ssh config
  github.com lists id_yubikey_1 then id_yubikey_2 (Host github-fallback
  forces key 2); age identity: put dotfiles-2 line first. macOS capacity retry
  limit 4 -> 6.
- nano power-user (2026-12-30): GNU nano 9.4 via brew (macOS /usr/bin/nano
  is UW Pico 5.09); home/dot_config/nano/nanorc.tmpl (chezmoi template,
  include dir per OS), Catppuccin Mocha named colours, custom toml/justfile
  syntaxes; nano rejects 6-digit hex, bright* prefix, *.toml/*.just regexes
  ("Mistakes"); docs/NANO-AUDIT.md 9.5; tests/nano.bats.
- parallel bats + palette persistence (2026-12-30): rush 0.11.1 added to repo
  .mise.toml + mise.lock; just test uses `bats --jobs ${BATS_JOBS:-4}
  --parallel-binary-name rush` when rush present (npm `parallel` from bun is
  not GNU parallel: bats fails `Unknown option --`); helpers cache got a
  mkdir lock + atomic publish for parallel workers; 313 tests in ~3 min.
  WSL stalls with parallel bats (rush hit its 90 min timeout and GNU
  parallel stalled too), so just test runs serially inside WSL (/proc/version
  contains microsoft); elsewhere it prefers GNU parallel when present and
  falls back to rush.
  nvim_statusline palette redone as monochrome blue/grey ramp from #79A3F7,
  #3A4362, #16161D, #A8B2D6 (green=#90AAE6, peach=#BCC6E2, red=#E899A6,
  mauve=#79A3F7). Persistence: selector reads/writes
  ${XDG_CONFIG_HOME:-~/.config}/dotfiles/starship-theme.conf
  (theme/palette/separator), dot theme wrappers (zsh/fish/bash/nu) write it,
  env still overrides; new bats test. feat/alpine-cleanroom branch deleted.
- terminal fonts + local SSOT (2026-12-30): definitions/terminal-fonts.toml
  generates Ghostty conf.d/10-font.conf and WezTerm core/font_spec.lua:
  JetBrainsMono Nerd Font Mono primary (Regular), CaskaydiaCove Nerd Font and
  Iosevka Nerd Font fallbacks, weights extralight/extralight_italic/light/
  light_italic/regular/bold/italic/bold_italic; WezTerm Half→Light/Light Italic.
  ~/dev/src/github.com/ca971/dotfiles/local is the only machine-local override SSOT: removed tracked
  home/dot_config/wezterm/local/*.lua and ghostty conf.d/99-local.conf; WezTerm
  Path.get_local_dir()=$DOTFILES_DIR/local/wezterm (fallback ~/dev/src/github.com/ca971/dotfiles) and
  loads settings/colors/themes/keybindings; Ghostty includes optional
  ?~/dev/src/github.com/ca971/dotfiles/local/ghostty/99-local.conf. Added dot local CLI
  (status/list/path/init/validate/edit/backup/restore), init/validate scripts,
  recursive permission audit, bootstrap/apply init, docs/LOCAL-OVERRIDES.md +
  audit 9.6/10, tests/local-overrides.bats, nested backup test. Legacy deployed
  wezterm/local and ghostty conf.d/99-local.conf are migrated by a run_onchange
  script (SSOT wins, stale duplicates removed).
- nerd parity + font + JSON manifests (2026-12-30): read_only_style in nerd is
  bg:green fg:base bold (fixes /nix/store padlock and closing cap); dot theme
  nerd [palette] [separator] and dot theme palette/separator work in zsh,
  bash, fish, nu; theme_from_env strips variant suffix; removed stale
  STARSHIP_THEME export from local/local.zsh. Fonts: JetBrainsMono,
  CaskaydiaCove and Iosevka Nerd Font 3.5.1 installed; Ghostty and WezTerm
  default to JetBrainsMono Nerd Font Mono; 0xProto Nerd Font 3.5.1 removed
  from Brewfile and uninstalled. scoop.json one inline app per line
  (Name/Source, no Info); winget.json schema 1.0, one inline { "Id": ... } per
  line, WinGetVersion 1.0.0, 2-space indent (Prettier-clean). 33 Starship
  tests.
- starship nerd redesign + WSL Windows logo (2026-12-30): nerd theme is now a
  three-line Nerd Blocks power-user prompt (42 module tokens, 12 shared
  palettes, 3 separator sets, audit docs/STARSHIP-NERD-AUDIT.md 9.6/10).
  Fixed shell icons (old md-alpha_*_box U+F0C30 etc. looked like missing
  glyphs; now md-console/md-bash/md-fish/dev-terminal/md-powershell, v3.0.0
  safe) and removed `$package` (printed v0.0.0 from repo pyproject.toml).
  nvim_statusline shell block is peach #fab387 (was #BCC6E2, barely
  different from #A8B2D6); tool groups stay #BCC6E2. Selector/renderer now
  render nerd variants too and a `-wsl` variant: `[os]` disabled,
  `[custom.os]` prints Windows glyph U+F17A; powerline WSL variant moves
  `$custom` to the OS position. Validator enforces palettes equality, shell
  icon allowlist, nerd required tokens and no $package. 28 Starship tests.
- starship os logo + shell peach (2026-12-30): Starship `$os` already resolves
  the logo at runtime via os_info (verified macOS Apple U+F179, Debian
  U+F306); completed `[os.symbols]` in powerline+nerd (46 entries: OpenBSD
  F328, NetBSD F024, DragonFly, HardenedBSD, MidnightBSD, illumos,
  AlmaLinux, AOSC, CachyOS, Elementary, Kali, KDENeon, Nobara, openSUSE,
  Redox, Solus, SUSE, Zorin, AIX) so no platform falls back to emoji;
  validator + Bats platform-logo test. nvim_statusline shell block bg is now
  peach #BCC6E2 (palette lavender key drives [shell] and the $os separator);
  docs/STARSHIP.md updated.
- github branch protection (2026-12-30): main had no protection (banner "Your
  main branch isn't protected"); 3 remote branches (main, dependabot PR #110,
  closed feat/alpine-cleanroom). Set classic protection first, then migrated to
  a ruleset "main protection" (id 30867466, refs/heads/main, active):
  deletion + non_fast_forward blocked, pull_request required (0 approvals),
  required_status_checks = check, check (arm64), check (macOS), check (Windows),
  clean-room (Windows) (strict=false; path-filtered checks not required).
  Bypass: User ca971 (id 15018684) bypass_mode=pull_request ("For pull requests
  only") -> no direct push, but the PR can be merged with bypass. Classic
  protection deleted (rulesets and classic layer; a ruleset bypass would not
  override classic). Remote: only main; merged Dependabot PR #110 (netbsd-vm
  b16db33); deleted feat/alpine-cleanroom (PR #82 closed) and 67 merged local
  branches; local keeps main + unmerged feat/alpine-cleanroom.
- cf via bun (2026-12-29): wrangler warns "`cf` 1.0 is now Cloudflare's
  recommended default CLI"; `bun add -g cf` -> cf@1.4.0 (bins cf, cloudflare),
  manifests/bun/package.json+bun.lock now 8 tools (393+ pkgs), tests updated.
- bat power-user (2026-12-29): vendored 10 tmTheme in home/dot_config/bat/themes
  (Catppuccin 4, TokyoNight 3, Kanagawa 3; bat 0.27 names themes by file stem;
  TokyoNight files needed XML prolog + renamed); config: Catppuccin Mocha
  default + theme-dark/light pair (auto unreliable: falls back to Monokai when
  terminal query unanswered), style numbers,changes,header,header-filesize,grid
  (rule is a subset of grid -> warning), italic always, tabs 2, pager less -FRX,
  diff-context 4, 25 map-syntax. Removed BAT_STYLE from definitions/env.toml
  (config owns style; BAT_THEME stays Catppuccin Mocha). New
  home/run_onchange_after_bat-cache.sh.tmpl rebuilds cache (hashes in template).
  docs/BAT-AUDIT.md 9.6; tests/bat-btop.bats.
- btop power-user (2026-12-29): color_theme catppuccin_mocha + 16 vendored
  themes (catppuccin/btop 4, tokyonight extras 4, btop upstream 8: kanagawa x3,
  gruvbox_material_dark, everforest-dark-medium, nord, solarized_dark, dracula;
  stripped trailing ws); vim_keys, proc_tree, proc_per_core, update_ms 1000,
  clock_format %H:%M, save_config_on_exit false, nvml/rsmi PCIe off. pty test
  uses --themes-dir; docs/BTOP-AUDIT.md 9.5.
- starship nvim_statusline palette (2026-12-29): anchors from nvim statusline
  normal mode: blue #79A3F7, base #16161D, surface1 #3A4362, text/lavender
  #A8B2D6; accents from tokyonight family. 12 palettes now; allowlists in
  selector/render/validator/dot-wrapper/fish config/5 completions/tests/docs.
- starship palette model (2026-12-29): the theme config uses only palette
  keys + prev_bg; validator rejects hardcoded #hex / unknown colours outside
  [palettes.*] (all 3 themes); new bats test renders all 11 palettes and
  asserts identical visible prompt + palette colours (bg green/blue/peach,
  cap fg prev_bg). STARSHIP.md table fixed (paragraph was inside the table).
- uv.lock (2026-12-29): root pyproject.toml (dotfiles-uv-tools, requires-python
  >=3.12, 26 deps from uv-tools.txt with CLI flags stripped) -> uv.lock
  (150 packages); uv=0.14.0 added to repo .mise.toml + mise.lock;
  lock-check runs `mise exec -- uv lock --check`. thefuck --python 3.11 stays
  CLI-only in uv-tools.txt. tests in manifests.bats.
- bun global tools (2026-12-29): bun add -g oxlint eslint prisma typescript tsx
  wrangler vercel (bun 1.5.0, 393 pkgs) -> manifests/bun/package.json +
  bun.lock (lockfileVersion 2); scripts/install-bun-tools.sh copies both to
  $BUN_INSTALL/install/global then `bun add -g --frozen-lockfile <deps>` (bun
  install -g alone errors; bun install in the global dir does not link bins);
  just bun-tools + packages + bootstrap phase.
- colorslurp (2026-12-29): ColorSlurp 4.0.3 = Mac App Store id 1287239339
  (free, IdeaPunch), no brew cask; added to manifests/sources/Brewfile.mas +
  regenerated. `mas install` needs sudo (password unavailable) and the App
  Store CUA approval timed out -> user must run `mas install 1287239339`.
- starship prev_bg (2026-12-29): separators + cap fg:prev_bg -> match the
  preceding block dynamically (Starship "previous item" color); fixes cap
  peach after blue git / green directory, and the blue divider after green
  directory in /nix/store.
- starship block colours (2026-12-29): directory bg green, git bg blue (rest
  peach); separators: shell->dir bg:green fg:lavender, dir->git bg:blue
  fg:green, teal fg:teal, languages fg:blue, duration fg:subtext1 (bg peach);
  trailing space moved into each optional group; directory format "[ $path ]".
- starship separator colour (2026-12-29): fg:base looked black on peach ->
  green (git), teal, blue (languages), subtext1 (duration).
- dot-secrets auto-load (2026-12-29): zsh/fish/bash dot-secrets wrapper evals
  export after unlock/edit; DOTFILES_SECRETS_AUTOEXPORT=1 suppresses the hint.
  Starship: conditional separators ([ ](bg:peach fg:base)) before git/teal/
  languages/duration groups inside the peach block.
- pwsh tool-init stale (2026-12-29): stamp stores mise shim path (constant
  across upgrades); cached init embeds versioned path -> starship 1.28.0
  removed. Fix: compare shim mtime vs cache (like zsh -nt) in pwsh profile and
  fish config; tests in powershell.bats/shells.bats. Also mise had marked
  ~/dev/src/github.com/ca971/dotfiles untrusted (ignored-configs link) -> mise trust . restored.
- completions all shells (2026-12-29): carapace `complete -e dot` wiped our
  fish/bash completions -> fish config restores them after tool init; bash
  dot.bash completion (shells/bash/completions, sourced in .bashrc); nushell
  completions.nu wraps the carapace external completer; PowerShell
  Register-ArgumentCompleter in helpers-completion.ps1. Fish dot wrapper now
  does palette/separator too. Tests in completion.bats.
- starship powerline merged block (2026-12-29): conditional groups left mid
  caps / missing cap -> merged username+git+teal+languages+duration into the
  directory block (all bg:peach fg:base); format = blue os, lavender shell,
  peach block, styled trailing space before cap. 17 starship tests.
- starship conditional blocks (2026-12-28): powerline optional blocks wrapped
  in Starship conditional groups with separator+space+cap inside; fg peach
  (assume hidden); trailing spaces on shell, directory, block ends. Edge:
  two optional blocks shown -> later separator colour off, mid cap; no
  optional content -> no cap.
- starship spacing (2026-12-28): leading space added to every segment module
  format (shell, directory, git_branch, languages, os, username, hostname,
  docker, k8s, nix_shell, custom.tmux, status, battery, git_state).
  TODO/known: empty optional blocks (username local, git outside a repo,
  no language, no duration) still leave orphan separators.
- starship palettes distinct (2026-12-28): +6 from ghostty palettes
  (gruvbox_material nord rose_pine kanagawa everforest solarized_osaka);
  the 4 catppuccin flavours + tokyonight are visually close (only latte is
  light). 11 palettes total; allowlists updated everywhere.
- starship separator glyph fix (2026-12-28):  E0B1 /  E0B5 are the SOFT
  glyphs (same-background only) -> a gap between coloured segments. Hard
  dividers: powerline  E0B0, round  E0B4, slant  E0BC; caps / everywhere.
  Palette change verified in a real pty (STARSHIP_CONFIG -> tokyonight variant).
- dot theme fix (2026-12-28): zsh wrapper no longer sets STARSHIP_CONFIG
  directly (it bypassed the selector and dropped palette/separator); now calls
  the selector --print-config/--print-theme. New: dot theme powerline [palette]
  [separator], dot theme palette|separator [name]; completion + test.
- topgrade Mason (2026-12-28): "08 - Mason tools update" runs
  MasonToolsUpdateSync; fixed mason-tool-installer ensure_installed (was
  settings.mason.ensure_installed = nil -> infinite sync loop) by reusing
  mason.nvim's merged 56-tool list from _G.NvimConfig.state.mason_tools.
- orbstack (2026-12-28): brew reinstall cask 2.2.5; orbctl config set via
  scripts/orbstack-config.sh (cpu all, mem half, rosetta, no LAN exposure,
  mount hidden, start at login); $HOME/.orbstack/bin before mise shims in
  path.toml; docs/ORBSTACK-AUDIT.md 9.6; tests/orbstack.bats.
- tmux audit (2026-12-28): docs/TMUX-AUDIT.md scorecard 9.4; new Bats test
  "tmux full configuration loads in a private server" (6 tmux tests);
  per-surface scores add WezTerm 9.6, Ghostty 9.5, Tmux 9.4.
- nvim optional plugins (2026-12-28): undotree (<leader>uU), marks.nvim,
  octo.nvim (dev-gated, gh auth); lock 108; docs updated.
- nvim recommendations (2026-12-28): feature gates for dev (7 languages +
  dap/neotest), diagnostics (trouble, tiny-inline-diagnostic) and personal
  (dashboard, presenting); AI_KEYS 8 -> 12 (Groq, OpenRouter, OpenRouter Free,
  Ollama Cloud) with CodeCompanion groq/openrouter adapters and a :checkhealth
  AI & vault section; keymap-conflict + header tests; startup budget
  script/baseline and .github/workflows/nvim.yml (integration + budget,
  weekly schedule, macOS); snacks picker/terminal/notifier dedupe;
  lazyvim.json untracked; lock 105; tests 30.
- nvim 9.5 (2026-12-27): feature model (host_profile features gate ai, devops
  and data languages; DOTFILES_FEATURES additive), dot-secrets AI (cache fast
  path, async CLI fallback, codecompanion on by default with ai feature,
  avante/mcphub opt-in), startup 126 -> ~50 ms (loader early, persistent
  caches, colorscheme at UIEnter, which-key VeryLazy, lazy opts, vim.validate),
  lock 97 entries (codecompanion, dadbod x3, rainbow_csv); docs/NVIM.md
  scorecard 9.5.
- nu/pwsh last gaps (2026-12-27): nu-update/pwsh-update families, ssh-host
  completions, window title (pwsh prompt wrapper; nu osc2), key bindings
  (Alt+Z sudo, Ctrl+G editor), command-not-found hints, nu command_not_found
  hook; scores nu/pwsh 9.8; tests 273.
- nu/pwsh poweruser+tmux (2026-12-27): 21 more functions per shell (mkcd,
  tempd, timer, notify, trash, httpstatus, nato, rn, gwip/gunwip, gbda, ports,
  myip, clip-secure, tks, tssh, mssh, _remote_tmux_connect, tmuxp-*);
  powershell ports alias excluded from generation (cross-platform function);
  fish erases the Linux ports abbr; scores nu/pwsh 9.6; tests 271.
- nu/pwsh helper library (2026-12-27): 47 more functions per shell
  (docker 14, k8s 9, network 9, file-ops 9, system 8, git 9, archive 4,
  navigation 8) in helpers-*.nu / helpers-*.ps1, wired in config.nu and the
  pwsh profile; scores nu/pwsh 9.3; tests 269.
- nu/pwsh parity + BTC fish (2026-12-27): Nushell complex-aliases.nu (22) +
  helpers.nu (28); PowerShell complex-aliases.ps1 (22) + helpers.ps1 (28),
  dot-sourced by the profile; fish BTC toolkit shells/fish/bitcoin.fish
  (dynamic $BTC_PREFIX-*, 22 helpers, 18 commands) sourced by fish config;
  scores nu/pwsh 8.5, fish 9.9; tests 267.
- bash complex aliases (2026-12-27): the 22 complex aliases ported to bash
  functions (shells/bash/complex-aliases.bash, sourced by .bashrc); tests 264.
- fish helper parity Lot 6 (2026-12-27): zsh helper library fully ported to
  fish (150 fish functions: docker/k8s/network/file-ops/system/git/archive/
  navigation/helpers/update), fish completions (dot, dot-secrets, tssh, mssh,
  httpstatus, tmuxp-*, pathshow), key bindings (Alt+Z sudo, Ctrl+G edit) +
  optional vi mode; SHELLS.md fish score 9.8; tests 263.
- fish 9.5 Lot 5 (2026-12-27): long aliases (>60 chars: ll, la, lt…) become
  generated fish functions (no inline abbr expansion); 21 complex POSIX
  aliases ported as fish functions; local.env parsed natively (bash bridge
  removed); SHELLS.md fish score 9.5; tests 259.
- fish tmux helpers (2026-12-26): ported zsh tmux helpers to fish — tks,
  tssh, mssh, _remote_tmux_connect, tmuxp-init/save/edit (fish functions);
  docs updated (tmux CHEATSHEET/README say zsh+fish); tests 257.
- tmux shell/cwd fix (2026-12-26): fish exports SHELL=fish (tmux default-shell
  was login zsh); startup-restore-run.sh now switches the client back to a
  session for the launch directory after resurrect restore (reuse restored
  session at that cwd, else new session named after the directory); tests 255.
- fish power-user (2026-12-26): +5 fisher plugins (forgit, bass,
  fish-abbreviation-tips, projectdo; fish-bax skipped: replay.fish conflict);
  forgit conflicts renamed via conf.d/00-fish-plugin-config.fish (fga, fgd,
  fgco, fgcb, fgsw, fgwt); 18 autoload fish functions (extract, mkcd, timer,
  notify, tempd, trash, httpstatus, nato, rn, uuid, genpass, gwip, gunwip,
  gbda, ports, myip, fish_title, fish_command_not_found); docs/FISH.md;
  tests 253.
- fish fisher + Windows tools (2026-12-26): shells/fish/fisher-plugins.txt (z
  + 10 top plugins), scripts/install-fish-plugins.sh (bootstrap + run_onchange
  hash), fzf --fish removed (fzf.fish), fish tool-init stamp v2; Windows:
  install.ps1 adds Scoop + PSReadLine/z/PSFzf/Terminal-Icons modules, profile
  imports them, winget manifest junegunn.fzf; tests 249.
- ZDOTDIR .zshenv fix (2026-12-26): exec zsh inherited ZDOTDIR so zsh read
  $ZDOTDIR/.zshenv (missing) and skipped ~/.zshenv (no env/vault); added
  home/dot_config/zsh/dot_zshenv delegating to ~/.zshenv; tests 247.
- dot-secrets shell hint (2026-12-26): unlock/status now tell that a shell
  opened before the unlock has no vault variables — eval "$(dot-secrets
  export)" or a new shell; docs/SECRETS.md note; tests 246.
- skill-creator (2026-12-26): DSH-adapted skill-creator (SKILL.md +
  references/spec,best-practices,evaluation + scripts/validate_skill.py +
  assets template); new-git-repo restructured per it (lean SKILL.md, gotchas,
  checklist, references/scaffold.md, references/hardening.md, assets
  gitattributes/editorconfig); docs/SKILLS.md; tests 245.
- new-git-repo skill (2026-12-26): DSH skill home/dot_dsh/skills/new-git-repo/
  SKILL.md (~/.dsh/skills/new-git-repo/SKILL.md) — empty folder → git init -b
  main → signing-doctor → scaffold → signed conventional commit → gh repo
  create --source --remote origin --push → hardening → clean tree; linked from
  docs/WORKFLOW.md; tests 244.
- Completion/visibility fixes (2026-12-26): btc-* functions visible even when
  the vault is locked (default prefix btc); _dot-secrets gets audit; _git_<sub>
  autoload wrappers so `git hooks --formatters` completes (zsh _git looks up
  _git_hooks with underscores); compdef loop skips _git_*; completion audit
  test; tests 243.
- Private repo prep + vault audit (2026-12-26): secrets source renamed
  home/dot_config/private_secrets (target dir 700); dot-secrets audit
  (vault mode/age header/recipients/source==deployed/signed last commit/cache
  perms/history leak scan); install.sh + linux-cleanroom raw fetch send
  Bearer token (GH_TOKEN/GITHUB_TOKEN/gh auth token) for the private repo;
  run_onchange_install-packages.sh.tmpl (manifest sha256 hashes) reruns the
  package installers on apply; bootstrap sets DOTFILES_BOOTSTRAP=1; tests
  apply with --exclude encrypted,scripts; btc-halving estimated date; tests 242.
- BTC toolkit fixes (2026-12-26): curl alias→curlie broke every API call
  (use `command curl`); vault values BTC_LTV_SAFE/MAX + GLOBAL_M2_SUPPLY had
  inline comments (fixed vault + parse_vault handles quotes/inline comments);
  btc-diff field difficultyChange + remainingTime in ms; jq `.0` node-status
  fixed; halving dynamic; DXY computed from 6 pairs (TwelveData, cached);
  price 60s cache + mempool fallback; new: btc-price/dxy/height/block/mempool/
  address/tx/convert/help; node-* graceful when bitcoin-cli missing; tests 238.
- BTC toolkit + completions (2026-12-26): all _bitcoiner_* and dynamic
  $BTC_PREFIX-* functions moved from local/local.env to functions/bitcoin.zsh,
  gated by the vault (BTC_PREFIX guard + prefix validation); curl API key now
  on stdin (-K -); zsh completions for dot-secrets, dotfiles-cheatsheet,
  git-cheatsheet, git-confirm, git-hooks, git-signing-doctor,
  git-signing-load, herdr-move-workspace, pathshow, dkprune; compdef loop
  registers completions/_* automatically; docs/COMMANDS.md audit; tests 237.
- Env vault (2026-12-25): ~/.config/secrets/vault.age (age, YubiKey PIV
  recipients, source home/dot_config/private_secrets/private_vault.age) is the single
  source of truth for local env + API secrets; dot-secrets CLI (unlock 8h
  cache 0600, lock, status, export, run, get, list, edit, check); shell hooks
  zsh .zshenv / bash env.sh / fish / nushell / pwsh; local/secrets.zsh and
  ai-keys.sh removed, local.env exports migrated; tests 234.
- Cross-platform sshd hardening (2026-12-25): scripts/sshd-hardening.sh installs
  the drop-in when sshd_config.d is included (macOS, Linux, WSL) or appends a
  delimited block before the first Match (OpenBSD/NetBSD/FreeBSD); sshd -t,
  reload, --enable; just sshd-hardening; bootstrap calls it (DOTFILES_SKIP_SSHD).
  Test count 231.
- Two-tier signing (2026-12-25): daily software ed25519 key
  ~/.ssh/keys/id_signing_ed25519 (passphrase in Keychain dotfiles.git-signing,
  git signing-load TTL 8h), user.signingkey -> it, GitHub Signing Key added,
  allowed_signers line; YubiKey keys stay root for tags/releases/critical
  commits via git yktag / git ykcommit. Test count 230.
- Capacity retry race (2026-12-25): macos-capacity-retry polls the jobs API
  (up to 6 x 10s) before concluding "no capacity failures"; test count 229.
- SSH layout for new machines (2026-12-25): .keep placeholders for keys/,
  agent/, backups/ (sockets already had one); _ssh_auto_setup creates those
  dirs (0700); id_deploy_ed25519 deleted (menu, local.d, docs updated).
  Test count 228.
- SSH restructure + Colima rewrite (2026-12-25): keys moved to ~/.ssh/keys/
  (id_yubikey_1/2, id_deploy_ed25519); 00-defaults hardened (PQ KEX
  mlkem768x25519 first, AddKeysToAgent no, Compression no, ControlPath %C);
  docs/SSH.md + docs/sshd_config.d/99-dotfiles.conf; colima.yaml rewritten from
  scratch (vz, virtiofs, rosetta, sshConfig true); managed local.d fragments
  -> sk keys, gitignored local/ssh_config_* duplicates removed. Test count 227.
- YubiKey cleanup 2 (2026-12-25): deleted id_github_ed25519, id_fallback_ed25519,
  id_router_ed25519, id_ed25519; 90-fallback.conf -> sk keys; removed GitHub
  "ca971 Authenticating Key"; harmonized gitconfig.local -> canonical
  ~/.config/git/local.gitconfig (deleted local/gitconfig.local, fixed
  tools/git.zsh); local ssh_config examples -> sk keys; ~/.ssh/local.d synced.
- YubiKey cleanup (2026-12-25): GitHub SSH config -> id_yubikey_1/2 (sk);
  retired id_signing_ed25519 (GitHub signing key deleted, allowed_signers line,
  file) + deleted id_personal_ed25519, id_work_ed25519, id_rsa, id_ecdsa;
  backup-ai -> post-quantum recipients (dotfiles-yubikey.txt.recipients,
  tagpq), no SSH recipient. id_router_ed25519 and id_ed25519 kept (hosts not
  reachable to confirm sk support). Test count 226.
- YubiKey identity work (2026-12-24): docs/YUBIKEY.md runbook for two YubiKey
  5C NFC keys (FIDO2 SSH keys via ssh-keygen -t ed25519-sk -O resident
  -O verify-required, age via age-plugin-yubikey, GPG optional, rotation),
  scripts/yubikey-status.sh + just yubikey-status + doctor call + test.
  Enrollment itself is manual (PIN + touch). Also restored the missing
  just versions-age recipe.
- On 2026-12-24 the operator ran `just stale-clean --yes`: the five legacy
  clones (.dotfiles.bak 44M, .dotfiles.old, dotfiles.bak 29M, dotfiles.dev,
  dotfiles.old 16M) were removed. ~/.dotfiles-v2-archive was kept on purpose.
- Windows parity (2026-12-24): mise.lock has 13 windows-x64 entries; install.ps1
  fixes (mise URL /powershell, PATH refresh, windows-only tool subset from the
  lock, --exclude encrypted without age identity); home/Documents loader path
  (dot_documents became .documents); windows.yml clean-room job runs
  install.ps1 in a disposable profile. Scorecard 9.5/10. Also: dependabot for
  actions, CONTRIBUTING.md, docs/UPDATE-REVIEW.md, weekly update-review.yml
  (just drift), just outdated, WSL module test, ubuntu-24.04-arm CI job.
- Quality scorecard (docs/SCORECARD.md, 2026-12-23): weighted rubric 9.3/10
  with evidence and an honest gap list. BSD VMs now install the real manifest
  (xsel dropped on FreeBSD, NetBSD falls back to pkg_add); windows-ci-check.ps1
  gained a functional profile-loader test.
- Windows native first increment on 2026-12-23: install.ps1 (winget: Git, mise,
  chezmoi; applies dotfiles; installs manifests/winget-packages.txt),
  winget manifest source+generated, Windows-only Documents\PowerShell profile
  loader (sets HOME/XDG defaults then dot-sources the shared profile) excluded
  on other OSes by home/.chezmoiignore, tests/windows.bats (3 tests) and
  .github/workflows/windows.yml (windows-latest). docs/PLATFORMS.md updated.
- BSD support started on 2026-12-23: zsh detection for freebsd/openbsd/netbsd,
  platform modules, pkgsrc/pkgin/pkg/pkg_add manifests, installer branches
  (install.sh, install-prerequisites.sh, install-system-packages.sh), Nix
  skipped on BSD, tests/bsd.bats (5 tests) and .github/workflows/bsd.yml
  (vmactions VMs). docs/PLATFORMS.md is the platform matrix. Windows native
  is the next lot.
- Audit closure pass on 2026-12-23: `docs/AI-REVIEW.md` (H6 privacy review
  inventory, decision pending), `docs/HYGIENE.md` + `scripts/stale-state-report.sh`
  + `scripts/stale-clean.sh` (M5; dry-run by default, `--yes` removes only the
  legacy paths, never ~/.dotfiles-v2-archive), scheduled macOS workflow now
  runs a non-blocking `just drift` on the weekly run, and docs/AUDIT.md has a
  refreshed status table (all findings resolved/bounded/pending decision).
  Test count is now 205.
- Shell security hardening (audit M4) finished on 2026-12-23:
  `ZSH_SECURE_TMPDIR` via `mktemp -d` (random, 0700), `hbackup` via mktemp +
  chmod 600, and the SSH/GPG permission sweep limited to once per day via a
  stamp in `ZSH_STATE_DIR`. Two Bats tests added; total is now 205 tests.
  See docs/AUDIT.md.
- Integration smoke tests added on 2026-12-23: `scripts/smoke-interactive-zsh.py`
  starts `zsh -i` in a pseudo-terminal and requires exit 0, empty stderr and a
  marker (`--term dumb` covers the Starship fallback); `just smoke` also runs
  the previously unwired headless Neovim smoke (`home/dot_config/nvim/tests/smoke.sh`)
  and is part of `just check`. Two Bats tests in tests/shells.bats use a
  hermetic zinit stub in the temporary HOME so no plugin clone is attempted;
  total is now 205 tests. See docs/SHELLS.md. Clean-room follow-ups: Debian
  now installs libpcre3 (the zsh/pcre module fzf's init loads) and the
  clean-room verify steps run `just startup` before `just check` so the first
  interactive zsh clones zinit during the unmeasured warm-up.
- Encrypted backup + restore drill for the gitignored `local/` overrides added
  on 2026-12-23: `bin/backup-local-overrides.sh` (age to the chezmoi PQ
  identity, SHA-256 manifest, ciphertext `.sha256` sidecar, decrypt+diff
  verification before atomic publish) and `bin/restore-local-overrides.sh`
  (`--drill`, `--dry-run`, `--target`, `--force`, newest archive by default).
  `just backup-local`, `just restore-local`, `just restore-local-drill`.
  Destination iCloud/Backups/dotfiles/local-overrides with ~/Backups fallback.
  Docs: docs/LOCAL-BACKUP.md; SECRETS/README/CHEATSHEET updated. Two Bats
  tests with a disposable age identity; total is now 205 tests. A real backup
  was written and its drill verified 10 files.
- `dot update` (`up`) added on 2026-12-23 (dot 3.2.0): refuses a dirty tree,
  detached HEAD or missing upstream, fetches, only fast-forwards (never force),
  fails on divergence, runs `just generate` only when definitions/ or
  scripts/generate.py changed, then `just apply` and `just doctor`.
  `--dry-run` shows the incoming commits without changing anything. Two Bats
  tests build a bare remote + clone with a stub `just` (no real apply);
  total is now 205 tests. See docs/DOT.md.
- zsh startup was audited and optimized on 2026-12-23 (median ~272 -> ~140 ms).
  Fixed the compinit dump-age check (GNU stat broke `stat -f%m`; now zstat and a
  sidecar stamp), skipped Linuxbrew probes on macOS (autofs /home), removed
  several startup forks (dirname, chmod, mkdir, uuidgen, command -v, $(<file)
  redirections), cached the Starship continuation prompt, compiled generated
  caches with zcompile, used OSTYPE/CPUTYPE for platform detection and dropped
  the atuin uuid fork. `scripts/measure-shell-startup.py` now reports p50/p95,
  runs from a neutral cwd, enforces a 150 ms zsh budget and a 20% baseline
  regression guard (`scripts/shell-startup-baseline.json`), with load-aware
  advisory mode. `just startup-zsh` is the quick local check; the clean-room
  workflows run `just startup` with scaled budgets (the regular CI runners do
  not have the dotfiles applied to HOME, so it is not part of `just check`).
  New Bats test; total is now 205 tests. See docs/SHELLS.md.
- WezTerm was audited on 2026-12-22 against build 20261121-002403-ee6f3044
  (documented 9.6/10, from 6.9). Fixed silent font-weight loss from the
  `JetBrainsMono NFM` alias and non-bold `bold_weight`; routed the colour
  scheme through the `Colors` getters so `local/colors.lua` overrides apply;
  fixed TokyoNight normal black `#15161e`; removed the redundant background
  layer that double-applied opacity; raised scrollback to 100k lines; aligned
  the cursor to SteadyBlock; removed the stale old-repo WezTerm shell helpers
  that could overwrite the chezmoi tree; corrected tracked-file notices and 75
  malformed @module headers. New Bats audit guard; total is now 205 tests. See
  `docs/WEZTERM-AUDIT.md`.
- gwq 0.1.2 is installed via mise/aqua in the `dev` feature with
  `home/dot_config/gwq/config.toml`: worktrees under `~/dev/worktrees`,
  `{{.Host}}/{{.Owner}}/{{.Repository}}={{.Branch}}` naming, preview/icons on,
  `cd.launch_shell=false`, `cd.auto_cd_on_add=true`. `tools/gwq.zsh` caches the
  `gwq completion zsh` wrapper and invalidates it when the config changes.
  Test count is now 205 and tools count 68.

## Change chronology

The repository was rebuilt as v3 on 2026-12-17 in commit `00dc096`. The
following table records the AI-assisted PDCA/PR passes; the test count is the
README value at each merge.

| PR | Merge date | Change | Tests |
| --- | --- | --- | ---: |
| #1 | 2026-12-19 | Dependabot: bump `actions/upload-artifact` 4.6.2 → 7.0.2. | 128 |
| #2 | 2026-12-19 | Post-merge hook made Bash 3.2 compatible for macOS `/bin/bash`. | 128 |
| #3 | 2026-12-19 | Git hooks: one source via `core.hooksPath`, `git hooks` CLI, archived 30 legacy copies. | 131 |
| #4 | 2026-12-20 | Reliable hook reporting: skipped counters, strict mode, robust `.githooks.conf` parsing. | 134 |
| #5 | 2026-12-20 | Pre-push revalidates pushed snapshots via worktrees; configurable version/changelog/protected branches; `git hooks --all`. | 139 |
| #6 | 2026-12-20 | `gitleaks --staged`; per-checker timeout (default 300s); optional pre-push signature check; parallelization/lefthook deferred. | 142 |
| #7 | 2026-12-20 | Git config split into six includes; fixed `pull.ff` conflict; `push.default=simple`; `user.useConfigOnly`; safer aliases and delta links. | 145 |
| #8 | 2026-12-20 | `allowed_signers` restricted with `namespaces="git"`; `git signing-doctor` with `--github`/`--agent`; `--if-configured` for clean rooms. | 147 |
| #9 | 2026-12-20 | Dedicated SSH signing key; passphrase in Keychain service `dotfiles.git-signing`; old signing key removed from GitHub; historical `valid-before` trust retained. | 147 |
| #10 | 2026-12-20 | Single launchd SSH agent on macOS; removed parallel zprofile agent fallback and oh-my-zsh ssh-agent plugin; TTL loader `git signing-load`; cleanup of three orphan agents and ten loaded identities. | 149 |
| #11 | 2026-12-20 | Cross-project cheat sheet (`docs/CHEATSHEET.md`), `dotfiles-cheatsheet`, `just cheatsheet`. | 151 |
| #12 | 2026-12-20 | AI handoff memory (`docs/AI-MEMORY.md`) and encrypted DeepSeek Harness session backup coverage. | 153 |
| #13 | 2026-12-20 | GPG verification rebuilt: GitHub web-flow import/trust, one GPG home, migrated public keys, hardened configs, verification-only model. | 155 |
| #14 | 2026-12-20 | Age-encrypted secret model: PQ identity outside Git, managed `chezmoi.toml`, bootstrap/clean-room exclusion, 10 public configs incl. JSONC cmux template, SSH local.d fragments. | 158 |
| #15 | 2026-12-20 | Cheat sheet refresh: GPG web-flow and age-identity troubleshooting, encrypted-target listing, Proton Pass CLI plan note. | 158 |
| #16 | 2026-12-20 | Secondary shells Lot 1: support contract, remove duplicate Nushell tree, restore Bash/Nu fzf+Atuin hooks, pin Fish/Nu, syntax and isolated smoke tests. | 164 |
| #17 | 2026-12-20 | Secondary shells Lot 2: native Fish/Nu env from env.toml, generated portable Bash/Fish aliases, Fish/Nu tool-init caches, multi-shell startup budgets, compat alias removal. | 167 |
| #18 | 2026-12-20 | Secondary shells Lot 3: PowerShell 7 via mise, generated native env/PATH, PSReadLine, cached tool inits, lazy alias module, startup budget, tests/docs. | 170 |
| #19 | 2026-12-20 | Secondary shells Lot 4: generated Nushell aliases, readline inputrc, final startup benchmark and scorecard (Bash 8.0, Fish 8.5, Nushell 8.0, PowerShell 8.0). | 171 |
| #20 | 2026-12-21 | Starship refactor: shared theme resolver, `DOTFILES_STARSHIP_THEME` override, textual shell labels, right prompts/status, 800 ms timeout, privacy defaults, validator and render tests. | 176 |
| #21 | 2026-12-21 | PowerShell alias collision hotfix: drop case-only `lS`/`lX`, fix eza `--icons=auto`; `ls` no longer resolves to the recursive `--total-size` variant (263 functions). | 176 |
| #22 | 2026-12-21 | StyLua pre-commit hint: NUL-safe format/re-stage commands and the staged-snapshot explanation; docs and test added. | 177 |
| #23 | 2026-12-21 | `git hooks --formatters`: formatter command matrix and lint-only extensions, with docs and test. | 178 |
| #24 | 2026-12-21 | Neovim-guided formatter coverage: Prettier web/config formats, clang-format C/C++, shfmt sh/bash, fish_indent Fish; global mise tools, fish_indent-normalized Fish generation, updated `git hooks --formatters` and tests. | 179 |
| #25 | 2026-12-21 | Starship tmux indicator + zoom magnifier: `custom.tmux` script keyed on `window_zoomed_flag`, tmux window-list badge `⤢` → `󰍉`, docs/tests. | 181 |
| #26 | 2026-12-21 | Starship tmux token fix: use `$custom` instead of `$custom.tmux` to remove duplicated `.tmux` text and restore Powerline separators; test asserts no suffix. | 181 |
| #27 | 2026-12-21 | Powerline spacing polish: remove trailing space after tmux; conditional space before git status and Lua icon; render test for the screenshot repo shape. | 182 |
| #28 | 2026-12-21 | Legacy dot CLI audit (3/10): untracked/unexecutable, stale paths, command injection and unsafe backup findings; recommend retirement; add `docs/DOT.md`, `dotfiles-cheatsheet --dot`, 32-command coverage test. | 183 |
| #29 | 2026-12-21 | Zsh dot completion: all commands/aliases, nested actions, dynamic hosts/archives/refs/paths; compdef after compinit; zsh-only; tests/docs. | 184 |
| #30 | 2026-12-21 | v3 `dot` CLI replaces legacy `~/bin/dot`: status/doctor/check/plan/apply/generate/theme/edit/path/cheatsheet/help/version; completion rewritten to current surface; docs/tests. | 186 |
| #31 | 2026-12-21 | Resolve topgrade/mise.lock conflict by importing destination `mise.lock` and mycli 2.33.3 sidecar; remove 2.33.2 from source; reapply and doctor 13/13. | 186 |
| #32 | 2026-12-21 | Fix flaky macOS signing-load test: TTL 1s→5s, sleep 2s→6s; production logic unchanged. | 186 |
| #33 | 2026-12-21 | Move canonical AI memory to root `MEMORY.md` (compat symlink at `docs/AI-MEMORY.md`), expand `AGENTS.md` as the operating rulebook, update links/tests; switch macOS CI to `macos-15` to avoid `macos-latest` queue. | 186 |
| #34 | 2026-12-22 | Make dotfiles canonical for Neovim: import runtime/lock/tests, replace user namespaces with workstation/server/minimal host profiles, generate `host_profile.lua` from the active dotfiles profile, add nvim-check/toolchain and docs. | 187 |
| #35 | 2026-12-22 | Make dotfiles canonical for Ghostty and WezTerm: import runtime and active local overrides, add terminal-check plus Bats/native validators, docs and inventory updates. | 188 |

For the exact file-level history use `git log --oneline --decorate` and
`gh pr list --state merged --limit 20`; the table is an orientation aid, not a
replacement for Git.

## Decisions and deferred work

- **Parallel checkers / lefthook / pre-commit**: assessed and deferred. The
  Bash hook engine remains sequential; timeouts are implemented. A migration
  would need to preserve pushed-snapshot revalidation, protected-branch
  confirmation, `.githooks.conf`, strict/skip semantics and the status/counter
  output. Do not start a partial migration.
- **Pre-push signature enforcement** (`[pre-push] verify_signatures=true`) is
  opt-in and was not enabled globally. After importing GitHub's web-flow key,
  merges created by GitHub verify as `G` locally too; local commits verify via
  SSH. Enabling the policy still depends on the repository containing only
  commits whose signer keys are locally available. `git signing-doctor
  --github` verifies the dedicated SSH signing key registration.
- **Performance knobs** `core.compression=9`, `http.postBuffer=524288000`,
  `status.showUntrackedFiles=all` and similar were reviewed as trade-offs but
  left unchanged pending measurement. Do not “optimize” them blindly.
- **SSH agent**: signing requires `git signing-load` after reboot or after its
  8h TTL. No auto-load was installed. The GitHub auth key is intentionally not
  persistent; load it with `ssh-add -t 8h ~/.ssh/id_github_ed25519` (passphrase
  prompt). On Linux the zprofile fallback starts `ssh-agent -s -t 8h`.
- **Revocation**: no `gpg.ssh.revocationFile` is configured. The old shared
  signing key is historical via `valid-before` until `2026-12-20T13:00:00Z`;
  after that it is rejected by local verification. GitHub keeps previous
  commits verified through persistent verification.
- **GitHub auth**: the CLI token is expiring and refreshable; the preferred
  classic OAuth scopes are `gist`, `read:org`, `repo`, `workflow`. Add
  `admin:ssh_signing_key` only temporarily for signing-key management, and
  `admin:public_key` only for `gh ssh-key` operations, then remove them.
- **Open findings**: see the audit tables in [AUDIT.md](docs/AUDIT.md) and
  [CONFIG-INVENTORY.md](docs/CONFIG-INVENTORY.md). They are not all implemented.

## Practical handoff notes

- Reload signing identity after a reboot/TTL expiry: `git signing-load`
  (`--ttl 8h`, `--reload` to reset). Check with
  `git signing-doctor --agent`; GitHub registration with
  `git signing-doctor --github`.
- If an SSH push cannot authenticate, do not fall back silently to HTTPS.
  Ask the user to run this in their interactive terminal, enter the FIDO2 PIN
  and touch the YubiKey:

  ```sh
  git-ssh-auth          # default ControlPersist=8h
  git-ssh-auth 12h      # optional OpenSSH duration
  ```

  Expect `Hi ca971! You've successfully authenticated`. Then retry
  `git push`. `ControlPersist` is an idle timeout, not a fixed TTL; an
  existing GitHub master keeps its original duration. Close it with
  `ssh -O exit github.com` before recreating it with a different duration.
  If the PIN is rejected, verify it with
  `ykman fido access verify-pin`; `git signing-load` only loads the separate
  commit-signing key. HTTPS with the expiring `gh` token is allowed only when
  the user explicitly approves that fallback for the push; do not change the
  stored remote URL or create a plaintext token file.
- After a PR merge, update local `main` (do not force-push it) with a normal
  fetch/reset, then check the main CI and macOS workflows.
- Run `just backup-ai` before ending a significant session. The archive now
  includes the raw DeepSeek Harness sessions (zstd JSONL) plus the other AI
  memory. The current session at handoff was
  `session-6eeee0a8-323d-4eb5-8450-01c82c856260` under
  `~/.dsh/sessions/--Users-ca-Projects-ai-lab-deepseek--/`.
- Update this file when architecture, policy or state changes. Keep the raw
  truth chain: Git history → PR checklist and review → this curated memory →
  encrypted raw transcripts.

- full audit (2026-12-31): docs/AUDIT-2026-12-31.md + SCORECARD 9.7/10;
  scripts/validate-docs.py (`just docs-check`) checks links, test counts,
  README docs coverage and scorecard >=9.7, wired into check/doctor and
  tests/docs.bats; `DOTFILES_SKIP_ENCRYPTED=1` makes plan/doctor
  non-interactive; 341 Bats tests (36 files) + 30 Neovim tests; zsh p50
  135.2 ms, nvim warm 50.91 ms.

- 9.8 follow-up (2026-12-31): scorecard 9.82/10; zsh p50 119.7 ms (baseline
  120.4, budget 150) with ARM64/WSL startup budgets; pinned biome 2.6.11,
  hadolint 2.17.0, tombi 1.12.10; versions snapshot 363 entries incl. MAS and
  drift comparison; backup retention via `just backup-local-prune`; generator
  and docs-validator negative tests; docs threshold 9.8; PLATFORMS matrix
  updated.

- residual gaps (2026-12-31): WezTerm secrets now dot-secrets cache only
  (`local/wezterm/secrets.lua` rejected); `just restore-age-identity` rebuilds
  YubiKey age identity/recipients from `age-plugin-yubikey`; weekly prune timer
  via `just backup-local-prune-schedule` (launchd/systemd, keep 10,
  min-age-days 7); `manifests/platform-lock.json` + weekly macOS platform
  review; ARM64 132.3 ms and WSL 1604.6 ms (advisory) baselines recorded;
  Amphetamine 937984704 in MAS source + `just apps-import-mas`; topgrade uses
  `bin/dotfiles-sync.sh` and skips branches with no upstream;
  `docs/DEV-ENVIRONMENT.md` + `just dev-init` propose the single ~/dev root.

- BSD parity + ~/dev (2026-12-31): FreeBSD/OpenBSD/NetBSD full bootstrap +
  just doctor; NetBSD builds chezmoi/just via Go/Rust fallback; mise not
  required on BSD; tracked dev paths now ~/dev (ghq.root=~/dev/src, gwq
  basedir=~/dev/worktrees, cdp/proj updated); ghq installed; scaffold
  prepared at ~/dev.next, old ~/dev and ~/Projects untouched.

- `~/dev` migration + repository move (2026-12-31): old trees archived at
  `~/dev.archive` and `~/Projects.archive`; the validated scaffold promoted
  to `~/dev` with `src/`, `worktrees/`, `scratch/`, `tools/`. The dotfiles
  checkout is now the ghq canonical clone
  `~/dev/src/github.com/ca971/dotfiles`; `~/dotfiles` is a temporary
  compatibility symlink for sessions whose cwd predates the move. Functional
  fallbacks (`DOTFILES_DIR`, `cdz`, `dt`, chezmoi `sourceDir`, Ghostty and
  WezTerm local overrides, topgrade, `dot-secrets`, completions, installers,
  clean-room workflows) target the canonical path; docs updated accordingly.
  Validation: `just generate --check`, `just lint`, `just docs-check`,
  full Bats suite (356/356), `just check`, and
  `DOTFILES_SKIP_ENCRYPTED=1 just doctor` passed; the age/YubiKey-encrypted
  targets were skipped non-interactively.

## Backup v2 (2026-12-31)

- All new dotfiles backups target `pcloud:dotfiles-backup` through the native
  rclone pCloud backend (US region). `rclone 1.76.1` is a mise tool in
  `features.core`. The macOS mount `~/pCloud Drive/dotfiles-backup` is a view
  only; scheduled jobs/servers use rclone directly. The special pCloud
  `pCloud Backup` folder is read-only via the API (pCloud errors 2344/2346),
  so the writable root folder `dotfiles-backup` was created instead.
- `definitions/backup.toml` is the declarative backup SSOT: harness adapters
  for DSH, Codex, Claude, Hermes, OpenCode, Pi, Gemini, Cursor and legacy
  shared AI config, with allowlists and exclusions (no runtimes, caches, logs,
  downloaded plugins, node_modules, `~/.dsh/dsh-runtimes` or `~/.dsh/backups`).
- `scripts/backup.py` (invoked by `bin/backup-ai-memory.sh`) creates separate
  `ai-config`, `ai-state` and `ai-secrets` age archives under
  `machines/<machine-id>/<dataset>/<stamp>/`, with encrypted manifests,
  SHA256SUMS and an `_SUCCESS` commit marker. It supports rclone upload,
  GFS retention (`just backup-ai-prune`), status/list, selective restore
  (`just restore-ai --harness ... --with-secrets`), drills and
  launchd/systemd scheduling (`just backup-ai-schedule`).
- DSH workspace `dotfiles` logs are in `ai-state` via the whole
  `~/.dsh/sessions` tree; `~/.dsh/storages/workspace.json` preserves the
  mapping. The current merged session remains stored under the historical
  project directory `--Users-ca-Projects-ai-lab-deepseek--`.
- Public recipients are tracked in `definitions/backup-recipients.txt`: the
  two YubiKey `tagpq` recipients plus the offline recovery recipient. The
  recovery private key is local at `~/.config/age/dotfiles-recovery.txt`
  (mode 600) and must be stored offline in Proton Pass/paper; it is never
  committed or uploaded to pCloud.
- Retention: GFS `ai-state` 7 daily / 4 weekly / 6 monthly; `ai-config`,
  `ai-secrets`, `local` 14 daily / 8 weekly / 12 monthly; `min_age_days=7`.
- rclone remote `pcloud` is configured (US, `hostname=api.pcloud.com`,
  `rclone.conf` mode 600) and the first backup completed under
  `pcloud:dotfiles-backup` (pCloud's special `pCloud Backup` folder rejects
  API writes with errors 2344/2346). The restore drill passed with the
  recovery key. macOS LaunchAgents run daily at 10:30 and Sunday 11:00 with
  `RunAtLoad` plus `--once-per-day` / `--if-due-days 7` guards so a laptop
  that is off catches up at login. Token rotation is documented in
  `docs/BACKUP.md` (`rclone config reconnect pcloud:`).
- Resolved 2027-01-02: `backup-local` now uploads the encrypted, verified
  `local/` archive to `pcloud:dotfiles-backup/machines/<machine-id>/local/
  <local-stamp>/` with the same local stamp format as AI backups. The legacy
  `LOCAL_BACKUP_DIR` flat layout remains for offline/tests; pCloud local runs
  follow the `local` GFS retention and are pruned by the AI prune schedule.
  The old `local.dotfiles.backup-prune` timer only handles the legacy local
  directory.
- `pi` is mise-managed at 1.12.0 (`npm:@earendil-works/pi-coding-agent`,
  `features.ai`), and `rclone` is in `features.core`.
- `mkproj` was removed from zsh, fish, Nushell and PowerShell. New projects
  use `ghq create ca971/<project>` (explicit GitHub owner) and
  `gh repo create ca971/<project> --private --source=. --remote=origin --push`.
  The `new-git-repo` skill and `docs/WORKFLOW.md` document the complete flow:
  ghq create → signed initial commit → GitHub push → feature branch → tests →
  signed commit → PR → checks → merge → sync `main` → clean worktree.
- DSH update procedure (2027-01-01): documented in `docs/UPDATE-REVIEW.md`
  ("DeepSeek Harness (DSH) updates"). Check both the Desktop app version
  (`PlistBuddy` on the app Info.plist) and the mise-managed CLI
  (`dsh --version`); pin `dsh` to an exact published version in
  `20-tools.toml`, update with `MISE_CONFIG_DIR=... mise lock --global dsh`,
  deploy via chezmoi, then `mise install --locked --force dsh`. Current
  published release at that date is `0.4.0-rc.2` (no stable `0.4.0`);
  `mise --bump` with `latest`/prerelease would select `0.4.1-alpha.1`.
  Desktop owns the reserved `desktop` profile; web/TUI use separate profiles
  and must be checked for plugin compatibility after a DSH update.

## Neovim consolidation (2027-01-01)

- Picker consolidated on `snacks.picker`: removed `telescope.nvim`, its 11
  extensions and `sqlite.lua`; migrated all global picker keymaps to
  `Snacks.picker.*` and the optional integrations (`octo`, `yanky`,
  `venv-selector`, `neo-tree`, `mini-align`, `persisted`, Tailwind, LazyVim
  shim). `noice` keeps `snt`; `<leader>uC` is the colorscheme picker and
  `<leader>st` the TODO search.
- Removed Dressing and indent-blankline in favour of Snacks `input`,
  `select` and `indent`; the lockfile is down to **95 plugins** (from 109).
  `avante` and Dart `flutter-tools` still declare Dressing as an upstream
  dependency when those opt-in plugins are enabled.
- Split 15 large Lua files into submodules behind stable facades: themes,
  icons, extras browser data, keymaps audit, bufferline highlights, and the
  keymap/helper sections of ruby, git, markdown, ansible, javascript,
  clojure, dart, csv, terraform and health. Six files remain above 700 lines
  (largest 788, under the 800-line limit).
- Removed every `vim.loop` fallback (0 references); lualine runtime version
  probes now use `vim.system` asynchronously with a cache.
- Validated: `just nvim-check` (30 tests, 220 Lua files, 0 warnings),
  `just nvim-integration` (95 lock entries, 96 plugins, 0 health warnings),
  `just nvim-startup` (warm p50 50.65 ms / p95 53.61 ms, cold 76.24 ms;
  baseline 54.68 / 68.11 / 86.35). Audit and scorecard (9.9/10) updated in
  `docs/NVIM-AUDIT.md`, `docs/NVIM.md` and `docs/SCORECARD.md`.

## Neovim cleanup pass 2 (2027-01-01)

- Removed `toggleterm.nvim` in favour of `snacks.terminal` (enabled in
  `plugins/ui/snacks.lua`): float/horizontal/vertical layouts, terminals
  #1–#4, `<C-\>` toggle, terminal-mode `<C-h/j/k/l>` navigation and
  `<leader>ts`/`<leader>tS` send-line/selection helpers. The Haskell
  `haskell-tools` REPL handler now uses `builtin`.
- Removed unused `toggle-checkbox.nvim` (the Markdown `<leader>lx` keymap
  already toggles checkboxes in Lua) and obsolete `FixCursorHold.nvim`
  (upstream says it is not needed after Neovim PR #20198; removed from the
  Neotest dependencies).
- Evaluated the LazyVim extras `ui.edgy` and `editor.aerial` and kept them:
  `aerial.nvim` (outline sidebar, active 2026-12) and `edgy.nvim` (panel
  layouts, active 2025-10) provide features not covered by
  `Snacks.picker.lsp_symbols` (`<leader>ss`). Neo-tree remains the configured
  sidebar.
- Kept on purpose because their features are not covered by a redundant
  modern plugin: Noice (cmdline/LSP UI), persisted (active 2026-10),
  harpoon (pinned files), marks.nvim (signs/preview), lualine (active),
  markdown-preview (live browser preview), diffview (full diff/history),
  aerial (outline), edgy (panel layouts). Neo-tree is explicitly kept.
- Lockfile: 95 → **92 plugins**; Lua files 220 → **219**. Validation:
  `just nvim-check` (30 tests, 0 warnings), `just nvim-integration`
  (92 lock entries, 93 plugins, 0 health warnings, no lualine notices).
  Latest startup: warm p50 52.95 ms / p95 84.18 ms, cold 119.50 ms (ranges
  across runs: warm p50 49.30–55.81 ms, p95 53.61–85.72 ms, cold 76.24–119.50
  ms; single cold/p95 runs are noisy, all well below budget).


## Neovim dashboard + language audit (2027-01-01)

- Dashboard shortcuts updated: `Snacks.picker.files()/grep()/recent()` replace
  `Snacks.dashboard.pick()`; added `T` (Toggle Terminal via
  `Snacks.terminal.toggle()`); `Persisted` added to the persisted spec's lazy
  `cmd` list so `S`/`s` work before VeryLazy. Verified 25 action keymaps and
  18 command targets at startup.
- Audited all 59 `langs/*` modules: all load with all languages enabled; all
  59 sample extensions open cleanly once language plugins are installed
  (remaining Java `java_spotbugs_post` E216 and TeX VimTeX E488 are upstream
  noise; external LSP binaries are environment requirements).
- Fixed filetype detection: `vim.filetype.add` auto-anchors patterns, so
  trailing `$` anchors in 13 modules were removed; JSON `?` pattern fixed;
  Angular/Ansible/Helm detection moved to module load time; TeX now covers
  `tex`, `latex`, `plaintex`; generic Conform/nvim-lint `<leader>lf`/`<leader>ll`
  fallbacks added for language filetypes lacking them.
- Fixed Markdown mkdnflow E31 (FileType re-trigger replays runtime
  undo_ftplugin) and skipped `vim` in treesitter-context to avoid stale
  context query error. `just nvim-check` passes (219 Lua files, 0 warnings).

## Neovim AI stack + UI cleanup (2027-01-01)

- Removed Avante, Noice, presenting, markdown-preview, Aerial and Edgy
  (lock 92 → 89, plus Sidekick/MCPHub enabled; final 89). Snacks is the single
  picker/terminal/notifier/input/select/indent layer; no-neck-pain is the
  single focus plugin. Neo-tree stays.
- Added Sidekick.nvim (CLI agents, prompt library, optional Copilot NES; loads
  on InsertEnter/keys) and enabled MCPHub with a curated `mcpservers.json.tmpl`
  (filesystem, github, context7, fetch, memory, sequential-thinking; auto_start
  false, vault secrets). Inline completion enabled (`ai.inline.enabled=true`,
  CodeCompanion blink source). Model defaults centralized under `ai.models`.
- AI keymaps moved to `<leader>i` (`ia/ic/iq/ih/ii/ie/if/it/id/io/ir/ip/iP/iH`,
  Sidekick `iT/iL/iK/iX/iY/iZ/iR/iN`, MCP `im/iM`); which-key AI group added.
  Lualine shows provider/inline + Sidekick NES/CLI status. Dashboard adds
  `A` AI Chat, `I` AI Inline, `m` MCP Hub, `T` terminal, and uses direct
  `Snacks.picker.*` calls.
- Neo-tree enriched: source-selector winbar tabs with icons, width 40 with
  auto-expand, devicon-backed file icons, extra highlight groups, extracted
  mappings module. All Lua files now below 700 lines (splits: dashboard
  actions/builder, neo-tree mappings, namespace health, cmp groups).
- Tests 30 → 33 (AI defaults, MCP template JSON, AI keymaps/filetype patterns).
  Validation: nvim-check 223 files 0 warnings; integration 89 lock entries,
  90 plugins, 0 health warnings; startup warm p50 54.92 ms / p95 82.46 ms,
  cold 90.94 ms. Docs: `docs/AI-WORKFLOW.md`, NVIM.md, NVIM-AUDIT.md.

## Neovim language LSP/format verification (2027-01-01)

- Re-ran all 59 `langs/*` modules with real non-empty source samples (the
  earlier empty-file checks were invalid). Verified `vim.lsp.get_clients`,
  Conform availability and an actual synchronous format call per language;
  full matrix in `docs/NVIM-LANGUAGES.md`.
- Fixed real configuration bugs: Java nvim-jdtls spec now calls
  `jdtls.start_or_attach` with root markers/workspace/settings; Astro resolves
  TypeScript SDK from project/global/Mason (rejects TS 7+); `vtsls` filetypes
  merged for JavaScript + TypeScript; shared Prettier override now composes
  Markdown prose options, Handlebars Glimmer parser and project-local
  Astro/Svelte/Solidity plugins.
- Added conditional Conform formatters for Elixir (`mix`), Dart
  (`dart_format`), Scala (`scalafmt`), R (`styler`), Nushell (`nufmt`),
  Docker (`dockerfmt`) and Zsh (`beautysh`). Nushell keymap now queries the
  current buffer and falls back to treesitter reindent.
- Reserved `<leader>lf` for formatting across languages: JSON/YAML/TOML/XML
  folds moved to `<leader>lz`; Go fill-struct, Solidity flatten, Dart Flutter
  palette and Git rebase fixup moved to `<leader>lF`; CSV filter moved to
  `<leader>lC`. Prisma format keymap tries Prisma 8 `contract format` fallback.
- Fixed `home/dot_bundle/config` for Bundler 4.1.0 (leading `---` after header
  comments broke YAML parsing and Ruby LSP); removed the marker. Host repairs:
  rebuilt broken Mason Python venvs, rebuilt cmakelang with Python 3.14,
  reinstalled ruby-lsp, installed rust-analyzer component, compiled ElixirLS.
- Remaining host prerequisites (not config failures): JDK 21 for Java/Kotlin,
  Dart/Flutter, .NET/OmniSharp, GHC/HLS, Julia, Lean, OCaml/opam, R,
  OPA/regols, Metals/scalafmt, Gleam, rebar3/erlfmt,
  nomicfoundation-solidity-ls, marksman, cmake-language-server, nil, plus
  optional CLI formatters pint/php-cs-fixer/markdown-toc/zig. Java E216 and
  TeX E488 remain upstream noise.

## Neovim command-line popup + filetype-scoped tool loading (2027-01-01)

- Restored the centered command-line experience without Noice: added
  `lua/core/cmdline.lua`, called from `core/bootstrap.lua`. It mirrors native
  `:`, `/`, `?`, `=`, `@` and shell prompts in a rounded floating window,
  hides the bottom cmdline while active, preserves native history/completion
  and shows shared Command/Search icons in the title. The lualine search
  count now includes the search icon.
- Mason automatic installation is no longer global after the first file open.
  `config/plugin_manager.lua` records per-language tools from
  `williamboman/mason.nvim` specs; `plugins/code/lsp/mason.lua` maps filetypes
  to language modules and queues only the opened filetype's missing tools.
  `:MasonToolsUpdate` still installs everything explicitly. Startup loads no
  LSP server, formatter, linter or debugger; measured warm p50 51.79 ms,
  p95 55.50 ms, cold 107.91 ms.
- Tmux centered `:` command popup already existed; harmonized its title and
  search/file popup titles and prompts with the same Nerd Font icons.
- Validation: `just nvim-check` (33 tests, 223 Lua files, 0 warnings/errors),
  `just nvim-integration` (89 lock entries, 90 plugins, 0 health warnings),
  `just check` OK, docs-check OK.

## Neovim clean-machine deployment test (2027-01-01)

- Backed up the complete live Neovim installation to
  `~/.local/share/nvim-clean-test-backup-20270101-173748` (config, data,
  state, cache) and removed all four live directories. Restore instructions
  are in that backup's `RESTORE.md`.
- Redeployed from the repository with chezmoi, then installed the locked
  plugin set from an empty data directory: two LazyVim bootstrap passes plus
  `lazy.restore` restored 89 plugins and the live `lazy-lock.json` matches the
  repository lock.
- Fresh lazy Mason verification: opening a Python file installed only
  `basedpyright`, `debugpy` and `ruff`, not the full tool catalog. The first
  test exposed that `basedpyright` did not attach after installation because
  `vim.lsp.enable()` revalidation aborted on unrelated missing binaries.
  Fixed by replaying only the `nvim.lsp.enable` FileType callback for loaded
  buffers when lazy installs finish; a second cold test attached both `ruff`
  and `basedpyright` without reopening the file.
- Fresh-install startup: warm p50 48.53 ms, p95 75.60 ms, cold 104.21 ms;
  `just nvim-startup` within budget. `just nvim-integration` passed (89 lock
  entries, 90 plugins, 0 health warnings) and `just check` passed.
- Backup is intentionally retained until the user validates the clean
  installation; no repository changes were committed.

## Filetype-scoped tool selection test (2027-01-01)

- Tested all 59 `langs/*` samples with all languages enabled in a temporary
  config and a stubbed Mason registry: **59/59** filetypes requested exactly
  the tools mapped to their language(s); zero mismatches against
  `NvimConfig.state.lang_tools`. No cross-language tool requests.
- Plugin-load check confirmed language-specific plugins only load for matching
  filetypes (e.g. Python `nvim-dap-python`/`venv-selector`, Lua
  `lazydev`/`one-small-step-for-vimkind`, Rust `rustaceanvim`, Go
  `nvim-dap-go`, Java `nvim-jdtls`, Markdown rendering plugins, CSV
  `rainbow_csv`, SQL `vim-dadbod-completion`). Shared engines (`nvim-lspconfig`,
  Mason, `nvim-lint`, blink.cmp, treesitter, Snacks) load on the first file by
  design.
- Fresh-install checks: Python opened from an empty Mason directory installed
  only `basedpyright`, `debugpy`, `ruff`; YAML installed only `prettier`,
  `yaml-language-server`, `yamllint`. LSP refresh after lazy install fixed the
  cold `basedpyright` attachment bug.

## Neovim Mini.nvim consolidation (2027-01-01)

- Replaced separate `mini.ai`, `mini.pairs`, `mini.surround`, `mini.align` and
  `mini.icons` specs with one `echasnovski/mini.nvim` monorepo spec at
  `lua/plugins/editor/mini.lua`; removed the five old spec files.
- Single config sets up icons, ai, pairs, surround and align when their
  `plugins.mini_*` flags are enabled; added `mini_align` setting. `mini.align`
  retains language registry, presets, `ga`/`gA`, preview modifiers, commands
  and lualine component. `mini.icons` keeps the `nvim-web-devicons` mock.
- Updated dependencies in lualine, bufferline, neo-tree, oil, trouble,
  codecompanion and Markdown to `echasnovski/mini.nvim`; live old Mini plugin
  directories were moved to `/tmp/nvim-mini-old-20270101-181322` and `mini.align`
  renamed to `mini.nvim`.
- Lockfile 89 → 85 entries (one `mini.nvim`); live plugin count 85; Lua files
  219; `just nvim-check` 0 warnings, `just nvim-integration` 85 lock entries,
  86 plugins, 0 health warnings. Tested `:AlignPreset eq_sign` actually aligned
  `local a=1 / local longer=22 / local c=333`; icons mock, surround and align
  mappings loaded. Latest startup after consolidation: warm p50 48.21 ms,
  p95 50.03 ms, cold 88.39 ms.

## CSS language + nvim-lint map fix (2027-01-01)

- Added `css` to the default `languages.enabled` list after a live `style.css`
  test showed `is_language_enabled("css") == false`, no LSP clients and no CSS
  formatter/linter.
- Found and fixed a real linter registration bug: `nvim-lint.lua` used
  `opts_extend = { "linters_by_ft" }` on a filetype map. LazyVim was retaining
  only one language's table; removing `opts_extend` restores normal deep-merge.
  Verified `css -> stylelint`, `python -> ruff`, `yaml -> yamllint`, plus the
  other enabled language maps.
- Live CSS check after deploy: `CSS_ENABLED=true`, `LSP=cssls`,
  `FORMATTERS=prettier`, `LINTERS=stylelint`; Mason lazy-installed `css-lsp`,
  `stylelint` and shared `prettier`. Enabling CSS also required adding
  `ccc.nvim` to the lockfile (86 entries; 87 plugins loaded in integration).
  Latest startup: warm p50 50.80 ms, p95 52.92 ms, cold 85.86 ms.


## Markdown optional formatter cleanup (2027-01-01)

- `CONTRIBUTING.md` showed `markdown-toc unavailable: Command 'markdown-toc'
  not found` in `:ConformInfo`. The Markdown language module now registers
  `markdown-toc` only when `vim.fn.executable("markdown-toc") == 1`; otherwise
  the buffer uses `prettier` and `markdownlint-cli2`.
- Live verification: `FT=markdown`, `FORMATTERS=prettier:true;
  markdownlint-cli2:true`, no Conform error. Installing `markdown-toc` later
  (for example with the user's Node package manager) activates it on the next
  Neovim start without editing the config.

## Enabled languages expanded + verified (2027-01-01)

- `languages.enabled` is now the sorted 21-language list: `c`, `css`, `csv`,
  `git`, `go`, `html`, `javascript`, `json`, `lua`, `markdown`, `nix`,
  `python`, `rust`, `sh`, `sql`, `tailwind`, `toml`, `typescript`, `vim`,
  `yaml`, `zsh`.
- Tested each on a real sample: LSP, Conform availability and `linters_by_ft`.
  Attached: clangd, cssls/emmet, gopls, html/emmet, vtsls, jsonls, lua_ls,
  nil_ls, basedpyright/ruff, rust-analyzer, bashls, sqls, tailwindcss (project
  fixture), tombi, vimls, yamlls. Formatters/linters verified per table in
  `docs/NVIM-LANGUAGES.md`. CSV/Git/Zsh have no LSP/formatter by design;
  Markdown LSP still needs external `marksman`.
- Nix module now declares `nixpkgs-fmt` and `nil` in Mason `ensure_installed`
  (previously conditional opts were not captured by per-language tool
  collection); after install, `nil_ls` attaches and `nixpkgs_fmt` is available.
- JSON/Shell/Vimscript required allowing Mason installs to finish before
  checking; once installed, `jsonls`, `bashls` and `vimls` attach correctly.


## Enabled language list tests and lock refresh (2027-01-01)

- Expanded and sorted the default `languages.enabled` list to 21 entries and
  updated feature-gating tests to reflect that C, CSS, CSV, Go, HTML,
  JavaScript, Nix, Rust, SQL, Tailwind and TypeScript are now core defaults.
- Added newly required lock entries for `ccc.nvim`, `nvim-ts-autotag` and
  `tailwind-sorter.nvim`; final lock has 88 entries (89 plugins loaded in
  integration), live lockfile aligned.
- Final validation: `just nvim-check` 0 warnings/errors (219 Lua files),
  `just nvim-integration` 88 lock entries/89 plugins/0 health warnings,
  startup warm p50 50.48 ms, p95 66.61 ms, cold 113.53 ms.


## All 59 languages enabled + tested (2027-01-01)

- `languages.enabled` now contains all 59 sorted language modules. Tests were
  updated to expect the full list and no longer assume feature languages are
  absent from the default set.
- Real-sample test of all 59: 21 already-tested languages reconfirmed; 38
  additional languages tested. Results are recorded in
  `docs/NVIM-LANGUAGES.md`; the full test covered LSP clients, Conform
  availability and `linters_by_ft`.
- Additional fixes: `helm-ls`, `marksman`, `intelephense` and
  `php-debug-adapter` are now declared as lazy Mason tools; `nil` and
  `nixpkgs-fmt` were added for Nix. Markdown LSP requires a restart after the
  first marksman install because its conditional server registration runs at
  startup.
- Lockfile refreshed to 99 entries (all installed language plugins, including
  conjure, dressing, flutter-tools, nvim-metals, nvim-paredit, vimtex,
  tree-sitter-nu, vim-blade and neotest adapters); integration 99 lock entries,
  100 plugins loaded, 0 health warnings.
- Host prerequisites still absent (not configuration failures): JDK 21
  (Java/Kotlin), Dart/Flutter, .NET, Erlang/rebar3, Gleam, Haskell, Julia, Lean,
  OCaml/opam, R, Rego/OPA, Scala/Metals, Solidity language server,
  cmake-language-server/cmake-format, Zig compiler, marksman before first
  install; PHP formatters pint/php-cs-fixer require Composer. CSV/Git/Zsh have
  no LSP/formatter by design.
- Final validation: nvim-check 0 warnings/errors (219 files), integration 99
  lock entries / 100 plugins / 0 health warnings, startup p50 61.29 ms,
  p95 98.35 ms, cold 128.72 ms, `just check` OK, docs-check OK.

## SSH push authentication policy (2027-01-01)

- GitHub SSH authentication uses the YubiKey FIDO2 `sk-` keys directly (PIN
  FIDO2 + touch), never `ssh-add` on macOS. If an automated or non-interactive
  agent cannot push over SSH, it must ask the user and give this exact command
  to run in an interactive terminal:
  `git-ssh-auth` — default `8h`; an optional OpenSSH duration can be passed
  as `git-ssh-auth <duration>` (for example `30m`, `1h30m`, `12h`). Enter the
  FIDO2 PIN, touch the YubiKey, expect `Hi ca971! You've successfully
  authenticated`, then retry `git push`.
- `git-ssh-auth` validates the duration, rejects zero/indefinite or invalid
  values, and runs `ssh -o ControlPersist=<duration> -T git@github.com`.
  `ControlPersist` is an idle timeout, not a fixed TTL. An existing GitHub
  master keeps its original duration; close it with `ssh -O exit github.com`
  to recreate it with a different value.
- Do not silently fall back to HTTPS/`gh`. HTTPS with the expiring token is
  allowed only with explicit user approval for that push; never change the
  stored remote URL or create a plaintext token file.
- If the PIN is rejected, verify it with `ykman fido access verify-pin`.
  `git signing-load` loads only the separate commit-signing key and is not
  SSH push authentication.
- This policy is recorded in `AGENTS.md`, `MEMORY.md`, `docs/SSH-AGENT.md`,
  `docs/SSH.md`, `docs/YUBIKEY.md`, `docs/WORKFLOW.md`, `docs/CHEATSHEET.md`,
  `docs/GIT-CONFIG.md` and `docs/UPDATE-REVIEW.md`.

## Neovim command-line popup restoration (2027-01-01)

- Removed the custom `core/cmdline.lua` mirror: it duplicated the native `:`
  input in a centered float without providing an interactive history or
  completion UI.
- Restored `folke/noice.nvim` in a cmdline-only spec (`plugins/ui/noice.lua`):
  centered `cmdline_popup`, shared icons, native history/ranges/`inccommand`,
  and blink.cmp completion/ghost text positioned through `ui_cmdline_pos`.
  Noice messages, notifications, LSP UI and popupmenu are disabled; Snacks
  remains the single notifier and `vim.ui` layer. `/` and `?` stay on the
  classic bottom command line (`bottom_search = true`).
- Added the Noice lock entry (`7bfd942...`), enabled `plugins.noice` and
  updated the regression test. Validation: `just nvim-check`, an isolated tmux
  UI test of `:` (typing, completion, execution, history), and
  `just nvim-integration` (100 lock entries, 101 plugins loaded, 0 health
  warnings).

## Backup stamp readability (2027-01-02)

- New AI backup run stamps use local time with a numeric UTC offset, e.g.
  `2027-01-01T10-30-05+0100`, instead of compact UTC `20270101T093005Z`.
  The format is filesystem-safe (no colons) and easier to correlate with the
  local clock and pCloud timestamps.
- `parse_stamp` still accepts legacy UTC stamps for status, list, prune and
  restore. `latest_run`, `list`, and prune order runs by parsed instant, so
  mixed legacy/new directories remain chronologically correct.
- Validation: targeted `tests/ai-memory.bats` (including mixed-stamp restore
  ordering), `just check` and `just docs-check`.

## Local overrides backup on pCloud (2027-01-02)

- `just backup-local` now encrypts and verifies `local/` locally, then uploads
  it to `pcloud:dotfiles-backup/machines/<machine-id>/local/<local-stamp>/`
  with `local-overrides.tar.gz.age`, its `.sha256` sidecar and `_SUCCESS`.
  `just restore-local-drill` and `just restore-local` download the newest
  complete pCloud run; `LOCAL_BACKUP_DIR` keeps the legacy flat local layout
  for offline use and tests.
- `just backup-local-schedule` installs a separate daily 10:30 user timer
  (launchd/systemd) running `backup-local-overrides.sh --once-per-day
  --skip-decrypt-verify`. Scheduled runs verify tar contents, ciphertext
  SHA-256, rclone copy and `_SUCCESS` without YubiKey interaction; the manual
  `just backup-local` still decrypt-verifies, and restore drills remain
  interactive.
- The stamp follows the AI format (`2027-01-02T13-30-05+0100`); pCloud local
  runs are pruned by the existing AI GFS prune (`local` dataset retention).
- `scripts/dev-env-init.sh` now creates `src/`, `worktrees/`, `tmp/`, `docs/`,
  `archives/` and `tools/`; `~/dev/README.md` and `docs/DEV-ENVIRONMENT.md`
  match the workspace.
- Delivery rule clarified: the user's green light to **commit and push**
  triggers the full signed-commit → SSH push → PR → required checks → merge →
  `main` sync → clean local working tree procedure without further prompts.
- Live pCloud validation on 2027-01-02: `just backup-local` uploaded 11 files
  to `machines/mbp.local-a7665dac/local/2027-01-02T14-06-46+0100/` with
  `_SUCCESS`, and `just restore-local-drill` confirmed 11 files match the live
  `local/`.
- Scheduled-mode live validation on 2027-01-02:
  `backup-local-overrides.sh --once-per-day --skip-decrypt-verify` uploaded
  11 files to `machines/mbp.local-a7665dac/local/2027-01-02T14-17-36+0100/`
  without YubiKey interaction, wrote
  `~/.local/state/dotfiles/local-backup/last-success`, and the installed
  `local.dotfiles.backup-local` LaunchAgent (daily 10:30) skipped its
  `RunAtLoad` run because today's backup was already recorded.
- Validation for the scheduled path: targeted `tests/local-backup.bats`
  (including scheduled mode without a usable decrypt identity, once-per-day
  skip, and 10:30 timer dry-run), `just check` and `just docs-check`.
- Validation: `tests/local-backup.bats` (including pCloud upload/restore with
  a fake rclone), `just check`, `just docs-check`.

## Reliability hardening toward 10/10 (2027-01-02, branch feat/reliability-10-10)

- Added `bin/backup-alert.sh`: best-effort desktop notification (`osascript`
  or `notify-send`) plus optional `BACKUP_ALERT_WEBHOOK` text/plain POST. The
  AI wrapper alerts on failed backup/prune/restore commands; the local backup
  alerts on failure when `BACKUP_ALERT_ON_FAILURE=1` (set by its scheduled
  LaunchAgent/systemd service).
- Added `bin/backup-drill.sh`: non-destructive AI + local restore drills using
  the recovery identity by default (`AGE_IDENTITY` overrides), writes
  `~/.local/state/dotfiles/backup/last-drill.json`, supports
  `--if-due-days N`, and alerts on failure. `scripts/install-backup-drill-schedule.sh`
  installs the weekly Sunday 12:00 timer (`local.dotfiles.backup-drill` on
  macOS, `dotfiles-backup-drill.timer` on Linux).
- Added `scripts/backup-health.py` / `just backup-health [--json]`: checks AI
  status, local last-success and last drill against 26h / 8d defaults
  (`BACKUP_MAX_AGE_HOURS`, `BACKUP_DRILL_MAX_AGE_DAYS`), exits non-zero when
  degraded, supports `--warn-only` and `--alert`; `just doctor` includes a
  non-fatal health report.
- Added optional secondary mirror support: `BACKUP_SECONDARY_REMOTE` in
  `scripts/backup.py` and `LOCAL_BACKUP_SECONDARY_REMOTE` /
  `BACKUP_SECONDARY_REMOTE` in the local backup. Both destinations receive
  the archive, sidecar/manifest and `_SUCCESS`; primary remains the default
  restore source. A real second provider still needs credentials.
- `dot update` is now transactional: it records the previous commit in
  `~/.local/state/dotfiles/update-rollback`, auto-rolls back and re-applies
  when generate/apply/doctor fails, alerts, and supports
  `dot update --rollback` for manual rollback with doctor verification.
- Added `docs/QUICKSTART.md` and `docs/THREAT-MODEL.md`; docs validation now
  also checks the Bats file count in the scorecard (45 files, 382 tests).
- Added `scripts/windows-doctor.ps1` and wired it into the Windows clean-room:
  verifies deployed shared profile/loader, profile loading, XDG marker and the
  `gs` alias. Added a Bats fixture test for the doctor script.
- Fixed `home/dot_config/zsh/dot_zlogin` recursively compiling `.zwc` files
  (`.zwc.zwc...`); it now skips compiled artifacts, cleans legacy recursive
  caches and compiles only source files. Removed 8 nested live artifacts.
  Local `just startup-zsh` measured 144.7 ms p50 under load 3.51 (150 ms
  budget, baseline guard 144.5 ms, +20.2% -> regression guard failed by
  0.3 ms); performance headroom remains open.
- Added `bin/recover.sh` / `just recover`: guided restore of local overrides
  and AI config/state from pCloud with the recovery identity, `--dry-run`,
  `--with-secrets`, `--force`, `--apply`, `--local-target`, `--target` and
  `--identity`; failure alerts and a Bats fixture test. It completes the
  fresh-machine recovery entry point alongside `backup-drill`.
- Added `bin/recovery-drill.sh` / `just recovery-drill`: restores local
  overrides and AI config/state into a temporary home. The live drill exposed
  and fixed two restore bugs: Python 3.15 rejected absolute symlinks in the AI
  archive, and multi-dataset restore refused paths created by the previous
  dataset. Symlinks are now extracted safely (absolute links normalized when
  their target is present, unsafe links skipped with a warning), and
  ai-config/ai-state can merge into one target without `--force` when paths
  were created by the same restore. Live validation: local 11 files + AI 2497
  files restored into a temporary home; one unsafe `.gemini/antigravity`
  symlink skipped with warning.
- Added `scripts/security-rotation-check.py` / `just security-rotation-check`:
  verifies age YubiKey/recovery identities, private permissions, YubiKey
  recipients and the recovery recipient in `definitions/backup-recipients.txt`;
  live check OK (2 YubiKey recipients + tracked recovery recipient).
- Added `.github/workflows/release.yml`: `v*` tag pushes verify the SSH tag
  signature with the public allowed-signers file before publishing the GitHub
  release; `actionlint`/`zizmor` clean.
- `backup-health --check-timers` verifies the AI, AI-prune, local and drill
  launchd/systemd timers; live check OK (all four installed). `just doctor`
  now also runs `security-rotation-check --warn-only` as a non-fatal warning.
- The weekly drill timer now runs `bin/backup-drill-all.sh --if-due-days 7`
  (decrypt/list drill followed by the temporary-home full recovery drill).
  `recovery-drill.sh` supports `--if-due-days`; the live timer was reinstalled
  and its RunAtLoad skipped both drills because they are already recent.
- Release integration test now creates a real SSH-signed tag, pushes it to a
  local bare remote, verifies the tag signature and asserts the mocked
  `gh release create` call.
- Added `scripts/release.sh` / `just release --tag vX.Y.Z [--dry-run]`:
  clean-main guard, tag validation, SSH-signed annotated tag, SSH tag push and
  GitHub release with generated notes. Added `docs/RELEASES.md` and enabled
  `[pre-push] verify_signatures = true` for this repository via
  `.githooks.conf`.
- Validation so far: targeted `tests/backup-health.bats`,
  `tests/backup-drill.bats`, `tests/local-backup.bats`, `tests/dot.bats`,
  `tests/ai-memory.bats`, `tests/release.bats`, `just docs-check`; full
  `just check` pending.
- Live drill validation exposed that local archives were encrypted only to the
  YubiKey recipients; the local backup now reads the same tracked
  `definitions/backup-recipients.txt` (including the recovery recipient) plus
  local/extra recipient files and deduplicates them. A fresh local run
  `2027-01-02T17-50-05+0100` and `just backup-drill` then passed for both AI
  and local with the recovery identity. The weekly drill LaunchAgent
  (`local.dotfiles.backup-drill`, Sunday 12:00) is installed and its RunAtLoad
  skipped because the drill was already recent; `just backup-health` is OK.
- Open for the next rounds: cut the first signed release, reliable macOS runner
  capacity, native Windows package clean-room, BSD lock parity, zsh p50
  headroom (measured 141.5 ms under load 3.58 vs 150 ms budget), docs
  split/site, external security audit and configured second offsite provider.
  No commit/push yet for this branch.

## Reliability close-out (2027-01-02, branch feat/reliability-close-gaps)

- Release publishing now has one owner: `scripts/release.sh` creates and
  pushes the SSH-signed tag only, and the `Release` workflow verifies the tag
  signature before publishing the GitHub release. The script also refuses a
  tag that already exists on `origin`. This removes the previous race where
  both the script and CI called `gh release create`; `docs/RELEASES.md` and
  `tests/release.bats` were updated.
- `security-rotation-check --max-age-days N` now flags stale private age
  identities as a review signal; `--warn-only` still keeps `just doctor`
  non-fatal. `docs/RESILIENCE.md` documents the check.
- Found and fixed a real zinit turbo bug: the generated wrapper stored the
  original scheduler as `_dotfiles_zinit_scheduler_orig` but called
  `@zinit-scheduler-orig`, with stderr suppressed, so no turbo plugin ever
  loaded. The generator now uses the matching name and
  `tests/generator.bats` guards it. A PTY check confirms
  fast-syntax-highlighting, autosuggestions, history-substring-search, Atuin,
  fzf and Carapace are active after the first prompt.
- zsh startup measured **94.9 ms p50** in an isolated XDG with the repository
  config (runs 93.1-97.8 ms, load 1.79); after applying only the changed zsh
  files, live `just startup-zsh` measured **99.9 ms p50** (p95 101.1 ms, load
  3.49, -17.0% vs the 120.4 ms baseline, budget 150 ms), down from ~131 ms.
  Main changes:
  cache the `git flow version` probe (it forked git every shell), use the
  zsh/files `zf_mkdir` builtin for XDG and secure temporary directories,
  avoid the `uname` fork in `themes/starship-selector.sh`, lazy-load function
  files and selected tools, move performance utilities to
  `functions/performance.zsh`, and defer Atuin/fzf/Carapace cached init to the
  first zinit turbo hook. `just check` (384 tests), `just startup-zsh`,
  `just security`, `just lock-check`, `actionlint` and `zizmor` all pass.
  Only the changed zsh files were applied to live; the pre-existing
  `~/.config/nvim/lazy-lock.json` drift was not touched.
- Bats count is now **384** (45 files): added lazy-function loading coverage,
  rotation max-age coverage, release remote-duplicate coverage, and the zinit
  scheduler regression guard. README/AGENTS/WORKFLOW/SCORECARD counts were
  refreshed.
- Released **v3.3.0** on 2027-01-02: `chore(release): prepare v3.3.0` (PR #175)
  bumped `dot` to 3.3.0 and added the changelog entry; `just release --tag
  v3.3.0` created and pushed the SSH-signed tag on `9ae4136`. The `Release`
  workflow verified the tag signature and published
  https://github.com/ca971/dotfiles/releases/tag/v3.3.0 successfully. This was
  the first real exercise of the corrected single-publisher release flow.
