# @file        home/dot_config/fish/functions/choose.fish
# @description Ask the user to select from a list of options.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function choose --description 'Ask the user to select from a list of options'
    set -l prompt $argv[1]
    set -l options $argv[2..-1]

    printf '\n  %s\n\n' "$prompt"

    set -l i 1
    set -l total (count $options)
    while test $i -le $total
        printf '  %d) %s\n' $i $options[$i]
        set i (math $i + 1)
    end

    printf '\n  Choice [1-%d]: ' $total
    set -l choice ''
    read -l choice

    if string match -qr '^[0-9]+$' -- "$choice"; and test "$choice" -ge 1; and test "$choice" -le $total
        printf '%s' $options[$choice]
        return (math $choice - 1)
    end
    return 255
end
