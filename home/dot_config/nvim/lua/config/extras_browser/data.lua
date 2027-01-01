---@file lua/config/extras_browser/data.lua
---@description Static LazyVim extras catalog and load-priority data.
---@module "config.extras_browser.data"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see config.extras_browser Interactive extras browser consuming this data

local M = {}

-- PRIORITY MAP
--
-- Defines the load order for LazyVim extras. Lower number = loaded
-- first by lazy.nvim. This is critical because some extras depend
-- on others (e.g., dap.core before dap.nlua, completion engines
-- before coding extras).
--
-- Extras not listed here default to DEFAULT_PRIORITY (500),
-- which places them in the "languages" tier.

---@type table<string, number>
M.priority = {
	-- ── UI framework (window layouts, must come first) ───────── 10-30
	["lazyvim.plugins.extras.ui.alpha"] = 20,
	["lazyvim.plugins.extras.ui.dashboard-nvim"] = 20,
	["lazyvim.plugins.extras.ui.mini-starter"] = 20,
	["lazyvim.plugins.extras.ui.mini-animate"] = 30,
	["lazyvim.plugins.extras.ui.mini-indentscope"] = 30,
	["lazyvim.plugins.extras.ui.treesitter-context"] = 30,
	["lazyvim.plugins.extras.ui.treesitter-rewrite"] = 30,
	["lazyvim.plugins.extras.ui.smear-cursor"] = 35,
	["lazyvim.plugins.extras.ui.neo-scroll"] = 35,

	-- ── Completion engines (before coding extras) ────────────── 50-60
	["lazyvim.plugins.extras.coding.blink"] = 50,
	["lazyvim.plugins.extras.coding.nvim-cmp"] = 50,
	["lazyvim.plugins.extras.coding.luasnip"] = 60,

	-- ── Coding infrastructure ────────────────────────────────── 70-90
	["lazyvim.plugins.extras.coding.copilot"] = 70,
	["lazyvim.plugins.extras.coding.copilot-chat"] = 75,
	["lazyvim.plugins.extras.coding.tabnine"] = 70,
	["lazyvim.plugins.extras.coding.codeium"] = 70,
	["lazyvim.plugins.extras.coding.supermaven"] = 70,
	["lazyvim.plugins.extras.coding.mini-comment"] = 80,
	["lazyvim.plugins.extras.coding.mini-surround"] = 80,
	["lazyvim.plugins.extras.coding.neogen"] = 85,
	["lazyvim.plugins.extras.coding.yanky"] = 90,

	-- ── Core debug / test frameworks ─────────────────────────── 100
	["lazyvim.plugins.extras.dap.core"] = 100,
	["lazyvim.plugins.extras.test.core"] = 100,

	-- ── Editor search/picker infrastructure ──────────────────── 110
	["lazyvim.plugins.extras.editor.fzf"] = 110,

	-- ── Editor extras (some register into edgy panels) ───────── 200
	["lazyvim.plugins.extras.editor.outline"] = 200,
	["lazyvim.plugins.extras.editor.overseer"] = 200,
	["lazyvim.plugins.extras.editor.navic"] = 200,
	["lazyvim.plugins.extras.editor.harpoon2"] = 210,
	["lazyvim.plugins.extras.editor.illuminate"] = 210,
	["lazyvim.plugins.extras.editor.inc-rename"] = 210,
	["lazyvim.plugins.extras.editor.leap"] = 210,
	["lazyvim.plugins.extras.editor.flash"] = 210,
	["lazyvim.plugins.extras.editor.dial"] = 220,
	["lazyvim.plugins.extras.editor.mini-diff"] = 220,
	["lazyvim.plugins.extras.editor.mini-files"] = 220,
	["lazyvim.plugins.extras.editor.mini-move"] = 220,
	["lazyvim.plugins.extras.editor.neo-tree"] = 220,
	["lazyvim.plugins.extras.editor.refactoring"] = 230,

	-- ── Languages (default 500, listed for completeness) ─────── 500
	-- All lang extras use DEFAULT_PRIORITY = 500

	-- ── Formatting / linting (after lang) ────────────────────── 800
	["lazyvim.plugins.extras.formatting.prettier"] = 800,
	["lazyvim.plugins.extras.formatting.biome"] = 800,
	["lazyvim.plugins.extras.formatting.black"] = 800,
	["lazyvim.plugins.extras.linting.eslint"] = 800,

	-- ── DAP language-specific (after dap.core) ───────────────── 900
	["lazyvim.plugins.extras.dap.nlua"] = 900,

	-- ── Util (low priority, no dependencies) ─────────────────── 950
	["lazyvim.plugins.extras.util.chezmoi"] = 950,
	["lazyvim.plugins.extras.util.dot"] = 950,
	["lazyvim.plugins.extras.util.gitui"] = 950,
	["lazyvim.plugins.extras.util.mini-hipatterns"] = 950,
	["lazyvim.plugins.extras.util.octo"] = 950,
	["lazyvim.plugins.extras.util.project"] = 950,
	["lazyvim.plugins.extras.util.rest"] = 950,
	["lazyvim.plugins.extras.util.startuptime"] = 950,
}

