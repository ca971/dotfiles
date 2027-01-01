#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/git.bats
# @description Bats tests for Git configuration, signing, and managed hooks.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "git config is rendered with XDG-managed paths" {
  run git config --includes --file "$HOME/.gitconfig" --get init.defaultBranch
  [ "$status" -eq 0 ]
  [ "$output" = "main" ]

  run git config --includes --file "$HOME/.gitconfig" --get core.hooksPath
  [ "$status" -eq 0 ]
  [ "$output" = "~/.config/git/hooks" ]

  run git config --includes --file "$HOME/.gitconfig" --get init.templateDir
  [ "$status" -ne 0 ]
}

@test "git template assets and hooks are deployed" {
  [ -f "$HOME/.config/git/ignore" ]
  [ -f "$HOME/.config/git/attributes" ]
  [ -f "$HOME/.config/git/commit-template" ]
  [ -x "$HOME/.config/git/hooks/pre-commit" ]
  [ -x "$HOME/.config/git/hooks/commit-msg" ]
}

@test "the central hook directory is the single deployed copy" {
  for hook in commit-msg post-merge pre-commit pre-push; do
    [ -x "$HOME/.config/git/hooks/$hook" ]
    cmp -s "$repo/home/dot_config/git/hooks/executable_$hook" "$HOME/.config/git/hooks/$hook"
  done
  cmp -s "$repo/home/dot_config/git/hooks/_lib.sh" "$HOME/.config/git/hooks/_lib.sh"
  [ ! -e "$HOME/.git-templates" ]
  [ ! -e "$HOME/.config/git/hooks/pre-commit.sample" ]
}

@test "a fresh git init uses the central hooks without copying them" {
  fresh="$tmp/fresh-repo"
  git init -q "$fresh"
  git -C "$fresh" config user.name "Hook Test"
  git -C "$fresh" config user.email "hook-test@example.invalid"
  git -C "$fresh" config commit.gpgsign false

  run bash -c 'cd "$1" && git rev-parse --git-path hooks' _ "$fresh"
  [ "$status" -eq 0 ]
  [ "$output" = "$HOME/.config/git/hooks" ]
  [ ! -e "$fresh/.git/hooks/pre-commit" ]
  [ ! -e "$fresh/.git/hooks/commit-msg" ]

  printf 'hello\n' > "$fresh/file.txt"
  git -C "$fresh" add file.txt
  run git -C "$fresh" commit -m "bad message"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Invalid commit message format"* ]]
}

@test "git hooks reports the active directory and detects overrides or leftovers" {
  cd "$repo"
  run "$HOME/.local/bin/git-hooks" --check
  [ "$status" -eq 0 ]
  [[ "$output" == *"Git hooks OK: 4 managed hooks in $HOME/.config/git/hooks"* ]]

  run "$HOME/.local/bin/git-hooks"
  [ "$status" -eq 0 ]
  [[ "$output" == *"core.hooksPath: ~/.config/git/hooks"* ]]
  [[ "$output" == *"local override: none"* ]]
  [[ "$output" == *"init.templateDir: unset"* ]]
  [[ "$output" == *"inactive copies in $repo/.git/hooks: 0"* ]]

  fresh="$tmp/overridden-repo"
  git init -q "$fresh"
  git -C "$fresh" config core.hooksPath .git/hooks
  run bash -c 'cd "$1" && "$2" --check' _ "$fresh" "$HOME/.local/bin/git-hooks"
  [ "$status" -ne 0 ]
  [[ "$output" == *"local core.hooksPath override is set: .git/hooks"* ]]
  [[ "$output" == *"/overridden-repo/.git/hooks (expected"* ]]

  git -C "$fresh" config --unset core.hooksPath
  printf '#!/bin/sh\nexit 0\n' > "$fresh/.git/hooks/pre-commit"
  chmod +x "$fresh/.git/hooks/pre-commit"
  run bash -c 'cd "$1" && "$2" --check' _ "$fresh" "$HOME/.local/bin/git-hooks"
  [ "$status" -ne 0 ]
  [[ "$output" == *"inactive hook copies found in"* ]]
  [[ "$output" == *"/overridden-repo/.git/hooks"* ]]
}

