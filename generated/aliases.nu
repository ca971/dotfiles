# ═══════════════════════════════════════════════════════════════════════════
# @file        generated/aliases.nu
# @description Legacy generated Nushell aliases retained for the
#              v1-compatible shell tree.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         docs/SSOT.md
# ═══════════════════════════════════════════════════════════════════════════

# ============================================================================
# Auto-generated aliases for nu
# DO NOT EDIT — regenerate from ssot/aliases.toml
# Generated: 2026-12-17T14:41:58Z
# ============================================================================

# ── GENERAL ──
alias c = clear
alias q = exit
# SKIPPED (complex): reload
alias mkd = mkdir -pv
alias cx = chmod +x
alias now = date '+%Y-%m-%dT%H:%M:%S%z'
alias timestamp = date '+%s'

# ── NAVIGATION ──
# SKIPPED: ..
# SKIPPED: ...
# SKIPPED: ....
# SKIPPED: .....
# SKIPPED (complex): cdc
alias cdp = cd ~/Projects
alias cdd = cd ~/Downloads
alias cdt = cd ~/Desktop
# SKIPPED (complex): cdz

# ── FILE_OPS ──
alias cp = cp -iv
alias mv = mv -iv
alias rm = rm -iv
alias rmf = rm -rfv
alias cpr = cp -rv
alias rcp = rsync -avhP --info=progress2

# ── SYSTEM ──
alias psg = ps aux
alias ports = ss -tulpn
alias connections = ss -tupan
# SKIPPED (complex): myip
alias weather = curl -s 'wttr.in?format=3'
alias cal3 = cal -3
alias topmem = ps aux --sort=-%mem
alias topcpu = ps aux --sort=-%cpu
alias usage = df -h --total 2>/dev/null

# ── NETWORK ──
alias ping = ping -c 5
alias get = curl -sSL
alias headers = curl -sSI
alias dl = curl -LO --progress-bar

# ── ARCHIVE ──
alias tgz = tar -czvf
alias untgz = tar -xzvf
alias tbz = tar -cjvf
alias untbz = tar -xjvf
alias txz = tar -cJvf
alias untxz = tar -xJvf

# ── ENCODING ──
alias urlencode = python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))'
alias urldecode = python3 -c 'import sys, urllib.parse; print(urllib.parse.unquote(sys.argv[1]))'
alias jsonpp = python3 -m json.tool
alias b64e = base64
alias b64d = base64 --decode
alias uuid = python3 -c 'import uuid; print(uuid.uuid4())'
alias genpass = openssl rand -base64 32

# ── MISC ──
alias dirsize = du -sh . 2>/dev/null

# ── DEV ──
# SKIPPED (complex): dev
# SKIPPED (complex): proj
# SKIPPED (complex): work
# SKIPPED (complex): lab
# SKIPPED (complex): infra
# SKIPPED (complex): dt

# ── EZA ──
alias ls = eza --icons --group-directories-first --color=always
alias l = eza --icons=auto --group-directories-first --color=auto
alias ll = eza --icons=auto --group-directories-first --color=auto -l --git --header --time-style=relative
alias la = eza --icons=auto --group-directories-first --color=auto -la --git --header --time-style=relative
alias lw = eza --icons=auto --group-directories-first --color=auto --across
alias lt = eza --icons=auto --group-directories-first --color=auto --tree --level=1 --git-ignore
alias lt2 = eza --icons=auto --group-directories-first --color=auto --tree --level=2 --git-ignore
alias lt3 = eza --icons=auto --group-directories-first --color=auto --tree --level=3 --git-ignore
alias lts = eza --icons=auto --group-directories-first --color=auto --tree --level=2 --git-ignore -l --total-size --no-permissions --no-user --no-time
alias ld = eza --icons=auto --color=auto -lD
alias lf = eza --icons=auto --color=auto -lf --git --header --time-style=relative
alias ldot = eza --icons=auto --color=auto -la --git --header --time-style=relative -d .*
alias lm = eza --icons=auto --group-directories-first --color=auto -l --sort=modified --reverse --git --time-style=relative
alias lc = eza --icons=auto --group-directories-first --color=auto -l --sort=created --reverse --git --time-style=relative
alias lS = eza --icons=auto --group-directories-first --color=auto -l --sort=size --reverse --total-size
alias lx = eza --icons=auto --group-directories-first --color=auto -l --sort=extension --git --header
alias l1 = eza --icons=never --group-directories-first --color=never -1
alias lr = eza --icons=auto --color=auto -l --recurse --git --time-style=relative --git-ignore
alias lX = eza --icons=auto --color=auto -la@ --header
alias lnk = eza --icons=auto --color=auto -la --header --time-style=relative

