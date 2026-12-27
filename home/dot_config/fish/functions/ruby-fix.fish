# @file        home/dot_config/fish/functions/ruby-fix.fish
# @description Reinstall the latest Ruby with mise.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function ruby-fix --description 'Reinstall the latest Ruby with mise'
    mise uninstall ruby@latest; and mise install ruby@latest
end
