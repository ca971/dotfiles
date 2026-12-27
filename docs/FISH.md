<!--
@file        docs/FISH.md
@description Fish shell plugins (fisher) and power-user functions.
@author      ca971
@license     MIT
@since       2026-12-26
@see         docs/SHELLS.md, shells/fish/fisher-plugins.txt
-->

# Fish — plugins and power-user features

Fish is the secondary interactive shell (the shell contract lives in
[`SHELLS.md`](SHELLS.md)). This page lists the fisher plugins and the
fish-native helpers.

## Plugins (fisher)

`fisher` is the plugin manager. The list is `shells/fish/fisher-plugins.txt`;
`scripts/install-fish-plugins.sh` installs fisher + the plugins (called by
`bootstrap.sh` and the `run_onchange` installer when the list changes).

| Plugin | What it does |
|---|---|
| `jethrokuan/z` | z — directory jumping |
| `PatrickF1/fzf.fish` | fzf key bindings: Ctrl+R history, Ctrl+Alt+F files, Ctrl+Alt+L git log, Ctrl+Alt+S git status, Ctrl+Alt+P processes, Ctrl+V variables |
| `jorgebucaran/nvm.fish` | Node.js version manager |
| `jorgebucaran/autopair.fish` | auto-close brackets and quotes |
| `franciscolourenco/done` | notification when a long command finishes |
| `jorgebucaran/replay.fish` | replay bash commands in fish |
| `jorgebucaran/spark.fish` | sparklines |
| `joseluisq/gitnow` | git workflow functions |
| `meaningful-ooo/sponge` | clean command history from typos |
| `nickeb96/puffer-fish` | `..` / `...` text expansions |
| `jorgebucaran/fishtape` | TAP test runner |
| `wfxr/forgit` | interactive git with fzf: `glo`, `gso`, `gss`, `gsp`, `gbd`, `gclean`, `grb`, `gbl`, `gct`, `gfu`, `gsq`, `grw`, `grc`, `grh`, `grs`, `gcf`, `gcff` |
| `edc/bass` | use bash functions and scripts from fish (`bass source …`) |
| `Gazorby/fish-abbreviation-tips` | shows a tip when an abbreviation is available |
| `paldepind/projectdo` | context-aware project commands: `b`, `r`, `t` (build / run / test) |

`fzf.fish` supplies the fzf key bindings, so `fzf --fish` is **not** sourced
(the two integrations conflict).

### forgit alias conflicts

The dotfiles already own `ga`, `gd`, `gco`, `gcb`, `gsw` and `gwt`
(`definitions/aliases.toml`). forgit's versions of those six are renamed to
`fga`, `fgd`, `fgco`, `fgcb`, `fgsw`, `fgwt` by
`home/dot_config/fish/conf.d/00-fish-plugin-config.fish` (conf.d loads before
the forgit plugin file). The other forgit abbreviations keep their defaults.

## Aliases: abbreviations and functions

`shells/fish/generated/aliases.fish` (generated from `definitions/aliases.toml`)
emits:

- an `abbr` for short commands (fish expands them inline);
- a `function … --wraps …` for commands longer than 60 characters — e.g. the
  eza aliases `ll`, `la`, `lt` … — so typing them does not expand the whole
  command line;
- the 22 complex POSIX aliases (pipes, variables, `&&`) are ported as fish
  functions in `home/dot_config/fish/functions/`: `reload`, `cdc`, `cdz`,
  `psg`, `topmem`, `topcpu`, `usage`, `dirsize`, `dev`, `work`, `lab`, `infra`,
  `dt`, `lnk`, `glg`, `brewup`, `ruby-fix`, `aptup`, `aptfull`, `aptclean`,
  `dnfclean` (`uuid` is the `uuid` function).

## local.env

`local/local.env` is parsed natively by `__dotfiles_import_local_env`:
`export NAME=VALUE` lines, quotes stripped, no expansion, no Bash subprocess.

## Functions

Autoloaded from `home/dot_config/fish/functions/*.fish` →
`~/.config/fish/functions/*.fish`.

| Function | What it does |
|---|---|
| `extract <archive>` | extract tar.*, zip, 7z, rar, gz, bz2, xz |
| `mkcd <dir>` | create a directory and cd into it |
| `timer <duration> [message]` | countdown then notification (`5s`, `10m`, `1h`, `90`) |
| `notify <message>` | desktop notification (osascript / notify-send) |
| `tempd` | create a temporary directory and cd into it |
| `trash <path>...` | move files to the Trash instead of deleting them |
| `httpstatus <code>` | look up an HTTP status code |
| `nato <text>` | spell text with the NATO phonetic alphabet |
| `rn` | current date, time and calendar |
| `uuid` | UUID v4 |
| `genpass [length]` | random password (default 24 characters, min 8) |
| `gwip` / `gunwip` | quick `--wip-- [skip ci]` commit (no hooks) / undo it |
| `gbda` | delete local branches already merged into the default branch |
| `ports` | show listening TCP ports (lsof / ss) |
| `myip` | show the public IP address |
| `fish_title` | terminal title: running command or abbreviated cwd |
| `fish_command_not_found` | unknown-command hint (brew / apt / dnf / pacman) |

## tmux helpers (zsh + fish)

The tmux lifecycle helpers exist in both shells (zsh: `functions/tmux.zsh`,
`navigation.zsh`, `remote.zsh`; fish: the same names under
`home/dot_config/fish/functions/`).

| Function | What it does |
|---|---|
| `tks` | save the resurrect state, then stop the tmux server |
| `tssh <host> [session]` | ssh, then remote `tmux new-session -A -s main` (or the named session) |
| `mssh <host> [session]` | same over Mosh |
| `tmuxp-init` | copy the default tmuxp workspace to `<project>/.tmuxp.yaml` |
| `tmuxp-save` | freeze the current session layout into `<project>/.tmuxp.yaml` |
| `tmuxp-edit` | edit the current project's `.tmuxp.yaml` |

`tssh`/`mssh` also set the local pane title (`ssh host` / `mosh host`).

## Other shell features

- **Starship** prompt (shared theme resolver), **zoxide** (`cd`), **atuin**,
  **direnv**, **carapace**, **navi**, **yazi** (with `y` cd-on-exit).
- `$SHELL` is exported as the fish binary while inside fish, so tools that
  spawn a shell from it (tmux panes, `$SHELL -c`) use fish too.
- Portable abbreviations generated from `definitions/aliases.toml`.
- `dot` wrapper, tool-init cache (stamp `dotfiles-fish-tool-init-v2`).
