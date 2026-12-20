<!--
@file        compat/README.md
@description Provenance and maintenance rules for the frozen v1 theme assets.
@author      ca971
@license     MIT
@since       2026-12-18
@see         README.md, docs/SSOT.md
-->

# Frozen v1 theme assets

This directory now contains only the frozen v1 theme data consumed by
`home/dot_config/zsh/dot_zshrc`:

- `colors.zsh`
- `highlights.zsh`
- `icons.zsh`

These files are **not** produced by [`scripts/generate.py`](../scripts/generate.py)
and remain manual compatibility snapshots. They are not a second SSOT.

The former `aliases.bash` and `aliases.fish` snapshots were retired in the
Lot 2 shell refactor. Bash and Fish aliases are now generated from
`definitions/aliases.toml` into `shells/bash/generated/aliases.bash` and
`shells/fish/generated/aliases.fish` (respecting tool and platform
conditions). Nushell does not load a frozen alias snapshot.
