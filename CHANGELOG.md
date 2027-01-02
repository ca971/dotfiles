# Changelog

All notable changes to the dotfiles are recorded here. Format follows
[Keep a Changelog](https://keepachangelog.com/) and the project uses
Conventional Commits.

## [3.3.0] - 2027-01-02

### Added

- Reliability hardening: backup failure alerts, `backup-health` freshness and
  timer checks, weekly decrypt and full-recovery drills, guided `just recover`
  and `just recovery-drill`, optional secondary offsite mirror support,
  transactional `dot update` rollback, and `security-rotation-check` with
  optional identity max-age checks.
- Signed release flow: `scripts/release.sh` creates and pushes an SSH-signed
  tag, and the `Release` workflow independently verifies the signature before
  publishing the GitHub release. Remote duplicate tags are refused.
- Native Windows doctor, a manual/weekly full-package Windows clean-room, and
  macOS capacity retries up to 10 attempts.
- Documentation for quickstart, threat model, releases, recovery and
  operations; docs validation also checks the Bats file count.
- 384 Bats tests across 45 files, including release, rotation, lazy loading and
  zinit scheduler regression coverage.

### Fixed

- The generated zinit turbo scheduler wrapper now stores and calls the
  original scheduler under the same name, so optional plugins actually load
  after the first prompt.
- `dot_zlogin` no longer recursively compiles `.zwc` artifacts.
- Local backup archives include the tracked recovery recipient, and AI restore
  handles absolute symlinks and multi-dataset merges safely.

### Changed

- zsh startup reduced to 99.9 ms p50 live (94.9 ms isolated) by caching the
  `git flow version` probe, using builtin `zf_mkdir`, removing the Starship
  selector `uname` fork, lazy-loading function files and selected tools, and
  deferring Atuin/fzf/Carapace initialization to the zinit turbo hook.
- Systemd timer schedules are zero-padded for portability.

## 2026-12-31

### Added

- Full BSD bootstrap/doctor parity: native pkg/pkg_add/pkgin manifests for
  FreeBSD, OpenBSD and NetBSD, Go/Rust fallback builder for NetBSD
  (chezmoi/just), native `run-python.sh`/`run-chezmoi.sh` wrappers, and full
  bootstrap + `just doctor` in all three BSD VM jobs.
- Reproducible `~/dev` workspace defaults: `ghq.root=~/dev/src`, `gwq` basedir
  `~/dev/worktrees`, `cdp`/`proj`/navigation helpers updated from
  `~/Projects` to `~/dev`, ghq added to the workstation Brewfile, and a
  non-destructive scaffold prepared at `~/dev.next` while old trees remain
  untouched.

- Residual-gap follow-up: WezTerm secrets centralized in the `dot-secrets`
  session cache (local `secrets.lua` support removed and rejected);
  `just restore-age-identity`/`dot-secrets restore-identity` rebuild the age
  YubiKey identity references; weekly backup prune timer
  (`just backup-local-prune-schedule`, launchd/systemd) with
  `--min-age-days`; per-platform `manifests/platform-lock.json` with weekly
  macOS review; ARM64/WSL startup baselines; Amphetamine MAS entry and
  `just apps-import-mas`; safe `bin/dotfiles-sync.sh` for Topgrade/dot update;
  `docs/DEV-ENVIRONMENT.md` and `just dev-init` workspace scaffold.

- 9.8 follow-up: backup retention (`bin/prune-local-backups.sh`,
  `just backup-local-prune`), MAS apps in the platform versions snapshot,
  live snapshot drift comparison, weekly snapshot-age review, explicit pins
  for biome 2.6.11 / hadolint 2.17.0 / tombi 1.12.10 (global and task
  templates), generator malformed-font tests, docs-validator negative tests,
  ARM64/WSL zsh startup budgets, and non-interactive onboarding-path checks.
- Performance: zsh startup cut from ~134 ms to ~120 ms by inlining hot
  `has`/`has_any` guards, batching PATH additions, using the compdump for
  custom completions, removing a starship-selector grep fork on non-Linux,
  lazy-loading the herdr completion and dropping the redundant final PATH
  clean; darwin-arm64 baseline refreshed to 120.4 ms.

- Full dotfiles audit `docs/AUDIT-2026-12-31.md`: strengths, weaknesses,
  prioritised recommendations (P0/P1/P2), residual risks and roadmap to
  9.7+. `docs/SCORECARD.md` refreshed to 9.7/10 with updated evidence.
- `scripts/validate-docs.py` and `just docs-check`: fail on broken internal
  links, stale test counts, missing README docs-table entries or a scorecard
  below 9.7/10. Wired into `just check`, `just doctor` and `tests/docs.bats`.
- `DOTFILES_SKIP_ENCRYPTED=1` support in `just plan` and `just doctor`:
  non-interactive verification of non-encrypted targets when the age
  identity or YubiKey PIN is unavailable.

### Changed

- Documentation counts synchronized to 341 Bats tests (36 files) and 30
  Neovim core tests; fixed the Neovim workflow link in `docs/NVIM.md` and the
  stale tracked-local wording in `docs/WEZTERM-AUDIT.md`.

## 2026-12-30

### Changed

- Terminal fonts harmonized: `definitions/terminal-fonts.toml` is the single
  font specification compiled by `scripts/generate.py` into
  `home/dot_config/ghostty/conf.d/10-font.conf` and
  `home/dot_config/wezterm/core/font_spec.lua`. Both terminals use
  JetBrainsMono Nerd Font Mono (regular default) with CaskaydiaCove Nerd Font
  and Iosevka Nerd Font fallbacks and the declared weight faces (extralight,
  extralight-italic, light, light-italic, regular, bold, italic, bold-italic).
  WezTerm maps Half (dim) text to Light/Light Italic; Ghostty uses
  regular/bold/italic/bold-italic slots with all three families.
- Machine-local overrides SSOT: `~/dotfiles/local/` is now the single source
  of truth. The tracked `home/dot_config/wezterm/local/*.lua` and
  `home/dot_config/ghostty/conf.d/99-local.conf` files were removed and
  migrated to `local/wezterm/` and `local/ghostty/99-local.conf`. WezTerm's
  `Path.get_local_dir()` resolves `$DOTFILES_DIR/local/wezterm` (fallback
  `~/dotfiles/local/wezterm`), loads settings/colors/themes/keybindings from
  there; Ghostty includes `?~/dotfiles/local/ghostty/99-local.conf` last.
  Added `dot local status|list|path|init|validate|edit|backup|restore`,
  `scripts/init-local-overrides.sh`, `scripts/validate-local-overrides.sh`,
  recursive permission audit, nested restore permissions, `just local-init`/
  `local-validate`, bootstrap/apply init, completions in five shells,
  `docs/LOCAL-OVERRIDES.md`, `docs/LOCAL-OVERRIDES-AUDIT.md` (9.6/10) and
  `tests/local-overrides.bats`. A chezmoi run-onchange migration moves legacy
  deployed `~/.config/wezterm/local` and Ghostty `99-local.conf` into the SSOT
  without overwriting existing files and removes the stale duplicates.
- Starship powerline and nerd `[os.symbols]` completed (46 OSes, adding
  OpenBSD, NetBSD, DragonFly, HardenedBSD, MidnightBSD, illumos, AlmaLinux,
  AOSC, CachyOS, Elementary, Kali, KDE Neon, Nobara, openSUSE, Redox, Solus,
  SUSE, Zorin and AIX) so the OS logo follows the host platform at runtime
  without emoji fallbacks; `scripts/validate-starship.py` enforces the
  supported-platform glyphs and `tests/starship.bats` checks the rendered logo
  against the running platform.
- `nvim_statusline` palette: the shell block background is now the peach
  colour `#fab387` in powerline and nerd (palette `lavender` key used by
  `[shell]` and the separator after `$os`); the previous `#BCC6E2` value was
  visually indistinguishable from the old `#A8B2D6`. Tool groups keep
  `#BCC6E2`.
- Starship nerd theme rebuilt as a three-line power-user "Nerd Blocks" prompt
  with twelve shared palettes and three separator sets: OS/shell/identity/
  directory/git blocks with git metrics, tags, local IP, shell level and
  sudo; Docker, Kubernetes, Helm, Nix, mise, direnv, container, netns, AWS,
  bun/deno/perl/erlang/elixir and the existing language modules; memory,
  duration and jobs; right prompt status/time/battery. Removed `$package`
  (it printed the `pyproject.toml` placeholder `v0.0.0` in the dotfiles
  repository) and replaced the broken `md-alpha_*_box` shell glyphs with
  Nerd Fonts v3.0.0-safe icons (`md-console`, `md-bash`, `md-fish`,
  `dev-terminal`, `md-powershell`). Added `docs/STARSHIP-NERD-AUDIT.md`
  (weighted 9.6/10) and five new Bats tests (28 total).
- Starship nerd theme fixes and parity: the read-only padlock now uses
  `bg:green fg:base bold` so the `/nix/store` path block keeps its green
  background and closing cap; `dot theme nerd [palette] [separator]`,
  `dot theme palette NAME` and `dot theme separator NAME` work for nerd in
  zsh, bash, fish and nushell (wrappers, completions, help and
  `theme_from_env` updated); the stale `STARSHIP_THEME` export was removed
  from the machine-local `local/local.zsh`. Ghostty now uses the installed
  **0xProto Nerd Font Mono** (Nerd Fonts v3.5.1, cask
  `font-0xproto-nerd-font` added to the workstation Brewfile).
- Windows manifests: `manifests/scoop.json` uses one inline
  `{ "Name": "…", "Source": "main" }` object per app (no `Info`), and
  `manifests/winget.json` follows the craftzdog-style schema 1.0 layout with
  one inline `{ "Id": "…" }` per package, `WinGetVersion` and 2-space
  indentation (Prettier-clean).
- Fonts: CaskaydiaCove Nerd Font 3.5.1 installed; JetBrainsMono and Iosevka
  Nerd Font were already 3.5.1. Ghostty now uses `JetBrainsMono Nerd Font
  Mono` (WezTerm already did), with CaskaydiaCove and Iosevka as installed
  alternatives; all three cover every Starship nerd glyph. 0xProto Nerd Font
  3.5.1 was removed from the Brewfile and uninstalled.
- Starship WSL: the selector detects WSL and renders a `-wsl` variant where
  the built-in `os` module is disabled and `[custom.os]` prints the Windows
  logo (U+F17A); non-WSL hosts keep the native `os` module. The renderer now
  supports `--theme powerline|nerd`, `--wsl` and writes
  `<theme>-<palette>-<separator>[-wsl].toml`.

## 2026-12-28

### Added

- GNU nano power-user configuration: `nano` 9.4 (Homebrew) added to the
  workstation Brewfile, managed `home/dot_config/nano/nanorc.tmpl` rendered
  per OS (include dir `/opt/homebrew/share/nano` vs `/usr/share/nano`),
  Catppuccin Mocha UI colours via nano named colours/3-digit hex, full
  editing option set (autoindent, afterends, linenumbers, mouse, softwrap,
  atblanks, tabsize 2/tabstospaces, smarthome, wordbounds, zap, trimblanks,
  colonparsing, multibuffer, quickblank, jumpyscrolling, historylog,
  positionlog, constantshow, indicator, minibar, stateflags, guidestripe),
  custom TOML and justfile syntaxes; docs/NANO-AUDIT.md (9.5/10) and
  tests/nano.bats.
- Bats parallelization: `rush` 0.11.1 added to the repository mise toolchain
  (`.mise.toml` + `mise.lock`); `just test` runs `bats --jobs ${BATS_JOBS:-4}
  --parallel-binary-name rush` when rush is available (fallback: serial), and
  the test-home cache gained an atomic build lock so parallel workers reuse
  one cache. 313 tests in 3 min locally; CI/macOS/clean-room jobs inherit the
  speed-up. (The npm `parallel` package installed with bun is not GNU
  parallel and was rejected by bats: `Unknown option --`.)
  WSL stalls with parallel bats (rush hit its 90 min timeout and GNU
  parallel stalled too), so `just test` runs serially inside WSL and
  otherwise prefers GNU parallel when present, falling back to rush.
- Starship `nvim_statusline` palette rebuilt as a monochrome blue/grey ramp
  derived from the four Neovim statusline colours (#79A3F7, #3A4362,
  #16161D, #A8B2D6) instead of reusing Tokyo Night hues; os/git blocks
  #79A3F7 with #16161D text, shell block #A8B2D6, directory #90AAE6, tool
  groups #BCC6E2.
- Starship theme persistence: `dot theme palette|separator|powerline …` now
  writes `${XDG_CONFIG_HOME:-~/.config}/dotfiles/starship-theme.conf`
  (`theme`, `palette`, `separator`); the selector reads it at shell startup so
  the chosen palette survives closing the terminal (env vars still win);
  zsh/fish/bash/nu wrappers updated, new Bats test.
- Test harness: `setup_dotfiles` caches the chezmoi-applied test HOME per
  repository state under `TMPDIR` (private to the user) and copies it per
  test instead of re-running `chezmoi apply` (≈12 s each): a Bats file drops
  from ~39 s to ~2.6 s, cutting the macOS/CI suite time substantially.
- Docs: `docs/WORKFLOW.md` and `README.md` document the `main protection`
  ruleset (id 30867466: PR required, 5 required checks, deletion/force-push
  blocked, owner bypass in `pull_request` mode, classic protection removed),
  the required-check list and the Hermes v1.1.2 pin; `docs/YUBIKEY.md` and
  `docs/GIT-CONFIG.md` document signing with the backup YubiKey_2
  (`GIT_YUBIKEY_KEY=id_yubikey_2 git ykcommit|yktag`, or
  `-c user.signingkey=…/id_yubikey_2.pub`); `yktag`/`ykcommit` honour
  `GIT_YUBIKEY_KEY` (default `id_yubikey_1`).
- macOS capacity retry: limit raised from 4 to 6 attempts.
- Neovim TOML support migrated from the deprecated `taplo` LSP server
  (removed in nvim-lspconfig 3.0.0) to **tombi** 1.12.10: nvim-lspconfig
  `tombi` server, Mason `tombi`, conform formatter, `tombi lint`/`format`
  keymaps, JSON conversion without taplo, no arbitrary key-sort keymap
  (tombi sorts only per JSON Schema). New managed configs
  `home/dot_config/tombi/config.toml` and `tombi.toml` keep formatting
  order-preserving and preserve quote style. The repository tooling follows:
  pre-commit TOML hook (`tombi format --check`), `format-all` mise task,
  `git-hooks` help, global mise tools (`tombi = "latest"`, taplo removed),
  profile `core` tools, and `home/dot_config/mise/mise.lock` (-taplo +tombi).
  The root causes of the persistent taplo warning were `languages.enabled`
  missing `"toml"` (the language module never loaded) and mason-lspconfig's
  default `automatic_enable = true` starting every Mason-installed server;
  `toml` is now enabled in `settings.lua`, `automatic_enable = false` is set
  in the mason/lspconfig specs and `taplo = { enabled = false }` is excluded.
- Hermes Agent: topgrade step `03 - Hermes update` now runs
  `hermes update --yes && hermes plugins update --yes`; the installer pin
  moves to v1.1.2 (commit d8778557d325) and normalises the checkout's origin
  to HTTPS so `git ls-remote` works without the YubiKey SSH key.
- `cf` 1.4.0 (Cloudflare CLI, the replacement `wrangler` recommends)
  installed globally with bun; `manifests/bun/package.json` and `bun.lock`
  now track eight global tools and `scripts/install-bun-tools.sh` restores
  them.
- bat power-user configuration: ten vendored themes (Catppuccin Latte /
  Frappé / Macchiato / Mocha, TokyoNight Day / Night / Storm, Kanagawa
  Wave / Dragon / Lotus), explicit Catppuccin Mocha default with the
  dark/light pair ready for `--theme=auto`, richer style, header size, tabs,
  `less -FRX` pager, `--diff-context=4` and 25 syntax mappings. The
  `run_onchange_after_bat-cache.sh` template rebuilds the bat cache when a
  theme changes; `BAT_STYLE` left the generated environment so the config
  file is authoritative. `docs/BAT-AUDIT.md` scores 9.6/10.
- btop power-user configuration: `catppuccin_mocha` default, 16 vendored
  themes (Catppuccin, TokyoNight, Kanagawa, Gruvbox Material, Everforest,
  Nord, Solarized, Dracula), vim keys, process tree, per-core usage, 1 s
  refresh, `%H:%M` clock, NVIDIA/AMD PCIe measurement disabled and
  `save_config_on_exit = false` so chezmoi stays the source of truth.
  `docs/BTOP-AUDIT.md` scores 9.5/10; `tests/bat-btop.bats` covers both.
- Starship: new `nvim_statusline` powerline palette anchored on the Neovim
  normal-mode statusline (`#79A3F7` on `#16161D`, `#79A3F7` on `#3A4362`,
  `#A8B2D6` on `#16161D`), with the remaining hues from the Tokyo Night
  family; allowlists, completions, docs and the 12-palette tests updated.
- Test counts refreshed (273 → 311 Bats tests) in the README, SCORECARD and
  AGENTS.
- `pyproject.toml` + `uv.lock`: the uv-managed CLI tools (same versions as
  `manifests/uv-tools.txt`) resolved with their transitive dependencies; `uv`
  joined the repository mise toolchain and `just lock-check` runs
  `uv lock --check`.
- `manifests/bun/package.json` + `bun.lock` track the seven global bun tools
  (oxlint, eslint, prisma, typescript, tsx, wrangler, vercel);
  `scripts/install-bun-tools.sh` restores them with `bun add -g
  --frozen-lockfile`, wired into `just bun-tools`, `just packages`,
  `bootstrap.sh` and the `run_onchange_install-packages.sh` template (its
  hash list covers the bun manifests, so a lockfile change re-runs the
  installer on apply).
- ColorSlurp added to the Mac App Store manifest (`manifests/sources/Brewfile.mas`,
  id 1287239339, workstation) and the generated `Brewfile.mas`.
- Starship: the palette model is enforced. `scripts/validate-starship.py`
  rejects hardcoded hex colours or unknown colour names outside the
  `[palettes.*]` blocks (all three themes), and a Bats test renders all eleven
  powerline palettes to assert the visible prompt is identical and only the
  palette colours (block backgrounds and the closing cap) change.
- Neovim feature gates for `dev` (7 languages + dap/neotest), `diagnostics`
  (trouble, tiny-inline-diagnostic) and `personal` (dashboard, presenting).
- Neovim AI: Groq, OpenRouter, OpenRouter Free and Ollama Cloud vault keys,
  CodeCompanion groq/openrouter adapters, an `:AIStatus` unmapped-key line and
  a `:checkhealth` "AI & vault" section.
- Neovim guards: keymap-conflict and header-consistency tests, the
  `scripts/measure-nvim-startup.py` warm/cold budget (baseline JSON) and the
  `nvim.yml` workflow (integration + startup budget, weekly schedule, macOS).
- `just nvim-integration`, `just nvim-startup`.
- Neovim optional power plugins: `undotree`, `marks.nvim` and `octo.nvim`
  (gated by the `dev` feature); lock 105 → 108.
- Tmux audit (`docs/TMUX-AUDIT.md`, 9.4/10) and a full-config load test;
  per-surface scorecard now includes Ghostty, WezTerm and tmux.
- OrbStack 2.2.5 reinstalled and configured (docs/ORBSTACK-AUDIT.md,
  9.6/10): scripts/orbstack-config.sh, just orbstack-config, ~/.orbstack/bin
  ahead of the mise shims, tests/orbstack.bats.
- Starship powerline options: DOTFILES_STARSHIP_PALETTE (catppuccin_mocha,
  catppuccin_macchiato, catppuccin_frappe, catppuccin_latte, tokyonight) and
  DOTFILES_STARSHIP_SEPARATOR (slant, powerline, round) via themes/starship-render.sh.
- `dotfiles-aliases` lists the 297 aliases and 266 zsh/fish functions with
  their descriptions (all aliases now carry one); zsh completion + tests.
- Topgrade updates the Mason tools (`08 - Mason tools update`); the
  mason-tool-installer ensure_installed list now reuses the 56 merged tools.
- `dot theme powerline [palette] [separator]` and `dot theme palette|separator`:
  the wrapper now resolves through the selector, so DOTFILES_STARSHIP_PALETTE and
  DOTFILES_STARSHIP_SEPARATOR are honoured (they were reset by `dot theme`).
- Starship separator glyphs fixed: powerline now uses the hard  divider and
  round the hard  divider (the / soft glyphs left a gap between coloured
  segments); caps are / for every style.
- Starship powerline: six contrasting palettes added (gruvbox_material, nord,
  rose_pine, kanagawa, everforest, solarized_osaka) from the Ghostty palette
  set — the Catppuccin dark flavours and Tokyo Night are all pastel-on-dark.
- Starship powerline spacing: every segment format now starts with a space
  (shell, directory, git branch, language versions, …) so the text no longer
  touches the separator.
- Starship powerline: optional blocks are Starship conditional groups (separator,
  trailing space and cap inside), so empty blocks no longer leave orphan
  separators; shell, directory and the block ends get a trailing space.
- Starship powerline: the optional modules (git, languages, duration, …) now
  share the directory block's peach background — conditional groups left a
  mid-line cap with two optional blocks and no cap when none showed.
- Shell completion: fish dot theme palette/separator works again (carapace
  erased the dotfiles completions; they are restored after the carapace init)
  and fish/bash/Nushell/PowerShell now complete the theme actions, palettes
  and separators.
- PowerShell/fish tool-init caches are invalidated when a mise shim is newer
  than the cache (mtime check like zsh); a starship upgrade no longer leaves
  the cached init pointing at the removed version.
- dot-secrets: the zsh/fish/bash wrapper reloads the vault variables into the
  current shell after a successful unlock/edit (no manual eval); the unlock
  hint is suppressed when the wrapper auto-exports.
- Starship powerline: conditional separators inside the peach block before the
  git, docker/kubernetes/nix, language and duration groups.
- Starship powerline: those separators use the section accent colour (green,
  teal, blue, subtext1) instead of base, which looked black on peach.
- Starship powerline: the directory block is green and the git block blue (the
  separator colours they match); the rest stays peach, the trailing space
  moved into each optional group.
- Starship powerline: separators and the closing cap use fg:prev_bg, so they
  follow the colour of the last rendered block (green after directory, blue
  after git, peach after the optional groups).

### Changed

- Neovim: snacks picker/terminal/notifier disabled — telescope, toggleterm
  and noice are the single picker, terminal and notifier; lazyvim.json is no
  longer tracked; lock 97 → 105 plugins (8 dev-language plugins).
- Neovim docs: feature matrix, profiles/namespaces, LazyVim shim and cache
  trade-offs; the global scorecard is refreshed.

### Fixed

- Neovim integration test: cwd-independent, restores the lock after
  `lazy.install()` (which dropped LazyVim extras), lazygit on CI.
- Fish BTC test neutralises the dot-secrets cache so an unlocked vault no
  longer overrides BTC_PREFIX.

## 2026-12-27

### Added

- Fish: tmux helpers (tks, tssh, mssh, tmuxp-init/save/edit); Lot 5 (long
  aliases as functions, complex aliases, native local.env) and Lot 6 (the zsh
  helper library port, completions and key bindings).
- Bash: the 22 complex aliases as functions.
- Nushell/PowerShell parity: complex aliases + 28 helpers each; the extended
  helper library (docker, kubernetes, network, file-ops, system, git, archive,
  navigation — 47 functions each); power-user + tmux helpers; last gaps
  (update orchestrators, command-not-found hooks, key bindings, ssh-host
  completion).
- Fish: BTC toolkit (`$BTC_PREFIX-*` dynamic commands).
- Neovim 9.5: feature model (host-profile features gate AI, devops, data),
  dot-secrets AI keys (session-cache fast path, async CLI fallback,
  CodeCompanion), startup optimizations (≈50 ms warm).

### Changed

- Neovim documentation: all 197 Lua files carry the canonical Luadoc header,
  `@see` references repaired, NVIM.md restructured (Architecture, Startup
  performance, Documentation standards, scorecard 9.5).
- Lock 97 plugins (codecompanion, vim-dadbod ×3, rainbow_csv added).

### Fixed

- Neovim: the deprecated `vim.validate` call loaded `vim.health` at startup.

## 2026-12-24

### Added

- YubiKey 5C NFC hardware identity runbook (`docs/YUBIKEY.md`) and
  `just yubikey-status` / doctor check.
- FreeBSD pkg-only bootstrap clean-room (bootstrap + doctor green).
- WSL job runs the full `just check` inside a real WSL distribution.
- Windows native support: `install.ps1`, winget manifest, profile loader,
  clean-room job, windows-x64 lock entries, full PowerShell profile load test.
- FreeBSD / OpenBSD / NetBSD support (detection, manifests, installers, VMs).
- Versions snapshot reference, `just versions-diff`, `just versions-age`.
- Update-review workflow, Dependabot (grouped), arm64 CI job, macOS capacity
  auto-retry, `CONTRIBUTING.md`, `SECURITY.md`, this changelog.
- platform-module doctor check; versions-age doctor warning.

### Changed

- `bootstrap.sh --fast` idempotent path; `just drift`; `just stale-report` /
  `stale-clean`; `just backup-local` / `restore-local`; `dot update`.

### Fixed

- LazyVim `lazyvim.json` drift is ignored by chezmoi (prettier conflict).
- Various BSD/Windows/WSL first-run fixes.
