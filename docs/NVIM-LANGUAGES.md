<!--
@file        docs/NVIM-LANGUAGES.md
@description Language-by-language LSP and formatting verification for the 59
              Neovim language modules, including host prerequisites.
@author      ca971
@license     MIT
@since       2027-01-01
@see         docs/NVIM.md, docs/NVIM-AUDIT.md, docs/AI-WORKFLOW.md
-->

# Neovim language LSP and formatting verification

This matrix was checked on 2027-01-01 with all 59 `lua/langs/*.lua` modules
enabled, real non-empty source files, and a clean XDG state/cache. For each
language the test checked:

1. `vim.lsp.get_clients({ bufnr = 0 })` after opening the sample.
2. `conform.list_formatters_for_buffer(0)` and the availability reported by
   `conform.get_formatter_info()`.
3. `conform.format({ async = false, lsp_format = "fallback" })` and whether
   the buffer actually changed.

A formatter reported as **OK** changed the unformatted sample. **Prerequisite**
means the configuration is present and valid, but the named external binary,
runtime or project dependency is absent on the test machine. **By design**
means the language has no standard LSP or formatter and the module intentionally
does not configure one.

## Matrix

| Language | LSP | Formatting | Notes |
| --- | --- | --- | --- |
| Angular | OK (`angularls`) | OK (`prettier`) | Angular template root detection verified. |
| Ansible | OK (`ansiblels`) | OK (`prettier`) | YAML/Ansible formatting verified. |
| Astro | OK (`astro`, `emmet_language_server`) | OK (`prettier`) | `astro-ls` requires a TypeScript SDK; the module resolves project, global and Mason SDKs. Prettier needs `prettier-plugin-astro` in the project. |
| C | OK (`clangd`) | OK (`clang-format`) | |
| Clojure | OK (`clojure_lsp`) | OK (LSP fallback) | `clojure-lsp` embeds cljfmt; no Conform CLI formatter is configured. |
| CMake | Prerequisite (`cmake-language-server`) | OK (`cmake_format`) | Mason registry does not provide `cmake-language-server`. `cmakelang` needed a Python 3.14 venv because 0.6.13 is incompatible with Python 3.15 `re.Scanner`. |
| C++ | OK (`clangd`) | OK (`clang-format`) | |
| CSS | OK (`cssls`, `emmet_language_server`) | OK (`prettier`) | |
| CSV | By design | By design | No standard LSP/formatter. Row filter moved to `<leader>lC`; `<leader>lf` now uses the generic formatter fallback and reports that none is configured. |
| Dart | Prerequisite (`dart`, `flutter`) | Prerequisite (`dart_format`) | `flutter-tools` manages `dartls`; the Dart SDK is not installed. |
| Docker | OK (`dockerls`) | Optional (`dockerfmt`) | No formatter by default. `dockerfmt` is registered when installed; it is not in the Mason registry. |
| .NET | Prerequisite (`dotnet`, OmniSharp) | Prerequisite (`dotnet-csharpier`) | Server and formatter are conditional on the .NET CLI. |
| Elixir | OK (`elixirls`) | OK (`mix`) | ElixirLS was compiled on first launch; `mix format` works through Conform and the manual keymap. |
| Elm | OK (`elmls`) | OK (`elm_format`) | |
| Ember | OK (`ember`) | OK (`prettier`) | Shared Prettier override adds `--parser glimmer` for Handlebars. |
| Erlang | Prerequisite (`rebar3`, `erlangls`) | Prerequisite (`erlfmt`) | Both are conditional on `rebar3`/`erlfmt`. |
| Fish | OK (`fish_lsp`) | OK (`fish_indent`) | |
| Git | By design | By design | No LSP/formatter. Rebase `fixup` moved from `<leader>lf` to `<leader>lF`. |
| Gleam | Prerequisite (`gleam`) | Prerequisite (`gleam`) | LSP starts with `gleam lsp`; formatter is conditional on the Gleam CLI. |
| Go | OK (`gopls`) | OK (`goimports`, `gofumpt`) | Fill-struct action moved from `<leader>lf` to `<leader>lF`. |
| Haskell | Prerequisite (`ghc`, HLS) | Prerequisite (`fourmolu`/`ormolu`) | HLS and formatters are conditional on the Haskell toolchain. |
| Helm | OK (`helm_ls`) | By design | Templates mix YAML and Go templating; no formatter is configured. |
| HTML | OK (`html`, `emmet_language_server`, `angularls`) | OK (`prettier`) | |
| Java | Prerequisite (`jdtls` + JDK 21) | OK (`google-java-format`) | The missing `jdtls.start_or_attach` configuration was added. jdtls now starts and reaches the Java runtime check; the test host has no JDK. The remaining `java_spotbugs_post` E216 is upstream Neovim noise. |
| JavaScript | OK (`vtsls`, `ember`, `vue_ls`) | OK (`prettier`) | `vtsls` filetypes were merged with TypeScript's list; previously the later override removed JavaScript. |
| JSON | OK (`jsonls`) | OK (`prettier`) | Fold toggle moved to `<leader>lz`; `<leader>lf` formats. |
| Julia | Prerequisite (`julia`) | Prerequisite (`JuliaFormatter`) | `julials` is configured but Julia is absent; formatting is CLI/package based, not Conform. |
| Kotlin | Prerequisite (`kotlin-language-server` + JDK) | Prerequisite (`ktlint` + JDK) | Mason packages are installed; the test host has no Java runtime. |
| Lean | Prerequisite (`lean`, `lake`) | By design | `lean.nvim` is configured; no separate formatter. |
| Lua | OK (`lua_ls`) | OK (`stylua`) | |
| Markdown | OK (`marksman` after first install/restart) | OK (`prettier`, `markdownlint-cli2`) | `marksman` is not in the Mason registry. `markdown-toc` is registered only when the executable is installed, so `:ConformInfo` stays clean on a fresh machine. Markdown Prettier options are composed in the shared Prettier override. |
| Nix | Prerequisite (`nil`) | OK (`nixpkgs_fmt`) | `nil_ls` is configured when `nix` exists; the `nil` binary is absent. |
| Nushell | OK (`nushell`) | OK (treesitter reindent) | No `nufmt` installed. `<leader>lf` was fixed to use `list_formatters_for_buffer`; it now falls back to reindent instead of silently doing nothing. |
| OCaml | Prerequisite (`opam`, `ocamllsp`) | Prerequisite (`ocamlformat`) | Both are conditional on the OCaml toolchain. |
| PHP | OK (`intelephense`, `emmet_language_server`) | OK (LSP fallback) | `pint` and `php-cs-fixer` are not installed; LSP formatting changed the sample. |
| Prisma | OK (`prismals`) | Partial (Prisma CLI) | `prismals` has no formatting result. `<leader>lf` now tries `prisma format --schema` and falls back to `prisma contract format` for Prisma 8 projects. Prisma 8 requires `prisma.config.ts`; a standalone schema cannot be formatted by the CLI. |
| Python | OK (`basedpyright`, `ruff`) | OK (`ruff_organize_imports`, `ruff_format`) | |
| R | Prerequisite (`R`) | Prerequisite (`styler`) | Both conditional on R; `styler` is an R package. |
| Rego | Prerequisite (`regols`, `opa`) | Prerequisite (`opa_fmt`) | Conditional on the OPA/regols binaries. |
| Ruby | OK (`ruby_lsp`) | OK (`rubocop`) | Fixed `~/.bundle/config` YAML parsing by removing the document marker that Bundler 4.1.0 misparses after a header comment. Ruby LSP requires a `Gemfile.lock`. |
| Rust | OK (`rust-analyzer`) | OK (`rustfmt`) | Installed the missing `rust-analyzer` rustup component for the active toolchain. |
| Scala | Prerequisite (`metals`) | Prerequisite (`scalafmt`) | Metals is managed by `nvim-metals`; Conform registers `scalafmt` when present. |
| Shell | OK (`bashls`) | OK (`shfmt`) | |
| Solidity | Prerequisite (`nomicfoundation-solidity-ls`) | OK (`prettier` + project plugin) | LSP is conditional on the Solidity language server. Prettier needs `prettier-plugin-solidity` in the project. Flatten moved from `<leader>lf` to `<leader>lF`. |
| SQL | OK (`sqls`) | OK (`sql_formatter`) | |
| Svelte | OK (`svelte`, `emmet_language_server`) | OK (`prettier` + project plugin) | Prettier needs `prettier-plugin-svelte` in the project. |
| Tailwind | OK with project config (`tailwindcss`) | OK (`prettier`) | Server attaches when a Tailwind project is detected; it needs the project's `tailwindcss` package. |
| Terraform | OK (`terraformls`) | OK (`terraform_fmt`) | |
| TeX | OK (`texlab`) | OK (`latexindent`) | Remaining VimTeX E488 is upstream noise when `latexmk` is missing. |
| Thrift | By design | By design | No LSP/formatter is configured. |
| TOML | OK (`tombi`) | OK (`tombi`) | Fold toggle moved to `<leader>lz`; `<leader>lf` formats. |
| Twig | By design | OK (`djlint`) | No LSP; djlint formats Twig templates. |
| TypeScript | OK (`vtsls`, `angularls`, `ember`, `vue_ls`) | OK (`prettier`) | `vtsls` filetypes now include JavaScript and TypeScript. |
| Vimscript | OK (`vimls`) | By design | No standard formatter is configured. |
| Vue | OK (`vue_ls`, `emmet_language_server`) | OK (`prettier`) | |
| XML | OK (`lemminx`) | OK (`xmllint`) | Fold toggle moved to `<leader>lz`; `<leader>lf` formats. |
| YAML | OK (`yamlls`) | OK (`prettier`) | Fold toggle moved to `<leader>lz`; `<leader>lf` formats. |
| Zig | OK (`zls`) | OK (LSP fallback) | `zigfmt` is configured but `zig` is absent; zls formatted the sample. |
| Zsh | By design | OK (`beautysh`) | No LSP. Beautysh is registered when installed; `<leader>lf` falls back to keyword reindent if unavailable. |

