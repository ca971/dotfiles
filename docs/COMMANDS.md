<!--
@file        docs/COMMANDS.md
@description Inventory and completion audit of every dotfiles command.
@author      ca971
@license     MIT
@since       2026-12-26
@see         docs/CHEATSHEET.md, docs/DOT.md, docs/GIT-HOOKS.md
-->

# Dotfiles commands — inventory and completion audit

Two command families: the **CLI binaries** in `home/dot_local/bin/`
(deployed to `~/.local/bin`) and the **zsh functions** in `functions/*.zsh`
(sourced interactively by `dot_zshrc`, after the env vault).

## CLI binaries

| Command | Arguments / options | Completion |
|---|---|---|
| `dot` | help, version, status, doctor, check, plan, apply, generate, update, theme, edit, path, cheatsheet, cd | `_dot` |
| `dot-secrets` | unlock `--ttl` `--export` `--shell`, lock, status, export `--shell`, run, get, list, edit, check | `_dot-secrets` |
| `dotfiles-cheatsheet` | `--dot` `--plain` `-h` `--help` [pattern] | `_dotfiles-cheatsheet` |
| `dotfiles-aliases` | `--aliases` `--functions` `--shell zsh\|fish` `--json` `-h` `--help` [pattern] | `_dotfiles-aliases` |
| `git-cheatsheet` | `-s` `-f` `-h` `--help` [query] | `_git-cheatsheet` |
| `git-confirm` | `<git-command> [args...]` (completes git subcommands) | `_git-confirm` |
| `git-hooks` | `--check` `--all` `--formatters` `-h` `--help` | `_git-hooks` |
| `git-signing-doctor` | `--github` `--agent` `--if-configured` `-h` `--help` | `_git-signing-doctor` |
| `git-signing-load` | `--ttl <duration>` `--reload` `-h` `--help` | `_git-signing-load` |
| `herdr-move-workspace` | `up` \| `down` | `_herdr-move-workspace` |
| `pathshow` | `--check` `--raw` `-h` `--help` | `_pathshow` |

Every command has a zsh completion file
`home/dot_config/zsh/completions/_<command>`; `#compdef <command>` is on the
first line and the file name matches the command.

`dotfiles-aliases` lists the aliases from `definitions/aliases.toml` (name,
command and description, grouped by TOML group) plus the documented zsh
functions and fish functions with their descriptions. A case-insensitive
pattern filters names and descriptions; `--aliases`, `--functions`,
`--shell zsh|fish` and `--json` narrow or reformat the output.

### Completion registration

`home/dot_config/zsh/core/04-completion.zsh` autoloads and binds **every**
`~/.config/zsh/completions/_<command>` file to `<command>` (a `compdef` loop).
Adding a file is enough: there is no per-command registration list to edit.
`_dot` used to be the only hard-coded entry; the loop replaces that.

### `git <subcommand>` completion

zsh's `_git` dispatches `git hooks ...` to a function named `_git_hooks`
(underscores). The autoloadable `_git_*` files in `completions/` wrap the
`_git-*` body (also used for the direct `git-hooks` command); the compdef loop
skips them. This covers `git hooks`, `git cheatsheet`, `git confirm`,
`git signing-doctor` and `git signing-load`.

### Git hooks and formatters

`git hooks --formatters` lists the formatter commands and lint-only extensions
used by the pre-commit hook (shellcheck, shfmt, fish_indent, ruff, prettier,
tombi, gitleaks, markdownlint…). The `--formatters` flag is part of the
`_git-hooks` completion, as are `--check` and `--all`.
`git hooks` is a git subcommand (`git-hooks` binary): both `git-hooks --…`
and `git hooks --…` work.

## zsh functions (`functions/*.zsh`)

Loaded from `functions/*.zsh` by `dot_zshrc`. They use zsh's default file
completion; only functions that parse options have a dedicated completion.

