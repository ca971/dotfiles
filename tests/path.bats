#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/path.bats
# @description Bats tests for PATH normalization, the pathshow audit and
#              shared mise-shim behavior.
# @author      ca971
# @license     MIT
# @since       2026-12-19
# @see         scripts/install-flatpak-apps.sh, home/dot_local/bin/executable_pathshow
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
  export DOTFILES_DIR="$repo"
  bash_bin=$(command -v bash)
}

teardown() {
  teardown_dotfiles
}

@test "pathshow reports duplicates, missing, empty and relative entries" {
  a="$tmp/path-a"
  b="$tmp/path-b"
  mkdir -p "$a" "$b"

  run env PATH="$a:$b:$a:relative::$a/missing" \
    "$bash_bin" "$HOME/.local/bin/pathshow" --check
  [ "$status" -eq 1 ]
  [[ "$output" == *"1 duplicate(s), 1 missing, 1 empty, 1 relative"* ]]

  run env PATH="$a:$b" "$bash_bin" "$HOME/.local/bin/pathshow" --check
  [ "$status" -eq 0 ]
  [[ "$output" == *"PATH OK: 2 entries"* ]]

  run env PATH="$a:$b:$b" "$bash_bin" "$HOME/.local/bin/pathshow"
  [ "$status" -eq 1 ]
  [[ "$output" == *"PATH: 3 entries, 1 duplicate(s), 0 missing"* ]]
  [[ "$output" == *"duplicate of #2"* ]]
}

@test "zsh path rebuild removes duplicates and orphans and orders priority dirs" {
  mkdir -p "$HOME/bin" "$HOME/dev/tools/bin" "$HOME/.local/bin" \
    "$XDG_DATA_HOME/mise/shims" "$XDG_DATA_HOME/pnpm/bin" \
    "$tmp/brew/bin" "$tmp/brew/sbin" "$tmp/cargo/bin" "$tmp/custom-bin"

  run env HOME="$HOME" DOTFILES_DIR="$repo" DEV_HOME="$HOME/dev" \
    XDG_DATA_HOME="$XDG_DATA_HOME" XDG_CACHE_HOME="$XDG_CACHE_HOME" \
    XDG_STATE_HOME="$XDG_STATE_HOME" XDG_BIN_HOME="$HOME/.local/bin" \
    HOMEBREW_PREFIX="$tmp/brew" CARGO_HOME="$tmp/cargo" \
    DOTFILES_TEST_CUSTOM="$tmp/custom-bin" \
    PATH="$HOME/bin:/usr/bin:/bin:/tmp/definitely-missing:$HOME/bin" \
    zsh -fc '
      source "$DOTFILES_DIR/home/dot_config/zsh/path.zsh"
      typeset +U path
      path=("$HOME/bin" "$HOMEBREW_PREFIX/bin" "/tmp/definitely-missing" "$DOTFILES_TEST_CUSTOM" "$HOME/.local/bin" "$HOME/bin" "/usr/bin" "/bin")
      _dotfiles_path_rebuild
      print -rl -- $path
    '
  [ "$status" -eq 0 ]
  printf '%s\n' "$output" > "$tmp/zsh-rebuilt"

  python3 - "$tmp/zsh-rebuilt" "$HOME" "$XDG_DATA_HOME" "$tmp/brew" "$tmp/custom-bin" <<'PY'
import sys
from pathlib import Path

raw_entries = Path(sys.argv[1]).read_text().splitlines()
assert all(Path(entry).is_dir() for entry in raw_entries), "missing PATH entry remained"
entries = [str(Path(entry)) for entry in raw_entries]
home = Path(sys.argv[2])
data = Path(sys.argv[3])
brew = Path(sys.argv[4])
custom = str(Path(sys.argv[5]))
assert len(entries) == len(set(entries)), "duplicate PATH entry remained"
assert "/tmp/definitely-missing" not in entries
assert str(data / "mise/shims") in entries
assert entries.index(str(data / "mise/shims")) < entries.index(str(brew / "bin"))
assert entries.index(str(brew / "bin")) < entries.index(str(home / ".local/bin"))
assert entries.index(str(data / "mise/shims")) < entries.index("/usr/bin")
assert str(home / "dev/tools/bin") in entries
assert custom in entries
PY
}

