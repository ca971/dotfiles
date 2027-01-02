<!--
@file        docs/SHELLS.md
@description Support contract, source of truth and scorecard for secondary shells.
@author      ca971
@license     MIT
@since       2026-12-20
@see         README.md, docs/SSOT.md, docs/CHEATSHEET.md
-->

# Secondary shells: support contract

Zsh is the primary shell. Bash, Fish, Nushell and PowerShell 7 are supported
secondary shells. The target is **not** literal zsh parity: each shell uses its
own idioms while delivering the same high-value workflows. Secondary shells
must be safe to use as a daily driver, not merely present.

## The 8/10 bar

A secondary shell reaches 8/10 only when all of these hold:

- interactive startup succeeds from a fresh HOME, exits 0 and prints no
  warnings; a measured median stays inside its startup budget;
- XDG variables, the shared environment and PATH come from `definitions/`,
  not from a second hand-maintained list or a runtime Bash/Python bridge;
- prompt, persistent history, completion and the core navigation tools work;
- the tool hooks are gated by tool availability and do not slow startup when
  an optional tool is absent;
- a documented portable command set exists (not every zsh alias or function);
- machine-local overrides have a hook (`local/<shell>` or `local.local.<ext>`);
- syntax checks and isolated smoke tests run in `just check`, on macOS and
  Linux, with pinned shell versions;
- the shell is documented here and in the cheat sheet.

Aliases with POSIX-only syntax, zsh-specific functions, plugin frameworks and
shell-specific key bindings are not copied blindly. Aliases or wrappers that
are claimed as portable must be generated from a shared definition and be
tested in every target shell.

## Canonical sources

| Shell | Canonical source(s) | Loader / entry point |
| --- | --- | --- |
| Bash | `shells/bash/.bash_profile`, `shells/bash/.bashrc`, `shells/bash/generated/aliases.bash`, `shells/shared/*` | `home/dot_bash_profile`, `home/dot_bashrc` |
| Fish | `shells/fish/config.fish`, generated Fish env/alias/PATH fragments | `home/dot_config/fish/config.fish` and `conf.d/00-mise-shims.fish` |
| Nushell | `home/dot_config/nushell/config.nu`, `env.nu`, generated Nu env/path fragments | direct (no second copy under `shells/`) |
| PowerShell 7 | `home/dot_config/powershell/Microsoft.PowerShell_profile.ps1`, generated env/path, `DotfilesAliases` module | PowerShell user profile on macOS/Linux |

There is one canonical config per shell. `shells/nushell/` was removed because
it duplicated the managed Nushell files. The Bash and Fish compatibility
loaders remain because their `shells/` files are consumed directly.

## Baseline before the rebuild

Assessment on 2026-12-20, before the four improvement lots:

| Shell | Score | Main reasons |
| --- | ---: | --- |
| Bash | 5.5/10 | shared env/PATH and history work; no fzf/Atuin; frozen aliases; no runtime tests |
| Fish | 6.5/10 | best secondary UX; environment imports through Bash; frozen aliases; no tests |
| Nushell | 4.5/10 | no tests or budgets; Atuin generated but not loaded; duplicate config; startup rewrites generated files |
| PowerShell | 0/10 | not installed, no profile, no manifest, no tests |

A score is earned by tests and measured startup, not by the number of
aliases. The final scorecard is below.

## Changes during the rebuild

- **Lot 1:** removed the duplicate Nushell tree; restored fzf and Atuin init
  for Bash; restored the generated Atuin source in Nushell; added Fish/Nu
  syntax and isolated smoke tests; pinned Fish and Nushell in `.mise.toml`.
- **Lot 2:** native Fish/Nu environment generation, cached Nushell tool init,
  all-shell startup budgets, and portable Bash/Fish alias generation from
  `definitions/aliases.toml`; removed the frozen alias snapshots.
- **Lot 3:** PowerShell 7 via mise; native generated env/PATH; PSReadLine
  history/completion; guarded Starship/zoxide/direnv/Atuin init cache;
  lazy-loaded alias module; smoke/parse tests and docs.
