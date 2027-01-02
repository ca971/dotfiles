#!/usr/bin/env python3
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/generate.py
# @description Generate zsh fragments, the active mise profile, and the uv
#              tool list from definitions.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         docs/SSOT.md, justfile
# ═══════════════════════════════════════════════════════════════════════════

"""Generate shell fragments and the mise profile from the definitions SSOT."""

from __future__ import annotations

import argparse
import json
import os
import re
import socket
import subprocess
import sys
import textwrap
import tomllib
from collections import Counter
from pathlib import Path
from typing import Any

# ═══════════════════════════════════════════════════════════════════════════
# CONFIGURATION
# ═══════════════════════════════════════════════════════════════════════════

ROOT = Path(__file__).resolve().parent.parent
DEFINITIONS_DIR = ROOT / "definitions"
GENERATED_GHOSTTY_FONT = Path("home/dot_config/ghostty/conf.d/10-font.conf")
GENERATED_WEZTERM_FONT_SPEC = Path("home/dot_config/wezterm/core/font_spec.lua")
TERMINAL_WEIGHT_KEYS = (
    "extralight",
    "extralight_italic",
    "light",
    "light_italic",
    "regular",
    "bold",
    "italic",
    "bold_italic",
)
PROJECT_MISE_FILE = ROOT / ".mise.toml"
GLOBAL_TOOLS_FILE = ROOT / "home/dot_config/mise/conf.d/20-tools.toml"
UV_TOOLS_FILE = ROOT / "manifests/uv-tools.txt"
SYSTEM_MANIFEST_SOURCES = ROOT / "manifests/sources"
SYSTEM_MANIFEST_SPECS = {
    "Brewfile": (
        "Brewfile",
        "Homebrew formulae and casks for the active host profile.",
    ),
    "Brewfile.mas": (
        "Brewfile.mas",
        "Mac App Store apps for the active host profile.",
    ),
    "Brewfile.vscode": (
        "Brewfile.vscode",
        "Visual Studio Code extensions for the active host profile.",
    ),
    "debian-packages.txt": (
        "debian-packages.txt",
        "Debian/Ubuntu system packages for the active host profile.",
    ),
    "fedora-packages.txt": (
        "fedora-packages.txt",
        "Fedora system packages for the active host profile.",
    ),
    "arch-packages.txt": (
        "arch-packages.txt",
        "Arch Linux system packages for the active host profile.",
    ),
    "freebsd-packages.txt": (
        "freebsd-packages.txt",
        "FreeBSD system packages for the active host profile.",
    ),
    "openbsd-packages.txt": (
        "openbsd-packages.txt",
        "OpenBSD system packages for the active host profile.",
    ),
    "netbsd-packages.txt": (
        "netbsd-packages.txt",
        "NetBSD system packages for the active host profile.",
    ),
    "winget-packages.txt": (
        "winget-packages.txt",
        "Windows winget packages for the active host profile.",
    ),
    "scoop-apps.txt": (
        "scoop-apps.txt",
        "Windows Scoop CLI packages for the active host profile.",
    ),
    "flatpak-apps.active.txt": (
        "flatpak-apps.txt",
        "Flatpak application IDs for the active host profile.",
    ),
}
FLATPAK_APP_ID_RE = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_.-]*\.[A-Za-z0-9_.-]+")
PROFILE_TAG_RE = re.compile(
    r"^(?P<entry>.+?)\s+#\s+@profiles:\s+(?P<profiles>[^#]+?)\s*$"
)

GENERATED_ALIASES = Path("home/dot_config/zsh/generated/aliases.zsh")
GENERATED_ALIASES_BASH = Path("shells/bash/generated/aliases.bash")
GENERATED_ALIASES_FISH = Path("shells/fish/generated/aliases.fish")
GENERATED_ALIASES_NU = Path("home/dot_config/nushell/generated/aliases.nu")
GENERATED_ENV = Path("home/dot_config/zsh/generated/env.zsh")
GENERATED_ENV_BASH = Path("shells/shared/env.generated.sh")
GENERATED_ENV_FISH = Path("shells/fish/generated/env.fish")
GENERATED_ENV_NU = Path("home/dot_config/nushell/generated/env.nu")
GENERATED_ENV_POWERSHELL = Path("home/dot_config/powershell/generated/env.ps1")
GENERATED_INIT = Path("home/dot_config/zsh/generated/init.zsh")
GENERATED_PLUGINS = Path("home/dot_config/zsh/generated/plugins.zsh")
GENERATED_PROFILE = Path("home/dot_config/mise/conf.d/10-profile.toml")
GENERATED_NVIM_PROFILE = Path("home/dot_config/nvim/lua/generated/host_profile.lua")
GENERATED_UV_TOOLS = Path("manifests/uv-tools.active.txt")
GENERATED_PATH_SH = Path("shells/shared/path-candidates.sh")
GENERATED_PATH_FISH = Path("shells/fish/generated/path-candidates.fish")
GENERATED_PATH_NU = Path("home/dot_config/nushell/generated/path-candidates.nu")
GENERATED_PATH_POWERSHELL = Path(
    "home/dot_config/powershell/generated/path-candidates.ps1"
)
GENERATED_ALIASES_POWERSHELL = Path(
    "home/dot_local/share/powershell/Modules/DotfilesAliases/DotfilesAliases.psm1"
)
GENERATED_ALIASES_POWERSHELL_MANIFEST = Path(
    "home/dot_local/share/powershell/Modules/DotfilesAliases/DotfilesAliases.psd1"
)
ZINIT_COMMIT = "839aa17dd2d2c45e0af4b377d9a70de29e63b499"
NVIM_PROFILE_NAMES = frozenset({"minimal", "server", "workstation"})


def generated_header(
    file_path: str,
    description: str,
    see: str,
    *,
    shellcheck: list[str] | None = None,
    active_profile: str | None = None,
    active_features: list[str] | None = None,
) -> list[str]:
    """Return the standard metadata header for a generated file."""
    lines = list(shellcheck or [])
    lines.extend(
        [
            "# " + "═" * 75,
            f"# @file        {file_path}",
            *textwrap.wrap(
                description,
                width=76,
                initial_indent="# @description ",
                subsequent_indent="#              ",
            ),
            "# @author      ca971",
            "# @license     MIT",
            "# @since       2026-12-17",
            f"# @see         {see}",
            "# " + "═" * 75,
            "",
            "# NOTE: Auto-generated by scripts/generate.py; do not edit manually.",
        ]
    )
    if active_profile is not None:
        lines.append(f"# Active profile: {active_profile}")
    if active_features is not None:
        lines.append(f"# Active features: {' '.join(active_features)}")
    lines.append("")
    return lines


PLATFORM_CONDITIONS = {
    "darwin": '[[ "$OSTYPE" == darwin* ]]',
    "macos": '[[ "$OSTYPE" == darwin* ]]',
    "linux": '[[ "$OSTYPE" == linux* ]]',
    "wsl": '[[ "$OSTYPE" == linux* ]]',
}

PLUGIN_LOAD_ORDER = (
    "immediate",
    "turbo_0a",
    "turbo_0b",
    "turbo_0c",
    "turbo_1a",
    "turbo_1b",
    "turbo_2a",
)

PLUGIN_LOAD_WAIT = {
    "immediate": None,
    "turbo_0a": "0a",
    "turbo_0b": "0b",
    "turbo_0c": "0c",
    "turbo_1a": "1",
    "turbo_1b": "1b",
    "turbo_2a": "2",
}


# ═══════════════════════════════════════════════════════════════════════════
# MODEL LOADING AND VALIDATION
# ═══════════════════════════════════════════════════════════════════════════


def load_toml(path: Path) -> dict[str, Any]:
    with path.open("rb") as handle:
        return tomllib.load(handle)


def load_definitions() -> tuple[
    dict[str, Any],
    dict[str, Any],
    dict[str, Any],
    dict[str, Any],
    dict[str, Any],
    dict[str, Any],
]:
    aliases = load_toml(DEFINITIONS_DIR / "aliases.toml")
    env = load_toml(DEFINITIONS_DIR / "env.toml")
    init = load_toml(DEFINITIONS_DIR / "init.toml")
    path = load_toml(DEFINITIONS_DIR / "path.toml")
    plugins = load_toml(DEFINITIONS_DIR / "plugins.toml")
    profiles = load_toml(DEFINITIONS_DIR / "profiles.toml")
    return aliases, env, init, path, plugins, profiles


def validate_platforms(platforms: Any, context: str) -> list[str]:
    if platforms is None:
        return []
    if isinstance(platforms, str):
        platforms = [platforms]
    if not isinstance(platforms, list) or not all(
        isinstance(p, str) for p in platforms
    ):
        raise ValueError(f"{context}: platforms must be a string or list of strings")
    unknown = sorted(set(platforms) - set(PLATFORM_CONDITIONS))
    if unknown:
        raise ValueError(f"{context}: unsupported platform(s): {', '.join(unknown)}")
    return platforms


def validate_requires(requires: Any, context: str) -> list[str]:
    if requires is None:
        return []
    if isinstance(requires, str):
        requires = [requires]
    if not isinstance(requires, list) or not all(isinstance(r, str) for r in requires):
        raise ValueError(f"{context}: requires must be a string or list of strings")
    return requires


def validate_condition(condition: Any, context: str) -> None:
    if condition is not None and (
        not isinstance(condition, str) or not condition.strip()
    ):
        raise ValueError(f"{context} must be a non-empty string")


def platform_condition(platforms: list[str]) -> str | None:
    if not platforms:
        return None
    # WSL is Linux at the shell level; this intentionally treats it as Linux.
    conditions = sorted(
        {
            PLATFORM_CONDITIONS[p]
            for p in platforms
            if p in ("darwin", "linux", "macos", "wsl")
        }
    )
    if not conditions:
        return None
    return " || ".join(conditions)


def tool_condition(requires: list[str]) -> str | None:
    if not requires:
        return None
    return " || ".join(
        f"command -v {name} >/dev/null 2>&1" for name in sorted(dict.fromkeys(requires))
    )


