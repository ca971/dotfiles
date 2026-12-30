#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        functions/dot-wrapper.zsh
# @description Shell function wrapper for the dot CLI. Handles commands that
#              need to modify the current shell environment (theme, cd). All
#              other commands are delegated to bin/dot script.
# @author      ca971
# @license     MIT
# @since       2025-07-16
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_DOT_WRAPPER_LOADED:-}" ]] && return 0
readonly _ZSH_DOT_WRAPPER_LOADED=1

# @description  Unified dotfiles CLI wrapper. Intercepts commands that
#               need to modify the current shell environment and handles
#               them in-process. Delegates everything else to bin/dot.
# @param  $1    string  Command name
# @param  $@    mixed   Command arguments
# @return       Depends on command
function dot() {
  local cmd="${1:-help}"

  case "$cmd" in
    # ── Theme: must run in current shell to export env vars ────────────
    theme|th)
      shift
      local action="${1:-}"

      case "$action" in
        powerline|minimal|nerd)
          local theme_file="${DOTFILES_DIR}/themes/starship-${action}.toml"
          if [[ -f "$theme_file" ]]; then
            export DOTFILES_STARSHIP_THEME="$action"
            sh "${DOTFILES_DIR}/themes/starship-selector.sh" --set-theme "$action" >/dev/null 2>&1 || true
            # Powerline/nerd extras: dot theme <theme> [palette] [separator]
            if [[ "$action" == powerline || "$action" == nerd ]]; then
              if [[ -n "${2:-}" ]]; then
                if sh "${DOTFILES_DIR}/themes/starship-selector.sh" --set-palette "$2" >/dev/null 2>&1; then
                  export DOTFILES_STARSHIP_PALETTE="$2"
                else
                  printf "  \033[38;2;243;139;168m✗\033[0m Unknown palette: %s\n" "$2"
                fi
              fi
              if [[ -n "${3:-}" ]]; then
                if sh "${DOTFILES_DIR}/themes/starship-selector.sh" --set-separator "$3" >/dev/null 2>&1; then
                  export DOTFILES_STARSHIP_SEPARATOR="$3"
                else
                  printf "  \033[38;2;243;139;168m✗\033[0m Unknown separator: %s\n" "$3"
                fi
              fi
            fi
            # Go through the selector so DOTFILES_STARSHIP_PALETTE and
            # DOTFILES_STARSHIP_SEPARATOR are honoured (it renders the variant
            # and sets STARSHIP_CONFIG / STARSHIP_THEME consistently).
            local resolved_config resolved_theme
            resolved_config="$(sh "${DOTFILES_DIR}/themes/starship-selector.sh" --print-config 2>/dev/null)"
            resolved_theme="$(sh "${DOTFILES_DIR}/themes/starship-selector.sh" --print-theme 2>/dev/null)"
            if [[ -n "$resolved_config" ]]; then
              export STARSHIP_CONFIG="$resolved_config"
              export STARSHIP_THEME="${resolved_theme:-$action}"
            else
              export STARSHIP_CONFIG="$theme_file"
              export STARSHIP_THEME="$action"
            fi
            printf "  \033[38;2;166;227;161m✓\033[0m Theme \033[1m\033[38;2;203;166;247m%s\033[0m activated\n" "$action"
          else
            printf "  \033[38;2;243;139;168m✗\033[0m Theme not found: %s\n" "$action"
          fi
          ;;
        palette|pal)
          local palette="${2:-}"
          if [[ -z "$palette" ]]; then
            local current_palette
            current_palette="$(sh "${DOTFILES_DIR}/themes/starship-selector.sh" --print-palette 2>/dev/null)"
            printf "  palette: %s\n" "${current_palette:-${DOTFILES_STARSHIP_PALETTE:-catppuccin_mocha}}"
            printf "  available: catppuccin_mocha catppuccin_macchiato catppuccin_frappe catppuccin_latte tokyonight gruvbox_material nord rose_pine kanagawa everforest solarized_osaka nvim_statusline\n"
          elif [[ "$palette" =~ ^(catppuccin_mocha|catppuccin_macchiato|catppuccin_frappe|catppuccin_latte|tokyonight|gruvbox_material|nord|rose_pine|kanagawa|everforest|solarized_osaka|nvim_statusline)$ ]]; then
            export DOTFILES_STARSHIP_PALETTE="$palette"
            sh "${DOTFILES_DIR}/themes/starship-selector.sh" --set-palette "$palette" >/dev/null 2>&1 || true
            local resolved_config
            resolved_config="$(sh "${DOTFILES_DIR}/themes/starship-selector.sh" --print-config 2>/dev/null)"
            [[ -n "$resolved_config" ]] && export STARSHIP_CONFIG="$resolved_config"
            printf "  \033[38;2;166;227;161m✓\033[0m Palette \033[1m%s\033[0m activated (powerline/nerd)\n" "$palette"
          else
            printf "  \033[38;2;243;139;168m✗\033[0m Unknown palette: %s\n" "$palette"
            printf "  Available: catppuccin_mocha catppuccin_macchiato catppuccin_frappe catppuccin_latte tokyonight gruvbox_material nord rose_pine kanagawa everforest solarized_osaka nvim_statusline\n"
          fi
          ;;
        separator|sep)
          local separator="${2:-}"
          if [[ -z "$separator" ]]; then
            local current_separator
            current_separator="$(sh "${DOTFILES_DIR}/themes/starship-selector.sh" --print-separator 2>/dev/null)"
            printf "  separator: %s\n" "${current_separator:-${DOTFILES_STARSHIP_SEPARATOR:-slant}}"
            printf "  available: slant powerline round\n"
          elif [[ "$separator" =~ ^(slant|powerline|round)$ ]]; then
            export DOTFILES_STARSHIP_SEPARATOR="$separator"
            sh "${DOTFILES_DIR}/themes/starship-selector.sh" --set-separator "$separator" >/dev/null 2>&1 || true
            local resolved_config
            resolved_config="$(sh "${DOTFILES_DIR}/themes/starship-selector.sh" --print-config 2>/dev/null)"
            [[ -n "$resolved_config" ]] && export STARSHIP_CONFIG="$resolved_config"
            printf "  \033[38;2;166;227;161m✓\033[0m Separator \033[1m%s\033[0m activated (powerline/nerd)\n" "$separator"
          else
            printf "  \033[38;2;243;139;168m✗\033[0m Unknown separator: %s\n" "$separator"
            printf "  Available: slant powerline round\n"
          fi
          ;;
        list|ls|l|preview|p)
          DOT_EXPORT_MODE=0 command dot theme "$@"
          ;;
        "")
          # Interactive: capture the selection and apply
          if (( $+commands[fzf] )); then
            local choice
            choice=$(printf "powerline\t  Powerline Rounded — workstation\nminimal\t  Minimal Two-Line — SSH/Docker\nnerd\t☸  Nerd Blocks — VPS/Proxmox/K8s\n" | \
              fzf --delimiter='\t' \
                  --with-nth=1.. \
                  --header="🎨 Current: ${STARSHIP_THEME:-unknown}" \
                  --preview="STARSHIP_CONFIG='${DOTFILES_DIR}/themes/starship-{1}.toml' starship prompt 2>/dev/null" \
                  --preview-window='up:3:wrap' \
                  --height='40%' \
                  --border=rounded \
                  --ansi | \
              cut -f1)
            [[ -n "$choice" ]] && dot theme "$choice"
          else
            printf "\n  🎨 Starship Themes (current: %s)\n\n" "${STARSHIP_THEME:-unknown}"
            printf "  1) powerline  — Powerline Rounded\n"
            printf "  2) minimal    — Minimal Two-Line\n"
            printf "  3) nerd       — Nerd Blocks\n\n"
            printf "  Choice [1-3]: "
            local choice
            read -r choice
            case "$choice" in
              1) dot theme powerline ;;
              2) dot theme minimal ;;
              3) dot theme nerd ;;
            esac
          fi
          ;;
        *)
          printf "  \033[38;2;243;139;168m✗\033[0m Unknown theme: %s\n" "$action"
          printf "  Available: powerline, minimal, nerd\n"
          ;;
      esac
      ;;

    # ── CD: must run in current shell ──────────────────────────────────
    cd)
      cd "${DOTFILES_DIR}" || return 1
      ;;

    # ── Everything else: delegate to bin/dot ───────────────────────────
    *)
      command dot "$@"
      ;;
  esac
}
