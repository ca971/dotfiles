# ═══════════════════════════════════════════════════════════════════════════
# @file        generated/aliases.fish
# @description Legacy generated Fish abbreviations retained for the
#              v1-compatible shell tree.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         docs/SSOT.md
# ═══════════════════════════════════════════════════════════════════════════

# ============================================================================
# Auto-generated aliases for fish
# DO NOT EDIT — regenerate from ssot/aliases.toml
# Generated: 2026-12-17T14:41:58Z
# ============================================================================

# ── GENERAL ──

abbr -a c 'clear'
abbr -a q 'exit'
abbr -a reload 'exec ${SHELL} -l'
abbr -a mkd 'mkdir -pv'
abbr -a cx 'chmod +x'
abbr -a now 'date \'+%Y-%m-%dT%H:%M:%S%z\''
abbr -a timestamp 'date \'+%s\''

# ── NAVIGATION ──

# SKIPPED: ..
# SKIPPED: ...
# SKIPPED: ....
# SKIPPED: .....
abbr -a cdc 'cd ${XDG_CONFIG_HOME:-~/.config}'
abbr -a cdp 'cd ~/Projects'
abbr -a cdd 'cd ~/Downloads'
abbr -a cdt 'cd ~/Desktop'
abbr -a cdz 'cd ${DOTFILES_DIR:-~/dotfiles}'

# ── FILE_OPS ──

abbr -a cp 'cp -iv'
abbr -a mv 'mv -iv'
abbr -a rm 'rm -iv'
abbr -a rmf 'rm -rfv'
abbr -a cpr 'cp -rv'
abbr -a rcp 'rsync -avhP --info=progress2'

# ── SYSTEM ──

abbr -a psg 'ps aux '
abbr -a ports 'ss -tulpn'
abbr -a connections 'ss -tupan'
alias myip 'curl -s https://ifconfig.me && echo \'\''
abbr -a weather 'curl -s \'wttr.in?format=3\''
abbr -a cal3 'cal -3'
abbr -a topmem 'ps aux --sort=-%mem '
abbr -a topcpu 'ps aux --sort=-%cpu '
alias usage 'df -h --total 2>/dev/null '

# ── NETWORK ──

abbr -a ping 'ping -c 5'
abbr -a get 'curl -sSL'
abbr -a headers 'curl -sSI'
abbr -a dl 'curl -LO --progress-bar'

# ── ARCHIVE ──

abbr -a tgz 'tar -czvf'
abbr -a untgz 'tar -xzvf'
abbr -a tbz 'tar -cjvf'
abbr -a untbz 'tar -xjvf'
abbr -a txz 'tar -cJvf'
abbr -a untxz 'tar -xJvf'

# ── ENCODING ──

alias urlencode 'python3 -c \'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))\''
alias urldecode 'python3 -c \'import sys, urllib.parse; print(urllib.parse.unquote(sys.argv[1]))\''
abbr -a jsonpp 'python3 -m json.tool'
abbr -a b64e 'base64'
abbr -a b64d 'base64 --decode'
alias uuid 'python3 -c \'import uuid; print(uuid.uuid4())\''
abbr -a genpass 'openssl rand -base64 32'

# ── MISC ──

alias dirsize 'du -sh . 2>/dev/null'

# ── DEV ──

abbr -a dev 'cd $DEV_HOME'
abbr -a proj 'cd $DEV_HOME/projects/personal'
abbr -a work 'cd $DEV_HOME/projects/work'
abbr -a lab 'cd $DEV_HOME/lab'
abbr -a infra 'cd $DEV_HOME/infra'
abbr -a dt 'cd $DEV_HOME/dotfiles'

# ── EZA (requires: eza) ──
if type -q eza

