#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/zsh/core/04-completion.zsh
# @description ZSH completion system (compsys) configuration. Sets up the
#              powerful zsh completion system with smart caching, fuzzy
#              matching, grouping, and visual styling. This is the native
#              completion layer; Carapace integration is in
#              tools/carapace.zsh.
# @author      ca971
# @license     MIT
# @since       2025-07-14
# @see         https://zsh.sourceforge.io/Doc/Release/Completion-System.html
# ═══════════════════════════════════════════════════════════════════════════

# ── Guard: prevent double-sourcing ───────────────────────────────────────────
[[ -n "${_ZSH_CORE_COMPLETION_LOADED:-}" ]] && return 0
readonly _ZSH_CORE_COMPLETION_LOADED=1


# ═══════════════════════════════════════════════════════════════════════════
# COMPLETION DUMP FILE — XDG-COMPLIANT CACHE
# ═══════════════════════════════════════════════════════════════════════════

# @description Path to the completion dump file (cached state of compinit)
typeset -g _ZSH_COMPDUMP="${ZSH_CACHE_DIR}/zcompdump-${ZSH_VERSION}"

# Non-interactive sourcing (tests, hooks) cannot answer compinit's insecure
# directory prompt. Interactive shells keep the normal security check.
typeset -a _ZSH_COMPINIT_OPTS
[[ -o interactive ]] || _ZSH_COMPINIT_OPTS=(-i)
# Explicit test/CI hook: temporary homes under a world-writable /tmp make
# compinit's security audit prompt interactively. Never set this in a normal shell.
if [[ -n "${DOTFILES_ZSH_SKIP_COMPINIT_AUDIT:-}" ]]; then
  _ZSH_COMPINIT_OPTS=(-i)
fi

# Builtin stat/time helpers: GNU coreutils `stat` often precedes BSD `stat` in
# PATH on macOS, so `stat -f%m` silently failed and made the dump look ancient.
zmodload -F zsh/stat b:zstat 2>/dev/null
zmodload -F zsh/datetime p:EPOCHSECONDS 2>/dev/null

# ═══════════════════════════════════════════════════════════════════════════
# COMPLETION DIRECTORIES — ADDITIONAL FUNCTION PATHS
# ═══════════════════════════════════════════════════════════════════════════

# @description Add custom completion directories to fpath
typeset -gU fpath

# -- User completions
[[ -d "${ZDOTDIR}/completions" ]] && fpath=("${ZDOTDIR}/completions" $fpath)

# -- Homebrew completions (macOS / Linuxbrew)
if [[ -n "${HOMEBREW_PREFIX:-}" ]]; then
  [[ -d "${HOMEBREW_PREFIX}/share/zsh/site-functions" ]] && \
    fpath=("${HOMEBREW_PREFIX}/share/zsh/site-functions" $fpath)
  [[ -d "${HOMEBREW_PREFIX}/share/zsh-completions" ]] && \
    fpath=("${HOMEBREW_PREFIX}/share/zsh-completions" $fpath)
fi

# -- Nix completions
for _nix_completion_dir in \
  "${HOME}/.nix-profile/share/zsh/site-functions" \
  "/nix/var/nix/profiles/default/share/zsh/site-functions" \
  "/run/current-system/sw/share/zsh/site-functions"; do
  [[ -d "$_nix_completion_dir" ]] && fpath=("$_nix_completion_dir" $fpath)
done
unset _nix_completion_dir

# ═══════════════════════════════════════════════════════════════════════════
# INITIALIZE COMPLETION SYSTEM
# ═══════════════════════════════════════════════════════════════════════════

# @description Load and initialize the completion system with caching.
#              Only regenerates the dump file once per day to avoid slow
#              startup from scanning all completion functions.
autoload -Uz compinit

