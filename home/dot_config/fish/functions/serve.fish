# @file        home/dot_config/fish/functions/serve.fish
# @description Serve the current directory over HTTP.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function serve --description 'Serve the current directory over HTTP'
    set -l port 8000
    test -n "$argv[1]"; and set port $argv[1]
    set -l args $argv[2..-1]

    set -l bind 127.0.0.1
    set -l has_bind 0
    set -l i 1
    while test $i -le (count $args)
        set -l arg $args[$i]
        switch $arg
            case --bind
                set has_bind 1
                if test $i -lt (count $args)
                    set -l next (math $i + 1)
                    set bind $args[$next]
                end
            case '--bind=*'
                set has_bind 1
                set bind (string replace -- '--bind=' '' "$arg")
        end
        set i (math $i + 1)
    end

    if test $has_bind -eq 0
        set args --bind "$bind" $args
    end

    echo "Serving $PWD on http://$bind:$port"
    command python3 -m http.server "$port" $args
end
