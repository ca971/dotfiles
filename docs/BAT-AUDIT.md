<!--
@file        docs/BAT-AUDIT.md
@description bat 0.27 configuration audit, scorecard and theme inventory.
@author      ca971
@license     MIT
@since       2026-12-29
@see         home/dot_config/bat/, home/run_onchange_after_bat-cache.sh.tmpl, tests/bat-btop.bats
-->

# bat configuration audit

Audited on 2026-12-29 against **bat 0.27.0** (mise, global toolchain) on macOS.

Evidence:

- the managed config (`~/.config/bat/config`, from `home/dot_config/bat/config`)
  is parsed by bat with no warning; `bat --list-themes` lists the ten vendored
  themes plus bat's built-in set;
- `bat cache --build` rebuilds the theme cache in an isolated XDG tree and the
  Catppuccin Mocha colours (`#cba6f7`, `#89b4fa`, ...) appear in the rendered
  ANSI output; `bat --theme="TokyoNight Storm"` selects the Tokyo Night
  variant;
- the Catppuccin upstream URLs the operator used historically
  (`https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20*.tmTheme`)
  still resolve (302 to raw.githubusercontent.com; the repository is active,
  last push 2026-12-25). The four files are now vendored in
  `home/dot_config/bat/themes/` instead of being downloaded by hand;
- `tests/bat-btop.bats` passes and the run_onchange script rebuilds the cache
  when a theme hash changes.

## Scorecard

| Area | Weight | Score | Evidence |
| --- | ---: | ---: | --- |
| Correctness and validation | 20 | 9.6 | Config parsed without warnings; the ten tmTheme files are valid plists; a Bats test rebuilds the cache and renders Catppuccin Mocha and TokyoNight Storm. |
| Theme coverage and consistency | 20 | 9.6 | 10 vendored themes (Catppuccin 4, TokyoNight 3, Kanagawa 3) plus the built-ins (Nord, Dracula, gruvbox, Monokai, Solarized); default Catppuccin Mocha matches the toolchain. |
| Display and UX | 15 | 9.5 | `--style="numbers,changes,header,header-filesize,grid"`, `--italic-text=always`, `--tabs=2`, `--pager="less -FRX"`, `--diff-context=4`. |
| Syntax mapping | 15 | 9.6 | 25 `--map-syntax` rules (INI units, Zsh rc files, Dockerfiles, ignore files, justfiles, tmTheme XML, ...). |
| Integration | 10 | 9.5 | `BAT_CONFIG_PATH` in every shell; `MANPAGER` uses bat; `run_onchange_after_bat-cache.sh.tmpl` rebuilds the cache; `BAT_STYLE` removed so the config file is authoritative. |
| Performance | 10 | 9.5 | Cache built once per theme change; no per-invocation work; single Rust binary. |
| Tests and documentation | 10 | 9.5 | `tests/bat-btop.bats` + this audit + commented config. |
| **Weighted total** | **100** | **9.6** | |

## Verification

```sh
mise exec -- bats tests/bat-btop.bats
XDG_CONFIG_HOME=/tmp/xdg XDG_CACHE_HOME=/tmp/cache bat cache --build
bat --list-themes | grep -E 'Catppuccin|TokyoNight|Kanagawa'
bat --theme="TokyoNight Storm" home/dot_config/bat/config
```

## Findings and changes in this pass

- Vendored the Catppuccin (Latte/Frappé/Macchiato/Mocha), Tokyo Night
  (Day/Night/Storm) and Kanagawa (Wave/Dragon/Lotus) tmTheme files. The Tokyo
  Night files received the XML prolog and a variant name so `plistlib` and bat
  accept them; bat 0.27 derives the theme name from the file stem, so the
  TokyoNight and Kanagawa files are named with their display names.
- Rewrote `home/dot_config/bat/config`: explicit Catppuccin Mocha default,
  dark/light pair ready for `--theme=auto`, richer style, header size, tabs,
  `less -FRX` pager, diff context and 25 syntax mappings.
- Removed `BAT_STYLE` from `definitions/env.toml` (the config file now owns
  the style); `BAT_THEME` stays as the per-shell override.
- Added `home/run_onchange_after_bat-cache.sh.tmpl` so chezmoi rebuilds the
  theme cache when a tmTheme hash changes.

## Residual trade-offs

- `--theme="Catppuccin Mocha"` is explicit: `--theme=auto` falls back to the
  built-in Monokai Extended when the terminal does not answer the background
  colour query (pipes, some tmux/ssh setups). The dark/light pair
  (`Catppuccin Mocha` / `Catppuccin Latte`) is already in the config; switch
  `--theme` to `auto` and unset `BAT_THEME` to opt in.
- The tmTheme files are vendored snapshots (no automatic upstream update);
  re-download them from the upstream URLs to refresh.
- `less -FRX` assumes `less` (present on macOS and the CI images); bat's
  built-in `minus` pager remains available with `--pager=builtin`.