# -- Check if dump file needs regeneration (older than 24 hours) or if a
#    custom completion file changed since the last full scan. A sidecar stamp
#    records the last full scan: compinit only rewrites the dump when its
#    content changes, so the dump mtime alone can stay stale and force a full
#    compaudit on every shell.
if [[ -f "$_ZSH_COMPDUMP" ]]; then
  local _dump_age=86401 _dump_stamp="${_ZSH_COMPDUMP}.stamp"
  if [[ -r "$_dump_stamp" ]]; then
    _dump_age=$(( ${EPOCHSECONDS:-0} - $(<"$_dump_stamp") ))
  fi
  if [[ -d "${ZDOTDIR}/completions" ]]; then
    local _completion_file
    for _completion_file in "${ZDOTDIR}/completions"/_*(N); do
      if [[ "$_completion_file" -nt "$_dump_stamp" ]]; then
        _dump_age=86401
        break
      fi
    done
    unset _completion_file
  fi
  if (( _dump_age > 86400 )); then
    # -- Older than 24h: full regeneration
    compinit "${_ZSH_COMPINIT_OPTS[@]}" -d "$_ZSH_COMPDUMP"
    zcompile "$_ZSH_COMPDUMP" 2>/dev/null || true
    print -r -- "${EPOCHSECONDS:-$(date +%s)}" >| "$_dump_stamp" 2>/dev/null || true
  else
    # -- Recent: load without security check for speed
    compinit "${_ZSH_COMPINIT_OPTS[@]}" -C -d "$_ZSH_COMPDUMP"
  fi
  unset _dump_age _dump_stamp
else
  # -- No dump file: full initialization
  compinit "${_ZSH_COMPINIT_OPTS[@]}" -d "$_ZSH_COMPDUMP"
  zcompile "$_ZSH_COMPDUMP" 2>/dev/null || true
  print -r -- "${EPOCHSECONDS:-$(date +%s)}" >| "${_ZSH_COMPDUMP}.stamp" 2>/dev/null || true
fi

# User completions are scanned into the compdump by compinit (the fpath entry
# above). Only fall back to manual registration when the dump is missing a
# custom completion, which keeps warm startup free of 17 compdef calls.
if (( $+functions[compdef] )) && (( ${+_comps[dot]} == 0 )); then
  local _dotfiles_comp
  for _dotfiles_comp in "${ZDOTDIR}/completions"/_*(N); do
    autoload -Uz "${_dotfiles_comp:t}"
    case "${_dotfiles_comp:t}" in
      _git_*) ;; # git <subcommand> dispatch (autoloaded, not a command of its own)
      *) compdef "${_dotfiles_comp:t}" "${${_dotfiles_comp:t}#_}" ;;
    esac
  done
  unset _dotfiles_comp
fi

# Autoload the git-subcommand wrappers (e.g. _git_hooks for `git hooks`).
# They are not registered for direct git-* commands; the hyphen files above
# handle those, while zsh's _git dispatches through the underscore names.
if (( $+functions[compdef] )); then
  local _dotfiles_comp
  for _dotfiles_comp in "${ZDOTDIR}/completions"/_git_*(N); do
    autoload -Uz "${_dotfiles_comp:t}"
  done
  unset _dotfiles_comp
fi

# ═══════════════════════════════════════════════════════════════════════════
# COMPLETION STYLES (ZSTYLE)
# ═══════════════════════════════════════════════════════════════════════════

# ── General ──────────────────────────────────────────────────────────────────

# @description Use caching for expensive completions
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "${ZSH_CACHE_DIR}/zcompcache"

# @description Select completers in priority order
zstyle ':completion:*' completer _extensions _complete _approximate _ignored

# @description Complete options after -- for all commands
zstyle ':completion:*' complete-options true

# ── Matching & Fuzzy ─────────────────────────────────────────────────────────

# @description Smart case-insensitive and fuzzy matching
#   1. Try exact match
#   2. Try case-insensitive
#   3. Try partial word completion (f.b → foo-bar)
#   4. Try substring matching
zstyle ':completion:*' matcher-list \
  '' \
  'm:{a-zA-Z}={A-Za-z}' \
  'r:|[._-]=* r:|=*' \
  'l:|=* r:|=*'

# @description Maximum errors allowed for approximate matching (scales with word length)
zstyle ':completion:*:approximate:*' max-errors 2 numeric

# ── Formatting & Display ────────────────────────────────────────────────────

# @description Group completion results by category
zstyle ':completion:*' group-name ''

