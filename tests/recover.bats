#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/recover.bats
# @description Bats checks for the guided pCloud recovery entry point.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         bin/recover.sh, docs/QUICKSTART.md
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

_fake_recover_repo() {
  mkdir -p "$tmp/recover-repo/bin"
  cat >"$tmp/recover-repo/bin/restore-local-overrides.sh" <<'STUB'
#!/bin/sh
printf 'local %s\n' "$*" >> "$RECOVER_LOG"
exit "${FAKE_LOCAL_RC:-0}"
STUB
  cat >"$tmp/recover-repo/bin/backup-ai-memory.sh" <<'STUB'
#!/bin/sh
printf 'ai %s\n' "$*" >> "$RECOVER_LOG"
exit "${FAKE_AI_RC:-0}"
STUB
  cat >"$tmp/recover-repo/bin/backup-alert.sh" <<'STUB'
#!/bin/sh
printf 'alert %s\n' "$*" >> "$RECOVER_LOG"
STUB
  chmod +x "$tmp/recover-repo/bin/"*
  printf 'recovery\n' >"$tmp/recovery"
}

@test "recover dry-run prints the local and AI restore plan without writing" {
  _fake_recover_repo
  run env HOME="$tmp" DOTFILES_DIR="$tmp/recover-repo" \
    AGE_IDENTITY="$tmp/recovery" RECOVER_LOG="$tmp/recover.log" \
    "$repo/bin/recover.sh" --dry-run --with-secrets --force
  [ "$status" -eq 0 ]
  [[ "$output" == *"would run"* ]]
  [[ "$output" == *"restore-local-overrides.sh"* ]]
  [[ "$output" == *"backup-ai-memory.sh"* ]]
  [[ "$output" == *"--with-secrets"* ]]
  [[ "$output" == *"--force"* ]]
  [ ! -e "$tmp/recover.log" ]
}

@test "recover runs local and AI restores and alerts on failure" {
  _fake_recover_repo
  run env HOME="$tmp" DOTFILES_DIR="$tmp/recover-repo" \
    AGE_IDENTITY="$tmp/recovery" RECOVER_LOG="$tmp/recover.log" \
    "$repo/bin/recover.sh" --with-secrets
  [ "$status" -eq 0 ]
  grep -q '^local --target ' "$tmp/recover.log"
  grep -q '^ai restore --target .* --with-secrets' "$tmp/recover.log"
  [[ "$output" == *"recover: OK"* ]]

  : >"$tmp/recover.log"
  run env HOME="$tmp" DOTFILES_DIR="$tmp/recover-repo" \
    AGE_IDENTITY="$tmp/recovery" RECOVER_LOG="$tmp/recover.log" \
    FAKE_AI_RC=1 "$repo/bin/recover.sh"
  [ "$status" -ne 0 ]
  [[ "$output" == *"recover: FAILED"* ]]
  grep -q '^alert recovery failed' "$tmp/recover.log"
}