abbr -a ls 'eza --icons --group-directories-first --color=always'
abbr -a l 'eza --icons=auto --group-directories-first --color=auto'
abbr -a ll 'eza --icons=auto --group-directories-first --color=auto -l --git --header --time-style=relative'
abbr -a la 'eza --icons=auto --group-directories-first --color=auto -la --git --header --time-style=relative'
abbr -a lw 'eza --icons=auto --group-directories-first --color=auto --across'
abbr -a lt 'eza --icons=auto --group-directories-first --color=auto --tree --level=1 --git-ignore'
abbr -a lt2 'eza --icons=auto --group-directories-first --color=auto --tree --level=2 --git-ignore'
abbr -a lt3 'eza --icons=auto --group-directories-first --color=auto --tree --level=3 --git-ignore'
abbr -a lts 'eza --icons=auto --group-directories-first --color=auto --tree --level=2 --git-ignore -l --total-size --no-permissions --no-user --no-time'
abbr -a ld 'eza --icons=auto --color=auto -lD'
abbr -a lf 'eza --icons=auto --color=auto -lf --git --header --time-style=relative'
abbr -a ldot 'eza --icons=auto --color=auto -la --git --header --time-style=relative -d .*'
abbr -a lm 'eza --icons=auto --group-directories-first --color=auto -l --sort=modified --reverse --git --time-style=relative'
abbr -a lc 'eza --icons=auto --group-directories-first --color=auto -l --sort=created --reverse --git --time-style=relative'
abbr -a lS 'eza --icons=auto --group-directories-first --color=auto -l --sort=size --reverse --total-size'
abbr -a lx 'eza --icons=auto --group-directories-first --color=auto -l --sort=extension --git --header'
abbr -a l1 'eza --icons=never --group-directories-first --color=never -1'
abbr -a lr 'eza --icons=auto --color=auto -l --recurse --git --time-style=relative --git-ignore'
abbr -a lX 'eza --icons=auto --color=auto -la@ --header'
abbr -a lnk 'eza --icons=auto --color=auto -la --header --time-style=relative '

end

# ── BAT (requires: bat) ──
if type -q bat; or type -q batcat

abbr -a cat 'bat --style=auto'
abbr -a catn 'bat --style=numbers'
abbr -a catp 'bat --plain'
abbr -a catd 'bat --diff'
abbr -a catj 'bat --language=json'
abbr -a caty 'bat --language=yaml'
abbr -a catm 'bat --language=markdown'

end

# ── FD (requires: fd) ──
if type -q fd; or type -q fdfind

abbr -a f 'fd --hidden --follow'
abbr -a fd-dir 'fd --type d --hidden --follow'
abbr -a fd-file 'fd --type f --hidden --follow'

end

# ── RIPGREP (requires: rg) ──
if type -q rg

abbr -a rgs 'rg --smart-case --hidden --follow --glob \'!.git\' --glob \'!node_modules\''
abbr -a rgc 'rg --smart-case --hidden --follow --glob \'!.git\' -C 3'
abbr -a rgf 'rg --smart-case --hidden --follow --glob \'!.git\' --files-with-matches'

end

# ── GIT (requires: git) ──
if type -q git

abbr -a gs 'git status --short --branch'
abbr -a gst 'git status'
abbr -a ga 'git add --all'
abbr -a gap 'git add --patch'
abbr -a gc 'git commit -m'
abbr -a gcs 'git commit -s -m'
abbr -a gca 'git commit --amend --no-edit'
abbr -a gp 'git push'
abbr -a gpf 'git push --force-with-lease'
abbr -a gpl 'git pull --rebase'
abbr -a gfa 'git fetch --all --prune --tags'
abbr -a glog 'git log --oneline --graph --decorate --all'
alias glg 'git log --graph --pretty=format:\'%C(auto)%h%d %s %C(dim)(%ar) %C(blue)<%an>%Creset\' --all'
abbr -a gd 'git diff'
abbr -a gds 'git diff --staged'
abbr -a gb 'git branch -vv'
abbr -a gba 'git branch -avv'
abbr -a gco 'git checkout'
abbr -a gcb 'git checkout -b'
abbr -a gsw 'git switch'
abbr -a gswc 'git switch -c'
abbr -a gsta 'git stash push -m'
abbr -a gstp 'git stash pop'
abbr -a gstl 'git stash list'
abbr -a grsh 'git reset --soft HEAD~1'
abbr -a grhh 'git reset --hard HEAD'
abbr -a grm 'git remote -v'
abbr -a gtl 'git tag -l --sort=-v:refname'
abbr -a gwt 'git worktree list'

end

# ── DOCKER (requires: docker) ──
if type -q docker; or type -q podman

abbr -a dk 'docker'
abbr -a dkc 'docker compose'
abbr -a dkcu 'docker compose up -d'
abbr -a dkcd 'docker compose down'
abbr -a dkcl 'docker compose logs -f'
abbr -a dkcr 'docker compose restart'
abbr -a dkcb 'docker compose build --no-cache'
abbr -a dkv 'docker volume ls'
abbr -a dkn 'docker network ls'
abbr -a dkprune 'docker system prune -af --volumes'

end

# ── KUBERNETES (requires: kubectl) ──
if type -q kubectl

