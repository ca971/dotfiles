#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/versions-snapshot.sh
# @description Print a normalized snapshot of the platform-managed package
#              versions (Homebrew formulae/casks, VS Code extensions) so that
#              `just versions-diff` can report drift against the reference.
# @author      ca971
# @license     MIT
# @since       2026-12-24
# @see         docs/UPDATE-REVIEW.md
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail

{
  if command -v brew >/dev/null 2>&1; then
    brew list --versions 2>/dev/null | awk 'NF > 1 { name=$1; $1=""; sub(/^ /,""); print "brew-formula\t" name "\t" $0 }'
    brew list --cask --versions 2>/dev/null | awk 'NF > 1 { name=$1; $1=""; sub(/^ /,""); print "brew-cask\t" name "\t" $0 }'
  fi

  code_bin=""
  if command -v code >/dev/null 2>&1; then
    code_bin="$(command -v code)"
  elif [ -x "/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code" ]; then
    code_bin="/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
  fi
  if [ -n "$code_bin" ]; then
    "$code_bin" --list-extensions --show-versions 2>/dev/null | awk -F@ 'NF > 1 { print "vscode\t" $1 "\t" $2 }'
  fi

  if command -v mas >/dev/null 2>&1; then
    mas list 2>/dev/null | sed -E 's/^[[:space:]]*([0-9]+)[[:space:]]+(.*)[[:space:]]+\(([^()]*)\)[[:space:]]*$/\1\t\2\t\3/' |
      awk -F'\t' 'NF == 3 { name=$2; sub(/[[:space:]]+$/, "", name); print "mas\t" name "\t" $3 "\t" $1 }'
  fi
} | sort
