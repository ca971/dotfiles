#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/generator.bats
# @description Bats tests for SSOT generation, profile selection, and drift
#              checks.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
}

@test "SSOT generated files are current" {
  run python3 "$repo/scripts/generate.py" --check
  [ "$status" -eq 0 ]
}

@test "generated zsh files have valid syntax" {
  run zsh -n "$repo/home/dot_config/zsh/generated/aliases.zsh"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/generated/env.zsh"
  [ "$status" -eq 0 ]
}

@test "generated aliases include tool guards and special names" {
  grep -Fq "alias -- '..'='cd ..'" "$repo/home/dot_config/zsh/generated/aliases.zsh"
  grep -Fq "alias -- 'ls'='eza --icons" "$repo/home/dot_config/zsh/generated/aliases.zsh"
  grep -Fq 'command -v eza' "$repo/home/dot_config/zsh/generated/aliases.zsh"
}

@test "platform aliases are gated by OS and tool availability" {
  grep -Fq "alias -- 'apti'='sudo apt install -y'" "$repo/home/dot_config/zsh/generated/aliases.zsh"
  grep -Fq "alias -- 'open'='xdg-open'" "$repo/home/dot_config/zsh/generated/aliases.zsh"
  grep -Fq '[[ "$OSTYPE" == linux* ]]' "$repo/home/dot_config/zsh/generated/aliases.zsh"
  grep -Fq '[[ "$OSTYPE" == darwin* ]]' "$repo/home/dot_config/zsh/generated/aliases.zsh"
}

@test "generated env has defaults and platform guards" {
  grep -Fq 'export PAGER="${PAGER:-most}"' "$repo/home/dot_config/zsh/generated/env.zsh"
  grep -Fq 'export DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"' "$repo/home/dot_config/zsh/generated/env.zsh"
  grep -Fq 'if { [[ "$OSTYPE" == darwin* ]]; }' "$repo/home/dot_config/zsh/generated/env.zsh"
  grep -Fq 'if { command -v vivid; }' "$repo/home/dot_config/zsh/generated/env.zsh"
}

@test "generated zinit plugins include bootstrap and definitions" {
  grep -Fq 'declare -A ZINIT' "$repo/home/dot_config/zsh/generated/plugins.zsh"
  grep -Fq 'zdharma-continuum/zinit.git' "$repo/home/dot_config/zsh/generated/plugins.zsh"
  grep -Fq 'checkout --quiet 839aa17dd2d2c45e0af4b377d9a70de29e63b499' "$repo/home/dot_config/zsh/generated/plugins.zsh"
  grep -Fq 'zinit light zsh-users/zsh-autosuggestions' "$repo/home/dot_config/zsh/generated/plugins.zsh"
  grep -Fq 'ver"85919cd1ffa7d2d5412f6d3fe437ebdbeeec4fc5"' "$repo/home/dot_config/zsh/generated/plugins.zsh"
  grep -Fq 'zinit snippet https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/00c141115932577ef6b619e18e9238bf3ffdb283/lib/git.zsh' "$repo/home/dot_config/zsh/generated/plugins.zsh"
  grep -Fq 'ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE' "$repo/home/dot_config/zsh/generated/plugins.zsh"
  grep -Fq 'HISTORY_SUBSTRING_SEARCH_FUZZY' "$repo/home/dot_config/zsh/generated/plugins.zsh"
  grep -Fq 'FORGIT_ADD_FZF_OPTS' "$repo/home/dot_config/zsh/generated/plugins.zsh"
}

@test "zinit plugin definitions are commit-pinned" {
  python3 - "$repo/definitions/plugins.toml" <<'PY'
import re
import sys
import tomllib

with open(sys.argv[1], "rb") as handle:
    plugins = tomllib.load(handle)["plugins"]

for name, entry in plugins.items():
    if entry.get("from") == "snippet":
        assert re.search(r"/[0-9a-f]{40}/", entry["repo"]), name
    else:
        assert re.fullmatch(r"[0-9a-f]{40}", entry.get("ref", "")), name
PY
}

@test "Starship themes are present" {
  [ -s "$repo/themes/starship-powerline.toml" ]
  [ -s "$repo/themes/starship-minimal.toml" ]
  [ -s "$repo/themes/starship-nerd.toml" ]
  grep -Fq 'themes/starship-powerline.toml' "$repo/home/dot_config/zsh/generated/env.zsh"
}

@test "minimal profile keeps the repository toolchain and uv" {
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-v3-profile.XXXXXX")
  run python3 "$repo/scripts/generate.py" --profile minimal --output-root "$tmp"
  [ "$status" -eq 0 ]
  python3 - "$tmp/home/dot_config/mise/conf.d/10-profile.toml" <<'PY'
import sys
import tomllib

data = tomllib.loads(open(sys.argv[1]).read())
disabled = set(data["settings"]["disable_tools"])
assert disabled, "minimal profile should disable some mise tools"
for tool in ("just", "chezmoi", "bats", "shellcheck", "shfmt", "tmux", "python", "uv"):
    assert tool not in disabled, f"{tool} must remain enabled"
PY
  grep -Fq '# Active profile: minimal' "$tmp/manifests/uv-tools.active.txt"
  ! grep -q '^ansible==' "$tmp/manifests/uv-tools.active.txt"
  rm -rf "$tmp"
}

@test "full profile disables no mise tools" {
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-v3-profile-full.XXXXXX")
  run python3 "$repo/scripts/generate.py" --profile full --output-root "$tmp"
  [ "$status" -eq 0 ]
  grep -Fq 'disable_tools = []' "$tmp/home/dot_config/mise/conf.d/10-profile.toml"
  grep -q '^ansible==14.7.0' "$tmp/manifests/uv-tools.active.txt"
  rm -rf "$tmp"
}

@test "profile tool names are validated against mise and uv providers" {
  run python3 - "$repo" <<'PY'
import sys
from pathlib import Path

repo = Path(sys.argv[1])
sys.path.insert(0, str(repo / "scripts"))
import generate

profiles = generate.load_toml(repo / "definitions/profiles.toml")
current = set(generate.load_toml(repo / "home/dot_config/mise/conf.d/20-tools.toml").get("tools", {}))
repo_tools = set(generate.load_toml(repo / ".mise.toml").get("tools", {}))
generate.validate_profile_tool_names(profiles, current, repo_tools)

profiles["profiles"]["minimal"].setdefault("tools", []).append("not-a-real-tool")
try:
    generate.validate_profile_tool_names(profiles, current, repo_tools)
except ValueError as exc:
    assert "unknown tool" in str(exc)
else:
    raise SystemExit("unknown profile tool was accepted")
PY
  [ "$status" -eq 0 ]
}
