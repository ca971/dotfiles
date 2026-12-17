#!/usr/bin/env python3
"""Generate shell fragments and the mise profile from the definitions SSOT."""

from __future__ import annotations

import argparse
import os
import re
import sys
import tomllib
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
DEFINITIONS_DIR = ROOT / "definitions"
PROJECT_MISE_FILE = ROOT / ".mise.toml"
GLOBAL_TOOLS_FILE = ROOT / "home/dot_config/mise/conf.d/20-tools.toml"
UV_TOOLS_FILE = ROOT / "manifests/uv-tools.txt"

GENERATED_ALIASES = Path("home/dot_config/zsh/generated/aliases.zsh")
GENERATED_ENV = Path("home/dot_config/zsh/generated/env.zsh")
GENERATED_INIT = Path("home/dot_config/zsh/generated/init.zsh")
GENERATED_PLUGINS = Path("home/dot_config/zsh/generated/plugins.zsh")
GENERATED_PROFILE = Path("home/dot_config/mise/conf.d/10-profile.toml")
GENERATED_UV_TOOLS = Path("manifests/uv-tools.active.txt")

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


def load_toml(path: Path) -> dict[str, Any]:
    with path.open("rb") as handle:
        return tomllib.load(handle)


def load_definitions() -> tuple[
    dict[str, Any], dict[str, Any], dict[str, Any], dict[str, Any], dict[str, Any]
]:
    aliases = load_toml(DEFINITIONS_DIR / "aliases.toml")
    env = load_toml(DEFINITIONS_DIR / "env.toml")
    init = load_toml(DEFINITIONS_DIR / "init.toml")
    plugins = load_toml(DEFINITIONS_DIR / "plugins.toml")
    profiles = load_toml(DEFINITIONS_DIR / "profiles.toml")
    return aliases, env, init, plugins, profiles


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
            unknown = set(entry) - {"command", "description"}
            if unknown:
                raise ValueError(
                    f"aliases.{group_name}.{alias_name}: unknown field(s): "
                    f"{', '.join(sorted(unknown))}"
                )
            if not isinstance(entry.get("command"), str) or not entry["command"]:
                raise ValueError(
                    f"aliases.{group_name}.{alias_name}: command is required"
                )
            if alias_name in seen:
                raise ValueError(f"aliases: duplicate alias name: {alias_name}")
            seen |= {alias_name}
    return groups


def validate_env_definitions(data: dict[str, Any]) -> dict[str, Any]:
    if "env" not in data:
        raise ValueError("env.toml: missing [env] table")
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


def validate_init_definitions(data: dict[str, Any]) -> dict[str, dict[str, Any]]:
    if "init" not in data:
        raise ValueError("init.toml: missing [init] table")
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
        for field in ("pick", "depends_on", "from", "from_source"):
            if field in entry and not isinstance(entry[field], str):
                raise TypeError(f"plugins.{name}.{field} must be a string")
        if "from" in entry and "from_source" in entry:
            raise ValueError(f"plugins.{name}: use from or from_source, not both")
    return entries


def render_aliases(groups: dict[str, Any]) -> str:
    lines = [
        "# shellcheck shell=bash",
        "# AUTO-GENERATED by scripts/generate.py from definitions/aliases.toml.",
        "# Do not edit; run: just generate",
        "",
        'if [[ -n "${_DOTFILES_ALIASES_LOADED:-}" ]]; then',
        "  return 0",
        "fi",
        "_DOTFILES_ALIASES_LOADED=1",
        "",
    ]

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


def render_env(groups: dict[str, Any]) -> str:
    lines = [
        "# shellcheck shell=bash",
        "# AUTO-GENERATED by scripts/generate.py from definitions/env.toml.",
        "# Do not edit; run: just generate",
        "",
        'if [[ -n "${_DOTFILES_ENV_LOADED:-}" ]]; then',
        "  return 0",
        "fi",
        "_DOTFILES_ENV_LOADED=1",
        "",
    ]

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

    return "\n".join(lines).rstrip() + "\n"