# ── BAT ──
alias cat = bat --style=auto
alias catn = bat --style=numbers
alias catp = bat --plain
alias catd = bat --diff
alias catj = bat --language=json
alias caty = bat --language=yaml
alias catm = bat --language=markdown

# ── FD ──
alias f = fd --hidden --follow
alias fd-dir = fd --type d --hidden --follow
alias fd-file = fd --type f --hidden --follow

# ── RIPGREP ──
alias rgs = rg --smart-case --hidden --follow --glob '!.git' --glob '!node_modules'
alias rgc = rg --smart-case --hidden --follow --glob '!.git' -C 3
alias rgf = rg --smart-case --hidden --follow --glob '!.git' --files-with-matches

# ── GIT ──
alias gs = git status --short --branch
alias gst = git status
alias ga = git add --all
alias gap = git add --patch
alias gc = git commit -m
alias gcs = git commit -s -m
alias gca = git commit --amend --no-edit
alias gp = git push
alias gpf = git push --force-with-lease
alias gpl = git pull --rebase
alias gfa = git fetch --all --prune --tags
alias glog = git log --oneline --graph --decorate --all
alias glg = git log --graph --pretty=format:'%C(auto)%h%d %s %C(dim)(%ar) %C(blue)<%an>%Creset' --all
alias gd = git diff
alias gds = git diff --staged
alias gb = git branch -vv
alias gba = git branch -avv
alias gco = git checkout
alias gcb = git checkout -b
alias gsw = git switch
alias gswc = git switch -c
alias gsta = git stash push -m
alias gstp = git stash pop
alias gstl = git stash list
alias grsh = git reset --soft HEAD~1
alias grhh = git reset --hard HEAD
alias grm = git remote -v
alias gtl = git tag -l --sort=-v:refname
alias gwt = git worktree list

# ── DOCKER ──
alias dk = docker
alias dkc = docker compose
alias dkcu = docker compose up -d
alias dkcd = docker compose down
alias dkcl = docker compose logs -f
alias dkcr = docker compose restart
alias dkcb = docker compose build --no-cache
alias dkv = docker volume ls
alias dkn = docker network ls
alias dkprune = docker system prune -af --volumes

# ── KUBERNETES ──
alias k = kubectl
alias kx = kubectl exec -it
alias kl = kubectl logs --tail=100
alias klf = kubectl logs -f --tail=200
alias kd = kubectl describe
alias krm = kubectl delete
alias kga = kubectl get all
alias kgp = kubectl get pods
alias kgpw = kubectl get pods -o wide
alias kgs = kubectl get svc
alias kgd = kubectl get deploy
alias kgn = kubectl get nodes -o wide
alias kgns = kubectl get ns
alias ka = kubectl apply -f
alias kdel = kubectl delete -f
alias kpf = kubectl port-forward
alias ktop = kubectl top pods
alias ktopn = kubectl top nodes

# ── NEOVIM ──
alias v = nvim
alias vi = nvim
alias vim = nvim
alias vd = nvim -d
alias vr = nvim -R
alias vn = nvim --clean

# ── DUST ──
alias du = dust
alias dus = dust -s
alias dut = dust -d 1

# ── DUF ──
alias df = duf

# ── BTOP ──
alias top = btop
alias htop = btop

# ── TLDR ──
alias h = tldr
alias tldrl = tldr --list
alias tldru = tldr --update

# ── NAVI ──
alias cheat = navi

# ── FASTFETCH ──
alias sysinfo = fastfetch
alias sysinfo-short = fastfetch --structure Title:OS:Host:Kernel:Uptime:Shell:Terminal:CPU:GPU:Memory

