#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/dot.bats
# @description Bats checks for the small v3 dot CLI and just delegation.
# @author      ca971
# @license     MIT
# @since       2026-12-21
# @see         home/dot_local/bin/executable_dot, docs/DOT.md
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "dot CLI reports version, help, status and themes" {
  dot_bin="$HOME/.local/bin/dot"
  [ -x "$dot_bin" ]

  run env DOTFILES_DIR="$repo" "$dot_bin" version
  [ "$status" -eq 0 ]
  [ "$output" = "dot 3.3.0" ]

  run env DOTFILES_DIR="$repo" "$dot_bin" help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: dot <command>"* ]]
  [[ "$output" == *"dot doctor"* ]]

  run env -u STARSHIP_THEME -u STARSHIP_CONFIG DOTFILES_DIR="$repo" \
    "$dot_bin" status
  [ "$status" -eq 0 ]
  [[ "$output" == *"dotfiles  $repo"* ]]
  [[ "$output" == *"theme     unknown"* ]]

  run env DOTFILES_DIR="$repo" "$dot_bin" theme list
  [ "$status" -eq 0 ]
  [[ "$output" == *"powerline"* ]]
  [[ "$output" == *"minimal"* ]]
  [[ "$output" == *"nerd"* ]]

  run env DOTFILES_DIR="$repo" "$dot_bin" no-such-command
  [ "$status" -ne 0 ]
  [[ "$output" == *"unknown command: no-such-command"* ]]
}

