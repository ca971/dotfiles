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
zinit for \
  OMZL::functions.zsh \
  OMZL::termsupport.zsh \
  OMZL::directories.zsh

# ── Essential plugins ───────────────────────────────────────────────────────
zinit ice wait"0" lucid atload"
  [[ -n \"\${LS_COLORS:-}\" ]] || eval \"\$(dircolors -b 2>/dev/null)\"
"
zinit light chrissicool/zsh-256color

zinit ice wait"0" lucid
zinit snippet OMZP::sudo

zinit ice wait"1" lucid
zinit snippet OMZP::extract

zinit ice wait"1" lucid
zinit snippet OMZP::encode64

zinit ice wait"1" lucid
zinit snippet OMZP::urltools

zinit ice wait"1" lucid
zinit snippet OMZP::colored-man-pages

zinit ice wait"0" lucid
zinit snippet OMZP::safe-paste

zinit ice wait"0" lucid atload"
  typeset -g MAGIC_ENTER_GIT_COMMAND='git status -sb && echo \"\" && eza --icons --group-directories-first 2>/dev/null || ls'
  typeset -g MAGIC_ENTER_OTHER_COMMAND='eza --icons --group-directories-first 2>/dev/null || ls -la'
"
zinit snippet OMZP::magic-enter

# ── Completion plugins and dynamic completion generators ───────────────────
zinit ice wait"1" lucid as"completion"
zinit snippet OMZP::docker/completions/_docker

zinit ice wait"1" lucid as"completion"
zinit snippet OMZP::docker-compose/_docker-compose

if has kubectl; then
  zinit ice wait"1" lucid as"completion" nocomp noupdate id-as"kubectl-completion" \
    atclone"kubectl completion zsh > _kubectl" atpull"%atclone" run-atpull
  zinit light zdharma-continuum/null
fi

if has helm; then
  zinit ice wait"2" lucid as"completion" nocomp noupdate id-as"helm-completion" \
    atclone"helm completion zsh > _helm" atpull"%atclone" run-atpull
  zinit light zdharma-continuum/null
fi

if has rustup; then
  zinit ice wait"2" lucid as"completion" nocomp noupdate id-as"rustup-completion" \
    atclone"rustup completions zsh > _rustup; rustup completions zsh cargo > _cargo" \
    atpull"%atclone" run-atpull
  zinit light zdharma-continuum/null
fi

if has gh; then
  zinit ice wait"2" lucid as"completion" nocomp noupdate id-as"gh-completion" \
    atclone"gh completion -s zsh > _gh" atpull"%atclone" run-atpull
  zinit light zdharma-continuum/null
fi

if has just; then
  zinit ice wait"2" lucid as"completion" nocomp noupdate id-as"just-completion" \
    atclone"just --completions zsh > _just" atpull"%atclone" run-atpull
  zinit light zdharma-continuum/null
fi

if has podman; then
  zinit ice wait"2" lucid as"completion" nocomp noupdate id-as"podman-completion" \
    atclone"podman completion zsh > _podman" atpull"%atclone" run-atpull
  zinit light zdharma-continuum/null
fi

if has topgrade; then
  zinit ice wait"2" lucid as"completion" nocomp noupdate id-as"topgrade-completion" \
    atclone"topgrade --gen-completion zsh > _topgrade 2>/dev/null || true" \
    atpull"%atclone" run-atpull
  zinit light zdharma-continuum/null
fi

zinit ice wait"2" lucid as"completion"
zinit snippet OMZP::pip/_pip

zinit ice wait"2" lucid
zinit snippet OMZP::terraform

if [[ "$ZSH_PLATFORM" == "linux" || "$ZSH_PLATFORM" == "wsl" ]]; then
  zinit ice wait"2" lucid
  zinit snippet OMZP::systemd
fi

if has brew; then
  zinit ice wait"2" lucid
  zinit snippet OMZP::brew
fi

# ── Navigation ───────────────────────────────────────────────────────────────
if has fzf; then
  zinit ice wait"0" lucid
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
zinit snippet OMZP::jump

if ! has zoxide; then
  zinit ice wait"1" lucid
  zinit light agkozak/zsh-z
fi

# ── Extras ───────────────────────────────────────────────────────────────────
autoload -Uz add-zsh-hook

if [[ "$ZSH_IS_SSH" -eq 0 && "$ZSH_IS_CONTAINER" -eq 0 && \
      "$ZSH_PLATFORM" == "darwin" ]] && has terminal-notifier; then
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

zinit ice wait"2" lucid atload"
  export LESS_TERMCAP_mb=\$'\\e[1;31m'
  export LESS_TERMCAP_md=\$'\\e[1;36m'
  export LESS_TERMCAP_me=\$'\\e[0m'
  export LESS_TERMCAP_so=\$'\\e[01;33m'
  export LESS_TERMCAP_se=\$'\\e[0m'
  export LESS_TERMCAP_us=\$'\\e[1;32m'
  export LESS_TERMCAP_ue=\$'\\e[0m'
"
zinit light zdharma-continuum/null

if ! has delta; then
  zinit ice wait"2" lucid as"program" pick"bin/git-dsf"
  zinit light zdharma-continuum/zsh-diff-so-fancy
fi

zinit ice wait"2" lucid atload"
  zstyle ':omz:plugins:ssh-agent' quiet yes
  zstyle ':omz:plugins:ssh-agent' lazy yes
"
zinit snippet OMZP::ssh-agent

if [[ "$ZSH_PLATFORM" == "linux" || "$ZSH_PLATFORM" == "wsl" ]]; then
  case "$ZSH_DISTRO" in
    ubuntu|debian)
      if [[ -f /etc/zsh_command_not_found ]]; then
        zinit ice wait"2" lucid
        zinit snippet OMZP::command-not-found
      fi
      ;;
    arch|manjaro|endeavouros)
      if has pkgfile; then
        zinit ice wait"2" lucid
        zinit snippet OMZP::command-not-found
      fi
      ;;
  esac
fi

if has git-flow || git flow version >/dev/null 2>&1; then
  zinit ice wait"2" lucid
  zinit snippet OMZP::git-flow
fi

if [[ "${ZSH_VI_MODE:-0}" -eq 1 ]]; then
  zinit ice depth=1 wait"1" lucid atload"
    export KEYTIMEOUT=1
    VI_MODE_RESET_PROMPT_ON_MODE_CHANGE=true
    VI_MODE_SET_CURSOR=true
  "
  zinit light jeffreytse/zsh-vi-mode
fi

if [[ "$ZSH_IS_SSH" -eq 0 && "$ZSH_IS_CONTAINER" -eq 0 ]] && has fzf; then
  zinit ice wait"3" lucid
  zinit light b4b4r07/emoji-cli 2>/dev/null || true
fi

# Final completion replay after all turbo-loaded completion plugins.
zinit ice wait"3" lucid atload"
  zicompinit
  zicdreplay
  (( \$+functions[__zoxide_refresh] )) && __zoxide_refresh
"
zinit light zdharma-continuum/null
