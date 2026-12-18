#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        bootstrap.sh
# @description Provision a macOS or Linux workstation from a fresh clone:
#              install prerequisites, apply the chezmoi source, install
#              packages, and configure the mise and uv toolchains.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         install.sh, docs/ARCHITECTURE.md
# ═══════════════════════════════════════════════════════════════════════════

# Bootstrap the v3 dotfiles.
#
# This script checks the prerequisites, installs the repository toolchain from
# .mise.toml, applies the chezmoi source, installs system packages and the
# workstation toolchain, then installs uv tools.

set -eu

repo_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)

if [ "${DOTFILES_PREREQUISITES_DONE:-0}" != "1" ]; then
  bash "$repo_dir/scripts/install-prerequisites.sh"
fi

# Known install locations for tools created by the prerequisite installer.
export PATH="$HOME/.local/bin:$PATH"
if [ -x /opt/homebrew/bin/brew ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [ -x /usr/local/bin/brew ]; then
  eval "$(/usr/local/bin/brew shellenv)"
elif [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

if ! command -v mise >/dev/null 2>&1; then
  printf '%s\n' 'bootstrap: mise is required; see https://mise.jdx.dev/getting-started.html' >&2
  exit 1
fi

cd "$repo_dir"
mise trust "$repo_dir/.mise.toml" >/dev/null 2>&1 || true
mise install
mise exec -- chezmoi --source "$repo_dir" apply "$@"

# apply may have installed the global ~/.config/mise configuration; install
# the workstation toolchain declared there as well.
mise trust "$HOME/.config/mise/config.toml" >/dev/null 2>&1 || true

# Install system packages before the global mise toolchain; on Linux these
# include the build dependencies needed by Python/Ruby and similar runtimes.
if [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ]; then
  bash "$repo_dir/scripts/install-system-packages.sh"
fi

# Use the checked-in lock from the applied global configuration. This keeps
# installs reproducible and prevents platform-specific lockfile rewrites.
# Perl is part of the toolchain and is required by Erlang's kerl/OTP build.
# Install it first and expose its architecture-specific bin directory to
# configure. `mise where perl` returns the install root, not the executable
# directory; the latter is under perl-<platform>/bin.
mise install --locked perl
for _perl_bin in $(mise bin-paths perl); do
  PATH="$_perl_bin:$PATH"
done
export PATH
unset _perl_bin
mise install --locked

if [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ]; then
  mise exec -- bash "$repo_dir/scripts/install-uv-tools.sh"
fi
