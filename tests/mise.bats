#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/mise.bats
# @description Bats tests for the global mise configuration and task
#              deployment.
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

@test "global mise configuration is deployed" {
  [ -f "$HOME/.config/mise/config.toml" ]
  [ -f "$HOME/.config/mise/conf.d/20-tools.toml" ]
  [ -f "$HOME/.config/mise/conf.d/10-profile.toml" ]
  [ -f "$HOME/.config/mise/conf.d/30-task-templates.toml" ]
  [ -f "$HOME/.config/mise/miserc.toml" ]
  [ -f "$HOME/.config/mise/mise.lock" ]
  [ -f "$HOME/.config/mise/README.md" ]
  [ -d "$HOME/.config/mise/locks" ]
  [ -f "$HOME/.config/mise/locks/dsh/0.3.0-rc.4/aube-lock.yaml" ]
  [ -f "$HOME/.config/mise/locks/pgcli/4.7.1/uv.lock" ]
  grep -q '^perl = "5.44"' "$HOME/.config/mise/conf.d/20-tools.toml"
  grep -q 'prerelease = true' "$HOME/.config/mise/conf.d/20-tools.toml"
  grep -q 'pCloud Drive' "$HOME/.config/mise/miserc.toml"
  grep -q '^\[\[tools.perl\]\]' "$HOME/.config/mise/mise.lock"
  grep -q '^lockfile_version = 5' "$HOME/.config/mise/mise.lock"
  python3 - "$HOME/.config/mise/config.toml" "$HOME/.config/mise/mise.lock" <<'PY'
import sys
import tomllib

config = tomllib.load(open(sys.argv[1], "rb"))
assert config["settings"]["erlang"]["compile"] is True
lock = tomllib.load(open(sys.argv[2], "rb"))
entries = lock["tools"]["erlang"]
entries = entries if isinstance(entries, list) else [entries]
platforms = [key for entry in entries for key in entry if key.startswith("platforms.")]
assert len(platforms) == 4
assert all(entry[platform]["install"] == "source"
           for entry in entries for platform in entry if platform.startswith("platforms."))
PY
}

@test "global mise tasks are deployed and executable" {
  [ -x "$HOME/.config/mise/tasks/audit-security" ]
  [ -x "$HOME/.config/mise/tasks/format-all" ]
  [ -x "$HOME/.config/mise/tasks/lint-all" ]
}
