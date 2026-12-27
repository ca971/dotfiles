# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/helpers-kubernetes.nu
# @description Nushell port of the zsh/fish Kubernetes workflow helpers:
#              debugging, resource management, secret handling and cluster
#              health utilities.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/kubernetes-helpers.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

# ═══════════════════════════════════════════════════════════════════════════
# DEBUGGING
# ═══════════════════════════════════════════════════════════════════════════

# Show events for a specific pod (sorted by time).
def k-events [pod?: string] {
    if ($pod | is-empty) {
        ^kubectl get events --sort-by=.lastTimestamp | ^tail -30
    } else {
        try {
            ^kubectl get events --sort-by=.lastTimestamp --field-selector $"involvedObject.name=($pod)" e> /dev/null
        } catch {
            ^kubectl get events --sort-by=.lastTimestamp | ^grep -i $pod
        }
    }
}

# Debug a pod by running a temporary debugging container.
def k-debug [pod?: string, image?: string] {
    if ($pod | is-empty) {
        error make {msg: "Usage: k-debug <pod> [image]"}
    }
    let img = (if ($image | is-empty) { "busybox" } else { $image })
    ^kubectl debug -it $pod $"--image=($img)" $"--target=($pod)"
}

# Show resource requests and limits for pods.
def --wrapped k-resources [...args: string] {
    let columns = "NAME:.metadata.name,CPU_REQ:.spec.containers[*].resources.requests.cpu,CPU_LIM:.spec.containers[*].resources.limits.cpu,MEM_REQ:.spec.containers[*].resources.requests.memory,MEM_LIM:.spec.containers[*].resources.limits.memory,STATUS:.status.phase"
    ^kubectl get pods -o $"custom-columns=($columns)" ...$args
}

# ═══════════════════════════════════════════════════════════════════════════
# SECRET MANAGEMENT
# ═══════════════════════════════════════════════════════════════════════════

# Decode and display a Kubernetes secret.
def k-secret-decode [secret_name?: string] {
    mut secret_name = ($secret_name | default "")
    if ($secret_name | is-empty) {
        if (which fzf | is-empty) { return }
        let picked = (try {
            ^kubectl get secrets --no-headers -o "custom-columns=:metadata.name" | ^fzf --header='🔐 Select secret to decode'
        } catch { "" })
        if ($picked | is-empty) { return }
        $secret_name = ($picked | str trim)
    }
    if ($secret_name | is-empty) { return }

    print -n $"\n  🔐 Secret: ($secret_name)\n\n"

    let res = (^kubectl get secret $secret_name -o json | complete)
    if $res.exit_code != 0 {
        print -e $"Failed to decode secret: ($secret_name)"
        return
    }

    let data = ($res.stdout | from json | get -o data | default {})
    for row in ($data | transpose key value | sort-by key) {
        let decoded = ($row.value | decode base64 | decode utf-8)
        print $"  ($row.key) = ($decoded)"
    }
}

# Create or update a generic secret; values are read from hidden stdin prompts.
def --wrapped k-secret-create [name?: string, ...keys: string] {
    if ($name | is-empty) or ($keys | is-empty) {
        error make {msg: "Usage: k-secret-create <name> <key> [key ...]\nValues are prompted for; do not pass them as arguments."}
    }

    for key in $keys {
        if ($key | str contains "=") {
            error make {msg: "Secret values must not be passed as arguments.\nUsage: k-secret-create <name> <key> [key ...] (values are prompted)"}
        }
        if not ($key =~ '^[A-Za-z0-9._-]+$') {
            error make {msg: $"Invalid secret key: ($key)"}
        }
    }

    if not ($name =~ '^[a-z0-9]([-a-z0-9]*[a-z0-9])?(\.[a-z0-9]([-a-z0-9]*[a-z0-9])?)*$') {
        error make {msg: $"Invalid secret name: ($name)"}
    }

    let tmpdir = (if (($env | get -o TMPDIR) | default "" | is-empty) { "/tmp" } else { $env.TMPDIR })
    let made = (^mktemp $"($tmpdir)/dotfiles-k8s-secret.XXXXXX" | complete)
    let manifest = ($made.stdout | str trim)
    if ($made.exit_code != 0) or ($manifest | is-empty) {
        error make {msg: "Could not create private temporary manifest"}
    }
    ^chmod 600 $manifest | ignore

    let interactive = (is-terminal --stdin)
    # A pipe may contain several values; `head -n 1` would read ahead and drop
    # the rest, so consume all piped lines up front. On a TTY the line
    # discipline hands `head` exactly one line at a time.
    let piped_values = (if $interactive { [] } else { ^cat | lines })
    mut value_index = 0
    mut lines = ["apiVersion: v1" "kind: Secret" "metadata:" $"  name: ($name)" "type: Opaque" "data:"]

    let failure = (try {
        for key in $keys {
            if $interactive { ^stty -echo }
            print -n -e $"  ($key): "
            let read = if $interactive {
                try {
                    let res = (^head -n 1 | complete)
                    ^stty echo
                    $res
                } catch { |e|
                    try { ^stty echo }
                    {exit_code: 1, stdout: "", stderr: ""}
                }
            } else {
                let value = ($piped_values | get -o $value_index)
                $value_index += 1
                if $value == null {
                    {exit_code: 1, stdout: "", stderr: ""}
                } else {
                    {exit_code: 0, stdout: ($value + (char nl)), stderr: ""}
                }
            }
            print -e ""
            if ($read.exit_code != 0) or ($read.stdout | is-empty) {
                error make {msg: $"No value provided for ($key)"}
            }
            let value = ($read.stdout | str trim --right --char "\n")
            $lines = ($lines | append $"  ($key): ($value | encode base64)")
        }

        let content = ($lines | str join (char nl)) + (char nl)
        try {
            $content | save -f $manifest
        } catch {
            error make {msg: "Could not write temporary manifest"}
        }

        ^chmod 600 $manifest | ignore
        let applied = (open --raw $manifest | ^kubectl apply -f - | complete)
        print -n $applied.stdout
        if ($applied.stderr | is-not-empty) { print -e -n $applied.stderr }
        if $applied.exit_code != 0 {
            error make {msg: $"Failed to create secret: ($name)"}
        }
        print -e $"Secret created: ($name)"
        null
    } catch { |e| $e })

    ^rm -f -- $manifest | ignore
    if $failure != null {
        error make $failure
    }
}

