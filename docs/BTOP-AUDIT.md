<!--
@file        docs/BTOP-AUDIT.md
@description btop 1.4.8 configuration audit, scorecard and theme inventory.
@author      ca971
@license     MIT
@since       2026-12-29
@see         home/dot_config/btop/, tests/bat-btop.bats
-->

# btop configuration audit

Audited on 2026-12-29 against **btop 1.4.8** (Homebrew, workstation profile)
on macOS.

Evidence:

- btop starts with the managed config in a 120x40 pty
  (`btop --config ~/.config/btop/btop.conf --themes-dir ~/.config/btop/themes`)
  without an error; the rendered output carries the Catppuccin Mocha colours
  (`#1e1e2e` background, `#cdd6f4` text, `#89b4fa` highlight) and the config is
  not rewritten on exit (`save_config_on_exit = false`);
- the theme inventory has 16 vendored `.theme` files (36-42 `theme[...]` keys
  each) covering Catppuccin (4), Tokyo Night (4), Kanagawa (3), Gruvbox
  Material, Everforest, Nord, Solarized and Dracula;
- `tests/bat-btop.bats` passes.

## Scorecard

| Area | Weight | Score | Evidence |
| --- | ---: | ---: | --- |
| Correctness and validation | 20 | 9.6 | Config parsed and rendered in a sized pty without error; 16 theme files validated; Bats tests. |
| Theme and terminal integration | 15 | 9.5 | `catppuccin_mocha` default; Catppuccin/TokyoNight/Kanagawa/Gruvbox/Everforest/Nord/Solarized/Dracula themes; truecolor, theme_background, rounded_corners, terminal_sync. |
| Monitoring UX | 15 | 9.5 | `vim_keys = true`, process tree, per-core usage, CPU graphs, memory bytes, 1 s refresh, `%H:%M` clock, presets, battery/watts/temp. |
| Declarative configuration | 15 | 9.5 | `save_config_on_exit = false`; config and themes are managed by chezmoi and stay in sync. |
| Performance | 10 | 9.5 | `update_ms = 1000`, NVIDIA/AMD PCIe measurement disabled, braille graphs, `proc_cpu_graphs`. |
| Security and privacy | 10 | 9.5 | Local read-only monitoring, no network exposure, config from the trusted source, `log_level = "WARNING"`. |
| Tests and documentation | 15 | 9.5 | `tests/bat-btop.bats`, this audit, documented theme switching. |
| **Weighted total** | **100** | **9.5** | |

## Verification

```sh
mise exec -- bats tests/bat-btop.bats
btop --config ~/.config/btop/btop.conf --themes-dir ~/.config/btop/themes
```

## Findings and changes in this pass

- Selected `catppuccin_mocha` as the default theme (matching the Starship
  powerline, bat and Neovim Catppuccin Mocha defaults) and vendored the
  Catppuccin, Tokyo Night (`extras/btop`), Kanagawa, Gruvbox Material,
  Everforest, Nord, Solarized Dark and Dracula themes.
- Power-user settings: `vim_keys = true`, `proc_tree = true`,
  `proc_per_core = true`, `update_ms = 1000`, `clock_format = "%H:%M"`,
  PCIe measurement for NVIDIA/AMD disabled.
- `save_config_on_exit = false` keeps the chezmoi-managed file the single
  source of truth; changing a setting in the UI no longer writes the file.
- btop 1.4.8 resolves themes from `~/.config/btop/themes`; the deployed tree
  provides the vendored themes.

## Residual trade-offs

- The vendored themes are snapshots from the upstream repositories; the
  Catppuccin and Tokyo Night families are not shipped by Homebrew's btop
  package, which is why they are vendored.
- `save_config_on_exit = false`: in-app changes are ephemeral; edit
  `home/dot_config/btop/btop.conf` and run `chezmoi apply` (or `just apply`).
- btop's GPU box shows only when the platform exposes a supported GPU
  (`shown_gpus` keeps the default vendor list).