def entry_conditions(
    meta: dict[str, Any], entry: dict[str, Any], context: str
) -> list[str]:
    platforms = validate_platforms(
        entry.get("platforms", meta.get("platforms")), f"{context}.platforms"
    )
    requires = validate_requires(
        entry.get("requires", meta.get("requires")), f"{context}.requires"
    )
    conditions: list[str] = []
    if platform_condition(platforms):
        conditions.append(platform_condition(platforms) or "")
    if tool_condition(requires):
        conditions.append(tool_condition(requires) or "")
    condition = entry.get("condition", meta.get("condition"))
    if condition is not None:
        validate_condition(condition, f"{context}.condition")
        conditions.append(condition)
    return conditions


def wrap_body(conditions: list[str], body: list[str], indent: int = 0) -> list[str]:
    if not conditions:
        return [" " * indent + line if line else "" for line in body]

    lines: list[str] = []
    current = indent
    for condition in conditions:
        lines.append(" " * current + f"if {{ {condition}; }} >/dev/null 2>&1; then")
        current += 2
    lines.extend(" " * current + line if line else "" for line in body)
    for level in reversed(range(indent, current, 2)):
        lines.append(" " * level + "fi")
    return lines


def shell_single_quote(value: str) -> str:
    return "'" + value.replace("'", "'\\''") + "'"


def shell_double_quote(value: str) -> str:
    escaped = value.replace("\\", "\\\\").replace('"', '\\"').replace("`", "\\`")
    return f'"{escaped}"'


def validate_alias_definitions(data: dict[str, Any]) -> dict[str, Any]:
    if "aliases" not in data:
        raise ValueError("aliases.toml: missing [aliases] table")
    unknown_top = set(data) - {"aliases"}
    if unknown_top:
        raise ValueError(
            f"aliases.toml: unknown top-level section(s): {' '.join(sorted(unknown_top))}"
        )
    groups = data["aliases"]
    if not isinstance(groups, dict):
        raise TypeError("aliases.toml: aliases must be a table")
    seen: set[str] = set()
    for group_name, group in groups.items():
        if not isinstance(group, dict):
            raise TypeError(f"aliases.{group_name}: must be a table")
        meta = group.get("meta", {})
        if not isinstance(meta, dict):
            raise TypeError(f"aliases.{group_name}.meta: must be a table")
        allowed_meta = {"requires", "platforms", "condition"}
        unknown_meta = set(meta) - allowed_meta
        if unknown_meta:
            raise ValueError(
                f"aliases.{group_name}.meta: unknown field(s): {', '.join(sorted(unknown_meta))}"
            )
        validate_platforms(
            meta.get("platforms"), f"aliases.{group_name}.meta.platforms"
        )
        validate_requires(meta.get("requires"), f"aliases.{group_name}.meta.requires")
        validate_condition(
            meta.get("condition"), f"aliases.{group_name}.meta.condition"
        )
        for alias_name, entry in group.items():
            if alias_name == "meta":
                continue
            if not isinstance(entry, dict):
                raise TypeError(f"aliases.{group_name}.{alias_name}: must be a table")
            unknown = set(entry) - {
                "command",
                "description",
                "platforms",
                "requires",
                "condition",
            }
            if unknown:
                raise ValueError(
                    f"aliases.{group_name}.{alias_name}: unknown field(s): "
                    f"{', '.join(sorted(unknown))}"
                )
            if not isinstance(entry.get("command"), str) or not entry["command"]:
                raise ValueError(
                    f"aliases.{group_name}.{alias_name}: command is required"
                )
            validate_platforms(
                entry.get("platforms"), f"aliases.{group_name}.{alias_name}.platforms"
            )
            validate_requires(
                entry.get("requires"), f"aliases.{group_name}.{alias_name}.requires"
            )
            validate_condition(
                entry.get("condition"), f"aliases.{group_name}.{alias_name}.condition"
            )
            if alias_name in seen:
                raise ValueError(f"aliases: duplicate alias name: {alias_name}")
            seen |= {alias_name}
    return groups


def validate_env_definitions(data: dict[str, Any]) -> dict[str, Any]:
    if "env" not in data:
        raise ValueError("env.toml: missing [env] table")
    unknown_top = set(data) - {"env"}
    if unknown_top:
        raise ValueError(
            f"env.toml: unknown top-level section(s): {' '.join(sorted(unknown_top))}"
        )
    groups = data["env"]
    if not isinstance(groups, dict):
        raise TypeError("env.toml: env must be a table")
    seen: set[str] = set()
    name_pattern = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*$")
    for group_name, group in groups.items():
        if not isinstance(group, dict):
            raise TypeError(f"env.{group_name}: must be a table")
        for name, entry in group.items():
            if not name_pattern.match(name):
                raise ValueError(f"env.{group_name}: invalid variable name: {name}")
            if not isinstance(entry, dict):
                raise TypeError(f"env.{group_name}.{name}: must be a table")
            unknown = set(entry) - {
                "value",
                "description",
                "platforms",
                "condition",
                "requires",
            }
            if unknown:
                raise ValueError(
                    f"env.{group_name}.{name}: unknown field(s): {' '.join(sorted(unknown))}"
                )
            if not isinstance(entry.get("value"), str):
                raise TypeError(f"env.{group_name}.{name}: value must be a string")
            if name in seen:
                raise ValueError(f"env: duplicate variable: {name}")
            seen |= {name}
            validate_platforms(
                entry.get("platforms"), f"env.{group_name}.{name}.platforms"
            )
            validate_requires(
                entry.get("requires"), f"env.{group_name}.{name}.requires"
            )
            validate_condition(
                entry.get("condition"), f"env.{group_name}.{name}.condition"
            )
    return groups


def validate_path_definitions(data: dict[str, Any]) -> list[str]:
    if set(data) != {"path"}:
        raise ValueError(
            f"path.toml: unknown top-level section(s): {' '.join(sorted(set(data) - {'path'}))}"
        )
    path = data.get("path")
    if not isinstance(path, dict) or set(path) != {"candidates"}:
        raise ValueError("path.toml: [path] must contain only 'candidates'")
    candidates = path["candidates"]
    if not isinstance(candidates, list) or not candidates:
        raise ValueError("path.toml: candidates must be a non-empty array")
    if not all(isinstance(candidate, str) and candidate for candidate in candidates):
        raise ValueError("path.toml: every candidate must be a non-empty string")
    if len(candidates) != len(set(candidates)):
        raise ValueError("path.toml: duplicate PATH candidates")
    return candidates


def validate_init_definitions(data: dict[str, Any]) -> dict[str, dict[str, Any]]:
    if "init" not in data:
        raise ValueError("init.toml: missing [init] table")
    unknown_top = set(data) - {"init"}
    if unknown_top:
        raise ValueError(
            f"init.toml: unknown top-level section(s): {' '.join(sorted(unknown_top))}"
        )
    entries = data["init"]
    if not isinstance(entries, dict):
        raise TypeError("init.toml: init must be a table")
    name_pattern = re.compile(r"^[A-Za-z0-9_.+-]+$")
    for name, entry in entries.items():
        if not name_pattern.match(name):
            raise ValueError(f"init: invalid tool name: {name}")
        if not isinstance(entry, dict):
            raise TypeError(f"init.{name}: must be a table")
        unknown = set(entry) - {
            "description",
            "priority",
            "verify",
            "zsh",
            "platforms",
            "condition",
        }
        if unknown:
            raise ValueError(
                f"init.{name}: unknown field(s): {', '.join(sorted(unknown))}"
            )
        if not isinstance(entry.get("description"), str):
            raise TypeError(f"init.{name}.description must be a string")
        priority = entry.get("priority")
        if not isinstance(priority, int) or isinstance(priority, bool):
            raise TypeError(f"init.{name}.priority must be an integer")
        verify = entry.get("verify")
        if not isinstance(verify, str):
            raise TypeError(f"init.{name}.verify must be a string")
        if not name_pattern.match(verify):
            raise ValueError(f"init.{name}.verify must be a command name")
        zsh = entry.get("zsh")
        if not isinstance(zsh, str):
            raise TypeError(f"init.{name}.zsh must be a string")
        if not zsh.strip():
            raise ValueError(f"init.{name}.zsh must not be empty")
        validate_platforms(entry.get("platforms"), f"init.{name}.platforms")
        validate_condition(entry.get("condition"), f"init.{name}.condition")
    return entries


def validate_plugins_definitions(data: dict[str, Any]) -> dict[str, dict[str, Any]]:
    if "plugins" not in data:
        raise ValueError("plugins.toml: missing [plugins] table")
    unknown_top = set(data) - {"plugins"}
    if unknown_top:
        raise ValueError(
            f"plugins.toml: unknown top-level section(s): {' '.join(sorted(unknown_top))}"
        )
    entries = data["plugins"]
    if not isinstance(entries, dict):
        raise TypeError("plugins.toml: plugins must be a table")
    allowed = {
        "repo",
        "description",
        "load",
        "ice",
        "pick",
        "from",
        "from_source",
        "depends_on",
        "ref",
    }
    for name, entry in entries.items():
        if not isinstance(entry, dict):
            raise TypeError(f"plugins.{name}: must be a table")
        unknown = set(entry) - allowed
        if unknown:
            raise ValueError(
                f"plugins.{name}: unknown field(s): {', '.join(sorted(unknown))}"
            )
        for field in ("repo", "description", "load"):
            if not isinstance(entry.get(field), str) or not entry[field]:
                raise TypeError(f"plugins.{name}.{field} must be a non-empty string")
        if entry["load"] not in PLUGIN_LOAD_ORDER:
            raise ValueError(f"plugins.{name}.load: unsupported strategy")
        ice = entry.get("ice", {})
        if not isinstance(ice, dict) or not all(
            isinstance(k, str) and isinstance(v, (str, bool)) for k, v in ice.items()
        ):
            raise TypeError(
                f"plugins.{name}.ice must map strings to strings or booleans"
            )
        for field in ("pick", "depends_on", "from", "from_source", "ref"):
            if field in entry and not isinstance(entry[field], str):
                raise TypeError(f"plugins.{name}.{field} must be a string")
        if "ref" in entry and not re.fullmatch(r"[0-9a-f]{40}", entry["ref"]):
            raise ValueError(
                f"plugins.{name}.ref must be a 40-character Git commit SHA"
            )
        if "from" in entry and "from_source" in entry:
            raise ValueError(f"plugins.{name}: use from or from_source, not both")
        if entry.get("from", entry.get("from_source")) == "snippet" and not re.search(
            r"/[0-9a-f]{40}/", entry["repo"]
        ):
            raise ValueError(
                f"plugins.{name}.repo must pin the snippet to a 40-character commit"
            )
    return entries


