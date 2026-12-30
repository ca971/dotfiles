# Starship

The Starship prompt is shared by zsh, Bash, Fish, Nushell and PowerShell.
Its theme selection and theme content have separate contracts so changing a
shell does not silently change the prompt.

## One theme resolver

[`themes/starship-selector.sh`](../themes/starship-selector.sh) is the only
place that decides `STARSHIP_CONFIG`. Bash and zsh source it. Fish, Nushell
and PowerShell call it with `--print-theme` and `--print-config`; the selector
is also the only place that reads a manual override and the only place that
resolves a rendered powerline variant. Bash and zsh source it before tool init
and again after machine-local overrides. Fish and PowerShell call it after
their local override file; Nushell calls it in `env.nu`. In every case a late
override cannot leave the variables out of sync.

Precedence:

1. `DOTFILES_STARSHIP_THEME` — an explicit allowlisted choice:
   `powerline`, `minimal` or `nerd`. Anything else is ignored with a warning.
2. `DOTFILES_STARSHIP_CONTEXT` — optional deterministic context override for
   tests and debugging: `workstation` maps to powerline; `ssh`, `container`
   and `freebsd` map to minimal; `k8s`, `vm` and `proxmox` map to nerd.
3. Automatic context detection: Proxmox and Kubernetes (`/etc/pve`, the
   service-account token, `PROXMOX_HOST`, `K8S_NODE`), virtual machines (DMI
   product name or `systemd-detect-virt`), SSH, container markers, OPNsense
   and FreeBSD. The fallback is **powerline**.

`STARSHIP_CONFIG` and `STARSHIP_THEME` are both outputs of the resolver and
always agree. `STARSHIP_THEME` is **not** an input anymore: a value inherited
from a parent shell must not pin the theme and defeat context detection.
Use `DOTFILES_STARSHIP_THEME` for an override; `dot theme <name>` sets it for
the current and child shells. The resolver never trusts the theme name as a
path fragment without the allowlist.

The old deployed copies of the selector
(`home/themes/starship-selector.sh` and `.zsh`) were removed. The zsh wrapper
was only a source shim; zsh now sources the repository resolver directly.

## Theme contract

All three themes are intentionally different in density, not in correctness:

| Theme | Audience | Layout highlights |
| --- | --- | --- |
| [powerline](../themes/starship-powerline.toml) | Default workstation | Powerline segments, OS/shell, directory, git branch/state/status, Docker/Kubernetes/Nix, languages, duration/jobs; right prompt: status, battery, time |
| [minimal](../themes/starship-minimal.toml) | SSH and containers | Compact text prompt, directory, git, core language runtimes, Docker/Kubernetes/Nix; right prompt: status, duration |
| [nerd](../themes/starship-nerd.toml) | Hosts and operators | Three-line Nerd Blocks prompt: OS/shell/identity/directory/git blocks with git metrics, IP/shell level/sudo; cloud, container, mise/direnv, Helm, Nix, AWS, twelve languages and resources; right prompt: status, time, battery. See [the nerd audit](STARSHIP-NERD-AUDIT.md). |

Shared invariants, checked by `scripts/validate-starship.py`:

- `$shell` is present in every format and its label is text: `zsh`, `bash`,
  `fish`, `nu`, `pwsh`. Icons may prefix it in nerd, but the name is visible.
- `right_format` carries failure status; command durations and context are
  only shown when useful. `$status` is in the right prompt for all themes.
- `command_timeout = 800` and `scan_timeout = 30`, so a slow repository cannot
  freeze the prompt for five seconds. Git submodule scanning is disabled.
- `username.show_always = false` and `hostname.ssh_only = true`; `$localip`
  remains SSH-only. The prompt no longer broadcasts identity in local sessions.
- No prompt module token appears twice. The duplicated `$nix_shell` was
  removed, and nerd's configured-but-unused `$os` is now part of its format.
