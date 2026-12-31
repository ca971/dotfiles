#!/usr/bin/env bash
# shellcheck disable=SC1090
# ═══════════════════════════════════════════════════════════════════════════
# @file        shells/bash/.bashrc
# @description Bash interactive shell configuration that delegates to the
#              shared Bash tree.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         shells/shared/env.sh
# ═══════════════════════════════════════════════════════════════════════════

[[ $- != *i* ]] && return

export DOTFILES_DIR="${DOTFILES_DIR:-${HOME}/dev/src/github.com/ca971/dotfiles}"

# ── Shared environment + PATH ────────────────────────────────────────────────
[[ -f "${DOTFILES_DIR}/shells/shared/env.sh" ]] && source "${DOTFILES_DIR}/shells/shared/env.sh"
[[ -f "${DOTFILES_DIR}/shells/shared/path.sh" ]] && source "${DOTFILES_DIR}/shells/shared/path.sh"
declare -F _dotfiles_path_rebuild > /dev/null && _dotfiles_path_rebuild

# ── dot-secrets wrapper: reload the vault into this shell after unlock ────────
dot-secrets() {
    DOTFILES_SECRETS_AUTOEXPORT=1 command dot-secrets "$@"
    local rc=$?
    if ((rc == 0)) && [[ "${1:-}" == unlock || "${1:-}" == edit ]]; then
        eval "$(command dot-secrets export --shell bash 2>/dev/null)"
        printf 'dot-secrets: loaded into this shell\n' >&2
    fi
    return $rc
}

# ── Bash-specific options ────────────────────────────────────────────────────
shopt -s histappend cmdhist checkwinsize expand_aliases dotglob
(( BASH_VERSINFO[0] >= 4 )) && shopt -s globstar
shopt -s nocaseglob cdspell dirspell autocd direxpand 2> /dev/null
stty -ixon 2> /dev/null

# ── Bash-specific history ────────────────────────────────────────────────────
export HISTFILE="${XDG_STATE_HOME:-${HOME}/.local/state}/bash/history"
export HISTSIZE=100000 HISTFILESIZE=100000
export HISTCONTROL=ignoreboth:erasedups
export HISTTIMEFORMAT="%Y-%m-%d %H:%M:%S  "
mkdir -p "$(dirname "$HISTFILE")" 2> /dev/null

# ── Starship theme ───────────────────────────────────────────────────────────
[[ -f "${DOTFILES_DIR}/themes/starship-selector.sh" ]] \
    && source "${DOTFILES_DIR}/themes/starship-selector.sh"

# ── Portable aliases generated from definitions/aliases.toml ─────────────────
[[ -f "${DOTFILES_DIR}/shells/bash/generated/aliases.bash" ]] \
    && source "${DOTFILES_DIR}/shells/bash/generated/aliases.bash"

# ── Complex aliases from definitions/aliases.toml (Bash functions) ───────────
[[ -f "${DOTFILES_DIR}/shells/bash/complex-aliases.bash" ]] \
    && source "${DOTFILES_DIR}/shells/bash/complex-aliases.bash"

# ── Starship (direct init — avoid shellcheck directive issue) ────────────────
if command -v starship &> /dev/null; then
    eval "$(starship init bash 2> /dev/null | sed 's/shellcheck shell=bash//')"
fi

# ── Tool inits (shared dispatcher — WITHOUT starship) ───────────────────────
if [[ -f "${DOTFILES_DIR}/shells/shared/tools-init.sh" ]]; then
    if (( BASH_VERSINFO[0] < 4 )); then
        export SKIP_CARAPACE=1
    fi
    eval "$(SKIP_STARSHIP=1 sh "${DOTFILES_DIR}/shells/shared/tools-init.sh" bash 2> /dev/null)"
fi

# ── Bash completions ────────────────────────────────────────────────────────
[[ -f /etc/bash_completion ]] && source /etc/bash_completion
[[ -f "${HOMEBREW_PREFIX:-/opt/homebrew}/etc/profile.d/bash_completion.sh" ]] \
    && source "${HOMEBREW_PREFIX:-/opt/homebrew}/etc/profile.d/bash_completion.sh"

# ── dot CLI completion (after carapace, whose generic completer it replaces) ──
[[ -r "${DOTFILES_DIR}/shells/bash/completions/dot.bash" ]] \
    && source "${DOTFILES_DIR}/shells/bash/completions/dot.bash"

