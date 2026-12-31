#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/legacy-paths.bats
# @description Bats tests for v3 path migration in shell helpers, update
#              orchestration and topgrade dotfiles synchronisation.
# @author      ca971
# @license     MIT
# @since       2026-12-19
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "assigned helpers do not reference the removed top-level config tree" {
  local files=(
    "$repo/tools/git.zsh"
    "$repo/tools/gpg.zsh"
    "$repo/tools/nix.zsh"
    "$repo/tools/topgrade.zsh"
    "$repo/tools/colima.zsh"
    "$repo/tools/yt-dlp.zsh"
    "$repo/tools/mise.zsh"
    "$repo/tools/atuin.zsh"
    "$repo/functions/update.zsh"
    "$repo/home/dot_config/topgrade.toml"
  )

  local f
  for f in "${files[@]}"; do
    run grep -nE 'DOTFILES_DIR[^[:space:]]*/config/' "$f"
    [ "$status" -eq 1 ] || {
      echo "stale v1 path in $f:"
      echo "$output"
      return 1
    }
  done
}

@test "git signing trusts the deployed SSH allowed signers file" {
  run git config --includes --file "$HOME/.gitconfig" --get gpg.ssh.allowedSignersFile
  [ "$status" -eq 0 ]
  [ "$output" = "~/.ssh/allowed_signers" ]
  [ -f "$HOME/.ssh/allowed_signers" ]

  grep -Fq 'GIT_ALLOWED_SIGNERS="${HOME}/.ssh/allowed_signers"' "$repo/tools/git.zsh"
  ! grep -Fq 'config/git/.allowed_signers' "$repo/tools/git.zsh"
  ! grep -Fq 'GIT_TEMPLATES' "$repo/tools/git.zsh"
  ! grep -Fq 'git-templates-' "$repo/tools/git.zsh"
}

@test "nix helpers target the deployed flake and do not promise templates" {
  [ -f "$HOME/.config/nix/flake.nix" ]
  ! grep -Fq 'templates =' "$HOME/.config/nix/flake.nix"

  grep -Fq 'NIX_FLAKE_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/nix"' "$repo/tools/nix.zsh"
  ! grep -Fq 'nix-new' "$repo/tools/nix.zsh"
  ! grep -Fq 'nix-flake-init' "$repo/tools/nix.zsh"
  ! grep -Fq 'nix flake init' "$repo/tools/nix.zsh"
  ! grep -Fq '~/dotfiles/config/nix' "$repo/tools/nix.zsh"
}

@test "nix-dev resolves the flake from the deployed config directory" {
  cat >"$tmp/check-nix.zsh" <<'EOF'
has() { return 0; }
log_info() { :; }
log_error() { :; }
log_debug() { :; }
nix() { print -r -- "$*" >> "$HOME/nix-calls"; }
source "$DOTFILES_DIR/tools/nix.zsh"
nix-dev python
EOF

  run env -u NIX_CONF_DIR DOTFILES_DIR="$repo" zsh -f "$tmp/check-nix.zsh"
  [ "$status" -eq 0 ]
  grep -Fxq "develop path:${XDG_CONFIG_HOME}/nix#python" "$HOME/nix-calls"
}

@test "update helpers use the dotfiles repo and the SSOT generator task" {
  grep -Fq '"${DOTFILES_DIR}/bin/dotfiles-sync.sh"' "$repo/functions/update.zsh"
  grep -Fq "sh -c 'cd \"\$1\" && just generate'" "$repo/functions/update.zsh"
  ! grep -Fq 'ssot/generators/generate-all.sh' "$repo/functions/update.zsh"
  ! grep -Fq 'git -C "${ZDOTDIR}" pull' "$repo/functions/update.zsh"
  ! grep -Fq 'git -C "${ZDOTDIR}" fetch' "$repo/functions/update.zsh"
}

@test "zsh-update-check distinguishes fetch errors from available updates" {
  cat >"$tmp/check-update.zsh" <<'EOF'
has() { return 1; }
log_debug() { :; }
log_error() { :; }
log_info() { :; }
log_warn() { :; }
log_success() { :; }
source "$DOTFILES_DIR/functions/update.zsh"
git() {
  case "$FAKE_GIT_MODE" in
    error) print -u2 -- "fatal: network unavailable"; return 128 ;;
    changes) print -- "deadbeef refs/remotes/origin/main"; return 0 ;;
    *) return 0 ;;
  esac
}
zsh-update-check
EOF

  run env DOTFILES_DIR="$repo" FAKE_GIT_MODE=error zsh -f "$tmp/check-update.zsh"
  [ "$status" -eq 0 ]
  [[ "$output" != *"updates available"* ]]
  [[ "$output" == *"check failed"* ]]

  run env DOTFILES_DIR="$repo" FAKE_GIT_MODE=changes zsh -f "$tmp/check-update.zsh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"updates available"* ]]

  run env DOTFILES_DIR="$repo" FAKE_GIT_MODE=clean zsh -f "$tmp/check-update.zsh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"up to date"* ]]
}

@test "topgrade pulls, regenerates and applies dotfiles without masking errors" {
  run python3 - "$repo/home/dot_config/topgrade.toml" <<'PY'
import sys
import tomllib
from pathlib import Path

with open(sys.argv[1], "rb") as stream:
    config = tomllib.load(stream)

pre = "\n".join(config.get("pre_commands", {}).values())
post = "\n".join(config.get("post_commands", {}).values())
sequence = pre + "\n" + post

repo = Path(sys.argv[1]).resolve().parents[2]
sync_script = (repo / "bin/dotfiles-sync.sh").read_text()
assert "dotfiles-sync.sh" in pre
assert "git pull --rebase --autostash" in sync_script
assert "just generate" in post
assert "just apply" in post
assert sequence.index("dotfiles-sync.sh") < sequence.index("just generate") < sequence.index("just apply")
assert "|| echo" not in pre
assert "|| echo" not in post
assert "--force" not in sequence
PY
  [ "$status" -eq 0 ]

  [ -f "$HOME/.config/topgrade.toml" ]
  grep -Fq 'just apply' "$HOME/.config/topgrade.toml"
  ! grep -Fq 'ssot/generators' "$HOME/.config/topgrade.toml"
}
