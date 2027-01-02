#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/zsh/lazy-tools.zsh
# @description Registry and loader for rare tool integrations. Files listed
#              here are skipped by dot_zshrc and sourced on first use, while
#              the active terminal integration stays eager.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc, tools/
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_DOTFILES_LAZY_TOOLS_LOADED:-}" ]] && return 0
readonly _DOTFILES_LAZY_TOOLS_LOADED=1

# Files are kept in alphabetical order. The loader walks them in reverse so
# that a later definition wins, matching the historical source order.
typeset -ga _DOTFILES_LAZY_TOOLS=(
  act.zsh
  alacritty.zsh
  btop.zsh
  chezmoi.zsh
  colima.zsh
  delta.zsh
  difftastic.zsh
  dive.zsh
  fastfetch.zsh
  ghostty.zsh
  glow.zsh
  gpg.zsh
  helm.zsh
  iterm.zsh
  kitty.zsh
  kubernetes.zsh
  lazygit.zsh
  lnav.zsh
  nix.zsh
  sops.zsh
  ssh.zsh
  terraform.zsh
  tldr.zsh
  topgrade.zsh
  trivy.zsh
  wezterm.zsh
  yazi.zsh
  yt-dlp.zsh
)

# @description Identify the terminal integration that should remain eager.
#              Other terminal integrations are loaded on first use.
# @return      string or empty
function _dotfiles_active_terminal_tool() {
  if [[ -n "${KITTY_PID:-}" || -n "${KITTY_INSTALLATION_DIR:-}" || "${TERM:-}" == "xterm-kitty" ]]; then
    print -r -- kitty.zsh
  elif [[ -n "${GHOSTTY_RESOURCES_DIR:-}" || "${TERM_PROGRAM:-}" == "ghostty" ]]; then
    print -r -- ghostty.zsh
  elif [[ -n "${WEZTERM_EXECUTABLE:-}" || "${TERM_PROGRAM:-}" == "WezTerm" ]]; then
    print -r -- wezterm.zsh
  elif [[ -n "${ALACRITTY_SOCKET:-}" || "${TERM_PROGRAM:-}" == "Alacritty" || "${TERM:-}" == "alacritty" ]]; then
    print -r -- alacritty.zsh
  elif [[ "${TERM_PROGRAM:-}" == "iTerm.app" || "${LC_TERMINAL:-}" == "iTerm2" ]]; then
    print -r -- iterm.zsh
  fi
}

typeset -g _DOTFILES_ACTIVE_TERMINAL_TOOL
_DOTFILES_ACTIVE_TERMINAL_TOOL="$(_dotfiles_active_terminal_tool)"

# @description Load one tool by basename or path.
# @return      0 on success, 1 when the tool file is missing.
function _dotfiles_lazy_load_tool() {
  local name="${1%.zsh}"
  local path="${DOTFILES_DIR}/tools/${name}.zsh"

  if [[ ! -r "$path" ]]; then
    print -u2 -r -- "load-tool: unknown tool: $name"
    return 1
  fi

  source "$path"
}

# @description Check whether a tool file defines the given command name.
# @return      0 when a function or alias definition is found.
function _dotfiles_lazy_matches_command() {
  setopt localoptions extendedglob
  local path="$1"
  local command_name="$2"
  local content

  content=$'\n'$(<"$path")
  [[ "$content" == *$'\n'[[:space:]]#"function ${command_name}("* ||
     "$content" == *$'\n'[[:space:]]#"function ${command_name} "* ||
     "$content" == *$'\n'[[:space:]]#"${command_name}()"* ||
     "$content" == *$'\n'[[:space:]]#"${command_name} ()"* ||
     "$content" == *$'\n'[[:space:]]#"alias ${command_name}="* ||
     "$content" == *$'\n'[[:space:]]#"alias -- ${command_name}="* ||
     "$content" == *$'\n'[[:space:]]#"alias ${command_name} "* ||
     "$content" == *$'\n'[[:space:]]#"alias -- ${command_name} "* ||
     "$content" == *$'\n'[[:space:]]#"alias '${command_name}'="* ||
     "$content" == *$'\n'[[:space:]]#"alias -- '${command_name}'="* ||
     "$content" == *$'\n'[[:space:]]#"alias \"${command_name}\"="* ||
     "$content" == *$'\n'[[:space:]]#"alias -- \"${command_name}\"="* ]]
}

# @description Find and load the lazy tool that defines a missing command.
# @return      0 when a function or alias becomes available.
function _dotfiles_lazy_try_load() {
  local command_name="$1"
  local file
  local path
  local index

  for (( index = ${#_DOTFILES_LAZY_TOOLS}; index > 0; index-- )); do
    file="${_DOTFILES_LAZY_TOOLS[index]}"
    path="${DOTFILES_DIR}/tools/${file}"
    [[ -r "$path" ]] || continue
    _dotfiles_lazy_matches_command "$path" "$command_name" || continue

    source "$path"
    if (( $+functions[$command_name] || $+aliases[$command_name] )); then
      return 0
    fi
  done

  # Function-only helpers live in functions/ and are loaded on first use.
  for path in "${DOTFILES_DIR}"/functions/*.zsh(N); do
    [[ -r "$path" ]] || continue
    _dotfiles_lazy_matches_command "$path" "$command_name" || continue

    source "$path"
    if (( $+functions[$command_name] || $+aliases[$command_name] )); then
      return 0
    fi
  done

  return 1
}

# @description Public manual loader for a rare or inactive tool.
function load-tool() {
  if (( $# == 0 )); then
    print -u2 -r -- "usage: load-tool <tool>"
    return 1
  fi
  _dotfiles_lazy_load_tool "$1"
}

# @description Load a rare tool when its exported command is invoked.
function command_not_found_handler() {
  local command_name="$1"
  shift

  if _dotfiles_lazy_try_load "$command_name"; then
    if (( $+aliases[$command_name] )); then
      eval "$command_name ${(q)@}"
      return $?
    fi
    if (( $+functions[$command_name] )); then
      "$command_name" "$@"
      return $?
    fi
    if (( $+commands[$command_name] )); then
      "$command_name" "$@"
      return $?
    fi
  fi

  print -u2 -r -- "zsh: command not found: $command_name"
  return 127
}

# ksh is an external Korn shell. Preserve the Kubernetes helper override while
# keeping the Kubernetes integration lazy.
if (( $+commands[kubectl] )); then
  function ksh() {
    unfunction ksh 2>/dev/null
    _dotfiles_lazy_load_tool kubernetes
    if (( $+functions[ksh] )); then
      ksh "$@"
    else
      command ksh "$@"
    fi
  }

  # ktop is generated as an alias before tools are loaded; remove it so the
  # Kubernetes helper can still supersede it when kubectl is available.
  unalias ktop 2>/dev/null
  function ktop() {
    unfunction ktop 2>/dev/null
    _dotfiles_lazy_load_tool kubernetes
    if (( $+functions[ktop] )); then
      ktop "$@"
    else
      kubectl top pods "$@"
    fi
  }
fi