# ═══════════════════════════════════════════════════════════════════════════
# SHELL RENDERERS
# ═══════════════════════════════════════════════════════════════════════════


def render_aliases(groups: dict[str, Any]) -> str:
    lines = generated_header(
        "home/dot_config/zsh/generated/aliases.zsh",
        "Generated zsh aliases from definitions/aliases.toml.",
        "scripts/generate.py, definitions/aliases.toml",
        shellcheck=["# shellcheck shell=bash"],
    )
    lines.extend(
        [
            'if [[ -n "${_DOTFILES_ALIASES_LOADED:-}" ]]; then',
            "  return 0",
            "fi",
            "_DOTFILES_ALIASES_LOADED=1",
            "",
        ]
    )

    for group_name, group in groups.items():
        meta = group.get("meta", {})
        entries = {name: entry for name, entry in group.items() if name != "meta"}
        if not entries:
            continue
        conditions = entry_conditions(meta, {}, f"aliases.{group_name}")
        body: list[str] = []
        for alias_name, entry in entries.items():
            if entry.get("description"):
                body.append(f"# {entry['description']}")
            body.append(
                f"alias -- {shell_single_quote(alias_name)}="
                f"{shell_single_quote(entry['command'])}"
            )
        lines.append(f"# --- {group_name} ---")
        lines.extend(wrap_body(conditions, body))
        lines.append("")

    return "\n".join(lines).rstrip() + "\n"


PORTABLE_ALIAS_FORBIDDEN = ("$", "`", "|", "&&", "||", ";", ">", "<", "\n")


def portable_alias_entries(group: dict[str, Any]) -> dict[str, Any]:
    """Return aliases whose command is a safe plain command for Bash and Fish."""
    entries: dict[str, Any] = {}
    for name, entry in group.items():
        if name == "meta" or not isinstance(entry, dict) or "command" not in entry:
            continue
        if not any(token in entry["command"] for token in PORTABLE_ALIAS_FORBIDDEN):
            entries[name] = entry
    return entries


def render_portable_aliases_bash(groups: dict[str, Any]) -> str:
    lines = generated_header(
        "shells/bash/generated/aliases.bash",
        "Generated portable Bash aliases from definitions/aliases.toml.",
        "scripts/generate.py, definitions/aliases.toml",
        shellcheck=["# shellcheck shell=bash"],
    )
    lines.extend(
        [
            'if [[ -n "${_DOTFILES_BASH_ALIASES_LOADED:-}" ]]; then',
            "  return 0",
            "fi",
            "_DOTFILES_BASH_ALIASES_LOADED=1",
            "",
        ]
    )
    for group_name, group in groups.items():
        entries = portable_alias_entries(group)
        if not entries:
            continue
        meta = group.get("meta", {})
        body: list[str] = []
        for alias_name, entry in entries.items():
            if entry.get("description"):
                body.append(f"# {entry['description']}")
            alias_conditions = entry_conditions(
                {}, entry, f"aliases.{group_name}.{alias_name}"
            )
            body.extend(
                wrap_body(
                    alias_conditions,
                    [
                        (
                            f"alias -- {shell_single_quote(alias_name)}="
                            f"{shell_single_quote(entry['command'])}"
                        )
                    ],
                )
            )
        lines.append(f"# --- {group_name} ---")
        lines.extend(
            wrap_body(
                entry_conditions(meta, {}, f"aliases.{group_name}"),
                body,
            )
        )
        lines.append("")
    return "\n".join(lines).rstrip() + "\n"


def fish_indent_text(text: str) -> str:
    """Return Fish source with the canonical fish_indent formatting."""
    try:
        result = subprocess.run(
            ["fish", "-c", "fish_indent"],
            input=text,
            text=True,
            capture_output=True,
            check=True,
        )
    except FileNotFoundError as error:
        raise RuntimeError(
            "fish (with its fish_indent builtin) is required to generate Fish files;"
            " run through mise exec"
        ) from error
    return result.stdout


# Fish abbreviations expand inline; commands longer than this become functions
# instead (typing `ll` must not print the whole eza command line).
FISH_ABBR_MAX_COMMAND_LENGTH = 60


def render_portable_aliases_fish(groups: dict[str, Any]) -> str:
    lines = generated_header(
        "shells/fish/generated/aliases.fish",
        "Generated portable Fish abbreviations from definitions/aliases.toml.",
        "scripts/generate.py, definitions/aliases.toml",
    )
    lines.extend(
        [
            "if set -q _DOTFILES_FISH_ALIASES_LOADED",
            "    return",
            "end",
            "set -g _DOTFILES_FISH_ALIASES_LOADED 1",
            "",
        ]
    )
    for group_name, group in groups.items():
        entries = portable_alias_entries(group)
        if not entries:
            continue
        meta = group.get("meta", {})
        body: list[str] = []
        for alias_name, entry in entries.items():
            if entry.get("description"):
                body.append(f"# {entry['description']}")
            alias_conditions = fish_conditions(
                {}, entry, f"aliases.{group_name}.{alias_name}"
            )
            command = entry["command"]
            if len(command) > FISH_ABBR_MAX_COMMAND_LENGTH:
                # Long commands become functions: an abbreviation would expand
                # inline to the whole command line every time it is typed.
                wrapped = command.split()[0]
                body.extend(
                    wrap_body_fish(
                        alias_conditions,
                        [
                            f"function {alias_name} --wraps {wrapped}",
                            f"    {command} $argv",
                            "end",
                        ],
                    )
                )
            else:
                body.extend(
                    wrap_body_fish(
                        alias_conditions,
                        [
                            (
                                f"abbr -a -- {fish_single_quote(alias_name)} "
                                f"{fish_single_quote(command)}"
                            )
                        ],
                    )
                )
        lines.append(f"# --- {group_name} ---")
        lines.extend(
            wrap_body_fish(
                fish_conditions(meta, {}, f"aliases.{group_name}"),
                body,
            )
        )
        lines.append("")
    return fish_indent_text("\n".join(lines).rstrip() + "\n")


NUSHELL_ALIAS_SKIP_NAMES = {
    "cp",
    "mv",
    "rm",
    "get",
    "headers",
    "ls",
    "du",
    "watch",
    "http",
    "ps",
    "open",
}
NUSHELL_ALIAS_BUILTIN_COMMANDS = {
    "clear",
    "exit",
    "mkdir",
    "date",
    "cd",
    "rm",
    "cp",
    "mv",
    "cal",
    "ls",
    "cat",
    "get",
    "open",
    "save",
    "echo",
    "print",
    "touch",
    "where",
    "sort",
    "select",
    "each",
    "length",
    "values",
}
NUSHELL_ALIAS_RESERVED = {
    "if",
    "else",
    "for",
    "while",
    "loop",
    "match",
    "return",
    "break",
    "continue",
    "def",
    "let",
    "mut",
    "const",
    "use",
    "module",
    "export",
    "alias",
    "source",
    "hide",
    "where",
    "in",
    "not",
    "and",
    "or",
    "try",
    "catch",
    "finally",
    "throw",
    "trap",
    "exit",
}


def nushell_alias_entries(
    group: dict[str, Any], meta: dict[str, Any]
) -> dict[str, Any]:
    if meta.get("platforms") or meta.get("condition"):
        return {}
    entries: dict[str, Any] = {}
    for alias_name, entry in portable_alias_entries(group).items():
        if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_-]*", alias_name):
            continue
        if alias_name.casefold() in NUSHELL_ALIAS_RESERVED:
            continue
        if alias_name in NUSHELL_ALIAS_SKIP_NAMES:
            continue
        if entry.get("platforms") or entry.get("condition"):
            continue
        first_word = entry["command"].strip().split(maxsplit=1)[0]
        if first_word.casefold() == alias_name.casefold():
            continue
        if first_word in NUSHELL_ALIAS_BUILTIN_COMMANDS:
            continue
        entries[alias_name] = entry
    return entries


def render_nushell_aliases(groups: dict[str, Any]) -> str:
    lines = generated_header(
        "home/dot_config/nushell/generated/aliases.nu",
        "Generated portable Nushell aliases from definitions/aliases.toml.",
        "scripts/generate.py, definitions/aliases.toml",
    )
    for group_name, group in groups.items():
        entries = nushell_alias_entries(group, group.get("meta", {}))
        if not entries:
            continue
        lines.append(f"# --- {group_name} ---")
        for alias_name, entry in entries.items():
            if entry.get("description"):
                lines.append(f"# {entry['description']}")
            lines.append(f"alias {alias_name} = {entry['command']}")
        lines.append("")
    return "\n".join(lines).rstrip() + "\n"


def env_exports_body(groups: dict[str, Any]) -> list[str]:
    lines: list[str] = []
    for group_name, group in groups.items():
        lines.append(f"# --- {group_name} ---")
        for name, entry in group.items():
            conditions = entry_conditions(entry, {}, f"env.{group_name}.{name}")
            if entry.get("description"):
                conditions_prefix = f"# {entry['description']}"
                lines.append(conditions_prefix)
            body = [f"export {name}={shell_double_quote(entry['value'])}"]
            lines.extend(wrap_body(conditions, body))
        lines.append("")
    return lines


def render_env(groups: dict[str, Any]) -> str:
    lines = generated_header(
        "home/dot_config/zsh/generated/env.zsh",
        "Generated zsh environment exports from definitions/env.toml.",
        "scripts/generate.py, definitions/env.toml",
        shellcheck=["# shellcheck shell=bash"],
    )
    lines.extend(
        [
            'if [[ -n "${_DOTFILES_ENV_LOADED:-}" ]]; then',
            "  return 0",
            "fi",
            "_DOTFILES_ENV_LOADED=1",
            "",
        ]
    )
    lines.extend(env_exports_body(groups))

    return "\n".join(lines).rstrip() + "\n"


