<!--
@file        docs/HYGIENE.md
@description Inventory and cleanup procedure for legacy dotfiles clones and
              stale state left by the v1/v2 to v3 migration (audit M5).
@author      ca971
@license     MIT
@since       2026-12-23
@see         scripts/stale-state-report.sh, scripts/stale-clean.sh, docs/AUDIT.md
-->

# Legacy state hygiene (M5)

After the v1/v2 to v3 migration a few old clones and backup directories remain
in `$HOME`. They are superseded by `~/dev/src/github.com/ca971/dotfiles` (the chezmoi source). This page
records the inventory measured on 2026-12-23 and the cleanup procedure.

## Inventory (2026-12-23)

| Path | Size | Date | Notes |
| --- | ---: | --- | --- |
| `~/.dotfiles.bak` | 44 MB | 2026-05-16 | old clone, not a git repo |
| `~/.dotfiles.old` | 4 KB | 2026-04-30 | old clone, not a git repo |
| `~/dotfiles.bak` | 29 MB | 2026-04-18 | git clone: HEAD `b294c72` is **not** in the current repository history |
| `~/dotfiles.dev` | 1.1 MB | 2026-03-15 | old clone, not a git repo |
| `~/dotfiles.old` | 16 MB | 2026-03-20 | old clone, not a git repo |
| `~/.dotfiles-v2-archive` | 68 MB | 2026-05-28 | **keep**: referenced by `docs/AI-BACKUP.md` |

`~/.config/MBP`, `~/.config/dev-nvim`, `~/.config/nvim.bak`,
`~/.config/wezterm.bak` and `~/.config/ghostty.bak` (listed in the original
audit) are already gone on this host.

The only unique content is the git history of `~/dotfiles.bak` (32 commits,
HEAD `b294c72`). It is an old snapshot of the same dotfiles; if you want to
keep that history, save a bundle first:

```sh
git -C ~/dotfiles.bak bundle create ~/dotfiles.bak.bundle --all
```

## Status

The operator ran `just stale-clean --yes` on 2026-12-24: the five legacy
clones listed above were removed. `~/.dotfiles-v2-archive` was kept (the AI
backup still reads it). Re-run `just stale-report` to confirm nothing is left.

## Commands

```sh
just stale-report          # read-only inventory with sizes
just stale-clean           # dry-run: list what would be removed
just stale-clean --yes     # actually remove the legacy paths
```

`stale-clean` only touches the explicit list of legacy paths above. It never
removes `~/.dotfiles-v2-archive` or `~/dev/src/github.com/ca971/dotfiles`.

## Notes

- Re-run `just stale-report` before cleaning: paths that are already gone are
  skipped.
- The cleanup is a one-time migration task; nothing in the dotfiles relies on
  these directories.
