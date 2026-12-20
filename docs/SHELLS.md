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
| Bash | `shells/bash/.bash_profile`, `shells/bash/.bashrc`, `shells/shared/*`, `compat/aliases.bash` | `home/dot_bash_profile`, `home/dot_bashrc` |
| Fish | `shells/fish/config.fish`, `compat/aliases.fish`, generated Fish fragments | `home/dot_config/fish/config.fish` and `conf.d/00-mise-shims.fish` |
| Nushell | `home/dot_config/nushell/config.nu`, `env.nu`, generated Nu fragments | direct (no second copy under `shells/`) |
| PowerShell 7 | `home/dot_config/powershell/Microsoft.PowerShell_profile.ps1` (to add) | PowerShell user profile on macOS/Linux |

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

The final scorecard is updated after each lot. A score is earned by tests and
measured startup, not by the number of aliases.

## Changes during the rebuild

- **Lot 1:** removed the duplicate Nushell tree; restored fzf and Atuin init
  for Bash; restored the generated Atuin source in Nushell; added Fish/Nu
  syntax and isolated smoke tests; pinned Fish and Nushell in `.mise.toml`.
- **Lot 2:** native Fish/Nu environment generation, lazy tool init and startup
  budgets, portable alias generation.
- **Lot 3:** PowerShell 7 via mise, native profile, parity of critical
  workflows, tests and docs.
- **Lot 4:** completions, keybindings, polish and final scores.

## Verification commands

```sh
fish -n shells/fish/config.fish
nu --no-config-file --ide-check 1000 home/dot_config/nushell/config.nu
just check
```

The Bats runtime tests use a temporary HOME and XDG tree. They check that the
shell loads without stderr, exposes the generated environment/PATH and defines
the core commands. They must not touch the live shell history or state.
