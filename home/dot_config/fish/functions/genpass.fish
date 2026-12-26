# @file        home/dot_config/fish/functions/genpass.fish
# @description Generate a random password.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function genpass --description 'Generate a random password (default: 24 characters)'
    set -l length 24
    if test (count $argv) -ge 1
        set length $argv[1]
    end
    if not string match -qr '^[0-9]+$' -- $length; or test $length -lt 8
        echo 'usage: genpass [length >= 8]' >&2
        return 2
    end
    if type -q openssl
        openssl rand -base64 64 | tr -dc A-Za-z0-9 | string sub -l $length
        echo
    else if type -q python3
        python3 -c 'import secrets,string,sys; print("".join(secrets.choice(string.ascii_letters+string.digits) for _ in range(int(sys.argv[1]))))' $length
    else
        echo 'genpass: needs openssl or python3' >&2
        return 1
    end
end
