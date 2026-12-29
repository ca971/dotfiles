#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-bun-tools.sh
# @description Restore the global bun CLI tools from the tracked
#              manifests/bun package.json and bun.lock.
# @author      ca971
# @license     MIT
# @since       2026-12-29
# @see         manifests/bun/package.json, manifests/bun/bun.lock, manifests/README.md
# ═══════════════════════════════════════════════════════════════════════════

# Install the globally managed bun tools from the locked manifest.

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
manifest_dir="$repo_dir/manifests/bun"
manifest="$manifest_dir/package.json"
lockfile="$manifest_dir/bun.lock"

if [[ ! -f "$manifest" || ! -f "$lockfile" ]]; then
  printf '%s\n' 'install-bun-tools: manifests/bun manifest not found' >&2
  exit 1
fi
if ! command -v bun >/dev/null 2>&1; then
  printf '%s\n' 'install-bun-tools: bun is required; install the global mise configuration first.' >&2
  exit 1
fi

bun_install="${BUN_INSTALL:-$HOME/.bun}"
global_dir="$bun_install/install/global"
mkdir -p "$global_dir"
cp -f "$manifest" "$global_dir/package.json"
cp -f "$lockfile" "$global_dir/bun.lock"

deps=()
while IFS= read -r dep; do
  [[ -n "$dep" ]] && deps+=("$dep")
done < <(bun -e '
const fs = require("fs");
const pkg = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
for (const [name, range] of Object.entries(pkg.dependencies ?? {})) {
  console.log(`${name}@${range}`);
}
' "$manifest")

if [[ "${#deps[@]}" -eq 0 ]]; then
  printf '%s\n' 'install-bun-tools: no dependencies in manifests/bun/package.json' >&2
  exit 1
fi

bun add --global --frozen-lockfile "${deps[@]}"
