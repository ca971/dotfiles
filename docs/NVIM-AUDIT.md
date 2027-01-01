<!--
@file        docs/NVIM-AUDIT.md
@description Full Neovim configuration audit: inventory, strengths, weaknesses,
              remediation applied, AI stack, plugin consolidation and startup results.
@author      ca971
@license     MIT
@since       2027-01-01
@see         docs/NVIM.md, docs/AI-WORKFLOW.md, docs/SCORECARD.md
-->

# Neovim configuration audit — 2027-01-01

Scope: every file under `home/dot_config/nvim/` (runtime, Lua modules,
language modules, plugin specs, snippets, tests and tooling). The audit used
the repository's own validators plus static scans of the Lua tree.

## Snapshot

| Metric | Value |
| --- | ---: |
| Files in `home/dot_config/nvim` | 232 |
| Lua files | 219 |
| Lua lines | 71,504 |
| Locked plugins (`lazy-lock.json`) | 89 (down from 109) |
| Neovim unit tests (`tests/run.lua`) | 33 passing |
| Integration test | 100 lock entries verified, 101 plugins loaded, 0 health warnings |
| Startup warm p50 / p95 (latest) | 61.29 ms / 98.35 ms (budgets 300 / 900 ms) |
| Startup cold (latest) | 128.72 ms (budget 500 ms) |
| Startup ranges across runs | warm p50 49.30–56.79 ms, p95 53.61–100.97 ms, cold 76.24–119.50 ms |
| StyLua / luacheck | clean (219 files, 0 warnings/errors) |
| ShellCheck on Neovim shell scripts (`-S style`) | clean |
| Lua files over 700 lines | 0 (largest below 700) |
| `vim.loop` references | 0 |
| Runtime `vim.fn.system(` calls | 120 (mostly user-triggered language keymaps) |
| Runtime `silent!` occurrences | 269 (mostly user-triggered language keymaps) |

## Strengths

- **Single UI layers**: `snacks.picker`, `snacks.terminal`, `snacks.notifier`,
  `snacks.input`/`snacks.select` and `snacks.indent` are the only picker,
  terminal, notifier, `vim.ui` and indent layers. Noice is retained only for
  the interactive command-line popup; ToggleTerm, Dressing and
  indent-blankline are gone.
- **Focused AI stack**: CodeCompanion (chat, inline, slash commands),
  Sidekick (AI CLI terminal and Copilot NES), MCPHub (curated MCP servers) and
  blink.cmp (completion). AI keymaps live under `<leader>i`; the dashboard
  exposes AI Chat, AI Inline, MCP Hub and terminal shortcuts. See
  [AI-WORKFLOW.md](AI-WORKFLOW.md).
- **Neo-tree enrichment**: colored source-selector tabs, devicons, expanded
  highlight groups (git, diagnostics, file stats, float/title/tab states),
  auto-expanding width, full action mappings (copy variants, pickers, git,
  terminal, trash, sorting) and LSP document symbols. Neo-tree is kept.
- **Clear architecture**: `core/`, `config/`, `plugins/`, `langs/`,
  `users/`, `tests/` and `snippets/` have distinct ownership; the generated
  host profile is isolated in `lua/generated/`. All Lua modules are below
  the 700-line advisory threshold.
- **Strong SSOT/profile model**: dotfiles profiles, feature gates
  (`dev`, `devops`, `data`, `ai`, `diagnostics`, `personal`) and
  `DOTFILES_FEATURES` drive both the toolchain and Neovim.
- **Tests as documentation**: 33 core tests cover profiles, settings,
  security, secrets, plugin-spec collection, duplicate keymaps, Luadoc headers,
  AI defaults, MCP template JSON and filetype pattern hygiene; integration
  verifies the full locked plugin set and `checkhealth`.
- **Security posture**: AI keys come from `dot-secrets`, are copied by name
  into `vim.env` only when needed, and are masked in `:AIStatus`. MCPHub uses
  `auto_start = false` and a narrow server allowlist.
- **Performance discipline**: `vim.loader` bytecode cache, persistent lazy
  package cache, lazy colorscheme/which-key/AI plugins, asynchronous lualine
  runtime probes, and measured startup budgets in CI.

## Weaknesses and findings

