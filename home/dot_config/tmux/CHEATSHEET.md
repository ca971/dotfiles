<!--
@file        home/dot_config/tmux/CHEATSHEET.md
@description Concise reference for tmux key bindings and common workflows.
@author      ca971
@license     MIT
@since       2026-12-17
@see         home/dot_config/tmux/tmux.conf
-->

<!--
@file        home/dot_config/tmux/CHEATSHEET.md
@description Concise reference for tmux key bindings and common workflows.
@author      ca971
@license     MIT
@since       2026-12-17
@see         home/dot_config/tmux/tmux.conf
-->

# tmux cheat sheet

Config: `~/.config/tmux` · Prefix: `C-Space` (`Ctrl-Space`)

`C-Space C-Space` sends a literal prefix.

- Open this cheat sheet: `prefix h`
- Raw tmux help: `prefix ?` (key list) · `prefix /` (key lookup)

## Quick reference

| Key | Action |
| --- | --- |
| `prefix h` | Open this cheat sheet in a popup. |
| `prefix r` / `prefix R` | Reload the tmux configuration. |
| `prefix d` | Detach the client; the tmux server keeps running. |
| `tks` | Save resurrect state, then stop the server (Zsh function). |
| `prefix s` | Session picker with preview. |
| `prefix j` | Project sessionizer (`zoxide` + `fzf`); `+ new project`; layout chooser. |
| `prefix f` | File picker in the current pane. |
| `prefix :` | Centered tmux command popup. |
| `prefix B` | Toggle pane logging. |
| `prefix M-b` | Capture the visible pane to a file. |
| `prefix M-B` | Save the full pane history to a file. |
| `prefix M-c` | Clear the pane history. |
| `C-h/j/k/l` | Navigate between panes (no prefix). |
| `prefix H/J/K/L` | Resize the active pane (repeatable). |
| `prefix z` | Zoom / unzoom the active pane. |
| `prefix u` | Float the active pane, or tile it back into the window. |
| `prefix C-s` / `prefix C-r` | Save / restore resurrect. |

## Panes