@test "dot CLI delegates just recipes from the repository root" {
  mkdir -p "$tmp/bin"
  cat > "$tmp/bin/just" <<'STUB'
#!/bin/sh
printf 'just-cwd=%s\n' "$PWD"
printf 'just-args=%s\n' "$*"
STUB
  chmod +x "$tmp/bin/just"
  cd "$tmp" || return 1

  run env PATH="$tmp/bin:$PATH" DOTFILES_DIR="$repo" \
    "$HOME/.local/bin/dot" doctor
  [ "$status" -eq 0 ]
  [ "$output" = "just-cwd=$repo
just-args=doctor" ]

  run env PATH="$tmp/bin:$PATH" DOTFILES_DIR="$repo" \
    "$HOME/.local/bin/dot" generate extra
  [ "$status" -eq 0 ]
  [ "$output" = "just-cwd=$repo
just-args=generate extra" ]
}

_dot_update_repos() {
  export GIT_AUTHOR_NAME=Tester GIT_AUTHOR_EMAIL=tester@example.com
  export GIT_COMMITTER_NAME=Tester GIT_COMMITTER_EMAIL=tester@example.com
  git init -q --bare -b main "$tmp/update-remote.git"
  git init -q -b main "$tmp/update-seed"
  mkdir -p "$tmp/update-nohooks"
  git -C "$tmp/update-seed" config core.hooksPath "$tmp/update-nohooks"
  git -C "$tmp/update-seed" config commit.gpgsign false
  git -C "$tmp/update-seed" remote add origin "$tmp/update-remote.git"
  printf 'one\n' > "$tmp/update-seed/file.txt"
  git -C "$tmp/update-seed" add file.txt
  git -C "$tmp/update-seed" commit -qm "chore: initial"
  git -C "$tmp/update-seed" push -q origin main
  git clone -q "$tmp/update-remote.git" "$tmp/update-work"
  git -C "$tmp/update-work" config core.hooksPath "$tmp/update-nohooks"
  git -C "$tmp/update-work" config commit.gpgsign false
  mkdir -p "$tmp/update-bin"
  cat > "$tmp/update-bin/just" <<'STUB'
#!/bin/sh
printf '%s\n' "$*" >> "$JUST_LOG"
STUB
  chmod +x "$tmp/update-bin/just"
}

@test "dot update fast-forwards and regenerates only when definitions change" {
  dot_bin="$HOME/.local/bin/dot"
  _dot_update_repos
  : > "$tmp/just.log"

  printf 'two\n' > "$tmp/update-seed/file.txt"
  git -C "$tmp/update-seed" commit -qam "feat: second"
  git -C "$tmp/update-seed" push -q origin main

  run env PATH="$tmp/update-bin:$PATH" JUST_LOG="$tmp/just.log" \
    DOTFILES_DIR="$tmp/update-work" "$dot_bin" update
  [ "$status" -eq 0 ]
  [[ "$output" == *"1 commit(s) to fast-forward"* ]]
  [[ "$output" == *"definitions unchanged"* ]]
  [ "$(git -C "$tmp/update-work" rev-parse HEAD)" = "$(git -C "$tmp/update-seed" rev-parse HEAD)" ]
  run cat "$tmp/just.log"
  [ "$output" = "apply
doctor" ]

  mkdir -p "$tmp/update-seed/definitions"
  printf '# sample\n' > "$tmp/update-seed/definitions/sample.toml"
  git -C "$tmp/update-seed" add definitions/sample.toml
  git -C "$tmp/update-seed" commit -qm "feat: definitions"
  git -C "$tmp/update-seed" push -q origin main
  : > "$tmp/just.log"

  run env PATH="$tmp/update-bin:$PATH" JUST_LOG="$tmp/just.log" \
    DOTFILES_DIR="$tmp/update-work" "$dot_bin" update
  [ "$status" -eq 0 ]
  [[ "$output" == *"definitions changed"* ]]
  run cat "$tmp/just.log"
  [ "$output" = "generate
apply
doctor" ]
}

@test "dot update dry-run changes nothing and refuses dirty or diverged trees" {
  dot_bin="$HOME/.local/bin/dot"
  _dot_update_repos
  : > "$tmp/just.log"

  printf 'two\n' > "$tmp/update-seed/file.txt"
  git -C "$tmp/update-seed" commit -qam "feat: second"
  git -C "$tmp/update-seed" push -q origin main
  before=$(git -C "$tmp/update-work" rev-parse HEAD)

  run env PATH="$tmp/update-bin:$PATH" JUST_LOG="$tmp/just.log" \
    DOTFILES_DIR="$tmp/update-work" "$dot_bin" update --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" == *"dry-run"* ]]
  [ "$(git -C "$tmp/update-work" rev-parse HEAD)" = "$before" ]
  [ ! -s "$tmp/just.log" ]

  printf 'dirty\n' >> "$tmp/update-work/file.txt"
  run env PATH="$tmp/update-bin:$PATH" JUST_LOG="$tmp/just.log" \
    DOTFILES_DIR="$tmp/update-work" "$dot_bin" update
  [ "$status" -ne 0 ]
  [[ "$output" == *"working tree is dirty"* ]]
  git -C "$tmp/update-work" checkout -- file.txt

  printf 'local\n' > "$tmp/update-work/local.txt"
  git -C "$tmp/update-work" add local.txt
  git -C "$tmp/update-work" commit -qm "feat: local"
  printf 'remote\n' > "$tmp/update-seed/remote.txt"
  git -C "$tmp/update-seed" add remote.txt
  git -C "$tmp/update-seed" commit -qm "feat: remote"
  git -C "$tmp/update-seed" push -q origin main

  run env PATH="$tmp/update-bin:$PATH" JUST_LOG="$tmp/just.log" \
    DOTFILES_DIR="$tmp/update-work" "$dot_bin" update
  [ "$status" -ne 0 ]
  [[ "$output" == *"diverged"* ]]
}

@test "dot update rolls back failed apply and supports manual rollback" {
  dot_bin="$HOME/.local/bin/dot"
  _dot_update_repos
  cat >"$tmp/update-bin/just" <<'STUB'
#!/bin/sh
printf '%s\n' "$*" >> "$JUST_LOG"
if [ "$1" = "apply" ]; then
  count=$(cat "$JUST_APPLY_COUNT" 2>/dev/null || printf '0')
  count=$((count + 1))
  printf '%s\n' "$count" > "$JUST_APPLY_COUNT"
  if [ "$count" -eq 1 ] && [ "${FAIL_FIRST_APPLY:-0}" = "1" ]; then
    exit 1
  fi
fi
STUB
  chmod +x "$tmp/update-bin/just"
  old=$(git -C "$tmp/update-work" rev-parse HEAD)
  printf 'two\n' >"$tmp/update-seed/file.txt"
  git -C "$tmp/update-seed" commit -qam "feat: second"
  git -C "$tmp/update-seed" push -q origin main

  : >"$tmp/just.log"
  rm -f "$tmp/apply-count"
  run env PATH="$tmp/update-bin:$PATH" JUST_LOG="$tmp/just.log" \
    JUST_APPLY_COUNT="$tmp/apply-count" FAIL_FIRST_APPLY=1 \
    DOTFILES_DIR="$tmp/update-work" "$dot_bin" update
  [ "$status" -ne 0 ]
  [[ "$output" == *"rolled back"* ]]
  [ "$(git -C "$tmp/update-work" rev-parse HEAD)" = "$old" ]

  : >"$tmp/just.log"
  rm -f "$tmp/apply-count"
  run env PATH="$tmp/update-bin:$PATH" JUST_LOG="$tmp/just.log" \
    JUST_APPLY_COUNT="$tmp/apply-count" DOTFILES_DIR="$tmp/update-work" \
    "$dot_bin" update
  [ "$status" -eq 0 ]
  new=$(git -C "$tmp/update-work" rev-parse HEAD)
  [ "$new" != "$old" ]

  run env PATH="$tmp/update-bin:$PATH" JUST_LOG="$tmp/just.log" \
    JUST_APPLY_COUNT="$tmp/apply-count" DOTFILES_DIR="$tmp/update-work" \
    "$dot_bin" update --rollback
  [ "$status" -eq 0 ]
  [[ "$output" == *"rolled back to"* ]]
  [ "$(git -C "$tmp/update-work" rev-parse HEAD)" = "$old" ]

  run env PATH="$tmp/update-bin:$PATH" JUST_LOG="$tmp/just.log" \
    JUST_APPLY_COUNT="$tmp/apply-count" DOTFILES_DIR="$tmp/update-work" \
    "$dot_bin" update --rollback
  [ "$status" -ne 0 ]
  [[ "$output" == *"no rollback state"* ]]
}
