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
  unset DOTFILES_PROFILE DOTFILES_FEATURES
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
  grep -Fq 'export DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dev/src/github.com/ca971/dotfiles}"' "$repo/home/dot_config/zsh/generated/env.zsh"
  grep -Fq 'if { [[ "$OSTYPE" == darwin* ]]; }' "$repo/home/dot_config/zsh/generated/env.zsh"
  grep -Fq 'export BUN_INSTALL="${BUN_INSTALL:-$HOME/.bun}"' "$repo/home/dot_config/zsh/generated/env.zsh"
  ! grep -Fq 'vivid generate' "$repo/home/dot_config/zsh/generated/env.zsh"
  [ -s "$repo/shells/shared/env.generated.sh" ]
  [ -s "$repo/shells/fish/generated/env.fish" ]
  [ -s "$repo/home/dot_config/nushell/generated/env.nu" ]
  [ -s "$repo/home/dot_config/nushell/generated/aliases.nu" ]
  [ -s "$repo/home/dot_config/powershell/generated/env.ps1" ]
  [ -s "$repo/shells/shared/path-candidates.sh" ]
  [ -s "$repo/shells/fish/generated/path-candidates.fish" ]
  [ -s "$repo/home/dot_config/nushell/generated/path-candidates.nu" ]
  [ -s "$repo/home/dot_config/powershell/generated/path-candidates.ps1" ]
  grep -Fq 'set -gx PAGER most' "$repo/shells/fish/generated/env.fish"
  grep -Fq '$env.PAGER = $"most"' "$repo/home/dot_config/nushell/generated/env.nu"
  grep -Fq 'test (uname -s) = Darwin' "$repo/shells/fish/generated/env.fish"
  grep -Fq "if (\$nu.os-info.name == 'macos')" "$repo/home/dot_config/nushell/generated/env.nu"
  grep -Fq '$env:PAGER = "most"' "$repo/home/dot_config/powershell/generated/env.ps1"
}

@test "native Fish, Nushell and PowerShell environments cover every generated variable" {
  python3 - "$repo" <<'PY'
import re
import sys
import tomllib
from pathlib import Path

repo = Path(sys.argv[1])
groups = tomllib.loads((repo / "definitions/env.toml").read_text())["env"]
expected = {name for group in groups.values() for name in group}

bash_text = (repo / "shells/shared/env.generated.sh").read_text()
fish_text = (repo / "shells/fish/generated/env.fish").read_text()
nu_text = (repo / "home/dot_config/nushell/generated/env.nu").read_text()
ps_text = (repo / "home/dot_config/powershell/generated/env.ps1").read_text()

bash_names = set(re.findall(r"^\s*export ([A-Za-z_][A-Za-z0-9_]*)=", bash_text, re.M))
fish_names = set(re.findall(r"^\s*set -gx ([A-Za-z_][A-Za-z0-9_]*) ", fish_text, re.M))
nu_names = set(re.findall(r"^\s*\$env\.([A-Za-z_][A-Za-z0-9_]*) =", nu_text, re.M))
ps_names = set(re.findall(r"\$env:([A-Za-z_][A-Za-z0-9_]*) =", ps_text))

assert bash_names == expected, (expected - bash_names, bash_names - expected)
assert fish_names == expected, (expected - fish_names, fish_names - expected)
assert nu_names == expected, (expected - nu_names, nu_names - expected)
assert ps_names == expected, (expected - ps_names, ps_names - expected)
PY
}

@test "portable aliases are generated for Bash and Fish from the alias SSOT" {
  python3 - "$repo" <<'PY'
import sys
import tomllib
from pathlib import Path

repo = Path(sys.argv[1])
groups = tomllib.loads((repo / "definitions/aliases.toml").read_text())["aliases"]
forbidden = ("$", "`", "|", "&&", "||", ";", ">", "<", "\n")
commands = {
    name: entry["command"]
    for group in groups.values()
    for name, entry in group.items()
    if name != "meta" and "command" in entry
    and not any(token in entry["command"] for token in forbidden)
}
expected = list(commands)
assert len(expected) >= 250, len(expected)

bash_text = (repo / "shells/bash/generated/aliases.bash").read_text()
fish_text = (repo / "shells/fish/generated/aliases.fish").read_text()
for name in expected:
    assert f"alias -- '{name}'=" in bash_text, name
    if len(commands[name]) > 60:
        assert f"function {name} --wraps " in fish_text, name
    else:
        assert (
            f"abbr -a -- '{name}' " in fish_text
            or f"abbr -a -- {name} " in fish_text
        ), name

assert "alias -- 'reload'=" not in bash_text
assert "abbr -a -- 'reload'" not in fish_text
nu_text = (repo / "home/dot_config/nushell/generated/aliases.nu").read_text()
assert "alias gs =" in nu_text
assert "alias get =" not in nu_text
assert "alias ls =" not in nu_text
assert nu_text.count("\nalias ") >= 190
assert '[["$OSTYPE" == linux*]]' not in bash_text
assert '[[ "$OSTYPE" == linux* ]]' in bash_text
assert 'command -v eza' in bash_text
assert 'type -q eza' in fish_text
assert 'test (uname -s) = Linux' in fish_text
PY
}

