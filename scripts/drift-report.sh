#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/drift-report.sh
# @description Read-only report of version drift in the platform-managed
#              package layers that cannot be pinned by a lockfile (Homebrew
#              formulae and casks, VS Code extensions, mise tools).
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         docs/PACKAGE-OWNERSHIP.md, justfile
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

printf '== Homebrew outdated ==\n'
if command -v brew >/dev/null 2>&1; then
  brew outdated --formula 2>/dev/null || true
  brew outdated --cask 2>/dev/null || true
else
  printf 'brew not installed; skipped\n'
fi

printf '\n== mise outdated ==\n'
if command -v mise >/dev/null 2>&1; then
  (cd "$repo_dir" && mise outdated 2>/dev/null) || true
else
  printf 'mise not installed; skipped\n'
fi

printf '\n== VS Code extensions (installed versions) ==\n'
code_bin=""
if command -v code >/dev/null 2>&1; then
  code_bin="$(command -v code)"
elif [ -x "/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code" ]; then
  code_bin="/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
fi
if [ -n "$code_bin" ]; then
  "$code_bin" --list-extensions --show-versions 2>/dev/null || true
else
  printf 'code not installed; skipped\n'
fi

printf '\n== Platform versions snapshot ==\n'
if command -v brew >/dev/null 2>&1 || command -v mas >/dev/null 2>&1 ||
  command -v code >/dev/null 2>&1 ||
  [ -x "/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code" ]; then
  live="$(mktemp "${TMPDIR:-/tmp}/dotfiles-versions.XXXXXX")"
  if bash "$repo_dir/scripts/versions-snapshot.sh" >"$live" 2>/dev/null; then
    if diff -u "$repo_dir/manifests/versions.snapshot.txt" "$live" >"${live}.diff"; then
      printf 'platform versions: in sync with manifests/versions.snapshot.txt\n'
    else
      sed -n '1,80p' "${live}.diff"
      printf '(review the update, then run: just versions-snapshot)\n'
    fi
  else
    printf 'versions snapshot failed; skipped\n'
  fi
  rm -f "$live" "${live}.diff"
else
  printf 'platform snapshot tools not installed; skipped\n'
fi

printf '\nThe manifests (Brewfile, Brewfile.vscode, mise.lock) are the reviewed source of truth;\n'
printf 'this report only shows what changed upstream since they were last applied.\n'
