#!/usr/bin/env python3
"""Validate the invariants shared by the managed Starship themes."""

from __future__ import annotations

import re
import sys
import tomllib
from collections import Counter
from pathlib import Path

THEMES = ("powerline", "minimal", "nerd")
SHELL_LABELS = {
    "bash_indicator": "bash",
    "zsh_indicator": "zsh",
    "fish_indicator": "fish",
    "nu_indicator": "nu",
    "powershell_indicator": "pwsh",
}
POWERLINE_PALETTES = (
    "catppuccin_mocha",
    "catppuccin_macchiato",
    "catppuccin_frappe",
    "catppuccin_latte",
    "tokyonight",
    "gruvbox_material",
    "nord",
    "rose_pine",
    "kanagawa",
    "everforest",
    "solarized_osaka",
    "nvim_statusline",
)
# Nerd Font glyphs expected for the platforms the dotfiles are deployed on.
# Starship resolves the symbol at runtime through os_info::get(); these keys
# must exist in every theme that renders $os so no platform falls back to the
# emoji defaults (or the Unknown glyph).
OS_PLATFORM_SYMBOLS = {
    "Macos": 0xF179,
    "Windows": 0xF17A,
    "FreeBSD": 0xF28F,
    "OpenBSD": 0xF328,
    "NetBSD": 0xF024,
    "Linux": 0xF17C,
    "Debian": 0xF306,
    "Ubuntu": 0xF31B,
    "Fedora": 0xF30A,
    "Arch": 0xF303,
    "Alpine": 0xF300,
}
# Shell indicator icons must exist in Nerd Fonts v3.0.0 (and later). The old
# md-alpha_*_box glyphs rendered as "missing character" boxes in the nerd theme.
SAFE_SHELL_ICONS = frozenset({0xF018D, 0xF1183, 0xF023A, 0xE795, 0xF0A0A})
# Power-user contract for the nerd theme: dense ops view, no placeholder
# package version ($package showed v0.0.0 for the dotfiles pyproject.toml).
NERD_REQUIRED_TOKENS = frozenset(
    {
        "$git_metrics",
        "$sudo",
        "$helm",
        "$mise",
        "$direnv",
        "$container",
        "$netns",
        "$aws",
        "$bun",
        "$deno",
        "$perl",
        "$erlang",
        "$elixir",
        "$terraform",
        "$memory_usage",
        "$cmd_duration",
        "$jobs",
        "$battery",
    }
)
PALETTE_KEYS = (
    "rosewater",
    "flamingo",
    "pink",
    "mauve",
    "red",
    "maroon",
    "peach",
    "yellow",
    "green",
    "teal",
    "sky",
    "sapphire",
    "blue",
    "lavender",
    "text",
    "subtext1",
    "subtext0",
    "overlay2",
    "overlay1",
    "overlay0",
    "surface2",
    "surface1",
    "surface0",
    "base",
    "mantle",
    "crust",
)
HEX_COLOR = re.compile(r"^#[0-9a-fA-F]{6}$")
# Style strings are space-separated tokens: modifiers, palette colour names,
# `bg:<colour>` / `fg:<colour>` and Starship's `prev_bg` / `prev_fg`. A hex
# value in the theme configuration itself would bypass the palette blocks and
# make a palette switch change more than the colours, so it is rejected.
STYLE_MODIFIERS = frozenset(
    {
        "bold",
        "dimmed",
        "italic",
        "underline",
        "blink",
        "reverse",
        "hidden",
        "strikethrough",
        "none",
        "prev_bg",
        "prev_fg",
    }
)
STYLE_FIELDS = frozenset({"style", "style_user", "style_root", "read_only_style"})
FORMAT_FIELDS = frozenset({"format", "right_format", "continuation_prompt"})
STYLE_BLOCK = re.compile(r"\]\(([^)]*)\)")
STYLE_COLOR = re.compile(r"^(?:bg|fg):(.+)$")
HARDCODED_HEX = re.compile(r"#[0-9a-fA-F]{6}\b")
# The checked-in powerline theme is the "slant" variant: left cap, divider,
# right cap. The alternative glyphs must not leak into the default file.
POWERLINE_DEFAULT_GLYPHS = ("\ue0b6", "\ue0bc", "\ue0b4")
POWERLINE_ALTERNATE_GLYPHS = ("\ue0b0",)


def iter_config_strings(node: object, path: tuple[str, ...] = ()):
    """Yield (path, value) for every string outside the [palettes] tables."""
    if isinstance(node, dict):
        for key, value in node.items():
            if not path and key == "palettes":
                continue
            yield from iter_config_strings(value, path + (key,))
    elif isinstance(node, str):
        yield path, node


