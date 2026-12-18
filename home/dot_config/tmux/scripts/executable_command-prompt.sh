#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_command-prompt.sh
# @description Centered tmux command prompt with command completion.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# ==============================================================================
# command-prompt.sh — centered tmux command prompt
# ==============================================================================
# Invoked from a display-popup bound to prefix :. Reads a tmux command with
# bash readline (history with Up/Down), then executes it using tmux's own
# command parser via source-file. This avoids the bottom statusline prompt.
# Tab completes command names, flags, -t targets, and option names/values.
# The prompt stays on the top row; candidates are drawn at the bottom.
# ==============================================================================

set -u

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/tmux"
history_file="$state_dir/command-prompt-history"
legacy_history="$HOME/.config/tmux/tmux-command-history"

mkdir -p "$state_dir"
chmod 700 "$state_dir" 2>/dev/null || true
touch "$history_file"
chmod 600 "$history_file" 2>/dev/null || true

HISTFILE="$history_file"

# Emacs readline: Esc cancels, q cancels only on an empty line, and Ctrl-R
# opens fzf over the history.
set -o emacs

# Seed readline with tmux's native command-prompt history (read-only), then
# load the popup's own history.
[ -s "$legacy_history" ] && history -r "$legacy_history" 2>/dev/null || true
[ -s "$history_file" ] && history -r "$history_file" 2>/dev/null || true

__term_rows=24
__term_cols=80
if [ -t 1 ]; then
  __term_size=$(stty size 2>/dev/null || true)
  if [[ "$__term_size" =~ ^[0-9]+[[:space:]]+[0-9]+$ ]]; then
    IFS=' ' read -r __term_rows __term_cols <<<"$__term_size"
  fi
fi

__cancel_prompt() {
  exit 0
}

__q_or_cancel() {
  if [ -z "${READLINE_LINE:-}" ]; then
    exit 0
  fi
  local point="${READLINE_POINT:-0}"
  READLINE_LINE="${READLINE_LINE:0:point}q${READLINE_LINE:point}"
  READLINE_POINT=$((point + 1))
}

__pick_history() {
  local pick
  pick=$(
    {
      [ -s "$legacy_history" ] && cat "$legacy_history"
      [ -s "$history_file" ] && cat "$history_file"
    } | fzf --tac --height=100% --layout=reverse --no-multi \
      --prompt='history> ' --query="${READLINE_LINE:-}"
  ) || return
  [ -n "$pick" ] || return
  READLINE_LINE="$pick"
  READLINE_POINT=${#pick}
}

__tmux_commands() {
  {
    tmux list-commands -F '#{command_list_name}' 2>/dev/null
    tmux list-commands -F '#{command_list_alias}' 2>/dev/null
    tmux show-options -s command-alias 2>/dev/null |
      sed -n 's/^command-alias\[[0-9]*\] "\([^=]*\)=.*/\1/p; s/^command-alias\[[0-9]*\] \([^=]*\)=.*/\1/p'
  } | sed '/^$/d' | LC_ALL=C sort -u
}

__tmux_canonical_command() {
  local canonical
  canonical=$(tmux list-commands -F '#{command_list_name}' "$1" 2>/dev/null | head -n1)
  if [ -n "$canonical" ]; then
    printf '%s\n' "$canonical"
  else
    printf '%s\n' "$1"
  fi
}

__tmux_command_usage() {
  tmux list-commands -F '#{command_list_usage}' "$1" 2>/dev/null | head -n1
}

__tmux_command_flags() {
  __tmux_command_usage "$1" |
    grep -oE '\[-[^]]+\]' |
    sed -E 's/^\[-//; s/ .*$//; s/\]$//' |
    fold -w1 | LC_ALL=C sort -u | sed 's/^/-/'
}

__tmux_targets() {
  local word="${1:-}"
  case "$word" in
    *:*.*)
      tmux list-panes -a -F '#{session_name}:#{window_index}.#{pane_index}' 2>/dev/null
      ;;
    *:*)
      {
        tmux list-windows -a -F '#{session_name}:#{window_index}' 2>/dev/null
        tmux list-windows -a -F '#{session_name}:#{window_name}' 2>/dev/null
      }
      ;;
    *)
      tmux list-sessions -F '#{session_name}' 2>/dev/null
      ;;
  esac | grep -v '[[:space:]]' | sed '/^$/d' | LC_ALL=C sort -u
}

