<!--
@file        home/dot_config/tmux/README.md
@description Overview and maintenance notes for the tmux configuration.
@author      ca971
@license     MIT
@since       2026-12-17
@see         home/dot_config/tmux/tmux.conf, docs/TMUX-AUDIT.md
-->

# tmux configuration

`~/.config/tmux` is a symlink to this directory. The configuration is split by
topic so it stays readable and easy to diff.

## Layout

| Path                          | Purpose                                                                 |
| ----------------------------- | ----------------------------------------------------------------------- |
| `tmux.conf`                   | Entry point; sources the numbered modules and loads tpm plugins last.   |
| `conf.d/00-core.conf`         | Terminal/truecolor, extended keys, clipboard, history, sessions, alerts.|
| `conf.d/10-keys.conf`         | Prefix, panes, windows, sessions, copy mode, config editing.            |
| `conf.d/20-theme.conf`        | Tokyo Night Night palette, statusline, borders, menus, popups.          |
| `conf.d/30-popups.conf`       | Scratchpad, file/content search, git/container/K8s/TUI popups.          |
| `conf.d/40-plugins.conf`      | Plugin options (resurrect/continuum/CPU/battery) and tpm bindings.      |
| `scripts/git_branch.sh`       | Status: branch, ahead/behind, tracked-file change count.                |
| `scripts/session-switcher.sh` | fzf session picker with a live window preview.                          |
| `scripts/sessionizer.sh`      | zoxide + fzf project jump; `+ new project`; loads `.tmuxp.yaml`.        |
| `scripts/file-picker.sh`      | fd + fzf + bat file picker; opens the selection in Neovim.              |
| `scripts/content-search.sh`   | rg + fzf content search; opens the match at the right line.             |
| `scripts/docker-status.sh`    | Status: Docker/Colima running containers.                               |
| `scripts/kube-status.sh`      | Status: Kubernetes context/namespace.                                   |
| `scripts/battery-remain.sh`   | Status: battery time remaining while charging/discharging.              |
| `scripts/status-click.sh`     | Dispatcher for clickable statusline ranges.                             |
| `scripts/status-cache.sh`     | Shared TTL cache helper for slow status segments.                       |
| `scripts/cleanup-logs.sh`     | Prune old pane logs and enforce private modes.                          |
| `scripts/command-prompt.sh`   | Centered tmux command popup with readline history and completion.       |
| `templates/tmuxp-*.yaml`      | Project workspace templates offered by the sessionizer.                |

Plugin declarations live in [`../tpm/tpm.yaml`](../tpm/tpm.yaml)
(`~/.config/tpm/tpm.yaml`).

## Theme

The statusline mirrors Neovim's lualine setup (`ui.colorscheme = "tokyonight"`,
`style = "night"`):