--- Default priority for extras not explicitly listed in the PRIORITY table.
--- Places unlisted extras in the "languages" tier (after core infra, before formatting).
---@type number
M.default_priority = 500

-- CATALOG
--
-- Static registry of ALL available LazyVim extras, organized by
-- category. Each entry is a table with { id, name, desc }.
-- This is the single source of truth for what can be toggled.

--stylua: ignore start
---@type table<string, table<integer, { id: string, name: string, desc: string }>>
M.catalog = {
  ["Coding"] = {
    { id = "lazyvim.plugins.extras.coding.blink",         name = "Blink",         desc = "Blink completion engine" },
    { id = "lazyvim.plugins.extras.coding.nvim-cmp",      name = "nvim-cmp",      desc = "Classic completion engine" },
    { id = "lazyvim.plugins.extras.coding.luasnip",       name = "LuaSnip",       desc = "Snippet engine" },
    { id = "lazyvim.plugins.extras.coding.mini-comment",  name = "Mini Comment",  desc = "Comment toggling" },
    { id = "lazyvim.plugins.extras.coding.mini-surround", name = "Mini Surround", desc = "Surround actions (add/delete/replace)" },
    { id = "lazyvim.plugins.extras.coding.neogen",        name = "Neogen",        desc = "Annotation / docstring generator" },
    { id = "lazyvim.plugins.extras.coding.yanky",         name = "Yanky",         desc = "Improved yank/paste with history" },
    { id = "lazyvim.plugins.extras.coding.copilot",       name = "Copilot",       desc = "GitHub Copilot AI completion" },
    { id = "lazyvim.plugins.extras.coding.copilot-chat",  name = "Copilot Chat",  desc = "GitHub Copilot Chat interface" },
    { id = "lazyvim.plugins.extras.coding.tabnine",       name = "TabNine",       desc = "TabNine AI completion" },
    { id = "lazyvim.plugins.extras.coding.codeium",       name = "Codeium",       desc = "Codeium AI completion" },
    { id = "lazyvim.plugins.extras.coding.supermaven",    name = "Supermaven",    desc = "Supermaven AI completion" },
  },
  ["DAP (Debug)"] = {
    { id = "lazyvim.plugins.extras.dap.core", name = "DAP Core", desc = "Debug adapter protocol core" },
    { id = "lazyvim.plugins.extras.dap.nlua", name = "DAP Lua",  desc = "Debug Neovim Lua plugins" },
  },
  ["Editor"] = {
    { id = "lazyvim.plugins.extras.editor.dial",        name = "Dial",        desc = "Increment/decrement values (dates, booleans…)" },
    { id = "lazyvim.plugins.extras.editor.flash",       name = "Flash",       desc = "Navigate with search labels" },
    { id = "lazyvim.plugins.extras.editor.fzf",         name = "FZF",         desc = "FZF-based fuzzy finder" },
    { id = "lazyvim.plugins.extras.editor.harpoon2",    name = "Harpoon 2",   desc = "Quick file mark navigation" },
    { id = "lazyvim.plugins.extras.editor.illuminate",  name = "Illuminate",  desc = "Highlight word under cursor" },
    { id = "lazyvim.plugins.extras.editor.inc-rename",  name = "Inc Rename",  desc = "Incremental LSP rename with preview" },
    { id = "lazyvim.plugins.extras.editor.leap",        name = "Leap",        desc = "Fast 2-character cursor motion" },
    { id = "lazyvim.plugins.extras.editor.mini-diff",   name = "Mini Diff",   desc = "Inline git diff indicators" },
    { id = "lazyvim.plugins.extras.editor.mini-files",  name = "Mini Files",  desc = "Minimal floating file browser" },
    { id = "lazyvim.plugins.extras.editor.mini-move",   name = "Mini Move",   desc = "Move lines/selections with Alt+hjkl" },
    { id = "lazyvim.plugins.extras.editor.navic",       name = "Navic",       desc = "LSP breadcrumb navigation in statusline" },
    { id = "lazyvim.plugins.extras.editor.neo-tree",    name = "Neo-tree",    desc = "File explorer sidebar" },
    { id = "lazyvim.plugins.extras.editor.outline",     name = "Outline",     desc = "Code outline sidebar (symbols)" },
    { id = "lazyvim.plugins.extras.editor.overseer",    name = "Overseer",    desc = "Task runner / job manager" },
    { id = "lazyvim.plugins.extras.editor.refactoring", name = "Refactoring", desc = "Extract/inline refactoring tools" },
  },
  ["Formatting"] = {
    { id = "lazyvim.plugins.extras.formatting.biome",    name = "Biome",    desc = "Biome formatter (JS/TS/JSON)" },
    { id = "lazyvim.plugins.extras.formatting.black",    name = "Black",    desc = "Python Black formatter" },
    { id = "lazyvim.plugins.extras.formatting.prettier", name = "Prettier", desc = "Prettier multi-language formatter" },
  },
  ["Lang"] = {
    { id = "lazyvim.plugins.extras.lang.angular",    name = "Angular",        desc = "Angular framework support" },
    { id = "lazyvim.plugins.extras.lang.ansible",    name = "Ansible",        desc = "Ansible playbook support" },
    { id = "lazyvim.plugins.extras.lang.astro",      name = "Astro",          desc = "Astro framework support" },
    { id = "lazyvim.plugins.extras.lang.clangd",     name = "Clangd (C/C++)", desc = "C/C++ via clangd LSP" },
    { id = "lazyvim.plugins.extras.lang.clojure",    name = "Clojure",        desc = "Clojure language support" },
    { id = "lazyvim.plugins.extras.lang.cmake",      name = "CMake",          desc = "CMake build system support" },
    { id = "lazyvim.plugins.extras.lang.dart",       name = "Dart",           desc = "Dart language support" },
    { id = "lazyvim.plugins.extras.lang.docker",     name = "Docker",         desc = "Dockerfile & Compose support" },
    { id = "lazyvim.plugins.extras.lang.elixir",     name = "Elixir",        desc = "Elixir language support" },
    { id = "lazyvim.plugins.extras.lang.elm",        name = "Elm",            desc = "Elm language support" },
    { id = "lazyvim.plugins.extras.lang.erlang",     name = "Erlang",         desc = "Erlang language support" },
    { id = "lazyvim.plugins.extras.lang.git",        name = "Git",            desc = "Git filetype support (commit, rebase…)" },
    { id = "lazyvim.plugins.extras.lang.gleam",      name = "Gleam",          desc = "Gleam language support" },
    { id = "lazyvim.plugins.extras.lang.go",         name = "Go",             desc = "Go language support" },
    { id = "lazyvim.plugins.extras.lang.graphql",    name = "GraphQL",        desc = "GraphQL schema & query support" },
    { id = "lazyvim.plugins.extras.lang.haskell",    name = "Haskell",        desc = "Haskell language support" },
    { id = "lazyvim.plugins.extras.lang.helm",       name = "Helm",           desc = "Kubernetes Helm chart support" },
    { id = "lazyvim.plugins.extras.lang.java",       name = "Java",           desc = "Java language support (jdtls)" },
    { id = "lazyvim.plugins.extras.lang.json",       name = "JSON",           desc = "JSON support with SchemaStore" },
    { id = "lazyvim.plugins.extras.lang.kotlin",     name = "Kotlin",         desc = "Kotlin language support" },
    { id = "lazyvim.plugins.extras.lang.markdown",   name = "Markdown",       desc = "Markdown editing & preview" },
    { id = "lazyvim.plugins.extras.lang.nix",        name = "Nix",            desc = "Nix language support" },
    { id = "lazyvim.plugins.extras.lang.nushell",    name = "Nushell",        desc = "Nushell scripting support" },
    { id = "lazyvim.plugins.extras.lang.ocaml",      name = "OCaml",          desc = "OCaml language support" },
    { id = "lazyvim.plugins.extras.lang.php",        name = "PHP",            desc = "PHP language support" },
    { id = "lazyvim.plugins.extras.lang.prisma",     name = "Prisma",         desc = "Prisma ORM schema support" },
    { id = "lazyvim.plugins.extras.lang.python",     name = "Python",         desc = "Python language support" },
    { id = "lazyvim.plugins.extras.lang.r",          name = "R",              desc = "R language support" },
    { id = "lazyvim.plugins.extras.lang.ruby",       name = "Ruby",           desc = "Ruby language support" },
    { id = "lazyvim.plugins.extras.lang.rust",       name = "Rust",           desc = "Rust language support (rust-analyzer)" },
    { id = "lazyvim.plugins.extras.lang.scala",      name = "Scala",          desc = "Scala language support (metals)" },
    { id = "lazyvim.plugins.extras.lang.sql",        name = "SQL",            desc = "SQL editing & completion" },
    { id = "lazyvim.plugins.extras.lang.svelte",     name = "Svelte",         desc = "Svelte framework support" },
    { id = "lazyvim.plugins.extras.lang.swift",      name = "Swift",          desc = "Swift language support" },
    { id = "lazyvim.plugins.extras.lang.tailwind",   name = "Tailwind",       desc = "Tailwind CSS color & class support" },
    { id = "lazyvim.plugins.extras.lang.terraform",  name = "Terraform",      desc = "Terraform / HCL support" },
    { id = "lazyvim.plugins.extras.lang.tex",        name = "LaTeX",          desc = "LaTeX / TeX editing support" },
    { id = "lazyvim.plugins.extras.lang.thrift",     name = "Thrift",         desc = "Apache Thrift support" },
    { id = "lazyvim.plugins.extras.lang.toml",       name = "TOML",           desc = "TOML support with tombi" },
    { id = "lazyvim.plugins.extras.lang.typescript", name = "TypeScript",     desc = "TypeScript / JavaScript support" },
    { id = "lazyvim.plugins.extras.lang.vue",        name = "Vue",            desc = "Vue framework support" },
    { id = "lazyvim.plugins.extras.lang.yaml",       name = "YAML",           desc = "YAML support with SchemaStore" },
    { id = "lazyvim.plugins.extras.lang.zig",        name = "Zig",            desc = "Zig language support" },
  },
  ["Linting"] = {
    { id = "lazyvim.plugins.extras.linting.eslint", name = "ESLint", desc = "ESLint integration for JS/TS" },
  },
  ["Test"] = {
    { id = "lazyvim.plugins.extras.test.core", name = "Neotest Core", desc = "Test runner framework (neotest)" },
  },
  ["UI"] = {
    { id = "lazyvim.plugins.extras.ui.alpha",              name = "Alpha",            desc = "Dashboard (alpha-nvim)" },
    { id = "lazyvim.plugins.extras.ui.dashboard-nvim",     name = "Dashboard",        desc = "Dashboard (dashboard-nvim)" },
    { id = "lazyvim.plugins.extras.ui.mini-animate",       name = "Mini Animate",     desc = "Smooth cursor & scroll animations" },
    { id = "lazyvim.plugins.extras.ui.mini-indentscope",   name = "Mini Indentscope", desc = "Animated indent scope line" },
    { id = "lazyvim.plugins.extras.ui.mini-starter",       name = "Mini Starter",     desc = "Minimal startup dashboard" },
    { id = "lazyvim.plugins.extras.ui.neo-scroll",         name = "Neo Scroll",       desc = "Smooth scrolling" },
    { id = "lazyvim.plugins.extras.ui.smear-cursor",       name = "Smear Cursor",     desc = "Cursor trail animation" },
    { id = "lazyvim.plugins.extras.ui.treesitter-context", name = "TS Context",       desc = "Sticky function/class headers" },
    { id = "lazyvim.plugins.extras.ui.treesitter-rewrite", name = "TS Rewrite",       desc = "Treesitter-based text objects rewrite" },
  },
  ["Util"] = {
    { id = "lazyvim.plugins.extras.util.chezmoi",         name = "Chezmoi",         desc = "Dotfile manager integration" },
    { id = "lazyvim.plugins.extras.util.dot",             name = "Dot",             desc = "Dotfile syntax highlighting" },
    { id = "lazyvim.plugins.extras.util.gitui",           name = "GitUI",           desc = "GitUI terminal integration" },
    { id = "lazyvim.plugins.extras.util.mini-hipatterns", name = "Mini Hipatterns", desc = "Highlight patterns (colors, TODO…)" },
    { id = "lazyvim.plugins.extras.util.octo",            name = "Octo",            desc = "GitHub issues & PR in Neovim" },
    { id = "lazyvim.plugins.extras.util.project",         name = "Project",         desc = "Project root detection & switching" },
    { id = "lazyvim.plugins.extras.util.rest",            name = "Rest",            desc = "HTTP client (rest.nvim)" },
    { id = "lazyvim.plugins.extras.util.startuptime",     name = "StartupTime",     desc = "Measure startup time" },
  },
}
--stylua: ignore end

return M
