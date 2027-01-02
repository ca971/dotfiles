#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/ai-memory.bats
# @description Bats tests for the AI handoff document and the encrypted
#              pCloud/age backup engine (scripts/backup.py).
# @author      ca971
# @license     MIT
# @since       2026-12-20
# @see         MEMORY.md, docs/AI-BACKUP.md, definitions/backup.toml
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

_fake_backup_tools() {
  fakebin="$tmp/fakebin"
  mkdir -p "$fakebin"
  cat > "$fakebin/age-keygen" <<'STUB'
#!/bin/sh
printf 'age1testrecipient\n'
STUB
  cat > "$fakebin/age" <<'STUB'
#!/bin/sh
out=""
input=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    -o) out="$2"; shift 2 ;;
    -d|-i|-r) shift 2 ;;
    *) input="$1"; shift ;;
  esac
done
cat "$input" > "$out"
STUB
  cat > "$fakebin/rclone" <<'STUB'
#!/bin/sh
root="${FAKE_REMOTE_ROOT:?}"
map_path() {
  case "$1" in
    fake:*) printf '%s/%s' "$root" "${1#fake:}" ;;
    *) printf '%s' "$1" ;;
  esac
}
cmd="$1"
shift
case "$cmd" in
  copyto)
    src=$(map_path "$1")
    dst=$(map_path "$2")
    mkdir -p "$(dirname "$dst")"
    cp "$src" "$dst"
    ;;
  copy)
    src=$(map_path "$1")
    dst=$(map_path "$2")
    mkdir -p "$dst"
    cp -R "$src/." "$dst/"
    ;;
  check)
    exit 0
    ;;
  lsf)
    mode=""
    target=""
    while [ "$#" -gt 0 ]; do
      case "$1" in
        --dirs-only|--files-only) mode="$1"; shift ;;
        *) target="$1"; shift ;;
      esac
    done
    dir=$(map_path "${target%/}")
    if [ ! -d "$dir" ]; then
      printf 'directory not found\n' >&2
      exit 3
    fi
    if [ "$mode" = "--dirs-only" ]; then
      find "$dir" -mindepth 1 -maxdepth 1 -type d -exec basename {} \;
    else
      find "$dir" -mindepth 1 -maxdepth 1 -type f -exec basename {} \;
    fi
    ;;
  purge)
    rm -rf "$(map_path "$1")"
    ;;
  *)
    printf 'fake rclone: unsupported %s\n' "$cmd" >&2
    exit 2
    ;;
esac
STUB
  chmod +x "$fakebin/age" "$fakebin/age-keygen" "$fakebin/rclone"
  export PATH="$fakebin:$PATH"
}