## Fixes made during this verification

- Added the missing `jdtls.start_or_attach()` setup, root markers, stable
  per-project workspace and Java settings in `langs/java.lua`.
- Resolved the Astro TypeScript SDK from the project, global npm root or the
  Mason package (including an executable-relative fallback), rejecting
  TypeScript 7+ that lacks `tsserverlibrary.js`.
- Merged the `vtsls` filetype lists so JavaScript and TypeScript both attach.
- Added Conform integration for Elixir (`mix`), Dart (`dart_format`), Scala
  (`scalafmt`), R (`styler`), Nushell (`nufmt` when present), Docker
  (`dockerfmt` when present) and Zsh (`beautysh`).
- Composed the Prettier overrides in one place: Markdown prose options,
  Handlebars Glimmer parser and project-local Astro/Svelte/Solidity plugins
  no longer clobber each other.
- Moved non-format actions off `<leader>lf`: JSON/YAML/TOML/XML folds to
  `<leader>lz`; Go fill-struct, Solidity flatten, Dart Flutter palette and Git
  rebase fixup to `<leader>lF`; CSV row filter to `<leader>lC`. `<leader>lf`
  now reaches the generic formatter fallback everywhere.
- Fixed Nushell's formatter detection to query the current buffer and fall
  back to treesitter reindent.