@test "git hooks --all checks every HEAD file through a temporary worktree" {
  fresh="$tmp/all-files-repo"
  git init -q "$fresh"
  git -C "$fresh" config user.name "Hook Test"
  git -C "$fresh" config user.email "hook-test@example.invalid"
  git -C "$fresh" config commit.gpgsign false
  printf '{"ok": true}\n' > "$fresh/data.json"
  printf '[pre-commit]\nenable = json-syntax\n' > "$fresh/.githooks.conf"
  git -C "$fresh" add data.json
  git -C "$fresh" commit -q --no-verify -m "test: valid json"

  run bash -c 'cd "$1" && "$2" --all' _ "$fresh" "$HOME/.local/bin/git-hooks"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Git hooks --all: pre-commit checks on HEAD"* ]]
  [[ "$output" == *"JSON syntax"* ]]
  [ "$(git -C "$fresh" worktree list --porcelain | grep -c '^worktree ')" -eq 1 ]

  printf '{bad json\n' > "$fresh/data.json"
  git -C "$fresh" add data.json
  git -C "$fresh" commit -q --no-verify -m "test: invalid json"
  run bash -c 'cd "$1" && "$2" --all' _ "$fresh" "$HOME/.local/bin/git-hooks"
  [ "$status" -ne 0 ]
  [[ "$output" == *"JSON syntax errors"* ]]
  [ "$(git -C "$fresh" worktree list --porcelain | grep -c '^worktree ')" -eq 1 ]
}

@test "git hooks --formatters lists formatters and lint-only extensions" {
  cd "$repo"
  run "$HOME/.local/bin/git-hooks" --formatters
  [ "$status" -eq 0 ]
  [[ "$output" == *"ruff format <file.py>"* ]]
  [[ "$output" == *"stylua <file.lua>"* ]]
  [[ "$output" == *"tombi format <file.toml>"* ]]
  [[ "$output" == *"prettier --write <file>"* ]]
  [[ "$output" == *".vue .hbs .handlebars prettier --write <file>"* ]]
  [[ "$output" == *"clang-format -i <file>"* ]]
  [[ "$output" == *"shfmt -w <file>"* ]]
  [[ "$output" == *"fish_indent --write <file>"* ]]
  [[ "$output" == *"gofmt -w <file.go>"* ]]
  [[ "$output" == *"rustfmt <file.rs>"* ]]
  [[ "$output" == *"terraform fmt <file.tf>"* ]]
  [[ "$output" == *"Lint or syntax checks"* ]]
  [[ "$output" == *"shellcheck <file>"* ]]
  [[ "$output" == *"After formatting: git add -- <file>"* ]]

  run "$HOME/.local/bin/git-hooks" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"--formatters"* ]]
}

@test "git cheatsheet helper is deployed and reachable through the alias" {
  [ -x "$HOME/.local/bin/git-cheatsheet" ]
  run env PATH="$HOME/.local/bin:$PATH" git cheatsheet -h
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: git cheatsheet"* ]]
}

@test "git config is a thin include root with managed modules" {
  [ "$(wc -l < "$HOME/.gitconfig")" -lt 70 ]
  for module in 10-signing.gitconfig 20-core.gitconfig 30-ui.gitconfig \
    40-services.gitconfig 50-maintenance.gitconfig 60-aliases.gitconfig; do
    [ -f "$HOME/.config/git/config.d/$module" ]
  done
  [ -f "$repo/home/dot_config/git/config.d/40-services.gitconfig.tmpl" ]
  ! grep -q 'includeIf' "$HOME/.gitconfig"

  run git config --includes --file "$HOME/.gitconfig" --get-all include.path
  [ "$status" -eq 0 ]
  [ "$(printf '%s\n' "$output" | wc -l | tr -d ' ')" -eq 7 ]
  [[ "$output" == *"~/.config/git/local.gitconfig"* ]]
  [[ "$output" == *"~/.config/git/config.d/60-aliases.gitconfig"* ]]

  mkdir -p "$HOME/dev/sample"
  git init -q "$HOME/dev/sample"
  run git -C "$HOME/dev/sample" config --get-all include.path
  [ "$status" -eq 0 ]
  [ "$(printf '%s\n' "$output" | wc -l | tr -d ' ')" -eq 7 ]

  run git config --includes --file "$HOME/.gitconfig" --get delta.hyperlinks-file-link-format
  [ "$status" -eq 0 ]
  [ "$output" = "file://{path}#L{line}" ]

  run git config --includes --file "$HOME/.gitconfig" --get credential.helper
  if [ "$(uname -s)" = "Darwin" ]; then
    [ "$status" -eq 0 ]
    [ "$output" = osxkeychain ]
  else
    [ "$status" -ne 0 ]
  fi
}