_ai_backup_fixture() {
  mkdir -p "$HOME/.config/age" \
    "$HOME/.dsh/sessions/--Users-ca-Projects-ai-lab-deepseek--/session-6eeee0a8-323d-4eb5-8450-01c82c856260" \
    "$HOME/.dsh/storages/session_projcache" "$HOME/.dsh/attachments" \
    "$HOME/.dsh/.agent-presets" "$HOME/.dsh/profiles/web/node_modules" \
    "$HOME/.dsh/profiles/web/.plugin-manager/logs" \
    "$HOME/.dsh/dsh-runtimes" "$HOME/.dsh/backups" \
    "$HOME/.dsh/cache" "$HOME/.dsh/logs" "$HOME/.dsh/tools" "$HOME/.dsh/.pnpm-store" \
    "$HOME/.codex/sessions" "$HOME/.claude/projects" \
    "$HOME/.local/share/opencode" "$HOME/.pi/agent/extensions" \
    "$HOME/.gemini/config" "$HOME/.cursor/extensions"
  printf 'age1testrecipient\n' > "$HOME/.config/age/dotfiles-yubikey.txt.recipients"
  printf 'identity\n' > "$HOME/.config/age/dotfiles-yubikey.txt"
  printf 'session-bytes\n' > "$HOME/.dsh/sessions/--Users-ca-Projects-ai-lab-deepseek--/session-6eeee0a8-323d-4eb5-8450-01c82c856260/session.v4.jsonl.zstd"
  printf '{}\n' > "$HOME/.dsh/storages/workspace.json"
  printf 'preset\n' > "$HOME/.dsh/.agent-presets/test.yml"
  printf 'credentials\n' > "$HOME/.dsh/.credentials.yaml"
  printf 'include-profile\n' > "$HOME/.dsh/profiles/web/cordis.yml"
  printf 'exclude\n' > "$HOME/.dsh/storages/session_projcache/cache.json"
  printf 'exclude\n' > "$HOME/.dsh/profiles/web/node_modules/module"
  printf 'exclude\n' > "$HOME/.dsh/profiles/web/.plugin-manager/logs/log"
  printf 'exclude\n' > "$HOME/.dsh/dsh-runtimes/blob"
  printf 'exclude\n' > "$HOME/.dsh/backups/blob"
  printf 'exclude\n' > "$HOME/.dsh/cache/blob"
  printf 'exclude\n' > "$HOME/.dsh/logs/log"
  printf 'exclude\n' > "$HOME/.dsh/tools/tool"
  printf 'exclude\n' > "$HOME/.dsh/.pnpm-store/store"
  printf 'codex-session\n' > "$HOME/.codex/sessions/s.jsonl"
  printf 'claude-project\n' > "$HOME/.claude/projects/p.json"
  printf 'opencode\n' > "$HOME/.local/share/opencode/opencode.db"
  printf 'pi-auth\n' > "$HOME/.pi/agent/auth.json"
  printf 'extension\n' > "$HOME/.pi/agent/extensions/herdr.ts"
  printf '{}\n' > "$HOME/.gemini/config/mcp_config.json"
  printf '{}\n' > "$HOME/.cursor/extensions/extensions.json"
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

@test "AI backup includes DSH dotfiles workspace logs and excludes runtimes, caches and backups" {
  _fake_backup_tools
  _ai_backup_fixture
  export BACKUP_REMOTE="$tmp/remote" BACKUP_MACHINE_ID=testhost
  run "$repo/bin/backup-ai-memory.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"backup: OK"* ]]
  state=$(find "$tmp/remote/machines/testhost/ai-state" -name state.tar.gz.age -type f | head -1)
  config=$(find "$tmp/remote/machines/testhost/ai-config" -name config.tar.gz.age -type f | head -1)
  secrets=$(find "$tmp/remote/machines/testhost/ai-secrets" -name secrets.tar.gz.age -type f | head -1)
  [ -n "$state" ] && [ -n "$config" ] && [ -n "$secrets" ]
  run tar -tzf "$state"
  [ "$status" -eq 0 ]
  [[ "$output" == *".dsh/sessions/--Users-ca-Projects-ai-lab-deepseek--/session-6eeee0a8-323d-4eb5-8450-01c82c856260/session.v4.jsonl.zstd"* ]]
  [[ "$output" == *".codex/sessions/s.jsonl"* ]]
  [[ "$output" != *".dsh/dsh-runtimes"* ]]
  [[ "$output" != *".dsh/backups"* ]]
  [[ "$output" != *".dsh/cache"* ]]
  [[ "$output" != *".dsh/logs"* ]]
  [[ "$output" != *".dsh/tools"* ]]
  [[ "$output" != *".dsh/.pnpm-store"* ]]
  [[ "$output" != *"session_projcache"* ]]
  run tar -tzf "$config"
  [ "$status" -eq 0 ]
  [[ "$output" == *".dsh/storages/workspace.json"* ]]
  [[ "$output" == *".dsh/.agent-presets/test.yml"* ]]
  [[ "$output" == *".dsh/profiles/web/cordis.yml"* ]]
  [[ "$output" != *"node_modules"* ]]
  [[ "$output" != *".plugin-manager/logs"* ]]
  run tar -tzf "$secrets"
  [ "$status" -eq 0 ]
  [[ "$output" == *".dsh/.credentials.yaml"* ]]
  [[ "$output" == *".pi/agent/auth.json"* ]]
  [ -f "$(dirname "$state")/_SUCCESS" ]
  [ -f "$(dirname "$state")/SHA256SUMS" ]
  [ -f "$(dirname "$state")/manifest.json.age" ]
  run "$repo/bin/backup-ai-memory.sh" status
  [ "$status" -eq 0 ]
  [[ "$output" == *"ai-state: last="* ]]
}

@test "AI backup uses rclone, writes complete manifests and restores selected harnesses" {
  _fake_backup_tools
  _ai_backup_fixture
  export FAKE_REMOTE_ROOT="$tmp/cloud"
  export BACKUP_REMOTE="fake:pCloud Backup/dotfiles" BACKUP_MACHINE_ID=testhost \
    BACKUP_SECONDARY_REMOTE="$tmp/secondary"
  run "$repo/bin/backup-ai-memory.sh"
  [ "$status" -eq 0 ]
  [ -n "$(find "$tmp/cloud/pCloud Backup/dotfiles/machines/testhost/ai-state" -name _SUCCESS | head -1)" ]
  [ -n "$(find "$tmp/secondary/machines/testhost/ai-state" -name _SUCCESS | head -1)" ]
  new_stamp=$(basename "$(find "$tmp/cloud/pCloud Backup/dotfiles/machines/testhost/ai-config" -mindepth 1 -maxdepth 1 -type d | head -1)")
  [[ "$new_stamp" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}-[0-9]{2}-[0-9]{2}[+-][0-9]{4}$ ]]
  for dataset in ai-config ai-state; do
    cp -R "$tmp/cloud/pCloud Backup/dotfiles/machines/testhost/$dataset/$new_stamp" \
      "$tmp/cloud/pCloud Backup/dotfiles/machines/testhost/$dataset/20270101T090000Z"
  done
  run "$repo/bin/backup-ai-memory.sh" list
  [ "$status" -eq 0 ]
  [[ "$output" == *"ai-config/"*"complete"* ]]
  [[ "$output" == *"ai-state/"*"complete"* ]]
  run "$repo/bin/backup-ai-memory.sh" restore --drill --machine testhost
  [ "$status" -eq 0 ]
  [[ "$output" == *"ai-config/$new_stamp:"* ]]
  [[ "$output" == *"ai-config/"*"verified"* ]]
  [[ "$output" == *"ai-state/"*"verified"* ]]
  run "$repo/bin/backup-ai-memory.sh" restore --machine testhost --target "$tmp/restored" \
    --harness dsh --with-secrets
  [ "$status" -eq 0 ]
  [ -f "$tmp/restored/.dsh/sessions/--Users-ca-Projects-ai-lab-deepseek--/session-6eeee0a8-323d-4eb5-8450-01c82c856260/session.v4.jsonl.zstd" ]
  [ -f "$tmp/restored/.dsh/.credentials.yaml" ]
  [ -f "$tmp/restored/.dsh/storages/workspace.json" ]
  [ ! -e "$tmp/restored/.dsh/dsh-runtimes" ]
  [ ! -e "$tmp/restored/.dsh/backups" ]
  [ ! -e "$tmp/restored/.codex" ]
}

