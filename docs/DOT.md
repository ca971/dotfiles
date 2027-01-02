<!--
@file        docs/DOT.md
@description Current v3 dot CLI reference and legacy CLI audit.
@author      ca971
@license     MIT
@since       2026-12-21
@see         docs/CHEATSHEET.md, docs/STARSHIP.md, docs/AUDIT.md
-->

# dot CLI — audit and cheat sheet

## Current v3 CLI

[`home/dot_local/bin/executable_dot`](../home/dot_local/bin/executable_dot) is
deployed as `~/.local/bin/dot` and is the supported entry point (version
3.2.0). It is a small Bash command: read-only views stay local, mutations
delegate to `just`:

| Command | What it does |
| --- | --- |
| `dot status` (`st`, `info`, `i`) | Show the repository, branch, changes, upstream and current theme. |
| `dot doctor` (`doc`, `dr`) | Run `just doctor`. |
| `dot check`, `dot plan`, `dot apply`, `dot generate` | Run the matching `just` recipe from the repository root. |
| `dot update` (`up`) [`--dry-run`\|`--rollback`] | Require a clean tree, fetch, fast-forward only, `just generate` when definitions changed, then `apply` and `doctor`; auto-rolls back to the previous commit/configuration if generate/apply/doctor fails. `--rollback` restores the last successful update target manually. |
| `dot theme list`, `dot theme preview` | List or preview the three Starship themes. |
| `dot theme <name>`, `dot cd` | Handled by the shell wrappers so the current shell changes. |
| `dot local status|list|path|init|validate|edit|backup|restore` | Manage the machine-local override SSOT in `~/dev/src/github.com/ca971/dotfiles/local` (see `docs/LOCAL-OVERRIDES.md`). |
| `dot edit [path]` | Open a repository path with `$EDITOR` (default `nvim`). |
| `dot path [options]`, `dot cheatsheet [pattern]` | Delegate to `pathshow` / `dotfiles-cheatsheet`. |
| `dot help`, `dot version` | Print help or the CLI version. |

`dot update` records the previous commit in
`~/.local/state/dotfiles/update-rollback` after a successful update. If any
post-merge step fails it resets to that commit, re-applies the previous
configuration, sends a backup alert and exits non-zero. `dot update --rollback`
does the same on demand (with `doctor` verification) and clears the rollback
state.

The old 32-command snapshot remains in `~/bin` but is shadowed by the new
`~/.local/bin/dot` on the ordered PATH. The audit below is kept as the record
that led to the replacement.

## Legacy audit (2026-12-21)

Audited on 2026-12-21. The implementation was the untracked local snapshot in
`~/bin/dot` and `~/bin/dot.d/*.sh`: 32 top-level dispatcher branches, 18
module files and 1,098 lines. It is not in the v3 Git history, not deployed
by chezmoi and not covered by the Bats suite except for the shell function
name check. This page documents the legacy interface; it is not a promise of
v3 support.

## Verdict: 3/10 — retire it and replace it with a small v3 interface

The idea is sound: one memorable entry point for common dotfiles operations.
The implementation is not at the level of the rest of v3. Its entry point is
not executable, its module directory points at `$DOTFILES_DIR/bin/dot.d`
(absent in v3), and many commands target the removed v1/v2 layout. It also
duplicates `just`, chezmoi and the shell functions while bypassing their
checks.

| Axis | Score | Evidence |
| --- | --- | --- |
| Functional integrity | 1/10 | `dot help` and `dot info` return 126 (`permission denied`); even `chmod +x` would leave `DOT_DIR` missing. |
| Safety | 2/10 | Unencrypted tar backup spans `local/`; user arguments are interpolated into `zsh -ic` strings. |
| v3 coherence | 1/10 | References `ssot/generators`, `generated/aliases.zsh`, `scripts/doctor.sh`; duplicates `just` and chezmoi. |
| Testability | 0/10 | No source in Git and no Bats coverage for any subcommand. |
| UX | 6/10 | Good colours, grouped help and theme picker; no completion, no dry-run and incomplete help. |

At audit time, what still worked was the shell wrappers, not the legacy binary:

