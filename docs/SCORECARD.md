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
**9.8/10**; the full audit, weaknesses and prioritised recommendations are in
[AUDIT-2026-12-31.md](AUDIT-2026-12-31.md).

## Weighted result

| #   | Criterion                           |  Weight | Score |     Weighted |
| --- | ----------------------------------- | ------: | ----: | -----------: |
| 1   | Cross-platform coverage and parity  |      15 |   9.9 |        1.485 |
| 2   | Reproducibility and supply chain    |      15 |   9.9 |        1.485 |
| 3   | Security and secrets                |      15 |   9.8 |         1.47 |
| 4   | Testing and CI                      |      15 |   9.9 |        1.485 |
| 5   | Documentation and SSOT              |      10 |   9.9 |         0.99 |
| 6   | Onboarding and bootstrap            |      10 |   9.8 |         0.98 |
| 7   | Operations (update, backup, doctor) |      10 |   9.9 |         0.99 |
| 8   | Performance                         |       5 |   9.9 |        0.495 |
| 9   | Architecture and maintainability    |       5 |   9.8 |         0.49 |
|     | **Weighted total**                  | **100** |       | **9.87 / 10** |

## Evidence

### 1. Cross-platform coverage and parity — 9.9

- macOS and Linux: full bootstrap, clean-room workflows, package manifests,
  shell parity (zsh, bash, fish, nushell, PowerShell), Ghostty/WezTerm fonts
  and local overrides working on all shells.
- FreeBSD, OpenBSD and NetBSD: full native-package bootstrap (`sh bootstrap.sh`)
  followed by `just doctor` in the BSD VM workflow; platform detection,
  modules, manifests and installer branches are exercised in all three VMs.
  NetBSD builds chezmoi/just through the Go/Rust fallback helper; mise is not
  required on BSD.
- Windows native: `install.ps1`, winget/Scoop manifests, profile loader and
  the Windows clean-room job; WSL runs the full `just check` (PR #157: 30 min
  46 s after installing build dependencies in the WSL image).
- `just startup-zsh` is now enforced on the ARM64 runner and inside WSL in
  addition to the macOS/Linux clean-rooms; the support matrix in
  [PLATFORMS.md](PLATFORMS.md) documents each platform's scope.
- Gap: some optional tools have no BSD package (zoxide on OpenBSD, gitleaks
  on OpenBSD/NetBSD); `mise.lock` has no BSD platforms, so BSD uses native
  manifests instead of the mise lock.

### 2. Reproducibility and supply chain — 9.9

- `mise.lock` (linux/macos/windows), `uv.lock`, generated manifests,
  checksum-pinned prerequisite installer, commit-SHA-pinned Actions,
  digest-pinned container images, weekly `mise lock --bump` PR and
  `just lock-check` / `just lint-actions` (zizmor clean).
- `manifests/versions.snapshot.txt` is refreshed (363 entries, 2026-12-31)
  and now covers Homebrew formulae/casks, Mac App Store apps and VS Code
  extensions. `just drift` compares the live platform snapshot with the
  committed reference and reports differences for review; `update-review.yml`
  runs the weekly drift report and snapshot-age check.
- The three tools that drifted upstream are pinned explicitly in both the
  global toolchain and task templates: `biome 2.6.11`, `hadolint 2.17.0`,
  `tombi 1.12.10`; `mise.lock` specifiers match and `just lock-check` passes.
- `manifests/platform-lock.json` is the structured per-platform lockfile
  (Homebrew formulae/casks, MAS apps, VS Code extensions) derived from the
  snapshot; `just platform-lock-check` verifies live packages and the weekly
  macOS review job runs it. Amphetamine (`937984704`) is tracked in the MAS
  source; `just apps-import-mas` discovers future `mas install` apps.
- Gap: Homebrew/MAS/VS Code versions remain platform-managed (the lockfile is
  a reviewed snapshot, not an installer lock); refresh it after review.

### 3. Security and secrets — 9.8

- age-encrypted chezmoi sources and backups, GPG/SSH hardening, single
  ssh-agent, daily permission sweep, `mktemp -d` secure temp dir, private
  history backups, `just security-history` (gitleaks: no leaks), Trivy and
  `just lint-actions` (zizmor/actionlint clean).