__tmux_option_names() {
  local window_only="${1:-0}"
  {
    if [ "$window_only" = "0" ]; then
      tmux show-options -s 2>/dev/null
      tmux show-options -g 2>/dev/null
      tmux show-options 2>/dev/null
    fi
    tmux show-window-options -g 2>/dev/null
    tmux show-window-options 2>/dev/null
  } | awk 'NF && $1 !~ /\[/ {print $1}' | LC_ALL=C sort -u
}

__tmux_option_values() {
  local option="$1" value
  case "$option" in
    mode-keys | status-keys)
      printf 'emacs\nvi\n'; return 0
      ;;
    status-position)
      printf 'bottom\ntop\n'; return 0
      ;;
    pane-border-status)
      printf 'bottom\noff\ntop\n'; return 0
      ;;
    remain-on-exit)
      printf 'failed\noff\non\n'; return 0
      ;;
    set-clipboard)
      printf 'external\noff\non\n'; return 0
      ;;
    extended-keys)
      printf 'always\noff\non\n'; return 0
      ;;
    extended-keys-format)
      printf 'csi-u\nxterm\n'; return 0
      ;;
    window-size)
      printf 'largest\nlatest\nmanual\nsmallest\n'; return 0
      ;;
    status-justify)
      printf 'centre\nleft\nright\n'; return 0
      ;;
    allow-passthrough)
      printf 'all\noff\non\n'; return 0
      ;;
  esac
  value=$(
    {
      tmux show-options -s 2>/dev/null
      tmux show-options -g 2>/dev/null
      tmux show-options 2>/dev/null
      tmux show-window-options -g 2>/dev/null
      tmux show-window-options 2>/dev/null
    } | awk -v option="$option" '$1 == option {print $2; exit}'
  )
  case "$value" in
    on | off) printf 'off\non\n' ;;
  esac
}

__tmux_prefix_filter() {
  local word="$1" list="$2" match matches=""
  while IFS= read -r match; do
    [ -n "$match" ] || continue
    case "$match" in
      "$word"*) matches="${matches}${matches:+$'\n'}${match}" ;;
    esac
  done <<<"$list"
  printf '%s' "$matches"
}

__tmux_clear_candidates() {
  if [ -t 1 ]; then
    printf '\e7\e[2;1H\e[J\e8'
  fi
}

__tmux_show_candidates() {
  local matches="$1" total available shown extra display start i line
  [ -n "$matches" ] || return 0
  [ -t 1 ] || return 0

  total=$(printf '%s\n' "$matches" | wc -l | tr -d ' ')
  available=$((__term_rows - 1))
  [ "$available" -gt 0 ] || return 0
  if [ "$total" -gt "$available" ]; then
    shown=$((available - 1))
    extra=1
  else
    shown=$total
    extra=0
  fi
  [ "$shown" -gt 0 ] || return 0

  display=$((shown + extra))
  start=$((__term_rows - display + 1))
  [ "$start" -lt 2 ] && start=2

  printf '\e7\e[2;1H\e[J\e[%d;1H' "$start"
  i=0
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    i=$((i + 1))
    [ "$i" -le "$shown" ] || break
    line="${line:0:$((__term_cols - 1))}"
    printf '%s' "$line"
    if [ "$i" -lt "$display" ]; then
      printf '\n'
    fi
  done <<<"$matches"
  if [ "$extra" -eq 1 ]; then
    printf '\n... %d more' "$((total - shown))"
  fi
  printf '\e8'
}