- **Lot 4:** generated Nushell aliases, readline keybindings, final benchmark
  and scores.
- **Lot 5 (fish 9.5):** long aliases become fish functions (no inline
  abbreviation expansion), the 22 complex POSIX aliases are ported as fish
  functions, `local.env` is imported natively (no Bash subprocess), and the
  tmux / tssh / tmuxp helpers plus power-user functions exist in fish.
- **Lot 6 (fish helper parity):** the whole zsh helper library is ported
  (docker, kubernetes, network, file-ops, system, git, archive, navigation,
  helpers, update → 150 fish functions), fish completions for the dotfiles
  commands, custom key bindings (Alt+Z sudo, Ctrl+G edit) with optional vi
  mode; score 9.8.
- **Lot 7 (bash complex aliases):** the 22 complex aliases from
  `definitions/aliases.toml` are ported to Bash as functions; score 8.5.
- **Lot 8 (nu/pwsh parity + BTC in fish):** Nushell and PowerShell get the 22
  complex aliases and a 28-function helper subset; the BTC toolkit is ported
  to fish (`shells/fish/bitcoin.fish`, dynamic `$BTC_PREFIX-*` commands).
- **Lot 9 (nu/pwsh helper library):** Nushell and PowerShell get the extended
  helper library — docker, kubernetes, network, file-ops, system, git,
  archive, navigation (47 functions each, on top of the 28 helpers).
- **Lot 10 (nu/pwsh power-user + tmux):** Nushell and PowerShell get the
  remaining portable fish helpers — mkcd, tempd, timer, notify, trash,
  httpstatus, nato, rn, gwip/gunwip, gbda, ports, myip, clip-secure and the
  tmux helpers (tks, tssh, mssh, tmuxp-*, _remote_tmux_connect); the PowerShell
  `ports` function replaces the Linux-only generated alias.
- **Lot 11 (nu/pwsh last gaps):** nu-update/pwsh-update orchestrators (+
  scopes and check), ssh-host completion for tssh/mssh, window title, key
  bindings (Alt+Z sudo, Ctrl+G editor), command-not-found hints; Nushell also
  gets the `command_not_found` hook and `$env.config.keybindings` entries.

## Environment, aliases and caches

`definitions/env.toml` now renders native files for all supported shells:
`shells/shared/env.generated.sh`, `shells/fish/generated/env.fish` and
`home/dot_config/nushell/generated/env.nu`, plus the zsh file. Fish and
Nushell no longer import the Bash environment at startup. `local/local.env`
remains a POSIX-shell file and may contain arbitrary code; when it exists,
Fish and Nushell import only its exported variable names through a small
Bash bridge after the native environment. This exception is documented so a
stale bridge cannot silently replace the generated values.

The portable alias surface is generated from `definitions/aliases.toml`. A
conservative filter keeps 275 aliases whose commands contain no shell
expansion or operators (`$`, backticks, pipelines, redirections, lists or
command substitutions); both Bash and Fish files keep the tool/platform guards
from the definitions. Nushell gets 199 aliases after additionally excluding
Nu builtin names/commands, self-references and platform-specific entries.
Nushell aliases are parse-time definitions, so their `requires` gates are not
enforced at startup; a missing tool fails only when the alias is used. The 22
remaining complex aliases stay zsh-only until a shell-native definition
exists. `compat/aliases.*` was removed; `compat/` now holds only frozen zsh
theme assets.

Nushell caches zoxide, Atuin and carapace init output in
`$nu.cache-dir/dotfiles/tool-inits.nu`, keyed by their tool paths. It
regenerates the cache only when a path changes (or the cache is missing), so a
normal startup does not spawn those tools again. Fish caches its combined
starship/zoxide/Atuin/direnv/fzf/carapace/navi init in
`$XDG_CACHE_HOME/dotfiles/fish/tool-inits.fish`, keyed by the same paths. Fish
still sources the hooks at startup because they define key bindings and
prompt state, but the external tools are only invoked when the cache is stale.
Bash keeps its guarded eager hooks; `thefuck` remains lazy.

