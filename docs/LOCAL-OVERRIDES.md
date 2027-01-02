<!--
@file        docs/LOCAL-OVERRIDES.md
@description Single source of truth for machine-local overrides in
              ~/dev/src/github.com/ca971/dotfiles/local: layout, load order, terminals, validation,
              backup and security contract.
@author      ca971
@license     MIT
@since       2026-12-30
@see         docs/LOCAL-BACKUP.md, docs/LOCAL-OVERRIDES-AUDIT.md, docs/TERMINALS.md
-->

# Machine-local overrides (SSOT)

`~/dev/src/github.com/ca971/dotfiles/local/` is the **single source of truth** for machine-local
parameters and overrides on a host. It is gitignored, mode `700`, and every
file in it is mode `600`. Nothing machine-specific is tracked in the
repository: Ghostty's old `conf.d/99-local.conf` and WezTerm's old tracked
`~/.config/wezterm/local/*.lua` overrides were removed and now live here.

Tracked defaults stay in the repository. They are generated from
`definitions/` (for example `definitions/terminal-fonts.toml` drives both
Ghostty and WezTerm fonts) and can always be overridden per host in `local/`.

```text
definitions/*.toml ──> scripts/generate.py ──> tracked defaults (shells, Ghostty, WezTerm)
~/dev/src/github.com/ca971/dotfiles/local/  ──> machine-local overrides (gitignored, highest priority)
```

## Layout

| Path | Loaded by | Purpose |
| --- | --- | --- |
| `local.env` | zsh, bash, fish, PowerShell, Nushell (exported names) | Shared environment overrides; sourced early. |
| `local.zsh` | `~/.config/zsh/.zshrc` (late) | Machine-local zsh functions and aliases. |
| `local.bash` | `~/.bashrc` (late) | Machine-local bash overrides. |
| `local.fish` | `~/.config/fish/config.fish` (late) | Machine-local fish overrides. |
| `local.ps1` | PowerShell profile (late) | Machine-local PowerShell overrides. |
| `ghostty/99-local.conf` | Ghostty, last include | Ghostty overrides (font, window, shell…). Optional: missing file is fine. |
| `wezterm/settings.lua` | WezTerm `Settings.apply_local_overrides()` | Deep-merged over `core/settings.lua`. |
| `wezterm/colors.lua` | WezTerm `Colors.apply_overrides()` | Colour getter overrides, e.g. `["ui.split"] = "#7aa2f7"`. |
| `wezterm/keybindings.lua` | WezTerm `core/init.lua` | Optional `leader`, `bindings`, `key_tables`. |
| `wezterm/themes.lua` | WezTerm `ThemeEngine.load()` | Custom theme palettes by name. |
| `README.md` | humans | Reminder of this layout; created by `dot local init`. |

The directory is created without clobbering existing files by
`scripts/init-local-overrides.sh` (`dot local init`). It is also invoked
idempotently by `bootstrap.sh` and `just apply`. On hosts upgrading from the
old tracked overrides, the chezmoi run-onchange script
`home/run_onchange_after_migrate-legacy-local-overrides.sh.tmpl` moves
`~/.config/wezterm/local/*` and `~/.config/ghostty/conf.d/99-local.conf` into
`local/` without overwriting existing SSOT files, then removes the legacy
duplicates.

## Load order and precedence

- **Shells**: generated environment → vault (`dot-secrets`) → `local.env` →
  interactive rc → `local.zsh` / `local.bash` / `local.fish` / `local.ps1`.
  `local/` is the highest-priority environment source. Secrets belong in the
  encrypted vault, not here.
- **Ghostty**: `~/.config/ghostty/config` includes `conf.d/` modules in order,
  then `config-file = ?~/dev/src/github.com/ca971/dotfiles/local/ghostty/99-local.conf`. The `?` makes
  the include optional; the file is loaded last so it wins over every module.
  Do not add a `theme =` line while the generated palette exists.
