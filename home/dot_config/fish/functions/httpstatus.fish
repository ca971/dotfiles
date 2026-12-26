# @file        home/dot_config/fish/functions/httpstatus.fish
# @description Look up an HTTP status code.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function httpstatus --description 'Look up an HTTP status code'
    if test (count $argv) -ne 1
        echo 'usage: httpstatus <code>' >&2
        return 2
    end
    switch $argv[1]
        case 200
            echo '200 OK'
        case 201
            echo '201 Created'
        case 202
            echo '202 Accepted'
        case 204
            echo '204 No Content'
        case 301
            echo '301 Moved Permanently'
        case 302
            echo '302 Found'
        case 304
            echo '304 Not Modified'
        case 307
            echo '307 Temporary Redirect'
        case 308
            echo '308 Permanent Redirect'
        case 400
            echo '400 Bad Request'
        case 401
            echo '401 Unauthorized'
        case 403
            echo '403 Forbidden'
        case 404
            echo '404 Not Found'
        case 405
            echo '405 Method Not Allowed'
        case 409
            echo '409 Conflict'
        case 410
            echo '410 Gone'
        case 418
            echo "418 I'm a teapot"
        case 422
            echo '422 Unprocessable Content'
        case 429
            echo '429 Too Many Requests'
        case 500
            echo '500 Internal Server Error'
        case 501
            echo '501 Not Implemented'
        case 502
            echo '502 Bad Gateway'
        case 503
            echo '503 Service Unavailable'
        case 504
            echo '504 Gateway Timeout'
        case '*'
            echo "httpstatus: unknown code: $argv[1]" >&2
            return 1
    end
end
