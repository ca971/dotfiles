<!--
@file        docs/TMUX-AUDIT.md
@description Tmux 3.8 configuration audit, scorecard and remediation record.
@author      ca971
@license     MIT
@since       2026-12-28
@see         home/dot_config/tmux/, docs/TERMINALS.md
-->

# Tmux configuration audit

Audited on 2026-12-28 against **tmux 3.8** (pinned in `.mise.toml`) on macOS.

Evidence:

- a private server (`tmux -L <socket> -f tmux.conf new-session -d`) loads the
  complete configuration without an error; `show-options -g/-s/-gw` and
  `list-keys` give the effective state;
- `tests/tmux.bats` (6 tests) passes, including the new full-config load test;
- `shellcheck -S warning` is clean on the 16 `scripts/executable_*` scripts;
- the docs (`README.md`, `CHEATSHEET.md`) were reviewed.

## Scorecard

| Area | Weight | Score | Evidence |
| --- | ---: | ---: | --- |
| Correctness and validation | 20 | 9.5 | Full config loads in a private server with no error (new Bats test); shellcheck clean on 16 scripts; 6 tmux tests. |
| Terminal integration | 15 | 9.7 | `tmux-256color`, `extended-keys on` + `csi-u`, truecolor overrides (ghostty/wezterm/alacritty/kitty/xterm), OSC 52 clipboard, focus-events, passthrough. |
| Keyboard and UX | 15 | 9.5 | `C-Space` prefix, vi copy-mode, `C-hjkl` with TUI passthrough, repeatable resize, `M-1..9` layouts (+AZERTY variants), popups. |
| Theme consistency | 10 | 9.5 | Tokyo Night statusline mirrors Neovim's lualine (single palette in `20-theme.conf`). |
| Sessions and persistence | 10 | 9.5 | resurrect + continuum, one-shot startup-restore hook, XDG state, private permissions. |
| Security and privacy | 10 | 9.0 | private state, clipboard/permission hooks; `allow-passthrough on` is a documented trade-off. |
| Performance | 10 | 9.0 | `escape-time 10`, `status-interval 2` with cached widgets; 100k history per pane is memory. |
| Tests and documentation | 10 | 9.5 | 6 tmux tests, README + CHEATSHEET (34 KB), modular `conf.d/`. |
| **Weighted total** | **100** | **9.4** | |

## Verification

```sh
mise exec -- bats tests/tmux.bats
tmux -L dotfiles-audit -f ~/.config/tmux/tmux.conf new-session -d -s audit
tmux -L dotfiles-audit show-options -sv escape-time
```

## Findings and changes in this pass

- Added the "tmux full configuration loads in a private server" Bats test:
  loads `tmux.conf` on a dedicated socket and asserts the prefix (`C-Space`),
  `escape-time 10` and `set-clipboard on` from the effective options.
- No critical finding: the configuration loads cleanly, the tests pass and
  shellcheck is clean.
- Harmonized the centered command and search popups with the Neovim popup
  icons: ` tmux command`, ` search`, `󰈞 files` and `󰞷 scratchpad` titles,
  plus the matching command/search prompts.

## Residual trade-offs

- `tmux-256color` terminfo is required (present in macOS ncurses and on the
  Linux distributions used by CI).
- `allow-passthrough on` lets programs write to the outer terminal (needed for
  inline images); it is a deliberate trade-off.
- `history-limit 100000` is per pane: long-lived sessions with many panes use
  memory.
- The statusline runs scripts every 2 s (`status-interval 2`); the widgets
  use a cache (`status-cache.sh`).