def render_env_bash(groups: dict[str, Any]) -> str:
    lines = generated_header(
        "shells/shared/env.generated.sh",
        "Generated Bash-compatible environment exports from definitions/env.toml.",
        "scripts/generate.py, definitions/env.toml",
        shellcheck=["# shellcheck shell=bash"],
    )
    lines.extend(env_exports_body(groups))
    return "\n".join(lines).rstrip() + "\n"


ENV_DEFAULT_RE = re.compile(r"^\$\{([A-Za-z_][A-Za-z0-9_]*):-(.*)\}$", re.DOTALL)
FISH_PLATFORM_NAMES = {
    "darwin": "Darwin",
    "macos": "Darwin",
    "linux": "Linux",
    "wsl": "Linux",
}
NUSHELL_PLATFORM_NAMES = {
    "darwin": "macos",
    "macos": "macos",
    "linux": "linux",
    "wsl": "linux",
}


def env_default(name: str, value: str, context: str) -> str:
    """Extract the default from the POSIX ``${NAME:-default}`` form."""
    match = ENV_DEFAULT_RE.fullmatch(value)
    if not match or match.group(1) != name:
        raise ValueError(f"{context}: expected ${{{name}:-default}}, got {value!r}")
    return match.group(2)


def fish_conditions(
    meta: dict[str, Any], entry: dict[str, Any], context: str
) -> list[str]:
    """Return Fish-compatible conditions with the same semantics as the zsh ones."""
    platforms = validate_platforms(
        entry.get("platforms", meta.get("platforms")), f"{context}.platforms"
    )
    requires = validate_requires(
        entry.get("requires", meta.get("requires")), f"{context}.requires"
    )
    conditions: list[str] = []
    if platforms:
        names = sorted({FISH_PLATFORM_NAMES[p] for p in platforms})
        conditions.append("; or ".join(f"test (uname -s) = {name}" for name in names))
    if requires:
        names = list(dict.fromkeys(requires))
        conditions.append("; or ".join(f"type -q {name}" for name in names))
    condition = entry.get("condition", meta.get("condition"))
    if condition is not None:
        validate_condition(condition, f"{context}.condition")
        conditions.append(condition)
    return conditions


def wrap_body_fish(conditions: list[str], body: list[str]) -> list[str]:
    """Wrap a Fish body in nested if blocks."""
    lines: list[str] = []
    indent = 0
    for condition in conditions:
        lines.append(" " * indent + f"if {condition}")
        indent += 4
    lines.extend(" " * indent + line if line else "" for line in body)
    for level in reversed(range(0, indent, 4)):
        lines.append(" " * level + "end")
    return lines


def nushell_condition(condition: str, context: str) -> str:
    """Translate the small documented subset of POSIX test conditions."""
    match = re.fullmatch(r'test -f "([^"]+)"', condition)
    if match:
        return f"({nushell_path_expression(match.group(1))} | path exists)"
    raise ValueError(f"{context}: unsupported Nushell condition: {condition!r}")


def nushell_conditions(
    meta: dict[str, Any], entry: dict[str, Any], context: str
) -> list[str]:
    platforms = validate_platforms(
        entry.get("platforms", meta.get("platforms")), f"{context}.platforms"
    )
    requires = validate_requires(
        entry.get("requires", meta.get("requires")), f"{context}.requires"
    )
    conditions: list[str] = []
    if platforms:
        names = sorted({NUSHELL_PLATFORM_NAMES[p] for p in platforms})
        expression = " or ".join(f"$nu.os-info.name == '{name}'" for name in names)
        conditions.append(f"({expression})")
    if requires:
        names = list(dict.fromkeys(requires))
        expression = " or ".join(f"(which {name} | is-not-empty)" for name in names)
        conditions.append(f"({expression})")
    condition = entry.get("condition", meta.get("condition"))
    if condition is not None:
        validate_condition(condition, f"{context}.condition")
        conditions.append(nushell_condition(condition, f"{context}.condition"))
    return conditions


def wrap_body_nushell(conditions: list[str], body: list[str]) -> list[str]:
    lines: list[str] = []
    indent = 0
    for condition in conditions:
        lines.append(" " * indent + f"if {condition} {{")
        indent += 4
    lines.extend(" " * indent + line if line else "" for line in body)
    for level in reversed(range(0, indent, 4)):
        lines.append(" " * level + "}")
    return lines


def fish_env_value(value: str, context: str) -> str:
    if value == "$(tty)":
        return "(tty)"
    if "$(" in value:
        raise ValueError(f"{context}: unsupported Fish command substitution: {value!r}")
    return fish_double_quote(value)


def nushell_env_value(value: str, context: str) -> str:
    if "$(" in value:
        raise ValueError(
            f"{context}: unsupported Nushell command substitution: {value!r}"
        )
    return nushell_path_expression(value)


def render_env_fish(groups: dict[str, Any]) -> str:
    lines = generated_header(
        "shells/fish/generated/env.fish",
        "Generated native Fish environment exports from definitions/env.toml.",
        "scripts/generate.py, definitions/env.toml",
    )
    for group_name, group in groups.items():
        lines.append(f"# --- {group_name} ---")
        for name, entry in group.items():
            context = f"env.{group_name}.{name}"
            if entry.get("description"):
                lines.append(f"# {entry['description']}")
            default = env_default(name, entry["value"], context)
            body = [
                f'if test -z "${name}"',
                f"    set -gx {name} {fish_env_value(default, context)}",
                "end",
            ]
            conditions = fish_conditions({}, entry, context)
            lines.extend(wrap_body_fish(conditions, body))
        lines.append("")
    return fish_indent_text("\n".join(lines).rstrip() + "\n")


def render_env_nu(groups: dict[str, Any]) -> str:
    lines = generated_header(
        "home/dot_config/nushell/generated/env.nu",
        "Generated native Nushell environment exports from definitions/env.toml.",
        "scripts/generate.py, definitions/env.toml",
    )
    for group_name, group in groups.items():
        lines.append(f"# --- {group_name} ---")
        for name, entry in group.items():
            context = f"env.{group_name}.{name}"
            if entry.get("description"):
                lines.append(f"# {entry['description']}")
            default = env_default(name, entry["value"], context)
            if default == "$(tty)":
                body = [
                    f'if (($env | get -o {name} | default "") | is-empty) {{',
                    "    let __dotfiles_tty = (do { ^tty } | complete)",
                    "    if (($__dotfiles_tty.stdout | str trim) | is-not-empty) {",
                    f"        $env.{name} = ($__dotfiles_tty.stdout | str trim)",
                    "    }",
                    "}",
                ]
            else:
                body = [
                    f'if (($env | get -o {name} | default "") | is-empty) {{',
                    f"    $env.{name} = {nushell_env_value(default, context)}",
                    "}",
                ]
            conditions = nushell_conditions({}, entry, context)
            lines.extend(wrap_body_nushell(conditions, body))
        lines.append("")
    return "\n".join(lines).rstrip() + "\n"


POWERSHELL_PLATFORM_NAMES = {
    "darwin": "$IsMacOS",
    "macos": "$IsMacOS",
    "linux": "$IsLinux",
    "wsl": "$IsLinux",
}
POWERSHELL_ALIAS_RESERVED = {
    "if",
    "for",
    "foreach",
    "while",
    "do",
    "switch",
    "function",
    "filter",
    "return",
    "break",
    "continue",
    "class",
    "using",
    "param",
    "begin",
    "process",
    "end",
    "try",
    "catch",
    "finally",
    "throw",
    "trap",
    "exit",
}
POWERSHELL_STATEMENT_KEYWORDS = {
    "exit",
    "return",
    "throw",
    "break",
    "continue",
    "trap",
}
POWERSHELL_ALIAS_SKIP = {
    "md",  # built-in AllScope alias; Set-Alias -Force cannot replace it
    # Linux-only `ss -tulpn`: superseded by the cross-platform `ports` function
    # in home/dot_config/powershell/helpers-poweruser.ps1.
    "ports",
}
# PowerShell resolves function names case-insensitively. Keep the lowercase
# `ls`/`lx` functions and drop the uppercase-only eza variants rather than let
# them overwrite each other.
POWERSHELL_ALIAS_CASE_COLLISION_SKIP = {
    "lS",
    "lX",
}


def powershell_single_quote(value: str) -> str:
    return "'" + value.replace("'", "''") + "'"


def powershell_expand_string(value: str) -> str:
    """Quote a string while translating POSIX-style ``$VAR`` references."""
    escaped = value.replace("`", "``").replace('"', '`"')
    expanded = re.sub(r"\$([A-Za-z_][A-Za-z0-9_]*)", r"$env:\1", escaped)
    expanded = expanded.replace("@BREW@", "$env:HOMEBREW_PREFIX")
    return f'"{expanded}"'


def powershell_condition(condition: str, context: str) -> str:
    match = re.fullmatch(r'test -f "([^"]+)"', condition)
    if match:
        path = powershell_expand_string(match.group(1))
        return f"(Test-Path -LiteralPath {path} -PathType Leaf)"
    raise ValueError(f"{context}: unsupported PowerShell condition: {condition!r}")


def powershell_conditions(
    meta: dict[str, Any], entry: dict[str, Any], context: str
) -> list[str]:
    platforms = validate_platforms(
        entry.get("platforms", meta.get("platforms")), f"{context}.platforms"
    )
    requires = validate_requires(
        entry.get("requires", meta.get("requires")), f"{context}.requires"
    )
    conditions: list[str] = []
    if platforms:
        flags = sorted({POWERSHELL_PLATFORM_NAMES[p] for p in platforms})
        conditions.append("(" + " -or ".join(flags) + ")")
    if requires:
        names = list(dict.fromkeys(requires))
        expression = " -or ".join(
            f"(Get-Command {powershell_single_quote(name)} -ErrorAction SilentlyContinue)"
            for name in names
        )
        conditions.append(f"({expression})")
    condition = entry.get("condition", meta.get("condition"))
    if condition is not None:
        validate_condition(condition, f"{context}.condition")
        conditions.append(powershell_condition(condition, f"{context}.condition"))
    return conditions


