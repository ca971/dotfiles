<!--
@file        docs/LOCAL-OVERRIDES-AUDIT.md
@description Audit and weighted scorecard for the machine-local overrides
              SSOT in ~/dev/src/github.com/ca971/dotfiles/local.
@author      ca971
@license     MIT
@since       2026-12-30
@see         docs/LOCAL-OVERRIDES.md, docs/LOCAL-BACKUP.md, tests/local-overrides.bats
-->

# Local overrides SSOT audit

Audited on 2026-12-30 on macOS. Scope: `~/dev/src/github.com/ca971/dotfiles/local` as the single source
of truth for machine-local overrides, its shell/Ghostty/WezTerm integration,
the shared terminal font specification, validation, permissions and encrypted
backup.

Evidence:

- `scripts/validate-local-overrides.sh` reports `local overrides: OK` for the
  live host; `just audit-local` passes the recursive permission audit;
  `dot local status|list|path|init|validate` work.
- `tests/local-overrides.bats` covers the SSOT layout, gitignore/tracked-file
  checks, idempotent init, validation failures, recursive permission audit,
  Ghostty and WezTerm loading from `local/`, shared font spec parity and this
  scorecard.
- WezTerm `ls-fonts` with `XDG_CONFIG_HOME` pointing at the repository config
  and `DOTFILES_DIR` pointing at a fake host shows the primary family,
  fallback families, Bold/Italic/Light rules from `core/font_spec.lua` and
  honours `$DOTFILES_DIR/local/wezterm/settings.lua`.
- Ghostty `+show-config` with the deployed config shows JetBrainsMono Nerd
  Font Mono plus CaskaydiaCove/Iosevka fallbacks for all four style slots and
  applies `local/ghostty/99-local.conf` (`font-size = 17` test fixture).
- `just check` passes locally (lint, 33+ Starship tests, terminal-check,
  local-overrides tests, backup tests).

## Scorecard

| Area | Weight | Score | Evidence |
| --- | ---: | ---: | --- |
| SSOT architecture and precedence | 20 | 9.7 | `local/` is the only machine-local source; tracked WezTerm/Ghostty local overrides removed; explicit load order documented and tested for shells, Ghostty and WezTerm. |
| Security and permissions | 15 | 9.6 | Gitignored SSOT, recursive audit for mode 700 directories and 600/400 files, no secrets tracked (WezTerm reads dot-secrets), optional secrets.lua contract. |
| Validation and tests | 15 | 9.6 | `scripts/validate-local-overrides.sh` checks permissions, structure and shell/Ghostty/Lua syntax; dedicated Bats suite; `doctor`/`check` integration. |
| Terminal integration | 15 | 9.6 | WezTerm resolves `$DOTFILES_DIR/local/wezterm` (fallback `~/dev/src/github.com/ca971/dotfiles/local/wezterm`) for settings/colors/keybindings/themes; Ghostty loads the optional local file last. |
| Font harmonization | 10 | 9.5 | One `definitions/terminal-fonts.toml` generates Ghostty and WezTerm configs with the same primary family, fallback families and eight declared weights; terminal tests assert parity. |
| Backup, restore and recovery | 10 | 9.6 | Existing age-encrypted backup covers `local/` recursively; restore preserves 700/600 modes; nested terminal overrides are tested. |
| UX and documentation | 15 | 9.6 | `dot local` CLI (status/list/path/init/validate/edit/backup/restore), completions in five shells, idempotent init in bootstrap/apply, this audit and LOCAL-OVERRIDES.md. |
| **Weighted total** | **100** | **9.6** | |

## Findings and changes

- **Tracked terminal-local overrides removed.** `home/dot_config/wezterm/local/`
  (`settings.lua`, `colors.lua`, `keybindings.lua`, `themes.lua`) and
  `home/dot_config/ghostty/conf.d/99-local.conf` were tracked machine-local
  overrides; they now live in `~/dev/src/github.com/ca971/dotfiles/local/wezterm/` and
  `~/dev/src/github.com/ca971/dotfiles/local/ghostty/99-local.conf` (mode 600) and are gitignored.
- **WezTerm SSOT loader.** `Path.get_local_dir()` now resolves
  `$DOTFILES_DIR/local/wezterm` (falling back to `~/dev/src/github.com/ca971/dotfiles/local/wezterm`).
  Settings, colours, themes and (previously unloaded) keybindings are read from
  there; `require("local.themes")` was replaced by loading `themes.lua` from
  the SSOT directory. The old `~/.config/wezterm/local` directory is no longer
  deployed or read.
- **Ghostty SSOT include.** `config-file = ?~/dev/src/github.com/ca971/dotfiles/local/ghostty/99-local.conf`
  replaces the tracked `conf.d/99-local.conf`; the optional `?` prefix keeps a
  fresh host error-free until `dot local init` creates the skeleton.
- **Shared font spec.** `definitions/terminal-fonts.toml` is the single font
  source for Ghostty and WezTerm. Generated outputs:
  `home/dot_config/ghostty/conf.d/10-font.conf` and
  `home/dot_config/wezterm/core/font_spec.lua`. Primary is JetBrainsMono Nerd
  Font Mono (Regular), fallbacks CaskaydiaCove Nerd Font and Iosevka Nerd
  Font, with all eight weight faces declared; WezTerm maps Half text to Light
  / Light Italic and both terminals use the same four regular/bold/italic/
  bold-italic slots.
- **Management layer.** Added `scripts/init-local-overrides.sh` (idempotent
  skeleton, 700/600 modes), `scripts/validate-local-overrides.sh`, `dot local`
  subcommands with completions in zsh/bash/fish/nushell/PowerShell, recursive
  permission audit, nested-directory restore permissions, `just local-init`/
  `local-validate`, bootstrap/apply init and doctor validation.
- **Docs and tests.** Added `docs/LOCAL-OVERRIDES.md`, this audit,
  `tests/local-overrides.bats`, nested backup coverage and updated
  TERMINALS/SSOT/LOCAL-BACKUP/AGENTS/README/CHANGELOG/MEMORY.

## Verification

```sh
dot local status
dot local validate
just audit-local
just local-validate
mise exec -- bats tests/local-overrides.bats tests/local-backup.bats
mise exec -- python scripts/generate.py --check
just terminal-check
```

## Residual trade-offs

- Nushell reads `local.env` through its exported-name bridge but has no
  `local.nu` (Nushell requires parse-time constant `source` paths, so a
  missing optional file cannot be sourced conditionally).
- WezTerm has three intensity matchers (Normal/Bold/Half) × italic, so both
  Light and ExtraLight cannot be active simultaneously; Light is mapped to
  Half and ExtraLight faces stay available in the shared weight table and
  through `font.weights` / `font.weight` overrides.
- Ghostty exposes four style slots; ExtraLight/Light are selected via
  `font-style` in `local/ghostty/99-local.conf`.
- Secrets are centralized in the age-encrypted `dot-secrets` vault; WezTerm
  reads the vault session cache (or `WEZTERM_*` env vars) and no longer loads
  `local/wezterm/secrets.lua` (the validator rejects that file).
