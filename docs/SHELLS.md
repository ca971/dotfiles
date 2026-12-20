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

The final scorecard is published after Lot 4. A score is earned by tests and
measured startup, not by the number of aliases.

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
- **Lot 4:** completions, keybindings, polish and final scores.

## Environment, aliases and caches

`definitions/env.toml` now renders native files for all supported shells:
`shells/shared/env.generated.sh`, `shells/fish/generated/env.fish` and
`home/dot_config/nushell/generated/env.nu`, plus the zsh file. Fish and
Nushell no longer import the Bash environment at startup. `local/local.env`
remains a POSIX-shell file and may contain arbitrary code; when it exists,
Fish and Nushell import only its exported variable names through a small
Bash bridge after the native environment. This exception is documented so a
stale bridge cannot silently replace the generated values.

The portable alias surface is generated from `definitions/aliases.toml`.
A conservative filter keeps 275 aliases whose commands contain no shell
expansion or operators (`$`, backticks, pipelines, redirections, lists or
command substitutions); both Bash and Fish files keep the tool/platform guards
from the definitions. The 22 remaining complex aliases stay zsh-only until a
shell-native definition exists. `compat/aliases.*` was removed; `compat/`
now holds only frozen zsh theme assets.

Nushell caches zoxide, Atuin and carapace init output in
`$nu.cache-dir/dotfiles/tool-inits.nu`, keyed by their resolved tool paths. It
regenerates the cache only when a path changes (or the cache is missing), so a
normal startup does not spawn those tools again. Fish caches its combined
starship/zoxide/Atuin/direnv/fzf/carapace/navi init in
`$XDG_CACHE_HOME/dotfiles/fish/tool-inits.fish`, keyed by the same resolved
paths. Fish still sources the hooks at startup because they define key
bindings and prompt state, but the external tools are only invoked when the
cache is stale. Bash keeps its guarded eager hooks; `thefuck` remains lazy.
After an in-place tool upgrade that keeps the same executable path, remove the
cache directories manually to force regeneration:
`~/.cache/dotfiles/fish` and `~/.cache/nushell/dotfiles` (respecting
`XDG_CACHE_HOME`).

PowerShell uses the same shape for its initializers: direnv, Starship, zoxide
and Atuin output is cached in
`$XDG_CACHE_HOME/dotfiles/powershell/tool-inits.ps1`. The generated alias
functions live in
`$XDG_DATA_HOME/powershell/Modules/DotfilesAliases/DotfilesAliases.psm1`
with a `.psd1` manifest. Profile startup replaces conflicting native aliases
with aliases targeting module-qualified functions (`DotfilesAliases\name`);
the module loads at the first alias invocation. A native `md` alias stays
AllScope because PowerShell cannot replace it with `Set-Alias -Force`.

## Startup budgets

`just startup` measures zsh, Bash, Fish, Nushell and PowerShell in an isolated
XDG cache and state, after one warm-up, and reports the median of five runs.
Default budgets are zsh 300 ms, Bash 600 ms, Fish 400 ms, Nushell 250 ms and
PowerShell 1000 ms. `STARTUP_BUDGET_MS` keeps its historical meaning as the
zsh budget and scales all other budgets by the same ratio: `600` doubles every
budget, `800` gives ×2.67. `--budget-ms` remains an absolute override.
Secondary shells are measured with a small base PATH and absolute interpreter
paths so the expanded `mise exec` PATH does not distort the result; zsh keeps
the historical protocol and its 300 ms budget.

## Verification commands

```sh
fish -n shells/fish/config.fish
nu --no-config-file --ide-check 1000 home/dot_config/nushell/config.nu
just check
```

The Bats runtime tests use a temporary HOME and XDG tree. They check that the
shell loads without stderr, exposes the generated environment/PATH and defines
the core commands. They must not touch the live shell history or state.
