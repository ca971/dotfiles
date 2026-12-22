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

The profile was initially set up here, then enriched with ideas from
[craftzdog's Herdr config](https://github.com/craftzdog/dotfiles/blob/master/dot_config/herdr/config.toml).
It keeps this repository's Tokyo Night theme and tmux-compatible prefix rather
than the reference's solarized theme and `ctrl+t` prefix. It also respects the
environment: Ghostty already reserves `ctrl+shift+h/j/k/l` and
`ctrl+shift+up/down`, so direct pane focus stays on `ctrl+alt+h/j/k/l` and
workspace reordering uses `ctrl+alt+shift+up/down`.

- `prefix` accepts both `ctrl+space` (matching the tmux prefix) and the stock
  `ctrl+b`; the first entry is shown as the primary prefix.
- The official prefix-free `ctrl+alt` bindings add direct pane focus (hjkl),
  tab navigation, new-tab, split and zoom actions while keeping the prefix
  bindings.
- From the reference: `prefix+r` reloads config (resize mode moves to
  `prefix+shift+r`), `prefix+d` detaches (also `prefix+q`), tab rename/close are
  on `prefix+comma` / `prefix+&`, `prefix+;` is the last pane, and `prefix+[`
  enters copy mode. `prefix+u` opens the session navigator,
  `prefix+shift+o` opens the notification target, and `prefix+o` opens the
  active pane directory in Finder or `xdg-open`.
- `prefix+g` opens lazygit in a temporary pane; `prefix+alt+g` keeps the
  session-modal lazygit popup. `prefix+shift+h/j/k/l` resizes using Herdr's
  native actions, with the reference's tmux-style split aliases (`prefix+|`,
  `prefix+%`, `prefix+backslash`, etc.) still available. Direct workspace
  switching is `ctrl+shift+[` / `ctrl+shift+]`; `ctrl+alt+shift+up/down` moves
  the focused workspace through the `herdr-move-workspace` helper in
  `home/dot_local/bin`.
- `window_title` is `{workspace}: {terminal_title}`. The tab bar is at the
  bottom and hides for a single tab, pane gaps and copy-on-select are off, and
  the sidebar starts collapsed at width 20; `prefix+b` toggles it.
- The expanded sidebar still sorts agents by attention priority and uses symbol
  status marks; agent labels appear on pane borders. Claude gets the
  reference's two-line layout with its stripped terminal title as a session
  summary, and its sound is muted.
- Agent restore after a server restart is enabled, and background state
  notifications use the native system notification service.
- The theme is `tokyo-night`, matching the Ghostty, WezTerm and Neovim setup.
- First-run onboarding is disabled because the config is declarative.
- `experimental.pane_history = true` replays recent pane output after a full
  server restart. That writes `session-history.json` and can capture sensitive
  terminal output, so treat the Herdr state directory like shell history. Set
  it to `false` if that trade-off is not wanted.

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
# prefix then d               # detach; panes keep running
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
toolchain. A Bats test also asserts the managed settings, the zsh completion
wiring and the workspace-move helper.