@test "bash path rebuild removes duplicates and orphans and orders priority dirs" {
  mkdir -p "$HOME/bin" "$HOME/dev/tools/bin" "$HOME/.local/bin" \
    "$XDG_DATA_HOME/mise/shims" "$XDG_DATA_HOME/pnpm/bin" \
    "$tmp/brew/bin" "$tmp/brew/sbin" "$tmp/cargo/bin" "$tmp/custom-bin"

  run env HOME="$HOME" DOTFILES_DIR="$repo" DEV_HOME="$HOME/dev" \
    XDG_DATA_HOME="$XDG_DATA_HOME" XDG_STATE_HOME="$XDG_STATE_HOME" \
    XDG_BIN_HOME="$HOME/.local/bin" HOMEBREW_PREFIX="$tmp/brew" \
    CARGO_HOME="$tmp/cargo" DOTFILES_TEST_BREW="$tmp/brew" \
    DOTFILES_TEST_CUSTOM="$tmp/custom-bin" \
    PATH="$HOME/bin:/usr/bin:/bin:/tmp/definitely-missing:$HOME/bin" \
    "$bash_bin" --noprofile --norc -c '
      source "$DOTFILES_DIR/shells/shared/path.sh"
      HOMEBREW_PREFIX="$DOTFILES_TEST_BREW"
      PATH="$HOME/bin:/usr/bin:/bin:/tmp/definitely-missing:$HOME/bin:$DOTFILES_TEST_BREW/bin:$HOME/dev/tools/bin:$DOTFILES_TEST_CUSTOM"
      _dotfiles_path_rebuild
      printf "%s\n" "$PATH"
    '
  [ "$status" -eq 0 ]
  printf '%s\n' "$output" > "$tmp/bash-rebuilt"

  python3 - "$tmp/bash-rebuilt" "$HOME" "$XDG_DATA_HOME" "$tmp/brew" "$tmp/custom-bin" <<'PY'
import sys
from pathlib import Path

raw_entries = Path(sys.argv[1]).read_text().splitlines()[0].split(":")
assert all(Path(entry).is_dir() for entry in raw_entries), "missing PATH entry remained"
entries = [str(Path(entry)) for entry in raw_entries]
home = Path(sys.argv[2])
data = Path(sys.argv[3])
brew = Path(sys.argv[4])
custom = str(Path(sys.argv[5]))
assert len(entries) == len(set(entries)), "duplicate PATH entry remained"
assert "/tmp/definitely-missing" not in entries
assert str(data / "mise/shims") in entries
assert entries.index(str(data / "mise/shims")) < entries.index(str(brew / "bin"))
assert entries.index(str(brew / "bin")) < entries.index(str(home / ".local/bin"))
assert entries.index(str(data / "mise/shims")) < entries.index("/usr/bin")
assert str(home / "dev/tools/bin") in entries
assert custom in entries
PY
}

@test "bash, fish and zsh keep mise on shims and skip its activation hooks" {
  ! grep -q 'mise activate' "$repo/shells/shared/path.sh"
  ! grep -q 'mise activate' "$repo/shells/shared/tools-init.sh"
  ! grep -q 'mise activate' "$repo/shells/fish/config.fish"
  grep -Fq 'MISE_FISH_AUTO_ACTIVATE 0' "$repo/home/dot_config/fish/conf.d/00-mise-shims.fish"
  grep -Fq '_dotfiles_path_rebuild' "$repo/home/dot_config/zsh/dot_zshrc"
  grep -Fq '_dotfiles_path_rebuild' "$repo/shells/bash/.bashrc"
  [ -x "$HOME/.local/bin/pathshow" ]
}

@test "non-interactive login shells get the normalized PATH" {
  dirty="/usr/bin:/bin:/usr/sbin:/sbin:/usr/bin:/tmp/definitely-missing"

  run env HOME="$HOME" DOTFILES_DIR="$repo" PATH="$dirty" \
    SSH_AUTH_SOCK="$tmp/no-ssh-agent.sock" \
    zsh -lc 'pathshow --check'
  [ "$status" -eq 0 ]
  [[ "$output" == *"PATH OK"* ]]

  run env HOME="$HOME" DOTFILES_DIR="$repo" PATH="$dirty" \
    SSH_AUTH_SOCK="$tmp/no-ssh-agent.sock" \
    bash --login -c 'pathshow --check'
  [ "$status" -eq 0 ]
  [[ "$output" == *"PATH OK"* ]]
}

@test "Bash path rebuild survives nounset with an initially empty candidate set" {
  run env HOME="$HOME" DOTFILES_DIR="$repo" PATH="/usr/bin:/bin" \
    "$bash_bin" --noprofile --norc -uc \
    'source "$DOTFILES_DIR/shells/shared/path.sh"; _dotfiles_path_rebuild; printf "%s\n" "$PATH"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"/usr/bin"* ]]
}

@test "root PATH cleaning removes a world-writable directory" {
  world_writable="$tmp/world-writable"
  mkdir -p "$world_writable"
  chmod 777 "$world_writable"

  run env HOME="$HOME" DOTFILES_DIR="$repo" \
    zsh -fc '
      source "$DOTFILES_DIR/home/dot_config/zsh/path.zsh"
      typeset +U path
      ZSH_IS_ROOT=1
      path=("'$world_writable'" "/usr/bin" "/bin")
      _dotfiles_path_clean
      print -rl -- $path
    '
  [ "$status" -eq 0 ]
  [[ "$output" != *"$world_writable"* ]]
  [[ "$output" == *"/usr/bin"* ]]
}

@test "Fish imports generated env and normalizes the shared PATH" {
  command -v fish >/dev/null 2>&1 || skip "fish is not installed"
  fish_bin=$(command -v fish)

  run env -u GPG_TTY HOME="$HOME" DOTFILES_DIR="$repo" PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
    "$fish_bin" -lic 'pathshow --check; printf "EDITOR=%s\nBUN=%s\n" "$EDITOR" "$BUN_INSTALL"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"PATH OK"* ]]
  [[ "$output" == *"EDITOR=nvim"* ]]
  [[ "$output" == *"BUN=/"*".bun"* ]]
  [[ "$output" != *"/mise/installs/"* ]]
}

@test "Nushell imports generated env and normalizes the shared PATH" {
  command -v nu >/dev/null 2>&1 || skip "nu is not installed"
  nu_bin=$(command -v nu)

  run env -u GPG_TTY HOME="$HOME" DOTFILES_DIR="$repo" PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
    "$nu_bin" --env-config "$HOME/.config/nushell/env.nu" --config /dev/null -c '
      let p = $env.PATH
      if (($p | length) != ($p | uniq | length)) { exit 1 }
      if ($p | any {|x| $x | str contains "/mise/installs/"}) { exit 2 }
      print $env.BUN_INSTALL
  '
  [ "$status" -eq 0 ]
  [[ "$output" == *".bun"* ]]
}
