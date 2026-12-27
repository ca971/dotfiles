# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/powershell/helpers-docker.ps1
# @description PowerShell 7 adaptation of the zsh Docker helper library
#              (functions/docker-helpers.zsh) and its fish port.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/docker-helpers.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

if ($global:__DOTFILES_POWERSHELL_HELPERS_DOCKER_LOADED) { return }
$global:__DOTFILES_POWERSHELL_HELPERS_DOCKER_LOADED = $true

# Docker helpers honour the same runtime override as the zsh/fish libraries.
# COMPOSE_CMD is a global array of command words, e.g. @('docker', 'compose').
# Positional arguments are read from $args so option-like values such as
# --volumes or -c are passed through literally.

# ── Container inspection ────────────────────────────────────────────────────

# Show detailed information about a container as formatted JSON.
function docker-inspect {
    $runtime = if ([string]::IsNullOrWhiteSpace($env:CONTAINER_RUNTIME)) { 'docker' } else { $env:CONTAINER_RUNTIME }
    if (-not (Get-Command $runtime -ErrorAction SilentlyContinue)) {
        Write-Error "docker-inspect: $runtime is not installed."
        return
    }

    $container = if ($args.Count -gt 0) { [string]$args[0] } else { '' }

    if ([string]::IsNullOrEmpty($container) -and (Get-Command fzf -ErrorAction SilentlyContinue)) {
        $selection = & $runtime ps -a --format '{{.Names}}\t{{.Status}}' |
            & fzf --header '🔍 Select container to inspect'
        $selection = $selection | Select-Object -First 1
        if ($selection) { $container = (([string]$selection).Trim() -split '\s+')[0] }
    }

    if ([string]::IsNullOrEmpty($container)) { return }

    if (Get-Command bat -ErrorAction SilentlyContinue) {
        & $runtime inspect $container | & bat --language json --style plain
    } elseif (Get-Command python3 -ErrorAction SilentlyContinue) {
        & $runtime inspect $container | & python3 -m json.tool
    } else {
        & $runtime inspect $container
    }
}

# Show environment variables of a running container.
function docker-env {
    $runtime = if ([string]::IsNullOrWhiteSpace($env:CONTAINER_RUNTIME)) { 'docker' } else { $env:CONTAINER_RUNTIME }
    if (-not (Get-Command $runtime -ErrorAction SilentlyContinue)) {
        Write-Error "docker-env: $runtime is not installed."
        return
    }

    $container = if ($args.Count -gt 0) { [string]$args[0] } else { '' }

    if ([string]::IsNullOrEmpty($container) -and (Get-Command fzf -ErrorAction SilentlyContinue)) {
        $selection = & $runtime ps --format '{{.Names}}' | & fzf --header '🔧 Select container'
        $container = [string]($selection | Select-Object -First 1)
    }

    if ([string]::IsNullOrEmpty($container)) { return }

    & $runtime inspect --format '{{range .Config.Env}}{{println .}}{{end}}' $container | Sort-Object
}

# Show the IP address of a container.
function docker-ip {
    $container = if ($args.Count -gt 0) { [string]$args[0] } else { '' }
    if ([string]::IsNullOrEmpty($container)) {
        Write-Error 'Usage: docker-ip <container>'
        return
    }

    $runtime = if ([string]::IsNullOrWhiteSpace($env:CONTAINER_RUNTIME)) { 'docker' } else { $env:CONTAINER_RUNTIME }
    if (-not (Get-Command $runtime -ErrorAction SilentlyContinue)) {
        Write-Error "docker-ip: $runtime is not installed."
        return
    }

    & $runtime inspect --format '{{range.NetworkSettings.Networks}}{{.IPAddress}}{{end}}' $container
}

# Show the mapped ports of a container.
function docker-ports {
    $container = if ($args.Count -gt 0) { [string]$args[0] } else { '' }
    if ([string]::IsNullOrEmpty($container)) {
        Write-Error 'Usage: docker-ports <container>'
        return
    }

    $runtime = if ([string]::IsNullOrWhiteSpace($env:CONTAINER_RUNTIME)) { 'docker' } else { $env:CONTAINER_RUNTIME }
    if (-not (Get-Command $runtime -ErrorAction SilentlyContinue)) {
        Write-Error "docker-ports: $runtime is not installed."
        return
    }

    & $runtime port $container
}

