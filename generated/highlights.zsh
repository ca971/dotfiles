#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ============================================================================
# @file        generated/highlights.zsh
# @description Auto-generated syntax highlighting from ssot/highlights.toml.
#              DO NOT EDIT MANUALLY — regenerate with: just generate-highlights
# @generated   2026-12-17T14:42:24Z
# @license     MIT
# ============================================================================

[[ -n "${_ZSH_GENERATED_HIGHLIGHTS_LOADED:-}" ]] && return 0
readonly _ZSH_GENERATED_HIGHLIGHTS_LOADED=1

typeset -gA ZSH_HIGHLIGHT_STYLES

# ── MAIN ──

ZSH_HIGHLIGHT_STYLES[alias]='fg=#a6e3a1'
ZSH_HIGHLIGHT_STYLES[builtin]='fg=#89b4fa'
ZSH_HIGHLIGHT_STYLES[command-not-found]='fg=#f38ba8 bold underline'
ZSH_HIGHLIGHT_STYLES[command]='fg=#a6e3a1'
ZSH_HIGHLIGHT_STYLES[function]='fg=#89b4fa'
ZSH_HIGHLIGHT_STYLES[hashed-command]='fg=#a6e3a1'
ZSH_HIGHLIGHT_STYLES[precommand]='fg=#94e2d5 underline'
ZSH_HIGHLIGHT_STYLES[reserved-word]='fg=#cba6f7 bold'
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=#f38ba8 bold'

# ── ARGUMENTS ──

ZSH_HIGHLIGHT_STYLES[back-quoted-argument-unclosed]='fg=#f38ba8 bold'
ZSH_HIGHLIGHT_STYLES[back-quoted-argument]='fg=#f5c2e7'
ZSH_HIGHLIGHT_STYLES[default]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[dollar-quoted-argument]='fg=#fab387'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument-unclosed]='fg=#f38ba8 bold'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=#f9e2af'
ZSH_HIGHLIGHT_STYLES[single-quoted-argument-unclosed]='fg=#f38ba8 bold'
ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=#f9e2af'

# ── VARIABLES ──

ZSH_HIGHLIGHT_STYLES[arithmetic-expansion]='fg=#fab387'
ZSH_HIGHLIGHT_STYLES[assign]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[command-substitution-delimiter]='fg=#f5c2e7'
ZSH_HIGHLIGHT_STYLES[command-substitution]='fg=#f5c2e7'
ZSH_HIGHLIGHT_STYLES[dollar-double-quoted-argument]='fg=#fab387'
ZSH_HIGHLIGHT_STYLES[named-parameter]='fg=#fab387'
ZSH_HIGHLIGHT_STYLES[process-substitution-delimiter]='fg=#f5c2e7'
ZSH_HIGHLIGHT_STYLES[process-substitution]='fg=#f5c2e7'

# ── REDIRECTIONS ──

ZSH_HIGHLIGHT_STYLES[here-string-word]='fg=#f9e2af'
ZSH_HIGHLIGHT_STYLES[numeric-fd]='fg=#fab387'
ZSH_HIGHLIGHT_STYLES[redirection]='fg=#94e2d5 bold'

# ── PATTERNS ──

ZSH_HIGHLIGHT_STYLES[globbing]='fg=#89b4fa bold'
ZSH_HIGHLIGHT_STYLES[history-expansion]='fg=#cba6f7 bold'

# ── COMMENTS ──

ZSH_HIGHLIGHT_STYLES[comment]='fg=#6c7086 italic'

# ── SEPARATORS ──

ZSH_HIGHLIGHT_STYLES[commandseparator]='fg=#94e2d5 bold'

# ── SUFFIXES ──

ZSH_HIGHLIGHT_STYLES[global-alias]='fg=#89b4fa bold underline'
ZSH_HIGHLIGHT_STYLES[suffix-alias]='fg=#a6e3a1 underline'

# ── BRACKET HIGHLIGHTER ──

typeset -ga ZSH_HIGHLIGHT_MATCHING_BRACKETS_STYLES=(
  'fg=#89b4fa bold'
  'fg=#fab387 bold'
  'fg=#a6e3a1 bold'
  'fg=#f5c2e7 bold'
  'fg=#f9e2af bold'
)

ZSH_HIGHLIGHT_STYLES[bracket-level-0]='fg=#cdd6f4 standout'
ZSH_HIGHLIGHT_STYLES[bracket-error]='fg=#f38ba8 bold standout'

typeset -ga ZSH_HIGHLIGHT_HIGHLIGHTERS=(main brackets pattern cursor regexp)

# ── Dangerous Command Patterns ──

typeset -gA ZSH_HIGHLIGHT_PATTERNS
ZSH_HIGHLIGHT_PATTERNS+=('rm -rf *' 'fg=#f38ba8,bold,standout')
ZSH_HIGHLIGHT_PATTERNS+=('rm -rf /' 'fg=#f38ba8,bold,standout')
ZSH_HIGHLIGHT_PATTERNS+=('dd if=' 'fg=#f9e2af,bold')
ZSH_HIGHLIGHT_PATTERNS+=('mkfs.' 'fg=#f38ba8,bold')

# ── AUTOSUGGESTIONS ──

typeset -g ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#585b70'
typeset -ga ZSH_AUTOSUGGEST_STRATEGY=(history  completion  match_prev_cmd)
typeset -gi ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20
typeset -gi ZSH_AUTOSUGGEST_USE_ASYNC=1
typeset -gi ZSH_AUTOSUGGEST_MANUAL_REBIND=1

# vim: ft=zsh ts=2 sw=2 et
