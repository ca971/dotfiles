# ═══════════════════════════════════════════════════════════════════════════
# @file        shells/bash/completions/dot.bash
# @description Bash completion for the v3 dot CLI.
# @author      ca971
# @license     MIT
# @since       2026-12-29
# @see         home/dot_config/zsh/completions/_dot,
#              home/dot_config/fish/completions/dot.fish
# ═══════════════════════════════════════════════════════════════════════════

_dot_complete_words() {
  local word
  COMPREPLY=()
  while IFS= read -r word; do
    COMPREPLY+=("$word")
  done < <(compgen -W "$1" -- "$2")
}

_dot_complete() {
  local cur="${COMP_WORDS[COMP_CWORD]}"
  local cmd="${COMP_WORDS[1]:-}"
  local action="${COMP_WORDS[2]:-}"

  if ((COMP_CWORD == 1)); then
    _dot_complete_words 'help h version v status st info i doctor doc dr check plan apply generate gen g update up theme th local lo edit e path cheatsheet cd' "$cur"
    return
  fi

  case "$cmd" in
    theme | th)
      if ((COMP_CWORD == 2)); then
        _dot_complete_words 'powerline minimal nerd list ls l preview p palette pal separator sep' "$cur"
      elif ((COMP_CWORD == 3)); then
        case "$action" in
          powerline | nerd | palette | pal)
            _dot_complete_words 'catppuccin_mocha catppuccin_macchiato catppuccin_frappe catppuccin_latte tokyonight gruvbox_material nord rose_pine kanagawa everforest solarized_osaka nvim_statusline' "$cur"
            ;;
          separator | sep)
            _dot_complete_words 'slant powerline round' "$cur"
            ;;
        esac
      elif ((COMP_CWORD == 4)) && [[ "$action" == powerline || "$action" == nerd ]]; then
        _dot_complete_words 'slant powerline round' "$cur"
      fi
      ;;
    local | lo)
      if ((COMP_CWORD == 3)); then
        _dot_complete_words 'status st list ls path init validate check doctor edit e backup restore' "$cur"
      fi
      ;;
    edit | e)
      COMPREPLY=()
      while IFS= read -r word; do
        COMPREPLY+=("$word")
      done < <(compgen -f -- "$cur")
      ;;
    path)
      _dot_complete_words '--check --raw --help -h' "$cur"
      ;;
    update | up)
      _dot_complete_words '--dry-run --help -h' "$cur"
      ;;
  esac
}

complete -F _dot_complete dot
