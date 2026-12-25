#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/ai-memory.bats
# @description Bats tests for the AI handoff document and DSH backup coverage.
# @author      ca971
# @license     MIT
# @since       2026-12-20
# @see         MEMORY.md, docs/AI-BACKUP.md, bin/backup-ai-memory.sh
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "AI handoff memory and backup docs are wired into the repository" {
  grep -q '^## Snapshot at the end of 2026-12-21' "$repo/MEMORY.md"
  grep -q '^## Change chronology' "$repo/MEMORY.md"
  grep -q '^## Practical handoff notes' "$repo/MEMORY.md"
  [ -L "$repo/docs/AI-MEMORY.md" ]
  grep -Fq 'MEMORY.md' "$repo/AGENTS.md"
  grep -Fq 'DeepSeek Harness history' "$repo/docs/AI-BACKUP.md"
  grep -Fq 'session.v4.jsonl.zstd' "$repo/docs/AI-BACKUP.md"
  grep -Fq 'MEMORY.md' "$repo/docs/CHEATSHEET.md"
}

@test "AI backup includes DSH sessions and excludes DSH caches" {
  fakebin="$tmp/fakebin"
  mkdir -p "$fakebin"
  cat > "$fakebin/age-keygen" <<'STUB'
#!/bin/sh
printf 'age1testrecipient\n'
STUB
  cat > "$fakebin/age" <<'STUB'
#!/bin/sh
out=""
last=""
decrypt=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    -d) decrypt=1; shift ;;
    -o) out="$2"; shift 2 ;;
    -i|-r) shift 2 ;;
    *) last="$1"; shift ;;
  esac
done
if [ "$decrypt" -eq 1 ]; then
  cat "$last"
else
  cat > "$out"
fi
STUB
  chmod +x "$fakebin/age" "$fakebin/age-keygen"
  export PATH="$fakebin:$PATH"

  mkdir -p "$HOME/.config/age" "$HOME/.dsh/sessions/proj/session-test" \
    "$HOME/.dsh/storages" "$HOME/.dsh/attachments" "$HOME/.dsh/.agent-presets" \
    "$HOME/.dsh/.pnpm-store" "$HOME/.dsh/cache" "$HOME/.dsh/logs" "$HOME/.dsh/tools" \
    "$HOME/.dsh/profiles/web/node_modules" "$HOME/.dsh/profiles/web/.plugin-manager/logs"
  printf 'dummy age identity\n' > "$HOME/.config/age/dotfiles-yubikey.txt"
  printf 'session-bytes\n' > "$HOME/.dsh/sessions/proj/session-test/session.v4.jsonl.zstd"
  printf '{}\n' > "$HOME/.dsh/storages/workspace.json"
  printf 'preset\n' > "$HOME/.dsh/.agent-presets/test.yml"
  printf 'credentials\n' > "$HOME/.dsh/.credentials.yaml"
  printf 'include-profile\n' > "$HOME/.dsh/profiles/web/cordis.yml"
  printf 'exclude\n' > "$HOME/.dsh/.pnpm-store/store"
  printf 'exclude\n' > "$HOME/.dsh/cache/blob"
  printf 'exclude\n' > "$HOME/.dsh/logs/log"
  printf 'exclude\n' > "$HOME/.dsh/tools/tool"
  printf 'exclude\n' > "$HOME/.dsh/profiles/web/node_modules/module"
  printf 'exclude\n' > "$HOME/.dsh/profiles/web/.plugin-manager/logs/log"

  run env AI_BACKUP_DIR="$tmp/out" AI_BACKUP_SSH_PUBLIC_KEY="$tmp/no-such-key.pub" \
    "$repo/bin/backup-ai-memory.sh"
  [ "$status" -eq 0 ]
  archive=$(find "$tmp/out" -name '*.age' -type f | head -1)
  [ -n "$archive" ]
  run tar -tzf "$archive"
  [ "$status" -eq 0 ]
  [[ "$output" == *".dsh/sessions/proj/session-test/session.v4.jsonl.zstd"* ]]
  [[ "$output" == *".dsh/storages/workspace.json"* ]]
  [[ "$output" == *".dsh/.agent-presets/test.yml"* ]]
  [[ "$output" == *".dsh/.credentials.yaml"* ]]
  [[ "$output" == *".dsh/profiles/web/cordis.yml"* ]]
  [[ "$output" != *".dsh/.pnpm-store"* ]]
  [[ "$output" != *".dsh/cache"* ]]
  [[ "$output" != *".dsh/logs"* ]]
  [[ "$output" != *".dsh/tools"* ]]
  [[ "$output" != *"node_modules"* ]]
  [[ "$output" != *".plugin-manager/logs"* ]]
}
