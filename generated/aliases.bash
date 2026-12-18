# ═══════════════════════════════════════════════════════════════════════════
# @file        generated/aliases.bash
# @description Legacy generated Bash aliases retained for the v1-compatible
#              shell tree.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         docs/SSOT.md
# ═══════════════════════════════════════════════════════════════════════════

# ============================================================================
# Auto-generated aliases for bash
# DO NOT EDIT — regenerate from ssot/aliases.toml
# Generated: 2026-12-17T14:41:58Z
# ============================================================================

[ -n "${_BASH_GENERATED_ALIASES_LOADED:-}" ] && return 0
_BASH_GENERATED_ALIASES_LOADED=1

# ── GENERAL ──

alias c='clear'
alias q='exit'
alias reload='exec ${SHELL} -l'
alias mkd='mkdir -pv'
alias cx='chmod +x'
alias now='date '\''+%Y-%m-%dT%H:%M:%S%z'\'''
alias timestamp='date '\''+%s'\'''

# ── NAVIGATION ──

# SKIPPED: ..
# SKIPPED: ...
# SKIPPED: ....
# SKIPPED: .....
alias cdc='cd ${XDG_CONFIG_HOME:-~/.config}'
alias cdp='cd ~/Projects'
alias cdd='cd ~/Downloads'
alias cdt='cd ~/Desktop'
alias cdz='cd ${DOTFILES_DIR:-~/dotfiles}'

# ── FILE_OPS ──

alias cp='cp -iv'
alias mv='mv -iv'
alias rm='rm -iv'
alias rmf='rm -rfv'
alias cpr='cp -rv'
alias rcp='rsync -avhP --info=progress2'

# ── SYSTEM ──