- The OS logo is resolved at runtime by Starship (`os_info::get()`), so it
  follows the platform where the dotfiles are deployed: Apple on macOS,
  Windows on Windows, FreeBSD on FreeBSD, OpenBSD/NetBSD on the BSDs and the
  distribution logo on Linux/WSL (Tux for generic Linux). Powerline and nerd
  both define the full Nerd Font `[os.symbols]` table (46 OSes, including
  OpenBSD, NetBSD, DragonFly, HardenedBSD, MidnightBSD, illumos, AlmaLinux,
  AOSC, CachyOS, Elementary, Kali, KDE Neon, Nobara, openSUSE, Redox, Solus,
  SUSE, Zorin and AIX); `scripts/validate-starship.py` enforces the
  supported-platform glyphs and `tests/starship.bats` checks the rendered
  logo against the running platform. On WSL the selector renders a `-wsl`
  variant where `[os]` is disabled and `[custom.os]` prints the Windows logo
  (U+F17A) instead of the distribution logo; non-WSL hosts keep the native
  `os` module. WSL is auto-detected from `WSL_DISTRO_NAME` or the kernel
  version string; `DOTFILES_STARSHIP_WSL=1` forces it and `=0` disables it
  (used by tests on the WSL CI runner).
- `$python` includes `$virtualenv`; powerline has `$git_state`; nerd enables
  `$git_metrics` (added/deleted lines) and has Lua and Ruby modules like
  powerline. `$package` is forbidden in nerd because it printed the
  placeholder `v0.0.0` from the repository `pyproject.toml`.
- Powerline spacing is explicit at module boundaries: every module format
  that can start a segment begins with a space (shell, directory, git_branch,
  the language modules, username/hostname, docker_context, kubernetes,
  nix_shell, custom.tmux, status, battery, os); the shell and directory
  formats end with a space and each optional group ends with a styled space
  before the cap.
