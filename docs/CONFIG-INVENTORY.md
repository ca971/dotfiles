<!--
@file        docs/CONFIG-INVENTORY.md
@description Inventory of personal configuration that is not yet managed by
              the v3 dotfiles.
@author      ca971
@license     MIT
@since       2026-12-18
@see         README.md
-->

# Unmanaged personal configuration inventory

> **Update 2026-12-20 — this page is a historical snapshot (2026-12-18).**
> A later pass added the 10 public CLI configs (`bat`, `bottom`, `btop`,
> `cmux`, `fd`, `gh` config, `gh-dash`, `k9s`, `ripgrep`, `thefuck`), the four
> `~/.ssh/local.d` fragments, the managed `chezmoi.toml` and two
> age-encrypted sources (`git/local.gitconfig`, `secrets/ai-keys.sh`).
> The current boundary and recovery plan are in [SECRETS.md](SECRETS.md); use
> `chezmoi --source . managed` and `git log` for the live answer. Rows below
> that disagree are from the earlier snapshot.

Date: 2026-12-18
Repository: `ca971/dotfiles` at commit `2e89974`
Scope: personal configuration that exists on this workstation or in the v2
archive but is not managed by the v3 chezmoi source.

This inventory intentionally lists file and directory names only. It does not
copy secret values. Use it as a migration checklist, not as a backup.

## Summary

- v3 currently manages **167 target files**; its managed `.config` roots are:
  `atuin`, `colima`, `fish`, `git`, `mise`, `nix`, `nushell`, `tmux`,
  `topgrade.toml`, `tpm`, `uv`, `yt-dlp`, `zsh`.
- v3 also manages `.bash_profile`, `.bashrc`, `.bundle`, `.default-gems`,
  `.gemrc`, `.gitconfig`, `.hushlogin`, `.local/bin/git-cheatsheet`,
  `.local/share/gnupg` files, `.ssh` configuration and public allowed signers,
  `.zshenv`, and the `themes/` helpers.
- The v2 archive has **29 configuration modules**: 7 have the same root in v3,
  5 are managed elsewhere in v3, 15 are still absent, 1 is replaced by the
  themes directory (starship), and 1 is deliberately deferred (AI).
- `~/.config` has **54 unmanaged roots**: 38 non-backup entries and 16
  backup/stale entries. 136 app-support directories exist under
  `~/Library/Application Support`; most are state, caches, or app databases.

Status key: **M** = migrate a portable config; **S** = secret/credential, back
up outside Git; **X** = state/cache/generated, exclude; **R** = review and clean
up; **G** = Git repository or special handling needed.

## 1. v2 modules already handled elsewhere

| v2 module | v3 target | Note |
| --- | --- | --- |
| `gpg` | `~/.local/share/gnupg/{gpg.conf,gpg-agent.conf,dirmngr.conf}` | Managed; keyrings are local data (currently public only) |
| `ruby` | `~/.gemrc`, `~/.default-gems`, `~/.bundle/config` | Managed at home level |
| `ssh` | `~/.ssh/{config,config.d,allowed_signers}` | Managed; keys and local includes are private |
| `system` | `~/.hushlogin` | Managed |
| `topgrade` | `~/.config/topgrade.toml` | Managed; old `topgrade.d` was empty |
| `starship` | `themes/starship-*.toml` + `themes/starship-selector.sh` | Replaced by the shared v3 theme resolver; `STARSHIP_CONFIG` is derived |
| `ai` | v2 archive, symlinked from `~/.codex`, `~/.hermes`, `~/.claude.old` | Deliberately deferred; personal memory and 20 MB skills |

## 2. v2 modules still missing from v3

These 15 have no equivalent v3 config root. Ten no longer exist in the live
home; five still exist on disk and are ready for a migration decision.