abbr -a k 'kubectl'
abbr -a kx 'kubectl exec -it'
abbr -a kl 'kubectl logs --tail=100'
abbr -a klf 'kubectl logs -f --tail=200'
abbr -a kd 'kubectl describe'
abbr -a krm 'kubectl delete'
abbr -a kga 'kubectl get all'
abbr -a kgp 'kubectl get pods'
abbr -a kgpw 'kubectl get pods -o wide'
abbr -a kgs 'kubectl get svc'
abbr -a kgd 'kubectl get deploy'
abbr -a kgn 'kubectl get nodes -o wide'
abbr -a kgns 'kubectl get ns'
abbr -a ka 'kubectl apply -f'
abbr -a kdel 'kubectl delete -f'
abbr -a kpf 'kubectl port-forward'
abbr -a ktop 'kubectl top pods'
abbr -a ktopn 'kubectl top nodes'

end

# ── NEOVIM (requires: nvim) ──
if type -q nvim

abbr -a v 'nvim'
abbr -a vi 'nvim'
abbr -a vim 'nvim'
abbr -a vd 'nvim -d'
abbr -a vr 'nvim -R'
abbr -a vn 'nvim --clean'

end

# ── DUST (requires: dust) ──
if type -q dust

abbr -a du 'dust'
abbr -a dus 'dust -s'
abbr -a dut 'dust -d 1'

end

# ── DUF (requires: duf) ──
if type -q duf

abbr -a df 'duf'

end

# ── BTOP (requires: btop) ──
if type -q btop

abbr -a top 'btop'
abbr -a htop 'btop'

end

# ── TLDR (requires: tldr) ──
if type -q tldr

abbr -a h 'tldr'
abbr -a tldrl 'tldr --list'
abbr -a tldru 'tldr --update'

end

# ── NAVI (requires: navi) ──
if type -q navi

abbr -a cheat 'navi'

end

# ── FASTFETCH (requires: fastfetch) ──
if type -q fastfetch

abbr -a sysinfo 'fastfetch'
abbr -a sysinfo-short 'fastfetch --structure Title:OS:Host:Kernel:Uptime:Shell:Terminal:CPU:GPU:Memory'

end

# ── GH (requires: gh) ──
if type -q gh

abbr -a ghd 'gh dash'
abbr -a ghh 'gh'
abbr -a ghpr 'gh pr create'
abbr -a ghprv 'gh pr view --web'
abbr -a ghprl 'gh pr list'
abbr -a ghi 'gh issue create'
abbr -a ghil 'gh issue list'
abbr -a ghrepo 'gh repo view --web'
abbr -a ghclone 'gh repo clone'

end

# ── JUST (requires: just) ──
if type -q just

abbr -a j 'just'
abbr -a jl 'just --list'
abbr -a jlu 'just --list --unsorted'
abbr -a js 'just --show'
abbr -a jd 'just --dry-run'

end

# ── TOPGRADE (requires: topgrade) ──
if type -q topgrade

abbr -a upgrade 'topgrade'
abbr -a upgrade-yes 'topgrade --yes'
abbr -a upgrade-dry 'topgrade --dry-run'
abbr -a upgrade-clean 'topgrade --cleanup'

end

# ── THEFUCK (requires: thefuck) ──
if type -q thefuck

abbr -a please 'fuck'
abbr -a fix 'fuck'
abbr -a oops 'fuck'

end

# ── LAZYGIT (requires: lazygit) ──
if type -q lazygit

abbr -a lg 'lazygit'

end

# ── LAZYDOCKER (requires: lazydocker) ──
if type -q lazydocker

abbr -a ldk 'lazydocker'
abbr -a ldocker 'lazydocker'

end

# ── CHEZMOI (requires: chezmoi) ──
if type -q chezmoi

abbr -a cm 'chezmoi'
abbr -a cma 'chezmoi apply -v'
abbr -a cmd 'chezmoi diff'
abbr -a cme 'chezmoi edit'
abbr -a cmad 'chezmoi add'
abbr -a cmcd 'chezmoi cd'
abbr -a cmu 'chezmoi update -v'
abbr -a cms 'chezmoi status'

end

# ── BROOT (requires: broot) ──
if type -q broot

abbr -a brt 'broot'
abbr -a brs 'broot --sizes'
abbr -a brg 'broot --git-status'

end

# ── TMUX (requires: tmux) ──
if type -q tmux

