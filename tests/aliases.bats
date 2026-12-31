#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/aliases.bats
# @description Bats checks for alias descriptions and the dotfiles-aliases
#              aliases/functions lister.
# @author      ca971
# @license     MIT
# @since       2026-12-28
# @see         definitions/aliases.toml, docs/COMMANDS.md
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
  cli="$HOME/.local/bin/dotfiles-aliases"
}

teardown() {
  teardown_dotfiles
}

@test "every alias in aliases.toml has a non-empty description" {
  run python3 - "$repo/definitions/aliases.toml" <<'PY'
import sys
import tomllib

with open(sys.argv[1], "rb") as handle:
    groups = tomllib.load(handle)["aliases"]

missing = []
count = 0
for group, entries in groups.items():
    for name, entry in entries.items():
        if name == "meta":
            continue
        count += 1
        description = entry.get("description")
        if not isinstance(description, str) or not description.strip():
            missing.append(f"{group}.{name}")

if missing:
    raise SystemExit("missing descriptions: " + ", ".join(missing))
print(f"{count} aliases documented")
PY
  [ "$status" -eq 0 ]
  [[ "$output" == *"aliases documented"* ]]
}

@test "dotfiles-aliases is deployed and lists aliases with descriptions from any cwd" {
  [ -x "$cli" ]
  run env DOTFILES_DIR="$repo" "$cli" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"usage: dotfiles-aliases"* ]]

  cd "$tmp"
  run env DOTFILES_DIR="$repo" "$cli" --aliases
  [ "$status" -eq 0 ]
  [[ "$output" == *"Aliases"* ]]
  [[ "$output" == *"general"* ]]
  [[ "$output" == *"navigation"* ]]
  printf '%s\n' "$output" | grep -Eq '^[[:space:]]+q[[:space:]]+Exit terminal[[:space:]]+exit$'
  [[ "$output" != *"Zsh functions"* ]]
  [[ "$output" != *"Fish functions"* ]]
}

@test "dotfiles-aliases falls back to the ghq clone when DOTFILES_DIR is unset" {
  mkdir -p "$HOME/dev/src/github.com/ca971"
  ln -s "$repo" "$HOME/dev/src/github.com/ca971/dotfiles"
  run env -u DOTFILES_DIR "$cli" q
  [ "$status" -eq 0 ]
  [[ "$output" == *"Exit terminal"* ]]
}

@test "dotfiles-aliases filters names and descriptions case-insensitively" {
  run env DOTFILES_DIR="$repo" "$cli" TERMINAL
  [ "$status" -eq 0 ]
  printf '%s\n' "$output" | grep -Eq '^[[:space:]]+q[[:space:]]+Exit terminal[[:space:]]+exit$'
  [[ "$output" != *"Clear screen"* ]]

  run env DOTFILES_DIR="$repo" "$cli" "archive format"
  [ "$status" -eq 0 ]
  [[ "$output" == *"extract"* ]]
  [[ "$output" == *"Extract any archive format"* ]]

  run env DOTFILES_DIR="$repo" "$cli" no-such-alias-or-function
  [ "$status" -ne 0 ]
  [[ "$output" == *"no aliases or functions match"* ]]
}

@test "dotfiles-aliases lists zsh and fish functions marked by shell" {
  run env DOTFILES_DIR="$repo" "$cli" --functions --shell zsh
  [ "$status" -eq 0 ]
  [[ "$output" == *"Zsh functions"* ]]
  [[ "$output" != *"Fish functions"* ]]
  [[ "$output" != *"Aliases"* ]]
  [[ "$output" == *"Extract any archive format"* ]]

  run env DOTFILES_DIR="$repo" "$cli" --functions --shell fish
  [ "$status" -eq 0 ]
  [[ "$output" == *"Fish functions"* ]]
  [[ "$output" != *"Zsh functions"* ]]
  [[ "$output" == *"aptclean"* ]]
  [[ "$output" == *"Clean up Debian packages"* ]]
}

@test "dotfiles-aliases --json exposes aliases and shell functions" {
  run env DOTFILES_DIR="$repo" "$cli" --json
  [ "$status" -eq 0 ]
  printf '%s' "$output" > "$tmp/aliases.json"

  run python3 - "$repo/definitions/aliases.toml" "$tmp/aliases.json" <<'PY'
import json
import sys
import tomllib

with open(sys.argv[1], "rb") as handle:
    groups = tomllib.load(handle)["aliases"]
expected = sum(
    1
    for entries in groups.values()
    for name, entry in entries.items()
    if name != "meta" and isinstance(entry, dict) and "command" in entry
)

with open(sys.argv[2], encoding="utf-8") as handle:
    data = json.load(handle)

aliases = data["aliases"]
functions = data["functions"]
assert len(aliases) == expected, (len(aliases), expected)
assert any(
    alias["name"] == "q"
    and alias["description"] == "Exit terminal"
    and alias["command"] == "exit"
    and alias["group"] == "general"
    for alias in aliases
)
assert all(alias["description"].strip() for alias in aliases)
assert all(function["description"].strip() for function in functions)
assert {function["shell"] for function in functions} == {"zsh", "fish"}
assert any(
    function["name"] == "extract" and function["shell"] == "zsh"
    for function in functions
)
assert any(
    function["name"] == "aptclean" and function["shell"] == "fish"
    for function in functions
)
print(f"{len(aliases)} aliases, {len(functions)} functions")
PY
  [ "$status" -eq 0 ]
  [[ "$output" == *"aliases"*"functions"* ]]
}