# ── fzf and Atuin ────────────────────────────────────────────────────────────
if command -v fzf &> /dev/null; then
    if _dotfiles_fzf_init=$(fzf --bash 2> /dev/null); then
        eval "$_dotfiles_fzf_init"
    fi
    unset _dotfiles_fzf_init
fi

if command -v atuin &> /dev/null; then
    eval "$(atuin init bash --disable-up-arrow 2> /dev/null)"
fi

# ── Thefuck (lazy) ──────────────────────────────────────────────────────────
command -v thefuck &> /dev/null && fuck() {
    unset -f fuck
    eval "$(thefuck --alias)"
    fuck "$@"
}

# ── dot wrapper ──────────────────────────────────────────────────────────────
dot() {
    case "${1:-help}" in
        theme | th)
            shift
            case "${1:-}" in
                powerline | minimal | nerd)
                    local __dot_action="$1" __dot_palette="${2:-}" __dot_separator="${3:-}"
                    export DOTFILES_STARSHIP_THEME="$__dot_action"
                    sh "${DOTFILES_DIR}/themes/starship-selector.sh" --set-theme "$__dot_action" >/dev/null 2>&1 || true
                    if [[ "$__dot_action" == powerline || "$__dot_action" == nerd ]]; then
                        if [[ -n "$__dot_palette" ]]; then
                            if sh "${DOTFILES_DIR}/themes/starship-selector.sh" --set-palette "$__dot_palette" >/dev/null 2>&1; then
                                export DOTFILES_STARSHIP_PALETTE="$__dot_palette"
                            else
                                echo "  ✗ Unknown palette: $__dot_palette"
                            fi
                        fi
                        if [[ -n "$__dot_separator" ]]; then
                            if sh "${DOTFILES_DIR}/themes/starship-selector.sh" --set-separator "$__dot_separator" >/dev/null 2>&1; then
                                export DOTFILES_STARSHIP_SEPARATOR="$__dot_separator"
                            else
                                echo "  ✗ Unknown separator: $__dot_separator"
                            fi
                        fi
                    fi
                    source "${DOTFILES_DIR}/themes/starship-selector.sh"
                    echo "  ✓ Theme: $__dot_action"
                    ;;
                palette | pal)
                    local __dot_palette="${2:-}"
                    if [[ -z "$__dot_palette" ]]; then
                        sh "${DOTFILES_DIR}/themes/starship-selector.sh" --print-palette 2>/dev/null
                    elif sh "${DOTFILES_DIR}/themes/starship-selector.sh" --set-palette "$__dot_palette" >/dev/null 2>&1; then
                        export DOTFILES_STARSHIP_PALETTE="$__dot_palette"
                        source "${DOTFILES_DIR}/themes/starship-selector.sh"
                        echo "  ✓ Palette: $__dot_palette"
                    else
                        echo "  ✗ Unknown palette: $__dot_palette"
                    fi
                    ;;
                separator | sep)
                    local __dot_separator="${2:-}"
                    if [[ -z "$__dot_separator" ]]; then
                        sh "${DOTFILES_DIR}/themes/starship-selector.sh" --print-separator 2>/dev/null
                    elif sh "${DOTFILES_DIR}/themes/starship-selector.sh" --set-separator "$__dot_separator" >/dev/null 2>&1; then
                        export DOTFILES_STARSHIP_SEPARATOR="$__dot_separator"
                        source "${DOTFILES_DIR}/themes/starship-selector.sh"
                        echo "  ✓ Separator: $__dot_separator"
                    else
                        echo "  ✗ Unknown separator: $__dot_separator"
                    fi
                    ;;
                *) command dot theme "$@" ;; esac
            ;;
        cd) cd "${DOTFILES_DIR}" ;;
        *) command dot "$@" ;;
    esac
}

# ── PATH finalization ────────────────────────────────────────────────────────
declare -F _dotfiles_path_rebuild > /dev/null && _dotfiles_path_rebuild

# ── Local ────────────────────────────────────────────────────────────────────
[[ -f "${DOTFILES_DIR}/local/local.bash" ]] && source "${DOTFILES_DIR}/local/local.bash"
[[ -f "${DOTFILES_DIR}/local/local.sh" ]] && source "${DOTFILES_DIR}/local/local.sh"

# Re-resolve after local overrides may set DOTFILES_STARSHIP_THEME.
[[ -r "${DOTFILES_DIR}/themes/starship-selector.sh" ]] \
    && source "${DOTFILES_DIR}/themes/starship-selector.sh"

declare -F _dotfiles_path_clean > /dev/null && _dotfiles_path_clean