def wrap_body_powershell(conditions: list[str], body: list[str]) -> list[str]:
    lines: list[str] = []
    indent = 0
    for condition in conditions:
        lines.append(" " * indent + f"if ({condition}) {{")
        indent += 4
    lines.extend(" " * indent + line if line else "" for line in body)
    for level in reversed(range(0, indent, 4)):
        lines.append(" " * level + "}")
    return lines


def render_env_powershell(groups: dict[str, Any]) -> str:
    lines = generated_header(
        "home/dot_config/powershell/generated/env.ps1",
        "Generated native PowerShell environment from definitions/env.toml.",
        "scripts/generate.py, definitions/env.toml",
    )
    for group_name, group in groups.items():
        lines.append(f"# --- {group_name} ---")
        for name, entry in group.items():
            context = f"env.{group_name}.{name}"
            if entry.get("description"):
                lines.append(f"# {entry['description']}")
            default = env_default(name, entry["value"], context)
            if default == "$(tty)":
                body = [
                    f"if ([string]::IsNullOrEmpty($env:{name})) {{",
                    "    $__dotfilesTty = Get-Command tty -ErrorAction SilentlyContinue",
                    "    if ($null -ne $__dotfilesTty) {",
                    "        try {",
                    "            $__dotfilesTtyValue = (& tty 2>$null | Out-String).Trim()",
                    f"            if ($LASTEXITCODE -eq 0 -and $__dotfilesTtyValue) {{ $env:{name} = $__dotfilesTtyValue }}",
                    "        } catch { }",
                    "    }",
                    "}",
                ]
            else:
                body = [
                    f"if ([string]::IsNullOrEmpty($env:{name})) {{",
                    f"    $env:{name} = {powershell_expand_string(default)}",
                    "}",
                ]
            conditions = powershell_conditions({}, entry, context)
            lines.extend(wrap_body_powershell(conditions, body))
        lines.append("")
    return "\n".join(lines).rstrip() + "\n"


def render_powershell_path_candidates(candidates: list[str]) -> str:
    lines = generated_header(
        "home/dot_config/powershell/generated/path-candidates.ps1",
        "Generated PowerShell PATH candidates from definitions/path.toml.",
        "scripts/generate.py, definitions/path.toml",
    )
    lines.append("$__dotfilesPathCandidates = @(")
    for index, candidate in enumerate(candidates):
        suffix = "," if index < len(candidates) - 1 else ""
        lines.append(f"    {powershell_expand_string(candidate)}{suffix}")
    lines.append(")")
    return "\n".join(lines).rstrip() + "\n"


def powershell_alias_entries(group: dict[str, Any]) -> dict[str, Any]:
    entries: dict[str, Any] = {}
    for alias_name, entry in portable_alias_entries(group).items():
        if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_-]*", alias_name):
            continue
        if alias_name.casefold() in POWERSHELL_ALIAS_RESERVED:
            continue
        if alias_name.casefold() in POWERSHELL_ALIAS_SKIP:
            continue
        if alias_name in POWERSHELL_ALIAS_CASE_COLLISION_SKIP:
            continue
        first_word = entry["command"].strip().split(maxsplit=1)[0]
        if first_word.casefold() == alias_name.casefold():
            continue
        if first_word.casefold() in POWERSHELL_STATEMENT_KEYWORDS:
            continue
        entries[alias_name] = entry
    return entries


def render_powershell_aliases(groups: dict[str, Any]) -> str:
    lines = generated_header(
        "home/dot_local/share/powershell/Modules/DotfilesAliases/DotfilesAliases.psm1",
        "Generated PowerShell functions from the portable alias subset.",
        "scripts/generate.py, definitions/aliases.toml",
    )
    for group_name, group in groups.items():
        entries = powershell_alias_entries(group)
        if not entries:
            continue
        meta = group.get("meta", {})
        body: list[str] = []
        for alias_name, entry in entries.items():
            if entry.get("description"):
                body.append(f"# {entry['description']}")
            function_lines = [
                f'Remove-Item -Path "Alias:{alias_name}" -ErrorAction SilentlyContinue',
                f"function {alias_name} {{",
                f"    {entry['command']} @args",
                "}",
            ]
            alias_conditions = powershell_conditions(
                {}, entry, f"aliases.{group_name}.{alias_name}"
            )
            body.extend(wrap_body_powershell(alias_conditions, function_lines))
        lines.append(f"# --- {group_name} ---")
        lines.extend(
            wrap_body_powershell(
                powershell_conditions(meta, {}, f"aliases.{group_name}"), body
            )
        )
        lines.append("")
    return "\n".join(lines).rstrip() + "\n"


def render_powershell_alias_manifest(groups: dict[str, Any]) -> str:
    lines = generated_header(
        "home/dot_local/share/powershell/Modules/DotfilesAliases/DotfilesAliases.psd1",
        "Generated manifest for the portable PowerShell alias module.",
        "scripts/generate.py, definitions/aliases.toml",
    )
    names: list[str] = []
    for group in groups.values():
        names.extend(powershell_alias_entries(group))
    duplicates = sorted(
        name
        for name, count in Counter(n.casefold() for n in names).items()
        if count > 1
    )
    if duplicates:
        raise ValueError(
            "PowerShell alias names collide case-insensitively: "
            + ", ".join(duplicates)
        )
    lines.extend(
        [
            "@{",
            "    RootModule = 'DotfilesAliases.psm1'",
            "    ModuleVersion = '1.0.0'",
            "    GUID = 'a20c0a7c-5f34-4e38-9a8c-0b58a09977d4'",
            "    Author = 'ca971'",
            "    Description = 'Portable PowerShell functions generated from definitions/aliases.toml.'",
            "    PowerShellVersion = '7.0'",
            "    FunctionsToExport = @(",
        ]
    )
    for index, name in enumerate(names):
        suffix = "," if index < len(names) - 1 else ""
        lines.append(f"        {powershell_single_quote(name)}{suffix}")
    lines.extend(
        [
            "    )",
            "    CmdletsToExport = @()",
            "    VariablesToExport = @()",
            "    AliasesToExport = @()",
            "}",
        ]
    )
    return "\n".join(lines).rstrip() + "\n"


def shell_path_expression(value: str) -> str:
    value = value.replace("@BREW@", "${_dotfiles_brew_prefix:-}")
    return re.sub(r"\$([A-Za-z_][A-Za-z0-9_]*)", r"${\1:-}", value)


def fish_double_quote(value: str) -> str:
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def fish_single_quote(value: str) -> str:
    return "'" + value.replace("\\", "\\\\").replace("'", "\\'") + "'"


def fish_path_expression(value: str) -> str:
    return fish_double_quote(value.replace("@BREW@", "$__dotfiles_brew_prefix"))


def nushell_path_expression(value: str) -> str:
    pattern = re.compile(r"(\$[A-Za-z_][A-Za-z0-9_]*|@BREW@)")
    bits: list[str] = []
    for part in pattern.split(value):
        if part == "@BREW@":
            bits.append('($env.HOMEBREW_PREFIX? | default "")')
        elif part.startswith("$"):
            bits.append(f'($env.{part[1:]}? | default "")')
        else:
            bits.append(part.replace("\\", "\\\\").replace('"', '\\"'))
    return '$"' + "".join(bits) + '"'


def render_shared_path_candidates(candidates: list[str]) -> str:
    lines = generated_header(
        "shells/shared/path-candidates.sh",
        "Generated zsh/Bash PATH candidates from definitions/path.toml.",
        "scripts/generate.py, definitions/path.toml",
        shellcheck=["# shellcheck shell=bash"],
    )
    lines.append("_DOTFILES_PATH_CANDIDATES=(")
    for candidate in candidates:
        lines.append(f"  {shell_double_quote(shell_path_expression(candidate))}")
    lines.append(")")
    return "\n".join(lines).rstrip() + "\n"


def render_fish_path_candidates(candidates: list[str]) -> str:
    lines = generated_header(
        "shells/fish/generated/path-candidates.fish",
        "Generated Fish PATH candidates from definitions/path.toml.",
        "scripts/generate.py, definitions/path.toml",
    )
    lines.append("set -g __dotfiles_path_candidates \\")
    for index, candidate in enumerate(candidates):
        suffix = " \\" if index < len(candidates) - 1 else ""
        lines.append(f"    {fish_path_expression(candidate)}{suffix}")
    return fish_indent_text("\n".join(lines).rstrip() + "\n")


def render_nushell_path_candidates(candidates: list[str]) -> str:
    lines = generated_header(
        "home/dot_config/nushell/generated/path-candidates.nu",
        "Generated Nushell PATH candidates from definitions/path.toml.",
        "scripts/generate.py, definitions/path.toml",
    )
    lines.append("export def dotfiles_path_candidates [] {")
    lines.append("  [")
    for candidate in candidates:
        lines.append(f"    {nushell_path_expression(candidate)}")
    lines.append("  ]")
    lines.append("}")
    return "\n".join(lines).rstrip() + "\n"


def render_init(entries: dict[str, dict[str, Any]]) -> str:
    lines = generated_header(
        "home/dot_config/zsh/generated/init.zsh",
        "Generated zsh tool initialization from definitions/init.toml.",
        "scripts/generate.py, definitions/init.toml",
        shellcheck=["# shellcheck shell=bash"],
    )
    lines.extend(
        [
            'if [[ -n "${_DOTFILES_INIT_LOADED:-}" ]]; then',
            "  return 0",
            "fi",
            "_DOTFILES_INIT_LOADED=1",
            "",
        ]
    )

    for name, entry in sorted(
        entries.items(), key=lambda item: (item[1]["priority"], item[0])
    ):
        platforms = validate_platforms(entry.get("platforms"), f"init.{name}.platforms")
        conditions: list[str] = []
        if platform_condition(platforms):
            conditions.append(platform_condition(platforms) or "")
        conditions.append(f"command -v {entry['verify']} >/dev/null 2>&1")
        if entry.get("condition"):
            conditions.append(entry["condition"])
        lines.append(f"# [{entry['priority']}] {name} — {entry['description']}")
        lines.extend(wrap_body(conditions, entry["zsh"].strip().splitlines()))
        lines.append("")

    return "\n".join(lines).rstrip() + "\n"


