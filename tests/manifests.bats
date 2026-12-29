#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/manifests.bats
# @description Bats tests for package and uv manifest deployment.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
}

@test "package manifests are present" {
  [ -s "$repo/manifests/Brewfile" ]
  [ -s "$repo/manifests/Brewfile.mas" ]
  [ -s "$repo/manifests/Brewfile.vscode" ]
  [ -s "$repo/manifests/uv-tools.txt" ]
  [ -s "$repo/manifests/uv-tools.active.txt" ]
  [ -s "$repo/manifests/flatpak-apps.active.txt" ]
  [ -s "$repo/manifests/debian-packages.txt" ]
  [ -s "$repo/manifests/fedora-packages.txt" ]
  [ -s "$repo/manifests/arch-packages.txt" ]
}

@test "Brewfile includes formulae and casks used by the workstation" {
  ! grep -q '^tap "libracoder/kiri"' "$repo/manifests/Brewfile"
  ! grep -q '^cask "libracoder/kiri/kiri"' "$repo/manifests/Brewfile"
  grep -q '^brew "mise"' "$repo/manifests/Brewfile"
  grep -q '^brew "libgit2"' "$repo/manifests/Brewfile"
  grep -q '^cask "comfy"' "$repo/manifests/Brewfile"
  grep -q '^cask "visual-studio-code"' "$repo/manifests/Brewfile"
  grep -q '^cask "deepseek-harness"' "$repo/manifests/Brewfile"
  grep -q '^cask "hermes-desktop"' "$repo/manifests/Brewfile"
  grep -q '^cask "ollama-app"' "$repo/manifests/Brewfile"
  grep -q '^cask "opencode-desktop"' "$repo/manifests/Brewfile"
}

@test "uv manifest pins versions and keeps yt-dlp updatable" {
  grep -q '^ansible==14.7.0$' "$repo/manifests/uv-tools.txt"
  grep -q '^yt-dlp\[default,curl-cffi,deno\]>=2026.12.12 --with bgutil-ytdlp-pot-provider$' "$repo/manifests/uv-tools.txt"
  ! grep -q '^yt-dlp.*==' "$repo/manifests/uv-tools.txt"
  grep -q '^thefuck==3.32 --python 3.11$' "$repo/manifests/uv-tools.txt"
}

@test "uv lockfile resolves the pinned uv-tools manifest" {
  [ -s "$repo/pyproject.toml" ]
  [ -s "$repo/uv.lock" ]
  python3 - "$repo" <<'PY'
import re
import sys
import tomllib
from pathlib import Path

repo = Path(sys.argv[1])
project = tomllib.loads((repo / "pyproject.toml").read_text())["project"]
assert project["name"] == "dotfiles-uv-tools"
assert project["requires-python"] == ">=3.12"
expected = set()
for line in (repo / "manifests/uv-tools.txt").read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    parts = line.split()
    expected.add(parts[0])
    if "--with" in parts:
        expected.add(parts[parts.index("--with") + 1])
assert set(project["dependencies"]) == expected, sorted(
    set(project["dependencies"]) ^ expected
)
lock = tomllib.loads((repo / "uv.lock").read_text())
assert lock["version"] == 1
assert lock["requires-python"] == ">=3.12"
packages = {package["name"]: package for package in lock["package"]}
root = packages["dotfiles-uv-tools"]
assert root["version"] == "0.0.0"
locked_names = {dep["name"] for dep in root["dependencies"]}
assert locked_names == {re.split(r"[\[=<>!~ ]", dep)[0] for dep in expected}
for name, version in {
    "ansible": "14.7.0",
    "ruff": "0.17.7",
    "thefuck": "3.32",
    "yt-dlp": "2026.12.12",
    "bgutil-ytdlp-pot-provider": "0.8.0",
}.items():
    assert name in packages, name
    if name in ("ansible", "ruff", "thefuck"):
        assert packages[name]["version"] == version, (name, packages[name]["version"])
assert len(packages) >= 100, len(packages)
PY
}

@test "bun global tools are tracked with a lockfile and an installer" {
  [ -s "$repo/manifests/bun/package.json" ]
  [ -s "$repo/manifests/bun/bun.lock" ]
  [ -x "$repo/scripts/install-bun-tools.sh" ]
  python3 - "$repo" <<'PY'
import json
import sys
from pathlib import Path

repo = Path(sys.argv[1])
pkg = json.loads((repo / "manifests/bun/package.json").read_text())
deps = pkg["dependencies"]
assert set(deps) == {
    "cf",
    "eslint",
    "oxlint",
    "prisma",
    "tsx",
    "typescript",
    "vercel",
    "wrangler",
}, sorted(deps)
assert deps["cf"] == "^1.4.0"
assert deps["eslint"] == "^10.17.0"
assert deps["wrangler"] == "^4.177.0"
lock = (repo / "manifests/bun/bun.lock").read_text()
assert '"lockfileVersion": 2' in lock
for name, spec in deps.items():
    assert f'"{name}": "{spec}"' in lock, name
for name, version in {
    "cf": "1.4.0",
    "eslint": "10.17.0",
    "oxlint": "1.100.0",
    "prisma": "8.0.1",
    "tsx": "4.23.18",
    "typescript": "7.1.2",
    "vercel": "69.10.0",
    "wrangler": "4.177.0",
}.items():
    assert f'"{name}": ["{name}@{version}"' in lock, name
PY
  run bash -n "$repo/scripts/install-bun-tools.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'scripts/install-bun-tools.sh' "$repo/bootstrap.sh"
  grep -Fq 'scripts/install-bun-tools.sh' "$repo/justfile"
}

@test "Linux manifests include shells and build tooling" {
  grep -q '^build-essential$' "$repo/manifests/debian-packages.txt"
  grep -q '^gcc$' "$repo/manifests/fedora-packages.txt"
  grep -q '^base-devel$' "$repo/manifests/arch-packages.txt"
  grep -q '^zsh$' "$repo/manifests/debian-packages.txt"
  grep -q '^zsh$' "$repo/manifests/fedora-packages.txt"
  grep -q '^zsh$' "$repo/manifests/arch-packages.txt"
  grep -q '^dfc$' "$repo/manifests/debian-packages.txt"
  grep -q '^dfc$' "$repo/manifests/fedora-packages.txt"
  grep -q '^dfc$' "$repo/manifests/arch-packages.txt"
}

@test "package installers have valid bash syntax" {
  run bash -n "$repo/scripts/install-system-packages.sh"
  [ "$status" -eq 0 ]
  run bash -n "$repo/scripts/install-uv-tools.sh"
  [ "$status" -eq 0 ]
}