# @description Format strings for different completion contexts
zstyle ':completion:*:descriptions' format '%F{yellow}── %d ──%f'
zstyle ':completion:*:corrections'  format '%F{green}── %d (errors: %e) ──%f'
zstyle ':completion:*:messages'     format '%F{blue}── %d ──%f'
zstyle ':completion:*:warnings'     format '%F{red}── No matches found ──%f'

# @description Use a visual menu for completion selection
zstyle ':completion:*' menu select

# @description Show descriptions for options
zstyle ':completion:*' verbose true

# @description List completion results with colors (LS_COLORS)
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS:-}"

# @description Squeeze consecutive slashes in paths
zstyle ':completion:*' squeeze-slashes true

# ── File & Directory Completion ──────────────────────────────────────────────

# @description Complete files with common patterns
zstyle ':completion:*:*:*:*:files' ignored-patterns \
  '*.pyc' '*.pyo' '__pycache__' \
  '*.o' '*.obj' '*.a' '*.lib' \
  '.DS_Store' 'Thumbs.db' \
  '*.zwc' '*.zwc.old' \
  'node_modules' '.git'

# @description Directories first in file listing
zstyle ':completion:*' list-dirs-first true

# @description Special completion for cd — only directories
zstyle ':completion:*:cd:*' tag-order local-directories directory-stack path-directories

# @description Use full path expansion for cd
zstyle ':completion:*:cd:*' ignore-parents parent pwd

# ── Process Completion ───────────────────────────────────────────────────────

# @description Show process details in kill completion
zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#) ([0-9a-z-]#)*=01;34=0=01'
zstyle ':completion:*:*:kill:*' menu yes select
zstyle ':completion:*:*:kill:*' force-list always
zstyle ':completion:*:*:kill:*' insert-ids single

# @description Show all user processes in kill/signal completion
if [[ "$ZSH_PLATFORM" == "darwin" ]]; then
  zstyle ':completion:*:processes' command 'ps -u $USER -o pid,stat,%cpu,%mem,cputime,command'
else
  zstyle ':completion:*:processes' command 'ps -u $USER -o pid,stat,%cpu,%mem,time,args'
fi

# ── SSH / Hosts Completion ───────────────────────────────────────────────────

# @description Gather hosts from SSH config and known_hosts
zstyle ':completion:*:ssh:*' hosts off  # Disable slow hostname lookups
zstyle ':completion:*:scp:*' hosts off

# @description Use SSH config for host completion
if [[ -f "${HOME}/.ssh/config" ]] || [[ -f "${XDG_CONFIG_HOME}/ssh/config" ]]; then
  zstyle ':completion:*:ssh:*' config true
fi

# ── Man Pages ────────────────────────────────────────────────────────────────

# @description Complete man pages by section
zstyle ':completion:*:manuals'   separate-sections true
zstyle ':completion:*:manuals.*' insert-sections   true

# ── User Completion ──────────────────────────────────────────────────────────

# @description Complete users (limit to relevant users)
zstyle ':completion:*:*:*:users' ignored-patterns \
  avahi bin colord daemon dbus ftp gdm haldaemon halt http \
  mail messagebus mysql nobody ntp polkitd postfix postgres \
  pulse rtkit sddm shutdown squid sshd sync systemd-bus-proxy \
  systemd-coredump systemd-journal-gateway systemd-journal-remote \
  systemd-journal-upload systemd-network systemd-resolve systemd-timesync \
  usbmux uuidd www-data '_*'

# ── Docker / Kubernetes ─────────────────────────────────────────────────────

# @description Docker container/image name completion caching
zstyle ':completion:*:*:docker:*' option-stacking yes
zstyle ':completion:*:*:docker-*:*' option-stacking yes

# ── Environment Variables ───────────────────────────────────────────────────

# @description Sort environment variable completion
zstyle ':completion:*:-tilde-:*' group-order 'named-directories' \
  'path-directories' 'users' 'expand'

# ═══════════════════════════════════════════════════════════════════════════
# COMPLETION INITIALIZATION POST-PROCESSING
# ═══════════════════════════════════════════════════════════════════════════

# @description Load bash-compatible completions if needed
autoload -Uz bashcompinit && bashcompinit
unset _ZSH_COMPINIT_OPTS