abbr -a ta 'tmux attach -t'
abbr -a tl 'tmux list-sessions'
abbr -a tn 'tmux new-session -s'
abbr -a tk 'tmux kill-session -t'

end

# ── ZELLIJ (requires: zellij) ──
if type -q zellij

abbr -a zj 'zellij'
abbr -a zja 'zellij attach'
abbr -a zjl 'zellij list-sessions'

end

# ── K9S (requires: k9s) ──
if type -q k9s

abbr -a k9 'k9s'
abbr -a k9a 'k9s --all-namespaces'

end

# ── DIVE (requires: dive) ──
if type -q dive

abbr -a dive-ci 'dive --ci'

end

# ── CURLIE (requires: curlie) ──
if type -q curlie

abbr -a curl 'curlie'

end

# ── BANDWHICH (requires: bandwhich) ──
if type -q bandwhich

abbr -a bw 'sudo bandwhich'

end

# ── DIFFTASTIC (requires: difft) ──
if type -q difft

abbr -a dft 'difft'

end

# ── VIDDY (requires: viddy) ──
if type -q viddy

abbr -a watch 'viddy'
abbr -a watchd 'viddy --differences'

end

# ── LNAV (requires: lnav) ──
if type -q lnav

abbr -a logs 'lnav'

end

# ── XH (requires: xh) ──
if type -q xh

abbr -a http 'xh'
abbr -a https 'xh --https'

end

# ── OUCH (requires: ouch) ──
if type -q ouch

abbr -a pack 'ouch compress'
abbr -a unpack 'ouch decompress'
abbr -a lspack 'ouch list'

end

# ── JQ (requires: jq) ──
if type -q jq

abbr -a jqp 'jq \'.\''
abbr -a jqc 'jq -c \'.\''
abbr -a jqr 'jq -r \'.\''
abbr -a jqk 'jq \'keys\''

end

# ── YQ (requires: yq) ──
if type -q yq

abbr -a yqp 'yq \'.\''
abbr -a yqj 'yq -o json \'.\''

end

# ── HYPERFINE (requires: hyperfine) ──
if type -q hyperfine

abbr -a bench 'hyperfine'
abbr -a bench-shell 'hyperfine --warmup 3 \'zsh -ic exit\' \'bash -ic exit\''

end

# ── TOKEI (requires: tokei) ──
if type -q tokei

abbr -a loc 'tokei'
abbr -a loc-sort 'tokei --sort code'

end

# ── PROCS (requires: procs) ──
if type -q procs

abbr -a ps 'procs'
abbr -a pst 'procs --tree'
abbr -a psw 'procs --watch'

end

# ── GLOW (requires: glow) ──
if type -q glow

abbr -a md 'glow'
abbr -a mdp 'glow -p'

end

# ── HELM (requires: helm) ──
if type -q helm

abbr -a hm 'helm'
abbr -a hml 'helm list'
abbr -a hmi 'helm install'
abbr -a hmu 'helm upgrade'
abbr -a hms 'helm search repo'

end

# ── TERRAFORM (requires: terraform) ──
if type -q terraform; or type -q tofu

abbr -a tf 'terraform'
abbr -a tfi 'terraform init'
abbr -a tfp 'terraform plan'
abbr -a tfa 'terraform apply'
abbr -a tfd 'terraform destroy'

end

# ── ANSIBLE (requires: ansible) ──
if type -q ansible

abbr -a ans 'ansible'
abbr -a ansp 'ansible-playbook'
abbr -a ansg 'ansible-galaxy'
abbr -a ansv 'ansible-vault'

end

# ── ACT (requires: act) ──
if type -q act

abbr -a act-dry 'act --dryrun'
abbr -a act-list 'act --list'

end

# ── TRIVY (requires: trivy) ──
if type -q trivy

abbr -a trivy-image 'trivy image'
abbr -a trivy-fs 'trivy fs .'
abbr -a trivy-repo 'trivy repo'

end

# ── BREW (requires: brew) ──
if type -q brew

alias brewup 'brew update && brew upgrade && brew cleanup --prune=7'
abbr -a brewi 'brew install'
abbr -a brews 'brew search'
abbr -a brewinfo 'brew info'
abbr -a brewls 'brew list'
abbr -a brewout 'brew outdated'
abbr -a brewdr 'brew doctor'
abbr -a brewsvc 'brew services list'

end

# ── MISE (requires: mise) ──
if type -q mise

alias ruby-fix 'mise uninstall ruby@latest && mise install ruby@latest'

end

# vim: ft=fish ts=2 sw=2 et
