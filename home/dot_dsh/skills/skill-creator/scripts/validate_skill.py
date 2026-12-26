#!/usr/bin/env python3
"""Validate DSH Agent Skills (SKILL.md frontmatter + layout).

Usage:
    validate_skill.py <skill-dir> [<skill-dir> ...]
    validate_skill.py <skills-root>        # every child containing SKILL.md

Checks the agentskills.io / DSH constraints: name == directory and kebab-case,
description length, compatibility length, unknown frontmatter keys, relative
references that do not exist, body length. Exit 0 when everything is valid.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

NAME_RE = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
KNOWN_KEYS = {
    "name",
    "description",
    "license",
    "compatibility",
    "metadata",
    "allowed-tools",
    "whenToUse",
    "when-to-use",
    "disable-model-invocation",
    "user-invocable",
}
REF_RE = re.compile(r"(?<![\w./-])((?:references|scripts|assets)/[\w./-]+)")


def parse_frontmatter(text: str):
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return None, text
    end = None
    for i in range(1, len(lines)):
        if lines[i].strip() == "---":
            end = i
            break
    if end is None:
        return None, text
    fields = {}
    for raw in lines[1:end]:
        if not raw.strip() or raw.lstrip().startswith("#"):
            continue
        if raw[0] in " \t":  # nested map (metadata:) — not needed here
            continue
        if ":" not in raw:
            continue
        key, value = raw.split(":", 1)
        value = value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in "'\"":
            value = value[1:-1]
        fields[key.strip()] = value
    return fields, "\n".join(lines[end + 1 :])


def validate_skill(skill_dir: Path) -> tuple[list[str], list[str]]:
    errors: list[str] = []
    warnings: list[str] = []
    md = skill_dir / "SKILL.md"
    if not md.is_file():
        return [f"{skill_dir}: SKILL.md not found"], []
    text = md.read_text(encoding="utf-8")
    fields, body = parse_frontmatter(text)
    if fields is None:
        return [f"{md}: missing or unterminated YAML frontmatter"], []

    name = fields.get("name", "")
    if not name:
        errors.append(f"{md}: frontmatter 'name' is required")
    else:
        if not NAME_RE.fullmatch(name):
            errors.append(
                f"{md}: name {name!r} is not kebab-case (a-z0-9, single hyphens)"
            )
        if len(name) > 64:
            errors.append(f"{md}: name is {len(name)} chars (max 64)")
        if name != skill_dir.name:
            errors.append(f"{md}: name {name!r} != directory {skill_dir.name!r}")

    desc = fields.get("description", "")
    if not desc:
        errors.append(f"{md}: frontmatter 'description' is required")
    elif len(desc) > 1024:
        errors.append(f"{md}: description is {len(desc)} chars (max 1024)")
    elif len(desc) < 40:
        warnings.append(
            f"{md}: description is very short ({len(desc)} chars) — say what and when"
        )

    compat = fields.get("compatibility", "")
    if compat and len(compat) > 500:
        errors.append(f"{md}: compatibility is {len(compat)} chars (max 500)")

    unknown = sorted(set(fields) - KNOWN_KEYS)
    if unknown:
        warnings.append(f"{md}: unknown frontmatter keys: {', '.join(unknown)}")

    body_lines = len(body.splitlines())
    if body_lines > 500:
        warnings.append(
            f"{md}: body is {body_lines} lines (recommended < 500) — move detail to references/"
        )

    for ref in sorted(set(REF_RE.findall(body))):
        ref = ref.rstrip(".,;:)")
        if not (skill_dir / ref).exists():
            errors.append(f"{md}: referenced path does not exist: {ref}")

    return errors, warnings


def iter_skills(root: Path):
    if (root / "SKILL.md").is_file():
        return [root]
    children = sorted(
        p for p in root.iterdir() if p.is_dir() and (p / "SKILL.md").is_file()
    )
    return children


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print(__doc__)
        return 2
    total = 0
    failed = 0
    for arg in argv[1:]:
        root = Path(arg).resolve()
        if not root.is_dir():
            print(f"error: not a directory: {root}")
            failed += 1
            continue
        for skill in iter_skills(root):
            total += 1
            errors, warnings = validate_skill(skill)
            for w in warnings:
                print(f"warn: {w}")
            if errors:
                failed += 1
                for e in errors:
                    print(f"error: {e}")
            else:
                print(f"ok: {skill}")
    print(f"{total - failed}/{total} skill(s) valid")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