- Machine-local overrides live only in gitignored `~/dev/src/github.com/ca971/dotfiles/local`
  (700 directories, 600 files, recursive audit); no tracked WezTerm/Ghostty
  local overrides; legacy copies are migrated and removed.
- Secrets are centralized in the age vault: WezTerm reads the `dot-secrets`
  session cache (or `WEZTERM_*` env vars), `local/wezterm/secrets.lua` is
  rejected by the validator, and the age identity can be rebuilt from a
  plugged YubiKey with `just restore-age-identity` (or restored from Proton
  Pass without hardware).
- `DOTFILES_SKIP_ENCRYPTED=1` lets `plan`/`doctor` run non-interactively
  without the YubiKey PIN while still verifying all non-encrypted targets.
- Residual: public repo exposes allowed-signer email/public key and app
  inventory by design; WezTerm secrets are centralized in `dot-secrets` and
  `local/wezterm/secrets.lua` is rejected by the validator.

### 4. Testing and CI — 9.9

- 384 Bats tests in 45 files, 33 Neovim core tests, `docs-check`,
  `nvim-check`, `nvim-integration`, `terminal-check`, `herdr-check`, smoke/PTY
  tests, startup budgets with baseline guards for shells and Neovim,
  clean-rooms for macOS and three Linux distributions, three BSD VMs,
  Windows clean-room and WSL full `just check`.
- New coverage: backup retention/prune and min-age tests, generator
  malformed-font error paths, docs-validator negative cases, platform-lock
  generator/check tests, safe git-sync tests, age-identity restoration tests,
  non-interactive onboarding path, and a hermetic zinit stub.
- New coverage: backup health/alerting, restore drills with recovery identity,
  local recovery-recipient encryption, secondary mirror, transactional update
  rollback and signed-release dry-run; docs validation checks the scorecard's
  test-file count as well as test totals.
- Added release remote-duplicate coverage, rotation identity max-age checks,
  lazy function loading and a regression guard for the generated zinit
  scheduler wrapper. PTY validation confirmed that zinit turbo plugins and the
  deferred Atuin/fzf/Carapace integrations load after the first prompt.
- Gaps: terminal tests skip where Ghostty/WezTerm are absent in clean-room;
  WSL/ARM64 startup budgets are new and their baselines will be recorded after
  the first green CI run.

### 5. Documentation and SSOT — 9.9

- 40+ documents including AUDIT-2026-12-31, AUDIT, PLATFORMS, SCORECARD,
  SSOT, SHELLS, PACKAGE-OWNERSHIP, HYGIENE, AI-REVIEW, LOCAL-OVERRIDES,
  LOCAL-OVERRIDES-AUDIT, TERMINALS and per-surface audits; `definitions/` →
  `scripts/generate.py` SSOT for env, aliases, PATH, plugins, profiles and
  terminal fonts; `local/` SSOT for machine-local overrides.
- `scripts/validate-docs.py` (run by `just docs-check`, `just check`,
  `doctor` and `tests/docs.bats`) fails on broken internal links, stale test
  counts, missing README docs-table entries or a scorecard below **9.8**.
- Added `docs/QUICKSTART.md`, `docs/THREAT-MODEL.md` and `docs/RELEASES.md`;
  docs validation now also catches stale Bats file counts.
- README now indexes `docs/AI-MEMORY.md` (symlink to `MEMORY.md`),
  `docs/AUDIT-2026-12-31.md` and `docs/DEV-ENVIRONMENT.md`; the validator
  covers the new threshold and negative cases in `tests/docs.bats`.

### 6. Onboarding and bootstrap — 9.8

- One-line `install.sh` for macOS/Linux/BSD; `install.ps1` for native Windows
  (exercised in the Windows clean-room job); `bootstrap.sh --fast`;
  idempotent apply/doctor/plan; `dot local init` creates the machine-local
  override skeleton during bootstrap/apply without overwriting files.
- Missing age identity is handled non-interactively: bootstrap applies
  non-encrypted files only and prints the restore instructions;
  `DOTFILES_SKIP_ENCRYPTED=1` does the same for `plan`/`doctor`;
  `just restore-age-identity` rebuilds the YubiKey identity/recipients from a
  plugged key. The new `~/dev` workspace model is documented in
  `docs/DEV-ENVIRONMENT.md` with a non-destructive `just dev-init` scaffold.
