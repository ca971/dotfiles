# @file        home/dot_config/fish/functions/myip.fish
# @description Show the public IP address.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md

function myip --description 'Show the public IP address'
    command curl -fsS https://api.ipify.org 2>/dev/null; or command curl -fsS https://ifconfig.me 2>/dev/null
    echo
end