# ── Image management ────────────────────────────────────────────────────────

# Show image layer history to debug image size.
function docker-layers {
    $image = if ($args.Count -gt 0) { [string]$args[0] } else { '' }
    if ([string]::IsNullOrEmpty($image)) {
        Write-Error 'Usage: docker-layers <image>'
        return
    }

    $runtime = if ([string]::IsNullOrWhiteSpace($env:CONTAINER_RUNTIME)) { 'docker' } else { $env:CONTAINER_RUNTIME }
    if (-not (Get-Command $runtime -ErrorAction SilentlyContinue)) {
        Write-Error "docker-layers: $runtime is not installed."
        return
    }

    & $runtime history --no-trunc --format 'table {{.Size}}\t{{.CreatedBy}}' $image
}

# Remove all dangling (untagged) images.
function docker-rmi-dangling {
    $runtime = if ([string]::IsNullOrWhiteSpace($env:CONTAINER_RUNTIME)) { 'docker' } else { $env:CONTAINER_RUNTIME }
    if (-not (Get-Command $runtime -ErrorAction SilentlyContinue)) {
        Write-Error "docker-rmi-dangling: $runtime is not installed."
        return
    }

    $images = @(& $runtime images -q --filter 'dangling=true' | Where-Object { $_ })
    if ($images.Count -gt 0) {
        & $runtime rmi @images
        Write-Host 'Dangling images removed'
    } else {
        Write-Host 'No dangling images'
    }
}

# Show total disk usage by Docker.
function docker-disk {
    $runtime = if ([string]::IsNullOrWhiteSpace($env:CONTAINER_RUNTIME)) { 'docker' } else { $env:CONTAINER_RUNTIME }
    if (-not (Get-Command $runtime -ErrorAction SilentlyContinue)) {
        Write-Error "docker-disk: $runtime is not installed."
        return
    }

    & $runtime system df -v
}

# ── Volume management ───────────────────────────────────────────────────────

# List orphaned Docker volumes not attached to any container.
function docker-orphan-volumes {
    $runtime = if ([string]::IsNullOrWhiteSpace($env:CONTAINER_RUNTIME)) { 'docker' } else { $env:CONTAINER_RUNTIME }
    if (-not (Get-Command $runtime -ErrorAction SilentlyContinue)) {
        Write-Error "docker-orphan-volumes: $runtime is not installed."
        return
    }

    & $runtime volume ls --filter 'dangling=true' --format 'table {{.Name}}\t{{.Driver}}\t{{.Labels}}'
}

# Remove all orphaned Docker volumes.
function docker-clean-volumes {
    $runtime = if ([string]::IsNullOrWhiteSpace($env:CONTAINER_RUNTIME)) { 'docker' } else { $env:CONTAINER_RUNTIME }
    if (-not (Get-Command $runtime -ErrorAction SilentlyContinue)) {
        Write-Error "docker-clean-volumes: $runtime is not installed."
        return
    }

    if (confirm 'Remove all orphaned Docker volumes?') {
        & $runtime volume prune -f
        Write-Host 'Orphaned volumes removed'
    }
}

# Prune unused Docker resources, optionally including volumes.
function dkprune {
    $option = if ($args.Count -gt 0) { [string]$args[0] } else { '' }
    $withVolumes = $false

    if ($option -ceq '--volumes') {
        $withVolumes = $true
    } elseif ($option -ceq '-h' -or $option -ceq '--help') {
        Write-Output 'Usage: dkprune [--volumes]'
        Write-Output '  Removes stopped containers, unused images, networks and build cache.'
        Write-Output '  Unused volumes are kept unless --volumes is passed explicitly.'
        return
    } elseif ($option -cne '') {
        Write-Error 'Usage: dkprune [--volumes]'
        return
    }

    $runtime = if ([string]::IsNullOrWhiteSpace($env:CONTAINER_RUNTIME)) { 'docker' } else { $env:CONTAINER_RUNTIME }
    if (-not (Get-Command $runtime -ErrorAction SilentlyContinue)) {
        Write-Error "dkprune: $runtime is not installed."
        return
    }

    Write-Output ''
    Write-Output '  🧹 Docker prune'
    Write-Output '  ─────────────────'
    & $runtime system df

    $prompt = if ($withVolumes) {
        'Prune unused Docker resources AND all unused volumes?'
    } else {
        'Prune unused Docker resources? (volumes are kept)'
    }
    if (-not (confirm $prompt)) {
        Write-Host 'Prune cancelled'
        return
    }

    if ($withVolumes) {
        & $runtime system prune -af --volumes
    } else {
        & $runtime system prune -af
    }
}