__tmux_apply_completion() {
  local before="$1" right="$2" word="$3" matches="$4"
  [ -n "$matches" ] || return 0

  case "$matches" in
    *$'\n'*) ;;
    *)
      READLINE_LINE="${before}${matches} ${right}"
      READLINE_POINT=$((${#before} + ${#matches} + 1))
      return 0
      ;;
  esac

  local common="" match first=1
  while IFS= read -r match; do
    [ -n "$match" ] || continue
    if [ "$first" = 1 ]; then
      common="$match"
      first=0
      continue
    fi
    while [ -n "$common" ]; do
      case "$match" in
        "$common"*) break ;;
      esac
      common="${common%?}"
    done
  done <<<"$matches"

  if [ "${#common}" -gt "${#word}" ]; then
    READLINE_LINE="${before}${common}${right}"
    READLINE_POINT=$((${#before} + ${#common}))
  fi
  __tmux_show_candidates "$matches"
}

__complete_tmux() {
  local line="${READLINE_LINE:-}" point="${READLINE_POINT:-0}"
  local left="${line:0:point}" right="${line:point}"
  local word="" before trimmed token_start command_context=0
  local candidates="" segment canonical

  __tmux_clear_candidates

  if [[ "$left" =~ ([^[:space:]]*)$ ]]; then
    word="${BASH_REMATCH[1]}"
    token_start=$((${#left} - ${#word}))
  else
    token_start=${#left}
  fi
  before="${left:0:token_start}"

  trimmed="$before"
  trimmed="${trimmed#"${trimmed%%[![:space:]]*}"}"
  trimmed="${trimmed%"${trimmed##*[![:space:]]}"}"
  if [ -z "$trimmed" ]; then
    command_context=1
  else
    case "$trimmed" in
      *\;) command_context=1 ;;
    esac
  fi

  if [ "$command_context" = 1 ]; then
    candidates=$(__tmux_commands)
  else
    segment="${trimmed##*;}"
    segment="${segment#"${segment%%[![:space:]]*}"}"
    local -a tokens=()
    if [ -n "$segment" ]; then
      IFS=$' \t\n' read -r -a tokens <<<"$segment"
    fi

    if [ "${#tokens[@]}" -gt 0 ]; then
      canonical=$(__tmux_canonical_command "${tokens[0]}")
      local prev=""
      if [ "${#tokens[@]}" -gt 1 ]; then
        prev="${tokens[${#tokens[@]} - 1]}"
      fi

      if [ "$prev" = "-t" ]; then
        candidates=$(__tmux_targets "$word")
      else
        case "$word" in
          -*)
            candidates=$(__tmux_command_flags "$canonical")
            ;;
          *)
            case "$canonical" in
              set-option | set-window-option | show-options | show-window-options)
                local option="" positional_count=0 token i arg_flags=""
                case "$canonical" in
                  show-options | show-window-options) arg_flags="-F -t" ;;
                  *) arg_flags="-t" ;;
                esac
                i=1
                while [ "$i" -lt "${#tokens[@]}" ]; do
                  token="${tokens[$i]}"
                  case " $arg_flags " in
                    *" $token "*)
                      i=$((i + 2)); continue
                      ;;
                  esac
                  case "$token" in
                    -*) i=$((i + 1)) ;;
                    *)
                      [ "$positional_count" -eq 0 ] && option="$token"
                      positional_count=$((positional_count + 1))
                      i=$((i + 1))
                      ;;
                  esac
                done

                if [ "$positional_count" -eq 0 ]; then
                  case "$canonical" in
                    set-window-option | show-window-options) candidates=$(__tmux_option_names 1) ;;
                    *) candidates=$(__tmux_option_names 0) ;;
                  esac
                elif [ "$positional_count" -eq 1 ]; then
                  case "$canonical" in
                    set-option | set-window-option) candidates=$(__tmux_option_values "$option") ;;
                  esac
                fi
                ;;
            esac
            ;;
        esac
      fi
    fi
  fi

  local matches
  matches=$(__tmux_prefix_filter "$word" "$candidates")
  __tmux_apply_completion "$before" "$right" "$word" "$matches"
}

bind -x '"\e": __cancel_prompt' 2>/dev/null
bind -x '"q": __q_or_cancel' 2>/dev/null
bind -x '"\C-r": __pick_history' 2>/dev/null
bind -x '"\C-i": __complete_tmux' 2>/dev/null
bind 'set horizontal-scroll-mode on' 2>/dev/null

if [ -t 1 ]; then
  printf '\e[2J\e[H'
fi

IFS= read -e -r -p "tmux> " cmd || exit 0
[ -n "${cmd//[[:space:]]/}" ] || exit 0

# Keep one copy of consecutive duplicates.
last=$(tail -n 1 "$history_file" 2>/dev/null || true)
if [ "$cmd" != "$last" ]; then
  printf '%s\n' "$cmd" >>"$history_file"
fi

tmp=$(mktemp "${TMPDIR:-/tmp}/tmux-command.XXXXXX") || exit 1
trap 'rm -f "$tmp"' EXIT
printf '%s\n' "$cmd" >"$tmp"

output=$(tmux source-file "$tmp" 2>&1)
rc=$?
if [ "$rc" -ne 0 ] || [ -n "$output" ]; then
  printf '\n%s\n' "$output"
  read -n 1 -s -r -p "Press any key to close..."
fi
exit "$rc"
