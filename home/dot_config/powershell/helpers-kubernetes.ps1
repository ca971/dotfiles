# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers-kubernetes.ps1
# @description PowerShell 7 adaptation of the zsh Kubernetes helper library
#              (functions/kubernetes-helpers.zsh) and its fish port.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/kubernetes-helpers.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_KUBERNETES_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_KUBERNETES_LOADED = $true

# Positional arguments are read from $args so option-like values are passed
# through literally, as in the zsh/fish originals.

# ── Debugging ───────────────────────────────────────────────────────────────

# Show events for a specific pod (sorted by time).
function k-events {
    if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
        Write-Error 'k-events: kubectl is not installed.'
        return
    }

    $pod = if ($args.Count -gt 0) { [string]$args[0] } else { '' }

    if (-not [string]::IsNullOrEmpty($pod)) {
        $events = & kubectl get events --sort-by=.lastTimestamp --field-selector "involvedObject.name=$pod" 2>$null
        if ($LASTEXITCODE -eq 0) {
            $events
        } else {
            & kubectl get events --sort-by=.lastTimestamp |
                Select-String -Pattern $pod -SimpleMatch -CaseSensitive:$false |
                ForEach-Object { $_.Line }
        }
    } else {
        & kubectl get events --sort-by=.lastTimestamp | Select-Object -Last 30
    }
}

# Debug a pod by running a temporary debugging container.
function k-debug {
    $pod = if ($args.Count -gt 0) { [string]$args[0] } else { '' }
    if ([string]::IsNullOrEmpty($pod)) {
        Write-Error 'Usage: k-debug <pod> [image]'
        return
    }
    $image = if ($args.Count -gt 1 -and [string]$args[1] -ne '') { [string]$args[1] } else { 'busybox' }

    if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
        Write-Error 'k-debug: kubectl is not installed.'
        return
    }

    & kubectl debug -it $pod "--image=$image" "--target=$pod"
}

# Show resource requests and limits for pods.
function k-resources {
    if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
        Write-Error 'k-resources: kubectl is not installed.'
        return
    }

    $columns = 'NAME:.metadata.name,CPU_REQ:.spec.containers[*].resources.requests.cpu,CPU_LIM:.spec.containers[*].resources.limits.cpu,MEM_REQ:.spec.containers[*].resources.requests.memory,MEM_LIM:.spec.containers[*].resources.limits.memory,STATUS:.status.phase'
    & kubectl get pods -o "custom-columns=$columns" @args
}

# ── Secret management ───────────────────────────────────────────────────────

# Decode and display a Kubernetes secret.
function k-secret-decode {
    if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
        Write-Error 'k-secret-decode: kubectl is not installed.'
        return
    }

    $secretName = if ($args.Count -gt 0) { [string]$args[0] } else { '' }

    if ([string]::IsNullOrEmpty($secretName) -and (Get-Command fzf -ErrorAction SilentlyContinue)) {
        $selection = & kubectl get secrets --no-headers -o 'custom-columns=:metadata.name' |
            & fzf --header '🔐 Select secret to decode'
        $secretName = [string]($selection | Select-Object -First 1)
    }

    if ([string]::IsNullOrEmpty($secretName)) { return }

    Write-Output ''
    Write-Output "  🔐 Secret: $secretName"
    Write-Output ''

    $json = & kubectl get secret $secretName -o json 2>$null
    $jsonText = $json -join "`n"
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($jsonText)) {
        Write-Error "Failed to decode secret: $secretName"
        return
    }

    try {
        $secret = $jsonText | ConvertFrom-Json -AsHashtable -Depth 100
        $data = if ($secret.ContainsKey('data')) { $secret['data'] } else { $null }
        if ($null -ne $data) {
            foreach ($key in @($data.Keys | Sort-Object -CaseSensitive)) {
                $bytes = [System.Convert]::FromBase64String([string]$data[$key])
                $decoded = [System.Text.Encoding]::UTF8.GetString($bytes)
                Write-Output ("  {0} = {1}" -f $key, $decoded)
            }
        }
    } catch {
        Write-Error "Failed to decode secret: $secretName"
    }
}

