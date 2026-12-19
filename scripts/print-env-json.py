#!/usr/bin/env python3
"""Print exported variables from generated shell env files as JSON.

Used by the Nushell adapter after a Bash process has sourced the generated
environment and the local override file. Only names explicitly exported by
those files are emitted, so Nushell-owned variables such as FILE_PWD are never
overwritten.
"""

from __future__ import annotations

import json
import os
import re
import sys
from pathlib import Path

EXPORT_RE = re.compile(r"^export[ \t]+([A-Za-z_][A-Za-z0-9_]*)=", re.MULTILINE)


def main() -> int:
    names: set[str] = set()
    for path in sys.argv[1:]:
        try:
            text = Path(path).read_text(encoding="utf-8")
        except OSError:
            continue
        names.update(EXPORT_RE.findall(text))
    print(
        json.dumps(
            {name: os.environ[name] for name in sorted(names) if name in os.environ}
        )
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
