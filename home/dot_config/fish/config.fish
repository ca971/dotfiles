# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/fish/config.fish
# @description Fish interactive configuration managed by chezmoi; delegates
#              to the shared Fish tree.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         README.md
# ═══════════════════════════════════════════════════════════════════════════

# ~/.config/fish/config.fish — managed by chezmoi
# Delegate to the v1-compatible shell tree in the dotfiles repository.
set -q DOTFILES_DIR; or set -gx DOTFILES_DIR "$HOME/dev/src/github.com/ca971/dotfiles"
if test -f "$DOTFILES_DIR/shells/fish/config.fish"
    source "$DOTFILES_DIR/shells/fish/config.fish"
end
