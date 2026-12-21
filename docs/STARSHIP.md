# Starship

The Starship prompt is shared by zsh, Bash, Fish, Nushell and PowerShell.
Its theme selection and theme content have separate contracts so changing a
shell does not silently change the prompt.

## One theme resolver

[`themes/starship-selector.sh`](../themes/starship-selector.sh) is the only
place that decides `STARSHIP_CONFIG`. Bash and zsh source it. Fish, Nushell
and PowerShell call it with `--print-theme`, then derive the path from
`DOTFILES_DIR`; the selector is also the only place that reads a manual
override. Bash and zsh source it before tool init and again after
machine-local overrides. Fish and PowerShell call it after their local
override file; Nushell calls it in `env.nu`. In every case a late override
cannot leave the variables out of sync.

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
| [nerd](../themes/starship-nerd.toml) | Hosts and operators | OS, shell, SSH-only IP, shell level, directory, git commit/state/status, package, languages, memory; right prompt: status, time, battery |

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
- `$python` includes `$virtualenv`, powerline has `$git_state`, and nerd has
  Lua and Ruby modules like powerline. The disabled `git_metrics` was removed
  from the nerd format instead of being left as dead configuration.
- Powerline spacing is explicit at module boundaries: `git_status` has a
  leading space inside its conditional status group, Lua has a conditional
  leading space, and `custom.tmux` has no trailing padding before the
  Powerline separator.

The three TOML files are still plain edit-friendly files rather than output
of a template generator (Starship has no config include). The validator and
the render tests are the guard rails against drift. The shared palette is
duplicated by necessity of the format; changing a palette must currently
touch all three files and rerun the validator.

## Shell module

`STARSHIP_SHELL` is set by `starship init` for Bash/zsh/Fish/PowerShell and by
the Nushell environment (`"nu"`). The `[shell]` module is explicitly enabled
in all themes. Its indicator now includes the shell name, so switching from
zsh to Bash, Fish, Nushell or PowerShell is visible without decoding a Nerd
Font glyph:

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
PowerShell.

## tmux indicator

Every theme includes `$custom` for the custom `tmux` module. The module is gated by
`test -n "$TMUX"` and runs
[scripts/starship-tmux.sh](../scripts/starship-tmux.sh), which reads
`#{window_zoomed_flag}` for the current `TMUX_PANE` and prints ` tmux`
normally or `󰍉 tmux` when the pane is zoomed. The tmux window list uses the
same magnifier (`󰍉`) instead of the old `⤢` zoom badge. Without `$TMUX`, the
module produces no output.

## Migration note

If a local override still sets `STARSHIP_THEME`, rename it to
`DOTFILES_STARSHIP_THEME`; the old variable is now a derived output. Existing
`local.env` and `local.zsh` values may therefore disagree until migrated.
The default with no valid override is powerline on a workstation and the
context-detected theme elsewhere. `STARSHIP_CONFIG` is no longer exported by
`definitions/env.toml`; the resolver owns it in every shell.