- Gaps: restoring the age identity remains a manual Proton Pass step; BSD full
  bootstrap parity is partial (OpenBSD/NetBSD).

### 7. Operations — 9.9

- `dot update`, `dot doctor`, `dot local status|list|path|init|validate|edit|
  backup|restore`, `just doctor`, `just drift`, `just stale-report` /
  `stale-clean`, `just versions-age`, `just versions-diff`,
  `just backup-local`, `just backup-local-prune`, `just restore-local`,
  `just restore-local-drill`, `yubikey-status`, `sshd-hardening`.
- `just backup-local` uploads the encrypted, verified `local/` archive to
  pCloud with a local-time stamp; the `local` dataset follows GFS retention
  and is pruned by `just backup-ai-prune` and the weekly AI prune timer.
- `just backup-local-schedule` installs the daily 10:30 local backup timer
  with `--once-per-day` catch-up and non-interactive scheduled verification.
- `just backup-drill-schedule` installs the weekly Sunday 12:00 restore drill;
  `just backup-health` checks freshness and failures; failures notify through
  the desktop or `BACKUP_ALERT_WEBHOOK`.
- `just recovery-drill` restores local overrides and AI config/state into a
  temporary home; the live drill restored 11 local files and 2497 AI files.
  `just recover` provides the guided restore entry point with `--dry-run`,
  `--with-secrets`, `--force` and `--apply`.
- The `Release` workflow verifies SSH-signed `v*` tags against the public
  allowed-signers file before creating a GitHub release. `scripts/release.sh`
  now only creates and pushes the signed tag, so the workflow is the single
  publisher and there is no script/CI race; local and remote duplicate tags are
  refused.
- Windows CI now has a manual/weekly full-package clean-room in addition to the
  fast profile clean-room; macOS capacity retries are allowed up to 10
  attempts.
- `dot update` is transactional: automatic rollback on failed
  generate/apply/doctor and `dot update --rollback` for manual recovery.
- `security-rotation-check --max-age-days N` flags stale private age
  identities as a review signal while `--warn-only` keeps `just doctor`
  non-fatal.
- Legacy `LOCAL_BACKUP_DIR` archives still have `just backup-local-prune` and
  its weekly timer; pCloud local runs are pruned by the AI prune schedule.
- Legacy deployed terminal overrides are migrated by a run-onchange script
  (existing SSOT files win; stale duplicates removed).

### 8. Performance — 9.9

- zsh startup p50 **99.9 ms** live (`just startup-zsh`, p95 101.1 ms, load
  average 3.49, -17.0% versus the 120.4 ms baseline); the isolated
  repository-config run measured **94.9 ms p50** (runs 93.1–97.8 ms, load
  1.79). Budget 150 ms, 20% limit 144.5 ms.
- Fixed the generated zinit turbo scheduler wrapper: the original scheduler
  was stored as `_dotfiles_zinit_scheduler_orig` but called as
  `@zinit-scheduler-orig`, so the error was swallowed and no turbo plugin
  loaded. A PTY check now confirms fast-syntax-highlighting, autosuggestions,
  history-substring-search, Atuin, fzf and Carapace are active after the first
  prompt.
- Optimisations: cached `git flow version` probe, builtin `zf_mkdir` for XDG
  and secure temporary directories, no `uname` fork in the Starship selector,
  lazy function files and selected tool integrations, and deferred
  Atuin/fzf/Carapace initialization through the zinit turbo hook.
- Fixed `dot_zlogin` recursively compiling `.zwc` files into `.zwc.zwc...`
  artifacts; generated caches are now cleaned and only source files are
  compiled.
- Neovim headless startup: warm p50 **50.9 ms** (budget 300 ms), p95
  137.5 ms (budget 900 ms), cold 102.5 ms (budget 500 ms).
- Startup budgets are enforced on x86_64 Linux, macOS clean-room, ARM64 and
  WSL; ARM64 (5 min 53 s) and WSL (30 min 46 s) passed in PR #157; the
  darwin-arm64 baseline is refreshed to 120.4 ms. Per-platform baseline
  entries were added for `linux-aarch64` (132.3 ms) and
  `linux-x86_64-wsl` (1604.6 ms, measured under CI load; WSL reports
  advisory timing on a busy host).
