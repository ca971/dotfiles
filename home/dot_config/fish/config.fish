# ~/.config/fish/config.fish — managed by chezmoi
# Delegate to the v1-compatible shell tree in the dotfiles repository.
set -q DOTFILES_DIR; or set -gx DOTFILES_DIR "$HOME/dotfiles"
if test -f "$DOTFILES_DIR/shells/fish/config.fish"
    source "$DOTFILES_DIR/shells/fish/config.fish"
end
