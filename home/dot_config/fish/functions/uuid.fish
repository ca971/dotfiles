# @file        home/dot_config/fish/functions/uuid.fish
# @description Generate a UUID v4.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function uuid --description 'Generate a UUID v4'
    if type -q uuidgen
        uuidgen | string lower
    else if type -q python3
        python3 -c 'import uuid; print(uuid.uuid4())'
    else
        echo 'uuid: needs uuidgen or python3' >&2
        return 1
    end
end