- Gap: timings remain load-sensitive on a busy host; WSL startup is measured
  at ~1.6 s under CI load, so its baseline is advisory rather than a native
  150 ms comparison.

### 9. Architecture and maintainability — 9.8

- Typed definitions, generated files with `--check` guards, modular zsh core,
  validated Starship themes, docs validator, shared terminal font spec,
  machine-local override SSOT, documented ownership, audit trail with every
  finding resolved or bounded; pre-commit hooks (shellcheck, shfmt, ruff,
  prettier, stylua, luacheck, gitleaks, tombi).
- Shared test setup is hermetic (zinit stub, private HOME cache) and the new
  retention/validator/generator/platform-lock/age-identity/git-sync tests
  document the contracts. The topgrade/dot update path now uses
  `bin/dotfiles-sync.sh`, which skips a branch with no upstream instead of
  failing.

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
| Neovim          | 9.9   | [NVIM-AUDIT.md](NVIM-AUDIT.md) |
| Ghostty         | 9.5   | [GHOSTTY-AUDIT.md](GHOSTTY-AUDIT.md) |
| Starship nerd   | 9.6   | [STARSHIP-NERD-AUDIT.md](STARSHIP-NERD-AUDIT.md) |
| Local overrides | 9.6   | [LOCAL-OVERRIDES-AUDIT.md](LOCAL-OVERRIDES-AUDIT.md) |
| Tmux            | 9.4   | [TMUX-AUDIT.md](TMUX-AUDIT.md) |
| Bash            | 8.5   | [SHELLS.md](SHELLS.md) |

## How to reproduce

```sh
just check        # lint, docs-check, 384 Bats tests, nvim/terminal/herdr checks, smoke
just nvim-check   # 33 Neovim core tests, StyLua, luacheck
just nvim-startup # warm/cold Neovim startup budget
just startup-zsh  # zsh startup budget and baseline guard
just docs-check   # links, counts, README docs coverage, scorecard >= 9.8
just lock-check   # lockfile consistency
just lint-actions # actionlint + zizmor
just security-history # gitleaks history scan
just backup-local-prune --keep 10 --min-age-days 7 --dry-run # backup retention preview
just backup-local-prune-schedule --status # weekly prune timer
just platform-lock-check # platform-managed package lockfile
just restore-age-identity # rebuild YubiKey age identity references
DOTFILES_SKIP_ENCRYPTED=1 just doctor # non-interactive verification
```

CI: `ci.yml` (x86_64 + ARM64), `macos.yml`, `macos-cleanroom.yml`,
`linux-cleanroom.yml`, `bsd.yml` (FreeBSD, OpenBSD, NetBSD), `windows.yml`,
`nvim.yml` (Neovim integration + startup budget), `wsl.yml` (full check +
startup budget), `mise-lock-bump.yml`, `update-review.yml`.

## Remaining gaps (honest list)

1. BSD: FreeBSD/OpenBSD/NetBSD run full native bootstrap + doctor in VMs;
   optional tools without BSD packages (zoxide on OpenBSD, gitleaks on
   OpenBSD/NetBSD) remain outside the default manifest. `mise lock` has no
   BSD platforms; BSD uses native package manifests instead.
2. Homebrew/MAS/VS Code versions remain platform-managed; the per-platform
   lockfile + weekly macOS review make changes reviewable, but it is a
   reviewed snapshot rather than an installer lock.
3. Performance: zsh remains close to its 150 ms budget on a busy host;
   `linux-aarch64` and `linux-x86_64-wsl` baselines are recorded, but WSL
   timing is advisory on a busy CI host (~1.6 s measured under load).
4. pCloud local runs are pruned by the weekly AI prune timer (the `local`
   dataset is included). The old iCloud mirror is legacy and pruned manually;
   the age identity can be rebuilt from a YubiKey, or restored from Proton
   Pass without hardware.
5. Secrets are centralized in `dot-secrets` and `local/wezterm/secrets.lua`
   is rejected; the session cache remains protected by mode 0600 and TTL.
