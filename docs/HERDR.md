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

## Quit, detach and stop

`prefix+d` and `prefix+q` both detach the client: the Herdr server and all
panes keep running. Running `herdr` again reattaches to the same session.
`prefix+?` opens the active keymap if a binding is forgotten.

To actually shut everything down, detach first and run:

```sh
herdr server stop                 # stop the default session's server and panes
herdr session stop <name>         # stop a named session instead
herdr server reload-config        # apply config changes without restarting
```

`Ctrl+C` belongs to the program in the focused pane, not to Herdr.

## Marketplace and plugins

The marketplace is the public index at
[herdr.dev/tui/plugins](https://herdr.dev/tui/plugins/); there is no separate
package to install. It discovers public GitHub repositories tagged with the
`herdr-plugin` topic. Its `Popular` sort ranks GitHub stars, not installs, and
the listings are not reviewed by Herdr. Read a plugin's manifest and scripts
before trusting it. `herdr plugin install` shows that preview in an interactive
terminal; use `--yes` only for sources you have reviewed.

```sh
herdr plugin install owner/repo[/subdir]   # preview, then approve
herdr plugin install owner/repo --ref SHA  # pin a specific revision
herdr plugin list
herdr plugin update [id-or-source]
herdr plugin uninstall <id-or-source>
herdr plugin action list --plugin <id>
herdr plugin action invoke <action> --plugin <id>
herdr plugin config-dir <id>
herdr plugin log list --plugin <id>
```

Installed plugins are global to the user and register their actions, panes and
hooks in Herdr. They are runtime state under `~/.config/herdr/`, not
chezmoi-managed files; the bindings for them live in the tracked Herdr config.

### Installed selection (2026-12-22)

At install time these were among the highest-starred direct workflow plugins
compatible with Herdr 0.9.5. The literal top of `Popular` also contains large
standalone apps and mobile clients (terminal-browser, Mirage, Ovis,
terminal-code, Collie); those were deliberately not installed.

| Plugin id | Source | Why / key |
| --- | --- | --- |
| `ray.plugin-manager` | `speardragon/herdr-plugin-manager` | In-Herdr list and marketplace browser; `prefix+alt+p`. Press `m` for Marketplace, `/` to search, `s` to sort by stars/updated, `Enter` installs. |
| `persiyanov.reviewr` | `persiyanov/herdr-reviewr` | Diff review beside an agent; `prefix+alt+r` toggles. Send comments back with its in-pane keys. |
| `annotate` | `plannotator/herdr-annotate` | Terminal annotations/review helpers; capture with `prefix+a`, copy context with `prefix+shift+a`, send with `prefix+ctrl+s`, manage with `prefix+m`, and review the folder with `prefix+alt+o`. |
| `herdr-file-viewer` | `smarzban/herdr-file-viewer` | Git-aware read-only file viewer; `prefix+f` opens a split and `prefix+shift+f` opens a tab. `bat`, `delta` and `glow` are available for rendering. |
| `herdr.auto-title` | `kryptamine/herdr-auto-title` (stable ref) | Names tabs from the work context; `prompt_new_tab_name = false` avoids the naming prompt. |
| `herdr-bar` | `jeffarese/herdr-bar` | Fuzzy jump command bar; `prefix+alt+k` (the recommended `prefix+k` collides with pane-up in this config). It defers automatic titles to Auto Title when both are enabled. |

`prefix+alt+p` was chosen instead of the plugin manager's recommended
`prefix+p` because `prefix+p` is previous-tab in this configuration. The
annotate document-review bindings that collide with detach/open/notification
keys are intentionally not duplicated; all of their actions remain reachable
through the plugin manager.

The source commands for the selection are:

```sh
herdr plugin install speardragon/herdr-plugin-manager --yes
herdr plugin install persiyanov/herdr-reviewr --yes
herdr plugin install plannotator/herdr-annotate --yes
herdr plugin install smarzban/herdr-file-viewer --yes
herdr plugin install kryptamine/herdr-auto-title --ref stable --yes
herdr plugin install jeffarese/herdr-bar --yes
herdr plugin action invoke restart --plugin herdr.auto-title
```

`herdr plugin update` (or `u`/`U` in the plugin manager) advances the recorded
refs; there is no silent auto-update. The main entry points are bound in the
tracked config, and the plugin manager exposes the complete action list.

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
toolchain. A Bats test also asserts the managed settings, plugin action bindings, the zsh
completion wiring and the workspace-move helper.