def validate_palette_usage(name: str, data: dict) -> list[str]:
    """Check that the theme configuration only names palette keys.

    Every colour referenced by a format or a style must be one of the palette
    keys declared in the theme, and no colour may be hardcoded outside the
    [palettes.*] blocks. That is what makes a palette switch change colours
    only: the configuration is shared by all palettes.
    """
    errors: list[str] = []
    palette_keys: set[str] = set()
    for palette in data.get("palettes", {}).values():
        if isinstance(palette, dict):
            palette_keys.update(palette)
    if not palette_keys:
        return [f"{name}: missing [palettes] table"]

    def check_style(where: str, value: str) -> None:
        for token in value.split():
            match = STYLE_COLOR.match(token)
            colour = match.group(1) if match else token
            if colour in STYLE_MODIFIERS or colour in palette_keys:
                continue
            if colour.startswith("#"):
                # Reported once by the HARDCODED_HEX scan below.
                continue
            else:
                errors.append(f"{name}: {where} uses unknown colour {colour!r}")

    for path, value in iter_config_strings(data):
        where = ".".join(path) or "config"
        field = path[-1] if path else ""
        if field in STYLE_FIELDS:
            check_style(where, value)
        if field in FORMAT_FIELDS:
            for block in STYLE_BLOCK.findall(value):
                # $style / $read_only_style resolve to a module style, which
                # is validated through the style field itself.
                if "$" in block:
                    continue
                check_style(where, block)
        match = HARDCODED_HEX.search(value)
        if match:
            errors.append(f"{name}: {where} hardcodes colour {match.group(0)}")
    return errors


def validate_palette_options(theme: str, data: dict) -> list[str]:
    """Check the palette blocks and the default (slant) separator glyphs."""
    errors: list[str] = []
    palettes = data.get("palettes")
    if not isinstance(palettes, dict):
        return [f"{theme}: missing [palettes] table"]
    if data.get("palette") not in POWERLINE_PALETTES:
        errors.append(
            f"{theme}: palette must be one of " + ", ".join(POWERLINE_PALETTES)
        )
    for name in POWERLINE_PALETTES:
        palette = palettes.get(name)
        if not isinstance(palette, dict):
            errors.append(f"{theme}: missing [palettes.{name}] block")
            continue
        missing = [key for key in PALETTE_KEYS if key not in palette]
        extra = [key for key in palette if key not in PALETTE_KEYS]
        if missing:
            errors.append(
                f"{theme}: palette {name} is missing keys: {', '.join(missing)}"
            )
        if extra:
            errors.append(
                f"{theme}: palette {name} has unexpected keys: {', '.join(extra)}"
            )
        for key in PALETTE_KEYS:
            value = palette.get(key)
            if not isinstance(value, str) or not HEX_COLOR.match(value):
                errors.append(f"{theme}: palette {name}.{key} must be a #rrggbb colour")

    fmt = data.get("format", "")
    for glyph in POWERLINE_DEFAULT_GLYPHS:
        if glyph not in fmt:
            errors.append(f"{theme}: default slant glyph U+{ord(glyph):04X} is missing")
    for glyph in POWERLINE_ALTERNATE_GLYPHS:
        if glyph in fmt:
            errors.append(
                f"{theme}: default format must not use alternate glyph "
                f"U+{ord(glyph):04X}"
            )
    return errors


def validate_os_symbols(name: str, data: dict) -> list[str]:
    """Check that $os carries a Nerd Font logo for every supported platform."""
    errors: list[str] = []
    os_module = data.get("os", {})
    if os_module.get("disabled", True):
        return errors
    symbols = os_module.get("symbols", {})
    for platform, codepoint in OS_PLATFORM_SYMBOLS.items():
        value = symbols.get(platform, "")
        glyph = value.strip()
        if not glyph:
            errors.append(f"{name}: os.symbols is missing the {platform} logo")
        elif ord(glyph[0]) != codepoint:
            errors.append(
                f"{name}: os.symbols.{platform} must be U+{codepoint:04X} "
                f"(got U+{ord(glyph[0]):04X})"
            )
    for platform, value in symbols.items():
        glyph = value.strip()
        if not glyph:
            errors.append(f"{name}: os.symbols.{platform} is empty")
            continue
        codepoint = ord(glyph[0])
        if not (0xE000 <= codepoint <= 0xF8FF or 0xF0000 <= codepoint <= 0xFFFFD):
            errors.append(
                f"{name}: os.symbols.{platform} is not a Nerd Font "
                f"private-use glyph (U+{codepoint:04X})"
            )
    return errors


