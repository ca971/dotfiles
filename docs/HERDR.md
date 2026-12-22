<!--
@file        docs/HERDR.md
@description Herdr installation, configuration and shell integration.
@author      ca971
@license     MIT
@since       2026-12-22
@see         home/dot_config/herdr/config.toml, tools/herdr.zsh
-->

# Herdr

Herdr is a terminal workspace manager for AI coding agents. It is installed by
mise as part of the `ai` toolchain feature, so the `workstation` profile gets it
while `server` and `minimal` do not. Use `DOTFILES_FEATURES=ai` only when a
server really needs it.

The binary is pinned through `home/dot_config/mise/mise.lock` on Linux and
macOS. Update it through the dotfiles/mise toolchain, not with
`herdr update`; package-manager installs are updated by their package manager.

## Configuration

The canonical config is
[`home/dot_config/herdr/config.toml`](../home/dot_config/herdr/config.toml),
deployed by chezmoi to `~/.config/herdr/config.toml`.

The profile is intentionally small but tuned for keyboard-heavy agent work:

- `prefix` accepts both `ctrl+space` (matching the tmux prefix) and the stock
  `ctrl+b`; the first entry is shown as the primary prefix.
- The official prefix-free `ctrl+alt` bindings add direct pane focus (hjkl),
  tab navigation, new-tab, split and zoom actions while keeping the prefix
  bindings. Ghostty and WezTerm do not claim these chords.
- `prefix+alt+g` opens lazygit in a session-modal popup.
- The sidebar sorts agents by attention priority and uses symbol status marks;
  agent labels are shown on pane borders, and the tab row is hidden when there
  is only one tab.
- Agent restore after a server restart is enabled, and background state
  notifications use the native system notification service.
- The theme is `tokyo-night`, matching the Ghostty, WezTerm and Neovim setup.
- First-run onboarding is disabled because the config is declarative.

Validate changes with:

```sh
HERDR_CONFIG_PATH="$PWD/home/dot_config/herdr/config.toml" \
  mise exec -- herdr config check
```

After applying the config, reload a running server with
`herdr server reload-config` or restart it with `herdr server stop`.

## First use

```sh
cd ~/Projects/your-project
herdr                         # create or attach to the default session
# prefix then ?               # active keymap help
# prefix then q               # detach; panes keep running
herdr                         # reattach
herdr server stop             # stop the server when genuinely done
```

The `ctrl+space` and `ctrl+b` prefixes are equivalent. Avoid nesting Herdr
inside tmux with the same prefix; use a plain terminal for Herdr.

## Shell and agent integration

[`tools/herdr.zsh`](../tools/herdr.zsh) generates and caches
`herdr completion zsh` in `$ZSH_CACHE_DIR`, so completions are available
without a per-shell subprocess. The zsh syntax test covers the file.

`herdr integration install <agent>` enables native session restore and, for
some agents, direct lifecycle state reporting. Run it for agents that are
installed and whose config directory exists:

```sh
herdr integration status
herdr integration install claude    # ~/.claude
herdr integration install codex     # ~/.codex (enables hooks)
herdr integration install opencode  # ~/.config/opencode
herdr integration install pi        # ~/.pi
herdr integration install hermes    # ~/.hermes
```

The integration files live in each agent's own config directory, not in this
repository. Re-run the commands after a fresh agent install; `herdr integration
status` reports which are active. Agents without an integration are still
detected through Herdr's screen manifests.

## Validation

```sh
just herdr-check
```

The recipe runs `herdr config check` against the tracked config. The project
dev toolchain pins Herdr so CI validates the same version as the workstation
toolchain. A Bats test also asserts the managed settings and the zsh completion
wiring.