| v2 module | Present now? | Action | Security / notes |
| --- | --- | --- | --- |
| `bat` | Yes, `~/.config/bat` | **M** | Small config + themes |
| `broot` | No | Decide / retire | No current config |
| `btop` | Yes, `~/.config/btop` | **M** | Small config + themes |
| `delta` | No | Decide / retire | Some settings already inline in `.gitconfig` |
| `direnv` | No | Decide / retire | `tools/direnv.zsh` exists, but no personal direnv config |
| `fastfetch` | No | Decide / retire | No current config |
| `gh` | Yes, `~/.config/gh` | **M** config only | `hosts.yml` contains auth; keep it out of Git |
| `glow` | No | Decide / retire | No current config |
| `htop` | No | Decide / retire | No current config |
| `lazygit` | Yes, `~/.config/lazygit` | **M** | No known secret |
| `lftp` | No | Decide / retire | No current config |
| `mutt` | No | Decide / retire | Mail accounts/credentials are secrets |
| `presenterm` | No | Decide / retire | No current config |
| `yazi` | Yes, `~/.config/yazi` | **M** | No known secret |
| `zellij` | No | Decide / retire | No current config |

## 3. Current unmanaged `~/.config` roots

### Non-backup entries

| Entry | Status | Notes |
| --- | --- | --- |
| `.DS_Store` | **D** | Finder metadata; remove/ignore |
| `age` | **S** | `keys.txt` is an age private key |
| `bat` | **M** | v2 module still present |
| `bottom` | **M** | No current v3 equivalent |
| `btop` | **M** | v2 module still present |
| `carapace` | **X** | Generated overlays/bridge; regenerate |
| `chezmoi` | **X** | `chezmoi.toml` plus state database; machine-specific |
| `cmux` | **M** | `cmux.json` config |
| `configstore` | **X** | npm update state |
| `devbox` | **X** | Devbox project/state data |
| `docker` | **S** | `config.json` / contexts may contain credentials |
| `fd` | **M** | CLI config |
| `gcloud` | **S** | Credentials, configs, logs (~82 MB); private backup |
| `gh` | **M/S** | `config.yml` can migrate; `hosts.yml` is a secret |
| `gh-dash` | **M** | Personal dashboard config |
| `ghostty` | **M** | Migrated to `home/dot_config/ghostty/`; runtime modules, theme engine and tracked local override |
| `ghostty.dev` | **R** | Development copy; review/clean up |
| `github-copilot` | **X** | Version state |
| `gitui` | **X** | Empty/state directory |
| `gtk-3.0` | **M/X** | Linux GTK settings; manage only if used cross-platform |
| `homebrew` | **S/R** | `trust.json` is security-sensitive tap trust state |
| `iterm2` | **M/S** | AppSupport/socket dir; prefer exported iTerm plist plus custom scripts |
| `k9s` | **M** | Cluster UI config |
| `kitty` | **G/M** | Large tree with docs/installer; migrate only `kitty.conf`/`conf.d` |
| `kube` | **S** | Empty `.config/kube`; real kubeconfig is `~/.kube/config` |
| `lazydocker` | **M** | Docker UI config |
| `lazygit` | **M** | v2 module still present |
| `npm` | **S** | `npmrc` may contain registry/token; never commit tokens |
| `nvim` | **M** | Migrated to `home/dot_config/nvim/`; tests and host profile included; `.env` excluded, MCP servers templated |
| `opencode` | **S/M** | `service.json` is AI/service state; review as private |
| `qBittorrent` | **M/S** | `qBittorrent.ini` may contain paths/session data |
| `ranger` | **M/X** | Empty/state directory |
| `raycast` | **X/M** | 42 MB of AI/extension/cache data; export scripts/settings separately |
| `ripgrep` | **M** | CLI config |
| `secrets` | **S** | `ai-keys.sh`; private backup only |
| `thefuck` | **M** | `settings.py` and custom rules |
| `wezterm` | **M** | Migrated to `home/dot_config/wezterm/`; active non-secret local overrides tracked, secrets local |
| `yazi` | **M** | v2 module still present |

### Backup / stale entries

`~/.config` also contains the following out-of-band copies. They are not part
of v3 and should be reviewed, then deleted or moved to an encrypted archive:

- `MBP` (90 MB), `dev` (empty), `dev-nvim` (47 MB), `dev-wezterm` (1.1 MB)
- `atuin.bak.1776516136`, `atuin.bak.1776535944`,
  `atuin.bak.1776536222`, `atuin.bak.1776541666`