| Element   | Mapping                                                                 |
| --------- | ----------------------------------------------------------------------- |
| A (left)  | Session badge, mode-aware: blue normally, yellow while prefix is held,  |
|           | purple in copy mode (same palette as lualine's mode badge).             |
| B (left)  | Git branch/cwd with `↑N`, `↓N` and `●N`; amber when tracked files differ.|
| C         | Window list; the active window is a blue pill, zoom shows `󰍉`.           |
| X/Y       | Sync/alert flag, host, Docker, Kubernetes, CPU, RAM, battery.           |
| Z (right) | Date/time badge (`dd.mm.yyyy HH:MM`) on the blue accent background.     |

Palette: Tokyo Night Night — background `#16161e`, foreground `#c0caf5`,
sidebar `#a9b1d6`, gutter `#3b4261`, blue `#7aa2f7`, cyan `#7dcfff`, green
`#9ece6a`, yellow `#e0af68`, orange `#ff9e64`, red `#f7768e`, magenta `#bb9af7`.

Themes are intentionally static. If you switch Neovim to another colourscheme,
update the hex values in `conf.d/20-theme.conf` and the CPU/battery colours in
`conf.d/40-plugins.conf`.

### Statusline details

- **Alerts**: `session_alerts` summary (`󰂚`) appears only when a window has a
  bell/activity flag. It is clickable to jump to the first alert window.
- **Docker**: `󰡨 N` appears while Docker/Colima answers, where `N` is the number
  of running containers. Hidden when the daemon is unavailable.
- **Kubernetes**: `󱃾 context/namespace` appears only when kubectl has a current
  context. Production-looking contexts are red, staging amber.
- **Battery**: percentage/colour/icon come from tmux-battery; `battery-remain.sh`
  adds `~H:MM` only while actively charging/discharging (it stays hidden on AC
  attached).
- **Git**: the B pill uses one `git status --porcelain=v2 --branch` call per
  refresh (cached for 15 seconds) and turns amber as soon as tracked files change.
- **Cache**: Git, Docker, Kubernetes and battery-remaining segments are cached
  under `${XDG_CACHE_HOME:-$HOME/.cache}/tmux/status` for 15 seconds.

Statusline clicks:

| Click target        | Action                                                         |
| ------------------- | -------------------------------------------------------------- |
| Session pill (A)    | Session picker (same as `prefix + s`).                         |
| Git pill (B)        | Lazygit in the clicked client's pane directory.                |
| Alert badge         | Jump to the first window with an alert.                        |
| CPU / RAM           | btop.                                                          |
| Battery             | `pmset -g batt` details.                                       |
| Docker badge        | Lazydocker.                                                    |
| Kubernetes badge    | k9s.                                                           |
| Window list         | tmux's built-in window click behaviour, unchanged.             |

Custom clickable segments use `range=user|UPPERCASE` identifiers; the dispatcher
(`scripts/status-click.sh`) only handles uppercase ranges, so window/session
clicks keep tmux's default action. Right-click menus on panes, windows and
sessions are tmux 3.8's built-in menus and use the Tokyo Night menu styles.

## Keybindings

Prefix is `C-Space` (`C-Space C-Space` sends a literal prefix).

Full cheat sheet (keyboard, mouse, statusline, copy mode and useful defaults):
[CHEATSHEET.md](CHEATSHEET.md). It opens with `prefix + h`.

| Keys                         | Action                                                          |
| ---------------------------- | --------------------------------------------------------------- |
| `prefix + r` / `R`           | Reload configuration.                                           |
| `prefix + e`                 | File picker in the tmux config dir; reloads when Neovim exits.  |
| `prefix + h`                 | Open the shortcuts cheat sheet in a popup.                      |
| `prefix + :`                 | Open the centered tmux command popup (Tab completion, Ctrl-R history, Esc cancels). |
| `prefix + \|` / `-`          | Split horizontally / vertically in the current directory.       |
| `C-h/j/k/l`                  | Move panes unless the foreground app uses these keys (Vim, fzf, less, etc.). |
| `C-\`                       | Move to the previous pane unless a pass-through app uses it.   |
| `prefix + H/J/K/L`           | Resize panes (repeatable).                                      |
| `prefix + z`                 | Toggle pane zoom.                                               |
| `prefix + u`                 | Toggle a floating pane (tmux 3.8+).                             |
| `M-1..9`                     | Quick layouts (Option-left+1..9; Option-left+Shift+1..9 on AZERTY); prefixless. |
| `prefix + =`                 | Even out panes.                                                 |
| `prefix + c`                 | New window in the current directory.                            |
| `prefix + C-p` / `C-n`       | Previous / next window.                                         |
| `prefix + Tab`               | Last window.                                                    |
| `prefix + <` / `>`           | Move the current window left / right.                           |
| `prefix + N`                 | New session in the current directory (prompts for a name).      |
| `prefix + X`                 | Kill current session.                                           |
| `prefix + s`                 | Session picker with window preview.                             |
| `prefix + j`                 | zoxide project sessionizer; `+ new project`; loads `.tmuxp.yaml`.  |
| `prefix + S`                 | Toggle `synchronize-panes`.                                     |
| `prefix + B`                 | Toggle pane logging.                                            |
| `prefix + M-b`               | Capture the visible pane to a file.                             |
| `prefix + M-B`               | Save the full pane history to a file.                           |
| `prefix + M-c`               | Clear the pane history.                                         |
| `prefix + p`                 | Scratchpad shell.                                               |
| `prefix + f`                 | File picker in the current directory.                           |
| `prefix + G`                 | Ripgrep content search; Enter opens the match at line.          |
| `prefix + g`                 | Lazygit.                                                        |
| `prefix + C-d`               | Lazydocker (`prefix + d` remains detach).                       |
| `prefix + t`                 | btop.                                                           |
| `prefix + k`                 | k9s.                                                            |
| `prefix + y`                 | Yazi.                                                           |
| `prefix + F`                 | tmux-fzf (sessions/windows/panes/processes/commands).           |
| `prefix + I`                 | Install missing tpm plugins.                                    |
| `prefix + U`                 | Sync tpm plugins (install/update/cleanup) then reload.          |

### Layouts

| Keys | Layout |
| --- | --- |
| `M-1` | `even-horizontal` — panes side by side |
| `M-2` | `even-vertical` — panes stacked |
| `M-3` | `main-horizontal` — main pane on top |
| `M-4` | `main-vertical` — main pane on the left |
| `M-5` | `tiled` — grid |
| `M-6` | `main-horizontal-mirrored` — main pane at the bottom |
| `M-7` | `main-vertical-mirrored` — main pane on the right |
| `M-8` | `main-vertical` with a 70 % main pane (wide IDE) |
| `M-9` | `main-horizontal` with a 70 % main pane (wide editor) |

`M` is Meta/Alt; these are prefixless. On a French AZERTY keyboard, use
Option-left+Shift+1..9 (the `M-S-1..M-S-9` aliases are bound). `prefix Space`
cycles layouts. tmux only ships seven named layouts; M-8/M-9 add 70/30
wide-main presets on top of them.
M-3/M-4/M-6/M-7 use a 60% main pane by default.

Copy mode is vi-style: `v`/`V`/`C-v` select, `y`/`Enter` copy, `Esc` cancels.
`C-h/j/k/l` navigate panes and `C-\` goes to the previous pane. `O` opens the
selection with the system opener, `C-o` edits it in `$EDITOR` (Neovim), and `S`
searches it (Google). `o` remains tmux's `other-end`.
`set-clipboard on` handles the system clipboard via OSC 52.

`extended-keys` is enabled in `csi-u` format for terminals that support it,
which preserves modified-key combinations for Neovim. If a long-lived tmux
client does not pick up the new keyboard protocol after a reload, detach and
reattach that client.

`prefix + ?` and `prefix + /` remain tmux's built-in key listing and key lookup.

## Project layouts (tmuxp)

When `prefix + j` creates a session, it offers a layout picker. If a workspace
exists at the project root (`.tmuxp.yaml`, `.tmuxp.yml` or `.tmuxp.json`),
`current` is the first choice and uses it unchanged. The picker also offers the
templates under `config/tmux/templates` (`dev`, `ide`, `fullstack`) and `plain`.
Choosing a template copies it to `<project>/.tmuxp.yaml`; an existing layout is
first backed up to its `.bak` file. `plain` creates a single-shell session: if a
layout file exists, it is ignored for that session but kept.

The project list starts with `+ new project`. Select it, type a path (created
if missing), and the directory is added to zoxide before the layout picker
runs. This makes a new project reachable without visiting it in a shell first.

Existing sessions are only switched to; the layout is not reapplied. Kill the
session (`prefix + X`) and open it again with `prefix + j` to change the layout,
or append the workspace windows to the live session (see below).

Install tmuxp once per host:

```sh
mise install
```

tmuxp is declared and pinned in `config/mise/conf.d/20-tools.toml`
(`tmuxp = "1.84.0"`); `mise install tmuxp` is also sufficient on an existing
checkout.

### Customizing a project layout

Arrange the windows, panes, sizes and pane start directories in the live project
session, then run in a shell pane:

```sh
tmuxp-save
```

This uses `tmuxp freeze` to write the current session to `<project>/.tmuxp.yaml`
and backs up the previous file to `<project>/.tmuxp.yaml.bak`. The next new
session for the project uses this layout. `tmuxp-save` captures the window/pane
layout, sizes, focus, start directories and the pane shell command; commands
typed inside the shells themselves are not captured. Run `tmuxp-edit` to edit
the YAML directly. `tmuxp-save` and `tmuxp-edit` are zsh and fish helpers; reload the
shell after pulling this configuration.

The layout captured by `tmuxp-save` is already active in the current session;
it is the source of the snapshot, so no reload is needed for it. tmuxp has no
hot-reload for an existing session. If you want to bring a workspace's windows
into the live session without killing it, run from a pane:

```sh
tmuxp load -a -y ./.tmuxp.yaml
```

This appends the workspace windows to the current session. Existing windows
remain, so close them to complete the switch; processes in those old windows
survive until they are closed. A structural layout change cannot preserve the
processes in old panes. `tmuxp load` without `-a` on an existing session only
offers to reattach.

Manually create the default workspace in the current project:

```sh
tmuxp-init
```

This copies [templates/tmuxp-dev.yaml](templates/tmuxp-dev.yaml) to
`<project>/.tmuxp.yaml`. Edit windows, layouts and commands per project. A
minimal project workspace:

```yaml
session_name: project
start_directory: .
windows:
  - window_name: code
    layout: main-vertical
    panes:
      - shell_command:
      - shell_command:
      - shell_command:
  - window_name: logs
    layout: even-vertical
    panes:
      - shell_command:
```

`start_directory` defaults to the tmuxp process directory; the sessionizer
also runs tmuxp from the project root for projects without it. Pane commands
are optional (`shell_command:` leaves a shell). If tmuxp is missing or the
workspace fails, the sessionizer falls back to a plain session and reports a
status message.

Available templates:

- `tmuxp-dev.yaml` — default: 3-pane IDE plus a logs window.
- `tmuxp-ide.yaml` — single-window 3-pane IDE.
- `tmuxp-fullstack.yaml` — single-window 4-pane 2x2 grid.

## Optional tooling

- `prefix + j`: `zoxide`, `fzf`, and `tmuxp` for project layouts
  (tmuxp pinned in `config/mise/conf.d/20-tools.toml`).
- `prefix + G`: `ripgrep`, `fzf`, `bat` and `nvim`.
- Pane logging: `ansifilter` (recommended on macOS) strips ANSI codes from logs.
- Docker badge: `docker` (Docker/Colima), `lazydocker` for clicks.
- Kubernetes badge: `kubectl`, `k9s` for clicks.
- Battery suffix: `pmset` (macOS).

## Plugins

Declared in `~/.config/tpm/tpm.yaml` and managed with `tpm`:

- `tmux-plugins/tmux-resurrect` + `tmux-plugins/tmux-continuum` — session
  persistence (`~/.local/share/tmux/resurrect`).
- `sainnhe/tmux-fzf` — `prefix + F`.
- `tmux-plugins/tmux-logging` — pane logging, screen capture and full-history
  snapshots (`prefix + B`, `prefix + M-b`, `prefix + M-B`, `prefix + M-c`);
  logs go to `~/.local/state/tmux/logs` (directory mode 700).
- `tmux-plugins/tmux-open` — open the copy-mode selection (`O`), edit it in
  Neovim (`C-o`), or search it (`S`); `o` remains tmux's `other-end`.
- `tmux-plugins/tmux-cpu` — CPU/RAM widgets.
- `tmux-plugins/tmux-battery` — battery widget.

`tmux-sensible` and `catppuccin/tmux` were removed: the useful sensible defaults
live in `00-core.conf`/`10-keys.conf`, and the Catppuccin theme was replaced by
the Tokyo Night theme above. When those were previously loaded in a running
server, reload the config or restart the tmux server for a fully clean state.

## Notes

- `prefix + e` uses the file picker, not a direct edit by path: pick any file in
  this directory, edit it in Neovim, and the config is reloaded on exit.
- `prefix + j` normalizes a zoxide entry to its git root, so picking a nested
  directory still lands in the project session. A `.tmuxp.yaml` (or
  `.tmuxp.yml`/`.tmuxp.json`) is offered first as `current`; otherwise the
  layout picker offers a template. The session name is the project directory
  name.
- The statusline calls `git_branch.sh` once per refresh; it reports the active
  pane directory, ahead/behind state and tracked-file changes.
- Startup restore is handled by the one-shot `session-created` hook installed
  at the top of `tmux.conf`, which runs `scripts/startup-restore-run.sh`.
  `tmux-continuum` auto-restore is disabled because it can run before the
  client's initial session exists and leave a new numbered session after
  tpm-rs finishes loading. Auto-save remains enabled
  (`@continuum-save-interval`). If no saved session exists, the initial session
  is renamed to `main` and keeps its single initial pane.
  After the restore the client is switched back to a session for the directory
  it was launched from: a restored session already at that directory is
  reused, otherwise a session named after the directory is created. The
  restored sessions stay available (`prefix + s`).
- tmux starts new panes with `$SHELL` (the login shell, zsh). The fish
  configuration exports `SHELL` as the fish binary while inside fish, so a tmux
  server started from fish opens fish panes too.
- Resurrect restores the layout but not pane contents
  (`@resurrect-capture-pane-contents off`), so restored panes start clean.
  Capturing contents uses the full scrollback, not just the visible screen.
  Interactive processes listed in `@resurrect-processes`
  (`nvim`, `vim`, `less`, `man`, `ssh`, `mosh-client`) are relaunched;
  transient processes such as `top` or `tail` are not.
  A pre-restore hook waits for the new shells to reach their prompt before
  sending process commands; adjust `@resurrect-process-wait` (seconds) if
  your shell starts slower.
- A remote tmux server started over SSH or Mosh gets an `SSH`/`MOSH` badge
  next to the hostname (`scripts/remote-status.sh`). Local tmux enables pane
  titles (`pane-border-status top`) so SSH panes can show the remote host;
  remote tmux keeps the compact border.
- With pane titles and `mouse on`, the active pane's title row exposes the
  built-in controls: `[f]` Float / `[t]` Tile, `[u]` Unzoom / `[z]` Zoom, and
  `[x]` Kill pane. They are clickable; the keyboard equivalents are
  `prefix + u`, `prefix + z` and `prefix + x`.
- The Starship prompt also shows a tmux indicator and swaps its tmux glyph for
  the same magnifier while the current pane is zoomed (see
  `docs/STARSHIP.md`).
- The centered `prefix + :` popup keeps its readline history in
  `~/.local/state/tmux/command-prompt-history` (mode 600). Native tmux prompt
  history is stored at `~/.local/state/tmux/tmux-command-history` (mode 600);
  the old `~/.config/tmux/tmux-command-history` is imported once and ignored by
  git. The popup history is runtime state and is not stored in the dotfiles
  repository. The popup uses
  emacs readline: `Esc` cancels, `q` cancels on an empty line, `Ctrl-R` opens
  fzf over the combined popup and native history, and `↑`/`↓` browse that
  history linearly. `Tab` completes tmux command names and aliases at command
  position (start of the line or after `;`), command flags when the current
  token starts with `-`, `-t` targets (sessions, then `session:` windows, then
  `session:window.` panes), and option names/values for `set-option`,
  `show-options`, `set-window-option` and `show-window-options`. Option values
  include common enumerations and `on`/`off` when the current value is boolean.
  The prompt stays on the top row; candidates are drawn at the bottom and
  cleared at each new `Tab`. Ambiguous prefixes expand to the longest common
  prefix and list candidates (limited to the popup height). Format strings for
  `-F`, targets after flags other than `-t`, and arbitrary option values are not
  completed.
- `tks` (zsh and fish) saves the current resurrect state and then stops the server. Prefer
  `prefix + d` for a normal detach; use `tks` when you really need to stop it.
- Pane logs are written under `~/.local/state/tmux/logs` (mode 700). They can
  contain sensitive output; the directory is private and files are set to mode
  600. Files older than `@logging-retention-days` (default 7) are pruned when
  the configuration is loaded.
- The `C-h/j/k/l` detection includes `lazydocker`, Helix, Emacs, nano and micro.
  `C-h/j/k/l` and `C-\` also navigate panes while in copy mode. Inner
  SSH/Mosh sessions remain excluded; use the prefix there.
- `prefix + I` / `U` show tpm output in a popup and reload after success.
- The `just link` target links the whole `config/tmux` and `config/tpm`
  directories, so new modules and scripts are deployed with the configuration.
