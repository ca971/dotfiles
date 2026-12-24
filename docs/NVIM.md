<!--
@file        docs/NVIM.md
@description Embedded Neovim configuration, host profiles and validation.
@author      ca971
@license     MIT
@since       2026-12-22
@see         README.md, docs/SSOT.md, home/dot_config/nvim/
-->

# Neovim

The dotfiles repository is the canonical source of the Neovim configuration.
The former `nvim-enterprise` repository is an upstream archive and must not be
used for installation. Chezmoi deploys the configuration from
`home/dot_config/nvim/` to `~/.config/nvim`.

## Installation

`neovim` is part of the `core` toolchain feature, so `mise` installs the same
pinned binary (currently `0.13.0`) for `minimal`, `server` and `workstation` on
macOS and Linux. No separate Neovim installer, clone or install script is
required.

The runtime payload contains `init.lua`, `settings.lua`, `lua/`, `snippets/`,
`lazy-lock.json`, the MCP server template and the test/lint configuration. The
standalone installer, release assets, repository workflows and old repository
docs are intentionally not deployed.

`lazyvim.json` is written by LazyVim on startup (extras formatting, news
version). It is ignored by chezmoi (`.chezmoiignore`) so a rewrite does not
turn the next `just apply` into a conflict; the file stays in the repository
for reference.

Plugins are installed by lazy.nvim from the tracked lockfile on first use.
MCP filesystem paths are rendered through chezmoi from `mcpservers.json.tmpl`
and are not machine-specific tracked literals.

## Shared machine profile

The Neovim host profile is the dotfiles host profile: one `just generate`
selects both the system/toolchain profile and the Neovim profile.

| Profile | Neovim behaviour |
| --- | --- |
| `minimal` | Built-in `habamax` theme, no animations, reduced language set, no AI or LazyVim extras, no automatic LSP installation, optional UI/editor plugins disabled. |
| `server` | No animations, AI, LazyVim extras or automatic LSP installation; desktop-only extras disabled while keeping the core editor stack. |
| `workstation` | Full default Neovim Enterprise configuration. |

`scripts/generate.py` writes the selected profile and effective toolchain
features to `home/dot_config/nvim/lua/generated/host_profile.lua`. The root
Nvim `settings.lua` reads it through `core.profiles` and sets `active_user`,
so the matching profile namespace in `lua/users/<profile>/` is loaded.

The source of truth is the profile selection in `definitions/profiles.toml`
(`[meta] active`) or a one-off `DOTFILES_PROFILE=<name>` generation:

```sh
cd ~/dotfiles
DOTFILES_PROFILE=server just generate
just check
just plan
just apply
```

Do not hand-edit `lua/generated/host_profile.lua`: change the profile and
regenerate. `:UserSwitch` remains available for a runtime switch: it updates
the generated profile name for the current checkout; the next `just generate`
restores the profile selected in `definitions/profiles.toml`.

The only shipped profile namespaces are `minimal`, `server` and `workstation`.
They are protected from deletion; custom namespaces can still be created for
local experiments.

## Validation

```sh
just nvim-check
# or, from the config directory:
bash tests/run.sh
luacheck lua tests --no-color --codes
stylua --check lua/ settings.lua tests/run.lua tests/integration.lua
bash tests/integration.sh
```

`just nvim-check` runs the 16 core tests, StyLua and luacheck when available;
it is part of `just check` and therefore of CI. The full integration test runs
in a temporary HOME, verifies all 92 lock entries (excluding lazy.nvim
self-update), loads 93 plugins and requires a checkhealth with no warning.
Run it when changing plugins, the lockfile, startup code or profile defaults.