alias psg='ps aux '
alias ports='ss -tulpn'
alias connections='ss -tupan'
alias myip='curl -s https://ifconfig.me && echo '\'''\'''
alias weather='curl -s '\''wttr.in?format=3'\'''
alias cal3='cal -3'
alias topmem='ps aux --sort=-%mem '
alias topcpu='ps aux --sort=-%cpu '
alias usage='df -h --total 2>/dev/null '

# ── NETWORK ──

alias ping='ping -c 5'
alias get='curl -sSL'
alias headers='curl -sSI'
alias dl='curl -LO --progress-bar'

# ── ARCHIVE ──

alias tgz='tar -czvf'
alias untgz='tar -xzvf'
alias tbz='tar -cjvf'
alias untbz='tar -xjvf'
alias txz='tar -cJvf'
alias untxz='tar -xJvf'

# ── ENCODING ──

alias urlencode='python3 -c '\''import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))'\'''
alias urldecode='python3 -c '\''import sys, urllib.parse; print(urllib.parse.unquote(sys.argv[1]))'\'''
alias jsonpp='python3 -m json.tool'
alias b64e='base64'
alias b64d='base64 --decode'
alias uuid='python3 -c '\''import uuid; print(uuid.uuid4())'\'''
alias genpass='openssl rand -base64 32'

# ── MISC ──

alias dirsize='du -sh . 2>/dev/null'

# ── DEV ──

alias dev='cd $DEV_HOME'
alias proj='cd $DEV_HOME/projects/personal'
alias work='cd $DEV_HOME/projects/work'
alias lab='cd $DEV_HOME/lab'
alias infra='cd $DEV_HOME/infra'
alias dt='cd $DEV_HOME/dotfiles'

# ── EZA (requires: eza) ──
if command -v eza &>/dev/null; then

alias ls='eza --icons --group-directories-first --color=always'
alias l='eza --icons=auto --group-directories-first --color=auto'
alias ll='eza --icons=auto --group-directories-first --color=auto -l --git --header --time-style=relative'
alias la='eza --icons=auto --group-directories-first --color=auto -la --git --header --time-style=relative'
alias lw='eza --icons=auto --group-directories-first --color=auto --across'
alias lt='eza --icons=auto --group-directories-first --color=auto --tree --level=1 --git-ignore'
alias lt2='eza --icons=auto --group-directories-first --color=auto --tree --level=2 --git-ignore'
alias lt3='eza --icons=auto --group-directories-first --color=auto --tree --level=3 --git-ignore'
alias lts='eza --icons=auto --group-directories-first --color=auto --tree --level=2 --git-ignore -l --total-size --no-permissions --no-user --no-time'
alias ld='eza --icons=auto --color=auto -lD'
alias lf='eza --icons=auto --color=auto -lf --git --header --time-style=relative'
alias ldot='eza --icons=auto --color=auto -la --git --header --time-style=relative -d .*'
alias lm='eza --icons=auto --group-directories-first --color=auto -l --sort=modified --reverse --git --time-style=relative'
alias lc='eza --icons=auto --group-directories-first --color=auto -l --sort=created --reverse --git --time-style=relative'
alias lS='eza --icons=auto --group-directories-first --color=auto -l --sort=size --reverse --total-size'
alias lx='eza --icons=auto --group-directories-first --color=auto -l --sort=extension --git --header'
alias l1='eza --icons=never --group-directories-first --color=never -1'
alias lr='eza --icons=auto --color=auto -l --recurse --git --time-style=relative --git-ignore'
alias lX='eza --icons=auto --color=auto -la@ --header'
alias lnk='eza --icons=auto --color=auto -la --header --time-style=relative '

fi

# ── BAT (requires: bat) ──
if command -v bat &>/dev/null || command -v batcat &>/dev/null; then

alias cat='bat --style=auto'
alias catn='bat --style=numbers'
alias catp='bat --plain'
alias catd='bat --diff'
alias catj='bat --language=json'
alias caty='bat --language=yaml'
alias catm='bat --language=markdown'

fi

# ── FD (requires: fd) ──
if command -v fd &>/dev/null || command -v fdfind &>/dev/null; then

alias f='fd --hidden --follow'
alias fd-dir='fd --type d --hidden --follow'
alias fd-file='fd --type f --hidden --follow'

fi

# ── RIPGREP (requires: rg) ──
if command -v rg &>/dev/null; then

alias rgs='rg --smart-case --hidden --follow --glob '\''!.git'\'' --glob '\''!node_modules'\'''
alias rgc='rg --smart-case --hidden --follow --glob '\''!.git'\'' -C 3'
alias rgf='rg --smart-case --hidden --follow --glob '\''!.git'\'' --files-with-matches'

fi

# ── GIT (requires: git) ──
if command -v git &>/dev/null; then

alias gs='git status --short --branch'
alias gst='git status'
alias ga='git add --all'
alias gap='git add --patch'
alias gc='git commit -m'
alias gcs='git commit -s -m'
alias gca='git commit --amend --no-edit'
alias gp='git push'
alias gpf='git push --force-with-lease'
alias gpl='git pull --rebase'
alias gfa='git fetch --all --prune --tags'
alias glog='git log --oneline --graph --decorate --all'
alias glg='git log --graph --pretty=format:'\''%C(auto)%h%d %s %C(dim)(%ar) %C(blue)<%an>%Creset'\'' --all'
alias gd='git diff'
alias gds='git diff --staged'
alias gb='git branch -vv'
alias gba='git branch -avv'
alias gco='git checkout'
alias gcb='git checkout -b'
alias gsw='git switch'
alias gswc='git switch -c'
alias gsta='git stash push -m'
alias gstp='git stash pop'
alias gstl='git stash list'
alias grsh='git reset --soft HEAD~1'
alias grhh='git reset --hard HEAD'
alias grm='git remote -v'
alias gtl='git tag -l --sort=-v:refname'
alias gwt='git worktree list'

fi

# ── DOCKER (requires: docker) ──
if command -v docker &>/dev/null || command -v podman &>/dev/null; then

alias dk='docker'
alias dkc='docker compose'
alias dkcu='docker compose up -d'
alias dkcd='docker compose down'
alias dkcl='docker compose logs -f'
alias dkcr='docker compose restart'
alias dkcb='docker compose build --no-cache'
alias dkv='docker volume ls'
alias dkn='docker network ls'
alias dkprune='docker system prune -af --volumes'

fi

# ── KUBERNETES (requires: kubectl) ──
if command -v kubectl &>/dev/null; then

alias k='kubectl'
alias kx='kubectl exec -it'
alias kl='kubectl logs --tail=100'
alias klf='kubectl logs -f --tail=200'
alias kd='kubectl describe'
alias krm='kubectl delete'
alias kga='kubectl get all'
alias kgp='kubectl get pods'
alias kgpw='kubectl get pods -o wide'
alias kgs='kubectl get svc'
alias kgd='kubectl get deploy'
alias kgn='kubectl get nodes -o wide'
alias kgns='kubectl get ns'
alias ka='kubectl apply -f'
alias kdel='kubectl delete -f'
alias kpf='kubectl port-forward'
alias ktop='kubectl top pods'
alias ktopn='kubectl top nodes'

fi

# ── NEOVIM (requires: nvim) ──
if command -v nvim &>/dev/null; then

alias v='nvim'
alias vi='nvim'
alias vim='nvim'
alias vd='nvim -d'
alias vr='nvim -R'
alias vn='nvim --clean'

fi

# ── DUST (requires: dust) ──
if command -v dust &>/dev/null; then

alias du='dust'
alias dus='dust -s'
alias dut='dust -d 1'

fi

# ── DUF (requires: duf) ──
if command -v duf &>/dev/null; then

alias df='duf'

fi

# ── BTOP (requires: btop) ──
if command -v btop &>/dev/null; then

alias top='btop'
alias htop='btop'

fi

# ── TLDR (requires: tldr) ──
if command -v tldr &>/dev/null; then

alias h='tldr'
alias tldrl='tldr --list'
alias tldru='tldr --update'

fi

# ── NAVI (requires: navi) ──
if command -v navi &>/dev/null; then

alias cheat='navi'

fi

# ── FASTFETCH (requires: fastfetch) ──
if command -v fastfetch &>/dev/null; then

alias sysinfo='fastfetch'
alias sysinfo-short='fastfetch --structure Title:OS:Host:Kernel:Uptime:Shell:Terminal:CPU:GPU:Memory'

fi

# ── GH (requires: gh) ──
if command -v gh &>/dev/null; then

alias ghd='gh dash'
alias ghh='gh'
alias ghpr='gh pr create'
alias ghprv='gh pr view --web'
alias ghprl='gh pr list'
alias ghi='gh issue create'
alias ghil='gh issue list'
alias ghrepo='gh repo view --web'
alias ghclone='gh repo clone'

fi

# ── JUST (requires: just) ──
if command -v just &>/dev/null; then

alias j='just'
alias jl='just --list'
alias jlu='just --list --unsorted'
alias js='just --show'
alias jd='just --dry-run'

fi

# ── TOPGRADE (requires: topgrade) ──
if command -v topgrade &>/dev/null; then

alias upgrade='topgrade'
alias upgrade-yes='topgrade --yes'
alias upgrade-dry='topgrade --dry-run'
alias upgrade-clean='topgrade --cleanup'

fi

# ── THEFUCK (requires: thefuck) ──
if command -v thefuck &>/dev/null; then

alias please='fuck'
alias fix='fuck'
alias oops='fuck'

fi

# ── LAZYGIT (requires: lazygit) ──
if command -v lazygit &>/dev/null; then

alias lg='lazygit'

fi

# ── LAZYDOCKER (requires: lazydocker) ──
if command -v lazydocker &>/dev/null; then

alias ldk='lazydocker'
alias ldocker='lazydocker'

fi

# ── CHEZMOI (requires: chezmoi) ──
if command -v chezmoi &>/dev/null; then

alias cm='chezmoi'
alias cma='chezmoi apply -v'
alias cmd='chezmoi diff'
alias cme='chezmoi edit'
alias cmad='chezmoi add'
alias cmcd='chezmoi cd'
alias cmu='chezmoi update -v'
alias cms='chezmoi status'

fi

# ── BROOT (requires: broot) ──
if command -v broot &>/dev/null; then

alias brt='broot'
alias brs='broot --sizes'
alias brg='broot --git-status'

fi

# ── TMUX (requires: tmux) ──
if command -v tmux &>/dev/null; then

alias ta='tmux attach -t'
alias tl='tmux list-sessions'
alias tn='tmux new-session -s'
alias tk='tmux kill-session -t'

fi

# ── ZELLIJ (requires: zellij) ──
if command -v zellij &>/dev/null; then

alias zj='zellij'
alias zja='zellij attach'
alias zjl='zellij list-sessions'

fi

# ── K9S (requires: k9s) ──
if command -v k9s &>/dev/null; then

alias k9='k9s'
alias k9a='k9s --all-namespaces'

fi

# ── DIVE (requires: dive) ──
if command -v dive &>/dev/null; then

alias dive-ci='dive --ci'

fi

# ── CURLIE (requires: curlie) ──
if command -v curlie &>/dev/null; then

alias curl='curlie'

fi

# ── BANDWHICH (requires: bandwhich) ──
if command -v bandwhich &>/dev/null; then

alias bw='sudo bandwhich'

fi

# ── DIFFTASTIC (requires: difft) ──
if command -v difft &>/dev/null; then

alias dft='difft'

fi

# ── VIDDY (requires: viddy) ──
if command -v viddy &>/dev/null; then

alias watch='viddy'
alias watchd='viddy --differences'

fi

# ── LNAV (requires: lnav) ──
if command -v lnav &>/dev/null; then

alias logs='lnav'

fi

# ── XH (requires: xh) ──
if command -v xh &>/dev/null; then

alias http='xh'
alias https='xh --https'

fi

# ── OUCH (requires: ouch) ──
if command -v ouch &>/dev/null; then

alias pack='ouch compress'
alias unpack='ouch decompress'
alias lspack='ouch list'

fi

# ── JQ (requires: jq) ──
if command -v jq &>/dev/null; then

alias jqp='jq '\''.'\'''
alias jqc='jq -c '\''.'\'''
alias jqr='jq -r '\''.'\'''
alias jqk='jq '\''keys'\'''

fi

# ── YQ (requires: yq) ──
if command -v yq &>/dev/null; then

alias yqp='yq '\''.'\'''
alias yqj='yq -o json '\''.'\'''

fi

# ── HYPERFINE (requires: hyperfine) ──
if command -v hyperfine &>/dev/null; then

alias bench='hyperfine'
alias bench-shell='hyperfine --warmup 3 '\''zsh -ic exit'\'' '\''bash -ic exit'\'''

fi

# ── TOKEI (requires: tokei) ──
if command -v tokei &>/dev/null; then

alias loc='tokei'
alias loc-sort='tokei --sort code'

fi

# ── PROCS (requires: procs) ──
if command -v procs &>/dev/null; then

alias ps='procs'
alias pst='procs --tree'
alias psw='procs --watch'

fi

# ── GLOW (requires: glow) ──
if command -v glow &>/dev/null; then

alias md='glow'
alias mdp='glow -p'

fi

# ── HELM (requires: helm) ──
if command -v helm &>/dev/null; then

alias hm='helm'
alias hml='helm list'
alias hmi='helm install'
alias hmu='helm upgrade'
alias hms='helm search repo'

fi

# ── TERRAFORM (requires: terraform) ──
if command -v terraform &>/dev/null || command -v tofu &>/dev/null; then

alias tf='terraform'
alias tfi='terraform init'
alias tfp='terraform plan'
alias tfa='terraform apply'
alias tfd='terraform destroy'

fi

# ── ANSIBLE (requires: ansible) ──
if command -v ansible &>/dev/null; then

alias ans='ansible'
alias ansp='ansible-playbook'
alias ansg='ansible-galaxy'
alias ansv='ansible-vault'

fi

# ── ACT (requires: act) ──
if command -v act &>/dev/null; then

alias act-dry='act --dryrun'
alias act-list='act --list'

fi

# ── TRIVY (requires: trivy) ──
if command -v trivy &>/dev/null; then

alias trivy-image='trivy image'
alias trivy-fs='trivy fs .'
alias trivy-repo='trivy repo'

fi

# ── BREW (requires: brew) ──
if command -v brew &>/dev/null; then

alias brewup='brew update && brew upgrade && brew cleanup --prune=7'
alias brewi='brew install'
alias brews='brew search'
alias brewinfo='brew info'
alias brewls='brew list'
alias brewout='brew outdated'
alias brewdr='brew doctor'
alias brewsvc='brew services list'

fi

# ── MISE (requires: mise) ──
if command -v mise &>/dev/null; then

alias ruby-fix='mise uninstall ruby@latest && mise install ruby@latest'

fi

# vim: ft=bash ts=2 sw=2 et