def validate_theme(name: str, path: Path) -> list[str]:
    errors: list[str] = []
    try:
        data = tomllib.loads(path.read_text())
    except (OSError, tomllib.TOMLDecodeError) as error:
        return [f"{name}: cannot parse {path}: {error}"]

    left = data.get("format", "")
    right = data.get("right_format", "")
    tokens = Counter(re.findall(r"\$[A-Za-z_][A-Za-z0-9_]*", f"{left}\n{right}"))

    duplicates = sorted(token for token, count in tokens.items() if count > 1)
    if duplicates:
        errors.append(
            f"{name}: duplicate prompt module tokens: {', '.join(duplicates)}"
        )
    if "$shell" not in tokens:
        errors.append(f"{name}: format does not include $shell")
    if not right or "$status" not in tokens:
        errors.append(f"{name}: right_format must include $status")

    timeout = data.get("command_timeout", -1)
    if not isinstance(timeout, int) or timeout <= 0 or timeout > 1000:
        errors.append(f"{name}: command_timeout must be between 1 and 1000 ms")
    scan_timeout = data.get("scan_timeout", -1)
    if not isinstance(scan_timeout, int) or scan_timeout <= 0 or scan_timeout > 100:
        errors.append(f"{name}: scan_timeout must be between 1 and 100 ms")

    shell = data.get("shell", {})
    if shell.get("disabled") is not False:
        errors.append(f"{name}: [shell] must be enabled")
    for option, expected in SHELL_LABELS.items():
        value = shell.get(option, "")
        if expected not in value.lower():
            errors.append(f"{name}: {option} must contain the label {expected!r}")
        for char in value:
            codepoint = ord(char)
            if (
                0xE000 <= codepoint <= 0xF8FF or 0xF0000 <= codepoint <= 0xFFFFD
            ) and codepoint not in SAFE_SHELL_ICONS:
                errors.append(
                    f"{name}: {option} uses unsafe Nerd Font glyph U+{codepoint:04X}"
                )

    if data.get("username", {}).get("show_always") is not False:
        errors.append(f"{name}: username.show_always must be false")
    if data.get("hostname", {}).get("ssh_only") is not True:
        errors.append(f"{name}: hostname.ssh_only must be true")
    if data.get("git_status", {}).get("ignore_submodules") is not True:
        errors.append(f"{name}: git_status.ignore_submodules must be true")

    os_module = data.get("os", {})
    if os_module.get("disabled") is False and "$os" not in tokens:
        errors.append(f"{name}: [os] is enabled but $os is missing from the prompt")
    errors.extend(validate_os_symbols(name, data))
    git_metrics = data.get("git_metrics", {})
    if git_metrics.get("disabled") is False and "$git_metrics" not in tokens:
        errors.append(f"{name}: git_metrics is enabled but missing from the prompt")

    if name == "nerd":
        if "$package" in tokens:
            errors.append("nerd: $package is forbidden (v0.0.0 placeholder noise)")
        missing_tokens = sorted(NERD_REQUIRED_TOKENS - set(tokens))
        if missing_tokens:
            errors.append(
                "nerd: missing power-user modules: " + ", ".join(missing_tokens)
            )

    if name in ("powerline", "nerd"):
        errors.extend(validate_palette_options(name, data))

    errors.extend(validate_palette_usage(name, data))
    return errors


def main() -> int:
    themes_dir = (
        Path(sys.argv[1])
        if len(sys.argv) > 1
        else Path(__file__).resolve().parents[1] / "themes"
    )
    errors: list[str] = []
    for name in THEMES:
        errors.extend(validate_theme(name, themes_dir / f"starship-{name}.toml"))
    try:
        powerline = tomllib.loads((themes_dir / "starship-powerline.toml").read_text())
        nerd = tomllib.loads((themes_dir / "starship-nerd.toml").read_text())
        if powerline.get("palettes") != nerd.get("palettes"):
            errors.append("nerd: palettes must match the powerline palette blocks")
    except (OSError, tomllib.TOMLDecodeError):
        pass
    if errors:
        for error in errors:
            print(f"starship: {error}", file=sys.stderr)
        return 1
    print(f"starship: {len(THEMES)} themes validated ({', '.join(THEMES)})")
    print(
        f"starship: {len(POWERLINE_PALETTES)} powerline palettes validated "
        f"({', '.join(POWERLINE_PALETTES)})"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
