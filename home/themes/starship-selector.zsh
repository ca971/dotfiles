#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/themes/starship-selector.zsh
# @description ZSH wrapper — sources the POSIX theme selector. The POSIX
#              selector is deployed next to this wrapper. @repository
#              https://github.com/ca971/dotfiles.git @author ca971 @license
#              MIT
# @author      ca971
# @license     MIT
# @since       2025-07-15
# @see         README.md
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_STARSHIP_SELECTOR_LOADED:-}" ]] && return 0
readonly _ZSH_STARSHIP_SELECTOR_LOADED=1

# Source the sibling POSIX selector.  It resolves its TOML files under
# ${DOTFILES_DIR}/themes, which remains the repository theme directory.
_starship_selector_dir="${${(%):-%x}:h}"
if [[ -f "${_starship_selector_dir}/starship-selector.sh" ]]; then
  source "${_starship_selector_dir}/starship-selector.sh"
fi
unset _starship_selector_dir
