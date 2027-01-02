#!/usr/bin/env python3
"""Validate documentation links, test counts and the weighted scorecard."""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
FENCED_CODE = re.compile(r"^```.*?^```", re.MULTILINE | re.DOTALL)
INLINE_LINK = re.compile(r"!?\[[^\]]*\]\(([^)]+)\)")


def bats_test_count() -> int:
    return sum(
        len(re.findall(r"^@test\b", path.read_text(), re.MULTILINE))
        for path in sorted((ROOT / "tests").glob("*.bats"))
    )


def bats_file_count() -> int:
    return len(list((ROOT / "tests").glob("*.bats")))


def nvim_test_count() -> int:
    run_lua = ROOT / "home" / "dot_config" / "nvim" / "tests" / "run.lua"
    return len(re.findall(r"^\s*test\(", run_lua.read_text(), re.MULTILINE))


def check_counts(errors: list[str], bats: int, nvim: int) -> None:
    expectations = {
        "README.md": [r"(\d+)\s+Bats tests", r"\|\s*Bats tests\s*\|\s*(\d+)\s*\|"],
        "AGENTS.md": [r"(\d+)\s+Bats tests", r"currently has \*\*(\d+) tests\*\*"],
        "docs/WORKFLOW.md": [r"full Bats suite \((\d+) tests\)"],
        "docs/SCORECARD.md": [r"(\d+)\s+Bats tests", r"(\d+) Neovim core tests"],
    }
    for relative, patterns in expectations.items():
        text = (ROOT / relative).read_text()
        for pattern in patterns:
            for match in re.finditer(pattern, text):
                found = int(match.group(1))
                expected = nvim if "Neovim" in pattern else bats
                if found != expected:
                    errors.append(
                        f"{relative}: {match.group(0)!r} says {found}, actual is {expected}"
                    )
    scorecard = (ROOT / "docs/SCORECARD.md").read_text()
    match = re.search(r"(\d+)\s+Bats tests in (\d+) files", scorecard)
    if match:
        found_files = int(match.group(2))
        expected_files = bats_file_count()
        if found_files != expected_files:
            errors.append(
                f"docs/SCORECARD.md: test file count says {found_files}, "
                f"actual is {expected_files}"
            )


def check_links(errors: list[str]) -> int:
    checked = 0
    files = [ROOT / "README.md", *sorted(DOCS.glob("*.md"))]
    for path in files:
        text = FENCED_CODE.sub("", path.read_text())
        text = re.sub(r"`[^`]*`", "", text)
        base = path.resolve().parent
        for match in INLINE_LINK.finditer(text):
            target = match.group(1).strip().strip("<>").split()[0]
            if (
                not target
                or target.startswith(
                    ("http://", "https://", "mailto:", "#", "~", "bg:", "fg:")
                )
                or "{{" in target
            ):
                continue
            relative = target.split("#", 1)[0]
            if not relative:
                continue
            resolved = (base / relative).resolve()
            checked += 1
            if not resolved.exists():
                errors.append(f"{path.relative_to(ROOT)}: broken link {target!r}")
    return checked


def check_readme_docs_table(errors: list[str]) -> None:
    readme = (ROOT / "README.md").read_text()
    linked = set(re.findall(r"\(docs/([^)#]+\.md)\)", readme))
    for path in sorted(DOCS.glob("*.md")):
        if path.is_symlink():
            continue
        if path.name not in linked:
            errors.append(
                f"README.md: docs/{path.name} is not linked from the docs table"
            )


def check_scorecard(errors: list[str]) -> float:
    text = (DOCS / "SCORECARD.md").read_text()
    rows = re.findall(
        r"^\|\s*\d+\s*\|\s*([^|]+?)\s*\|\s*(\d+)\s*\|\s*(\d+(?:\.\d+)?)\s*\|\s*(\d+(?:\.\d+)?)\s*\|",
        text,
        re.MULTILINE,
    )
    if not rows:
        errors.append("docs/SCORECARD.md: no scorecard rows found")
        return 0.0
    total_weight = sum(int(weight) for _, weight, _, _ in rows)
    if total_weight != 100:
        errors.append(f"docs/SCORECARD.md: weights sum to {total_weight}, expected 100")
    weighted_sum = 0.0
    for name, weight, score, weighted in rows:
        expected_weighted = int(weight) * float(score) / 100
        if abs(expected_weighted - float(weighted)) > 0.001:
            errors.append(
                f"docs/SCORECARD.md: {name.strip()} weighted {weighted} != {expected_weighted:.3f}"
            )
        weighted_sum += expected_weighted
    match = re.search(
        r"\*\*Weighted total\*\*.*?\*\*(\d+(?:\.\d+)?)\s*/\s*10\*\*", text
    )
    if not match:
        errors.append("docs/SCORECARD.md: missing Weighted total row")
    else:
        displayed = float(match.group(1))
        if abs(displayed - weighted_sum) > 0.051:
            errors.append(
                f"docs/SCORECARD.md: displayed {displayed} != computed {weighted_sum:.3f}"
            )
        if weighted_sum < 9.8:
            errors.append(
                f"docs/SCORECARD.md: weighted total {weighted_sum:.3f} is below 9.8"
            )
    return weighted_sum


def main() -> int:
    errors: list[str] = []
    bats = bats_test_count()
    nvim = nvim_test_count()
    check_counts(errors, bats, nvim)
    links = check_links(errors)
    check_readme_docs_table(errors)
    score = check_scorecard(errors)
    if errors:
        for error in errors:
            print(f"docs: {error}", file=sys.stderr)
        return 1
    print(
        f"docs: OK ({bats} Bats tests, {nvim} Neovim tests, {links} links, "
        f"scorecard {score:.2f}/10)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