- Removed the leading `---` from `home/dot_bundle/config`; Bundler 4.1.0's
  YAML serializer returns the string `"---"` for a document marker preceded by
  comments, which broke Ruby LSP and `bundle` commands.

## Host prerequisites not installed in the QA environment

The configuration is correct for these tools, but this machine does not have
the runtime or binary: JDK 21 (Java/Kotlin), Dart/Flutter, .NET/OmniSharp,
GHC/HLS, Julia, Lean, OCaml/opam, R, OPA/regols, Metals/scalafmt, Gleam,
`rebar3`/`erlfmt`, `nomicfoundation-solidity-ls`, `marksman`,
`cmake-language-server`, `nil`, and the CLI packages `pint`, `php-cs-fixer`,
`markdown-toc` and `zig`. Install them with the project's normal package
manager or the tool's installer; Mason does not provide several of them.
`markdown-toc` is optional and becomes active automatically once installed.
`astro-ls`, Svelte and Solidity formatting also require their Prettier plugins
in each project's `node_modules`.

## Filetype-scoped tool-loading test (2027-01-01)

This test used a temporary copy of the configuration with all 59 language
modules enabled and the freshly installed plugin tree. It opened every sample
once and recorded:

- the plugins loaded by lazy.nvim;
- the LSP clients attached to the buffer;
- the exact Mason tools requested by the lazy installer. Mason's registry was
  stubbed for this check so the test could inspect requests without
  downloading anything.

