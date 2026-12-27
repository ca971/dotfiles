# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/nushell/helpers-docker.nu
# @description Nushell port of the zsh/fish Docker workflow helpers: container
#              inspection, image management, volume operations and Docker
#              Compose helpers. Source after helpers.nu (uses `confirm`).
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/docker-helpers.zsh, home/dot_config/fish/functions/
# ═══════════════════════════════════════════════════════════════════════════

# ═══════════════════════════════════════════════════════════════════════════
# CONTAINER INSPECTION
# ═══════════════════════════════════════════════════════════════════════════

# Show detailed information about a container as formatted JSON.
def docker-inspect [container?: string] {
    let rt = (if (($env | get -o CONTAINER_RUNTIME) | default "" | is-empty) { "docker" } else { $env.CONTAINER_RUNTIME })

    mut container = ($container | default "")
    if ($container | is-empty) {
        if (which fzf | is-empty) { return }
        let picked = (try {
            ^$rt ps -a --format '{{.Names}}\t{{.Status}}' | ^fzf --header='🔍 Select container to inspect'
        } catch { "" })
        if ($picked | is-empty) { return }
        $container = ($picked | lines | first | split row (char tab) | first)
    }
    if ($container | is-empty) { return }

    if (which bat | is-not-empty) {
        ^$rt inspect $container | ^bat --language json --style plain
    } else if (which python3 | is-not-empty) {
        ^$rt inspect $container | ^python3 -m json.tool
    } else {
        ^$rt inspect $container
    }
}

# Show environment variables of a running container.
def docker-env [container?: string] {
    let rt = (if (($env | get -o CONTAINER_RUNTIME) | default "" | is-empty) { "docker" } else { $env.CONTAINER_RUNTIME })

    mut container = ($container | default "")
    if ($container | is-empty) {
        if (which fzf | is-empty) { return }
        let picked = (try {
            ^$rt ps --format '{{.Names}}' | ^fzf --header='🔧 Select container'
        } catch { "" })
        if ($picked | is-empty) { return }
        $container = ($picked | str trim)
    }
    if ($container | is-empty) { return }

    ^$rt inspect --format '{{range .Config.Env}}{{println .}}{{end}}' $container | ^sort
}

# Show the IP address of a container.
def docker-ip [container?: string] {
    if ($container | is-empty) {
        error make {msg: "Usage: docker-ip <container>"}
    }
    let rt = (if (($env | get -o CONTAINER_RUNTIME) | default "" | is-empty) { "docker" } else { $env.CONTAINER_RUNTIME })
    ^$rt inspect --format '{{range.NetworkSettings.Networks}}{{.IPAddress}}{{end}}' $container
}

# Show the mapped ports of a container.
def docker-ports [container?: string] {
    if ($container | is-empty) {
        error make {msg: "Usage: docker-ports <container>"}
    }
    let rt = (if (($env | get -o CONTAINER_RUNTIME) | default "" | is-empty) { "docker" } else { $env.CONTAINER_RUNTIME })
    ^$rt port $container
}

# ═══════════════════════════════════════════════════════════════════════════
# IMAGE MANAGEMENT
# ═══════════════════════════════════════════════════════════════════════════

# Show image layer history (useful for debugging image size).
def docker-layers [image?: string] {
    if ($image | is-empty) {
        error make {msg: "Usage: docker-layers <image>"}
    }
    let rt = (if (($env | get -o CONTAINER_RUNTIME) | default "" | is-empty) { "docker" } else { $env.CONTAINER_RUNTIME })
    ^$rt history --no-trunc --format 'table {{.Size}}\t{{.CreatedBy}}' $image
}

# Remove all dangling (untagged) images.
def docker-rmi-dangling [] {
    let rt = (if (($env | get -o CONTAINER_RUNTIME) | default "" | is-empty) { "docker" } else { $env.CONTAINER_RUNTIME })
    let images = (^$rt images -q --filter "dangling=true" | lines | str trim | where {|id| not ($id | is-empty)})
    if ($images | is-empty) {
        print -e "No dangling images"
    } else {
        ^$rt rmi ...$images
        print -e "Dangling images removed"
    }
}

# Show total disk usage by Docker.
def docker-disk [] {
    let rt = (if (($env | get -o CONTAINER_RUNTIME) | default "" | is-empty) { "docker" } else { $env.CONTAINER_RUNTIME })
    ^$rt system df -v
}

# ═══════════════════════════════════════════════════════════════════════════
# VOLUME MANAGEMENT
# ═══════════════════════════════════════════════════════════════════════════

# List orphaned volumes (not attached to any container).
def docker-orphan-volumes [] {
    let rt = (if (($env | get -o CONTAINER_RUNTIME) | default "" | is-empty) { "docker" } else { $env.CONTAINER_RUNTIME })
    ^$rt volume ls --filter "dangling=true" --format 'table {{.Name}}\t{{.Driver}}\t{{.Labels}}'
}