@test "PowerShell alias module and manifest are generated from the alias SSOT" {
  module="$repo/home/dot_local/share/powershell/Modules/DotfilesAliases/DotfilesAliases.psm1"
  manifest="$repo/home/dot_local/share/powershell/Modules/DotfilesAliases/DotfilesAliases.psd1"
  [ -s "$module" ]
  [ -s "$manifest" ]
  grep -Fq 'function gs {' "$module"
  grep -Fq 'function ll {' "$module"
  ! grep -Fq 'global:' "$module"
  grep -Fq "'gs'" "$manifest"
  grep -Fq "'ll'" "$manifest"
  ! grep -Fq "'md'" "$manifest"
  python3 - "$manifest" <<'PY'
import re
import sys
from collections import Counter

text = open(sys.argv[1], encoding="utf-8").read()
block = text.split("FunctionsToExport", 1)[1].split(")", 1)[0]
names = re.findall(r"'([^']+)'", block)
collisions = [name for name, count in Counter(name.casefold() for name in names).items() if count > 1]
assert not collisions, f"case-insensitive PowerShell collisions: {collisions}"
assert "ls" in names and "lx" in names
assert "lS" not in names and "lX" not in names
PY
  ! grep -Eq -- '--icons([[:space:]]|$)' "$repo/definitions/aliases.toml"
}

@test "PATH candidates are generated from one ordered definition for all shells" {
  python3 - "$repo" <<'PY'
import re
import sys
import tomllib
from pathlib import Path

repo = Path(sys.argv[1])
candidates = tomllib.loads((repo / "definitions/path.toml").read_text())["path"]["candidates"]
count = len(candidates)

sh = (repo / "shells/shared/path-candidates.sh").read_text()
fish = (repo / "shells/fish/generated/path-candidates.fish").read_text()
nu = (repo / "home/dot_config/nushell/generated/path-candidates.nu").read_text()
ps = (repo / "home/dot_config/powershell/generated/path-candidates.ps1").read_text()
assert len(re.findall(r'^  "[^\n]+"$', sh, re.M)) == count
assert len(re.findall(r'^    \S.*$', fish, re.M)) == count
assert len(re.findall(r'^    \$"[^\n]+"$', nu, re.M)) == count
assert len(re.findall(r'^    ".*",?$', ps, re.M)) == count
for name, text in {
    "shared": sh,
    "fish": fish,
    "nushell": nu,
    "powershell": ps,
}.items():
    assert "definitions/path.toml" in text, name
    assert "/opt/salt" in text, name
PY
}

@test "runtime profile helper reads the generated profile snapshot" {
  profile_file=$(mktemp "${TMPDIR:-/tmp}/dotfiles-profile.XXXXXX")
  printf '# Active profile: minimal\n# Active features: core ai\n' > "$profile_file"

  run env DOTFILES_PROFILE=workstation DOTFILES_PROFILE_FILE="$profile_file" \
    repo_dir="$repo" bash -c '
      source "$repo_dir/scripts/profile-helper.sh"
      dotfiles_active_profile
      dotfiles_active_features
    '
  [ "$status" -eq 0 ]
  [[ "$output" == *$'minimal\ncore ai'* ]]
  rm -f "$profile_file"
}

@test "generated Neovim host profile tracks the active dotfiles profile" {
  grep -Fq 'name = "workstation"' "$repo/home/dot_config/nvim/lua/generated/host_profile.lua"

  for profile in workstation server minimal; do
    [ -f "$repo/home/dot_config/nvim/lua/users/$profile/settings.lua" ]
  done

  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-nvim-profile.XXXXXX")
  run python3 "$repo/scripts/generate.py" --profile server --output-root "$tmp"
  [ "$status" -eq 0 ]
  grep -Fq 'name = "server"' "$tmp/home/dot_config/nvim/lua/generated/host_profile.lua"
  rm -rf "$tmp"
}