def plugin_ice(entry: dict[str, Any], wait: str | None) -> str:
    parts: list[str] = []
    if wait is not None:
        parts.append(f'wait"{wait}"')
    for key, value in entry.get("ice", {}).items():
        if isinstance(value, bool) and value:
            parts.append(key)
        elif isinstance(value, str) and value:
            parts.append(f'{key}"{value}"')
    if entry.get("ref"):
        parts.append(f'ver"{entry["ref"]}"')
    if entry.get("pick"):
        parts.append(f'pick"{entry["pick"]}"')
    if entry.get("depends_on"):
        parts.append(f'depends-on"{entry["depends_on"]}"')
    return " ".join(parts)


def render_plugins(entries: dict[str, dict[str, Any]]) -> str:
    lines = generated_header(
        "home/dot_config/zsh/generated/plugins.zsh",
        "Generated zinit plugin declarations from definitions/plugins.toml.",
        "scripts/generate.py, definitions/plugins.toml",
        shellcheck=["# shellcheck shell=bash", "# shellcheck disable=SC2154"],
    )
    lines.extend(
        [
            'if [[ -n "${_DOTFILES_PLUGINS_LOADED:-}" ]]; then',
            "  return 0",
            "fi",
            "_DOTFILES_PLUGINS_LOADED=1",
            "",
            "# Zinit bootstrap (data lives under XDG_DATA_HOME).",
            "declare -A ZINIT",
            'ZINIT[HOME_DIR]="${XDG_DATA_HOME}/zinit"',
            'ZINIT[BIN_DIR]="${ZINIT[HOME_DIR]}/zinit.git"',
            'ZINIT[PLUGINS_DIR]="${ZINIT[HOME_DIR]}/plugins"',
            'ZINIT[SNIPPETS_DIR]="${ZINIT[HOME_DIR]}/snippets"',
            'ZINIT[COMPLETIONS_DIR]="${ZINIT[HOME_DIR]}/completions"',
            "",
            'if [[ ! -f "${ZINIT[BIN_DIR]}/zinit.zsh" ]]; then',
            '  command mkdir -p "${ZINIT[HOME_DIR]}"',
            '  command git clone https://github.com/zdharma-continuum/zinit.git "${ZINIT[BIN_DIR]}"',
            f'  command git -C "${{ZINIT[BIN_DIR]}}" checkout --quiet {ZINIT_COMMIT}',
            "fi",
            "",
            "ZINIT[MUTE_WARNINGS]=1",
            'source "${ZINIT[BIN_DIR]}/zinit.zsh"',
            "autoload -Uz _zinit",
            "(( ${+_comps} )) && _comps[zinit]=_zinit",
            "",
            "if (( ${+functions[@zinit-scheduler]} )); then",
            '  functions[_dotfiles_zinit_scheduler_orig]="${functions[@zinit-scheduler]}"',
            '  @zinit-scheduler() { _dotfiles_zinit_scheduler_orig "$@" 2>/dev/null; }',
            "fi",
            "",
        ]
    )

    for strategy in PLUGIN_LOAD_ORDER:
        group = [
            (name, entry)
            for name, entry in entries.items()
            if entry["load"] == strategy
        ]
        if not group:
            continue
        lines.append(f"# --- {strategy} ---")
        for _name, entry in group:
            lines.append(f"# {entry['description']}")
            ice = plugin_ice(entry, PLUGIN_LOAD_WAIT[strategy])
            if ice:
                lines.append(f"zinit ice {ice}")
            source = entry.get("from", entry.get("from_source"))
            if source == "snippet":
                lines.append(f"zinit snippet {entry['repo']}")
            else:
                lines.append(f"zinit light {entry['repo']}")
        lines.append("")

    return "\n".join(lines).rstrip() + "\n"


# ═══════════════════════════════════════════════════════════════════════════
# MACHINE PROFILE AND FEATURE RESOLUTION
# ═══════════════════════════════════════════════════════════════════════════


def uv_tool_entries() -> list[tuple[str, str]]:
    entries: list[tuple[str, str]] = []
    seen: set[str] = set()
    for line in UV_TOOLS_FILE.read_text().splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        match = re.match(r"^([A-Za-z0-9_.-]+)", stripped)
        if not match:
            raise ValueError(f"uv-tools.txt: cannot parse line: {stripped}")
        name = match.group(1)
        if name in seen:
            raise ValueError(f"uv-tools.txt: duplicate tool: {name}")
        seen.add(name)
        entries.append((name, line))
    return entries


def uv_tool_names() -> set[str]:
    return {name for name, _line in uv_tool_entries()}


def validate_profile_tool_names(
    profiles_data: dict[str, Any],
    current_tools: set[str],
    repo_tools: set[str],
) -> None:
    allowed_top = {"meta", "features", "profiles"}
    unknown_top = set(profiles_data) - allowed_top
    if unknown_top:
        raise ValueError(
            f"profiles.toml: unknown top-level field(s): "
            f"{', '.join(sorted(unknown_top))}"
        )

    meta = profiles_data.get("meta", {})
    if not isinstance(meta, dict):
        raise TypeError("profiles.toml: [meta] must be a table")
    unknown_meta = set(meta) - {"description", "active", "required_tools"}
    if unknown_meta:
        raise ValueError(
            f"profiles.meta: unknown field(s): {', '.join(sorted(unknown_meta))}"
        )
    required_tools = validate_requires(
        meta.get("required_tools"), "profiles.meta.required_tools"
    )

    features = profiles_data.get("features")
    if not isinstance(features, dict) or not features:
        raise TypeError("profiles.toml: [features] must be a non-empty table")
    for name, feature in features.items():
        if not isinstance(feature, dict):
            raise TypeError(f"features.{name} must be a table")
        unknown = set(feature) - {"description", "tools"}
        if unknown:
            raise ValueError(
                f"features.{name}: unknown field(s): {', '.join(sorted(unknown))}"
            )
        if "description" in feature and not isinstance(feature["description"], str):
            raise TypeError(f"features.{name}.description must be a string")
        tools = feature.get("tools", [])
        if not isinstance(tools, list) or not all(
            isinstance(tool, str) and tool for tool in tools
        ):
            raise TypeError(f"features.{name}.tools must be a list of strings")
        if len(set(tools)) != len(tools):
            raise ValueError(f"features.{name}.tools contains duplicates")

    profiles = profiles_data.get("profiles", {})
    if not isinstance(profiles, dict) or not profiles:
        raise TypeError("profiles.toml: [profiles] must be a non-empty table")
    for name, profile in profiles.items():
        if not isinstance(profile, dict):
            raise TypeError(f"profiles.{name} must be a table")
        unknown = set(profile) - {"description", "features"}
        if unknown:
            raise ValueError(
                f"profiles.{name}: unknown field(s): {', '.join(sorted(unknown))}"
            )
        if "description" in profile and not isinstance(profile["description"], str):
            raise TypeError(f"profiles.{name}.description must be a string")
        selected = profile.get("features", [])
        if not isinstance(selected, list) or not all(
            isinstance(feature, str) and feature for feature in selected
        ):
            raise TypeError(f"profiles.{name}.features must be a list of strings")
        if len(set(selected)) != len(selected):
            raise ValueError(f"profiles.{name}.features contains duplicates")
        unknown_features = sorted(set(selected) - set(features))
        if unknown_features:
            raise ValueError(
                f"profiles.{name}.features: unknown feature(s): "
                f"{', '.join(unknown_features)}"
            )

    known = set(current_tools) | set(repo_tools) | uv_tool_names() | set(required_tools)
    covered: set[str] = set()
    for name, feature in features.items():
        for tool in feature.get("tools", []):
            if tool not in known:
                raise ValueError(f"features.{name}.tools: unknown tool: {tool}")
            covered.add(tool)

    missing_mise = sorted(set(current_tools) - covered)
    if missing_mise:
        raise ValueError(
            "profiles.toml: mise tools not assigned to any feature: "
            + ", ".join(missing_mise)
        )
    missing_uv = sorted(uv_tool_names() - covered)
    if missing_uv:
        raise ValueError(
            "profiles.toml: uv tools not assigned to any feature: "
            + ", ".join(missing_uv)
        )

    referenced = {
        feature
        for profile in profiles.values()
        for feature in profile.get("features", [])
    }
    unreferenced = sorted(set(features) - referenced)
    if unreferenced:
        raise ValueError(
            f"profiles.toml: features never selected by a profile: "
            f"{', '.join(unreferenced)}"
        )
    if "workstation" in profiles:
        missing_workstation = sorted(
            set(features) - set(profiles["workstation"].get("features", []))
        )
        if missing_workstation:
            raise ValueError(
                "profiles.workstation: must select every feature; missing: "
                + ", ".join(missing_workstation)
            )


def host_profile() -> str | None:
    """Return the profile mapped to this host in definitions/hosts.toml."""
    path = DEFINITIONS_DIR / "hosts.toml"
    if not path.exists():
        return None
    data = load_toml(path)
    hosts = data.get("hosts", {})
    if not isinstance(hosts, dict):
        raise TypeError("hosts.toml: [hosts] must be a table")
    hostname = os.environ.get("DOTFILES_HOSTNAME") or socket.gethostname()
    hostname = hostname.split(".")[0]
    value = hosts.get(hostname)
    if value is None:
        return None
    if not isinstance(value, str):
        raise TypeError("hosts.toml: host profile must be a string")
    return value


def active_profile(profiles_data: dict[str, Any], override: str | None) -> str:
    meta = profiles_data.get("meta", {})
    if not isinstance(meta, dict):
        raise TypeError("profiles.toml: [meta] must be a table")
    active = (
        override
        or os.environ.get("DOTFILES_PROFILE")
        or host_profile()
        or meta.get("active", "workstation")
    )
    if not isinstance(active, str):
        raise TypeError("profiles.toml: active profile must be a string")
    return active


def parse_feature_override(value: str | None) -> list[str]:
    if not value or not value.strip():
        return []
    return [feature for feature in re.split(r"[\s,]+", value.strip()) if feature]