# Remove all orphaned volumes (asks for confirmation first).
def docker-clean-volumes [] {
    let rt = (if (($env | get -o CONTAINER_RUNTIME) | default "" | is-empty) { "docker" } else { $env.CONTAINER_RUNTIME })
    if (confirm "Remove all orphaned Docker volumes?") {
        ^$rt volume prune -f
        print -e "Orphaned volumes removed"
    }
}

# Prune unused Docker resources after showing disk usage.
# Pass --volumes to also prune unused volumes.
def --wrapped dkprune [...args: string] {
    let rt = (if (($env | get -o CONTAINER_RUNTIME) | default "" | is-empty) { "docker" } else { $env.CONTAINER_RUNTIME })
    let arg = ($args | get -o 0 | default "")

    if $arg == "-h" or $arg == "--help" {
        print "Usage: dkprune [--volumes]"
        print "  Removes stopped containers, unused images, networks and build cache."
        print "  Unused volumes are kept unless --volumes is passed explicitly."
        return
    }
    let with_volumes = ($arg == "--volumes")
    if not ($arg == "" or $with_volumes) {
        error make {msg: "Usage: dkprune [--volumes]"}
    }

    print ""
    print "  🧹 Docker prune"
    print "  ─────────────────"
    ^$rt system df

    let prompt = if $with_volumes {
        "Prune unused Docker resources AND all unused volumes?"
    } else {
        "Prune unused Docker resources? (volumes are kept)"
    }
    if not (confirm $prompt) {
        print -e "Prune cancelled"
        return
    }

    if $with_volumes {
        ^$rt system prune -af --volumes
    } else {
        ^$rt system prune -af
    }
}

# ═══════════════════════════════════════════════════════════════════════════
# COMPOSE HELPERS
# ═══════════════════════════════════════════════════════════════════════════

# Resolve the Docker Compose command into $env.COMPOSE_CMD (a list of strings).
def --env _dotfiles_compose_ready [] {
    let existing = ($env | get -o COMPOSE_CMD)
    if not ($existing | is-empty) {
        # Accept a plain string as well (e.g. inherited from the environment).
        if ($existing | describe) == "string" {
            $env.COMPOSE_CMD = ($existing | split row " " | where {|part| not ($part | is-empty)})
        }
        return true
    }

    let rt = (if (($env | get -o CONTAINER_RUNTIME) | default "" | is-empty) { "docker" } else { $env.CONTAINER_RUNTIME })
    let probe = (try {
        ^$rt compose version | complete
    } catch { {exit_code: 1, stdout: "", stderr: ""} })
    if $probe.exit_code == 0 {
        $env.COMPOSE_CMD = [$rt "compose"]
        return true
    }
    if (which docker-compose | is-not-empty) {
        $env.COMPOSE_CMD = ["docker-compose"]
        return true
    }
    false
}

# Show docker-compose service dependency tree.
def --env dc-deps [] {
    let has_file = (["docker-compose.yml" "docker-compose.yaml" "compose.yml" "compose.yaml"] | any {|file| $file | path exists})
    if not $has_file {
        error make {msg: "No compose file found in current directory"}
    }
    if not (_dotfiles_compose_ready) {
        error make {msg: "docker compose is unavailable"}
    }

    let compose = $env.COMPOSE_CMD
    let exe = ($compose | first)
    let rest = ($compose | skip 1)
    ^$exe ...$rest config --services | ^sort
}

# Run a one-off command in a compose service.
def --env --wrapped dc-run [service?: string, ...args: string] {
    if ($service | is-empty) {
        error make {msg: "Usage: dc-run <service> <command>"}
    }
    if not (_dotfiles_compose_ready) {
        error make {msg: "docker compose is unavailable"}
    }

    let compose = $env.COMPOSE_CMD
    let exe = ($compose | first)
    let rest = ($compose | skip 1)
    ^$exe ...$rest run --rm $service ...$args
}

# Tail logs for a specific compose service with follow and timestamps.
def --env dc-log [service?: string] {
    if not (_dotfiles_compose_ready) {
        error make {msg: "docker compose is unavailable"}
    }

    let compose = $env.COMPOSE_CMD
    let exe = ($compose | first)
    let rest = ($compose | skip 1)

    mut service = ($service | default "")
    if ($service | is-empty) and (which fzf | is-not-empty) {
        let picked = (try {
            ^$exe ...$rest config --services | ^fzf --header='📋 Select service for logs'
        } catch { "" })
        if not ($picked | is-empty) {
            $service = ($picked | str trim)
        }
    }
    if ($service | is-empty) { return }

    ^$exe ...$rest logs -f --timestamps $service
}
