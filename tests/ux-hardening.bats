#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/ux-hardening.bats
# @description Bats regressions for alias/function collisions, safe compose
#              invocation, network probes, destructive helpers, SSH restore
#              validation, secret prompting, and small UX hardening fixes.
# @author      ca971
# @license     MIT
# @since       2026-12-19
# @see         tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════

setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
  work=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-ux.XXXXXX")
  listener_pid=""
}

teardown() {
  if [[ -n "${listener_pid:-}" ]]; then
    kill "$listener_pid" 2>/dev/null || true
    wait "$listener_pid" 2>/dev/null || true
  fi
  rm -rf "$work"
}

@test "alias definitions do not shadow zsh functions" {
  run python3 - "$repo" <<'PY'
import glob
import os
import re
import sys
import tomllib

repo = sys.argv[1]
with open(os.path.join(repo, "definitions", "aliases.toml"), "rb") as handle:
    groups = tomllib.load(handle)["aliases"]

aliases = {
    name
    for group in groups.values()
    for name in group
    if name != "meta"
}

patterns = [
    re.compile(r"^\s*function\s+([A-Za-z0-9_][A-Za-z0-9_-]*)\s*(?:\(\s*\))?\s*\{"),
    re.compile(r"^\s*([A-Za-z0-9_][A-Za-z0-9_-]*)\s*\(\s*\)\s*\{"),
]
functions = set()
paths = glob.glob(os.path.join(repo, "functions", "*.zsh")) + \
    glob.glob(os.path.join(repo, "tools", "*.zsh"))
for path in paths:
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            for pattern in patterns:
                match = pattern.match(line)
                if match:
                    functions.add(match.group(1))
                    break

collisions = sorted(aliases & functions)
if collisions:
    print("aliases shadow functions: " + ", ".join(collisions))
    sys.exit(1)
PY
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "colliding and destructive aliases are removed and Linux aliases are gated" {
  run python3 - "$repo" <<'PY'
import os
import re
import sys
import tomllib

repo = sys.argv[1]
with open(os.path.join(repo, "definitions", "aliases.toml"), "rb") as handle:
    groups = tomllib.load(handle)["aliases"]

aliases = {
    name: (group, entry)
    for group in groups.values()
    for name, entry in group.items()
    if name != "meta"
}

removed = {
    "myip", "proj", "lf", "urlencode", "urldecode", "jsonpp", "ktop",
    "genpass", "grhh", "dkprune",
}
present = sorted(removed & set(aliases))
if present:
    print("alias shims still present: " + ", ".join(present))
    sys.exit(1)

for name in ("ports", "connections", "topmem", "topcpu"):
    entry = aliases[name][1]
    platforms = entry.get("platforms", [])
    if isinstance(platforms, str):
        platforms = [platforms]
    if "linux" not in platforms:
        print(f"Linux-only alias is not platform-gated: {name}")
        sys.exit(1)

expected = {
    "functions/_helpers.zsh": ["urlencode", "urldecode", "jsonpp", "genpass"],
    "functions/network.zsh": ["myip"],
    "functions/navigation.zsh": ["proj"],
    "functions/git-helpers.zsh": ["grhh"],
    "functions/docker-helpers.zsh": ["dkprune"],
    "tools/eza.zsh": ["lf"],
    "tools/kubernetes.zsh": ["ktop"],
}
for relative, names in expected.items():
    with open(os.path.join(repo, relative), encoding="utf-8") as handle:
        text = handle.read()
    for name in names:
        if not re.search(r"^\s*function\s+" + re.escape(name) + r"\b", text, re.M):
            print(f"richer function missing: {name} in {relative}")
            sys.exit(1)
PY
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "ssh key helpers are unique and ssh backup uses no argv password" {
  [ "$(grep -c '^function ssh-key-age()' "$repo/tools/ssh.zsh")" -eq 1 ]
  [ "$(grep -c '^function ssh-key-rotate()' "$repo/tools/ssh.zsh")" -eq 1 ]
  ! grep -Fq 'DOTFILES_DIR}/config' "$repo/tools/ssh.zsh"
  ! grep -Eq -- '--password|zip -ej' "$repo/tools/ssh.zsh"
  ! grep -Fq 'tar xf - -C /' "$repo/tools/ssh.zsh"
  grep -Fq 'mktemp -d' "$repo/tools/ssh.zsh"
  grep -Fq 'unzip -Z1' "$repo/tools/ssh.zsh"
  grep -Fq '_ssh_restore_member_allowed' "$repo/tools/ssh.zsh"
  grep -Fq 'Refusing unsafe archive member' "$repo/tools/ssh.zsh"
}

@test "compose helpers use a zsh array and pass hostile arguments literally" {
  ! grep -Eq 'eval[[:space:]]' "$repo/tools/docker.zsh"
  ! grep -Fq 'COMPOSE_CMD:-' "$repo/tools/docker.zsh"
  ! grep -Fq 'COMPOSE_CMD:-' "$repo/functions/docker-helpers.zsh"
  grep -Fq 'typeset -ga COMPOSE_CMD' "$repo/tools/docker.zsh"
  grep -Fq '"${COMPOSE_CMD[@]}"' "$repo/tools/docker.zsh"
  grep -Fq '"${COMPOSE_CMD[@]}"' "$repo/functions/docker-helpers.zsh"

  mkdir -p "$work/bin" "$work/project"
  cat > "$work/bin/docker" <<'EOF'
#!/bin/sh
{ printf 'ARG:[%s]\n' "$@"; printf '%s\n' '---'; } >> "$DOCKER_LOG"
if [ "$1" = compose ] && [ "$2" = version ]; then exit 0; fi
exit 0
EOF
  chmod +x "$work/bin/docker"
  printf 'services: {}\n' > "$work/project/compose.yml"

  cat > "$work/compose.zsh" <<'ZSH'
has() { command -v -- "$1" >/dev/null 2>&1 }
has_any() { local n; for n in "$@"; do has "$n" && return 0; done; return 1 }
log_debug() { : }
log_error() { print -r -- "ERR:$*" >&2 }
log_info() { : }
source "$REPO/tools/docker.zsh"
source "$REPO/functions/docker-helpers.zsh"
_dotfiles_compose_cmd || exit 10
print -r -- "compose=${(j:,:)COMPOSE_CMD}"
cd "$WORK/project" || exit 11
dc-deps || exit 12
dc-log web || exit 13
dc-run web sh -c 'echo hello world' "x; touch $WORK/pwned" || exit 14
print -r -- "OK"
ZSH

  run env REPO="$repo" WORK="$work" DOCKER_LOG="$work/docker.log" \
    PATH="$work/bin:$PATH" zsh -f "$work/compose.zsh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"compose=docker,compose"* ]]
  [[ "$output" == *"OK"* ]]
  grep -Fqx 'ARG:[echo hello world]' "$work/docker.log"
  grep -Fqx "ARG:[x; touch $work/pwned]" "$work/docker.log"
  [ ! -e "$work/pwned" ]
}

@test "compose helpers fail nonzero when compose is unavailable" {
  mkdir -p "$work/bin" "$work/project"
  cat > "$work/bin/docker" <<'EOF'
#!/bin/sh
if [ "$1" = compose ] && [ "$2" = version ]; then exit 1; fi
exit 0
EOF
  chmod +x "$work/bin/docker"
  printf 'services: {}\n' > "$work/project/compose.yml"

  cat > "$work/unavailable.zsh" <<'ZSH'
has() { [[ "$1" == docker-compose ]] && return 1; command -v -- "$1" >/dev/null 2>&1 }
has_any() { local n; for n in "$@"; do has "$n" && return 0; done; return 1 }
log_debug() { : }
log_error() { : }
log_info() { : }
source "$REPO/tools/docker.zsh"
source "$REPO/functions/docker-helpers.zsh"
cd "$WORK/project" || exit 9
_dotfiles_compose ps >/dev/null 2>&1 && exit 10
dc-run web echo hi >/dev/null 2>&1 && exit 11
dc-deps >/dev/null 2>&1 && exit 12
dc-log web >/dev/null 2>&1 && exit 13
exit 0
ZSH

  run env REPO="$repo" WORK="$work" PATH="$work/bin:$PATH" zsh -f "$work/unavailable.zsh"
  [ "$status" -eq 0 ]
}

@test "port_check uses a real timeout-aware TCP probe against a listener" {
  ! grep -Fq '/dev/tcp' "$repo/functions/network.zsh"
  grep -Fq 'nc -z -w' "$repo/functions/network.zsh"
  grep -Fq 'socket.create_connection' "$repo/functions/network.zsh"
  grep -Fq 'timeout=timeout' "$repo/functions/network.zsh"

  python3 - "$work/port" >"$work/listener.log" 2>&1 <<'PY' &
import socket
import sys
import time

server = socket.socket()
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
server.bind(("127.0.0.1", 0))
server.listen(5)
with open(sys.argv[1], "w", encoding="utf-8") as handle:
    handle.write(str(server.getsockname()[1]))
time.sleep(30)
PY
  listener_pid=$!

  port=""
  for _ in $(seq 1 100); do
    if [ -s "$work/port" ]; then port=$(cat "$work/port"); break; fi
    sleep 0.05
  done
  if [ -z "$port" ]; then
    cat "$work/listener.log" >&2
    return 1
  fi

  closed_port=$(python3 - <<'PY'
import socket
sock = socket.socket()
sock.bind(("127.0.0.1", 0))
print(sock.getsockname()[1])
sock.close()
PY
)

  cat > "$work/network.zsh" <<'ZSH'
has() { command -v -- "$1" >/dev/null 2>&1 }
log_debug() { : }
log_error() { print -r -- "ERR:$*" >&2 }
source "$REPO/functions/network.zsh"
port_check 127.0.0.1 "$PORT" 2
print -r -- "open=$?"
port_check 127.0.0.1 "$CLOSED" 2
print -r -- "closed=$?"
ZSH

  run env REPO="$repo" PORT="$port" CLOSED="$closed_port" zsh -f "$work/network.zsh"
  probe_status=$status
  kill "$listener_pid" 2>/dev/null || true
  wait "$listener_pid" 2>/dev/null || true
  listener_pid=""

  [ "$probe_status" -eq 0 ]
  [[ "$output" == *"✅ 127.0.0.1:$port is reachable"* ]]
  [[ "$output" == *"open=0"* ]]
  [[ "$output" == *"❌ 127.0.0.1:$closed_port is unreachable"* ]]
  [[ "$output" == *"closed=1"* ]]
}

@test "k-secret-create prompts for values and gates success on kubectl" {
  mkdir -p "$work/bin"
  cat > "$work/bin/kubectl" <<'EOF'
#!/bin/sh
if [ -n "${KUBECTL_ARGS_LOG:-}" ]; then
  { printf 'ARG:[%s]\n' "$@"; } >> "$KUBECTL_ARGS_LOG"
fi
if [ -n "${KUBECTL_STDIN_LOG:-}" ]; then
  cat > "$KUBECTL_STDIN_LOG"
fi
[ "${KUBECTL_FAIL:-0}" = "0" ] || exit 1
exit 0
EOF
  chmod +x "$work/bin/kubectl"

  cat > "$work/secret.zsh" <<'ZSH'
has() { [[ "$1" == kubectl ]]; }
log_debug() { : }
log_info() { printf 'INFO:'; printf "$1" "${@:2}"; printf '\n'; }
log_error() { printf 'ERROR:' >&2; printf "$1" "${@:2}" >&2; printf '\n' >&2; }
source "$REPO/functions/kubernetes-helpers.zsh"
printf 's3cr3t\n' | k-secret-create demo password
print -r -- "success_status=$?"
printf 's3cr3t\n' | k-secret-create demo password=leaked >/dev/null 2>&1
print -r -- "inline_status=$?"
export KUBECTL_ARGS_LOG="$WORK/args-fail.log"
export KUBECTL_STDIN_LOG="$WORK/stdin-fail.yaml"
export KUBECTL_FAIL=1
printf 's3cr3t\n' | k-secret-create demo password
print -r -- "failure_status=$?"
ZSH

  run env REPO="$repo" WORK="$work" \
    KUBECTL_ARGS_LOG="$work/args.log" \
    KUBECTL_STDIN_LOG="$work/stdin.yaml" \
    KUBECTL_FAIL=0 PATH="$work/bin:$PATH" zsh -f "$work/secret.zsh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"success_status=0"* ]]
  [[ "$output" == *"inline_status=1"* ]]
  [[ "$output" == *"failure_status=1"* ]]
  [[ "$output" != *"s3cr3t"* ]]
  [ "$(printf '%s\n' "$output" | grep -c 'Secret created' || true)" -eq 1 ]

  grep -Fqx 'ARG:[apply]' "$work/args.log"
  grep -Fqx 'ARG:[-f]' "$work/args.log"
  grep -Fqx 'ARG:[-]' "$work/args.log"
  ! grep -Fq 's3cr3t' "$work/args.log"
  ! grep -Fq 's3cr3t' "$work/stdin.yaml"
  grep -Fq 'password: czNjcjN0' "$work/stdin.yaml"
  ! grep -Fq 'leaked' "$work/args-fail.log"
  ! grep -Fq 's3cr3t' "$work/args-fail.log"
  ! grep -Fq 's3cr3t' "$work/stdin-fail.yaml"
}

@test "git-stage stages filenames with spaces without word splitting" {
  mkdir -p "$work/bin" "$work/home" "$work/repo"
  cat > "$work/bin/fzf" <<'EOF'
#!/bin/sh
{ printf '%s\n' "$@"; } > "$FZF_ARGS_LOG"
cat
EOF
  chmod +x "$work/bin/fzf"

  env HOME="$work/home" git -C "$work/repo" init -q
  env HOME="$work/home" git -C "$work/repo" config user.email test@example.com
  env HOME="$work/home" git -C "$work/repo" config user.name Test
  printf 'one\n' > "$work/repo/tracked file.txt"
  env HOME="$work/home" git -C "$work/repo" add .
  env HOME="$work/home" git -C "$work/repo" -c core.hooksPath=/dev/null commit -qm "test: init"
  printf 'two\n' >> "$work/repo/tracked file.txt"
  printf 'new\n' > "$work/repo/new file.txt"

  cat > "$work/stage.zsh" <<'ZSH'
has() { command -v -- "$1" >/dev/null 2>&1 }
log_debug() { : }
log_info() { : }
log_warn() { : }
log_error() { : }
source "$REPO/functions/git-helpers.zsh"
cd "$REPO_DIR" || exit 10
git-stage || exit 11
git diff --cached --name-only -z | while IFS= read -r -d '' file; do
  print -r -- "STAGED:[$file]"
done
ZSH

  run env REPO="$repo" REPO_DIR="$work/repo" FZF_ARGS_LOG="$work/fzf-args.log" \
    HOME="$work/home" PATH="$work/bin:$PATH" zsh -f "$work/stage.zsh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"STAGED:[tracked file.txt]"* ]]
  [[ "$output" == *"STAGED:[new file.txt]"* ]]
  grep -Fqx -- '--read0' "$work/fzf-args.log"
  grep -Fqx -- '--print0' "$work/fzf-args.log"
}

@test "grhh shows context, asks for confirmation, and only resets when confirmed" {
  mkdir -p "$work/home" "$work/repo"
  env HOME="$work/home" git -C "$work/repo" init -q
  env HOME="$work/home" git -C "$work/repo" config user.email test@example.com
  env HOME="$work/home" git -C "$work/repo" config user.name Test
  printf 'one\n' > "$work/repo/tracked"
  env HOME="$work/home" git -C "$work/repo" add .
  env HOME="$work/home" git -C "$work/repo" -c core.hooksPath=/dev/null commit -qm "test: init"
  printf 'two\n' >> "$work/repo/tracked"
  printf 'keep\n' > "$work/repo/untracked.txt"

  cat > "$work/grhh.zsh" <<'ZSH'
has() { command -v -- "$1" >/dev/null 2>&1 }
log_debug() { : }
log_info() { : }
log_warn() { : }
log_error() { : }
source "$REPO/functions/git-helpers.zsh"
confirm() { return "$CONFIRM_RC"; }
cd "$REPO_DIR" || exit 10
CONFIRM_RC=1
grhh >/dev/null 2>&1
print -r -- "cancel_status=$?"
[[ "$(cat tracked)" == $'one\ntwo' ]] && print -r -- "cancel_preserved=yes"
CONFIRM_RC=0
grhh >/dev/null 2>&1
print -r -- "confirm_status=$?"
[[ "$(cat tracked)" == "one" ]] && print -r -- "confirm_reset=yes"
[[ -f untracked.txt ]] && print -r -- "untracked_kept=yes"
ZSH

  run env REPO="$repo" REPO_DIR="$work/repo" HOME="$work/home" zsh -f "$work/grhh.zsh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"cancel_status=1"* ]]
  [[ "$output" == *"cancel_preserved=yes"* ]]
  [[ "$output" == *"confirm_status=0"* ]]
  [[ "$output" == *"confirm_reset=yes"* ]]
  [[ "$output" == *"untracked_kept=yes"* ]]
}

@test "dkprune shows context, asks, and keeps volumes unless requested" {
  mkdir -p "$work/bin"
  cat > "$work/bin/docker" <<'EOF'
#!/bin/sh
{ printf 'ARG:[%s]\n' "$@"; printf '%s\n' '---'; } >> "$DOCKER_LOG"
exit 0
EOF
  chmod +x "$work/bin/docker"

  cat > "$work/dkprune.zsh" <<'ZSH'
has() { command -v -- "$1" >/dev/null 2>&1 }
has_any() { local n; for n in "$@"; do has "$n" && return 0; done; return 1 }
log_debug() { : }
log_info() { : }
log_warn() { : }
log_error() { : }
source "$REPO/functions/docker-helpers.zsh"
confirm() { return "$CONFIRM_RC"; }
CONFIRM_RC=1
export DOCKER_LOG="$WORK/cancel.log"
dkprune >/dev/null 2>&1
print -r -- "cancel_status=$?"
CONFIRM_RC=0
export DOCKER_LOG="$WORK/confirm.log"
dkprune >/dev/null 2>&1
print -r -- "confirm_status=$?"
export DOCKER_LOG="$WORK/volumes.log"
dkprune --volumes >/dev/null 2>&1
print -r -- "volumes_status=$?"
ZSH

  run env REPO="$repo" WORK="$work" PATH="$work/bin:$PATH" zsh -f "$work/dkprune.zsh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"cancel_status=1"* ]]
  [[ "$output" == *"confirm_status=0"* ]]
  [[ "$output" == *"volumes_status=0"* ]]

  grep -Fqx 'ARG:[df]' "$work/cancel.log"
  ! grep -Fq 'ARG:[prune]' "$work/cancel.log"
  grep -Fqx 'ARG:[prune]' "$work/confirm.log"
  grep -Fqx 'ARG:[-af]' "$work/confirm.log"
  ! grep -Fq 'ARG:[--volumes]' "$work/confirm.log"
  grep -Fqx 'ARG:[--volumes]' "$work/volumes.log"
}

@test "serve binds loopback by default and respects an explicit bind" {
  cat > "$work/serve.zsh" <<'ZSH'
log_debug() { : }
log_info() { printf 'INFO:'; printf "$1" "${@:2}"; printf '\n'; }
python3() { print -r -- "PY:$*"; }
source "$REPO/functions/_helpers.zsh"
serve 8123
serve 8123 --bind 0.0.0.0
serve 8123 --bind=0.0.0.0
serve 8123 --directory /tmp
ZSH

  run env REPO="$repo" zsh -f "$work/serve.zsh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"PY:-m http.server 8123 --bind 127.0.0.1"* ]]
  [[ "$output" == *"PY:-m http.server 8123 --bind 0.0.0.0"* ]]
  [[ "$output" == *"PY:-m http.server 8123 --bind=0.0.0.0"* ]]
  [[ "$output" == *"PY:-m http.server 8123 --bind 127.0.0.1 --directory /tmp"* ]]
}

@test "clip-secure only clears the clipboard when it still contains our text" {
  cat > "$work/clip.zsh" <<'ZSH'
log_info() { : }
log_debug() { : }
source "$REPO/functions/_helpers.zsh"
clip() { : }
paste_clip() { printf '%s' "$SIM_CLIP"; }
pbcopy() { cat >/dev/null; print -r -- cleared >> "$CLEAR_LOG"; }
sleep() { : }
export ZSH_PLATFORM=darwin
clip-secure "same text" 0
/bin/sleep 0.5
ZSH

  run env REPO="$repo" SIM_CLIP="same text" CLEAR_LOG="$work/clear-same.log" zsh -f "$work/clip.zsh"
  [ "$status" -eq 0 ]
  [ "$(grep -c '^cleared$' "$work/clear-same.log")" -eq 1 ]

  run env REPO="$repo" SIM_CLIP="new text" CLEAR_LOG="$work/clear-changed.log" zsh -f "$work/clip.zsh"
  [ "$status" -eq 0 ]
  [ ! -e "$work/clear-changed.log" ]
}

@test "ssh-restore validates zip members, installs securely, and reports failures" {
  mkdir -p "$work/home"
  python3 - "$work" <<'PY'
import os
import sys
import zipfile

root = sys.argv[1]
archives = {
    "good.zip": {
        "id_test": "PRIVATEKEY\n",
        "id_test.pub": "ssh-ed25519 AAAA test\n",
        "config": "Host example\n",
    },
    "traversal.zip": {"../evil": "x", "id_trav": "x"},
    "badname.zip": {"id_test": "x", "notes.txt": "x"},
}
for name, members in archives.items():
    with zipfile.ZipFile(os.path.join(root, name), "w") as handle:
        for member, content in members.items():
            handle.writestr(member, content)
with open(os.path.join(root, "broken.zip"), "w", encoding="utf-8") as handle:
    handle.write("not a zip\n")
PY

  cat > "$work/restore.zsh" <<'ZSH'
has() { command -v -- "$1" >/dev/null 2>&1 }
log_debug() { : }
log_info() { : }
log_error() { : }
log_warn() { : }
source "$REPO/tools/ssh.zsh"
confirm() { return 0; }
ssh-fix-perms() { :; }
ssh-keys-load() { :; }
ssh-restore "$ZIP_GOOD" >/dev/null 2>&1
print -r -- "good_status=$?"
ssh-restore "$ZIP_TRAVERSAL" >/dev/null 2>&1
print -r -- "traversal_status=$?"
ssh-restore "$ZIP_BADNAME" >/dev/null 2>&1
print -r -- "badname_status=$?"
ssh-restore "$ZIP_BROKEN" >/dev/null 2>&1
print -r -- "broken_status=$?"
ZSH

  run env REPO="$repo" HOME="$work/home" \
    ZIP_GOOD="$work/good.zip" ZIP_TRAVERSAL="$work/traversal.zip" \
    ZIP_BADNAME="$work/badname.zip" ZIP_BROKEN="$work/broken.zip" \
    zsh -f "$work/restore.zsh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"good_status=0"* ]]
  [[ "$output" == *"traversal_status=1"* ]]
  [[ "$output" == *"badname_status=1"* ]]
  [[ "$output" == *"broken_status=1"* ]]

  [ "$(python3 -c 'import os,sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777))' "$work/home/.ssh/id_test")" = "0o600" ]
  [ "$(python3 -c 'import os,sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777))' "$work/home/.ssh/id_test.pub")" = "0o644" ]
  [ "$(python3 -c 'import os,sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777))' "$work/home/.ssh/config")" = "0o600" ]
  [ ! -e "$work/home/.ssh/id_trav" ]
  [ ! -e "$work/home/.ssh/notes.txt" ]
  [ ! -e "$work/evil" ]
}

@test "ssh-backup refuses to fall back to a weak zip password" {
  mkdir -p "$work/home/.ssh"
  printf 'PRIVATEKEY\n' > "$work/home/.ssh/id_test"
  chmod 600 "$work/home/.ssh/id_test"

  cat > "$work/backup.zsh" <<'ZSH'
has() { [[ "$1" == age || "$1" == gpg ]] && return 1; command -v -- "$1" >/dev/null 2>&1 }
log_debug() { : }
log_info() { : }
log_error() { : }
log_warn() { : }
source "$REPO/tools/ssh.zsh"
ssh-backup "$OUT" >/dev/null 2>&1
print -r -- "backup_status=$?"
ZSH

  run env REPO="$repo" HOME="$work/home" OUT="$work/backups" zsh -f "$work/backup.zsh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"backup_status=1"* ]]
  [ -z "$(find "$work/backups" -name 'ssh-keys-*' -print -quit 2>/dev/null)" ]
}
