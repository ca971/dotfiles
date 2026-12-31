<!--
@file        docs/SCORECARD.md
@description Weighted quality scorecard for dotfiles v3 across platforms.
@author      ca971
@license     MIT
@since       2026-12-23
@see         docs/AUDIT-2026-12-31.md, docs/AUDIT.md, docs/PLATFORMS.md
-->

# Quality scorecard — 2026-12-31

Self-assessment with a weighted rubric. Scores are 0–10 and every score cites
the evidence that backs it. The target is a weighted total of at least
**9.7/10**; the full domain-by-domain audit, weaknesses and prioritised
recommendations are in [AUDIT-2026-12-31.md](AUDIT-2026-12-31.md).

## Weighted result

| #   | Criterion                           |  Weight | Score |     Weighted |
| --- | ----------------------------------- | ------: | ----: | -----------: |
| 1   | Cross-platform coverage and parity  |      15 |   9.7 |        1.455 |
| 2   | Reproducibility and supply chain    |      15 |   9.6 |         1.44 |
| 3   | Security and secrets                |      15 |   9.7 |        1.455 |
| 4   | Testing and CI                      |      15 |   9.8 |         1.47 |
| 5   | Documentation and SSOT              |      10 |   9.8 |         0.98 |
| 6   | Onboarding and bootstrap            |      10 |   9.7 |         0.97 |
| 7   | Operations (update, backup, doctor) |      10 |   9.7 |         0.97 |
| 8   | Performance                         |       5 |   9.4 |         0.47 |
| 9   | Architecture and maintainability    |       5 |   9.8 |         0.49 |
|     | **Weighted total**                  | **100** |       | **9.7 / 10** |

## Evidence

### 1. Cross-platform coverage and parity — 9.7

- macOS and Linux: full bootstrap, clean-room workflows, package manifests,
  shell parity (zsh, bash, fish, nushell, PowerShell), Ghostty/WezTerm fonts
  and local overrides working on all shells.
- FreeBSD, OpenBSD, NetBSD: platform detection, modules, manifests, installer
  branches, VM CI including a real manifest installation (`bsd.yml`).
- Windows native: `install.ps1`, winget and Scoop JSON manifests, profile
  loader and `windows.yml` (parse + manifest + loader functional test + a
  clean-room job that runs `install.ps1` in a disposable profile and loads the
  full profile through `$PROFILE`).