| File | Functions | Completion |
|---|---|---|
| `_helpers.zsh` | confirm choose lowercase uppercase trim repeat_str separator strlen clip paste_clip cpwd cpfile realpath_safe is_git_repo git_root now_iso now_unix from_unix time_ago urlencode urldecode b64encode b64decode genpass genuuid jsonpp serve countdown clip-secure | default file completion |
| `archive.zsh` | extract compress archive_list archive_info | default file completion |
| `bitcoin.zsh` | vault-gated `$BTC_PREFIX-*`: macro, price, dxy, fees, halving, diff, height, block, mempool, address, tx, calc, convert, vault, node-fees, node-status, node-mempool, help | vault-gated (see below) |
| `docker-helpers.zsh` | docker-inspect docker-env docker-ip docker-ports docker-layers docker-rmi-dangling docker-disk docker-orphan-volumes docker-clean-volumes dkprune dc-deps dc-run dc-log | `dkprune --volumes` via `_dkprune` |
| `dot-wrapper.zsh` | dot | `_dot` |
| `file-ops.zsh` | backup swap secure_delete bulk_rename change_ext fileinfo compare mkfile tmpfile | default file completion |
| `git-helpers.zsh` | git-stage grhh git-wt-add git-wt-remove git-fixup git-recent git-changelog git-largest-files git-frequency | default |
| `kubernetes-helpers.zsh` | k-events k-debug k-resources k-secret-decode k-secret-create k-failing k-restart k-scale k-health | default |
| `navigation.zsh` | proj mkproj tmuxp-init tmuxp-save tmuxp-edit upfind cdroot back dstack fcd recent | default |
| `network.zsh` | myip port_check net_check dns http_headers http_time whois_port listening net_connections | default |
| `remote.zsh` | tssh mssh | default (host names) |
| `system.zsh` | psfind pskill procs overview path_audit path_dupes cache_clean env_summary | default |
| `tmux.zsh` | tks | default |
| `update.zsh` | zsh-update zsh-update-config zsh-update-ssot zsh-update-plugins zsh-update-system zsh-update-check | default |

## BTC toolkit — protected

The whole Bitcoiner toolkit now lives in `functions/bitcoin.zsh` (it used to
sit in the gitignored `local/local.env`). It is **guarded**:

- the prefix comes from the vault (`BTC_PREFIX`); when the vault is locked the
  toolkit is still defined with the default `btc` prefix so the commands stay
  visible (vault-only ones print a clear message when called);
- the prefix is validated (`^[a-z][a-z0-9_-]*$`) before being interpolated
  into function names (no eval injection);
- the TwelveData API key is passed to curl on stdin (`curl -K -`), never in
  `argv` (not visible via `ps`);
- the values (`BTC_*`, `GLOBAL_M2_SUPPLY`, `TWELVEDATA_API_KEY`) stay in the
  age-encrypted env vault, never in the repository.

`docs/SECRETS.md` documents the vault; `dot-secrets edit` adds or changes a
value.

### Commands (dynamic, `$BTC_PREFIX` = `btc`)

| Command | What it does |
|---|---|
| `btc-macro` | Fiat devaluation radar: US M2 (FRED), BTC/USD, DXY |
| `btc-price` | Spot BTC/USD (60 s cache, CoinGecko → mempool fallback) |
| `btc-dxy` | US Dollar Index computed from the six ICE pairs (TwelveData) |
| `btc-fees` | Recommended fee rates (sat/vB) |
| `btc-halving` | Next halving: block, blocks to go, ETA |
| `btc-diff` | Difficulty epoch: progress, estimated change, time/blocks left, retarget date |
| `btc-height` | Current block height |
| `btc-block` | Latest block summary |
| `btc-mempool` | Mempool size and fees |
| `btc-address <addr>` | Address balance (mempool.space) |
| `btc-tx <txid>` | Transaction status |
| `btc-calc [usd]` | Fiat → sats |
| `btc-convert <n> [usd\|sats\|btc]` | Unit conversion |
| `btc-vault` | Sovereign vault audit (BBD LTV thresholds) |
| `btc-node-fees` / `btc-node-status` / `btc-node-mempool` | Local Bitcoin Core node (bitcoin-cli) |
| `btc-help` | List the commands |

Implementation notes: `command curl` bypasses the interactive `curl`→`curlie`
alias; JSON responses are validated before `jq`; the price and DXY answers are
cached 60 s in `${XDG_CACHE_HOME:-~/.cache}/bitcoin/`; `remainingTime` from the
difficulty API is milliseconds (converted to hours); the node commands report a
missing `bitcoin-cli` instead of failing silently.
