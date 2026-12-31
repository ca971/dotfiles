#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/init-local-overrides.sh
# @description Create the machine-local override SSOT skeleton in local/
#              (shell hooks, Ghostty, WezTerm). Idempotent: existing files
#              are never overwritten; directories are mode 700 and files 600.
# @author      ca971
# @license     MIT
# @since       2026-12-30
# @see         docs/LOCAL-OVERRIDES.md, scripts/validate-local-overrides.sh
# ═══════════════════════════════════════════════════════════════════════════

set -eu

repo_dir=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
local_dir="${LOCAL_OVERRIDES_DIR:-${DOTFILES_DIR:-$repo_dir}/local}"

umask 077

created=0

ensure_dir() {
  dir=$1
  if [ ! -d "$dir" ]; then
    mkdir -p "$dir"
    printf '  + %s/\n' "$dir"
    created=$((created + 1))
  fi
  chmod 700 "$dir"
}

create_file() {
  target=$1
  if [ -e "$target" ]; then
    return 0
  fi
  cat >"$target"
  chmod 600 "$target"
  printf '  + %s\n' "$target"
  created=$((created + 1))
}

ensure_dir "$local_dir"
ensure_dir "$local_dir/ghostty"
ensure_dir "$local_dir/wezterm"

create_file "$local_dir/local.env" <<'EOT'
# Machine-local environment overrides (SSOT: ~/dev/src/github.com/ca971/dotfiles/local).
# Sourced early by zsh, bash, fish, PowerShell and Nushell (exported names).
# Use `export NAME="value"` lines; never commit secrets (use dot-secrets).
# See docs/LOCAL-OVERRIDES.md.
EOT

create_file "$local_dir/local.zsh" <<'EOT'
# Machine-local zsh overrides (SSOT: ~/dev/src/github.com/ca971/dotfiles/local).
# Sourced late from ~/.config/zsh/.zshrc; functions and aliases belong here.
EOT

create_file "$local_dir/local.bash" <<'EOT'
# Machine-local bash overrides (SSOT: ~/dev/src/github.com/ca971/dotfiles/local).
# Sourced late from ~/.bashrc.
EOT

create_file "$local_dir/local.fish" <<'EOT'
# Machine-local fish overrides (SSOT: ~/dev/src/github.com/ca971/dotfiles/local).
# Sourced late from ~/.config/fish/config.fish.
EOT

create_file "$local_dir/local.ps1" <<'EOT'
# Machine-local PowerShell overrides (SSOT: ~/dev/src/github.com/ca971/dotfiles/local).
# Dot-sourced late from the PowerShell profile.
EOT

create_file "$local_dir/ghostty/99-local.conf" <<'EOT'
# Machine-local Ghostty overrides (SSOT: ~/dev/src/github.com/ca971/dotfiles/local/ghostty).
# Loaded last through: config-file = ?~/dev/src/github.com/ca971/dotfiles/local/ghostty/99-local.conf
# Examples:
#   font-size = 16
#   font-style = ExtraLight
#   command = /usr/bin/zsh
EOT

create_file "$local_dir/wezterm/settings.lua" <<'EOT'
-- Machine-local WezTerm settings overrides (SSOT: ~/dev/src/github.com/ca971/dotfiles/local/wezterm).
-- Deep-merged over core/settings.lua defaults.
return {}
EOT

create_file "$local_dir/wezterm/colors.lua" <<'EOT'
-- Machine-local WezTerm colour overrides (SSOT: ~/dev/src/github.com/ca971/dotfiles/local/wezterm).
-- Keys are colour getter names, e.g. ["ui.split"] = "#7aa2f7".
return {}
EOT

create_file "$local_dir/wezterm/keybindings.lua" <<'EOT'
-- Machine-local WezTerm key binding overrides (SSOT: ~/dev/src/github.com/ca971/dotfiles/local/wezterm).
-- Optional keys: leader, bindings, key_tables (see docs/LOCAL-OVERRIDES.md).
return {}
EOT

create_file "$local_dir/wezterm/themes.lua" <<'EOT'
-- Machine-local WezTerm custom themes (SSOT: ~/dev/src/github.com/ca971/dotfiles/local/wezterm).
-- Map of theme name -> palette table.
return {}
EOT

create_file "$local_dir/README.md" <<'EOT'
# Machine-local overrides (SSOT)

This directory is the single source of truth for machine-local overrides on
this host. It is gitignored, mode 700, and every file is mode 600.

- `local.env`, `local.zsh`, `local.bash`, `local.fish`, `local.ps1`: shell overrides
- `ghostty/99-local.conf`: Ghostty overrides loaded last
- `wezterm/{settings,colors,keybindings,themes}.lua`: WezTerm overrides

See `docs/LOCAL-OVERRIDES.md`, `dot local status|validate|backup` and
`docs/LOCAL-BACKUP.md`.
EOT

printf 'local overrides ready: %s (%s new entries)\n' "$local_dir" "$created"
