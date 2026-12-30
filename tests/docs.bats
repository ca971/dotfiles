#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/docs.bats
# @description Bats checks for documentation consistency: internal links,
#              test counts, README docs coverage and the weighted scorecard.
# @author      ca971
# @license     MIT
# @since       2026-12-31
# @see         scripts/validate-docs.py, docs/SCORECARD.md
# ═══════════════════════════════════════════════════════════════════════════

setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
}

@test "documentation links, counts and scorecard are consistent" {
  run python3 "$repo/scripts/validate-docs.py"
  [ "$status" -eq 0 ]
  [[ "$output" == *"docs: OK"* ]]
  [[ "$output" == *"scorecard"* ]]
}

@test "just exposes docs-check and the non-interactive encrypted skip" {
  grep -Fq 'docs-check' "$repo/justfile"
  grep -Fq 'DOTFILES_SKIP_ENCRYPTED' "$repo/justfile"
  grep -Fq 'DOTFILES_SKIP_ENCRYPTED' "$repo/README.md"
  grep -Fq 'DOTFILES_SKIP_ENCRYPTED' "$repo/AGENTS.md"
}
