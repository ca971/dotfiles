# @file        home/dot_config/fish/functions/fish-update.fish
# @description Universal fish update orchestrator (config, SSOT, plugins, tools, system).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md, functions/update.zsh

function fish-update --description 'Update fish config, SSOT, plugins, tools and system packages'
    set -l scope all
    test (count $argv) -ge 1; and set scope $argv[1]
    set -l steps_total 0
    set -l steps_ok 0
    set -l steps_fail 0
    set -l start (date +%s)

    function __fish_update_step --no-scope-shadowing
        set -l name $argv[1]
        set -l rest $argv[2..-1]
        set steps_total (math $steps_total + 1)
        printf '  [%d] %s...' $steps_total $name
        if $rest >/dev/null 2>&1
            printf ' ✅\n'
            set steps_ok (math $steps_ok + 1)
        else
            printf ' ❌\n'
            set steps_fail (math $steps_fail + 1)
        end
    end

    printf '\n  🔄 Fish Update — scope: %s\n' $scope
    printf '  ═══════════════════════════════════\n\n'

    if test "$scope" = all -o "$scope" = config
        __fish_update_step 'Pull dotfiles from Git' git -C $DOTFILES_DIR pull --rebase --autostash
    end
    if test "$scope" = all -o "$scope" = ssot
        __fish_update_step 'Regenerate SSOT files' sh -c 'cd "$1" && just generate' _ $DOTFILES_DIR
    end
    if test "$scope" = all -o "$scope" = plugins
        if type -q fisher
            __fish_update_step 'Update fisher plugins' fisher update
        end
    end
    if test "$scope" = all -o "$scope" = tools
        if type -q mise
            __fish_update_step 'Upgrade mise tools' mise upgrade --yes
        end
        if type -q atuin
            __fish_update_step 'Sync Atuin history' atuin sync
        end
        if type -q tldr
            __fish_update_step 'Update TLDR cache' tldr --update
        end
    end
    if test "$scope" = all -o "$scope" = system
        if type -q topgrade
            __fish_update_step 'System upgrade (topgrade)' topgrade --yes --cleanup
        end
    end

    set -l elapsed (math (date +%s) - $start)
    printf '\n  ═══════════════════════════════════\n'
    printf '  Total:   %d steps\n' $steps_total
    printf '  Success: %d ✅\n' $steps_ok
    if test $steps_fail -gt 0
        printf '  Failed:  %d ❌\n' $steps_fail
    end
    printf '  Time:    %ds\n' $elapsed
    printf '  ═══════════════════════════════════\n\n'

    functions --erase __fish_update_step
    if test $steps_fail -gt 0
        echo '  Some update steps failed — check output above' >&2
        return 1
    end
    echo '  All updates completed successfully'
end