# ═══════════════════════════════════════════════════════════════════════════
# RESOURCE MANAGEMENT
# ═══════════════════════════════════════════════════════════════════════════

# Show all pods in CrashLoopBackOff or Error state.
def k-failing [] {
    print ""
    print "  ⚠️  Failing Pods"
    print ""
    ^kubectl get pods --all-namespaces --field-selector "status.phase!=Running,status.phase!=Succeeded" -o "custom-columns=NAMESPACE:.metadata.namespace,NAME:.metadata.name,STATUS:.status.phase,RESTARTS:.status.containerStatuses[*].restartCount" e> /dev/null
}

# Restart a deployment (rolling restart).
def k-restart [deploy?: string] {
    mut deploy = ($deploy | default "")
    if ($deploy | is-empty) and (which fzf | is-not-empty) {
        let picked = (try {
            ^kubectl get deploy --no-headers -o "custom-columns=:metadata.name" | ^fzf --header='🔄 Select deployment to restart'
        } catch { "" })
        if not ($picked | is-empty) {
            $deploy = ($picked | str trim)
        }
    }

    if ($deploy | is-not-empty) {
        ^kubectl rollout restart deployment $deploy
        print -e $"Rolling restart: ($deploy)"
        ^kubectl rollout status deployment $deploy
    }
}

# Scale a deployment interactively or from arguments.
def k-scale [deploy?: string, replicas?: string] {
    mut deploy = ($deploy | default "")
    mut replicas = ($replicas | default "")

    if ($deploy | is-empty) and (which fzf | is-not-empty) {
        let picked = (try {
            ^kubectl get deploy --no-headers -o "custom-columns=:metadata.name,:spec.replicas" | ^fzf --header='📈 Select deployment to scale'
        } catch { "" })
        if not ($picked | is-empty) {
            $deploy = ($picked | lines | first | split row " " | first)
        }
    }

    if ($replicas | is-empty) {
        print -n "Replicas: "
        let entered = (try {
            ^head -n 1 | str trim --right --char "\n"
        } catch { "" })
        $replicas = ($entered | str trim)
    }

    if ($deploy | is-not-empty) and ($replicas | is-not-empty) {
        ^kubectl scale deployment $deploy $"--replicas=($replicas)"
        print -e $"Scaled ($deploy) to ($replicas) replicas"
    }
}

# Show a quick cluster health summary.
def k-health [] {
    print ""
    print "  ☸ Cluster Health"
    print "  ───────────────────────────────────"

    let nodes = (^kubectl get nodes --no-headers | complete)
    let nodes_total = ($nodes.stdout | lines | length)
    let nodes_ready = ($nodes.stdout | lines | where {|line| $line | str contains " Ready"} | length)
    print $"  Nodes:       ($nodes_ready)/($nodes_total) ready"

    let pods = (^kubectl get pods --all-namespaces --no-headers | complete)
    let pods_total = ($pods.stdout | lines | length)
    let running = (^kubectl get pods --all-namespaces --no-headers --field-selector "status.phase=Running" | complete)
    let pods_running = ($running.stdout | lines | length)
    print $"  Pods:        ($pods_running)/($pods_total) running"

    let failing = ($pods.stdout | lines | where {|line| $line =~ 'CrashLoopBackOff|Error|ImagePullBackOff'} | length)
    print $"  Failing:     ($failing)"

    print "  ───────────────────────────────────"
    print ""
}