@test "git config fixes divergent pulls and tightens push and identity policy" {
  run git config --includes --file "$HOME/.gitconfig" --get pull.rebase
  [ "$status" -eq 0 ]
  [ "$output" = true ]

  run git config --includes --file "$HOME/.gitconfig" --get pull.ff
  [ "$status" -ne 0 ]

  run git config --includes --file "$HOME/.gitconfig" --get push.default
  [ "$status" -eq 0 ]
  [ "$output" = simple ]

  run git config --includes --file "$HOME/.gitconfig" --get user.useConfigOnly
  [ "$status" -eq 0 ]
  [ "$output" = true ]
}

@test "destructive aliases require git-confirm and wip requires explicit paths" {
  run git config --includes --file "$HOME/.gitconfig" --get alias.hard
  [ "$output" = "!git-confirm reset --hard HEAD" ]
  run git config --includes --file "$HOME/.gitconfig" --get alias.nuke
  [[ "$output" == *"!git-confirm reset --hard HEAD"* ]]
  run git config --includes --file "$HOME/.gitconfig" --get alias.clean-all
  [[ "$output" == *"!git-confirm clean -fd"* ]]
  run git config --includes --file "$HOME/.gitconfig" --get alias.wip
  [[ "$output" != *"add -A"* ]]
  [[ "$output" == *"git add --"* ]]
  run git config --includes --file "$HOME/.gitconfig" --get alias.deploy
  [ "$output" = "!git push && gh run watch" ]
  run git config --includes --file "$HOME/.gitconfig" --get alias.prm
  [ "$output" = "!gh pr merge --auto" ]
  run git config --includes --file "$HOME/.gitconfig" --get alias.gone
  [[ "$output" == *"git branch -d"* ]]
  [[ "$output" != *"branch -D"* ]]

  export PATH="$HOME/.local/bin:$PATH"
  work="$tmp/confirm-repo"
  git init -q "$work"
  git -C "$work" config user.name "Hook Test"
  git -C "$work" config user.email "hook-test@example.invalid"
  git -C "$work" config commit.gpgsign false
  printf 'base\n' > "$work/tracked"
  git -C "$work" add tracked
  git -C "$work" commit -q --no-verify -m "test: base"

  printf 'changed\n' > "$work/tracked"
  run bash -c 'printf "n\n" | git -C "$1" hard' _ "$work"
  [ "$status" -ne 0 ]
  [ "$(cat "$work/tracked")" = changed ]
  [[ "$output" == *"Cancelled."* ]]

  run bash -c 'printf "y\n" | git -C "$1" hard' _ "$work"
  [ "$status" -eq 0 ]
  [ "$(cat "$work/tracked")" = base ]

  run bash -c 'printf "changed\n" > "$1/tracked"; cd "$1" && git wip' _ "$work"
  [ "$status" -ne 0 ]
  [[ "$output" == *"usage: git wip <path>..."* ]]
}

@test "git signing-doctor fails closed without an identity" {
  run "$HOME/.local/bin/git-signing-doctor"
  [ "$status" -ne 0 ]
  [[ "$output" == *"user.name and user.email must both be configured"* ]]

  run "$HOME/.local/bin/git-signing-doctor" --if-configured
  [ "$status" -eq 0 ]
  [[ "$output" == *"skipped (no personal signing key configured)"* ]]
}