# Create or update a generic secret; values are read from hidden stdin prompts.
function k-secret-create {
    $name = if ($args.Count -gt 0) { [string]$args[0] } else { '' }
    $keys = @($args | Select-Object -Skip 1)

    if ([string]::IsNullOrEmpty($name) -or $keys.Count -lt 1) {
        Write-Error 'Usage: k-secret-create <name> <key> [key ...]'
        Write-Error 'Values are prompted for; do not pass them as arguments.'
        return
    }

    foreach ($key in $keys) {
        $keyString = [string]$key
        if ($keyString.Contains('=')) {
            Write-Error 'Secret values must not be passed as arguments.'
            Write-Error 'Usage: k-secret-create <name> <key> [key ...] (values are prompted)'
            return
        }
        if ($keyString -cnotmatch '^[A-Za-z0-9._-]+$') {
            Write-Error "Invalid secret key: $keyString"
            return
        }
    }

    if ($name -cnotmatch '^[a-z0-9]([-a-z0-9]*[a-z0-9])?(\.[a-z0-9]([-a-z0-9]*[a-z0-9])?)*$') {
        Write-Error "Invalid secret name: $name"
        return
    }

    if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
        Write-Error 'k-secret-create: kubectl is not installed.'
        return
    }

    # Keep the manifest in memory and stream it over stdin: secret values never
    # appear in process arguments or in a temporary file.
    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add('apiVersion: v1')
    $lines.Add('kind: Secret')
    $lines.Add('metadata:')
    $lines.Add("  name: $name")
    $lines.Add('type: Opaque')
    $lines.Add('data:')

    foreach ($key in $keys) {
        $keyString = [string]$key
        $value = $null

        if ([Console]::IsInputRedirected) {
            [Console]::Error.Write("  ${keyString}: ")
            $value = [Console]::In.ReadLine()
            [Console]::Error.WriteLine()
        } else {
            try {
                $secure = Read-Host -Prompt "  ${keyString}: " -AsSecureString
                if ($null -eq $secure) {
                    $value = $null
                } elseif ($secure.Length -eq 0) {
                    $value = ''
                } else {
                    $value = ConvertFrom-SecureString -SecureString $secure -AsPlainText
                }
            } catch {
                $value = $null
            }
        }

        if ($null -eq $value) {
            Write-Error "No value provided for $keyString"
            return
        }

        try {
            $encoded = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes([string]$value))
        } catch {
            Write-Error "Could not encode value for $keyString"
            return
        }

        $lines.Add("  ${keyString}: $encoded")
    }

    $manifest = $lines -join "`n"
    $manifest | & kubectl apply -f -
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to create secret: $name"
        return
    }

    Write-Host "Secret created: $name"
}

# ── Resource management ─────────────────────────────────────────────────────

# Show all pods in CrashLoopBackOff or Error state.
function k-failing {
    if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
        Write-Error 'k-failing: kubectl is not installed.'
        return
    }

    Write-Output ''
    Write-Output '  ⚠️  Failing Pods'
    Write-Output ''

    $columns = 'NAMESPACE:.metadata.namespace,NAME:.metadata.name,STATUS:.status.phase,RESTARTS:.status.containerStatuses[*].restartCount'
    & kubectl get pods --all-namespaces --field-selector 'status.phase!=Running,status.phase!=Succeeded' -o "custom-columns=$columns" 2>$null
}

# Restart a deployment (rolling restart).
function k-restart {
    if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
        Write-Error 'k-restart: kubectl is not installed.'
        return
    }

    $deploy = if ($args.Count -gt 0) { [string]$args[0] } else { '' }

    if ([string]::IsNullOrEmpty($deploy) -and (Get-Command fzf -ErrorAction SilentlyContinue)) {
        $selection = & kubectl get deploy --no-headers -o 'custom-columns=:metadata.name' |
            & fzf --header '🔄 Select deployment to restart'
        $deploy = [string]($selection | Select-Object -First 1)
    }

    if (-not [string]::IsNullOrEmpty($deploy)) {
        & kubectl rollout restart deployment $deploy
        Write-Host "Rolling restart: $deploy"
        & kubectl rollout status deployment $deploy
    }
}

# Scale a deployment interactively or from arguments.
function k-scale {
    if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
        Write-Error 'k-scale: kubectl is not installed.'
        return
    }

    $deploy = if ($args.Count -gt 0) { [string]$args[0] } else { '' }
    $replicas = if ($args.Count -gt 1) { [string]$args[1] } else { '' }

    if ([string]::IsNullOrEmpty($deploy) -and (Get-Command fzf -ErrorAction SilentlyContinue)) {
        $selection = & kubectl get deploy --no-headers -o 'custom-columns=:metadata.name,:spec.replicas' |
            & fzf --header '📈 Select deployment to scale'
        $selection = [string]($selection | Select-Object -First 1)
        if ($selection) { $deploy = ($selection.Trim() -split '\s+')[0] }
    }

    if ([string]::IsNullOrEmpty($replicas)) {
        $replicas = Read-Host 'Replicas'
        if ($null -eq $replicas) { $replicas = '' }
        $replicas = ([string]$replicas).Trim()
    }

    if (-not [string]::IsNullOrEmpty($deploy) -and -not [string]::IsNullOrEmpty($replicas)) {
        & kubectl scale deployment $deploy "--replicas=$replicas"
        Write-Host "Scaled $deploy to $replicas replicas"
    }
}

# Show a quick cluster health summary.
function k-health {
    if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
        Write-Error 'k-health: kubectl is not installed.'
        return
    }

    $nodes = @(& kubectl get nodes --no-headers 2>$null)
    $nodesTotal = $nodes.Count
    $nodesReady = @($nodes | Where-Object { $_ -cmatch ' Ready' }).Count

    $pods = @(& kubectl get pods --all-namespaces --no-headers 2>$null)
    $podsTotal = $pods.Count
    $podsRunning = @(& kubectl get pods --all-namespaces --no-headers --field-selector 'status.phase=Running' 2>$null).Count
    $failing = @($pods | Where-Object { $_ -cmatch 'CrashLoopBackOff|Error|ImagePullBackOff' }).Count

    Write-Output ''
    Write-Output '  ☸ Cluster Health'
    Write-Output '  ───────────────────────────────────'
    Write-Output ("  Nodes:       {0}/{1} ready" -f $nodesReady, $nodesTotal)
    Write-Output ("  Pods:        {0}/{1} running" -f $podsRunning, $podsTotal)
    Write-Output ("  Failing:     {0}" -f $failing)
    Write-Output '  ───────────────────────────────────'
    Write-Output ''
}
