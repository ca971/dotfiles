#!/bin/sh
# Bootstrap the v3 dotfiles.
#
# This script checks the prerequisites, installs the repository toolchain from
# .mise.toml, applies the chezmoi source, installs system packages and the
# workstation toolchain, then installs uv tools.

set -eu

repo_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)

if ! command -v mise >/dev/null 2>&1; then
  printf '%s\n' 'bootstrap: mise is required; see https://mise.jdx.dev/getting-started.html' >&2
  exit 1
fi

cd "$repo_dir"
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
mise install --locked

if [ "${DOTFILES_SKIP_PACKAGES:-0}" != "1" ]; then
  mise exec -- bash "$repo_dir/scripts/install-uv-tools.sh"
fi
