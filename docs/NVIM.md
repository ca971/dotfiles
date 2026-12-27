<!--
@file        docs/NVIM.md
@description Embedded Neovim configuration: profiles, features, AI keys, validation.
@author      ca971
@license     MIT
@since       2026-12-22
@see         README.md, docs/SSOT.md, docs/SECRETS.md, home/dot_config/nvim/
-->

# Neovim

The dotfiles repository is the canonical source of the Neovim configuration.
The former `nvim-enterprise` repository is an upstream archive and must not be
used for installation. Chezmoi deploys the configuration from
`home/dot_config/nvim/` to `~/.config/nvim`.

## Contents

1. [Installation](#installation)
2. [Host profiles and features](#host-profiles-and-features)
3. [Architecture](#architecture)
4. [AI tooling and dot-secrets](#ai-tooling-and-dot-secrets)
5. [Startup performance](#startup-performance)
6. [Validation](#validation)
7. [Documentation standards](#documentation-standards)
8. [Scorecard (2026-12-27) — 9.5 / 10](#scorecard-2026-12-27--95--10)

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

## Host profiles and features

The Neovim host profile is the dotfiles host profile: one `just generate`
selects both the system/toolchain profile and the Neovim profile. The active
profile's feature list is a first-class capability model in Neovim.

### Feature-gated capabilities

`core.profiles.current()` returns the active profile name and its effective
feature list; `core.profiles.features()` returns the list and
`core.profiles.has_feature(name)` / `Settings:has_feature(name)` test a single
feature. The generated list includes `DOTFILES_FEATURES` extras, so the same
gates apply to a one-off feature generation.

| Feature       | Neovim effect when present                                                                                                                 |
| ------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| `core`        | Baseline toolchain; no separate Neovim gate.                                                                                               |
| `dev`         | No dedicated Neovim gate; general development defaults stay as configured.                                                                 |
| `devops`      | Adds `docker`, `helm`, `terraform`, `ansible`, `nix` and `rego` to the enabled languages.                                                  |
| `data`        | Adds `sql`, `csv` and `r` to the enabled languages.                                                                                        |
| `ai`          | Required, with `ai.enabled` (default `true`), for the AI plugin specs. CodeCompanion is enabled by default; Avante and MCPHub stay opt-in. |
| `diagnostics` | No separate Neovim gate; Trouble follows the existing plugin defaults.                                                                     |
| `personal`    | No dedicated Neovim gate.                                                                                                                  |

The feature languages are additive to `languages.enabled` in `settings.lua`;
the default `languages.enabled` list is unchanged. The `ai` gate is enforced
in addition to `ai.enabled`: CodeCompanion is on by default when the feature
is present, Avante stays off by default (`ai.avante.enabled = false`, heavy
build), and MCPHub stays off by default (`plugins.mcphub.enabled = false`).

### Profile matrix

| Profile       | Features                                                         | Neovim behaviour                                                                                                                                                                       |
| ------------- | ---------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `minimal`     | `core`                                                           | Built-in `habamax` theme, no animations, reduced language set, no AI gate or feature languages, no LazyVim extras, no automatic LSP installation, optional UI/editor plugins disabled. |
| `server`      | `core`, `diagnostics`                                            | No animations, no AI gate or feature languages, no LazyVim extras or automatic LSP installation; desktop-only extras disabled while keeping the core editor stack.                     |
| `workstation` | `core`, `dev`, `devops`, `data`, `ai`, `diagnostics`, `personal` | Full default Neovim Enterprise configuration; the `ai` feature passes the AI gate (CodeCompanion enabled by default), and the devops/data features add their languages.                |

### Adding features for one generation

To add features for one generation, without changing the profile's own list:

```sh
DOTFILES_FEATURES="ai devops" just generate
```

`DOTFILES_FEATURES` (or `--features`) **adds** comma/space-separated features
to the active profile for that generation; it does not replace the profile's
features. The effective list is written to
`home/dot_config/nvim/lua/generated/host_profile.lua`, so Neovim's feature
gates follow it. Re-run `just generate` without the variable to restore the
profile's own features. For example, `server` plus `ai` passes the AI gate
and enables CodeCompanion; `minimal` plus `devops` gets the devops languages.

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

## Architecture

### Boot sequence

1. `init.lua` — version guard, built-in plugin disabling, `_G.NvimConfig`
   namespace, deferred secrets (Phase 6) then `require("core")`.
2. `core/bootstrap.lua` — platform → settings → options → config (lazy.nvim) →
   keymaps → autocmds.
3. `config/init.lua` — `config.lazy` (lazy.nvim setup), settings commands,
   advanced commands, active user namespace.
4. lazy.nvim — collects the specs built by `config.plugin_manager` (plugin
   categories + enabled languages) and loads them lazily.

### Module map

| Path                                  | Role                                                                                                                 |
| ------------------------------------- | -------------------------------------------------------------------------------------------------------------------- |
| `init.lua`                            | Root entry point: boot phases, global `_G.NvimConfig` namespace                                                      |
| `settings.lua`                        | Root defaults, deep-merged with `users/<profile>/settings.lua`                                                       |
| `lua/core/`                           | Bootstrap, platform, settings, profiles, options, keymaps, autocmds, secrets, security, health, logger, icons, utils |
| `lua/config/`                         | lazy.nvim bootstrap, plugin spec collection, colorscheme/settings managers, commands, LazyVim shim                   |
| `lua/plugins/`                        | Plugin specs by category: `ui`, `editor`, `code` (+ `lsp`, `cmp`), `ai`, `tools`, `misc`, `lazyvim_extras`           |
| `lua/langs/`                          | Language modules (70): LSP, formatters, linters, treesitter, keymaps                                                 |
| `lua/users/`                          | Host-profile namespaces: `minimal`, `server`, `workstation` (settings, keymaps, init)                                |
| `lua/generated/`                      | `host_profile.lua` — generated by `scripts/generate.py` (never edit)                                                 |
| `lua/snippets/`                       | LuaSnip snippets                                                                                                     |
| `tests/`                              | `run.lua` unit checks (24), `integration.lua` / `integration.sh`, `smoke.sh`                                         |
| `lazy-lock.json`                      | 97 locked plugins                                                                                                    |
| `stylua.toml`, `mcpservers.json.tmpl` | Formatting config, MCP server template                                                                               |

## AI tooling and dot-secrets

AI provider keys are not read from `.env` files. They come from the
`dot-secrets` env vault (`~/.config/secrets/vault.age`), documented in
[SECRETS.md](SECRETS.md). The shell exports the session cache at startup
(`~/.zshenv`), so Neovim launched from a terminal inherits the keys in
`vim.env`. A GUI-launched Neovim has no shell environment, so `core.secrets`
reads the same session cache directly from the deferred Phase 6 callback:

- `$TMPDIR/dotfiles-secrets-<uid>/` on macOS,
  `$XDG_RUNTIME_DIR/dotfiles-secrets/` on Linux, or
  `$DOTFILES_SECRETS_CACHE_DIR` — the same resolution the CLI uses.
- It reads `meta.json` + `env.json` and accepts them while `expires` is in the
  future. Only the `AI_KEYS` provider variables are copied into `vim.env`;
  other vault variables (`BTC_*`, `STARSHIP_THEME`, …) are left alone.
- When any AI key is already in `vim.env`, startup does no vault I/O; missing
  vault keys are topped up after startup.
- `dot-secrets export --shell json` (~45 ms, python) is only an asynchronous
  `vim.system` fallback when the direct cache read is not usable. It is never
  called on the synchronous startup path.

The session cache is short-lived. If it is locked or expired, Neovim still
starts; `:AIStatus` shows the vault state and no error is raised. Unlock with
the YubiKey, then reload without restarting:

```sh
dot-secrets unlock          # YubiKey PIV PIN + touch → 8 h session cache
```

```vim
:AIStatus     " masked provider keys + dot-secrets vault state (alias :AISecrets)
:AIReload     " re-read the AI keys from the vault and show status
```

`:AIReload` replaces the provider keys in `vim.env` with the vault values. A
locked or expired vault reports `dot-secrets unlock`; a missing CLI is reported
by `:AIStatus` (looked up on `PATH` and in `~/.local/bin`).

## Startup performance

Headless `--startuptime` median **49.6 ms** (5 runs: 48.3, 48.4, 49.6, 54.3,
130.8 — one outlier), down from ~68 ms before the optimizations and 126 ms at
the start. Measure it with:

```sh
nvim --headless --startuptime /tmp/nvim-start.log +qa
grep 'NVIM STARTED' /tmp/nvim-start.log
```

What keeps it fast:

- `vim.loader` is enabled right after settings (before options) with a
  persistent bytecode path under `stdpath("data")/luac`.
- the lazy `pkg` cache lives in `stdpath("data")/lazy/pkg-cache.lua`, so it
  survives `state` cleanup and lazy does not re-parse the specs.
- the colorscheme spec is lazy and applied at `UIEnter`, not during
  `lazy.setup`.
- which-key loads at `VeryLazy` (its declared event) instead of being
  required eagerly by the treesitter spec.
- 19 plugin specs build their `opts` lazily via functions.
- `vim.validate(name, value, type)` (the non-deprecated signature) avoids
  loading `vim.health` at startup.

## Validation

```sh
just nvim-check
# or, from the config directory:
bash tests/run.sh
luacheck lua tests --no-color --codes
stylua --check lua/ settings.lua tests/run.lua tests/integration.lua
bash tests/integration.sh
```

`just nvim-check` runs the 24 core tests, StyLua and luacheck when available;
it is part of `just check` and therefore of CI. The full integration test runs
in a temporary HOME, verifies all 97 lock entries (excluding the lazy.nvim
self-update), loads the installed plugin set and requires a checkhealth with
no warning.
Run it when changing plugins, the lockfile, startup code or profile defaults.

## Documentation standards

- Every Lua file starts with a Luadoc header in the canonical order:
  `@file`, `@description`, `@module`, `@author`, `@license`, `@version`,
  `@since`, then `---` and optional `@see` references. `@file` is relative to
  the config root (`lua/core/settings.lua`, `init.lua`, `tests/run.lua`).
- `@description` is one line: `Name — what it does`.
- `@see` references resolve to an existing module or repository file.
- Section banners are `-- ── SECTION ─────…` lines filling to about 80 columns;
  top-level boxes use `-- ═══…` lines.
- Comments explain the _why_ and the invariants (guard chains, ordering,
  trade-offs); they never restate the code.
- Generated files (`lua/generated/host_profile.lua`) are written by
  `scripts/generate.py` from `definitions/profiles.toml`; never hand-edit them.
- Docs: this page is the entry point; `docs/SECRETS.md` covers the vault and
  `docs/SSOT.md` the generation model. Docs and comments are English.

## Scorecard (2026-12-27) — 9.5 / 10

Weighted self-assessment; the evidence lives in this page and in `tests/`.

| Criterion                  |  Weight |        Score |
| -------------------------- | ------: | -----------: |
| Startup performance        |      20 |          9.5 |
| Profile and feature model  |      20 |          9.5 |
| AI tooling via dot-secrets |      15 |          9.5 |
| Plugin coverage and UX     |      15 |          9.5 |
| Tests and CI               |      15 |          9.5 |
| Documentation and SSOT     |      10 |          9.5 |
| Security                   |       5 |          9.5 |
| **Weighted total**         | **100** | **9.5 / 10** |

- **Startup** — headless `--startuptime` median **49.6 ms** (5 runs: 48.3,
  48.4, 49.6, 54.3, 130.8; one outlier) after the Lot 12 optimizations, from
  ~68 ms before and 126 ms at the start: `vim.loader` enabled before options
  with a persistent bytecode path, a persistent lazy `pkg` cache, the
  colorscheme applied at `UIEnter`, which-key deferred to `VeryLazy`, 19
  specs build their `opts` lazily, and the deprecated `vim.validate({...})`
  call was replaced (it loaded `vim.health` at startup).
- **Profiles** — the host profile's feature list is a first-class capability
  model: `ai` gates the AI specs, `devops`/`data` add their languages;
  `DOTFILES_FEATURES="ai devops" just generate` extends `server`/`minimal`
  for one generation.
- **AI** — provider keys come from the dot-secrets vault: session-cache fast
  path (no subprocess), async CLI fallback; CodeCompanion is enabled by
  default on workstation; `:AIStatus` / `:AIReload`.
- **Tests** — 24 core tests (profiles/features, dot-secrets, settings),
  StyLua, luacheck (195 files, 0 warnings), integration test.
- **Documentation** — this page (Contents, Architecture, Startup performance,
  Documentation standards), SECRETS.md and SSOT.md; all 197 Lua files carry the
  canonical Luadoc header (`@file` → `@since`) and every `@see` resolves.
- **Security** — only the AI key names are copied from the vault to `vim.env`,
  values are masked in `:AIStatus`, and no key is written to the repository.

Remaining limits: the colorscheme is applied at `UIEnter` (a headless run
without a UI never applies it); `devops`/`data` languages add their plugins on
first install; `avante` and `mcphub` stay opt-in.