The stamps carry the mise shim path, which does not change when mise upgrades
a tool, while the generated init embeds the resolved versioned path (e.g.
`…/installs/starship/1.28.1/starship`). Fish and PowerShell therefore also
compare the shim mtime with the cache — like zsh's `[[ "$bin" -nt "$cache" ]]`
— and rebuild when a shim is newer than the cached init. Without that check a
starship upgrade left the PowerShell cache pointing at the removed version
("No such file or directory" on every prompt). The Nushell cache holds no
versioned tool paths, so its path stamp is sufficient.

### Fish plugins (fisher)

Fisher (the fish plugin manager) and the plugins listed in
`shells/fish/fisher-plugins.txt` are installed by
`scripts/install-fish-plugins.sh` — called by `bootstrap.sh` and by the
`run_onchange` installer when the list changes. The list is `z` plus the
popular plugins: fzf.fish, nvm.fish, autopair.fish, done, replay.fish,
spark.fish, GitNow, sponge, puffer-fish and fishtape. fzf.fish supplies the fzf
key bindings, so `fzf --fish` is not sourced (the two integrations conflict);
the tool-init stamp is versioned (`dotfiles-fish-tool-init-v2`) so the cache is
rebuilt. Fisher installs into `~/.config/fish/{functions,completions,conf.d}`
(not chezmoi-managed).

PowerShell uses the same shape for its initializers: direnv, Starship, zoxide
and Atuin output is cached in
`$XDG_CACHE_HOME/dotfiles/powershell/tool-inits.ps1`. The generated alias
functions live in
`$XDG_DATA_HOME/powershell/Modules/DotfilesAliases/DotfilesAliases.psm1`
with a `.psd1` manifest. Profile startup replaces conflicting native aliases
with aliases targeting module-qualified functions (`DotfilesAliases\name`);
the module loads at the first alias invocation. A native `md` alias stays
AllScope because PowerShell cannot replace it with `Set-Alias -Force`.

The shared Starship resolver, theme contract and render tests are documented
in [`STARSHIP.md`](STARSHIP.md).

## Startup budgets

`just startup` measures zsh, Bash, Fish, Nushell and PowerShell in an isolated
XDG cache and state, after one warm-up, and reports the median (p50) and p95
of five runs. Default median budgets are zsh 150 ms, Bash 600 ms, Fish 400 ms,
Nushell 250 ms and PowerShell 1000 ms. `STARTUP_BUDGET_MS` keeps its historical
meaning as the zsh budget and scales all other budgets by the same ratio:
`600` gives ×4, `800` gives ×5.33. `--budget-ms` remains an absolute override.

The shell runs from the temporary directory, so the Starship prompt of a Git
repository (and its `git status`) is not part of the measurement.
`scripts/shell-startup-baseline.json` records per-platform medians
(`darwin-arm64`, ...); the run fails when the median regresses more than 20 %
over that baseline (`--regression-pct`). On a host whose load average exceeds
half its CPU count the timing checks become advisory; `--strict` enforces them
anyway. `--save-baseline` records fresh values for the current platform.
`just startup-zsh` runs only zsh (useful while iterating); the full
`just startup` measures every shell and is run by the clean-room workflows.
The regular CI `just check` does not include it because those runners do not
have the dotfiles applied to their HOME.

With the current live config, `just startup-zsh` measured **99.9 ms p50**
(p95 101.1 ms, load average 3.49, -17.0% versus the 120.4 ms baseline). The
isolated repository-config run measured **94.9 ms p50** under load 1.79
(runs 93.1-97.8 ms). Optional Atuin, fzf, Carapace and zinit turbo plugins
load after the first prompt; the startup budget covers the prompt path, not
those deferred hooks.

Secondary shells are measured with a small base PATH and absolute interpreter
paths so the expanded `mise exec` PATH does not distort the result.

## Verification commands

```sh
fish -n shells/fish/config.fish
nu --no-config-file --ide-check 1000 home/dot_config/nushell/config.nu
just check
```

