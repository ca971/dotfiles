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
modules in `conf.d/` in deterministic order. The current machine overrides,
including the font and `TokyoNight Night` selection, live in
`conf.d/99-local.conf` and are now tracked in the dotfiles repository.

The theme engine lives in `theme/`:

- `theme/active.lua` selects the palette shared with the optional Neovim bridge;
- `theme/palettes/` contains the palette definitions;
- `scripts/sync-theme.lua` regenerates `conf.d/20-colors.conf`.

After changing the active palette, regenerate the terminal colors from the
dotfiles checkout:

```sh
cd ~/dotfiles/home/dot_config/ghostty
nvim -l scripts/sync-theme.lua
```

`nvim/lua/theme-bridge/init.lua` remains available as an optional bridge, but
the default Nvim Enterprise configuration does not load it automatically.

## WezTerm

`wezterm.lua` is the entrypoint and `core/` builds the configuration. The
`bar/`, `events/`, `highlights/`, `lib/`, and `themes/` trees provide the
status bar, event hooks, highlight rules, library layer and built-in themes.

The active non-secret overrides are tracked in `local/settings.lua`,
`local/colors.lua`, `local/keybindings.lua` and `local/themes.lua`. The
following files are intentionally not migrated:

- `local/secrets.lua` stayed empty; use `WEZTERM_*` environment variables for
  credentials, or a dedicated encrypted secret source. It is explicitly
  ignored by the dotfiles `.gitignore` so a future local secret file cannot be
  committed accidentally.
- `.tmuxp.yaml` is a saved tmux session layout, not application config.
- upstream docs, assets, workflows and install instructions are replaced by
  this document.

## Validation

`just terminal-check` is part of `just check`. It runs StyLua on the WezTerm
trees, luacheck when installed, and the native validators when available:

```sh
cd ~/dotfiles/home/dot_config/ghostty
ghostty +validate-config --config-file=config

cd ~/dotfiles/home/dot_config/wezterm
wezterm --config-file wezterm.lua show-keys >/dev/null
```

The Bats deployment test verifies that chezmoi deploys the two trees and that
every `config-file = conf.d/...` reference in Ghostty resolves to a file.