| Key | Action |
| --- | --- |
| `C-h` / `C-j` / `C-k` / `C-l` | Pane left / down / up / right. No prefix. |
| `C-\` | Previous pane (no prefix). |
| `prefix H` / `J` / `K` / `L` | Resize left, down, up, right (5 lines, repeatable). |
| `prefix z` | Zoom / unzoom. |
| `prefix u` | Floating (`break-pane -W`) or tile back (`join-pane`). |
| `M-1` ... `M-9` | Quick layouts, no prefix. |
| `prefix =` | Even out panes. |
| `prefix S` | Toggle `synchronize-panes` (SYNC indicator; all panes receive the same keystrokes). |
| `prefix \|` | Horizontal split (side by side) in the current directory. |
| `prefix -` | Vertical split (top/bottom) in the current directory. |
| `prefix c` | New window in the current directory. |
| `prefix p` | Scratchpad shell in the current directory. |
| `prefix x` | Kill the current pane (confirmation). |
| `prefix q` | Display pane numbers. |
| `prefix o` | Next pane. |
| `prefix ;` | Last active pane. |

`C-h/j/k/l` is smart: if the foreground application uses these keys
(`nvim`/Vim, `fzf`, `less`, `htop`, `btop`, `lazygit`, `yazi`, `k9s`, etc.),
the application receives them; otherwise they move between panes. The list
also covers `lazydocker`, Helix, Emacs, nano and micro. `ssh` and
`mosh-client` are not in that list: inside an SSH/Mosh pane, these keys move
the local panes. Inside copy mode, `C-h/j/k/l` and `C-\` also move between
panes.

Layouts:

| Keys | Layout |
| --- | --- |
| `M-1` | `even-horizontal` — côte à côte |
| `M-2` | `even-vertical` — empilés |
| `M-3` | `main-horizontal` — principal en haut |
| `M-4` | `main-vertical` — principal à gauche |
| `M-5` | `tiled` — grille |
| `M-6` | `main-horizontal-mirrored` — principal en bas |
| `M-7` | `main-vertical-mirrored` — principal à droite |
| `M-8` | `main-vertical` 70/30 — IDE large |
| `M-9` | `main-horizontal` 70/30 — éditeur large |

`M` means Meta/Alt: on macOS, with the Ghostty `macos-option-as-alt = left`
setting, press **Option-left + 1..9** directly, without the tmux prefix. On a
French AZERTY keyboard, `1..9` require Shift; the configuration also binds
`M-S-1..M-S-9` so **Option-left + Shift + 1..9** works. `prefix Space` cycles
layouts as a fallback.

On the title row of the **active** pane:

| Target | Action |
| --- | --- |
| `[f]` / `[t]` | Float / tile the pane. |
| `[u]` / `[z]` | Unzoom / zoom the window. |
| `[x]` | Confirmation menu to kill the pane. |

Right-clicking a pane opens the tmux 3.8 context menu (Float/Tile, Zoom, Kill,
splits, resize, etc.).

## Windows

| Key | Action |
| --- | --- |
| `prefix c` | New window in the current directory. |
| `prefix C-p` / `prefix C-n` | Previous / next window. |
| `prefix Tab` / `prefix l` | Last window. |
| `prefix <` / `prefix >` | Move the window left / right. |
| `prefix ,` | Rename the window. |
| `prefix &` | Kill the window (confirmation). |
| `prefix w` | Choose a window with the tmux tree. |
| `prefix 1` ... `prefix 9` | Select window 1 through 9 (`base-index 1`). |
| `prefix x` | Kill the current pane (confirmation). |

## Sessions

| Key | Action |
| --- | --- |
| `prefix N` | New session in the current directory (prompts for a name). |
| `prefix s` | Session picker with window preview. |
| `prefix j` | Project sessionizer (`zoxide` + `fzf`, Git root; `+ new project`; offers current/templates/plain). |
| `prefix X` | Kill the current session (confirmation). |
| `prefix $` | Rename the session. |
| `prefix d` | Detach the client. |
| `prefix F` | tmux-fzf (sessions, windows, panes, processes, commands). |
| Session pill click | Session picker. |

The `main` session is the fallback session created on first launch.

Project layouts use tmuxp. On a new session, `prefix j` offers `current` when a
`.tmuxp.yaml` (or `.tmuxp.yml`/`.tmuxp.json`) exists, plus `dev`, `ide`,
`fullstack` and `plain`. Choosing a template writes `<project>/.tmuxp.yaml`;
an existing file is first backed up to `.bak`. `plain` ignores the layout for
that session but keeps the file. Install tmuxp once with
`mise install tmuxp`. An existing session is only switched to; kill and
recreate it to apply a layout, or append workspace windows to it with
`tmuxp load -a -y ./.tmuxp.yaml` (old windows stay; close them afterwards).

To customize, arrange the session and run `tmuxp-save` (writes the current
layout with `tmuxp freeze`, backing up the old file to `.bak`); `tmuxp-edit`
opens the YAML file. The captured layout is already active in the current
session; `tmuxp-save` only prepares future sessions. tmuxp has no hot-reload.

## Command center — popups

| Key | Action |
| --- | --- |
| `prefix p` | Scratchpad shell in the current directory. |
| `prefix f` | Files (`fzf`); Enter opens in Neovim. |
| `prefix G` | Content search (`rg` + `fzf`); Enter opens at the matching line. |
| `prefix g` | Lazygit in the current directory. |
| `prefix C-d` | Lazydocker (`prefix d` remains detach). |
| `prefix t` | btop (processes / resources). |
| `prefix k` | k9s (Kubernetes). |
| `prefix y` | Yazi (file manager). |
| `prefix e` | File picker in `~/.config/tmux`; reloads when Neovim exits. |
| `prefix h` | This cheat sheet. |
| `prefix I` | Install missing tpm plugins. |
| `prefix U` | Sync tpm plugins, then reload. |

Some keys replace tmux defaults: `prefix p` is no longer previous-window
(use `prefix C-p`), `prefix s` is no longer choose-tree, `prefix f` is no
longer find-window, and `prefix t` is no longer clock-mode.

## Copy mode and clipboard

| Key | Action |
| --- | --- |
| `prefix [` | Enter copy mode. |
| `prefix ]` | Paste the tmux buffer. |
| `v` | Start a selection. |
| `V` | Select the line. |
| `C-v` | Toggle rectangle selection. |
| `y` / `Enter` | Copy the selection and leave copy mode. |
| Mouse drag | Select and copy at the end of the drag. |
| `C-h/j/k/l` | Move to the pane left / down / up / right. |
| `C-\` | Move to the previous pane. |
| `O` | Open the selection with the system opener. |
| `C-o` | Open the selection in `$EDITOR` (Neovim). |
| `S` | Search the selection (Google). |
| `/` / `?` | Search forward / backward in copy mode. |
| `q` / `Esc` | Leave copy mode. |

`o` remains tmux's `other-end`; open was moved to `O` to preserve it.
Copying uses the tmux buffer and the system clipboard via OSC 52
(`set-clipboard on`). The mouse wheel enters copy mode to scroll through
history.

## Mouse and statusline

Statusline clicks:

| Target | Action |
| --- | --- |
| Session pill | Session picker. |
| Git pill | Lazygit in the clicked pane's directory. |
| Alert badge | Jump to the first window with an alert. |
| CPU / RAM | btop. |
| Battery | `pmset -g batt` details. |
| Docker badge | Lazydocker. |
| Kubernetes badge | k9s. |
| Window list | Default tmux behavior. |

The `[f]` / `[t]`, `[u]` / `[z]` and `[x]` controls are clickable with the left
mouse button, on the active pane only. Right-clicking the window/session
statusline opens the default tmux menus.

## Persistence and reload

| Key | Action |
| --- | --- |
| `prefix C-s` | Save the resurrect state now. |
| `prefix C-r` | Restore the resurrect state. |
| `prefix d` | Detach without stopping the server (no immediate history-file write). |
| `tks` | Save resurrect, write the tmux history file, then stop the server. |
| `prefix B` | Toggle logging in the current pane. |
| `prefix M-b` | Save the visible text of the current pane. |
| `prefix M-B` | Save the full history of the current pane. |
| `prefix M-c` | Clear the current pane history. |

- Resurrect auto-save runs every 10 minutes.
- Automatic restore runs at server startup.
- The layout is restored, but **not the pane contents**: shell panes come back
  clean.
- Relaunched processes: `nvim`, `vim`, `less`, `man`, `ssh`, `mosh-client`.
- `nvim` uses the `session` strategy; the other processes are relaunched after
  a 3-second delay so the shell can reach its prompt.
- `tks` is a Zsh function; it uses the current tmux server.
- tmux-logging writes to `~/.local/state/tmux/logs` (directory mode 700, files
  mode 600); files older than `@logging-retention-days` (default 7) are pruned
  when the configuration loads.
- `M-b`, `M-B` and `M-c` mean Alt-b, Alt-Shift-b and Alt-c after the prefix.

## tmux-related Zsh helpers

| Command | Action |
| --- | --- |
| `tks` | Save resurrect and stop the tmux server. |
| `tssh host [session]` | SSH to `host`, then tmux `new-session -A -s main` (or the named session). |
| `mssh host [session]` | Same over Mosh. |
| `tmuxp-init` | Copy the default tmuxp workspace to `<project>/.tmuxp.yaml`. |
| `tmuxp-save` | Freeze the current session layout into `<project>/.tmuxp.yaml`. |
| `tmuxp-edit` | Edit the current project's `.tmuxp.yaml`. |

`tssh` and `mssh` also set the local pane title (`ssh host` / `mosh host`).

## Raw help

| Key | Action |
| --- | --- |
| `prefix ?` | Raw list of tmux keys (`list-keys -N`). |
| `prefix /` | Search for a key in the tmux tables. |
| `prefix :` | Open the centered tmux command popup; use ↑/↓ for its history. |

## Command popup

`prefix :` opens a centered popup instead of the statusline prompt. Type a
tmux command and press Enter.

| Key | Action |
| --- | --- |
| `Enter` | Execute the command. |
| `Tab` | Complete commands/aliases, flags, `-t` targets, option names and values. |
| `Esc` | Cancel and close the popup. |
| `q` | Cancel and close when the input is empty; otherwise insert `q`. |
| `Ctrl-R` | Open fzf over the command history (`popup` + `tmux` history). |
| `↑` / `↓` | Browse history linearly. |

History lives under `~/.local/state/tmux/` (`command-prompt-history` and the
native `tmux-command-history`). The old `~/.config/tmux/tmux-command-history`
is imported once and ignored by git.

Completion covers canonical command names and aliases at command position,
flags (when the token starts with `-`), `-t` targets (sessions, `session:`
windows, `session:window.` panes), and option names/values for the
`set-option` / `show-options` / `set-window-option` / `show-window-options`
family. Common option values and boolean `on`/`off` are completed. The prompt
stays at the top, candidates are shown at the bottom, and each new `Tab` clears
the previous list. Format strings for `-F`, targets after flags other than
`-t`, and arbitrary option values are not completed.

This prompt is for tmux commands (`rename-window`, `split-window`,
`source-file`, `run-shell`, `set-option`, ...), not shell commands. Use
`prefix p` for a shell.