`just smoke` starts `zsh -i` inside a pseudo-terminal (so zle and job control
work), requires exit 0 with empty stderr and a printed marker, and also runs
the headless Neovim startup smoke. Two Bats tests cover the zsh PTY smoke for
`TERM=xterm-256color` and `TERM=dumb`; they use a hermetic zinit stub so the
temporary HOME never clones plugins. On CI runners the temporary HOME lives
under a world-writable `/tmp`, so `compaudit` would prompt; the tests set the
explicit `DOTFILES_ZSH_SKIP_COMPINIT_AUDIT=1` hook (never set it in a normal
shell) so `compinit` runs with `-i` and ignores insecure directories.

The Bats runtime tests use a temporary HOME and XDG tree. They check that the
shell loads without stderr, exposes the generated environment/PATH and defines
the core commands. They must not touch the live shell history or state.

## Final scorecard after Lot 5

These are engineering-readiness scores against the 8/10 bar above, not an
external world ranking. Local medians on 2026-12-20 were about zsh 278, Bash
478, Fish 205, Nushell 133 and PowerShell 850 ms.

| Shell | Score | Why it reaches 8/10 | Remaining limits |
| --- | ---: | --- | --- |
| Bash | 8.5/10 | Generated env/PATH and 275 aliases + 22 complex aliases as bash functions (`shells/bash/complex-aliases.bash`); fzf, Atuin and Starship; readline inputrc; syntax/path/smoke tests; startup under its 600 ms budget. | The zsh helper library (150 functions) remains zsh/fish-only; `local.env` bridge; no syntax highlighting or autosuggestions. |
| Fish | 9.9/10 | Native generated env; 259 generated abbreviations + 16 long-command functions; 22 complex aliases and the full zsh helper library ported (150 fish functions + BTC toolkit (bitcoin.fish): docker, kubernetes, network, file-ops, system, git, archive, navigation, helpers, update); fisher + 15 plugins; native local.env import (no Bash bridge); fish completions for dot/dot-secrets/tssh/httpstatus/tmuxp/pathshow; custom key bindings (+ optional vi mode); cached tool inits; native history/completion/prompt; yazi; syntax, smoke and function tests; ~205 ms startup. | zsh-only internals remain (zsh-update*, _recompile_zsh_files) and the BTC toolkit is zsh-only; Bash/Nushell/PowerShell do not carry the helper library. |
| Nushell | 9.8/10 | Native generated env, 199 portable aliases + 22 complex aliases, 96 helpers (helpers.nu + docker/k8s/network/file-ops/system/git/archive/navigation + power-user/tmux), cached zoxide/Atuin/carapace init, SQLite history, completions, prompt, isolated tests, ~133 ms startup. | Alias `requires` gates are not enforced; no fzf (direnv has no Nu hook); no `local.nu`; nu-update, command-not-found hook, keybindings and ssh-host completion wired; terminal title comes from shell_integration.osc2 (no ssh hostname prefix). |
| PowerShell 7 | 9.8/10 | Native generated env/PATH, 262 lazy-loaded alias functions + 22 complex alias functions + 96 helpers (helpers.ps1 + docker/k8s/network/file-ops/system/git/archive/navigation + power-user/tmux), PSReadLine history/prediction/keybindings, cached tool inits, parse/smoke tests on Linux/macOS, ~850 ms startup. | No PSFzf/fzf module; several self-referencing aliases and `md` stay native; `local.env` bridge; macOS/Linux `pwsh` only, not Windows PowerShell 5.1; pwsh-update, window title, PSReadLine key bindings, command-not-found hints and ssh-host completion wired; no plugin manager (pwsh-update plugins reports not applicable). |

## Plugin manager maintenance

zsh plugins are loaded by zinit, pinned by commit in
`home/dot_config/zsh/generated/plugins.zsh` (source: `definitions/plugins.toml`).
zinit is a third-party project: check its upstream activity periodically. If it
goes unmaintained, the fallback is a static plugin manager such as `antidote`;
the plugin list is already declarative, so the migration is mechanical.