- `dot theme powerline|minimal|nerd` in the zsh, Bash, Fish and Nushell wrappers.
- the zsh interactive `dot theme` picker.
- `dot cd` in zsh, Bash, Fish and Nushell.

Everything else fell through to `command dot` from the shell wrapper and
failed before the legacy dispatcher ran. `dot theme list` and
`dot theme preview` also fell through and were broken too.

## Findings

### Blocking

- **Not executable, not managed.** `/Users/ca/bin/dot` is mode `0644`;
  invoking it gives `permission denied` (exit 126). `git log --all -- bin/dot`
  has no history: fixes cannot be reviewed, deployed, tested or rolled back.
- **Wrong module root.** The dispatcher sets `DOT_DIR` to
  `$DOTFILES_DIR/bin/dot.d`, but v3 has no `bin/dot.d` directory. Fixing the
  executable bit alone would only turn the error into
  `_core.sh not found`.
- **Stale paths.** `generate` calls missing `ssot/generators/*.sh`; `status`
  checks missing `generated/aliases.zsh`; `doctor` calls missing
  `scripts/doctor.sh`; `alias` searches the same stale generated file.
- **Missing module.** The dispatcher routes `dot secret` to
  `secret.sh`, which does not exist. `dot help` still advertises it.
- **Command injection.** Several modules build `zsh -ic` strings from user
  arguments: `ssh.sh` (`ssh-test` and friends), `nix.sh` (`nix-search`,
  `nix-dev-shell`), `git-sign.sh`, `terminal.sh` and `editor.sh`. A crafted
  argument (for example a hostname or search term containing shell syntax)
  is executed by zsh. The correct pattern is a static argv array, never a
  string interpreted by a second shell.
- **Unsafe backup/restore.** `dot backup` writes an unencrypted tar under
  `~/.dotfiles-backups`. It only excludes `local/secrets.*`, not
  `local/local.env`, `local/local.zsh`, `local/gitconfig.local` or the SSH
  fragments, which contain private configuration. It also does not enforce
  a 0600 mode. `dot restore` extracts an arbitrary supplied archive without
  validating its members. These commands must not be used as written.

### Correctness and UX

- `dot theme <name>` in the external script sets `STARSHIP_CONFIG` and
  `STARSHIP_THEME` but not `DOTFILES_STARSHIP_THEME`; the working wrappers
  compensate in their own way. The selector contract in `docs/STARSHIP.md`
  expects `DOTFILES_STARSHIP_THEME` to be the input.
- No-argument `dot terminal` / `dot editor` show help, although the examples
  in the same module say they inspect the current terminal/editor.
  `terminal edit wezterm`, `terminal update iterm` and most advertised
  Vim/Helix editor actions have no matching `-info`/`-update` handler.
- `dot gpg` reads `$2` after the dispatcher has shifted the command name, so
  it effectively invokes `gpg-info`; `dot help` does not mention it.
- `dot info` detects the shell as Bash because the legacy script itself runs
  under Bash, so it reports the interpreter, not the caller's shell.
- `dot diff` only runs `git diff` (unstaged delta); staged changes and
  untracked files are counted but not shown. `dot alias` depends on the
  stale generated file.
- The help page is hand-written and disagrees with the dispatcher: `secret`
  has no module, `gpg` is omitted and several SSH actions are missing from
  its summary line.
- Many `I_*` icon variables in `_core.sh` are empty strings, so several
  sections lose their Nerd Font icon.
- ShellCheck reports four warnings in the legacy snapshot
  (non-constant `source` and the unquoted `@{upstream}` operands), and the
  legacy sources are outside the `just lint` file lists.
- Shell state mutation is split between the wrapper and the external
  script. `dot theme` and `dot cd` need a shell function; all other commands
  should never be shell functions. That contract is not documented or tested.

## Decision: keep only a small, source-controlled surface

**Remove the legacy CLI now.** Archive it for reference, then delete
`~/bin/dot` and `~/bin/dot.d` after removing the fallbacks that invoke them.
Keep the shell-level `dot theme` and `dot cd` implementations until they are
moved into the tracked repository. Do not resurrect the 32-command API.

