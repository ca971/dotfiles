#!/bin/sh
# Bootstrap the v3 dotfiles.
#
# This script only checks the prerequisites, installs the repository toolchain
# from .mise.toml, and applies the chezmoi source. It does not install system
# packages or modify shell startup files outside chezmoi's target state.

set -eu

repo_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)

if ! command -v mise >/dev/null 2>&1; then
  printf '%s\n' 'bootstrap: mise is required; see https://mise.jdx.dev/getting-started.html' >&2
  exit 1
fi

cd "$repo_dir"
mise install
exec mise exec -- chezmoi --source "$repo_dir" apply "$@"
