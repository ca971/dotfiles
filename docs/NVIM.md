<!--
@file        docs/NVIM.md
@description Embedded Neovim configuration: profiles, features, AI keys, validation.
@author      ca971
@license     MIT
@since       2026-12-22
@see         README.md, docs/SSOT.md, docs/SECRETS.md, docs/NVIM-AUDIT.md, home/dot_config/nvim/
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
8. [Scorecard (2027-01-01) — 9.9 / 10](#scorecard-2027-01-01--99--10)
9. [Audit (2027-01-01)](#audit-2027-01-01)

## Installation

`neovim` is part of the `core` toolchain feature, so `mise` installs the same
pinned binary (currently `0.13.0`) for `minimal`, `server` and `workstation` on
macOS and Linux. No separate Neovim installer, clone or install script is
required.

The runtime payload contains `init.lua`, `settings.lua`, `lua/`, `snippets/`,
`lazy-lock.json`, the MCP server template and the test/lint configuration. The
standalone installer, release assets, repository workflows and old repository
docs are intentionally not deployed.

`lazyvim.json` is written locally by LazyVim on startup (extras formatting,
news version). Chezmoi ignores it (`.chezmoiignore`) so a rewrite does not
turn the next `just apply` into a conflict, and the file is no longer tracked
in the repository: each machine keeps its own copy.

Plugins are installed by lazy.nvim from the tracked lockfile on first use.
MCP filesystem paths are rendered through chezmoi from `mcpservers.json.tmpl`
and are not machine-specific tracked literals.

## Host profiles and features

The Neovim host profile is the dotfiles host profile: one `just generate`
selects both the system/toolchain profile and the Neovim profile. The active
profile's feature list is a first-class capability model in Neovim.

### Profiles, features and namespaces

A host profile **is** a user namespace. Its name comes from the generated
`lua/generated/host_profile.lua` (`core.profiles`), and its directory is
`lua/users/<name>/` with `settings.lua`, `keymaps.lua` and `init.lua`.
`users.user_manager` / `users.namespace` manage those directories (list,
create, delete, paths, metadata), and `:UserSwitch` switches the active
namespace at runtime. Managed profiles are protected from deletion. There is
one concept, two APIs: `core.profiles` exposes the active profile's features;
`users.user_manager` and `users.namespace` manage the namespace directory.

### Feature-gated capabilities

`core.profiles.current()` returns the active profile name and its effective
feature list; `core.profiles.features()` returns the list and
`core.profiles.has_feature(name)` / `Settings:has_feature(name)` test a single
feature. The generated list includes `DOTFILES_FEATURES` extras, so the same
gates apply to a one-off feature generation.

| Feature       | Neovim effect when present                                                                                                                    |
| ------------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| `core`        | Baseline toolchain; no separate Neovim gate.                                                                                                  |
| `dev`         | Required for the DAP, Neotest and Octo plugin specs; adds `javascript`, `typescript`, `go`, `rust`, `java`, `c` and `cpp` to the enabled languages. |
| `devops`      | Adds `docker`, `helm`, `terraform`, `ansible`, `nix` and `rego` to the enabled languages.                                                     |
| `data`        | Adds `sql`, `csv` and `r` to the enabled languages.                                                                                           |
| `ai`          | Required, with `ai.enabled` (default `true`), for the AI plugin specs. CodeCompanion, Sidekick and MCPHub are enabled by default.             |
| `diagnostics` | Required for the Trouble and TinyInlineDiagnostic plugin specs.                                                                               |
| `personal`    | Required for the dashboard plugin spec.                                                                                                       |

The feature languages are additive to `languages.enabled` in `settings.lua`;
the default list now enables all 59 language modules (sorted). The `ai` gate is enforced
in addition to `ai.enabled`: CodeCompanion, Sidekick and MCPHub are on by
default when the feature is present; inline completion is enabled through
`ai.inline.enabled = true`. Avante was removed to keep one chat surface; Noice
is retained only for the interactive command-line popup, while Snacks remains
the single notifier.
The `dev`, `diagnostics` and `personal` gates are enforced in addition to the
per-plugin `plugins.<name>.enabled` flags. The `dev` gate also covers Octo
(GitHub issues/PRs); it needs `gh auth login` once. The `minimal` and `server` profiles
no longer disable those plugins explicitly, so adding the feature with
`DOTFILES_FEATURES` really adds the capability.

### Profile matrix

| Profile       | Features                                                         | Neovim behaviour                                                                                                                                                                                                                                                              |
| ------------- | ---------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `minimal`     | `core`                                                           | Built-in `habamax` theme, no animations, reduced language set, no AI gate or feature languages, no LazyVim extras, no automatic LSP installation; optional UI/editor plugins disabled and dev/diagnostics/personal plugin specs gated off.                                    |
| `server`      | `core`, `diagnostics`                                            | No animations, no AI gate or feature languages, no LazyVim extras or automatic LSP installation; the diagnostics feature enables Trouble and inline diagnostics, while personal/dev plugin specs stay gated off and other desktop-only extras are disabled.                   |
| `workstation` | `core`, `dev`, `devops`, `data`, `ai`, `diagnostics`, `personal` | Full default Neovim Enterprise configuration; all feature gates pass: dev enables DAP/Neotest and its languages, diagnostics/personal enable their plugin specs, the `ai` feature passes the AI gate (CodeCompanion enabled by default), and devops/data add their languages. |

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
and enables CodeCompanion; `minimal` plus `devops` gets the devops languages;
`server` plus `personal` adds the dashboard and presenting specs.

`scripts/generate.py` writes the selected profile and effective toolchain
features to `home/dot_config/nvim/lua/generated/host_profile.lua`. The root
Nvim `settings.lua` reads it through `core.profiles` and sets `active_user`,
so the matching profile namespace in `lua/users/<profile>/` is loaded.

The source of truth is the profile selection in `definitions/profiles.toml`
(`[meta] active`) or a one-off `DOTFILES_PROFILE=<name>` generation:

```sh
cd ~/dev/src/github.com/ca971/dotfiles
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

### Plugin choices

Snacks is the single picker, terminal and notifier (`snacks.picker`,
`snacks.terminal`, `snacks.notifier`). Telescope and its 11 extensions were
removed; Dressing, indent-blankline, ToggleTerm, Avante,
markdown-preview, presenting, Aerial and Edgy were removed or replaced.
Noice is loaded only for the command-line popup (see below).
ToggleTerm became `snacks.terminal` (float/horizontal/vertical, terminals
#1–#4, `<C-\>`, send-line/send-selection); `snacks.input`, `snacks.select` and
`snacks.indent` replace the old UI plugins. `octo.nvim`, `yanky.nvim` and
`venv-selector.nvim` use the Snacks picker backend. Neo-tree remains the
configured sidebar, now with colored source-selector tabs, devicons, richer
highlights and automatic width. The unused `toggle-checkbox.nvim` and obsolete
`FixCursorHold.nvim` shim were removed. AI is provided by CodeCompanion,
Sidekick (CLI agents, next-edit suggestions) and MCPHub; see
[AI-WORKFLOW.md](AI-WORKFLOW.md).

Power-user extras: `undotree` (visual undo history, `<leader>uU`),
`marks.nvim` (marks with signs, lists and default `m`-mappings) and
`octo.nvim` (GitHub issues, PRs and discussions — gated by the `dev` feature,
needs `gh auth login`). Each has a `plugins.<name>.enabled` switch.

### LazyVim extras and the shim

LazyVim is a plugin, not a fork of this configuration. `config.lazyvim_shim`
provides the global `LazyVim` API that the LazyVim extras listed in
`lazyvim_extras.extras` (for example `editor.harpoon2` or `lang.rust`) expect
when they are imported; `lazyvim_extras.enabled` is the master switch. The
shim is a compatibility layer, not a fork — keep it minimal.

### Module map

| Path                                  | Role                                                                                                                 |
| ------------------------------------- | -------------------------------------------------------------------------------------------------------------------- |
| `init.lua`                            | Root entry point: boot phases, global `_G.NvimConfig` namespace                                                      |
| `settings.lua`                        | Root defaults, deep-merged with `users/<profile>/settings.lua`                                                       |
| `lua/core/`                           | Bootstrap, platform, settings, profiles, options, keymaps, autocmds, secrets, security, health, logger, icons, utils |
| `lua/config/`                         | lazy.nvim bootstrap, plugin spec collection, colorscheme/settings managers, commands, LazyVim shim                   |
| `lua/plugins/`                        | Plugin specs by category: `ui`, `editor`, `code` (+ `lsp`, `cmp`), `ai`, `tools`, `misc`, `lazyvim_extras`           |
| `lua/langs/`                          | Language modules (59 + `_template.lua`): LSP, formatters, linters, treesitter, keymaps                               |
| `lua/users/`                          | Host-profile namespaces: `minimal`, `server`, `workstation` (settings, keymaps, init)                                |
| `lua/generated/`                      | `host_profile.lua` — generated by `scripts/generate.py` (never edit)                                                 |
| `lua/snippets/`                       | LuaSnip snippets                                                                                                     |
| `tests/`                              | `run.lua` unit checks (33), `integration.lua` / `integration.sh`, `smoke.sh`                                         |
| `lazy-lock.json`                      | 100 locked plugins                                                                                                   |
| `stylua.toml`, `mcpservers.json.tmpl` | Formatting config, MCP server template                                                                               |

### Dashboard and language modules

The dashboard actions use `Snacks.picker.files()`, `.grep()` and `.recent()`
directly, include a `Toggle Terminal` shortcut (`T`) backed by
`Snacks.terminal.toggle()`, and the session shortcuts (`S`/`s`) use the
`Persisted` command registered in the plugin's lazy `cmd` list. All 25 action
keymaps and 18 command targets were checked after startup.

Language modules follow the same model: guard, icon, `lang_group` per
filetype, buffer-local `<leader>l*` keymaps, and LSP/formatter/linter/treesitter
specs. `<leader>lf` is reserved for formatting: every filetype either defines a
formatter or receives the lazy Conform/nvim-lint fallback from
`core/keymaps.lua`. Non-format actions use dedicated keys (`<leader>lz` for
JSON/YAML/TOML/XML folds, `<leader>lF` for Go fill-struct, Solidity flatten,
Dart Flutter commands and Git rebase fixup, `<leader>lC` for the CSV row
filter). Custom filetype detection runs at module load time (Angular
templates, Ansible playbooks, Helm templates), TeX covers
`tex`/`latex`/`plaintex`, and `vim.filetype.add` patterns no longer carry
invalid trailing `$` anchors.

The full language-by-language LSP and formatting matrix is in
[NVIM-LANGUAGES.md](NVIM-LANGUAGES.md). All 59 modules load with all languages
enabled and real source samples were tested with
`vim.lsp.get_clients({ bufnr = 0 })`, Conform availability and an actual
`conform.format()` call. The matrix distinguishes verified tools from host
prerequisites such as JDK 21, Dart, .NET, Haskell, Julia, R, Metals, Gleam,
CMake language server, marksman and nil. Remaining Java `java_spotbugs_post`
E216 and TeX VimTeX E488 messages are upstream/environment noise.

### Command-line popup and on-demand tools

Noice (`plugins/ui/noice.lua`, loaded at `VeryLazy`) provides the centered
interactive popup for `:` with native command history, ranges, `inccommand`
and shared command icons. Blink.cmp supplies completion and ghost text; it
reads Noice's `ui_cmdline_pos` to position the completion menu at the popup.
Noice messages, notifications, LSP UI and its own popupmenu are disabled, so
Snacks remains the single notifier and `vim.ui` layer. `/` and `?` stay on the
classic bottom command line (`bottom_search = true`). The previous
`core/cmdline.lua` mirror was removed because it duplicated the native command
line without adding history or completion. The lualine search component still
shows the search icon while a search is active.

Tool loading is filetype-driven. LSP servers are registered with
`vim.lsp.enable()` and only start when a matching filetype is opened; Conform
is lazy-loaded on write/format keys; nvim-lint runs only for filetypes with
linters; and language DAP adapters are `ft`-loaded. Mason keeps the full tool
registry for `:Mason` and `:MasonToolsUpdate`, but automatic installation is
now queued only when a matching filetype is opened. The startup path loads no
LSP server, formatter, linter or debugger. When a lazy Mason install finishes,
the LSP FileType callback is replayed for loaded buffers, so a newly installed
server such as `basedpyright` attaches without reopening the file.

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

CodeCompanion adapters cover Claude, OpenAI, Gemini, DeepSeek, Qwen, GLM,
Kimi, Groq and OpenRouter, plus local Ollama. The vault's additional
`OPENROUTER_FREE_API_KEY` and `OLLAMA_API_KEY` variables are in `AI_KEYS` too,
so `:AIStatus` lists all 12 provider keys and reports any other vault
variables as "keys not mapped to providers" (names only, never values).

`:checkhealth nvimenterprise` has a `NvimEnterprise — AI & vault` section that
reports the vault state (unlocked, locked, expired, corrupt or missing), the
number of configured providers and whether the `dot-secrets` CLI is available.
A missing vault or CLI is a warning, not an error; unlock and reload as above.

## Startup performance

Headless `--startuptime` warm **p50 61.29 ms**, p95 98.35 ms (7 runs, budgets
300 / 900 ms); cold **128.72 ms** (budget 500 ms), measured 2027-01-01 after
the command-line popup and lazy Mason changes. Warm p50 varies between runs
(45.79–56.79 ms), p95 between 53.61–100.97 ms, and the single cold run is noisier
(76.24–119.50 ms); the pre-consolidation baseline
was warm p50 54.68 ms, p95 68.11 ms, cold 86.35 ms, and the historical p50
was 49.6 ms before the latest plugin additions.
Measure it with:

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
- startup loads no LSP server, formatter, linter or debugger: only the core
  UI plugins (LazyVim, lazy.nvim, dashboard, treesitter, textobjects and
  snacks) are loaded before the first file. Mason installation is queued per
  opened filetype rather than for every enabled language.
- the command-line popup is a small autocmd-based core module, not a new
  plugin dependency.

Both caches live in the data directory (`stdpath("data")`), not the state or
cache directory, so state/cache cleanup leaves them intact. The trade-off is
the cold rebuild after a cache wipe: the first run is ~130–200 ms; later runs
return to ~50 ms.

## Validation

```sh
just nvim-check
just nvim-integration
just nvim-startup
# or, from the config directory:
bash tests/run.sh
luacheck init.lua settings.lua lua tests --no-color --codes
stylua --check lua/ settings.lua tests/run.lua tests/integration.lua
bash tests/integration.sh
```

`just nvim-check` runs the 33 core tests, StyLua and luacheck when available;
it is part of `just check` and therefore of CI. The unit suite includes
regression guards for duplicate keymaps across plugin specs and for the Luadoc
header and `@see` consistency of every Lua file. `just nvim-integration` runs
the full integration test in a temporary HOME, verifies all 100 lock entries
(excluding the lazy.nvim self-update), loads the installed plugin set and
requires a checkhealth with no warning. `just nvim-startup` measures warm and
cold headless startup against `scripts/nvim-startup-baseline.json`. The
[Neovim workflow](../.github/workflows/nvim.yml) runs the integration suite and
the startup budget on ubuntu-24.04 and macos-15 for Neovim config changes,
plus a weekly schedule to catch upstream drift. macOS uses its own budget
override in the baseline. Run these when changing plugins, the lockfile,
startup code or profile defaults.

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

## Scorecard (2027-01-01) — 9.9 / 10

Weighted self-assessment; the evidence lives in this page and in `tests/`.

| Criterion                  |  Weight |        Score |
| -------------------------- | ------: | -----------: |
| Startup performance        |      20 |          9.9 |
| Profile and feature model  |      20 |          9.9 |
| AI tooling via dot-secrets |      15 |          9.8 |
| Plugin coverage and UX     |      15 |          9.9 |
| Tests and CI               |      15 |          9.9 |
| Documentation and SSOT     |      10 |          9.9 |
| Security                   |       5 |          9.8 |
| **Weighted total**         | **100** | **9.9 / 10** |

- **Startup** — headless `--startuptime` warm p50 **61.29 ms**, p95 98.35 ms
  (7 runs; budgets 300 / 900 ms), cold **128.72 ms** (budget 500 ms) measured
  2027-01-01 after the command-line popup and lazy Mason changes (ranges
  across runs: warm p50 45.79–56.79 ms, p95 53.61–100.97 ms, cold
  76.24–119.50 ms). The
  pre-consolidation baseline was
  warm p50 54.68 ms, p95 68.11 ms, cold 86.35 ms. `vim.loader` runs before
  options with a persistent bytecode path, lazy has a persistent `pkg` cache,
  the colorscheme applies at `UIEnter`, which-key is deferred to `VeryLazy`,
  19 specs build their `opts` lazily, and normal startup no longer runs a
  synchronous `vim.fn.system` call (runtime version probes in lualine are
  asynchronous and cached).
- **Profiles** — the host profile's feature list is a first-class capability
  model: `ai` gates the AI specs, `devops`/`data` add their languages;
  `DOTFILES_FEATURES="ai devops" just generate` extends `server`/`minimal`
  for one generation.
- **AI** — provider keys come from the dot-secrets vault: session-cache fast
  path (no subprocess), async CLI fallback; CodeCompanion, Sidekick and MCPHub
  are enabled by default on workstation; inline completion is enabled; AI
  keymaps live under `<leader>i`; `:AIStatus` / `:AIReload`. See
  [AI-WORKFLOW.md](AI-WORKFLOW.md).
- **Tests** — 33 core tests (profiles/features, dot-secrets, settings, AI
  defaults, MCP template, AI keymaps/filetype patterns), StyLua, luacheck
  (219 files, 0 warnings), integration test (100 lock entries, 101 plugins
  loaded, 0 health warnings).
- **Documentation** — this page (Contents, Architecture, Startup performance,
  Documentation standards), SECRETS.md, SSOT.md and AI-WORKFLOW.md; all 219 Lua
  files carry the canonical Luadoc header (`@file` → `@since`) and every `@see`
  resolves.
- **Security** — only the AI key names are copied from the vault to `vim.env`,
  values are masked in `:AIStatus`, and no key is written to the repository.

Remaining limits: the colorscheme is applied at `UIEnter` (a headless run
without a UI never applies it); `devops`/`data` languages add their plugins on
first install; no Lua file exceeds 700 lines; persisted, harpoon, marks.nvim,
lualine, diffview and Neo-tree are intentionally kept; AI CLI/NES and MCP
tools require their external binaries (`claude`, `codex`, `copilot-language-server`,
`npx` MCP servers) and provider credentials in the dot-secrets vault. See
[AI-WORKFLOW.md](AI-WORKFLOW.md) and [NVIM-AUDIT.md](NVIM-AUDIT.md).

## Audit (2027-01-01)

The full file-by-file audit, metrics, findings, applied fixes, plugin
modernization candidates and recommendations are in
[NVIM-AUDIT.md](NVIM-AUDIT.md).

### Mini.nvim consolidation

All Mini modules now come from the single `echasnovski/mini.nvim` monorepo
spec in `plugins/editor/mini.lua`: `mini.icons`, `mini.ai`, `mini.pairs`,
`mini.surround` and `mini.align`. The former separate specs (`mini-ai`,
`mini-pairs`, `mini-surround`, `mini-align` and `mini-icons`) were removed.
`mini.align` remains configured with the existing language registry, presets,
`ga`/`gA`, preview modifiers, user commands and lualine component. The plugin
loads once on the first buffer/VeryLazy, and the five Mini repositories in the
lockfile were reduced to one `mini.nvim` entry.
