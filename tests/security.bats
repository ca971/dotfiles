#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/security.bats
# @description Bats tests for shell security hardening regressions.
# @author      ca971
# @license     MIT
# @since       2026-12-19
# @see         home/dot_config/zsh/core/06-security.zsh
# ═══════════════════════════════════════════════════════════════════════════

setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
}

@test "security core omits dead helpers" {
  ! grep -q 'disable -r hash' "$repo/home/dot_config/zsh/core/06-security.zsh"
  ! grep -q 'function _mask_env_secrets' "$repo/home/dot_config/zsh/core/06-security.zsh"
  ! grep -q 'function _check_command_source' "$repo/home/dot_config/zsh/core/06-security.zsh"
}