- The directory block (username/hostname/directory) is green and the git
  block is blue; the docker/kubernetes/nix/tmux, language and duration groups
  stay on the peach background. Every divider and the closing cap use
  `fg:prev_bg` (Starship's "previous item background"), so they always take
  the colour of the block that actually precedes them: green after the
  directory, blue after git, peach after the optional groups. A conditional
  group `([](bg:blue fg:prev_bg)$git_branch$git_state$git_status[ ](bg:blue))`
  only draws the divider when its group renders; the directory block always
  exists, so its cap is always drawn and no separator can be orphaned.

The three TOML files are still plain edit-friendly files rather than output
of a template generator (Starship has no config include). The validator and
the render tests are the guard rails against drift. The powerline file carries
twelve complete palette blocks (four Catppuccin flavours, Tokyo Night, six
contrasting schemes: Gruvbox Material, Nord, Rosé Pine, Kanagawa, Everforest
and Solarized Osaka, and `nvim_statusline` from the Neovim statusline) plus
the default slant glyphs; non-default variants are
derived by the renderer rather than checked in. The palette blocks shared with minimal and nerd are
still duplicated by necessity of the format; changing those colours touches
all three files and rerun the validator.

## Powerline and nerd palette and separator

The powerline and nerd themes can be recoloured and their segment glyphs
changed without editing the repository file. Both options are allowlisted;
an invalid value is ignored with a warning (like `DOTFILES_STARSHIP_THEME`)
and the default stays in effect. Rendered variants live in
`${XDG_STATE_HOME:-~/.local/state}/dotfiles/starship/<theme>-<palette>-<separator>[-wsl].toml`
and are rebuilt when the theme or renderer changes. The minimal theme has no
palette/separator options. The `dot theme` wrappers expose the same options for
both themes in zsh, bash, fish and nushell:

```sh
dot theme nerd tokyonight round       # theme + palette + separator
dot theme palette nvim_statusline     # change the palette of the current theme
dot theme separator round             # change the separator of the current theme
dot theme powerline                   # switch theme, keeping the saved options
```

| Variable | Values | Default |
| --- | --- | --- |
| `DOTFILES_STARSHIP_PALETTE` | `catppuccin_mocha`, `catppuccin_macchiato`, `catppuccin_frappe`, `catppuccin_latte`, `tokyonight`, `gruvbox_material`, `nord`, `rose_pine`, `kanagawa`, `everforest`, `solarized_osaka`, `nvim_statusline` | `catppuccin_mocha` |
| `DOTFILES_STARSHIP_SEPARATOR` | `slant`, `powerline`, `round` | `slant` |

The four Catppuccin flavours share the same hue family (only
`catppuccin_latte` is light), and Tokyo Night is another pastel-on-dark
scheme, so those five look close. For a clearly different look pick
`gruvbox_material` (warm), `nord` (blue-grey), `rose_pine` (mauve),
`kanagawa` (indigo), `everforest` (green) or `solarized_osaka` (teal).
Their colours come from the matching Ghostty palettes
(`home/dot_config/ghostty/theme/palettes/`). `nvim_statusline` is anchored
on the Neovim normal-mode statusline: `#79A3F7` on `#16161D` (mode
section), `#79A3F7` on `#3A4362` (branch section) and `#A8B2D6` on
`#16161D` (file section). Every other key is a tint or shade of those
four colours (a blue/grey ramp): blue `#79A3F7` for the os/git blocks,
peach `#fab387` for the shell block (the palette's `lavender` key drives
`[shell]` and the separator after `$os`), `#BCC6E2` (peach key) for the
tool groups, and derived `#90AAE6` (green key) for the directory, with
`#16161D` as the block foreground.

The separator value selects the whole glyph set (left cap, segment divider,
right cap):

| Value | Left cap | Divider | Right cap |
| --- | --- | --- | --- |
| `slant` (default) | `` U+E0B6 | `` U+E0BC | `` U+E0B4 |
| `powerline` | `` U+E0B6 | `` U+E0B0 | `` U+E0B4 |
| `round` | `` U+E0B6 | `` U+E0B4 | `` U+E0B4 |

The divider is the style's *hard* transition glyph, the one drawn over the
next segment's background (`fg:<previous> bg:<next>`). `` U+E0B1 and ``
U+E0B5 are the *soft* glyphs of the same styles: they are meant to be drawn
on a single background (`fg` only) and leave the cell mostly in the next
colour, which looks like a gap when used as a colour transition.

`dot theme palette NAME`, `dot theme separator NAME` and `dot theme powerline
[palette] [separator]` persist the choice in
`${XDG_CONFIG_HOME:-~/.config}/dotfiles/starship-theme.conf` (`theme=`,
`palette=`, `separator=`); the selector reads it at every shell start, so the
selection survives closing the terminal. Environment variables still take
precedence, and invalid values are rejected without touching the file.

Set them like the theme override, for example in your machine-local
environment or for one shell:

```sh
export DOTFILES_STARSHIP_PALETTE=tokyonight
export DOTFILES_STARSHIP_SEPARATOR=round
```

Or from the shell wrapper, for the current shell and its children:

```sh
dot theme powerline tokyonight round   # theme + palette + separator
dot theme palette tokyonight          # change the palette only
dot theme separator round              # change the separator only
dot theme palette                      # show the current palette + choices
dot theme separator                    # show the current separator + choices
```

`dot theme powerline` alone keeps the palette/separator already selected
through the environment. The wrapper resolves through the selector, so the
rendered variant is used instead of the checked-in default theme file.

The options apply to the powerline theme only; minimal and nerd ignore them.
With the defaults, `STARSHIP_CONFIG` remains
[themes/starship-powerline.toml](../themes/starship-powerline.toml) and the
rendered prompt is byte-identical to the checked-in theme.

Every palette block defines the same 26 colour names as `catppuccin_mocha`.

The palette blocks contain colours only: the `format`, every module `format`
and every `style` are written once and reference palette colour names
(`green`, `blue`, `peach`, `lavender`, `subtext1`, `base`, ...) or
Starship's `prev_bg`. Switching `DOTFILES_STARSHIP_PALETTE` therefore changes
the colours and nothing else: `scripts/validate-starship.py` rejects any
hardcoded `#rrggbb` or unknown colour name outside the `[palettes.*]`
blocks, and the Bats suite renders all twelve palettes and asserts the
visible prompt is identical while the block backgrounds and the closing cap
follow the selected palette.
The Tokyo Night block maps the Night palette onto those names (`base`
`#1a1b26`, `surface0` `#292e42`, `blue` `#7aa2f7`, `mauve` `#bb9af7`, `peach`
`#ff9e64`, `green` `#9ece6a`, `teal` `#73daca`, `red` `#f7768e`, `lavender`
`#9d7cd8`, `subtext1` `#a9b1d6`).

Starship reads a palette name from the config file, not from the environment.
When a non-default palette or separator is selected, the selector runs
[themes/starship-render.sh](../themes/starship-render.sh), which rewrites the
`palette =` line and the three default glyphs of
[themes/starship-powerline.toml](../themes/starship-powerline.toml) into

```text
${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/starship/powerline-<palette>-<separator>.toml
```

and sets `STARSHIP_CONFIG` to that file. The render is a small POSIX `sh` +
`awk` step; the selector skips it when the variant is newer than the theme and
the renderer. Nothing is written into the repository, and the variant is
keyed by palette and separator so switching options never mixes files. The
renderer can also be run by hand:

```sh
sh themes/starship-render.sh --palette tokyonight --separator round
```

`--print-config` always prints the resolved config, including a rendered
variant; that is what Fish, Nushell and PowerShell use. `--print-palette` and
`--print-separator` expose the resolved option values.

## Shell module

`STARSHIP_SHELL` is set by `starship init` for Bash/zsh/Fish/PowerShell and by
the Nushell environment (`"nu"`). The `[shell]` module is explicitly enabled
in all themes. Its indicator includes the shell name, so switching from zsh
to Bash, Fish, Nushell or PowerShell is visible without decoding a Nerd Font
glyph. The nerd theme prefixes the label with a Nerd Fonts v3.0.0-safe icon
(`md-console` zsh, `md-bash` bash, `md-fish` fish, `dev-terminal` nu,
`md-powershell` pwsh); the previous `md-alpha_*_box` glyphs looked like
missing-character boxes and are rejected by the validator. The nerd theme's
read-only padlock uses `bg:green fg:base`, so the directory block keeps its
green background and its closing cap stays green on read-only paths such as
`/nix/store`. Ghostty and WezTerm default to `JetBrainsMono Nerd Font Mono`
(Nerd Fonts v3.5.1, cask `font-jetbrains-mono-nerd-font`); CaskaydiaCove and
Iosevka Nerd Font 3.5.1 are installed as alternatives, and all three cover
every glyph of the nerd theme.

```sh
dot theme powerline    # force a theme for this shell and its children
starship-explain       # inspect which modules are active
starship-timings       # inspect module timing in the current shell
```

## Validation

```sh
python3 scripts/validate-starship.py
MISE_LOCKED=1 mise exec -- bats tests/starship.bats
```

The Bats suite checks the resolver precedence and allowlist, removed selector
duplicates, module/privacy/timeout invariants, rendered shell labels and
failure status for every theme and shell, the tmux zoom indicator, and the
`STARSHIP_THEME` / `STARSHIP_CONFIG` pair in Bash, zsh, Fish, Nushell and
PowerShell. It also checks that the default powerline path is unchanged, that
each powerline and nerd palette and separator variant is rendered into XDG
state with the right palette and glyphs, that invalid option values warn and
fall back, that a rendered variant reaches every shell, that the
`nvim_statusline` shell block is peach `#fab387` in both themes, that WSL
variants render the Windows logo through `custom.os`, that nerd uses safe
shell icons and no placeholder `v0.0.0`, and that the nerd audit scorecard
reaches 9.5/10. The validator checks that the twelve powerline and nerd
palette blocks each define the same 26 hex colours, that nerd matches the
powerline palettes, that the default format uses the slant glyphs, the OS
platform glyphs, the safe shell icon allowlist, and the nerd power-user
contract (required modules, no `$package`).

## tmux indicator

Every theme includes `$custom` for the custom `tmux` module. The module is gated by
`test -n "$TMUX"` and runs
[scripts/starship-tmux.sh](../scripts/starship-tmux.sh), which reads
`#{window_zoomed_flag}` for the current `TMUX_PANE` and prints ` tmux`
normally or `󰍉 tmux` when the pane is zoomed. The tmux window list uses the
same magnifier (`󰍉`) instead of the old `⤢` zoom badge. Without `$TMUX`, the
module produces no output. In nerd, `$custom` sits next to `$os` in the blue
OS block; the WSL variant adds `[custom.os]` there as well, so tmux and the
Windows logo share the same block.

## Migration note

If a local override still sets `STARSHIP_THEME`, rename it to
`DOTFILES_STARSHIP_THEME`; the old variable is now a derived output. Existing
`local.env` and `local.zsh` values may therefore disagree until migrated.
The default with no valid override is powerline on a workstation and the
context-detected theme elsewhere. `STARSHIP_CONFIG` is no longer exported by
`definitions/env.toml`; the resolver owns it in every shell.