- WSL: validated for real — `wsl.yml` runs Ubuntu in WSL on `windows-latest`
  and passes the full `just check` (last PR #153: 19 min 35 s); the selector
  renders the `-wsl` Windows-logo variant.
- `mise.lock` carries windows-x64 entries, so locked mode works on Windows.
- Gap: BSD has no full `bootstrap.sh` clean-room (mise lock has no BSD
  platforms — the lock command only supports linux, macos, windows, android).

### 2. Reproducibility and supply chain — 9.6

- `mise.lock` (linux/macos/windows) + `uv-tools.txt` pins, generated
  manifests, checksum-pinned prerequisite installer, commit-SHA-pinned
  Actions, digest-pinned container images, `just drift` report, runner images
  pinned (`ubuntu-24.04`, `macos-15`), weekly `update-review.yml`, `just
  lock-check` and `just lint-actions` (zizmor: no findings).
- Generated outputs are guarded by `scripts/generate.py --check`; the new
  shared terminal font spec and docs scorecard are generated/validated.
- Gap: Homebrew, Mac App Store and VS Code extensions are platform-managed
  inputs (documented, drift report exists). `just drift` still reports three
  global "latest" mise tools behind upstream (biome 2.6.11→2.6.12, hadolint
  2.17.0→2.19.0, tombi 1.12.10→1.12.11); the versions snapshot is refreshed
  periodically.

### 3. Security and secrets — 9.7

- age-encrypted chezmoi sources and backups, GPG/SSH hardening, single
  ssh-agent, daily permission sweep, `mktemp -d` secure temp dir, private
  history backups, `just security-history` (gitleaks: no leaks), Trivy,
  `just lint-actions`.
- Machine-local overrides are now only in gitignored `~/dotfiles/local`
  (700 directories, 600 files, recursive audit); no tracked WezTerm/Ghostty
  local overrides; `dot local` and the run-onchange migration clean legacy
  copies.
- `DOTFILES_SKIP_ENCRYPTED=1` lets `plan`/`doctor` run non-interactively
  without the YubiKey PIN while still verifying all non-encrypted targets.
- Residual: optional `local/wezterm/secrets.lua` is encrypted at rest only via
  the backup (env vars / `dot-secrets` preferred); public repo exposes
  allowed-signer email/public key and app inventory by design.

### 4. Testing and CI — 9.8

- **341 Bats tests** in 36 files, 30 Neovim core tests, `docs-check`,
  `nvim-check`, `nvim-integration`, `terminal-check`, `herdr-check`, smoke
  tests (PTY zsh, nvim), startup budgets with baseline guards for shells and
  Neovim, clean-rooms for macOS and three Linux distributions, three BSD VMs,
  a windows-latest job and WSL full `just check`; `just lock-check`.
- New coverage: `tests/local-overrides.bats` (8 tests: SSOT layout, idempotent
  init, validation failures, recursive permissions, Ghostty/WezTerm loading,
  shared font spec parity, legacy migration, audit scorecard),
  `tests/local-backup.bats` nested-directory backup/restore, `tests/docs.bats`
  (documentation links/counts/scorecard), updated terminal/Starship tests.
- Gaps: terminal/WezTerm/Ghostty tests skip where the binaries are absent
  (clean-room); WSL/ARM64 startup budgets are not enforced on hosted runners.

### 5. Documentation and SSOT — 9.8

- 40+ documents including AUDIT-2026-12-31, AUDIT, PLATFORMS, SCORECARD,
  SSOT, SHELLS, PACKAGE-OWNERSHIP, HYGIENE, AI-REVIEW, LOCAL-OVERRIDES,
  LOCAL-OVERRIDES-AUDIT, TERMINALS, and per-surface audits; `definitions/`
  → `scripts/generate.py` SSOT for env, aliases, PATH, plugins, profiles and
  terminal fonts; `local/` SSOT for machine-local overrides.
- `scripts/validate-docs.py` (run by `just docs-check`, `just check`,
  `doctor` and `tests/docs.bats`) fails on broken internal links, stale test
  counts, missing README docs-table entries or a scorecard below 9.7.
- Gaps: historical `docs/AUDIT.md` (2026-12-18 snapshot) is kept as an audit
  trail; `docs/AI-MEMORY.md` is a symlink to `MEMORY.md` and excluded from the
  README docs-table coverage check.

### 6. Onboarding and bootstrap — 9.7

- One-line `install.sh` for macOS/Linux/BSD; `install.ps1` for native Windows
  (exercised in the Windows clean-room job); `bootstrap.sh --fast`; doctor,
  plan and idempotent re-runs; `dot local init` creates the machine-local
  override skeleton during bootstrap/`just apply` without overwriting files.
- `DOTFILES_SKIP_ENCRYPTED=1` documents and enables non-interactive
  verification when no YubiKey/PIN is available.
- Gaps: restoring the age identity remains a manual Proton Pass step; BSD
  full bootstrap parity is partial (OpenBSD/NetBSD).

### 7. Operations — 9.7

- `dot update`, `dot doctor`, `dot local status|list|path|init|validate|edit|
  backup|restore`, `just doctor`, `just drift`, `just stale-report` /
  `stale-clean`, local and AI backups with restore drills, `versions-age`,
  `versions-snapshot`, `yubikey-status`, `sshd-hardening`.
- Legacy deployed terminal overrides are migrated automatically by a
  run-onchange script (existing SSOT files win; stale duplicates removed).
- Gaps: no automatic backup retention/pruning policy; backup archives
  accumulate by hand (documented in LOCAL-BACKUP.md).

### 8. Performance — 9.4

- zsh startup p50 **135.2 ms**, p95 136.2 ms (budget 150 ms, baseline guard
  136.9 ms / 20% limit 164.2 ms, now −1.2%), measured in clean-room jobs;
  zcompile and cached inits; profile shows `compinit` ~12.8 ms, cached init
  ~10.5 ms, `has` ~10.4 ms, path clean ~7.4 ms.
- Neovim headless startup: warm p50 **50.9 ms** (budget 300 ms), p95
  137.5 ms (budget 900 ms), cold 102.5 ms (budget 500 ms), tracked baseline
  with warm p50/p95 + cold budgets in the Neovim workflow.
- Gaps: zsh startup is close to its 150 ms budget; startup budgets are not
  enforced on WSL/ARM64 hosted runners; no automated performance guard for
  terminal startup.

### 9. Architecture and maintainability — 9.8

- Typed definitions, generated files with `--check` guards, modular zsh core,
  validated Starship themes, docs validator, shared terminal font spec,
  machine-local override SSOT, documented ownership, audit trail with every
  finding resolved or bounded; pre-commit hooks (shellcheck, shfmt, ruff,
  prettier, stylua, luacheck, gitleaks, tombi).
- Gaps: zsh compat layer and generator complexity grow with the number of
  generated surfaces; some historical docs are large.

## Per-surface scores

| Surface         | Score | Evidence |
| --------------- | ----: | --- |
| Fish            | 9.9   | [SHELLS.md](SHELLS.md) |
| Nushell         | 9.8   | [SHELLS.md](SHELLS.md) |
| PowerShell 7    | 9.8   | [SHELLS.md](SHELLS.md) |
| WezTerm         | 9.6   | [WEZTERM-AUDIT.md](WEZTERM-AUDIT.md) |
| OrbStack        | 9.6   | [ORBSTACK-AUDIT.md](ORBSTACK-AUDIT.md) |
| bat             | 9.6   | [BAT-AUDIT.md](BAT-AUDIT.md) |
| btop            | 9.5   | [BTOP-AUDIT.md](BTOP-AUDIT.md) |
| Neovim          | 9.5   | [NVIM.md](NVIM.md) |
| Ghostty         | 9.5   | [GHOSTTY-AUDIT.md](GHOSTTY-AUDIT.md) |
| Starship nerd   | 9.6   | [STARSHIP-NERD-AUDIT.md](STARSHIP-NERD-AUDIT.md) |
| Local overrides | 9.6   | [LOCAL-OVERRIDES-AUDIT.md](LOCAL-OVERRIDES-AUDIT.md) |
| Tmux            | 9.4   | [TMUX-AUDIT.md](TMUX-AUDIT.md) |
| Bash            | 8.5   | [SHELLS.md](SHELLS.md) |

## How to reproduce

```sh
just check        # lint, docs-check, 341 Bats tests, nvim/terminal/herdr checks, smoke
just nvim-check   # 30 Neovim core tests, StyLua, luacheck
just nvim-startup # warm/cold Neovim startup budget
just startup-zsh  # zsh startup budget and baseline guard
just docs-check   # links, counts, README docs coverage, scorecard
just doctor       # health checks (DOTFILES_SKIP_ENCRYPTED=1 without PIN)
just lock-check   # lockfile consistency
just lint-actions # actionlint + zizmor
just security-history # gitleaks history scan
```

CI: `ci.yml`, `macos.yml`, `macos-cleanroom.yml`, `linux-cleanroom.yml`,
`bsd.yml` (FreeBSD, OpenBSD, NetBSD), `windows.yml`, `nvim.yml` (Neovim
integration + startup budget, weekly schedule, macOS), `wsl.yml`.

## Remaining gaps (honest list)

1. BSD: FreeBSD has a pkg-only `bootstrap.sh` clean-room (PR #71); OpenBSD
   (no mise package) and NetBSD (no just/gitleaks) still lack a full
   bootstrap. `mise lock` has no BSD platforms. See `docs/PLATFORMS.md`.
2. Homebrew/MAS/VS Code versions remain platform-managed; global "latest"
   mise tools can drift behind upstream until the next lock refresh.
3. Performance: zsh startup is close to its 150 ms budget; startup budgets
   are not enforced on WSL/ARM64 hosted runners.
4. Backup archives accumulate without automatic retention; the age identity
   restore remains a manual Proton Pass step.
5. Optional `local/wezterm/secrets.lua` is encrypted at rest only via the
   local backup; environment variables / `dot-secrets` are preferred.