- `ghostty.bak.1773785939`, `kitty.old`, `mise.bak.1777974806`,
  `nix.old`, `nvim.bak20261703`, `starship.old`,
  `topgrade.d.bak.1773789833`, `wezterm.bak20261703`

## 4. Home-level configuration and data

### Legacy shell files

The following are in `$HOME`, not v3:

| Path | Finding |
| --- | --- |
| `~/.zshrc` | Legacy, unread when `ZDOTDIR` is set. Its `BUN_INSTALL`/Bun PATH is now covered by the generated v3 environment and PATH candidates. |
| `~/.profile` | Legacy login profile with LM Studio/Hermes/Cargo paths; inspect before removing. |
| `~/.zsh_history` | Old history (0600); v3 history now lives under XDG state. |
| `~/.bash_history` | Old history (0600). |
| `~/.allowed_signers` | Duplicate of managed `~/.ssh/allowed_signers`; stale. |
| `~/.ssh.old` | Removed on 2026-12-18 after the user confirmed it was an obsolete backup. |

### AI / agent tools

These are personal and/or large; do not blindly version them:

| Paths | Size / status | Recommendation |
| --- | --- | --- |
| `~/.codex` | 522 MB | Shared config links to v2 archive; state/auth large; private backup |
| `~/.hermes` | 11 GB | Shared config links to v2 archive; runtime data; private backup |
| `~/.claude`, `~/.claude.json` | 6.2 MB, 28 KB | Active personal config/state; not managed; private backup |
| `~/.claude.old` | Symlinks to v2 archive | Legacy AI links |
| `~/.gemini`, `~/.cursor`, `~/.qwen`, `~/.zcode`, `~/.antigravity`, `~/.deepseek`, `~/.deepseekgui` | 0–1.1 GB each | Personal AI state/config; private, not Git |
| `~/.config/opencode`, `~/.config/github-copilot`, `~/.agents`, `~/.common-agent` | Small to medium | Review for portable config vs auth/state |
| `~/.dsh`, `~/.dsh-tui` | 1.9 GB, 44 MB | Harness/app runtime; private app data |
| `~/.lmstudio`, `~/.ollama` | 4 GB, 64 GB | Model/runtime data; exclude from dotfiles |
| v2 `config/ai` + `skills/generated` | 36 KB + 20 MB | Personal memory/skills; keep out of public Git until private strategy exists |

### Cloud, infrastructure, and credentials

| Path | Classification |
| --- | --- |
| `~/.ssh`, `~/.local/share/gnupg` (`~/.gnupg` is a symlink) | Private keys/keyrings; back up encrypted; not Git |
| `~/.config/secrets`, `~/.config/age`, `~/.config/npm`, `~/.config/gh/hosts.yml`, `~/.config/docker/config.json`, `~/.config/gcloud` | Secrets/credentials; encrypted backup and rotation |
| `~/.aws`, `~/.kube`, `~/.docker`, `~/.terraform.d`, `~/.ansible`, `~/.orbstack`, `~/.lima` | Cloud/infrastructure config and state; split non-secret config from credentials |
| `/etc` and macOS Keychain | Follow the platform backup/export workflow; not dotfiles |

### Other home-level tools

- Editors: `~/.vim`, `~/.vscode`, `~/.vscode-shared`, `~/.wakatime.cfg`;
  VS Code/Cursor user settings are under `~/Library/Application Support`.
- Runtime state/config: `~/.bun`, `~/.cargo`, `~/.rustup`, `~/.npm`,
  `~/.nix-profile`, `~/.go`, `~/.ruby-lsp`; config files inside these need a
  per-file decision, not whole-tree copying.
- Wallets: `~/.electrum`, `~/.walletwasabi`; seed/wallet data requires an
  encrypted, offline-aware backup, never dotfiles.

### Legacy backups

- `~/.dotfiles.bak` (44 MB), `~/.dotfiles.old` (4 KB)
- `~/dotfiles.bak` (29 MB), `~/dotfiles.dev` (1.1 MB), `~/dotfiles.old` (16 MB)
- `~/.claude.bak` (3.3 MB)

`~/.ssh.old` (six old private keys, agent sockets, and config fragments) was
removed on 2026-12-18.

Treat these as unencrypted copies of old state. Review, then quarantine or
delete. Do not add them to v3.

## 5. Application configuration