@test "generator rejects malformed plugin pins and duplicate uv tools" {
  python3 - "$repo" <<'PY'
import copy
import importlib.util
import sys
import tempfile
from pathlib import Path

repo = Path(sys.argv[1])
spec = importlib.util.spec_from_file_location("dotfiles_generate", repo / "scripts/generate.py")
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

plugins = module.load_toml(module.DEFINITIONS_DIR / "plugins.toml")

bad_ref = copy.deepcopy(plugins)
entry = next(value for value in bad_ref["plugins"].values() if "ref" in value)
entry["ref"] = "deadbee"
try:
    module.validate_plugins_definitions(bad_ref)
except ValueError:
    pass
else:
    raise AssertionError("short plugin ref accepted")

bad_snippet = copy.deepcopy(plugins)
entry = next(value for value in bad_snippet["plugins"].values() if value.get("from") == "snippet")
entry["repo"] = entry["repo"].replace("/00c141115932577ef6b619e18e9238bf3ffdb283/", "/main/")
try:
    module.validate_plugins_definitions(bad_snippet)
except ValueError:
    pass
else:
    raise AssertionError("unpinned snippet accepted")

unknown = copy.deepcopy(plugins)
unknown["plugins_extra"] = {}
try:
    module.validate_plugins_definitions(unknown)
except ValueError:
    pass
else:
    raise AssertionError("unknown top-level section accepted")

with tempfile.TemporaryDirectory() as temporary:
    module.UV_TOOLS_FILE = Path(temporary) / "uv-tools.txt"
    module.UV_TOOLS_FILE.write_text("ansible==1\nansible==2\n")
    try:
        module.uv_tool_entries()
    except ValueError:
        pass
    else:
        raise AssertionError("duplicate uv tool accepted")
PY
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
  grep -Fq '_dotfiles_zinit_scheduler_orig' "$repo/home/dot_config/zsh/generated/plugins.zsh"
  ! grep -Fq '@zinit-scheduler-orig' "$repo/home/dot_config/zsh/generated/plugins.zsh"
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
  ! grep -Fq 'STARSHIP_CONFIG' "$repo/home/dot_config/zsh/generated/env.zsh"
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

@test "workstation profile disables no mise tools" {
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-v3-profile-workstation.XXXXXX")
  run python3 "$repo/scripts/generate.py" --profile workstation --output-root "$tmp"
  [ "$status" -eq 0 ]
  grep -Fq 'disable_tools = []' "$tmp/home/dot_config/mise/conf.d/10-profile.toml"
  grep -q '^ansible==14.7.0' "$tmp/manifests/uv-tools.active.txt"
  rm -rf "$tmp"
}

@test "host profiles are exactly minimal, server and workstation" {
  run python3 - "$repo" <<'PY'
import sys
from pathlib import Path

repo = Path(sys.argv[1])
sys.path.insert(0, str(repo / "scripts"))
import generate

profiles = generate.load_toml(repo / "definitions/profiles.toml")
assert set(profiles["profiles"]) == {"minimal", "server", "workstation"}
assert set(profiles["profiles"]["workstation"]["features"]) == set(profiles["features"])
assert profiles["profiles"]["minimal"]["features"] == ["core"]
assert profiles["profiles"]["server"]["features"] == ["core", "diagnostics"]
for profile in profiles["profiles"].values():
    assert set(profile) <= {"description", "features"}
PY
  [ "$status" -eq 0 ]
}

@test "host profiles filter system manifests and casks" {
  tmp_min=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-v3-packages-min.XXXXXX")
  tmp_server=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-v3-packages-server.XXXXXX")
  tmp_work=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-v3-packages-work.XXXXXX")
  run python3 "$repo/scripts/generate.py" --profile minimal --output-root "$tmp_min"
  [ "$status" -eq 0 ]
  run python3 "$repo/scripts/generate.py" --profile server --output-root "$tmp_server"
  [ "$status" -eq 0 ]
  run python3 "$repo/scripts/generate.py" --profile workstation --output-root "$tmp_work"
  [ "$status" -eq 0 ]

  grep -q '^brew "git"$' "$tmp_min/manifests/Brewfile"
  ! grep -q '^brew "ffmpeg"$' "$tmp_min/manifests/Brewfile"
  ! grep -q '^cask ' "$tmp_min/manifests/Brewfile"
  ! grep -q '^org.mozilla.firefox$' "$tmp_min/manifests/flatpak-apps.active.txt"
  ! grep -q '^mas ' "$tmp_min/manifests/Brewfile.mas"
  ! grep -q '^vscode ' "$tmp_min/manifests/Brewfile.vscode"
  ! grep -q '^openssh-server$' "$tmp_min/manifests/debian-packages.txt"
  ! grep -q '^flatpak$' "$tmp_min/manifests/debian-packages.txt"

  grep -q '^openssh-server$' "$tmp_server/manifests/debian-packages.txt"
  ! grep -q '^flatpak$' "$tmp_server/manifests/debian-packages.txt"
  ! grep -q '^org.mozilla.firefox$' "$tmp_server/manifests/flatpak-apps.active.txt"
  ! grep -q '^xclip$' "$tmp_server/manifests/debian-packages.txt"

  grep -q '^cask "visual-studio-code"' "$tmp_work/manifests/Brewfile"
  grep -q '^org.mozilla.firefox$' "$tmp_work/manifests/flatpak-apps.active.txt"
  grep -q '^com.visualstudio.code$' "$tmp_work/manifests/flatpak-apps.active.txt"
  grep -q '^mas ' "$tmp_work/manifests/Brewfile.mas"
  grep -q '^vscode ' "$tmp_work/manifests/Brewfile.vscode"
  grep -q '^xclip$' "$tmp_work/manifests/debian-packages.txt"
  grep -q '^flatpak$' "$tmp_work/manifests/debian-packages.txt"

  rm -rf "$tmp_min" "$tmp_server" "$tmp_work"
}

@test "DOTFILES_FEATURES adds toolchain features for one generation" {
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-v3-features.XXXXXX")
  run env DOTFILES_FEATURES="dev ai" \
    python3 "$repo/scripts/generate.py" --profile minimal --output-root "$tmp"
  [ "$status" -eq 0 ]
  grep -Fq '# Active profile: minimal' "$tmp/home/dot_config/mise/conf.d/10-profile.toml"
  grep -Fq '# Active features: core dev ai' "$tmp/home/dot_config/mise/conf.d/10-profile.toml"
  python3 - "$tmp/home/dot_config/mise/conf.d/10-profile.toml" <<'PY'
import sys
import tomllib

data = tomllib.loads(open(sys.argv[1]).read())
disabled = set(data["settings"]["disable_tools"])
assert "node" not in disabled
assert "dsh" not in disabled
assert "terraform" in disabled
PY

  run env DOTFILES_FEATURES="dev" \
    python3 "$repo/scripts/generate.py" --profile minimal --print-features
  [ "$status" -eq 0 ]
  [ "$output" = "core dev" ]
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

profiles["features"]["core"]["tools"].append("not-a-real-tool")
try:
    generate.validate_profile_tool_names(profiles, current, repo_tools)
except ValueError as exc:
    assert "unknown tool" in str(exc)
else:
    raise SystemExit("unknown profile tool was accepted")

profiles = generate.load_toml(repo / "definitions/profiles.toml")
try:
    generate.effective_features(profiles, "minimal", ["not-a-real-feature"])
except ValueError as exc:
    assert "unknown feature" in str(exc)
else:
    raise SystemExit("unknown feature was accepted")
PY
  [ "$status" -eq 0 ]
}

@test "terminal font validation rejects malformed specifications" {
  run python3 - "$repo" <<'PY'
import copy
import sys
from pathlib import Path

repo = Path(sys.argv[1])
sys.path.insert(0, str(repo / "scripts"))
import generate

base = generate.load_toml(repo / "definitions/terminal-fonts.toml")
generate.validate_terminal_fonts(copy.deepcopy(base))


def expect_error(mutator, error_type, fragment):
    data = copy.deepcopy(base)
    mutator(data)
    try:
        generate.validate_terminal_fonts(data)
    except error_type as exc:
        assert fragment in str(exc), (fragment, str(exc))
    else:
        raise SystemExit(f"accepted malformed spec: {fragment}")


expect_error(lambda d: d.pop("font"), TypeError, "missing [font]")
expect_error(lambda d: d["font"].__setitem__("family", ""), ValueError, "family")
expect_error(lambda d: d["font"].__setitem__("fallbacks", ["X", "X"]), ValueError, "duplicate")
expect_error(lambda d: d["font"].__setitem__("size", 0), ValueError, "size")
expect_error(lambda d: d["weights"].pop("bold"), ValueError, "weights must define exactly")
expect_error(lambda d: d["weights"].__setitem__("extra", {}), ValueError, "extra")
expect_error(lambda d: d["weights"].__setitem__("bold", []), TypeError, "weights.bold")
expect_error(lambda d: d["weights"]["bold"].__setitem__("weight", 700), TypeError, "weight")
expect_error(lambda d: d["weights"]["bold"].__setitem__("italic", "no"), TypeError, "italic")
PY
  [ "$status" -eq 0 ]
}
