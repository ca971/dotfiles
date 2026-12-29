<!--
@file        docs/SCORECARD.md
@description Weighted quality scorecard for dotfiles v3 across platforms.
@author      ca971
@license     MIT
@since       2026-12-23
@see         docs/AUDIT.md, docs/PLATFORMS.md
-->

# Quality scorecard — 2026-12-28

Self-assessment with a weighted rubric. Scores are 0–10 and every score cites
the evidence that backs it. The target is a weighted total of at least 9/10.

## Weighted result

| #   | Criterion                           |  Weight | Score |     Weighted |
| --- | ----------------------------------- | ------: | ----: | -----------: |
| 1   | Cross-platform coverage and parity  |      15 |   9.7 |        1.455 |
| 2   | Reproducibility and supply chain    |      15 |   9.5 |        1.425 |
| 3   | Security and secrets                |      15 |   9.5 |        1.425 |
| 4   | Testing and CI                      |      15 |   9.7 |        1.455 |
| 5   | Documentation and SSOT              |      10 |   9.5 |         0.95 |
| 6   | Onboarding and bootstrap            |      10 |   9.5 |         0.95 |
| 7   | Operations (update, backup, doctor) |      10 |   9.5 |         0.95 |
| 8   | Performance                         |       5 |   9.0 |         0.45 |
| 9   | Architecture and maintainability    |       5 |   9.5 |        0.475 |
|     | **Weighted total**                  | **100** |       | **9.5 / 10** |

## Evidence

### 1. Cross-platform coverage — 9.7

- macOS and Linux: full bootstrap, clean-room workflows, package manifests,
  shell parity (zsh, bash, fish, nushell, PowerShell).
- FreeBSD, OpenBSD, NetBSD: platform detection, modules, manifests, installer
  branches, VM CI including a real manifest installation (`bsd.yml`).
- Windows native: `install.ps1`, winget manifest, profile loader and
  `windows.yml` (parse + manifest + loader functional test + a clean-room job
  that runs `install.ps1` in a disposable profile and loads the full profile
  through `$PROFILE`).
- WSL: validated for real — `wsl.yml` runs Ubuntu in WSL on `windows-latest`
  and checks the `/proc/version` signature, the zsh `wsl` detection and the
  platform module.
- `mise.lock` carries windows-x64 entries, so locked mode works on Windows.
- Gap: BSD has no full `bootstrap.sh` clean-room (mise lock has no BSD
  platforms — the lock command only supports linux, macos, windows, android).

### 2. Reproducibility and supply chain — 9.5

- `mise.lock` (linux/macos/windows) + `uv-tools.txt` pins, generated
  manifests, checksum-pinned prerequisite installer, commit-SHA-pinned
  Actions, digest-pinned container images, `just drift` report, runner images
  pinned (`ubuntu-24.04`, `macos-15`), weekly `update-review.yml`.
- Gap: Homebrew, Mac App Store and VS Code extensions are platform-managed
  inputs (documented, drift report exists).

### 3. Security and secrets — 9.5

- age-encrypted chezmoi sources and backups, GPG/SSH hardening, single
  ssh-agent, daily permission sweep, `mktemp -d` secure temp dir, private
  history backups, `just security`, Trivy, gitleaks.
- Audit H1–H4, M3, M4 closed; local overrides backed up and drilled.

### 4. Testing and CI — 9.7

- 311 Bats tests, 30 Neovim core tests, nvim/terminal/herdr checks, startup
  budgets with baseline guards for the shells and for Neovim (warm p50/p95 +
  cold), the Neovim integration job (105 locked plugins, `Lazy! load all`,
  checkhealth), smoke tests (PTY zsh, nvim), clean-rooms for macOS and three
  Linux distributions, three BSD VMs, a windows-latest job and `just lock-check`.

### 5. Documentation and SSOT — 9.5

- 30+ documents including AUDIT, PLATFORMS, SCORECARD, SSOT, SHELLS,
  PACKAGE-OWNERSHIP, HYGIENE, AI-REVIEW; `definitions/` → `scripts/generate.py`
  single source of truth for env, aliases, PATH, plugins and manifests.

### 6. Onboarding and bootstrap — 9.5

- One-line `install.sh` for macOS/Linux/BSD; `install.ps1` for native Windows
  (exercised in the Windows clean-room job); `bootstrap.sh --fast`; doctor,
  plan and idempotent re-runs.

### 7. Operations — 9.5

- `dot update`, `just doctor`, local and AI backups with restore drills,
  `just drift`, `just stale-report` / `stale-clean`, rollback guidance.

### 8. Performance — 9.0

- zsh startup p50 ~140 ms with a 150 ms budget, 20 % baseline regression
  guard, measured in clean-room jobs; zcompile and cached inits.
- Neovim headless startup: warm p50 ~49.6 ms (local) / 58.6 ms (CI), p95
  61.2 ms, cold 94.0 ms; tracked baseline with warm p50/p95 + cold budgets
  (150 / 670 / 370 ms, Darwin override) in the Neovim workflow.

### 9. Architecture and maintainability — 9.5

- Typed definitions, generated files with a `--check` guard, modular zsh core,
  documented ownership, audit trail with every finding resolved or bounded.

## Per-surface scores

Component self-assessments maintained in the linked docs; the weighted table
above is the overall project rating. zsh is the reference shell and is not
scored separately.

| Surface       | Score | Evidence                             |
| ------------- | ----: | ------------------------------------ |
| Fish          |   9.9 | [SHELLS.md](SHELLS.md)               |
| Nushell       |   9.8 | [SHELLS.md](SHELLS.md)               |
| PowerShell 7  |   9.8 | [SHELLS.md](SHELLS.md)               |
| WezTerm       |   9.6 | [WEZTERM-AUDIT.md](WEZTERM-AUDIT.md) |
| OrbStack      |   9.6 | [ORBSTACK-AUDIT.md](ORBSTACK-AUDIT.md) |
| bat           |   9.6 | [BAT-AUDIT.md](BAT-AUDIT.md)         |
| btop          |   9.5 | [BTOP-AUDIT.md](BTOP-AUDIT.md)       |
| Neovim        |   9.5 | [NVIM.md](NVIM.md)                   |
| Ghostty       |   9.5 | [GHOSTTY-AUDIT.md](GHOSTTY-AUDIT.md) |
| Tmux          |   9.4 | [TMUX-AUDIT.md](TMUX-AUDIT.md)       |
| Bash          |   8.5 | [SHELLS.md](SHELLS.md)               |

## How to reproduce

```sh
just check        # lint, 311 Bats tests, nvim/terminal/herdr checks, smoke
just nvim-check   # 30 Neovim core tests, StyLua, luacheck
just nvim-startup # warm/cold Neovim startup budget
just doctor       # 13 health checks
just lock-check   # lockfile consistency
```

CI: `ci.yml`, `macos.yml`, `macos-cleanroom.yml`, `linux-cleanroom.yml`,
`bsd.yml` (FreeBSD, OpenBSD, NetBSD), `windows.yml`, `nvim.yml` (Neovim
integration + startup budget, weekly schedule, macOS).

## Remaining gaps (honest list)

1. BSD: FreeBSD has a pkg-only `bootstrap.sh` clean-room (PR #71); OpenBSD
   (no mise package) and NetBSD (no just/gitleaks) still lack a full
   bootstrap. `mise lock` has no BSD platforms. See `docs/PLATFORMS.md`.
2. Homebrew/MAS/VS Code versions remain platform-managed.
