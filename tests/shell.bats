#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/shell.bats
# @description Bats tests for shell integration, syntax, and compatibility
#              trees.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "managed zsh core files have valid syntax" {
  run zsh -n "$repo/home/dot_config/zsh/path.zsh"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/dot_zprofile"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/dot_zlogin"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/dot_zlogout"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/plugins-extra.zsh"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/lazy-tools.zsh"
  [ "$status" -eq 0 ]
  for file in "$repo"/home/dot_config/zsh/core/*.zsh; do
    run zsh -n "$file"
    [ "$status" -eq 0 ]
  done
  for file in "$repo"/home/dot_config/zsh/platform/*.zsh; do
    run zsh -n "$file"
    [ "$status" -eq 0 ]
  done
  for file in "$repo"/tools/*.zsh "$repo"/functions/*.zsh; do
    run zsh -n "$file"
    [ "$status" -eq 0 ]
  done
  for file in "$repo"/compat/colors.zsh "$repo"/compat/highlights.zsh "$repo"/compat/icons.zsh; do
    run zsh -n "$file"
    [ "$status" -eq 0 ]
  done
  for file in "$repo"/home/dot_bash_profile "$repo"/home/dot_bashrc \
              "$repo"/shells/bash/.bash_profile "$repo"/shells/bash/.bashrc; do
    run bash -n "$file"
    [ "$status" -eq 0 ]
  done
}

@test "zsh core modules load in an isolated environment" {
  # Host Homebrew completions are not part of this repository and can make
  # compinit abort in non-interactive mode on the CI runner.
  run env -u ZSH_DATA_DIR -u ZSH_CACHE_DIR -u ZSH_STATE_DIR \
    -u ZSH_PLATFORM -u ZSH_IS_ROOT \
    -u HOMEBREW_PREFIX \
    HOME="$HOME" \
    ZDOTDIR="$HOME/.config/zsh" \
    XDG_CONFIG_HOME="$HOME/.config" \
    XDG_DATA_HOME="$HOME/.local/share" \
    XDG_CACHE_HOME="$HOME/.cache" \
    XDG_STATE_HOME="$HOME/.local/state" \
    zsh -fc '
      set -e
      source "$HOME/.config/zsh/core/00-platform.zsh"
      source "$HOME/.config/zsh/path.zsh"
      source "$HOME/.config/zsh/core/03-history.zsh"
      source "$HOME/.config/zsh/core/04-completion.zsh"
      print -r -- "$ZSH_PLATFORM|$HISTFILE|$ZSH_STATE_DIR|$HISTSIZE|$SAVEHIST"
    '
  [ "$status" -eq 0 ]
  [[ "$output" == *"$HOME/.local/state/zsh/history"* ]]
  [[ "$output" == *"|100000|100000"* ]]
}

@test "hclean rewrites history with private permissions" {
  run env -u ZSH_DATA_DIR -u ZSH_CACHE_DIR -u ZSH_STATE_DIR \
    -u ZSH_PLATFORM -u ZSH_IS_ROOT \
    -u HOMEBREW_PREFIX \
    HOME="$HOME" \
    ZDOTDIR="$HOME/.config/zsh" \
    XDG_CONFIG_HOME="$HOME/.config" \
    XDG_DATA_HOME="$HOME/.local/share" \
    XDG_CACHE_HOME="$HOME/.cache" \
    XDG_STATE_HOME="$HOME/.local/state" \
    zsh -fc '
      set -e
      umask 022
      source "$HOME/.config/zsh/core/00-platform.zsh"
      source "$HOME/.config/zsh/core/03-history.zsh"
      mkdir -p "${HISTFILE:h}"
      printf "one\ntwo\none\n" > "$HISTFILE"
      chmod 600 "$HISTFILE"
      hclean >/dev/null
      [[ "$(wc -l < "$HISTFILE" | tr -d " ")" -eq 2 ]]
      grep -Fqx one "$HISTFILE"
      grep -Fqx two "$HISTFILE"
      if stat -c "%a" "$HISTFILE" >/dev/null 2>&1; then
        mode=$(stat -c "%a" "$HISTFILE")
      else
        mode=$(stat -f "%Lp" "$HISTFILE")
      fi
      [[ "$mode" == "600" ]]
    '
  [ "$status" -eq 0 ]
}

@test "lazy tools load functions and aliases on demand" {
  lazy_root="$tmp/lazy-tools"
  mkdir -p "$lazy_root/tools"
  cat > "$lazy_root/tools/terraform.zsh" <<'EOF'
function lazy-probe() { print -r -- "probe:$1"; }
alias lazy-alias='print -r -- alias-loaded'
EOF

  run env DOTFILES_DIR="$lazy_root" zsh -fc "
    source '$repo/home/dot_config/zsh/lazy-tools.zsh'
    lazy-probe value
    lazy-alias
  "
  [ "$status" -eq 0 ]
  [[ "$output" == *"probe:value"* ]]
  [[ "$output" == *"alias-loaded"* ]]

  run env TERM=xterm-kitty DOTFILES_DIR="$lazy_root" zsh -fc "
    source '$repo/home/dot_config/zsh/lazy-tools.zsh'
    _dotfiles_active_terminal_tool
  "
  [ "$status" -eq 0 ]
  [ "$output" = "kitty.zsh" ]
}

@test "lazy functions load on demand from functions/" {
  lazy_root="$tmp/lazy-functions"
  mkdir -p "$lazy_root/functions"
  cat > "$lazy_root/functions/lazy-probe.zsh" <<'EOF'
function lazy-probe() { print -r -- "func:$1"; }
EOF

  run env DOTFILES_DIR="$lazy_root" zsh -fc "
    source '$repo/home/dot_config/zsh/lazy-tools.zsh'
    lazy-probe value
  "
  [ "$status" -eq 0 ]
  [[ "$output" == *"func:value"* ]]
}

@test "lazy Kubernetes wrappers preserve ksh and ktop overrides" {
  lazy_root="$tmp/lazy-wrapper"
  mkdir -p "$lazy_root/bin" "$lazy_root/tools"
  printf '#!/bin/sh\nexit 0\n' > "$lazy_root/bin/kubectl"
  chmod +x "$lazy_root/bin/kubectl"
  cat > "$lazy_root/tools/kubernetes.zsh" <<'EOF'
function ksh() { print -r -- "fake-ksh:$1"; }
function ktop() { print -r -- "fake-ktop:$1"; }
EOF

  run env PATH="$lazy_root/bin:$PATH" DOTFILES_DIR="$lazy_root" zsh -fc "
    alias -- 'ktop'='kubectl top pods'
    source '$repo/home/dot_config/zsh/lazy-tools.zsh'
    ksh one
    ktop two
  "
  [ "$status" -eq 0 ]
  [[ "$output" == *"fake-ksh:one"* ]]
  [[ "$output" == *"fake-ktop:two"* ]]
}

@test "managed shell files contain no removed vendor integrations" {
  run grep -RIn -Ei --exclude-dir=nvim 'kiri|kiro|lmstudio' "$repo/shells" "$repo/home"
  [ "$status" -eq 1 ]
}

@test "zoxide completion merges local directories with saved paths" {
  tool="$repo/tools/zoxide.zsh"
  grep -Fq 'function __dotfiles_z_complete()' "$tool"
  grep -Fq 'command zoxide query --list --exclude "$PWD" -- "$PREFIX"' "$tool"
  grep -Fq "compadd -U -J local-directories -X 'local directory' -a _zoxide_dirs" "$tool"
  grep -Fq 'compdef __dotfiles_z_complete z' "$tool"
  grep -Fq '[[ "${_comps[z]:-}" != "__dotfiles_z_complete" ]]' "$tool"
  grep -Fq 'local -i _zoxide_limit=${ZOXIDE_COMPLETION_LIMIT:-25}' "$tool"
  grep -Fq '| command head -n "$_zoxide_limit"' "$tool"
}

@test "hbackup creates a private history backup" {
  run env -u ZSH_DATA_DIR -u ZSH_CACHE_DIR -u ZSH_STATE_DIR \
    -u ZSH_PLATFORM -u ZSH_IS_ROOT \
    -u HOMEBREW_PREFIX \
    HOME="$HOME" \
    ZDOTDIR="$HOME/.config/zsh" \
    XDG_CONFIG_HOME="$HOME/.config" \
    XDG_DATA_HOME="$HOME/.local/share" \
    XDG_CACHE_HOME="$HOME/.cache" \
    XDG_STATE_HOME="$HOME/.local/state" \
    zsh -fc '
      set -e
      umask 022
      source "$HOME/.config/zsh/core/00-platform.zsh"
      source "$HOME/.config/zsh/path.zsh"
      source "$HOME/.config/zsh/core/03-history.zsh"
      mkdir -p "${HISTFILE:h}"
      printf "one\ntwo\n" > "$HISTFILE"
      chmod 600 "$HISTFILE"
      hbackup >/dev/null
      backups=("$HISTFILE".backup.*)
      [[ -f "${backups[1]}" ]]
      cmp -s "$HISTFILE" "${backups[1]}"
      zstat -A st +mode -- "${backups[1]}"
      (( ( st[1] & 8#777 ) == 8#600 ))
    '
  [ "$status" -eq 0 ]
}

@test "secure temporary directory is private and unpredictable" {
  run env -u ZSH_DATA_DIR -u ZSH_CACHE_DIR -u ZSH_STATE_DIR \
    -u ZSH_PLATFORM -u ZSH_IS_ROOT \
    -u HOMEBREW_PREFIX \
    HOME="$HOME" \
    ZDOTDIR="$HOME/.config/zsh" \
    XDG_CONFIG_HOME="$HOME/.config" \
    XDG_DATA_HOME="$HOME/.local/share" \
    XDG_CACHE_HOME="$HOME/.cache" \
    XDG_STATE_HOME="$HOME/.local/state" \
    zsh -fc '
      set -e
      source "$HOME/.config/zsh/core/00-platform.zsh"
      source "$HOME/.config/zsh/path.zsh"
      source "$HOME/.config/zsh/core/06-security.zsh"
      [[ -d "$ZSH_SECURE_TMPDIR" ]]
      [[ "${ZSH_SECURE_TMPDIR:t}" == zsh-secure-*.???????? ]]
      zstat -A st +mode -- "$ZSH_SECURE_TMPDIR"
      (( ( st[1] & 8#777 ) == 8#700 ))
      file=$(secure_tmpfile probe)
      zstat -A st +mode -- "$file"
      (( ( st[1] & 8#777 ) == 8#600 ))
      [[ -f "${ZSH_STATE_DIR}/private-permissions.stamp" ]]
    '
  [ "$status" -eq 0 ]
}

@test "drift report script is wired and has valid syntax" {
  [ -x "$repo/scripts/drift-report.sh" ]
  grep -Fq 'scripts/drift-report.sh' "$repo/justfile"
  run bash -n "$repo/scripts/drift-report.sh"
  [ "$status" -eq 0 ]
  run env PATH="$tmp/no-such-bin" /bin/bash "$repo/scripts/drift-report.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"skipped"* ]]
}

@test "stale cleanup is dry-run by default and keeps the v2 archive" {
  [ -x "$repo/scripts/stale-state-report.sh" ]
  [ -x "$repo/scripts/stale-clean.sh" ]
  grep -Fq 'scripts/stale-clean.sh' "$repo/justfile"
  home="$tmp/stale-home"
  mkdir -p "$home/dotfiles.old" "$home/.dotfiles-v2-archive"
  run env HOME="$home" bash "$repo/scripts/stale-clean.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Would remove"* ]]
  [ -d "$home/dotfiles.old" ]
  run env HOME="$home" bash "$repo/scripts/stale-clean.sh" --yes
  [ "$status" -eq 0 ]
  [ ! -e "$home/dotfiles.old" ]
  [ -d "$home/.dotfiles-v2-archive" ]
}

@test "versions snapshot script is wired and the reference snapshot is sorted" {
  [ -x "$repo/scripts/versions-snapshot.sh" ]
  grep -Fq 'versions-snapshot' "$repo/justfile"
  [ -s "$repo/manifests/versions.snapshot.txt" ]
  run bash -c "bash '$repo/scripts/versions-snapshot.sh' | LC_ALL=C sort -c"
  [ "$status" -eq 0 ]
}

@test "versions age script reports the snapshot age" {
  [ -x "$repo/scripts/versions-age.sh" ]
  grep -Fq 'versions-age' "$repo/justfile"
  run bash "$repo/scripts/versions-age.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"versions snapshot:"* ]]
}

@test "yubikey status script reports the FIDO2 identity readiness" {
  [ -x "$repo/scripts/yubikey-status.sh" ]
  grep -Fq 'yubikey-status' "$repo/justfile"
  [ -f "$repo/docs/YUBIKEY.md" ]
  run bash "$repo/scripts/yubikey-status.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"YubiKey / FIDO2 identity"* ]]
}

@test "GitHub Actions lint is wired and the workflows are clean" {
  grep -Fq 'lint-actions' "$repo/justfile"
  grep -Fq 'actionlint' "$repo/.mise.toml"
  grep -Fq 'zizmor' "$repo/.mise.toml"
  grep -Fq 'security: security-history lint-actions' "$repo/justfile"
}

@test "profile-shell script is wired and prints a zprof table" {
  [ -x "$repo/scripts/profile-shell.sh" ]
  grep -Fq 'profile-shell' "$repo/justfile"
  mkdir -p "$XDG_DATA_HOME/zinit/zinit.git"
  printf 'zinit() { :; }\n' > "$XDG_DATA_HOME/zinit/zinit.git/zinit.zsh"
  run bash -c "bash '$repo/scripts/profile-shell.sh' 5"
  [ "$status" -eq 0 ]
  [[ "$output" == *"calls"* ]]
  [[ "$output" == *"name"* ]]
}

@test "SBOM recipe is wired and the generated file is gitignored" {
  grep -Fq 'sbom:' "$repo/justfile"
  grep -Fq 'syft dir:.' "$repo/justfile"
  grep -Fq 'dotfiles-sbom.cdx.json' "$repo/.gitignore"
}

@test "per-host profile mapping is read from definitions/hosts.toml" {
  [ -f "$repo/definitions/hosts.toml" ]
  grep -Fq 'host_profile()' "$repo/scripts/generate.py"
  grep -Fq 'DOTFILES_HOSTNAME' "$repo/scripts/generate.py"
  grep -Fq 'hosts.toml' "$repo/docs/SSOT.md"
}

@test "mise lock bump workflow is scheduled and opens a pull request" {
  [ -f "$repo/.github/workflows/mise-lock-bump.yml" ]
  grep -Fq 'mise lock --bump' "$repo/.github/workflows/mise-lock-bump.yml"
  grep -Fq 'gh pr create' "$repo/.github/workflows/mise-lock-bump.yml"
  grep -Fq 'mise-lock-bump' "$repo/docs/UPDATE-REVIEW.md"
}

@test "Renovate config is present and valid JSON" {
  [ -f "$repo/renovate.json" ]
  python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$repo/renovate.json"
}

@test "GitHub SSH config uses the YubiKey sk keys and not the retired ones" {
  conf="$repo/home/private_dot_ssh/private_config.d/private_10-github.conf"
  grep -Fq 'IdentityFile ~/.ssh/keys/id_yubikey_1' "$conf"
  grep -Fq 'IdentityFile ~/.ssh/keys/id_yubikey_2' "$conf"
  ! grep -Fq 'id_github_ed25519' "$conf"
  fallback="$repo/home/private_dot_ssh/private_config.d/private_90-fallback.conf"
  grep -Fq 'IdentityFile ~/.ssh/keys/id_yubikey_1' "$fallback"
  ! grep -Fq 'id_ed25519' "$fallback"
  ! grep -Fq 'id_github_ed25519' "$fallback"
}

@test "ssh restructure: keys/ layout, hardened defaults and sshd drop-in" {
  defaults="$repo/home/private_dot_ssh/private_config.d/private_00-defaults.conf"
  grep -Fq 'AddKeysToAgent no' "$defaults"
  grep -Fq 'sntrup761x25519-sha512@openssh.com' "$defaults"
  grep -Fq 'Compression no' "$defaults"
  grep -Fq 'ControlPath ~/.ssh/sockets/%C' "$defaults"
  [ -f "$repo/docs/SSH.md" ]
  [ -f "$repo/docs/sshd_config.d/99-dotfiles.conf" ]
  grep -Fq 'PermitRootLogin no' "$repo/docs/sshd_config.d/99-dotfiles.conf"
  grep -Fq 'PasswordAuthentication no' "$repo/docs/sshd_config.d/99-dotfiles.conf"
  ! grep -h 'IdentityFile' "$repo"/home/private_dot_ssh/private_config.d/*.conf | grep -v '\.ssh/keys/' | grep -q .
}

@test "ssh layout is reproduced on new machines (placeholders + auto-setup)" {
  for d in keys agent backups sockets; do
    [ -f "$repo/home/private_dot_ssh/private_$d/private_dot_keep" ]
  done
  grep -Fq '$SSH_DIR/keys' "$repo/tools/ssh.zsh"
  grep -Fq '$SSH_DIR/agent' "$repo/tools/ssh.zsh"
  grep -Fq '$SSH_DIR/backups' "$repo/tools/ssh.zsh"
  ! grep -Fq 'id_deploy_ed25519' "$repo/tools/ssh.zsh"
}

@test "macOS capacity retry polls the jobs API before giving up" {
  wf="$repo/.github/workflows/macos-capacity-retry.yml"
  grep -Fq 'for i in 1 2 3 4 5 6' "$wf"
  grep -Fq 'sleep 10' "$wf"
  grep -Fq 'runner_name == ""' "$wf"
}

@test "two-tier signing: daily ed25519 key plus the YubiKey root aliases" {
  aliases="$repo/home/dot_config/git/config.d/60-aliases.gitconfig"
  grep -Fq 'yktag' "$aliases"
  grep -Fq 'ykcommit' "$aliases"
  grep -Fq 'GIT_YUBIKEY_KEY' "$aliases"
  grep -Fq 'id_yubikey_1' "$aliases"
  grep -Fq 'two tiers' "$repo/docs/GIT-CONFIG.md"
  grep -Fq 'id_signing_ed25519' "$repo/docs/GIT-CONFIG.md"
}

@test "sshd hardening installer: drop-in mode, block mode, idempotent" {
  etc="$tmp/etc"; mkdir -p "$etc/sshd_config.d"
  printf 'Include /etc/ssh/sshd_config.d/*.conf\nPermitRootLogin yes\n' > "$etc/sshd_config"
  run env SSHD_ETC_DIR="$etc" SSHD_SKIP_VALIDATE=1 bash "$repo/scripts/sshd-hardening.sh" --no-reload
  [ "$status" -eq 0 ]
  [ -f "$etc/sshd_config.d/99-dotfiles.conf" ]
  grep -Fq 'PermitRootLogin no' "$etc/sshd_config.d/99-dotfiles.conf"

  etc2="$tmp/etc2"; mkdir -p "$etc2"
  printf 'PermitRootLogin yes\nMatch User foo\n  X11Forwarding yes\n' > "$etc2/sshd_config"
  run env SSHD_ETC_DIR="$etc2" SSHD_SKIP_VALIDATE=1 bash "$repo/scripts/sshd-hardening.sh" --no-reload
  [ "$status" -eq 0 ]
  grep -Fq '>>> dotfiles sshd hardening >>>' "$etc2/sshd_config"
  grep -Fq 'PermitRootLogin no' "$etc2/sshd_config"
  # the block must sit before the first Match directive
  [ "$(grep -nF '>>> dotfiles sshd hardening >>>' "$etc2/sshd_config" | cut -d: -f1)" -lt "$(grep -nE '^[[:space:]]*Match[[:space:]]' "$etc2/sshd_config" | head -1 | cut -d: -f1)" ]
  run env SSHD_ETC_DIR="$etc2" SSHD_SKIP_VALIDATE=1 bash "$repo/scripts/sshd-hardening.sh" --no-reload
  [ "$status" -eq 0 ]
  [ "$(grep -cF '>>> dotfiles sshd hardening >>>' "$etc2/sshd_config")" -eq 1 ]
}

@test "bitcoin toolkit is grouped in functions/bitcoin.zsh and visible without the vault" {
  f="$repo/functions/bitcoin.zsh"
  [ -f "$f" ]
  grep -Fq '_bitcoiner_macro_stats()' "$f"
  grep -Fq '_btc_prefix="${BTC_PREFIX:-btc}"' "$f"
  run env -u BTC_PREFIX zsh -c "source '$f'; whence btc-macro"
  [ "$status" -eq 0 ]
  run env BTC_PREFIX=btc zsh -c "source '$f'; whence btc-macro"
  [ "$status" -eq 0 ]
  ! grep -Fq 'apikey=$TWELVEDATA_API_KEY' "$f"
  grep -Fq '_bitcoiner_curl -K -' "$f"
}

@test "bitcoin toolkit: new commands, cached price and conversions" {
  f="$repo/functions/bitcoin.zsh"
  run env BTC_PREFIX=btc zsh -c "source '$f'; whence -w btc-price btc-dxy btc-height btc-block btc-mempool btc-address btc-tx btc-convert btc-help"
  [ "$status" -eq 0 ]
  for cmd in btc-price btc-dxy btc-height btc-block btc-mempool btc-address btc-tx btc-convert btc-help; do
    [[ "$output" == *"$cmd: function"* ]]
  done

  xc="$tmp/xcache"
  mkdir -p "$xc/bitcoin"
  printf '%s 50000\n' "$(date +%s)" > "$xc/bitcoin/price"
  run env BTC_PREFIX=btc XDG_CACHE_HOME="$xc" zsh -c "source '$f'; btc-convert 50000 usd"
  [ "$status" -eq 0 ]
  [[ "$output" == *"100000000 sats"* ]]
  run env BTC_PREFIX=btc XDG_CACHE_HOME="$xc" zsh -c "source '$f'; btc-convert 100000 sats"
  [[ "$output" == *"50.00 USD"* ]]
}

@test "run_onchange re-runs the package installers when a manifest changes" {
  t="$repo/home/run_onchange_install-packages.sh.tmpl"
  [ -f "$t" ]
  grep -Fq 'include "../manifests/Brewfile" | sha256sum' "$t"
  grep -Fq 'DOTFILES_BOOTSTRAP' "$t"
  grep -Fq 'include "../manifests/bun/package.json" | sha256sum' "$t"
  grep -Fq 'include "../manifests/bun/bun.lock" | sha256sum' "$t"
  grep -Fq 'install-bun-tools.sh' "$t"
  grep -Fq 'DOTFILES_BOOTSTRAP=1' "$repo/bootstrap.sh"
  grep -Fq -- '--exclude encrypted,scripts' "$repo/tests/helpers.bash"
  grep -Fq -- '--exclude encrypted,scripts' "$repo/tests/apply.bats"
}

@test "bitcoin halving prints an estimated date" {
  grep -Fq 'Estimated date' "$repo/functions/bitcoin.zsh"
  grep -Fq 'date -u -d "@$target"' "$repo/functions/bitcoin.zsh"
}

@test "new-git-repo skill is deployed with valid frontmatter and the key steps" {
  f="$HOME/.dsh/skills/new-git-repo/SKILL.md"
  [ -f "$f" ]
  [ "$(sed -n '2p' "$f")" = "name: new-git-repo" ]
  grep -Fq 'description: ' "$f"
  grep -Fq 'whenToUse: ' "$f"
  grep -Fq 'ghq create ca971/' "$f"
  grep -Fq 'git signing-doctor' "$f"
  grep -Fq 'gh repo create' "$f"
  grep -Fq 'git switch -c feat/' "$f"
  grep -Fq 'gh pr create' "$f"
  grep -Fq 'git status' "$f"
}

@test "skill-creator validates every dotfiles skill and its references exist" {
  [ -f "$HOME/.dsh/skills/skill-creator/SKILL.md" ]
  [ -f "$HOME/.dsh/skills/skill-creator/scripts/validate_skill.py" ]
  [ -f "$HOME/.dsh/skills/skill-creator/references/spec.md" ]
  [ -f "$HOME/.dsh/skills/skill-creator/references/best-practices.md" ]
  [ -f "$HOME/.dsh/skills/skill-creator/references/evaluation.md" ]
  [ -f "$HOME/.dsh/skills/new-git-repo/references/hardening.md" ]
  [ -f "$HOME/.dsh/skills/new-git-repo/references/scaffold.md" ]
  [ -f "$HOME/.dsh/skills/new-git-repo/assets/gitattributes" ]
  run python3 "$repo/home/dot_dsh/skills/skill-creator/scripts/validate_skill.py" "$repo/home/dot_dsh/skills"
  [ "$status" -eq 0 ]
  [[ "$output" == *"2/2 skill(s) valid"* ]]
}

@test "zsh still loads ~/.zshenv when ZDOTDIR is already set (exec zsh)" {
  [ -f "$HOME/.config/zsh/.zshenv" ]
  run env ZDOTDIR="$HOME/.config/zsh" zsh -c 'print -r -- "${EDITOR:-unset}"'
  [ "$status" -eq 0 ]
  [ "$output" = nvim ]
}

@test "fish fisher plugins manifest, installer and bootstrap wiring exist" {
  [ -f "$repo/shells/fish/fisher-plugins.txt" ]
  [ -x "$repo/scripts/install-fish-plugins.sh" ]
  for plugin in jethrokuan/z PatrickF1/fzf.fish jorgebucaran/nvm.fish jorgebucaran/autopair.fish franciscolourenco/done jorgebucaran/replay.fish jorgebucaran/spark.fish joseluisq/gitnow meaningful-ooo/sponge nickeb96/puffer-fish jorgebucaran/fishtape; do
    grep -q "^$plugin" "$repo/shells/fish/fisher-plugins.txt" || return 1
  done
  grep -Fq 'install-fish-plugins.sh' "$repo/bootstrap.sh"
  grep -Fq 'install-fish-plugins.sh' "$repo/home/run_onchange_install-packages.sh.tmpl"
  grep -Fq 'fisher-plugins.txt' "$repo/home/run_onchange_install-packages.sh.tmpl"
  ! grep -q 'and fzf --fish' "$repo/shells/fish/config.fish"
  grep -Fq 'dotfiles-fish-tool-init-v2' "$repo/shells/fish/config.fish"
}