- **WezTerm**: `wezterm.lua` → `core/` defaults → platform overrides →
  `local/wezterm/settings.lua` → colours → themes/keybindings. The local
  directory is resolved by `lib/path.lua` as
  `$DOTFILES_DIR/local/wezterm` (falling back to
  `~/dev/src/github.com/ca971/dotfiles/local/wezterm`). `~/.config/wezterm/local/` is no longer read.

## Terminals and fonts

Both terminals share one font specification, `definitions/terminal-fonts.toml`:

- primary family: **JetBrainsMono Nerd Font Mono**, regular weight by default;
- fallback families: **CaskaydiaCove Nerd Font** and **Iosevka Nerd Font**;
- declared weight faces: `extralight`, `extralight_italic`, `light`,
  `light_italic`, `regular`, `bold`, `italic`, `bold_italic`.

`scripts/generate.py` compiles it to `home/dot_config/ghostty/conf.d/10-font.conf`
and `home/dot_config/wezterm/core/font_spec.lua`. Ghostty uses its four style
slots (regular/bold/italic/bold-italic); WezTerm additionally maps `Half`
(dim) text to the Light faces. ExtraLight faces stay available through the
weight table / local overrides. `just terminal-check` and `tests/` verify that
both terminals consume the same specification.

Override fonts for one host in `local/`, for example:

```conf
# local/ghostty/99-local.conf
font-size = 16
font-style = ExtraLight
```

```lua
-- local/wezterm/settings.lua
return {
  font = {
    size = 16.0,
    weight = "Regular",
    fallback_families = { "CaskaydiaCove Nerd Font", "Iosevka Nerd Font" },
  },
}
```

## Management CLI

```sh
dot local status          # SSOT path, file count, permissions, entries
dot local list            # list override files (relative paths)
dot local path [file]     # print the SSOT directory or one file path
dot local init            # create the skeleton; never overwrites
dot local validate        # permissions, structure and syntax checks
dot local edit [file]     # open a local override in $EDITOR
dot local backup          # encrypted backup (bin/backup-local-overrides.sh)
dot local restore --drill # verify the newest backup
```

`just local-init`, `just local-validate`, `just audit-local`,
`just backup-local`, `just restore-local` and `just restore-local-drill`
provide the same operations from the repository.

## Security and permissions

- `local/` and all its subdirectories must be mode `700`; every file mode
  `600` or `400`. `scripts/audit-local-permissions.sh` checks the tree
  recursively and runs in `just doctor`.
- Never commit machine-local overrides, secrets, tokens or private keys.
  `.gitignore` excludes `local/`, `home/dot_config/wezterm/local/` and
  `home/dot_config/ghostty/conf.d/99-local.conf`.
- Secrets never live in `local/`: WezTerm reads the `dot-secrets` session cache
  and `WEZTERM_*` environment variables. A `local/wezterm/secrets.lua` file is
  rejected by the validator; use `dot-secrets` instead.

## Validation and tests

```sh
just local-validate                 # or: sh scripts/validate-local-overrides.sh
just audit-local                    # recursive permission audit
mise exec -- bats tests/local-overrides.bats
```

The validator checks the recursive permissions, shell syntax (`sh -n`,
`zsh -n`, `bash -n`, `fish --no-execute`, PowerShell parser), Ghostty
`+validate-config` on `local/ghostty/99-local.conf` and `luac -p` on
`local/wezterm/*.lua` when the tools are available.

## Backup and recovery

Everything under `local/` (recursively) is covered by the age-encrypted backup
documented in [LOCAL-BACKUP.md](LOCAL-BACKUP.md). Restored directories are
mode `700` and files mode `600`. Run `just backup-local` after changing any
local override and `just restore-local-drill` to verify the newest pCloud run.

## Audit

The weighted scorecard, evidence, findings and residual trade-offs are in
[LOCAL-OVERRIDES-AUDIT.md](LOCAL-OVERRIDES-AUDIT.md) (9.6/10).