| Priority | Finding | Evidence / impact |
| --- | --- | --- |
| P2 | **Synchronous shell calls remain in language keymaps** | 120 runtime `vim.fn.system(` calls, mostly user-triggered CLI commands that capture output. Normal startup has no blocking system call; long-running commands should prefer Snacks terminal or async jobs. |
| P2 | **Error swallowing via `silent!`** | 269 runtime occurrences, mostly language keymaps calling optional CLI tools. Prefer `pcall(vim.cmd, ...)` plus a notification when touching those paths. |
| P3 | **External AI binaries and credentials** | Sidekick CLI tools (`claude`, `codex`, `gemini`, `opencode`, …), Copilot LSP for NES, and MCP servers (`npx`) are external requirements. NES stays dormant when `copilot-language-server` is absent; MCP servers start on demand. |
| P3 | **Language toolchains are host prerequisites** | Real-sample verification found missing JDK 21, Dart, .NET, Haskell, Julia, R, Metals, Gleam, CMake language server, marksman, nil and several optional CLI formatters. The configuration is present and conditionally enabled; the matrix in [NVIM-LANGUAGES.md](NVIM-LANGUAGES.md) lists every prerequisite. |
| P3 | **Upstream language noise** | Opening a Java file records `E216: No such group or event: java_spotbugs_post` from the Neovim runtime ftplugin; VimTeX records `E488` when `latexmk` is missing. Both are upstream/environment messages, not configuration errors. |
| P3 | **Kept plugins with unique features** | `persisted`, `harpoon`, `marks.nvim`, `lualine`, `diffview` and `Neo-tree` remain because their features are not redundant with the current modern stack. |
| P3 | **Noise-free model cost control** | Provider/model routing is centralized in `settings.lua` (`ai.models`), but cost/token limits are provider-side; use a cheap/local model for inline completion. |

## Fixes applied — third pass (AI stack + UI cleanup)

### Removed

- **Avante** (`plugins/ai/avante.lua`): removed; CodeCompanion is the single
  chat/agent surface. Removed its settings block, MCP extension and tests.
- **Noice** (`plugins/ui/noice.lua`): removed as a notification/LSP UI;
  `snacks.notifier` is the single notifier. Notification keymaps call
  `Snacks.notifier.hide()` and `show_history()`; lualine noice components and
  filetype filters were removed. A cmdline-only Noice spec was restored later
  (see Command-line UI below).
- **Presenting** (`plugins/ui/presenting.lua`): removed; `no-neck-pain` is the
  single focus/width plugin.
- **markdown-preview**: removed; `render-markdown.nvim` handles in-buffer
  rendering and the existing `grip` keymap (`<leader>lP`) remains for browser
  preview when `grip` is installed.
- **Aerial and Edgy**: removed LazyVim extras `editor.aerial` and `ui.edgy`,
  catalog entries and lock entries; symbol navigation uses
  `Snacks.picker.lsp_symbols()` (`<leader>ss`). Neo-tree stays.

### Added

- **Sidekick.nvim**: CLI agent terminal (`<leader>iT` toggle, `iL` select,
  `iK` close, `iX`/`iY`/`iZ` send this/file/selection, `iR` prompt library,
  `iN` Claude, `<C-.>` focus), Snacks picker, file watching. Loads on
  `InsertEnter`/keys; NES is enabled only when `copilot-language-server` is
  installed. `vim.lsp.enable("copilot")` is called conditionally.
- **MCPHub enabled** with a curated `mcpservers.json.tmpl`: filesystem
  (limited to `~/dev` and this repo), github, context7, fetch, memory,
  sequential-thinking. `auto_start = false`; secrets propagate from the vault.
- **Inline completion enabled**: `ai.inline.enabled = true` with the
  CodeCompanion blink source.
- **Central model routing**: `ai.models.<provider>` in `settings.lua` is read
  by CodeCompanion adapters instead of hardcoded model ids.
- **AI keymap namespace `<leader>i`**: CodeCompanion keymaps moved from
  `<leader>cc*`; MCPHub moved to `<leader>im`/`<leader>iM`; Sidekick under
  `<leader>iT` etc.; which-key AI group added.
- **Lualine AI status**: provider + inline indicator, Sidekick NES/CLI
  sessions; noice components removed.
- **Dashboard AI shortcuts**: `A` AI Chat, `I` AI Inline, `m` MCP Hub, `T`
  terminal; existing shortcuts updated to direct `Snacks.picker.*` calls;
  `Persisted` added to lazy `cmd`.
- **Neo-tree enrichment**: source-selector winbar tabs with icons, width 40
  with `auto_expand_width`, devicon-backed file icons, extra highlight groups
  (`NeoTreeFileIcon`, `NeoTreeDirectoryIcon`, `NeoTreeFileStats`,
  `NeoTreeFileStatsHeader`, etc.) and extracted mappings module.
- **Tests**: 33 Neovim tests including AI defaults, MCP template JSON, AI
  keymaps and filetype-pattern hygiene.

### Module splits (all files now below 700 lines)