| Decision | Feature group | Recommendation |
| --- | --- | --- |
| Keep, isolate | `theme`, `cd` | Move the shell wrappers into a tracked source file; test every shell. These are the only actions that need current-shell `export`/`cd`. |
| Delete | `link`, `unlink` | Conflicts with chezmoi, the single link/applier; use `just plan` / `just apply`. |
| Delete | `update`, `upgrade`, `clean` | Bypass validation, rebase a live checkout and delete files; use `zsh-update all` or `just ...`. |
| Delete | `backup`, `restore` | Security-sensitive and leaked `local/`; use the reviewed encrypted workflows: `just backup-ai` for AI memory and `just backup-local` / `just restore-local` for `local/` (see [LOCAL-BACKUP.md](LOCAL-BACKUP.md)). |
| Delete | `ssh`, `nix`, `git-sign`, `secret`, `gpg` | Duplicated or broken wrappers around shell functions; call the functions directly (`ssh-*`, `nix-*`, `git signing-*`). |
| Delete or merge | `info`, `status`, `shells`, `tools`, `doctor` | Overlaps `just doctor`, `mise ls`, `pathshow` and the startup checks. If kept, implement one read-only summary, not five. |
| Delete | `terminal`, `editor` | Advertises handlers that do not exist and changes config through a second zsh; keep the existing tool-specific functions. |
| Delete or move | `alias`, `path`, `color`, `diff`, `log`, `benchmark`, `profile` | Use `rg` on `definitions/aliases.toml`, `pathshow`, `git diff --staged` / `git diff`, `just startup`. |
| Replace | `help` | Generate help and completion from one command table with a test that every route exists. |

If a `dot` command is still wanted, make it a **thin, repository-owned v3
front end** (for example `home/dot_local/bin/executable_dot`), with a static
allowlist and no dynamic `source` from a path: `dot theme`, `dot cd`,
`dot help`, `dot cheatsheet`, and read-only/delegating commands such as
`dot status`, `dot doctor`, `dot plan`, `dot check`, `dot apply`,
`dot generate`. Add zsh/Bash/Fish completions, `--json` for status, and
dedicated tests. Do not add anything that deletes, restores, links or
rewrites files without a dry-run and explicit confirmation.

## Complete legacy command reference

All commands below are the audited dispatcher surface. Except for the
wrapper-backed `theme` and `cd` actions noted above, they currently fail at
the missing executable. This list is the reference needed to decide what to
preserve before removing the legacy files.

### Information and diagnostics

- `dot info` (`i`) — repository, theme, shell, system and shell version overview.
- `dot status` (`st`) — Git/repository dashboard, active theme, SSOT freshness and environment.
- `dot doctor` (`doc`, `dr`) — runs the legacy `scripts/doctor.sh`.
- `dot shells` (`sh`) — table of installed, linked and configured shells.
- `dot tools` (`t`) — installed/version report for essential, DevOps and utility tools.

### Theme and configuration

- `dot theme` (`th`) — interactive picker; `dot theme {powerline,minimal,nerd}` selects a theme.
- `dot theme list` (`ls`, `l`) — list the three themes.
- `dot theme preview` (`p`) — render a preview of all three themes.
- `dot generate` (`gen`, `g`) — generate `all` (default), `aliases`, `colors`, `icons` or `highlights`.
- `dot link` (`ln`) — create legacy symlinks for shells and Git config.
- `dot unlink` (`ul`) — remove those legacy symlinks.
- `dot edit` (`e`) `[path]` — open a repository path (or the repository root) in `$EDITOR`.

### SSH, secrets and signing

- `dot ssh` — SSH configuration, key and backup manager.
- `dot ssh info` — SSH configuration overview.
- `dot ssh keys` — list keys. `dot ssh load` loads them into the agent.
- `dot ssh edit [host]`, `dot ssh add [name]`, `dot ssh test [host]`,
  `dot ssh rebuild` — configure or test hosts.
