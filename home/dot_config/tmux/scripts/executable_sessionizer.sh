#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_sessionizer.sh
# @description Zoxide-based project sessionizer for tmux with fzf.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# ==============================================================================
# sessionizer.sh — zoxide + fzf project sessionizer
# ==============================================================================
# Picks a recent zoxide directory, normalizes it to the git root when possible,
# then switches to (or creates) a session named after that root. A project
# workspace at <root>/.tmuxp.yaml (or .yml/.json) is loaded with tmuxp when the
# session does not exist yet; otherwise a layout template is offered.
#
# Usage: sessionizer.sh [client-name]
# ==============================================================================

set -euo pipefail

client="${1:-}"

find_tmuxp_layout() {
  local root="$1" candidate
  for candidate in "$root/.tmuxp.yaml" "$root/.tmuxp.yml" "$root/.tmuxp.json"; do
    if [ -f "$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

choose_project_layout() {
  local template_dir="$1" has_current="${2:-0}" file name header
  if [ "$has_current" = "1" ]; then
    header='  Project layout: current (existing), dev, ide, fullstack; plain = ignore file  '
  else
    header='  Project layout (saved to .tmuxp.yaml): dev default, ide, fullstack; plain = no file  '
  fi
  {
    if [ "$has_current" = "1" ]; then
      printf 'current\n'
    fi
    for file in "$template_dir"/tmuxp-*.yaml "$template_dir"/tmuxp-*.yml; do
      [ -f "$file" ] || continue
      name=${file##*/}
      name=${name#tmuxp-}
      name=${name%.yaml}
      name=${name%.yml}
      printf '%s\n' "$name"
    done | sort -u
    printf 'plain\n'
  } | fzf --reverse --height=100% --border=none \
    --prompt='  layout > ' \
    --header="$header"
}

if ! command -v zoxide >/dev/null 2>&1; then
  echo "sessionizer: zoxide not found" >&2
  exit 1
fi
if ! command -v fzf >/dev/null 2>&1; then
  echo "sessionizer: fzf not found" >&2
  exit 1
fi

selected=$(
  {
    printf '%s\n' '+ new project'
    zoxide query --list 2>/dev/null |
      while IFS= read -r dir; do
        if [ -d "$dir" ]; then
          printf '%s\n' "$dir"
        fi
      done
  } |
    fzf --reverse --height=100% --border=none \
      --prompt='  project > ' \
      --header='  Recent projects (zoxide) · + new project  ' \
      --preview='if [ {} = "+ new project" ]; then echo "Create or open a project path"; else git -C {} status --short --branch 2>/dev/null; echo; ls -la {} 2>/dev/null; fi' \
      --preview-window='right:60%'
) || exit 1

[ -n "$selected" ] || exit 1

if [ "$selected" = '+ new project' ]; then
  IFS= read -r -e -p 'New project path (created if missing): ' selected || exit 1
  [ -n "$selected" ] || exit 1
  tilde='~'
  case "$selected" in
    "$tilde") selected="$HOME" ;;
    "$tilde/"*) selected="$HOME/${selected#"$tilde/"}" ;;
  esac
  if [ ! -d "$selected" ]; then
    mkdir -p "$selected"
  fi
  selected=$(cd "$selected" && pwd)
  zoxide add "$selected" >/dev/null 2>&1 || true
fi

root=$(git -C "$selected" rev-parse --show-toplevel 2>/dev/null || printf '%s' "$selected")
[ -n "$root" ] || root="$selected"

case "$root" in
  "$HOME") name="home" ;;
  /) name="root" ;;
  *) name="${root##*/}" ;;
esac

name=$(printf '%s' "$name" | sed 's/[^[:alnum:]_-]/-/g')
name=${name#-}
name=${name%-}
name=$(printf '%s' "$name" | cut -c1-32)
[ -n "$name" ] || name="project"

layout_file=$(find_tmuxp_layout "$root" || true)

if ! tmux has-session -t "=$name" 2>/dev/null; then
  if command -v tmuxp >/dev/null 2>&1; then
    template_dir="${XDG_CONFIG_HOME:-$HOME/.config}/tmux/templates"
    if [ -n "$layout_file" ] ||
      compgen -G "$template_dir/tmuxp-*.yaml" >/dev/null 2>&1 ||
      compgen -G "$template_dir/tmuxp-*.yml" >/dev/null 2>&1; then
      has_current=0
      [ -n "$layout_file" ] && has_current=1
      layout_choice=$(choose_project_layout "$template_dir" "$has_current" || true)
      if [ -z "$layout_choice" ]; then
        exit 1
      fi
      case "$layout_choice" in
        current)
          ;;
        plain)
          layout_file=""
          ;;
        *)
          template="$template_dir/tmuxp-${layout_choice}.yaml"
          [ -f "$template" ] || template="$template_dir/tmuxp-${layout_choice}.yml"
          if [ -f "$template" ]; then
            target="$root/.tmuxp.yaml"
            tmp="${target}.new.$$"
            if [ -z "$layout_file" ] || cp "$layout_file" "${layout_file}.bak"; then
              if cp "$template" "$tmp" && chmod 644 "$tmp" && mv "$tmp" "$target"; then
                layout_file="$target"
              else
                rm -f "$tmp"
                tmux display-message "cannot replace the layout for $name" || true
              fi
            else
              tmux display-message "cannot back up the current layout for $name" || true
            fi
          fi
          ;;
      esac
    fi
  fi

  if [ -n "$layout_file" ] && command -v tmuxp >/dev/null 2>&1; then
    tmux_socket=$(tmux display-message -p '#{socket_path}' 2>/dev/null || true)
    tmuxp_args=(-d -y --no-progress -s "$name")
    if [ -n "$tmux_socket" ]; then
      tmuxp_args+=(-S "$tmux_socket")
    fi
    if ! (cd "$root" && tmuxp load "${tmuxp_args[@]}" "$layout_file") >/dev/null 2>&1; then
      tmux display-message "tmuxp layout failed for $name; creating a plain session" || true
    fi
  elif [ -n "$layout_file" ]; then
    tmux display-message "tmuxp not installed; creating a plain session (mise install tmuxp)" || true
  fi

  if ! tmux has-session -t "=$name" 2>/dev/null; then
    tmux new-session -d -s "$name" -c "$root"
  fi
fi

if [ -n "$client" ]; then
  tmux switch-client -c "$client" -t "$name"
else
  tmux switch-client -t "$name" 2>/dev/null || tmux attach-session -t "$name"
fi