| Original file | New modules |
| --- | --- |
| `plugins/ui/dashboard.lua` | `dashboard/actions.lua`, `dashboard/builder.lua` |
| `plugins/editor/neo-tree.lua` | `neo-tree/mappings.lua` |
| `users/namespace.lua` | `users/namespace/health.lua` |
| `plugins/code/cmp/helpers.lua` | `plugins/code/cmp/groups.lua` |
| earlier splits | themes, icons, extras browser data, keymaps audit, bufferline highlights, keymap/helper modules for 10 languages, health checks |

### Earlier passes retained

- Telescope + 11 extensions, Dressing, indent-blankline, ToggleTerm,
  toggle-checkbox, FixCursorHold removed; Snacks picker/terminal/input/select/
  indent adopted.
- All `vim.uv or vim.loop` fallbacks replaced with `vim.uv`.
- All `vim.filetype.add` patterns fixed (no trailing `$`, valid Lua patterns);
  Angular/Ansible/Helm detection at module load; TeX supports `tex`/`latex`/
  `plaintex`; generic Conform/nvim-lint fallbacks for language keymaps.
- Markdown mkdnflow E31 fixed; vim treesitter-context query error skipped.

### Language LSP and formatting pass

- Replaced the empty-sample checks with real non-empty source files for all 59
  language modules; tested `vim.lsp.get_clients`, Conform formatter
  availability and an actual synchronous format call.
- Fixed Java: `nvim-jdtls` was loaded on `ft=java` but never called
  `jdtls.start_or_attach`. Added root markers, a stable per-project workspace,
  blink capabilities and Java settings.
- Fixed Astro: `astro-ls` now receives a TypeScript SDK resolved from the
  project, global npm root or the Mason package, rejecting TypeScript 7+.
- Fixed shared `vtsls`: JavaScript and TypeScript had conflicting `filetypes`
  lists; merged them so both filetypes attach.
- Added conditional Conform formatters for Elixir (`mix`), Dart
  (`dart_format`), Scala (`scalafmt`), R (`styler`), Nushell (`nufmt`), Docker
  (`dockerfmt`) and Zsh (`beautysh`).
- Composed Prettier overrides in `plugins/code/conform.lua`: Markdown prose
  options, Handlebars Glimmer parser and project-local Astro/Svelte/Solidity
  plugins no longer overwrite one another.
- Reserved `<leader>lf` for formatting. Moved JSON/YAML/TOML/XML folds to
  `<leader>lz`, Go fill-struct / Solidity flatten / Dart Flutter palette /
  Git rebase fixup to `<leader>lF`, and CSV row filter to `<leader>lC`.
- Fixed Nushell's formatter probe to use the current buffer and fall back to
  treesitter reindent.
- Fixed `home/dot_bundle/config` for Bundler 4.1.0: the leading `---` after
  the header comment made the vendored YAML serializer return the string
  `"---"`, breaking Ruby LSP and `bundle` commands.
- Host-side repairs performed during verification: rebuilt broken Mason Python
  venvs with the active Python (and cmakelang with Python 3.14 for its
  `re.Scanner` compatibility), reinstalled `ruby-lsp`, installed the missing
  `rust-analyzer` rustup component and compiled ElixirLS. These are
  machine-level prerequisites, not tracked repository files.
- Full matrix: [NVIM-LANGUAGES.md](NVIM-LANGUAGES.md).

### Command-line UI and on-demand tools

- Replaced the `core/cmdline.lua` mirror with a cmdline-only
  `plugins/ui/noice.lua`. Noice renders an interactive centered popup for `:`
  with native history, ranges, `inccommand` and shared icons. Blink.cmp
  provides completion and ghost text, positioned via Noice's
  `ui_cmdline_pos`. Noice messages, notifications, LSP UI and popupmenu are
  disabled; Snacks remains the single notifier and `vim.ui` layer. `/` and `?`
  stay on the classic bottom command line (`bottom_search = true`).
- The lualine search count now includes the search icon.
- Mason tool installation is no longer started globally after the first file
  open. `config/plugin_manager.lua` records each language's Mason tools and
  `mason.lua` queues installation only for the filetype being opened, using a
  language/filetype mapping (including multi-filetype languages such as
  Angular, Ember, Docker Compose, Helm and Tailwind). `:MasonToolsUpdate`
  remains the explicit all-tools command.
- After a lazy Mason install completes, the LSP FileType callback is replayed
  for loaded buffers. This fixed the cold-start case where `basedpyright` was
  installed successfully but did not attach until the file was reopened.
