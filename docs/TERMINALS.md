<!--
@file        docs/TERMINALS.md
@description Ghostty and WezTerm configuration ownership and validation.
@author      ca971
@license     MIT
@since       2026-12-22
@see         README.md, docs/SSOT.md, home/dot_config/ghostty/, home/dot_config/wezterm/
-->

# Ghostty and WezTerm

The dotfiles repository is the canonical source of the Ghostty and WezTerm
configurations. The former `ca971/ghostty-config` and
`ca971/wezterm-enterprise` repositories must not be installed alongside it.
Chezmoi deploys the runtime trees to `~/.config/ghostty` and
`~/.config/wezterm`.

The application installers remain in the existing package manifests: Ghostty is
a macOS Homebrew cask, while WezTerm is a macOS Homebrew cask and a Linux
Flatpak app. Both are limited to the `workstation` host profile. They have no
server/minimal configuration variants; if they are ever installed on another
host class, add a profile-specific behaviour only when that need is real.

## Ghostty

`home/dot_config/ghostty/config` is the entrypoint. It includes the numbered
modules in `conf.d/` in deterministic order, then the optional machine-local
SSOT file `?~/dev/src/github.com/ca971/dotfiles/local/ghostty/99-local.conf` (gitignored). Nothing is
tracked in `conf.d/99-local.conf` anymore.

The active palette is selected once in `theme/active.lua` and generated into
`conf.d/20-colors.conf` by `scripts/sync-theme.lua`. Do not add a `theme =`
line or palette overrides to the local file: Ghostty lets explicit colors
override theme colors, which previously caused a stale Catppuccin palette to
mask TokyoNight. Font faces live in `conf.d/10-font.conf`, generated from
`definitions/terminal-fonts.toml` and must name faces shown by
`ghostty +list-fonts`: JetBrainsMono Nerd Font Mono (regular by default) with
CaskaydiaCove Nerd Font and Iosevka Nerd Font as fallback families.

The theme engine lives in `theme/`:

- `theme/active.lua` selects the palette shared with the optional Neovim bridge;
- `theme/palettes/` contains the palette definitions;
- `scripts/sync-theme.lua` regenerates `conf.d/20-colors.conf`.

After changing the active palette, regenerate the terminal colors from the
dotfiles checkout:

```sh
cd ~/dev/src/github.com/ca971/dotfiles/home/dot_config/ghostty
nvim -l scripts/sync-theme.lua
```

`nvim/lua/theme-bridge/init.lua` remains available as an optional bridge, but
the default Nvim Enterprise configuration does not load it automatically.

The complete 1.4.0 audit, scorecard and residual trade-offs are in
[`GHOSTTY-AUDIT.md`](GHOSTTY-AUDIT.md).

## WezTerm

`wezterm.lua` is the entrypoint and `core/` builds the configuration. The
`bar/`, `events/`, `highlights/`, `lib/`, and `themes/` trees provide the
status bar, event hooks, highlight rules, library layer and built-in themes.

The machine-local overrides live only in the dotfiles SSOT directory
`$DOTFILES_DIR/local/wezterm/` (fallback `~/dev/src/github.com/ca971/dotfiles/local/wezterm/`):
`settings.lua`, `colors.lua`, `keybindings.lua` and `themes.lua`. The tracked
`home/dot_config/wezterm/local/` tree was removed; `~/.config/wezterm/local/`
is no longer read. `lib/path.lua` resolves the SSOT directory, and
`themes/init.lua` loads custom themes from `local/wezterm/themes.lua`.

- Secrets come from the `dot-secrets` session cache or `WEZTERM_*` environment
  variables or `dot-secrets`. It is gitignored with `local/` and must stay
  mode 600.
- `.tmuxp.yaml` is a saved tmux session layout, not application config.
- upstream docs, assets, workflows and install instructions are replaced by
  this document.

The complete WezTerm audit, effective-value evidence and scorecard are in
[`WEZTERM-AUDIT.md`](WEZTERM-AUDIT.md). Local colour overrides reach the
terminal scheme through the `Colors` getters. Fonts come from the generated
`core/font_spec.lua` shared with Ghostty: JetBrainsMono Nerd Font Mono regular
by default, CaskaydiaCove and Iosevka Nerd Font fallbacks, with explicit
Regular/Bold/Italic/Bold Italic rules and Light/Light Italic for `Half`
(dim) text. The local SSOT contract is in
[`LOCAL-OVERRIDES.md`](LOCAL-OVERRIDES.md).

## Validation

`just terminal-check` is part of `just check`. It runs StyLua on the WezTerm
trees, luacheck when installed, and the native validators when available:

```sh
cd ~/dev/src/github.com/ca971/dotfiles/home/dot_config/ghostty
ghostty +validate-config --config-file=config

cd ~/dev/src/github.com/ca971/dotfiles/home/dot_config/wezterm
wezterm --config-file wezterm.lua show-keys >/dev/null
```

The Bats deployment test verifies that chezmoi deploys the two trees and that
every `config-file = conf.d/...` reference in Ghostty resolves to a file.
