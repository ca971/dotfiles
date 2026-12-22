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
  @if [ -f "$HOME/.config/age/dotfiles-pq.txt" ]; then \
    mise exec -- chezmoi --source . diff; \
  else \
    printf '%s\n' 'chezmoi: age identity missing; showing non-encrypted targets only' >&2; \
    mise exec -- chezmoi --source . diff --exclude encrypted; \
  fi

apply:
  mise exec -- chezmoi --source . apply

packages:
  bash scripts/install-system-packages.sh
  bash scripts/install-flatpak-apps.sh
  bash scripts/install-pcloud-desktop.sh
  mise exec -- bash scripts/install-uv-tools.sh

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

check: lint test nvim-check

lint:
  find . -path ./.git -prune -o -name '*.sh' -print0 | xargs -0 shellcheck -S warning -x
  shellcheck -S warning -x home/dot_config/git/hooks/_lib.sh home/dot_config/git/hooks/executable_* home/dot_config/mise/tasks/executable_* home/dot_local/bin/executable_git-cheatsheet home/dot_local/bin/executable_pathshow home/dot_local/bin/executable_git-hooks home/dot_local/bin/executable_git-confirm home/dot_local/bin/executable_git-signing-doctor home/dot_local/bin/executable_git-signing-load home/dot_local/bin/executable_dotfiles-cheatsheet home/dot_local/bin/executable_dot
  find . -path ./.git -prune -o -name '*.sh' -print0 | xargs -0 shfmt -d -i 2 -ci

audit-local:
  sh scripts/audit-local-permissions.sh

backup-ai:
  bin/backup-ai-memory.sh

startup:
  mise exec -- python scripts/measure-shell-startup.py

security-history:
  mise exec -- gitleaks git . --no-banner --redact --log-opts="--all"

security: security-history
  mise exec -- trivy fs --exit-code 1 --no-progress --scanners secret --skip-dirs .git --skip-dirs local .

test:
  mise exec -- bats tests --print-output-on-failure

nvim-check:
  mise exec -- bash home/dot_config/nvim/tests/run.sh
  mise exec -- stylua --check home/dot_config/nvim/lua/ home/dot_config/nvim/settings.lua home/dot_config/nvim/tests/run.lua home/dot_config/nvim/tests/integration.lua
  @if command -v luacheck >/dev/null; then (cd home/dot_config/nvim && luacheck lua tests --no-color --codes); else echo 'luacheck not installed; skipping'; fi

cheatsheet:
  "$HOME/.local/bin/dotfiles-cheatsheet"

lock-check:
  MISE_CONFIG_DIR="${PWD}/home/dot_config/mise" mise lock --global --check
  mise lock --check

doctor: lock-check
  sh -n bootstrap.sh
  sh scripts/audit-local-permissions.sh
  @if [ "$(uname -s)" = "Darwin" ] && [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ]; then brew bundle check --file=manifests/Brewfile; fi
  mise exec -- python scripts/generate.py --check
  @if [ -f "$HOME/.config/age/dotfiles-pq.txt" ]; then \
    mise exec -- chezmoi --source . verify; \
  else \
    printf '%s\n' 'chezmoi: age identity missing; verifying non-encrypted targets only' >&2; \
    mise exec -- chezmoi --source . verify --exclude encrypted; \
  fi
  "$HOME/.local/bin/git-hooks" --check
  "$HOME/.local/bin/git-signing-doctor" --if-configured --agent

generate:
  mise exec -- python scripts/generate.py