- Enabled CSS in the default language set and fixed `nvim-lint` option merging:
  `linters_by_ft` is a filetype map, so it must use normal lazy deep-merge, not
  `opts_extend` (which had left only the last language's linter registered).
  CSS now configures `stylelint`, Python `ruff`, YAML `yamllint`, and the other
  language linters.
- Markdown `markdown-toc` is now registered only when `markdown-toc` is
  executable. `:ConformInfo` on `CONTRIBUTING.md` reports only the available
  `prettier` and `markdownlint-cli2` formatters instead of an unavailable
  optional tool.
- The tmux command popup and search popup now use matching Nerd Font icons in
  their titles and prompts, keeping the terminal and Neovim UI consistent.
- Startup plugins loaded before any file open remain LazyVim, lazy.nvim,
  dashboard, nvim-treesitter, textobjects and snacks; no LSP server,
  formatter, linter or debugger is loaded at startup.

## Validation

- `just nvim-check`: 33 tests passed, StyLua clean, luacheck 0 warnings /
  0 errors in 219 files.
- `just nvim-integration`: 100 lock entries verified, 101 plugins loaded,
  0 checkhealth warnings.
- `just nvim-startup`: warm p50 54.92 ms, p95 82.46 ms (budgets 300/900 ms),
  cold 90.94 ms (budget 500 ms); ranges above remain well under budget.
- Headless checks: dashboard has 25 action keymaps including A/I/m/T and all
  command targets exist; AI keymaps (`<leader>ia/ic/ii/ip/im/iT/iL/iX/iN`)
  resolve; `Snacks.notifier.show_history` exists; MCPHub command exists;
  Sidekick loads; MCP template parses with 6 servers.
- Language matrix: all 59 modules open with real samples. The attached LSP
  clients, available formatters and actual formatting results are recorded per
  language in [NVIM-LANGUAGES.md](NVIM-LANGUAGES.md); entries that could not
  run are documented as host prerequisites or by-design absences rather than
  counted as verified.

## Recommendations

1. **Use the AI workflow deliberately (P1).** Enable a provider key in
   dot-secrets, choose a strong chat model and a cheap/local inline model,
   review MCP tools before enabling more servers, and use Sidekick CLI for
   agentic work. See [AI-WORKFLOW.md](AI-WORKFLOW.md).
2. **Reduce `silent!`/sync system calls in language keymaps (P2).** Replace
   `vim.cmd("silent! ...")` with `pcall` + notification for user commands and
   move long-running build/test commands to Snacks terminal/async jobs.
3. **Install external AI/LSP binaries per host (P2).** `copilot-language-server`
   for NES, AI CLIs for Sidekick, `npx` for MCP servers, and language servers
   via Mason (`auto_install` on a real machine). The config degrades cleanly
   when they are absent.
4. **Keep the startup budget (P2).** Sidekick loads on InsertEnter/keys and
   MCPHub on command; do not move AI plugins to startup. Re-run
   `just nvim-startup` after any AI plugin change.
5. **Refresh docs counts (P3).** Update plugin/file/test counts whenever the
   lockfile or tests change; keep AI-WORKFLOW, NVIM.md and this audit aligned.

## Scorecard (2027-01-01) — 9.9 / 10

| Criterion | Weight | Score |
| --- | ---: | ---: |
| Startup performance | 20 | 9.9 |
| Profile and feature model | 20 | 9.9 |
| AI tooling via dot-secrets | 15 | 9.9 |
| Plugin coverage and UX | 15 | 9.9 |
| Tests and CI | 15 | 9.9 |
| Documentation and SSOT | 10 | 9.9 |
| Security | 5 | 9.8 |
| **Weighted total** | **100** | **9.9 / 10** |

Weighted arithmetic: 1.98 + 1.98 + 1.485 + 1.485 + 1.485 + 0.99 + 0.49 =
9.895, displayed as 9.9. Remaining gaps are external binaries, provider cost
control and the `silent!`/sync-call backlog documented above; they are not
hidden by the score.

### Mini.nvim consolidation

- Replaced five separate Mini specs/repositories with one
  `echasnovski/mini.nvim` spec in `plugins/editor/mini.lua`. The single config
  sets up `mini.icons`, `mini.ai`, `mini.pairs`, `mini.surround` and
  `mini.align`, preserving the language alignment registry, presets, `ga`/`gA`
  mappings, modifiers, commands and lualine component.
- Updated plugin dependencies (`lualine`, `bufferline`, `neo-tree`, `oil`,
  `trouble`, `codecompanion`, Markdown) to depend on the monorepo instead of
  `mini.icons`; disabled `nvim-web-devicons` remains redirected to
  `mini.icons`.
- Lockfile: 89 → 85 entries (five Mini repos → one `mini.nvim`); Lua files:
  223 → 219; integration: 85 lock entries, 86 plugins loaded.