def render_init(entries: dict[str, dict[str, Any]]) -> str:
    lines = [
        "# shellcheck shell=bash",
        "# AUTO-GENERATED by scripts/generate.py from definitions/init.toml.",
        "# Do not edit; run: just generate",
        "",
        'if [[ -n "${_DOTFILES_INIT_LOADED:-}" ]]; then',
        "  return 0",
        "fi",
        "_DOTFILES_INIT_LOADED=1",
        "",
    ]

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
    if entry.get("pick"):
        parts.append(f'pick"{entry["pick"]}"')
    if entry.get("depends_on"):
        parts.append(f'depends-on"{entry["depends_on"]}"')
    return " ".join(parts)


def render_plugins(entries: dict[str, dict[str, Any]]) -> str:
    lines = [
        "# shellcheck shell=bash",
        "# shellcheck disable=SC2154",
        "# AUTO-GENERATED by scripts/generate.py from definitions/plugins.toml.",
        "# Do not edit; run: just generate",
        "",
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
        "fi",
        "",
        "ZINIT[MUTE_WARNINGS]=1",
        'source "${ZINIT[BIN_DIR]}/zinit.zsh"',
        "autoload -Uz _zinit",
        "(( ${+_comps} )) && _comps[zinit]=_zinit",
        "",
        "if (( ${+functions[@zinit-scheduler]} )); then",
        '  functions[-zinit-scheduler-orig]="${functions[@zinit-scheduler]}"',
        '  @zinit-scheduler() { @zinit-scheduler-orig "$@" 2>/dev/null; }',
        "fi",
        "",
    ]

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


def resolve_profile(
    name: str,
    profiles_data: dict[str, Any],
    current_tools: set[str],
    seen: set[str] | None = None,
) -> set[str]:
    seen = seen or set()
    profiles = profiles_data.get("profiles", {})
    if name not in profiles:
        raise ValueError(f"profiles: unknown profile: {name}")
    if name in seen:
        raise ValueError(
            f"profiles: inheritance cycle: {' -> '.join(sorted(seen | {name}))}"
        )
    seen = seen | {name}
    profile = profiles[name]
    if profile.get("all"):
        return set(current_tools)
    tools = set(profile.get("tools", []))
    parent = profile.get("extends")
    if parent:
        if not isinstance(parent, str):
            raise TypeError(f"profiles.{name}.extends must be a string")
        tools |= resolve_profile(parent, profiles_data, current_tools, seen)
    return tools


def active_profile(profiles_data: dict[str, Any], override: str | None) -> str:
    meta = profiles_data.get("meta", {})
    if not isinstance(meta, dict):
        raise TypeError("profiles.toml: [meta] must be a table")
    active = (
        override or os.environ.get("DOTFILES_PROFILE") or meta.get("active", "full")
    )
    if not isinstance(active, str):
        raise TypeError("profiles.toml: active profile must be a string")
    return active


def build_profile(
    profiles_data: dict[str, Any],
    current_tools: set[str],
    repo_tools: set[str],
    name: str,
) -> str:
    meta = profiles_data.get("meta", {})
    if not isinstance(meta, dict):
        raise TypeError("profiles.toml: [meta] must be a table")
    required_tools = validate_requires(
        meta.get("required_tools"), "profiles.meta.required_tools"
    )
    tool_map = profiles_data.get("tool_map", {})
    if not isinstance(tool_map, dict) or not all(
        isinstance(k, str) and isinstance(v, str) for k, v in tool_map.items()
    ):
        raise ValueError("profiles.toml: [tool_map] must map strings to strings")

    resolved = resolve_profile(name, profiles_data, current_tools)
    mapped = {tool_map.get(tool, tool) for tool in resolved}
    keep = set(current_tools) if profiles_data["profiles"][name].get("all") else mapped
    keep |= repo_tools | set(required_tools)
    disabled = sorted(current_tools - keep)

    lines = [
        "# AUTO-GENERATED by scripts/generate.py from definitions/profiles.toml",
        f"# Active profile: {name}",
        "# Do not edit; run: just generate",
        "",
        "[settings]",
    ]
    if not disabled:
        lines.append("disable_tools = []")
    else:
        lines.append("disable_tools = [")
        lines.extend(f'  "{tool}",' for tool in disabled)
        lines.append("]")
    lines.append("")
    return "\n".join(lines)