Result: **59/59 filetypes requested exactly the Mason tools for their mapped
language(s)**, with zero mismatches against `NvimConfig.state.lang_tools`.
No filetype requested another language's tools. Modules whose tools are
conditional on a missing runtime or that have no Mason-managed tools correctly
requested an empty set (for example CMake, Dart, .NET, Erlang, Gleam, Haskell,
Helm, Lean, Nix, Nushell, OCaml, PHP, R, Rego, Scala, Solidity, Thrift, Zsh).

The plugins loaded on the first file are shared engines (`nvim-lspconfig`,
Mason, `nvim-lint`, blink.cmp, treesitter, Snacks, etc.). Language-specific
plugins were only loaded for matching filetypes, for example:

| Filetype | Language-specific plugins loaded |
| --- | --- |
| Python | `nvim-dap-python`, `venv-selector.nvim` (plus shared DAP) |
| Lua | `lazydev.nvim`, `one-small-step-for-vimkind` (plus shared DAP) |
| Rust | `rustaceanvim` (plus shared DAP) |
| Go | `nvim-dap-go` (plus shared DAP) |
| Java | `nvim-jdtls` (plus shared DAP) |
| C / C++ | `clangd_extensions.nvim` |
| Markdown | `render-markdown.nvim`, `mkdnflow.nvim`, `follow-md-links.nvim`, `img-clip.nvim`, `nvim-toc`, `vim-table-mode` |
| CSV | `rainbow_csv` |
| SQL | `vim-dadbod-completion` |

The fresh-install lazy Mason check also verified Python (`basedpyright`,
`debugpy`, `ruff`) and YAML (`prettier`, `yaml-language-server`, `yamllint`).
After a lazy install finishes, the LSP FileType callback is replayed so the
newly installed server attaches without reopening the file.

## Enabled-language verification (2027-01-01)

The default `languages.enabled` list was expanded, in sorted order, to:
`c`, `css`, `csv`, `git`, `go`, `html`, `javascript`, `json`, `lua`,
`markdown`, `nix`, `python`, `rust`, `sh`, `sql`, `tailwind`, `toml`,
`typescript`, `vim`, `yaml`, `zsh`.

Each language was opened on a real sample and checked with the same commands as
CSS (`is_language_enabled`, `vim.lsp.get_clients`, `:ConformInfo`-equivalent
formatter availability, and `lint.linters_by_ft`). Results:

| Language | LSP attached | Formatter(s) available | Linter(s) configured |
| --- | --- | --- | --- |
| C | `clangd` | `clang-format` | `cppcheck` |
| CSS | `cssls`, `emmet_language_server` | `prettier` | `stylelint` |
| CSV | — (by design) | — | — |
| Git | — (by design) | — | — |
| Go | `gopls` | `goimports`, `gofumpt` | `golangcilint` |
| HTML | `html`, `emmet_language_server` | `prettier` | `htmlhint` |
| JavaScript | `vtsls` | `prettier` | `eslint_d` |
| JSON | `jsonls` | `prettier` | — |
| Lua | `lua_ls` | `stylua` | `selene` |
| Markdown | `marksman` prerequisite | `prettier`, `markdownlint-cli2` | `markdownlint-cli2` |
| Nix | `nil_ls` | `nixpkgs_fmt` | `statix` |
| Python | `basedpyright`, `ruff` | `ruff_organize_imports`, `ruff_format` | `ruff` |
| Rust | `rust-analyzer` | `rustfmt` | — |
| Shell | `bashls` | `shfmt` | `shellcheck` |
| SQL | `sqls` | `sql_formatter` | `sqlfluff` |
| Tailwind | `tailwindcss` (project fixture), `html`, `emmet_language_server` | `prettier` | `htmlhint` |
| TOML | `tombi` | `tombi` | — |
| TypeScript | `vtsls` | `prettier` | `eslint_d` |
| Vimscript | `vimls` | — (by design) | `vint` |
| YAML | `yamlls` | `prettier` | `yamllint` |
| Zsh | — (by design) | — (by design) | — |

