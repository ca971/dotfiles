#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-uv-tools.sh
# @description Install pinned uv tools from the active manifest.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         manifests/README.md
# ═══════════════════════════════════════════════════════════════════════════

# Install uv-managed tools from the workstation manifest.

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
manifest="$repo_dir/manifests/uv-tools.active.txt"
if [[ ! -f "$manifest" ]]; then
  manifest="$repo_dir/manifests/uv-tools.txt"
fi

if [[ ! -f "$manifest" ]]; then
  printf '%s\n' 'install-uv-tools: uv manifest not found' >&2
  exit 1
fi
if ! command -v uv >/dev/null 2>&1; then
  printf '%s\n' 'install-uv-tools: uv is required; install the global mise configuration first.' >&2
  exit 1
fi

while IFS= read -r line || [[ -n "$line" ]]; do
  [[ -z "$line" || "$line" == \#* ]] && continue
  read -r -a args <<<"$line"
  uv tool install --force "${args[@]}"
done <"$manifest"
