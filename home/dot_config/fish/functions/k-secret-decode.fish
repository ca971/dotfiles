# @file        home/dot_config/fish/functions/k-secret-decode.fish
# @description Decode and display a Kubernetes secret.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         docs/FISH.md

function k-secret-decode --description 'Decode and display a Kubernetes secret'
    set -l secret_name $argv[1]

    if test -z "$secret_name"; and type -q fzf
        set secret_name (command kubectl get secrets --no-headers -o 'custom-columns=:metadata.name' | command fzf --header='🔐 Select secret to decode')
    end

    test -n "$secret_name"; or return 1

    printf '\n  🔐 Secret: %s\n\n' "$secret_name"
    set -l py '
import json, base64, sys
data = json.load(sys.stdin).get("data", {})
for k, v in sorted(data.items()):
    decoded = base64.b64decode(v).decode("utf-8", errors="replace")
    print(f"  {k} = {decoded}")
'
    command kubectl get secret "$secret_name" -o json 2>/dev/null | command python3 -c "$py" 2>/dev/null
    or echo "Failed to decode secret: $secret_name" >&2
end
