#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/zsh/plugins-extra.zsh
# @description Runtime-conditional zinit plugins and hooks ported from the
#              previous shell setup.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

# Plugins and plugin configuration ported from v1 that need runtime conditions
# or custom hooks. Static plugin declarations remain in definitions/plugins.toml.

[[ -n "${_DOTFILES_PLUGINS_EXTRA_LOADED:-}" ]] && return 0
_DOTFILES_PLUGINS_EXTRA_LOADED=1

# ── OMZ libraries used by other plugins ─────────────────────────────────────
# OMZ snippets are pinned to the same commit as the generated plugin registry.
typeset -gr _DOTFILES_OMZ_COMMIT=00c141115932577ef6b619e18e9238bf3ffdb283
function __dotfiles_omz_snippet() {
  zinit snippet "https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/${_DOTFILES_OMZ_COMMIT}/$1"
}
__dotfiles_omz_snippet lib/functions.zsh
__dotfiles_omz_snippet lib/termsupport.zsh
__dotfiles_omz_snippet lib/directories.zsh

# ── Essential plugins ───────────────────────────────────────────────────────
zinit ice ver"559fee48bb74b75cec8b9887f8f3e046f01d5d8f" wait"0" lucid atload"
  [[ -n \"\${LS_COLORS:-}\" ]] || eval \"\$(dircolors -b 2>/dev/null)\"
  (( \$+functions[_dotfiles_init_atuin] )) && _dotfiles_init_atuin
  (( \$+functions[_dotfiles_init_fzf] )) && _dotfiles_init_fzf
  if [[ -n \"\${_DOTFILES_CARAPACE_CACHE:-}\" ]]; then
    _dotfiles_cached_init \"\$_DOTFILES_CARAPACE_CACHE\" \"\$_DOTFILES_CARAPACE_BIN\" carapace _carapace zsh || true
  fi
"
zinit light chrissicool/zsh-256color

zinit ice wait"0" lucid
__dotfiles_omz_snippet plugins/sudo/sudo.plugin.zsh

zinit ice wait"1" lucid
__dotfiles_omz_snippet plugins/extract/extract.plugin.zsh

zinit ice wait"1" lucid
__dotfiles_omz_snippet plugins/encode64/encode64.plugin.zsh

zinit ice wait"1" lucid
__dotfiles_omz_snippet plugins/urltools/urltools.plugin.zsh

zinit ice wait"1" lucid
__dotfiles_omz_snippet plugins/colored-man-pages/colored-man-pages.plugin.zsh

zinit ice wait"0" lucid
__dotfiles_omz_snippet plugins/safe-paste/safe-paste.plugin.zsh

zinit ice wait"0" lucid atload"
  typeset -g MAGIC_ENTER_GIT_COMMAND='git status -sb && echo \"\" && eza --icons --group-directories-first 2>/dev/null || ls'
  typeset -g MAGIC_ENTER_OTHER_COMMAND='eza --icons --group-directories-first 2>/dev/null || ls -la'
"
__dotfiles_omz_snippet plugins/magic-enter/magic-enter.plugin.zsh

# ── Completions ──────────────────────────────────────────────────────────────
# Homebrew's site-functions and Carapace provide completions. Per-command
# zinit/cache generators were removed to keep one source of truth.

zinit ice wait"2" lucid
__dotfiles_omz_snippet plugins/terraform/terraform.plugin.zsh

if [[ "$ZSH_PLATFORM" == "linux" || "$ZSH_PLATFORM" == "wsl" ]]; then
  zinit ice wait"2" lucid
  __dotfiles_omz_snippet plugins/systemd/systemd.plugin.zsh
fi

if (( $+commands[brew] )); then
  zinit ice wait"2" lucid
  __dotfiles_omz_snippet plugins/brew/brew.plugin.zsh
fi

# ── Navigation ───────────────────────────────────────────────────────────────
if (( $+commands[fzf] )); then
  zinit ice ver"24105b15714bfec37989ed5c5b6e60f572253019" wait"0" lucid
  zinit light Aloxaf/fzf-tab

  _configure_fzf_tab() {
    add-zsh-hook -d precmd _configure_fzf_tab

    zstyle ':fzf-tab:*' fzf-command fzf
    zstyle ':fzf-tab:*' continuous-trigger '/'
    zstyle ':fzf-tab:*' switch-group '<' '>'
    zstyle ':fzf-tab:*' fzf-min-height 15

    zstyle ':fzf-tab:complete:*:*' fzf-preview \
      'if [[ -f $realpath ]]; then
        bat --color=always --style=numbers --line-range=:200 $realpath 2>/dev/null || cat $realpath
      elif [[ -d $realpath ]]; then
        eza --icons --tree --level=1 --color=always $realpath 2>/dev/null || ls -la $realpath
      fi'

    zstyle ':fzf-tab:complete:*:*' fzf-flags \
      '--preview-window=right:50%:wrap' \
      '--height=70%' \
      '--border' \
      '--info=inline'

    zstyle ':fzf-tab:complete:cd:*' fzf-preview \
      'eza --icons --tree --level=1 --color=always $realpath 2>/dev/null || ls -la $realpath'

    zstyle ':fzf-tab:complete:(kill|ps):argument-rest' fzf-preview \
      'ps -p $word -o pid,user,%cpu,%mem,stat,start,time,command 2>/dev/null || echo "Process not found"'
    zstyle ':fzf-tab:complete:(kill|ps):argument-rest' fzf-flags '--preview-window=down:5:wrap'

    zstyle ':fzf-tab:complete:(-parameter-|export|unset|typeset):*' fzf-preview \
      'echo ${(P)word}'

    zstyle ':fzf-tab:complete:git-(add|diff|restore|checkout):*' fzf-preview \
      'git diff --color=always $word 2>/dev/null || echo "No diff"'
    zstyle ':fzf-tab:complete:git-log:*' fzf-preview \
      'git log --oneline --graph --color=always --max-count=20 $word 2>/dev/null'

    zstyle ':fzf-tab:complete:systemctl-*:*' fzf-preview \
      'SYSTEMD_COLORS=1 systemctl status -- $word 2>/dev/null'
  }
  autoload -Uz add-zsh-hook
  add-zsh-hook precmd _configure_fzf_tab
fi

zinit ice wait"1" lucid
__dotfiles_omz_snippet plugins/jump/jump.plugin.zsh

if ! (( $+commands[zoxide] )); then
  zinit ice ver"7f8ff4df11b50a14e3666c7cd212baa399c9b92a" wait"1" lucid
  zinit light agkozak/zsh-z
fi

# ── Extras ───────────────────────────────────────────────────────────────────
autoload -Uz add-zsh-hook

if [[ "$ZSH_IS_SSH" -eq 0 && "$ZSH_IS_CONTAINER" -eq 0 && \
      "$ZSH_PLATFORM" == "darwin" ]] && (( $+commands[terminal-notifier] )); then
  _notify_preexec() {
    _NOTIFY_CMD_START=$SECONDS
    _NOTIFY_CMD_NAME="${1// */}"
  }

  _notify_precmd() {
    local exit_code=$?
    local duration=$(( SECONDS - ${_NOTIFY_CMD_START:-$SECONDS} ))
    local threshold=30

    if [[ -n "$_NOTIFY_CMD_NAME" ]] && (( duration >= threshold )); then
      if (( exit_code == 0 )); then
        terminal-notifier -title "✅ Finished in ${duration}s" \
          -message "$_NOTIFY_CMD_NAME" -sound default 2>/dev/null
      else
        terminal-notifier -title "❌ Failed in ${duration}s (code: $exit_code)" \
          -message "$_NOTIFY_CMD_NAME" -sound Basso 2>/dev/null
      fi
    fi

    unset _NOTIFY_CMD_START _NOTIFY_CMD_NAME
  }

  add-zsh-hook preexec _notify_preexec
  add-zsh-hook precmd _notify_precmd
fi

zinit ice ver"729a2408fb129bcda7e8a21ae7bf349fe295b634" wait"2" lucid atload"
  export LESS_TERMCAP_mb=\$'\\e[1;31m'
  export LESS_TERMCAP_md=\$'\\e[1;36m'
  export LESS_TERMCAP_me=\$'\\e[0m'
  export LESS_TERMCAP_so=\$'\\e[01;33m'
  export LESS_TERMCAP_se=\$'\\e[0m'
  export LESS_TERMCAP_us=\$'\\e[1;32m'
  export LESS_TERMCAP_ue=\$'\\e[0m'
"
zinit light zdharma-continuum/null

if ! (( $+commands[delta] )); then
  zinit ice ver"a47a36b27b9787d1ef86f2830b0acdaa99d5d8e8" wait"2" lucid as"program" pick"bin/git-dsf"
  zinit light zdharma-continuum/zsh-diff-so-fancy
fi

if [[ "$ZSH_PLATFORM" == "linux" || "$ZSH_PLATFORM" == "wsl" ]]; then
  case "$ZSH_DISTRO" in
    ubuntu|debian)
      if [[ -f /etc/zsh_command_not_found ]]; then
        zinit ice wait"2" lucid
        __dotfiles_omz_snippet plugins/command-not-found/command-not-found.plugin.zsh
      fi
      ;;
    arch|manjaro|endeavouros)
      if (( $+commands[pkgfile] )); then
        zinit ice wait"2" lucid
        __dotfiles_omz_snippet plugins/command-not-found/command-not-found.plugin.zsh
      fi
      ;;
  esac
fi

# `git flow version` forks git (~14 ms). Cache the negative/positive result
# keyed by the git binary path and mtime so only the first shell pays it.
function _dotfiles_git_flow_available() {
  if (( $+commands[git-flow] )); then
    return 0
  fi
  local git_bin="${commands[git]:-git}"
  local cache="${ZSH_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/zsh}/git-flow-available"
  local stamp="${cache}.stamp"
  if [[ -r "$cache" && -r "$stamp" && "$(<"$stamp")" == "$git_bin" && ! "$git_bin" -nt "$cache" ]]; then
    [[ "$(<"$cache")" == 1 ]]
    return
  fi
  local available=0
  if git flow version >/dev/null 2>&1; then
    available=1
  fi
  print -r -- "$available" >| "$cache" 2>/dev/null || true
  print -r -- "$git_bin" >| "$stamp" 2>/dev/null || true
  (( available ))
}

if _dotfiles_git_flow_available; then
  zinit ice wait"2" lucid
  __dotfiles_omz_snippet plugins/git-flow/git-flow.plugin.zsh
fi

if [[ "${ZSH_VI_MODE:-0}" -eq 1 ]]; then
  zinit ice ver"c424a86cd0c7bdf715a9843c842b33b681d35792" depth=1 wait"1" lucid atload"
    export KEYTIMEOUT=1
    VI_MODE_RESET_PROMPT_ON_MODE_CHANGE=true
    VI_MODE_SET_CURSOR=true
  "
  zinit light jeffreytse/zsh-vi-mode
fi

if [[ "$ZSH_IS_SSH" -eq 0 && "$ZSH_IS_CONTAINER" -eq 0 ]] && (( $+commands[fzf] )); then
  zinit ice ver"0fbb2e48e07218c5a2776100a4c708b21cb06688" wait"3" lucid
  zinit light b4b4r07/emoji-cli 2>/dev/null || true
fi

# Final completion replay after all turbo-loaded completion plugins.
zinit ice ver"729a2408fb129bcda7e8a21ae7bf349fe295b634" wait"3" lucid atload"
  zicompinit
  zicdreplay
  (( \$+functions[__zoxide_refresh] )) && __zoxide_refresh
"
zinit light zdharma-continuum/null
