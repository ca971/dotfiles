# @file        home/dot_config/fish/functions/dns.fish
# @description Show DNS records for a domain.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function dns --description 'Show DNS records for a domain'
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo 'usage: dns <domain> [record-type]' >&2
        return 2
    end
    set -l domain $argv[1]
    set -l rtype $argv[2]

    if test -n "$rtype"
        if type -q dig
            command dig +short "$domain" "$rtype" 2>/dev/null
            and return 0
        end
        if type -q nslookup
            command nslookup "-type=$rtype" "$domain" 2>/dev/null
            return $status
        end
        return 1
    end

    printf '\n  🔍 DNS Records: %s\n\n' "$domain"
    if type -q dig
        for type in A AAAA CNAME MX NS TXT
            set -l result (command dig +short "$domain" "$type" 2>/dev/null | string collect)
            if test -n "$result"
                printf '  %-6s %s\n' "$type" "$result"
            end
        end
    end
    printf '\n'
end