- `dot ssh generate [name]`, `dot ssh delete [name]`, `dot ssh copy [name]` — key operations.
- `dot ssh fix` — fix permissions; `dot ssh agent` — agent status.
- `dot ssh backup`, `dot ssh restore [file]`, `dot ssh backups` — encrypted SSH backups.
- `dot ssh audit`, `dot ssh age [days]`, `dot ssh rotate [name]`, `dot ssh scan` — audit, age report, rotate and secret scan.
- `dot secret` (`sec`) — routed to a missing module.
- `dot git-sign` (`sign`) — signing info (default), `info`, `ssh`, `off`,
  `verify [ref]`, `trust <email> <key>`.
- `dot gpg` — intended GPG helper; the implementation only reaches
  `gpg-info` because of its argument-index bug.

### Nix

- `dot nix` — Nix package manager management.
- `dot nix info`, `dot nix dev`, `dot nix install`, `dot nix update`,
  `dot nix rebuild`, `dot nix search <pkg>`, `dot nix list`, `dot nix clean`,
  `dot nix shell <lang>`, `dot nix flake`, `dot nix audit`, `dot nix edit`.

### Maintenance and performance

- `dot update` (`up`) — `git pull --rebase --autostash`, then regenerate.
- `dot upgrade` — `dot update`, then zsh compilation.
- `dot clean` (`cl`) — delete `.zwc` files and the legacy cache directory.
- `dot backup` (`bak`) — tar snapshot under `~/.dotfiles-backups`.
- `dot restore [archive]` — restore a snapshot (optionally picked with fzf).
- `dot benchmark` (`bench`, `b`) `[runs]` — startup timings for zsh, Bash and Fish.
- `dot profile` (`prof`) — run zsh with `ZSH_PROFILE=1` and show the profile output.

### Exploration and shortcuts

- `dot alias` (`a`) `[pattern]` — browse/search legacy alias sources.
- `dot path` — PATH audit (valid, on-demand, missing and duplicate entries).
- `dot color` (`colours`) — palette and Nerd Font glyph test.
- `dot diff` (`d`) — show uncommitted changes through delta/bat/git diff.
- `dot log` — show `ZSH_LOG_FILE` or recent zsh startup output.
- `dot cd` — wrapper: change to the dotfiles repository.
- `dot version` (`v`, `-v`, `--version`) — print the CLI version.
- `dot help` (`h`, `--help`, `-h`) — help page.

### Terminal and editor management

- `dot terminal` (`term`) — `info [name]`, `update [name]`,
  `reinstall <name>`, `edit [name]`, `list` (`ls`); supported names are
  `ghostty`, `wezterm`, `kitty`, `alacritty` and `iterm`.
- `dot editor` (`ed`) — `info [name|all]`, `update [name|all]`,
  `reinstall <name>`, `edit [name]`, `health [name]`, `list` (`ls`);
  default editor is `neovim`.

## Using this reference

```sh
dotfiles-cheatsheet --dot            # open this page
dotfiles-cheatsheet --dot --plain    # print it
dotfiles-cheatsheet --dot doctor     # search it
```

## Zsh completion

`home/dot_config/zsh/completions/_dot` adds Tab completion for the current v3
surface: commands and aliases, theme actions, `pathshow` options,
`dotfiles-cheatsheet`, and repository paths for `dot edit`.

The file is in `$ZDOTDIR/completions` on `fpath`; `04-completion.zsh` also
registers `_dot` explicitly so it works after a `just apply` without waiting
for the 24-hour compdump refresh. Open a new zsh (or `reload`) after applying.
The same completion surface exists for every supported shell: zsh
(`home/dot_config/zsh/completions/_dot`), fish
(`home/dot_config/fish/completions/dot.fish`), bash
(`shells/bash/completions/dot.bash`), Nushell
(`home/dot_config/nushell/completions.nu`) and PowerShell
(`helpers-completion.ps1`). It covers the commands, the theme actions
(`powerline`, `minimal`, `nerd`, `list`, `preview`, `palette`, `separator`),
the palette and separator values, `path`/`update` options and `edit` paths.
Carapace registers a generic completer for every command and would hide the
fish/bash completions; the shell config restores the dotfiles completions
after the carapace init (fish: after the cached tool init; bash: after the
bash-completion block; Nushell: the external completer wraps carapace).

For supported v3 workflows use [CHEATSHEET.md](CHEATSHEET.md). The legacy
command list above remains as an audit record only.