@test "git signing-doctor requires the namespace and accepts a valid signer" {
  export PATH="$HOME/.local/bin:$PATH"
  work="$tmp/signing-doctor-repo"
  key="$tmp/id_signing_doctor"
  git init -q "$work"
  git -C "$work" config user.name "Signing Doctor"
  git -C "$work" config user.email "signing-doctor@example.invalid"
  ssh-keygen -q -t ed25519 -N '' -C signing-doctor -f "$key"
  blob=$(awk '{print $2}' "$key.pub")
  printf '%s namespaces="git" %s %s\n' \
    "signing-doctor@example.invalid" "$(awk '{print $1}' "$key.pub")" "$blob" > "$tmp/allowed_signers"
  git -C "$work" config user.signingkey "$key.pub"
  git -C "$work" config gpg.ssh.allowedSignersFile "$tmp/allowed_signers"
  printf 'signed\n' > "$work/file.txt"
  git -C "$work" add file.txt

  run git -C "$work" commit -q --no-verify -m "test: signed fixture"
  [ "$status" -eq 0 ]
  run git -C "$work" verify-commit HEAD
  [ "$status" -eq 0 ]

  run git -C "$work" signing-doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"allowed_signers trusts this key for signing-doctor@example.invalid in the Git namespace"* ]]
  [[ "$output" == *"private signing key has no passphrase"* ]]

  start_test_ssh_agent || skip "ssh-agent unavailable"
  ssh-add "$key" > /dev/null 2>&1
  run git -C "$work" signing-doctor --agent
  [ "$status" -eq 0 ]
  [[ "$output" == *"signing key is loaded in the SSH agent"* ]]
  [[ "$output" == *"signing key is usable by the SSH agent"* ]]

  sed 's/ namespaces="git"//' "$tmp/allowed_signers" > "$tmp/allowed_no_namespace"
  git -C "$work" config gpg.ssh.allowedSignersFile "$tmp/allowed_no_namespace"
  run git -C "$work" signing-doctor
  [ "$status" -ne 0 ]
  [[ "$output" == *'lacks namespaces="git"'* ]]
}

@test "git-ssh-auth accepts a validated ControlPersist duration" {
  mkdir -p "$tmp/bin"
  cat > "$tmp/bin/ssh" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$SSH_CALL_LOG"
if [ "$1" = "-O" ]; then
  exit "${SSH_MASTER_PRESENT:-1}"
fi
printf "Hi ca971! You've successfully authenticated, but GitHub does not provide shell access.\n" >&2
exit 1
EOF
  chmod +x "$tmp/bin/ssh"

  cat > "$tmp/ssh-auth.zsh" <<'ZSH'
log_debug() { :; }
source "$REPO/tools/git.zsh"
git-ssh-auth 8h; print -r -- "rc_8h=$?"
git-ssh-auth; print -r -- "rc_default=$?"
git-ssh-auth 1h30m; print -r -- "rc_combined=$?"
export SSH_MASTER_PRESENT=0
git-ssh-auth 30m; print -r -- "rc_reuse=$?"
unset SSH_MASTER_PRESENT
git-ssh-auth 0; print -r -- "rc_zero=$?"
git-ssh-auth yes; print -r -- "rc_yes=$?"
git-ssh-auth 8x; print -r -- "rc_bad_unit=$?"
git-ssh-auth 8h extra; print -r -- "rc_extra=$?"
ZSH

  run env REPO="$repo" PATH="$tmp/bin:$PATH" SSH_CALL_LOG="$tmp/ssh.log" \
    zsh -f "$tmp/ssh-auth.zsh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"rc_8h=0"* ]]
  [[ "$output" == *"rc_default=0"* ]]
  [[ "$output" == *"rc_combined=0"* ]]
  [[ "$output" == *"rc_reuse=0"* ]]
  [[ "$output" == *"Reusing the existing GitHub SSH master; its ControlPersist is unchanged."* ]]
  [[ "$output" == *"rc_zero=2"* ]]
  [[ "$output" == *"rc_yes=2"* ]]
  [[ "$output" == *"rc_bad_unit=2"* ]]
  [[ "$output" == *"rc_extra=2"* ]]
  [[ "$output" == *"invalid duration"* ]]
  [ "$(grep -c '^-O check github.com$' "$tmp/ssh.log")" -eq 4 ]
  [ "$(grep -c -- '-T git@github.com' "$tmp/ssh.log")" -eq 4 ]
  grep -Fqx -- '-o ControlPersist=8h -T git@github.com' "$tmp/ssh.log"
  grep -Fqx -- '-o ControlPersist=1h30m -T git@github.com' "$tmp/ssh.log"
  grep -Fqx -- '-o ControlPersist=30m -T git@github.com' "$tmp/ssh.log"
}