def build_uv_tools(
    profiles_data: dict[str, Any],
    current_tools: set[str],
    name: str,
) -> str:
    meta = profiles_data.get("meta", {})
    if not isinstance(meta, dict):
        raise TypeError("profiles.toml: [meta] must be a table")
    required_tools = validate_requires(
        meta.get("required_tools"), "profiles.meta.required_tools"
    )
    tool_map = profiles_data.get("tool_map", {})
    if not isinstance(tool_map, dict) or not all(
        isinstance(k, str) and isinstance(v, str) for k, v in tool_map.items()
    ):
        raise ValueError("profiles.toml: [tool_map] must map strings to strings")
    profiles = profiles_data.get("profiles", {})
    if not isinstance(profiles, dict):
        raise TypeError("profiles.toml: [profiles] must be a table")
    if name not in profiles:
        raise ValueError(f"profiles: unknown profile: {name}")
    profile = profiles[name]
    if not isinstance(profile, dict):
        raise TypeError(f"profiles.{name} must be a table")

    enabled: set[str] | None
    if profile.get("all"):
        enabled = None
    else:
        resolved = resolve_profile(name, profiles_data, current_tools)
        enabled = {tool_map.get(tool, tool) for tool in resolved} | set(required_tools)

    lines = [
        "# AUTO-GENERATED by scripts/generate.py from definitions/profiles.toml",
        f"# Active profile: {name}",
        "# Source: manifests/uv-tools.txt",
        "# Do not edit; run: just generate",
        "",
    ]
    for line in UV_TOOLS_FILE.read_text().splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        match = re.match(r"^([A-Za-z0-9_.-]+)", stripped)
        if not match:
            raise ValueError(f"uv-tools.txt: cannot parse line: {stripped}")
        if enabled is None or match.group(1) in enabled:
            lines.append(line)
    lines.append("")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check", action="store_true", help="verify generated files are current"
    )
    parser.add_argument("--profile", help="override the active profile")
    parser.add_argument(
        "--output-root",
        type=Path,
        default=ROOT,
        help="write generated files under this root instead of the repository",
    )
    args = parser.parse_args()

    try:
        aliases_data, env_data, init_data, plugins_data, profiles_data = (
            load_definitions()
        )
        alias_groups = validate_alias_definitions(aliases_data)
        env_groups = validate_env_definitions(env_data)
        init_entries = validate_init_definitions(init_data)
        plugin_entries = validate_plugins_definitions(plugins_data)
        current_tools = set(load_toml(GLOBAL_TOOLS_FILE).get("tools", {}))
        repo_tools = set(load_toml(PROJECT_MISE_FILE).get("tools", {}))
        profile_name = active_profile(profiles_data, args.profile)
        if profile_name not in profiles_data.get("profiles", {}):
            raise ValueError(f"profiles: active profile not found: {profile_name}")
        profile_file = build_profile(
            profiles_data, current_tools, repo_tools, profile_name
        )
        uv_tools_file = build_uv_tools(profiles_data, current_tools, profile_name)
        outputs = {
            GENERATED_ALIASES: render_aliases(alias_groups),
            GENERATED_ENV: render_env(env_groups),
            GENERATED_INIT: render_init(init_entries),
            GENERATED_PLUGINS: render_plugins(plugin_entries),
            GENERATED_PROFILE: profile_file,
            GENERATED_UV_TOOLS: uv_tools_file,
        }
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
        print(f"generated files are current (profile: {profile_name})")
        return 0

    for relative, content in outputs.items():
        path = args.output_root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content)
    print(f"generated {len(outputs)} files (profile: {profile_name})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
