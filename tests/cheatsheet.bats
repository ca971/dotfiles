#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/cheatsheet.bats
# @description Bats tests for the dotfiles quick-reference helper.
# @author      ca971
# @license     MIT
# @since       2026-12-20
# @see         docs/CHEATSHEET.md, justfile
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "dotfiles cheat sheet is deployed and covers daily workflows" {
  [ -x "$HOME/.local/bin/dotfiles-cheatsheet" ]
  grep -q '^## Daily loop' "$repo/docs/CHEATSHEET.md"
  grep -q '^## SSH, signatures and the agent' "$repo/docs/CHEATSHEET.md"
  grep -q '^## Where a change belongs' "$repo/docs/CHEATSHEET.md"
}

@test "dotfiles cheatsheet helper prints, searches and fails clearly" {
  run env DOTFILES_DIR="$repo" "$HOME/.local/bin/dotfiles-cheatsheet" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: dotfiles-cheatsheet"* ]]

  run env DOTFILES_DIR="$repo" "$HOME/.local/bin/dotfiles-cheatsheet" --plain
  [ "$status" -eq 0 ]
  [[ "$output" == *"git signing-load"* ]]
  [[ "$output" == *"just doctor"* ]]

  run env DOTFILES_DIR="$repo" "$HOME/.local/bin/dotfiles-cheatsheet" --dot --plain
  [ "$status" -eq 0 ]
  [[ "$output" == *"dot CLI — audit and cheat sheet"* ]]
  [[ "$output" == *"dot theme"* ]]

  run env DOTFILES_DIR="$repo" "$HOME/.local/bin/dotfiles-cheatsheet" --dot doctor
  [ "$status" -eq 0 ]
  [[ "$output" == *"dot doctor"* ]]

  run env DOTFILES_DIR="$repo" "$HOME/.local/bin/dotfiles-cheatsheet" "signing-load"
  [ "$status" -eq 0 ]
  [[ "$output" == *"git signing-load"* ]]

  run env DOTFILES_DIR="$repo" "$HOME/.local/bin/dotfiles-cheatsheet" "no-such-cheatsheet-term"
  [ "$status" -ne 0 ]
  [[ "$output" == *"No matches for"* ]]
}

@test "dot CLI audit covers every top-level dispatcher command" {
  python3 - "$repo" <<'PY'
import sys
from pathlib import Path

repo = Path(sys.argv[1])
text = (repo / "docs/DOT.md").read_text()
commands = [
    "info", "status", "doctor", "shells", "tools", "theme", "generate",
    "link", "unlink", "edit", "ssh", "secret", "git-sign", "nix",
    "update", "upgrade", "clean", "backup", "restore", "benchmark",
    "profile", "alias", "path", "color", "diff", "log", "cd",
    "version", "help", "terminal", "editor", "gpg",
]
missing = [name for name in commands if f"`dot {name}`" not in text]
assert not missing, missing
assert "32 top-level dispatcher branches" in text
assert "docs/DOT.md" in (repo / "README.md").read_text()
assert "[DOT.md](DOT.md)" in (repo / "docs/CHEATSHEET.md").read_text()
PY
}
