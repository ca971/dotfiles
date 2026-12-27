# @file        home/dot_config/fish/functions/k-secret-create.fish
# @description Create or update a generic secret; values are read from hidden stdin prompts.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function k-secret-create --description 'Create or update a generic secret from hidden stdin prompts'
    set -l name $argv[1]
    if test -z "$name"; or test (count $argv) -lt 2
        echo 'Usage: k-secret-create <name> <key> [key ...]' >&2
        echo 'Values are prompted for; do not pass them as arguments.' >&2
        return 1
    end
    set -l keys $argv[2..-1]

    for key in $keys
        if string match -q -- '*=*' "$key"
            echo 'Secret values must not be passed as arguments.' >&2
            echo 'Usage: k-secret-create <name> <key> [key ...] (values are prompted)' >&2
            return 1
        end
        if not string match -qr '^[A-Za-z0-9._-]+$' -- "$key"
            echo "Invalid secret key: $key" >&2
            return 1
        end
    end

    if not string match -qr '^[a-z0-9]([-a-z0-9]*[a-z0-9])?(\.[a-z0-9]([-a-z0-9]*[a-z0-9])?)*$' -- "$name"
        echo "Invalid secret name: $name" >&2
        return 1
    end

    set -l tmpdir /tmp
    test -n "$TMPDIR"; and set tmpdir $TMPDIR
    set -l manifest (command mktemp "$tmpdir/dotfiles-k8s-secret.XXXXXX")
    if test $status -ne 0; or test -z "$manifest"
        echo 'Could not create private temporary manifest' >&2
        return 1
    end
    command chmod 600 "$manifest" 2>/dev/null

    set -l lines 'apiVersion: v1' 'kind: Secret' 'metadata:' "  name: $name" 'type: Opaque' 'data:'
    set -l result 0

    for key in $keys
        printf '  %s: ' "$key" >&2
        set -l value ''
        read -s --line -P '' value
        set -l read_status $status
        if not test -t 0
            echo >&2
        end
        if test $read_status -ne 0
            echo "No value provided for $key" >&2
            set result 1
            break
        end

        set -l encoded (printf '%s' "$value" | command base64)
        if test $status -ne 0
            echo "Could not encode value for $key" >&2
            set result 1
            break
        end
        if set -q encoded[1]
            set encoded (string join '' -- $encoded)
        else
            set encoded ''
        end
        set -a lines "  $key: $encoded"
    end

    if test $result -eq 0
        if printf '%s\n' $lines >"$manifest"
            command chmod 600 "$manifest" 2>/dev/null
            if command kubectl apply -f - <"$manifest"
                echo "Secret created: $name" >&2
            else
                echo "Failed to create secret: $name" >&2
                set result 1
            end
        else
            echo 'Could not write temporary manifest' >&2
            set result 1
        end
    end

    command rm -f -- "$manifest"
    return $result
end