def effective_features(
    profiles_data: dict[str, Any],
    name: str,
    extra_features: list[str] | None = None,
) -> list[str]:
    profiles = profiles_data.get("profiles", {})
    features = profiles_data.get("features", {})
    if name not in profiles:
        raise ValueError(f"profiles: unknown profile: {name}")
    selected = set(profiles[name].get("features", []))
    selected |= set(extra_features or [])
    unknown = sorted(selected - set(features))
    if unknown:
        raise ValueError(f"profiles: unknown feature(s): {', '.join(unknown)}")
    return [feature for feature in features if feature in selected]


def resolve_profile_tools(
    profiles_data: dict[str, Any], feature_names: list[str]
) -> set[str]:
    features = profiles_data.get("features", {})
    unknown = sorted(set(feature_names) - set(features))
    if unknown:
        raise ValueError(f"profiles: unknown feature(s): {', '.join(unknown)}")
    return {
        tool for feature in feature_names for tool in features[feature].get("tools", [])
    }


def build_profile(
    profiles_data: dict[str, Any],
    current_tools: set[str],
    repo_tools: set[str],
    name: str,
    feature_names: list[str],
) -> str:
    meta = profiles_data.get("meta", {})
    if not isinstance(meta, dict):
        raise TypeError("profiles.toml: [meta] must be a table")
    required_tools = validate_requires(
        meta.get("required_tools"), "profiles.meta.required_tools"
    )
    keep = resolve_profile_tools(profiles_data, feature_names) | repo_tools
    keep |= set(required_tools)
    disabled = sorted(current_tools - keep)

    lines = generated_header(
        "home/dot_config/mise/conf.d/10-profile.toml",
        "Generated settings for the active mise toolchain profile.",
        "scripts/generate.py, definitions/profiles.toml",
        active_profile=name,
        active_features=feature_names,
    )
    lines.extend(
        [
            "[settings]",
        ]
    )
    if not disabled:
        lines.append("disable_tools = []")
    else:
        lines.append("disable_tools = [")
        lines.extend(f'  "{tool}",' for tool in disabled)
        lines.append("]")
    lines.append("")
    return "\n".join(lines)


def render_nvim_host_profile(profile_name: str, feature_names: list[str]) -> str:
    """Render the Lua module that selects the embedded Neovim host profile."""

    def quote(value: str) -> str:
        return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'

    lines = [
        "---@file lua/generated/host_profile.lua",
        "---@description Active dotfiles host profile for the embedded Neovim configuration.",
        '---@module "generated.host_profile"',
        "---@author ca971",
        "---@license MIT",
        "---@version 1.0.0",
        "---@since 2026-12-17",
        "---",
        "--- Generated by scripts/generate.py from definitions/profiles.toml; do not edit manually.",
        "---@see definitions/profiles.toml",
        "---",
        "",
        f"-- Active profile: {profile_name}",
        f"-- Active features: {' '.join(feature_names)}",
        "",
        "return {",
        f"\tname = {quote(profile_name)},",
        "\tfeatures = {",
    ]
    lines.extend(f"\t\t{quote(feature)}," for feature in feature_names)
    lines.extend(["\t},", "}", ""])
    return "\n".join(lines)


def build_uv_tools(
    profiles_data: dict[str, Any],
    name: str,
    feature_names: list[str],
) -> str:
    meta = profiles_data.get("meta", {})
    if not isinstance(meta, dict):
        raise TypeError("profiles.toml: [meta] must be a table")
    required_tools = validate_requires(
        meta.get("required_tools"), "profiles.meta.required_tools"
    )
    profiles = profiles_data.get("profiles", {})
    if name not in profiles:
        raise ValueError(f"profiles: unknown profile: {name}")
    enabled = resolve_profile_tools(profiles_data, feature_names) | set(required_tools)

    lines = generated_header(
        "manifests/uv-tools.active.txt",
        "Generated profile-filtered uv tool list.",
        "scripts/generate.py, manifests/uv-tools.txt",
        active_profile=name,
        active_features=feature_names,
    )
    lines.append("# Source: manifests/uv-tools.txt")
    lines.append("")
    for tool_name, line in uv_tool_entries():
        if tool_name in enabled:
            lines.append(line)
    lines.append("")
    return "\n".join(lines)


def render_winget_dsc(winget_manifest: str) -> str:
    """Render a WinGet Configuration (DSC) file from the winget manifest."""
    entries = [
        line.strip()
        for line in winget_manifest.splitlines()
        if line.strip() and not line.strip().startswith("#")
    ]
    lines = [
        "# yaml-language-server: $schema=https://aka.ms/configuration-dsc-schema/0.2",
        "# @generated by scripts/generate.py from manifests/sources/winget-packages.txt",
        "properties:",
        "  configurationVersion: 0.2.0",
        "  resources:",
    ]
    for entry in entries:
        lines += [
            "    - resource: Microsoft.WinGet.DSC/WinGetPackage",
            f"      id: {entry}",
            "      directives:",
            f"        description: Install {entry}",
            "        allowPrerelease: true",
            "      settings:",
            f"        id: {entry}",
            "        source: winget",
        ]
    return "\n".join(lines) + "\n"


def _manifest_entries(manifest: str) -> list[str]:
    """Return the non-comment lines of a generated manifest."""
    return [
        line.strip()
        for line in manifest.splitlines()
        if line.strip() and not line.strip().startswith("#")
    ]


def render_winget_json(winget_manifest: str) -> str:
    """Render a winget import/export JSON list (schema 1.0, craftzdog style).

    One inline package object per line with an ``Id`` key, 2-space indentation
    so the file stays readable, diff-friendly and Prettier-clean.
    """
    entries = _manifest_entries(winget_manifest)
    lines = [
        "{",
        '  "$schema": "https://aka.ms/winget-packages.schema.1.0.json",',
        '  "WinGetVersion": "1.0.0",',
        '  "Sources": [',
        "    {",
        '      "SourceDetails": {',
        '        "Name": "winget",',
        '        "Identifier": "Microsoft.Winget.Source_8wekyb3d8bbwe",',
        '        "Argument": "https://cdn.winget.microsoft.com/cache",',
        '        "Type": "Microsoft.PreIndexed.Package"',
        "      },",
        '      "Packages": [',
    ]
    for index, entry in enumerate(entries):
        comma = "," if index < len(entries) - 1 else ""
        lines.append(f'        {{ "Id": {json.dumps(entry)} }}{comma}')
    lines += [
        "      ]",
        "    }",
        "  ]",
        "}",
    ]
    return "\n".join(lines) + "\n"


def render_scoop_json(scoop_manifest: str) -> str:
    """Render a Scoop import/export JSON file (craftzdog style).

    The bucket and each app are single-line objects, one app per line, with
    the minimal ``Name``/``Source`` fields that ``scoop import`` consumes.
    """
    entries = _manifest_entries(scoop_manifest)
    lines = [
        "{",
        '  "buckets": [',
        '    { "Name": "main", "Source": "https://github.com/ScoopInstaller/Main" }',
        "  ],",
        '  "apps": [',
    ]
    for index, entry in enumerate(entries):
        comma = "," if index < len(entries) - 1 else ""
        lines.append(f'    {{ "Name": {json.dumps(entry)}, "Source": "main" }}{comma}')
    lines += [
        "  ]",
        "}",
    ]
    return "\n".join(lines) + "\n"


def validate_terminal_fonts(data: dict[str, Any]) -> dict[str, Any]:
    """Validate the shared Ghostty/WezTerm font specification."""
    font = data.get("font")
    if not isinstance(font, dict):
        raise TypeError("terminal-fonts: missing [font] table")
    family = font.get("family")
    if not isinstance(family, str) or not family.strip():
        raise ValueError("terminal-fonts: font.family must be a non-empty string")
    fallbacks = font.get("fallbacks", [])
    if not isinstance(fallbacks, list) or not all(
        isinstance(item, str) and item.strip() for item in fallbacks
    ):
        raise ValueError("terminal-fonts: font.fallbacks must be a list of names")
    if family in fallbacks or len(fallbacks) != len(set(fallbacks)):
        raise ValueError("terminal-fonts: duplicate fallback family")
    size = font.get("size")
    if not isinstance(size, (int, float)) or size <= 0:
        raise ValueError("terminal-fonts: font.size must be a positive number")
    features = font.get("features", [])
    if not isinstance(features, list) or not all(
        isinstance(item, str) and item.strip() for item in features
    ):
        raise ValueError("terminal-fonts: font.features must be a list of names")
    weights = data.get("weights")
    if not isinstance(weights, dict):
        raise TypeError("terminal-fonts: missing [weights] table")
    missing = [key for key in TERMINAL_WEIGHT_KEYS if key not in weights]
    extra = [key for key in weights if key not in TERMINAL_WEIGHT_KEYS]
    if missing or extra:
        raise ValueError(
            "terminal-fonts: weights must define exactly "
            + ", ".join(TERMINAL_WEIGHT_KEYS)
            + f" (missing: {', '.join(missing) or '-'}; extra: {', '.join(extra) or '-'})"
        )
    for key in TERMINAL_WEIGHT_KEYS:
        entry = weights[key]
        if not isinstance(entry, dict):
            raise TypeError(f"terminal-fonts: weights.{key} must be a table")
        if not isinstance(entry.get("weight"), str) or not entry["weight"]:
            raise TypeError(f"terminal-fonts: weights.{key}.weight must be a string")
        if not isinstance(entry.get("italic"), bool):
            raise TypeError(f"terminal-fonts: weights.{key}.italic must be a boolean")
    return data


