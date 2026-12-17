#!/bin/sh
# Bootstrap the v3 dotfiles.
#
# This script only checks the prerequisites, installs the repository toolchain
# from .mise.toml, applies the chezmoi source, and installs the workstation
# toolchain from ~/.config/mise. It does not install system packages.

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
mise install