# ── GH ──
alias ghd = gh dash
alias ghh = gh
alias ghpr = gh pr create
alias ghprv = gh pr view --web
alias ghprl = gh pr list
alias ghi = gh issue create
alias ghil = gh issue list
alias ghrepo = gh repo view --web
alias ghclone = gh repo clone

# ── JUST ──
alias j = just
alias jl = just --list
alias jlu = just --list --unsorted
alias js = just --show
alias jd = just --dry-run

# ── TOPGRADE ──
alias upgrade = topgrade
alias upgrade-yes = topgrade --yes
alias upgrade-dry = topgrade --dry-run
alias upgrade-clean = topgrade --cleanup

# ── THEFUCK ──
alias please = fuck
alias fix = fuck
alias oops = fuck

# ── LAZYGIT ──
alias lg = lazygit

# ── LAZYDOCKER ──
alias ldk = lazydocker
alias ldocker = lazydocker

# ── CHEZMOI ──
alias cm = chezmoi
alias cma = chezmoi apply -v
alias cmd = chezmoi diff
alias cme = chezmoi edit
alias cmad = chezmoi add
alias cmcd = chezmoi cd
alias cmu = chezmoi update -v
alias cms = chezmoi status

# ── BROOT ──
alias brt = broot
alias brs = broot --sizes
alias brg = broot --git-status

# ── TMUX ──
alias ta = tmux attach -t
alias tl = tmux list-sessions
alias tn = tmux new-session -s
alias tk = tmux kill-session -t

# ── ZELLIJ ──
alias zj = zellij
alias zja = zellij attach
alias zjl = zellij list-sessions

# ── K9S ──
alias k9 = k9s
alias k9a = k9s --all-namespaces

# ── DIVE ──
alias dive-ci = dive --ci

# ── CURLIE ──
alias curl = curlie

# ── BANDWHICH ──
alias bw = sudo bandwhich

# ── DIFFTASTIC ──
alias dft = difft

# ── VIDDY ──
alias watch = viddy
alias watchd = viddy --differences

# ── LNAV ──
alias logs = lnav

# ── XH ──
alias http = xh
alias https = xh --https

# ── OUCH ──
alias pack = ouch compress
alias unpack = ouch decompress
alias lspack = ouch list

# ── JQ ──
alias jqp = jq '.'
alias jqc = jq -c '.'
alias jqr = jq -r '.'
alias jqk = jq 'keys'

# ── YQ ──
alias yqp = yq '.'
alias yqj = yq -o json '.'

# ── GUM ──

# ── HYPERFINE ──
alias bench = hyperfine
alias bench-shell = hyperfine --warmup 3 'zsh -ic exit' 'bash -ic exit'

# ── TOKEI ──
alias loc = tokei
alias loc-sort = tokei --sort code

# ── PROCS ──
alias ps = procs
alias pst = procs --tree
alias psw = procs --watch

# ── GLOW ──
alias md = glow
alias mdp = glow -p

# ── SD ──

# ── AGE ──

# ── HELM ──
alias hm = helm
alias hml = helm list
alias hmi = helm install
alias hmu = helm upgrade
alias hms = helm search repo

# ── TERRAFORM ──
alias tf = terraform
alias tfi = terraform init
alias tfp = terraform plan
alias tfa = terraform apply
alias tfd = terraform destroy

# ── ANSIBLE ──
alias ans = ansible
alias ansp = ansible-playbook
alias ansg = ansible-galaxy
alias ansv = ansible-vault

# ── ACT ──
alias act-dry = act --dryrun
alias act-list = act --list

# ── TRIVY ──
alias trivy-image = trivy image
alias trivy-fs = trivy fs .
alias trivy-repo = trivy repo

# ── SOPS ──

# ── BREW ──
# SKIPPED (complex): brewup
alias brewi = brew install
alias brews = brew search
alias brewinfo = brew info
alias brewls = brew list
alias brewout = brew outdated
alias brewdr = brew doctor
alias brewsvc = brew services list

# ── DELTA ──

# ── ZOXIDE ──

# ── ATUIN ──

# ── DIRENV ──

# ── CARAPACE ──

# ── MISE ──
# SKIPPED (complex): ruby-fix

# ── STARSHIP ──

# vim: ft=nu ts=2 sw=2 et