def render_ghostty_font_conf(spec: dict[str, Any]) -> str:
    """Render Ghostty's typography module from the shared font spec."""
    font = spec["font"]
    families = [font["family"], *font["fallbacks"]]
    lines = generated_header(
        "home/dot_config/ghostty/conf.d/10-font.conf",
        "Typography and Nerd Fonts — generated from definitions/terminal-fonts.toml.",
        "scripts/generate.py, definitions/terminal-fonts.toml, docs/TERMINALS.md",
    )
    lines += [
        "",
        "# Primary and fallback families. Ghostty repeats font-family to build",
        "# the fallback chain: JetBrainsMono Nerd Font Mono first, then",
        "# CaskaydiaCove Nerd Font and Iosevka Nerd Font.",
    ]
    for family in families:
        lines.append(f"font-family = {family}")
    lines.append("font-style = Regular")
    for slot, suffix, style in (
        ("bold", "-bold", "Bold"),
        ("italic", "-italic", "Italic"),
        ("bold_italic", "-bold-italic", "Bold Italic"),
    ):
        for family in families:
            lines.append(f"font-family{suffix} = {family}")
        lines.append(f"font-style{suffix} = {style}")
    lines += [
        "",
        "# Base size in points; runtime-adjustable with Ctrl+= / Ctrl+- / Ctrl+0.",
        f"font-size = {font['size']}",
        "",
        "# Contextual alternates and standard ligatures.",
    ]
    for feature in font["features"]:
        lines.append(f"font-feature = {feature}")
    lines += [
        "",
        "# Weight faces declared in definitions/terminal-fonts.toml (installed",
        "# for every family above):",
    ]
    weights = spec["weights"]
    for key in TERMINAL_WEIGHT_KEYS:
        entry = weights[key]
        style = entry["weight"] + (" Italic" if entry["italic"] else "")
        lines.append(f"#   {key} = {style}")
    lines += [
        "#",
        "# Ghostty exposes four style slots (regular/bold/italic/bold-italic);",
        "# ExtraLight/Light faces are selected by overriding font-style in",
        "# local/ghostty/99-local.conf.",
        "",
    ]
    return "\n".join(lines)


def render_wezterm_font_spec(spec: dict[str, Any]) -> str:
    """Render WezTerm's generated font spec Lua module from the shared spec."""
    font = spec["font"]
    weights = spec["weights"]
    features = ", ".join(json.dumps(f"{item}=1") for item in font["features"])
    lines = [
        "-- ═══════════════════════════════════════════════════════════════════════════",
        "-- @file        home/dot_config/wezterm/core/font_spec.lua",
        "-- @description Shared terminal font specification — generated from",
        "--              definitions/terminal-fonts.toml by scripts/generate.py.",
        "-- @author      ca971",
        "-- @license     MIT",
        "-- @since       2026-12-30",
        "-- @see         definitions/terminal-fonts.toml, core/fonts.lua",
        "-- ═══════════════════════════════════════════════════════════════════════════",
        "",
        "return {",
        f"  family = {json.dumps(font['family'])},",
        "  fallbacks = { "
        + ", ".join(json.dumps(item) for item in font["fallbacks"])
        + " },",
        f"  size = {float(font['size'])},",
        f"  features = {{ {features} }},",
        "  weights = {",
    ]
    for key in TERMINAL_WEIGHT_KEYS:
        entry = weights[key]
        italic = "true" if entry["italic"] else "false"
        lines.append(
            f"    {key} = {{ weight = {json.dumps(entry['weight'])}, italic = {italic} }},"
        )
    lines += ["  },", "}", ""]
    return "\n".join(lines)


def render_system_manifest(
    manifest_name: str,
    source_name: str,
    profiles_data: dict[str, Any],
    active_profile_name: str,
) -> str:
    source = SYSTEM_MANIFEST_SOURCES / source_name
    profile_names = set(profiles_data.get("profiles", {}))
    entries: list[str] = []
    for line_number, raw in enumerate(source.read_text().splitlines(), 1):
        stripped = raw.strip()
        if not stripped or stripped.startswith("#"):
            continue
        match = PROFILE_TAG_RE.match(raw.rstrip())
        if not match:
            raise ValueError(
                f"manifests/sources/{source_name}:{line_number}: "
                "missing '# @profiles:' tag"
            )
        tags = match.group("profiles").split()
        unknown = sorted(set(tags) - profile_names)
        if unknown:
            raise ValueError(
                f"manifests/sources/{source_name}:{line_number}: "
                f"unknown profile(s): {', '.join(unknown)}"
            )
        if active_profile_name in tags:
            entries.append(match.group("entry").rstrip())

    if len(entries) != len(set(entries)):
        raise ValueError(f"manifests/sources/{source_name}: duplicate selected entries")
    if manifest_name == "flatpak-apps.active.txt":
        for entry in entries:
            if not FLATPAK_APP_ID_RE.fullmatch(entry):
                raise ValueError(
                    f"manifests/sources/{source_name}: invalid Flatpak app ID: {entry}"
                )

    lines = generated_header(
        f"manifests/{manifest_name}",
        SYSTEM_MANIFEST_SPECS[manifest_name][1],
        f"scripts/generate.py, manifests/sources/{source_name}",
        active_profile=active_profile_name,
    )
    lines.append(f"# Source: manifests/sources/{source_name}")
    lines.append("")
    lines.extend(entries)
    lines.append("")
    return "\n".join(lines)


# ═══════════════════════════════════════════════════════════════════════════
# CLI ENTRY POINT
# ═══════════════════════════════════════════════════════════════════════════


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check", action="store_true", help="verify generated files are current"
    )
    parser.add_argument("--profile", help="override the active profile")
    parser.add_argument(
        "--features",
        help="comma/space-separated additional toolchain features for this run",
    )
    parser.add_argument(
        "--print-features",
        action="store_true",
        help="print the effective active features and exit",
    )
    parser.add_argument(
        "--output-root",
        type=Path,
        default=ROOT,
        help="write generated files under this root instead of the repository",
    )
    args = parser.parse_args()

    try:
        aliases_data, env_data, init_data, path_data, plugins_data, profiles_data = (
            load_definitions()
        )
        terminal_fonts = validate_terminal_fonts(
            load_toml(DEFINITIONS_DIR / "terminal-fonts.toml")
        )
        alias_groups = validate_alias_definitions(aliases_data)
        env_groups = validate_env_definitions(env_data)
        init_entries = validate_init_definitions(init_data)
        path_candidates = validate_path_definitions(path_data)
        plugin_entries = validate_plugins_definitions(plugins_data)
        current_tools = set(load_toml(GLOBAL_TOOLS_FILE).get("tools", {}))
        repo_tools = set(load_toml(PROJECT_MISE_FILE).get("tools", {}))
        validate_profile_tool_names(profiles_data, current_tools, repo_tools)
        profile_name = active_profile(profiles_data, args.profile)
        if profile_name not in profiles_data.get("profiles", {}):
            raise ValueError(f"profiles: active profile not found: {profile_name}")
        missing_nvim_profiles = sorted(
            set(profiles_data.get("profiles", {})) - NVIM_PROFILE_NAMES
        )
        if missing_nvim_profiles:
            raise ValueError(
                "profiles: missing Neovim host profile for: "
                + ", ".join(missing_nvim_profiles)
            )
        features_override = (
            args.features
            if args.features is not None
            else os.environ.get("DOTFILES_FEATURES")
        )
        feature_names = effective_features(
            profiles_data,
            profile_name,
            parse_feature_override(features_override),
        )
        if args.print_features:
            print(" ".join(feature_names))
            return 0
        profile_file = build_profile(
            profiles_data, current_tools, repo_tools, profile_name, feature_names
        )
        uv_tools_file = build_uv_tools(profiles_data, profile_name, feature_names)
        outputs = {
            GENERATED_ALIASES: render_aliases(alias_groups),
            GENERATED_ALIASES_BASH: render_portable_aliases_bash(alias_groups),
            GENERATED_ALIASES_FISH: render_portable_aliases_fish(alias_groups),
            GENERATED_ALIASES_NU: render_nushell_aliases(alias_groups),
            GENERATED_ALIASES_POWERSHELL: render_powershell_aliases(alias_groups),
            GENERATED_ALIASES_POWERSHELL_MANIFEST: render_powershell_alias_manifest(
                alias_groups
            ),
            GENERATED_ENV: render_env(env_groups),
            GENERATED_ENV_BASH: render_env_bash(env_groups),
            GENERATED_ENV_FISH: render_env_fish(env_groups),
            GENERATED_ENV_NU: render_env_nu(env_groups),
            GENERATED_ENV_POWERSHELL: render_env_powershell(env_groups),
            GENERATED_INIT: render_init(init_entries),
            GENERATED_PLUGINS: render_plugins(plugin_entries),
            GENERATED_PROFILE: profile_file,
            GENERATED_NVIM_PROFILE: render_nvim_host_profile(
                profile_name, feature_names
            ),
            GENERATED_UV_TOOLS: uv_tools_file,
            GENERATED_PATH_SH: render_shared_path_candidates(path_candidates),
            GENERATED_PATH_FISH: render_fish_path_candidates(path_candidates),
            GENERATED_PATH_NU: render_nushell_path_candidates(path_candidates),
            GENERATED_PATH_POWERSHELL: render_powershell_path_candidates(
                path_candidates
            ),
            GENERATED_GHOSTTY_FONT: render_ghostty_font_conf(terminal_fonts),
            GENERATED_WEZTERM_FONT_SPEC: render_wezterm_font_spec(terminal_fonts),
        }
        for manifest_name, (source_name, _description) in SYSTEM_MANIFEST_SPECS.items():
            outputs[Path("manifests") / manifest_name] = render_system_manifest(
                manifest_name, source_name, profiles_data, profile_name
            )
        outputs[Path("manifests/winget-config.dsc.yaml")] = render_winget_dsc(
            outputs[Path("manifests/winget-packages.txt")]
        )
        outputs[Path("manifests/winget.json")] = render_winget_json(
            outputs[Path("manifests/winget-packages.txt")]
        )
        outputs[Path("manifests/scoop.json")] = render_scoop_json(
            outputs[Path("manifests/scoop-apps.txt")]
        )
    except (OSError, TypeError, ValueError, tomllib.TOMLDecodeError) as exc:
        print(f"generate: {exc}", file=sys.stderr)
        return 1

    if args.check:
        stale: list[Path] = []
        for relative, expected in outputs.items():
            path = args.output_root / relative
            if not path.is_file() or path.read_text() != expected:
                stale.append(relative)
        if stale:
            for path in stale:
                print(f"generate: stale: {path}", file=sys.stderr)
            print(
                "generate: run `just generate` and commit the result", file=sys.stderr
            )
            return 1
        print(
            f"generated files are current (profile: {profile_name}; "
            f"features: {' '.join(feature_names)})"
        )
        return 0

    for relative, content in outputs.items():
        path = args.output_root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content)
    print(
        f"generated {len(outputs)} files (profile: {profile_name}; "
        f"features: {' '.join(feature_names)})"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
