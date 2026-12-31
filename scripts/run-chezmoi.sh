#!/bin/sh
# @file        scripts/run-chezmoi.sh
# @description Run chezmoi: prefer the native command, fall back to the
#              installed mise binary if its shim is temporarily unavailable.
set -eu
if command -v chezmoi >/dev/null 2>&1 && chezmoi --version >/dev/null 2>&1; then
  exec chezmoi "$@"
fi
for candidate in "$HOME/.local/share/mise/installs/chezmoi"/*/chezmoi; do
  if [ -x "$candidate" ]; then
    exec "$candidate" "$@"
  fi
done
if command -v mise >/dev/null 2>&1; then
  exec mise exec -- chezmoi "$@"
fi
printf '%s\n' 'run-chezmoi: chezmoi is not installed' >&2
exit 127
