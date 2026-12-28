#!/usr/bin/env bash
# Integration test: install the locked plugin set in an isolated HOME, then
# load every plugin and validate checkhealth.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/nvim-enterprise-integration.XXXXXX")
# NVIM_IT_KEEP=<file> records the temp HOME and skips cleanup so the startup
# budget step can reuse the installed plugin set in the same environment.
if [ -n "${NVIM_IT_KEEP:-}" ]; then
  printf '%s\n' "$tmp" >"$NVIM_IT_KEEP"
else
  trap 'rm -rf "$tmp"' EXIT
fi

mkdir -p "$tmp/.config/nvim"
COPYFILE_DISABLE=1 tar -C "$repo" --exclude=.git -cf - . | tar -C "$tmp/.config/nvim" -xf -

# Snapshot the lock before lazy.nvim's self-update can rewrite its own record.
cp "$tmp/.config/nvim/lazy-lock.json" "$tmp/expected-lock.json"
export NVIM_EXPECTED_LOCK="$tmp/expected-lock.json"

# Tool installation via Mason is out of scope for this test and needs the
# network for ~80 packages. Disable it before specs are collected.
python3 - "$tmp/.config/nvim/settings.lua" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])
text = path.read_text()
needle = "auto_install = true"
assert text.count(needle) == 1
path.write_text(text.replace(needle, "auto_install = false"))
PY

export HOME="$tmp"
export XDG_CONFIG_HOME="$tmp/.config"
export XDG_DATA_HOME="$tmp/.local/share"
export XDG_STATE_HOME="$tmp/.local/state"
export XDG_CACHE_HOME="$tmp/.cache"
export COLORTERM=truecolor

command -v rg >/dev/null || {
  echo "❌ integration test requires ripgrep (rg) in PATH"; exit 1
}
command -v fd >/dev/null || {
  echo "❌ integration test requires fd in PATH"; exit 1
}

run_nvim() {
  if command -v timeout >/dev/null 2>&1; then
    timeout 900 nvim --headless -i NONE "$@"
  else
    nvim --headless -i NONE "$@"
  fi
}

echo "Installing locked plugins in $tmp ..."
if ! run_nvim '+lua require("lazy").install({wait=true, show=false, lockfile=true})' '+qa' >"$tmp/install1.log" 2>&1; then
  tail -100 "$tmp/install1.log"
  exit 1
fi

# First boot only sees the LazyVim bootstrap spec. A second pass picks up the
# configured LazyVim extras (edgy, aerial) now that LazyVim is installed.
if ! run_nvim '+lua require("lazy").install({wait=true, show=false, lockfile=true})' '+qa' >"$tmp/install2.log" 2>&1; then
  tail -100 "$tmp/install2.log"
  exit 1
fi

# lazy.install() rewrites the lockfile after each pass and drops entries for
# plugins that were not loaded yet (e.g. the LazyVim extras). Restore the
# snapshot and run lazy.restore() so every plugin checks out its locked commit.
cp "$tmp/expected-lock.json" "$tmp/.config/nvim/lazy-lock.json"
if ! run_nvim '+lua require("lazy").restore({wait=true, show=false})' '+qa' >"$tmp/restore.log" 2>&1; then
  tail -100 "$tmp/restore.log"
  exit 1
fi

run_nvim '+luafile tests/integration.lua' '+qa'
