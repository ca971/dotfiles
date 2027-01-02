#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/docs.bats
# @description Bats checks for documentation consistency: internal links,
#              test counts, README docs coverage and the weighted scorecard.
# @author      ca971
# @license     MIT
# @since       2026-12-31
# @see         scripts/validate-docs.py, docs/SCORECARD.md
# ═══════════════════════════════════════════════════════════════════════════

setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
}

@test "documentation links, counts and scorecard are consistent" {
  run python3 "$repo/scripts/validate-docs.py"
  [ "$status" -eq 0 ]
  [[ "$output" == *"docs: OK"* ]]
  [[ "$output" == *"scorecard"* ]]
}

@test "just exposes docs-check and the non-interactive encrypted skip" {
  grep -Fq 'docs-check' "$repo/justfile"
  grep -Fq 'DOTFILES_SKIP_ENCRYPTED' "$repo/justfile"
  grep -Fq 'DOTFILES_SKIP_ENCRYPTED' "$repo/README.md"
  grep -Fq 'DOTFILES_SKIP_ENCRYPTED' "$repo/AGENTS.md"
}

@test "docs validator rejects broken links, stale counts, missing coverage and a low scorecard" {
  run python3 - "$repo" <<'PY'
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

repo = Path(sys.argv[1])


def make_repo(root: Path, *, count: int = 1, score: float = 9.8, orphan: bool = False, broken: bool = False, files: int = 1) -> None:
    (root / "scripts").mkdir(parents=True)
    shutil.copy(repo / "scripts/validate-docs.py", root / "scripts/validate-docs.py")
    readme = (
        "# Test\n\n"
        f"{count} Bats tests\n"
        f"| Bats tests | {count} |\n"
        "[scorecard](docs/SCORECARD.md) [guide](docs/GUIDE.md) [workflow](docs/WORKFLOW.md)\n"
    )
    if broken:
        readme += "[broken](docs/NOPE.md)\n"
    (root / "README.md").write_text(readme)
    (root / "AGENTS.md").write_text(
        f"{count} Bats tests\ncurrently has **{count} tests**\n"
    )
    (root / "docs").mkdir()
    (root / "docs/WORKFLOW.md").write_text(f"full Bats suite ({count} tests)\n")
    (root / "docs/SCORECARD.md").write_text(
        "# Score\n\n"
        "| # | Criterion | Weight | Score | Weighted |\n"
        "| --- | --- | ---: | ---: | ---: |\n"
        f"| 1 | Test | 100 | {score} | {score} |\n"
        f"| | **Weighted total** | **100** | | **{score} / 10** |\n\n"
        f"{count} Bats tests in {files} files, 1 Neovim core tests\n"
    )
    (root / "docs/GUIDE.md").write_text("# Guide\n")
    (root / "tests").mkdir()
    (root / "tests/x.bats").write_text('@test "x" {\n  true\n}\n')
    nvim = root / "home/dot_config/nvim/tests"
    nvim.mkdir(parents=True)
    (nvim / "run.lua").write_text("test('x', function() end)\n")
    if orphan:
        (root / "docs/ORPHAN.md").write_text("# Orphan\n")


def check(**kwargs):
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        make_repo(root, **kwargs)
        return subprocess.run(
            [sys.executable, str(root / "scripts/validate-docs.py")],
            capture_output=True,
            text=True,
            check=False,
        )


assert check().returncode == 0
result = check(broken=True)
assert result.returncode != 0 and "broken link" in result.stderr
result = check(count=2)
assert result.returncode != 0 and "says 2" in result.stderr
result = check(orphan=True)
assert result.returncode != 0 and "not linked" in result.stderr
result = check(score=9.7)
assert result.returncode != 0 and "below 9.8" in result.stderr
result = check(files=2)
assert result.returncode != 0 and "test file count says 2" in result.stderr
PY
  [ "$status" -eq 0 ]
}