The Markdown LSP remains a host prerequisite (`marksman` is not installed).
Nix required adding `nil` and `nixpkgs-fmt` to the Mason tool list; both are
now lazily installed and `nil_ls` attaches after installation. JSON, Shell and
Vimscript LSPs attach after their Mason packages finish installing.

## Remaining 38 languages after enabling all 59 (2027-01-01)

With the complete 59-language list enabled, the previously untested modules
were opened on real samples. Results:

| Language | LSP | Formatters | Linters |
| --- | --- | --- | --- |
| Angular | `angularls` | `prettier` | `eslint_d` |
| Ansible | `ansiblels` | `prettier` | `ansible_lint` |
| Astro | `astro`, `emmet_language_server` | `prettier` | `eslint_d` |
| Clojure | `clojure_lsp` | LSP fallback | `clj-kondo` |
| CMake | prerequisite (`cmake-language-server`) | prerequisite (`cmake_format`) | `cmakelint` |
| C++ | `clangd` | `clang-format` | `cppcheck` |
| Dart | prerequisite (Dart/Flutter SDK) | prerequisite | — |
| Docker | `dockerls` | — (by design) | `hadolint` |
| .NET | prerequisite (.NET/OmniSharp) | prerequisite | — |
| Elixir | `elixirls` | `mix` | — |
| Elm | `elmls` | `elm_format` | — |
| Ember | `ember` | `prettier` | — |
| Erlang | prerequisite (`rebar3`/ErlangLS) | prerequisite (`erlfmt`) | — |
| Fish | `fish_lsp` | `fish_indent` | `fish` |
| Gleam | prerequisite (`gleam`) | prerequisite (`gleam`) | — |
| Haskell | prerequisite (GHC/HLS) | prerequisite | — |
| Helm | `helm_ls` | — (by design) | — |
| Java | prerequisite (JDK 21; jdtls not installed) | `google-java-format` | `checkstyle` |
| Julia | prerequisite (Julia runtime; `julia-lsp` package installed) | prerequisite | — |
| Kotlin | prerequisite (JDK 21) | `ktlint` (requires JDK) | `ktlint` |
| Lean | prerequisite (`lean`/`lake`) | — | — |
| Nushell | `nushell` | — (fallback reindent) | — |
| OCaml | prerequisite (`opam`/`ocamllsp`) | prerequisite (`ocamlformat`) | — |
| PHP | `intelephense`, `emmet_language_server` | prerequisite (`pint`, `php-cs-fixer`) | `phpstan` |
| Prisma | `prismals` | — (CLI/project dependent) | — |
| R | prerequisite (`R`) | prerequisite (`styler`) | — |
| Rego | prerequisite (`opa`/`regols`) | prerequisite (`opa_fmt`) | — |
| Ruby | `ruby_lsp` | `rubocop` | `rubocop` |
| Scala | prerequisite (Metals) | prerequisite (`scalafmt`) | — |
| Solidity | prerequisite (`nomicfoundation-solidity-ls`) | `prettier` (project plugin) | — |
| Svelte | `svelte`, `emmet_language_server` | `prettier` | `eslint_d` |
| Terraform | `terraformls` | `terraform_fmt` | `tflint` |
| TeX | `texlab` | `latexindent` | `chktex` |
| Thrift | — (by design) | — | — |
| Twig | — (no LSP) | `djlint` | `djlint` |
| Vue | `vue_ls`, `emmet_language_server` | `prettier` | `eslint_d` |
| XML | `lemminx` | `xmllint` | — |
| Zig | `zls` | `zigfmt` prerequisite (`zig` missing; zls fallback) | — |

Notes:

- `helm-ls`, `marksman`, `intelephense` and `php-debug-adapter` were added to
  the lazy Mason tool lists. Helm and PHP LSPs attached after installation.
  Markdown's `marksman` attaches on the next start after its first install.
- `jdtls` was declared for Java but Mason installation did not complete in the
  test; the machine also has no JDK. Java/Kotlin LSPs and Kotlin formatting
  remain host prerequisites.
- `cmake_format` was unavailable (`cmake-format` not found), `zigfmt` needs the
  Zig compiler, and PHP CLI formatters need Composer-installed tools.
- CSV, Git, Thrift and Zsh have no LSP/formatter by design; Markdown, Java,
  Kotlin, etc. remain functional for the tools installed above.