High-value app preferences are mostly outside `~/.config`. The portable part
is usually a text file; the rest is binary app state.

| App | Portable / relevant location | Recommendation |
| --- | --- | --- |
| Visual Studio Code | `~/Library/Application Support/Code/User/settings.json`, `chatLanguageModels.json` | Migrate settings/snippets/keybindings; exclude caches/extensions |
| Cursor | `~/Library/Application Support/Cursor/User/{settings,keybindings}.json` | Migrate user settings; exclude state |
| Neovim | `~/.config/nvim` (Git repo) | Migrate config files; exclude `.env`, `mcpservers.json`, plugin/runtime data |
| Ghostty | `~/.config/ghostty` | Managed from `home/dot_config/ghostty/`; app preferences remain local |
| Kitty | `~/.config/kitty`, `~/Library/Preferences` | Migrate `kitty.conf`/`conf.d`; not the whole tree |
| WezTerm | `~/.config/wezterm` | Managed from `home/dot_config/wezterm/`; app preferences remain local |
| iTerm2 | `~/Library/Preferences/com.googlecode.iterm2.plist`, `~/.config/iterm2` | Export prefs and custom scripts |
| cmux | `~/.config/cmux/cmux.json` | Migrate |
| Raycast | `~/.config/raycast` (AI/extensions), `~/Library/Application Support/com.raycast.macos` | Export scripts/settings; exclude databases/extensions |
| Codex/Claude desktop/AI apps | `~/Library/Application Support/{Codex,Claude,OpenAI,...}` | Private encrypted backup; not v3 |
| Rectangle, AltTab, Ice, CleanShot, Handy | `~/Library/Preferences/*.plist` | Export with `defaults export` or document manually |
| Obsidian | Vault + app settings | Vaults belong in their own backup/sync, not this repo |
| Notion, browsers, Telegram, Signal, Mail | `~/Library/Application Support`, browser profiles, Keychain | Use app sync/export; exclude from dotfiles |

The 136 app-support directories range from a few KB to multiple GB. Do not add
the whole tree to chezmoi.

## 6. Recommended migration order

1. **Immediate fixes (not dotfile migrations):** review/rotate the active RSA
   key; tighten `local/` and `.config/git/local.gitconfig` permissions; decide how to
   restore Bun PATH support in zsh; remove stale top-level shell files only
   after migrating those lines.
2. **Portable CLI configs:** `bat`, `btop`, `lazygit`, `yazi`, `bottom`, `fd`,
   `ripgrep`, `thefuck`, `cmux`, `gh` non-secret config, `k9s`, `lazydocker`,
   `gh-dash`, `ranger`.
3. **Terminal and editor configs:** Ghostty, Kitty, WezTerm, iTerm2, Neovim,
   VS Code, Cursor. For nested Git repos, choose one owner (v3 or external
   repo), not two.
4. **Cloud/DevOps tooling:** migrate only non-secret configuration; keep
   kubeconfigs, cloud credentials, Docker credentials, and tokens in the
   password manager/encrypted backup.
5. **AI configuration:** create a private/encrypted strategy for memory,
   shared prompts, auth files, and generated skills; exclude model/runtime
   data.
6. **App preferences:** use `defaults export` or app sync where available; do
   not version binary app state.

## 7. Secrets to back up outside Git

At minimum:

- SSH private keys in `~/.ssh`
- GPG keyring in `~/.local/share/gnupg` (`~/.gnupg` is a symlink)
- `~/.config/age/keys.txt`
- `~/.config/secrets/ai-keys.sh`
- `~/.config/gh/hosts.yml`
- `~/.config/docker/config.json` and Docker contexts
- `~/.config/gcloud` credentials
- `~/.aws` credentials
- `~/.kube/config` and other kubeconfigs
- `~/.config/npm/npmrc`, `.config/opencode/service.json`
- AI auth/state files in `~/.claude.json`, `~/.codex`, `~/.hermes`, etc.
- `local/local.env`, `local/secrets.zsh`, `local/ssh_config_*.conf`
- `~/.config/git/local.gitconfig` and any work identity file

Store the backup encrypted and offline (or in a password-manager protected
archive) with a documented recovery test. Do not place these files in Git.
