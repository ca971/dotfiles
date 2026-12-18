<!--
@file        compat/README.md
@description Provenance and maintenance rules for the frozen v1 compatibility
              assets.
@author      ca971
@license     MIT
@since       2026-12-18
@see         README.md, docs/SSOT.md
-->

# Frozen v1 compatibility assets

This directory contains the v1-compatible data that the secondary shell tree
and the zsh theme still consume:

- `aliases.bash` is sourced by `shells/bash/.bashrc`;
- `aliases.fish` is sourced by `shells/fish/config.fish`;
- `colors.zsh`, `highlights.zsh` and `icons.zsh` are sourced by
  `home/dot_config/zsh/dot_zshrc`.

These files are **not** produced by [`scripts/generate.py`](../scripts/generate.py).
The current generated zsh fragments live under
`home/dot_config/zsh/generated/` and are checked against `definitions/`.
The Nushell compatibility tree does not load an alias snapshot.

They are frozen v1 compatibility snapshots, not a second SSOT. They may lag
behind `definitions/aliases.toml`, and they are retained only for shells that
still depend on the v1 data format. Changes here are manual; update the
consumer and the tests when a snapshot is refreshed, or retire the consumer and
the corresponding file together.