# ── Compose helpers ─────────────────────────────────────────────────────────

# Resolve the Docker Compose command into the global COMPOSE_CMD array.
# Returns $true when a compose command is available. If a
# _dotfiles_compose_cmd function exists, it is called and its (boolean) result
# is used; returning nothing from it is treated as success.
function _dotfiles_compose_ready {
    $hook = Get-Command _dotfiles_compose_cmd -CommandType Function -ErrorAction SilentlyContinue
    if ($hook) {
        $hookResult = & $hook
        if ($null -eq $hookResult) { return $true }
        return [bool]$hookResult
    }

    $compose = @($global:COMPOSE_CMD)
    if ($compose.Count -eq 0 -or [string]::IsNullOrWhiteSpace([string]$compose[0])) {
        $runtime = if ([string]::IsNullOrWhiteSpace($env:CONTAINER_RUNTIME)) { 'docker' } else { $env:CONTAINER_RUNTIME }
        if (Get-Command $runtime -ErrorAction SilentlyContinue) {
            $composeAvailable = $false
            try {
                & $runtime compose version *> $null
                $composeAvailable = ($LASTEXITCODE -eq 0)
            } catch {
                $composeAvailable = $false
            }
            if ($composeAvailable) {
                $global:COMPOSE_CMD = @($runtime, 'compose')
                return $true
            }
        }
        if (Get-Command docker-compose -ErrorAction SilentlyContinue) {
            $global:COMPOSE_CMD = @('docker-compose')
            return $true
        }
        return $false
    }
    return $true
}

# Show Docker Compose service names (dependency tree).
function dc-deps {
    $composeFileFound = $false
    foreach ($file in @('docker-compose.yml', 'docker-compose.yaml', 'compose.yml', 'compose.yaml')) {
        if (Test-Path -LiteralPath $file -PathType Leaf) {
            $composeFileFound = $true
            break
        }
    }
    if (-not $composeFileFound) {
        Write-Error 'No compose file found in current directory'
        return
    }

    if (-not (_dotfiles_compose_ready)) {
        Write-Error 'docker compose is unavailable'
        return
    }

    $compose = @($global:COMPOSE_CMD)
    $composeExe = [string]$compose[0]
    $composePrefix = @($compose | Select-Object -Skip 1)

    $services = & $composeExe @composePrefix config --services 2>$null
    $exitCode = $LASTEXITCODE
    $services | Sort-Object
    if ($null -ne $exitCode) { $global:LASTEXITCODE = $exitCode }
}

# Run a one-off command in a Docker Compose service.
function dc-run {
    $service = if ($args.Count -gt 0) { [string]$args[0] } else { '' }
    if ([string]::IsNullOrEmpty($service)) {
        Write-Error 'Usage: dc-run <service> <command>'
        return
    }
    $commandArgs = @($args | Select-Object -Skip 1)

    if (-not (_dotfiles_compose_ready)) {
        Write-Error 'docker compose is unavailable'
        return
    }

    $compose = @($global:COMPOSE_CMD)
    $composeExe = [string]$compose[0]
    $composePrefix = @($compose | Select-Object -Skip 1)

    & $composeExe @composePrefix run --rm $service @commandArgs
}

# Tail logs for a Docker Compose service with follow and timestamps.
function dc-log {
    $service = if ($args.Count -gt 0) { [string]$args[0] } else { '' }

    if (-not (_dotfiles_compose_ready)) {
        Write-Error 'docker compose is unavailable'
        return
    }

    $compose = @($global:COMPOSE_CMD)
    $composeExe = [string]$compose[0]
    $composePrefix = @($compose | Select-Object -Skip 1)

    if ([string]::IsNullOrEmpty($service) -and (Get-Command fzf -ErrorAction SilentlyContinue)) {
        $selection = & $composeExe @composePrefix config --services 2>$null |
            & fzf --header '📋 Select service for logs'
        $service = [string]($selection | Select-Object -First 1)
    }

    if ([string]::IsNullOrEmpty($service)) { return }

    & $composeExe @composePrefix logs -f --timestamps $service
}
