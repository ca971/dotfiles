# ═══════════════════════════════════════════════════════════════════════════
# @file        justfile
# @description Repository task recipes for validation, generation, and
#              applying the dotfiles.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         README.md, docs/ARCHITECTURE.md
# ═══════════════════════════════════════════════════════════════════════════

set shell := ["bash", "-euo", "pipefail", "-c"]

default:
  @just --list

bootstrap:
  ./bootstrap.sh

plan:
  @if [ "${DOTFILES_SKIP_ENCRYPTED:-0}" != "1" ] && [ -f "$HOME/.config/age/dotfiles-yubikey.txt" ]; then \
    sh scripts/run-chezmoi.sh --source . diff; \
  else \
    printf '%s\n' 'chezmoi: encrypted targets skipped (missing age identity or DOTFILES_SKIP_ENCRYPTED=1); showing non-encrypted targets only' >&2; \
    sh scripts/run-chezmoi.sh --source . diff --exclude encrypted; \
  fi

apply:
  sh scripts/run-chezmoi.sh --source . apply
  sh scripts/init-local-overrides.sh

sync:
  bin/dotfiles-sync.sh

restore-age-identity *args:
  scripts/restore-age-identity.sh {{args}}

apps-import-mas *args:
  scripts/import-mas-apps.sh {{args}}

dev-init *args:
  scripts/dev-env-init.sh {{args}}

packages:
  bash scripts/install-system-packages.sh
  bash scripts/install-flatpak-apps.sh
  bash scripts/install-pcloud-desktop.sh
  mise exec -- bash scripts/install-uv-tools.sh
  bash scripts/install-bun-tools.sh

bun-tools:
  bash scripts/install-bun-tools.sh

install-nix:
  bash scripts/install-nix.sh
  bash scripts/install-nix-trust.sh

install-nix-trust:
  bash scripts/install-nix-trust.sh

install-pcloud:
  bash scripts/install-pcloud-desktop.sh

install-flatpak-apps:
  bash scripts/install-flatpak-apps.sh

install-hermes:
  bash scripts/install-hermes-agent.sh

check: lint docs-check test nvim-check terminal-check herdr-check smoke

lint:
  find . -path ./.git -prune -o -name '*.sh' -print0 | xargs -0 shellcheck -S warning -x
  shellcheck -S warning -x home/dot_config/git/hooks/_lib.sh home/dot_config/git/hooks/executable_* home/dot_config/mise/tasks/executable_* home/dot_local/bin/executable_git-cheatsheet home/dot_local/bin/executable_pathshow home/dot_local/bin/executable_git-hooks home/dot_local/bin/executable_git-confirm home/dot_local/bin/executable_git-signing-doctor home/dot_local/bin/executable_git-signing-load home/dot_local/bin/executable_dotfiles-cheatsheet home/dot_local/bin/executable_dot
  find . -path ./.git -prune -o -name '*.sh' -print0 | xargs -0 shfmt -d -i 2 -ci

docs-check:
  sh scripts/run-python.sh scripts/validate-docs.py

audit-local:
  sh scripts/audit-local-permissions.sh

local-init:
  sh scripts/init-local-overrides.sh

local-validate:
  sh scripts/validate-local-overrides.sh

backup-ai:
  bin/backup-ai-memory.sh

backup-ai-prune *args:
  bin/backup-ai-memory.sh prune {{args}}

backup-ai-status:
  bin/backup-ai-memory.sh status

backup-ai-list:
  bin/backup-ai-memory.sh list

backup-ai-schedule *args:
  scripts/install-backup-schedule.sh {{args}}

restore-ai *args:
  bin/backup-ai-memory.sh restore {{args}}

backup-local *args:
  bin/backup-local-overrides.sh {{args}}

restore-local *args:
  bin/restore-local-overrides.sh {{args}}

restore-local-drill:
  bin/restore-local-overrides.sh --drill

backup-local-prune *args:
  bin/prune-local-backups.sh {{args}}

backup-local-prune-schedule *args:
  scripts/install-backup-prune-schedule.sh {{args}}

backup-local-schedule *args:
  scripts/install-local-backup-schedule.sh {{args}}

backup-drill *args:
  bin/backup-drill.sh {{args}}

backup-drill-schedule *args:
  scripts/install-backup-drill-schedule.sh {{args}}

backup-health *args:
  sh scripts/run-python.sh scripts/backup-health.py {{args}}

recover *args:
  bin/recover.sh {{args}}

recovery-drill *args:
  bin/recovery-drill.sh {{args}}

security-rotation-check *args:
  sh scripts/run-python.sh scripts/security-rotation-check.py {{args}}

release *args:
  scripts/release.sh {{args}}

startup:
  mise exec -- python scripts/measure-shell-startup.py

profile-shell:
  bash scripts/profile-shell.sh

startup-zsh:
  mise exec -- python scripts/measure-shell-startup.py --shells zsh

security-history:
  mise exec -- gitleaks git . --no-banner --redact --log-opts="--all"

sbom:
  mise exec -- syft dir:. --exclude './.git' --exclude './local' -o cyclonedx-json=dotfiles-sbom.cdx.json

security: security-history lint-actions
  mise exec -- trivy fs --exit-code 1 --no-progress --scanners secret --skip-dirs .git --skip-dirs local .

lint-actions:
  mise exec -- actionlint
  mise exec -- zizmor .github/workflows

