# @file        home/dot_config/fish/functions/docker-rmi-dangling.fish
# @description Remove all dangling (untagged) images.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function docker-rmi-dangling --description 'Remove all dangling (untagged) images'
    set -l rt docker
    test -n "$CONTAINER_RUNTIME"; and set rt $CONTAINER_RUNTIME
    set -l images (command $rt images -q --filter 'dangling=true')

    if test -n "$images"
        printf '%s\n' $images | command xargs $rt rmi
        echo 'Dangling images removed' >&2
    else
        echo 'No dangling images' >&2
    end
end