@test "AI restore merges ai-config and ai-state into one target without force" {
  _fake_backup_tools
  _ai_backup_fixture
  export FAKE_REMOTE_ROOT="$tmp/cloud"
  export BACKUP_REMOTE="fake:pCloud Backup/dotfiles" BACKUP_MACHINE_ID=testhost
  run "$repo/bin/backup-ai-memory.sh"
  [ "$status" -eq 0 ]

  run "$repo/bin/backup-ai-memory.sh" restore --machine testhost \
    --target "$tmp/full-restore"
  [ "$status" -eq 0 ]
  [ -f "$tmp/full-restore/.dsh/sessions/--Users-ca-Projects-ai-lab-deepseek--/session-6eeee0a8-323d-4eb5-8450-01c82c856260/session.v4.jsonl.zstd" ]
  [ -f "$tmp/full-restore/.dsh/storages/workspace.json" ]
  [ -f "$tmp/full-restore/.codex/sessions/s.jsonl" ]
}

@test "AI backup retention applies GFS, keeps recent archives and supports dry-run" {
  _fake_backup_tools
  _ai_backup_fixture
  export BACKUP_REMOTE="$tmp/remote" BACKUP_MACHINE_ID=testhost
  base="$tmp/remote/machines/testhost/ai-state"
  python3 - "$base" <<'PY'
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path
base = Path(sys.argv[1])
now = datetime.now(timezone.utc)
for days in (0, 1, 2, 3, 35, 70):
    stamp = (now - timedelta(days=days)).strftime("%Y%m%dT%H%M%SZ")
    run = base / stamp
    run.mkdir(parents=True, exist_ok=True)
    (run / "_SUCCESS").write_text("ok\n")
PY
  before=$(find "$base" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')
  [ "$before" -eq 6 ]
  run "$repo/bin/backup-ai-memory.sh" prune --dataset ai-state --daily 2 --weekly 1 --monthly 1 --min-age-days 0 --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" == *"would remove"* ]]
  [ "$(find "$base" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')" -eq 6 ]
  run "$repo/bin/backup-ai-memory.sh" prune --dataset ai-state --daily 2 --weekly 1 --monthly 1 --min-age-days 0 --yes
  [ "$status" -eq 0 ]
  [[ "$output" == *"applied"* ]]
  [ "$(find "$base" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')" -eq 2 ]
  run "$repo/bin/backup-ai-memory.sh" prune --dataset ai-state --daily 1 --min-age-days 365 --yes
  [ "$status" -eq 0 ]
  [ "$(find "$base" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')" -eq 2 ]
}

@test "AI backup schedule dry-run emits daily backup and weekly prune timers" {
  run "$repo/scripts/install-backup-schedule.sh" --dry-run --hour 4 --minute 5
  [ "$status" -eq 0 ]
  [[ "$output" == *"bin/backup-ai-memory.sh backup --once-per-day"* ]]
  [[ "$output" == *"bin/backup-ai-memory.sh prune --yes --if-due-days 7"* ]]
  if [ "$(uname -s)" = "Darwin" ]; then
    [[ "$output" == *"local.dotfiles.backup-ai"* ]]
    [[ "$output" == *"local.dotfiles.backup-ai-prune"* ]]
    [[ "$output" == *"<integer>4</integer>"* ]]
    [[ "$output" == *"<integer>5</integer>"* ]]
  else
    [[ "$output" == *"Description=Encrypted AI backup to pCloud"* ]]
    [[ "$output" == *"Description=Prune old encrypted AI backups"* ]]
    [[ "$output" == *"ExecStart="* ]]
    [[ "$output" == *"OnCalendar="* ]]
  fi
}

@test "AI restore extracts relative and absolute symlinks safely" {
  run python3 - "$repo" <<'PY'
import io
import os
import sys
import tarfile
import tempfile
from pathlib import Path

repo = Path(sys.argv[1])
sys.path.insert(0, str(repo / "scripts"))
import backup

with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    archive = root / "symlinks.tar.gz"
    target = root / "target"
    with tarfile.open(archive, "w:gz") as tar:
        data = b"symlink-data"
        info = tarfile.TarInfo(".config/demo/file")
        info.size = len(data)
        tar.addfile(info, io.BytesIO(data))
        rel = tarfile.TarInfo(".config/demo/rel")
        rel.type = tarfile.SYMTYPE
        rel.linkname = "file"
        tar.addfile(rel)
        absolute = tarfile.TarInfo(".config/demo/abs")
        absolute.type = tarfile.SYMTYPE
        absolute.linkname = str(target / ".config/demo/file")
        tar.addfile(absolute)
        unsafe = tarfile.TarInfo(".config/demo/unsafe")
        unsafe.type = tarfile.SYMTYPE
        unsafe.linkname = "../../../../etc/passwd"
        tar.addfile(unsafe)
    backup.extract_archive(archive, target)
    assert (target / ".config/demo/file").read_text() == "symlink-data"
    assert (target / ".config/demo/rel").is_symlink()
    assert os.readlink(target / ".config/demo/rel") == "file"
    assert (target / ".config/demo/abs").is_symlink()
    assert not (target / ".config/demo/unsafe").exists()
PY
  [ "$status" -eq 0 ]
}
