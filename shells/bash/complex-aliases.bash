# shellcheck shell=bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        shells/bash/complex-aliases.bash
# @description Complex aliases from definitions/aliases.toml ported to Bash
#              as functions (POSIX syntax, pipes, variables).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         definitions/aliases.toml, shells/bash/generated/aliases.bash
# ═══════════════════════════════════════════════════════════════════════════

if [[ -n "${_DOTFILES_BASH_COMPLEX_ALIASES_LOADED:-}" ]]; then
  return 0
fi
_DOTFILES_BASH_COMPLEX_ALIASES_LOADED=1

# --- general ---
reload() { exec "${SHELL:-bash}" -l; }

# --- navigation ---
cdc() { cd "${XDG_CONFIG_HOME:-$HOME/.config}" || return; }
cdz() { cd "${DOTFILES_DIR:-$HOME/dev/src/github.com/ca971/dotfiles}" || return; }

# --- system ---
psg() { ps aux | grep -v grep | grep -i -- "$@"; }
topmem() { ps aux --sort=-%mem | head -20; }
topcpu() { ps aux --sort=-%cpu | head -20; }
usage() { df -h --total 2>/dev/null || df -h; }

# --- encoding ---
uuid() { python3 -c 'import uuid; print(uuid.uuid4())'; }

# --- misc ---
dirsize() { du -sh . 2>/dev/null; }

# --- dev ---
dev() { cd "${DEV_HOME}" || return; }
work() { cd "${DEV_HOME}/projects/work" || return; }
lab() { cd "${DEV_HOME}/lab" || return; }
infra() { cd "${DEV_HOME}/infra" || return; }
dt() { cd "${DEV_HOME:-$HOME/dev}/src/github.com/ca971/dotfiles" || return; }

# --- eza ---
lnk() { eza --icons=auto --color=auto -la --header --time-style=relative "$@" | rg '\->'; }

# --- git ---
glg() { git log --graph --pretty=format:'%C(auto)%h%d %s %C(dim)(%ar) %C(blue)<%an>%Creset' --all "$@"; }

# --- brew / mise / apt / dnf ---
brewup() { brew update && brew upgrade && brew cleanup --prune=7; }
ruby-fix() { mise uninstall ruby@latest && mise install ruby@latest; }
aptup() { sudo apt update && sudo apt upgrade -y; }
aptfull() { sudo apt update && sudo apt full-upgrade -y; }
aptclean() { sudo apt autoremove -y && sudo apt autoclean; }
dnfclean() { sudo dnf clean all && sudo dnf autoremove -y; }
