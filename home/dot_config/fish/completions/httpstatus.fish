# @file        home/dot_config/fish/completions/httpstatus.fish
# @description Fish completion for httpstatus: the known HTTP status codes.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

complete -c httpstatus -f -a '200 201 202 204 301 302 304 307 308 400 401 403 404 405 409 410 418 422 429 500 501 502 503 504'