# Inside WSL parallel bats stalls (both rush and GNU parallel), so run serially
# there. Elsewhere GNU parallel is preferred when available, with rush as the
# fallback on CI runners that lack it.
test:
  mise exec -- bash -c 'jobs="${BATS_JOBS:-4}"; if grep -qi microsoft /proc/version 2>/dev/null; then exec bats tests --print-output-on-failure; elif command -v parallel >/dev/null 2>&1 && parallel --version 2>/dev/null | grep -q "GNU parallel"; then exec bats tests --print-output-on-failure --jobs "$jobs" --parallel-binary-name parallel; elif command -v rush >/dev/null 2>&1; then exec bats tests --print-output-on-failure --jobs "$jobs" --parallel-binary-name rush; else exec bats tests --print-output-on-failure; fi'

nvim-check:
  mise exec -- bash home/dot_config/nvim/tests/run.sh
  mise exec -- stylua --check home/dot_config/nvim/lua/ home/dot_config/nvim/settings.lua home/dot_config/nvim/tests/run.lua home/dot_config/nvim/tests/integration.lua
  @if command -v luacheck >/dev/null; then (cd home/dot_config/nvim && luacheck init.lua settings.lua lua tests --no-color --codes); else echo 'luacheck not installed; skipping'; fi

orbstack-config *args:
  bash scripts/orbstack-config.sh {{args}}

nvim-integration:
  mise exec -- bash home/dot_config/nvim/tests/integration.sh

nvim-startup:
  mise exec -- python scripts/measure-nvim-startup.py

terminal-check:
  mise exec -- stylua --check home/dot_config/wezterm
  @if command -v luacheck >/dev/null; then (cd home/dot_config/wezterm && luacheck . --no-color --no-max-line-length --globals wezterm --only 0 --no-unused); else echo 'luacheck not installed; skipping'; fi
  @if command -v ghostty >/dev/null; then (cd home/dot_config/ghostty && ghostty +validate-config --config-file=config); elif [ -x /Applications/Ghostty.app/Contents/MacOS/ghostty ]; then (cd home/dot_config/ghostty && /Applications/Ghostty.app/Contents/MacOS/ghostty +validate-config --config-file=config); else echo 'ghostty CLI not installed; skipping config validation'; fi
  @if command -v wezterm >/dev/null; then (cd home/dot_config/wezterm && WEZTERM_LOG=error wezterm --config-file wezterm.lua show-keys >/dev/null); else echo 'wezterm CLI not installed; skipping config validation'; fi

herdr-check:
  HERDR_CONFIG_PATH="${PWD}/home/dot_config/herdr/config.toml" mise exec -- herdr config check

smoke:
  @if [ -r "$HOME/.config/zsh/.zshrc" ]; then mise exec -- python scripts/smoke-interactive-zsh.py; else echo 'smoke: zsh config not deployed; skipping interactive zsh smoke'; fi
  mise exec -- bash home/dot_config/nvim/tests/smoke.sh

cheatsheet:
  "$HOME/.local/bin/dotfiles-cheatsheet"

drift:
  bash scripts/drift-report.sh

outdated:
  mise outdated

versions-snapshot:
  bash scripts/versions-snapshot.sh > manifests/versions.snapshot.txt

platform-lock:
  bash scripts/versions-snapshot.sh > manifests/versions.snapshot.txt
  sh scripts/run-python.sh scripts/platform-lock.py --snapshot manifests/versions.snapshot.txt --output manifests/platform-lock.json

platform-lock-check:
  sh scripts/run-python.sh scripts/platform-lock.py --live --check --output manifests/platform-lock.json

versions-diff:
  @bash -c 'diff -u manifests/versions.snapshot.txt <(bash scripts/versions-snapshot.sh) || true'

versions-age:
  bash scripts/versions-age.sh

yubikey-status:
  bash scripts/yubikey-status.sh

sshd-hardening:
  bash scripts/sshd-hardening.sh --enable

stale-report:
  bash scripts/stale-state-report.sh

stale-clean *args:
  bash scripts/stale-clean.sh {{args}}

lock-check:
  @case "$(uname -s)" in \
    FreeBSD | OpenBSD | NetBSD) echo 'lock-check: skipped on BSD (mise lock has no BSD platforms)' ;; \
    *) MISE_CONFIG_DIR="${PWD}/home/dot_config/mise" mise lock --global --check && mise lock --check && mise exec -- uv lock --check ;; \
  esac

doctor: lock-check
  sh -n bootstrap.sh
  sh scripts/audit-local-permissions.sh
  sh scripts/validate-local-overrides.sh
  @if [ "$(uname -s)" = "Darwin" ] && [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ]; then brew bundle check --file=manifests/Brewfile; fi
  sh scripts/run-python.sh scripts/generate.py --check
  sh scripts/run-python.sh scripts/validate-docs.py
  @if [ "${DOTFILES_SKIP_ENCRYPTED:-0}" != "1" ] && [ -f "$HOME/.config/age/dotfiles-yubikey.txt" ]; then \
    sh scripts/run-chezmoi.sh --source . verify; \
  else \
    printf '%s\n' 'chezmoi: encrypted targets skipped (missing age identity or DOTFILES_SKIP_ENCRYPTED=1); verifying non-encrypted targets only' >&2; \
    sh scripts/run-chezmoi.sh --source . verify --exclude encrypted; \
  fi
  bash scripts/versions-age.sh
  bash scripts/platform-module-check.sh
  bash scripts/yubikey-status.sh
  sh scripts/run-python.sh scripts/backup-health.py --warn-only --check-timers
  sh scripts/run-python.sh scripts/security-rotation-check.py --warn-only
  "$HOME/.local/bin/git-hooks" --check
  "$HOME/.local/bin/git-signing-doctor" --if-configured --agent

generate:
  sh scripts/run-python.sh scripts/generate.py
