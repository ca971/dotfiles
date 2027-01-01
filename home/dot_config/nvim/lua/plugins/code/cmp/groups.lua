---@file lua/plugins/code/cmp/groups.lua
---@description Filetype groups and completion source lists for blink.cmp.
---@module "plugins.code.cmp.groups"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2027-01-01
---
---@see plugins.code.cmp.helpers Completion helper facade consuming these groups

-- FILETYPE GROUP SYSTEM
--
-- Single source of truth for which languages belong to which category.
-- Each group gets a tailored source list with appropriate priorities.
-- This ensures ALL 55+ supported languages have optimal completion.
--
-- Adding a new language:
--   1. Add the filetype to the appropriate group below
--   2. Done. Sources are auto-generated from the group.

---@alias FtGroup
---| "programming"  # LSP-dominant, snippets secondary
---| "web"          # LSP + snippets balanced, emoji available
---| "config"       # LSP schema-aware, path important
---| "shell"        # LSP + buffer + path (system commands)
---| "prose"        # Dictionary, emoji, ripgrep enabled
---| "git"          # Conventional commits, emoji, git source
---| "database"     # LSP + buffer, no snippets noise
---| "disabled"     # No completion at all

---@type table<string, string[]>
---@private
local FT_GROUPS = {
	-- ── Systems programming ──────────────────────────────────────────
	-- LSP dominant. Snippets helpful for boilerplate. No emoji.
	systems = { "c", "cpp", "rust", "zig" },

	-- ── JVM languages ────────────────────────────────────────────────
	jvm = { "java", "kotlin", "scala" },

	-- ── Scripting languages ──────────────────────────────────────────
	scripting = {
		"python",
		"ruby",
		"lua",
		"elixir",
		"erlang",
		"perl",
	},

	-- ── Functional languages ─────────────────────────────────────────
	functional = {
		"haskell",
		"ocaml",
		"elm",
		"gleam",
		"clojure",
		"lean",
	},

	-- ── General-purpose ──────────────────────────────────────────────
	general = {
		"go",
		"dart",
		"julia",
		"r",
		"nim",
		"solidity",
		"thrift",
	},

	-- ── Web core ─────────────────────────────────────────────────────
	-- Snippets very valuable (html tags, css properties, JSX).
	-- Emoji available for JSX/TSX string literals.
	web_core = {
		"html",
		"css",
		"scss",
		"less",
		"sass",
		"javascript",
		"javascriptreact",
		"typescript",
		"typescriptreact",
		"javascript.jsx",
		"typescript.tsx",
	},

	-- ── Web frameworks ───────────────────────────────────────────────
	web_framework = {
		"vue",
		"svelte",
		"angular",
		"astro",
		"ember",
		"mdx",
	},

	-- ── Templating engines ───────────────────────────────────────────
	templating = {
		"twig",
		"htmldjango",
		"eruby",
		"gotmpl",
		"handlebars",
		"ejs",
		"jinja",
		"jinja2",
		"blade",
	},

	-- ── Configuration / data formats ─────────────────────────────────
	-- LSP provides schema-aware completion (jsonls, yamlls, tombi).
	-- Path completion very important (file references in config).
	config = {
		"json",
		"jsonc",
		"json5",
		"yaml",
		"yaml.ansible",
		"yaml.docker-compose",
		"toml",
		"xml",
		"ini",
		"conf",
		"dotenv",
		"editorconfig",
		"properties",
	},

	-- ── Infrastructure as Code ───────────────────────────────────────
	-- Similar to config but with snippets for resource blocks.
	iac = {
		"terraform",
		"hcl",
		"dockerfile",
		"helm",
		"ansible",
		"nix",
	},

	-- ── Shell / CLI ──────────────────────────────────────────────────
	-- Buffer source important (captures command names from context).
	-- Path completion critical (file paths everywhere).
	shell = {
		"sh",
		"bash",
		"zsh",
		"fish",
		"nushell",
		"powershell",
		"ps1",
		"csh",
		"tcsh",
	},

	-- ── Prose / documentation ────────────────────────────────────────
	-- Dictionary, emoji, ripgrep all enabled.
	-- Snippets for markdown syntax, LaTeX commands.
	prose = {
		"markdown",
		"markdown.mdx",
		"text",
		"rst",
		"asciidoc",
		"org",
		"norg",
		"tex",
		"latex",
		"plaintex",
		"quarto",
		"rmd",
		"typst",
	},

	-- ── Git ──────────────────────────────────────────────────────────
	-- Conventional commit keywords, co-author completion.
	-- Emoji for gitmoji workflow.
	git = {
		"gitcommit",
		"gitrebase",
		"git_rebase",
		"NeogitCommitMessage",
		"octo",
	},

	-- ── Database ─────────────────────────────────────────────────────
	-- LSP (sqlls, sqls) provides table/column completion.
	-- Buffer captures table names from context.
	database = {
		"sql",
		"mysql",
		"pgsql",
		"plsql",
		"sqlite",
	},

	-- ── Package manifests ────────────────────────────────────────────
	-- Special handling: crates.nvim, package.json aware.
	package_manifest = {
		"cargo.toml",
		"requirements",
	},

	-- ── Disabled ─────────────────────────────────────────────────────
	-- Buffers where completion must NEVER appear.
	disabled = {
		-- Plugin UIs
		"minifiles",
		"oil",
		"neo-tree",
		"neo-tree-popup",
		"NvimTree",
		"lazy",
		"mason",
		"lspinfo",
		"null-ls-info",
		"aerial",

		-- Snacks
		"snacks_picker_input",
		"snacks_picker_list",
		"snacks_picker_preview",
		"snacks_dashboard",
		"snacks_notif",
		"snacks_terminal",
		"snacks_win",

		-- Help / docs
		"help",
		"man",
		"qf",
		"checkhealth",
		"tsplayground",

		-- Dashboard / start screens
		"alpha",
		"dashboard",
		"starter",
		"ministarter",

		-- DAP
		"dap-repl",
		"dapui_watches",
		"dapui_stacks",
		"dapui_breakpoints",
		"dapui_scopes",
		"dapui_console",

		-- Trouble / diagnostics
		"trouble",
		"Trouble",

		-- Diff / merge
		"DiffviewFiles",
		"DiffviewFileHistory",
		"NeogitStatus",
		"NeogitLogView",
		"NeogitPopup",
		"NeogitConsole",

		-- Terminal
		"terminal",
		"snacks_terminal",
		"FTerm",

		-- Misc
		"notify",
		"snacks_notif",
		"WhichKey",
		"Outline",
		"undotree",
		"spectre_panel",
	},
}

-- SOURCE LISTS PER GROUP
--
-- Each group gets a curated list of sources. The order matters for
-- fallback behavior but NOT for scoring (that's score_offset's job).
-- AI source is injected at position 2 where applicable.

---@type table<string, string[]>
---@private
local GROUP_SOURCES = {
	-- Programming: LSP is king, snippets for boilerplate, no fluff
	systems = { "lsp", "path", "snippets", "buffer" },
	jvm = { "lsp", "path", "snippets", "buffer" },
	scripting = { "lsp", "path", "snippets", "buffer" },
	functional = { "lsp", "path", "snippets", "buffer" },
	general = { "lsp", "path", "snippets", "buffer" },

	-- Web: snippets very valuable, emoji for JSX string literals
	web_core = { "lsp", "path", "snippets", "buffer", "emoji" },
	web_framework = { "lsp", "path", "snippets", "buffer", "emoji" },
	templating = { "lsp", "path", "snippets", "buffer" },

	-- Config: LSP schemas, path references, no snippets noise
	config = { "lsp", "path", "buffer" },

	-- IaC: snippets for resource blocks, path for file references
	iac = { "lsp", "path", "snippets", "buffer" },

	-- Shell: buffer captures commands, path is everywhere
	shell = { "lsp", "path", "buffer", "snippets" },

	-- Prose: full suite — dictionary, emoji, ripgrep
	prose = { "lsp", "path", "snippets", "buffer", "emoji", "dictionary", "ripgrep" },

	-- Git: emoji for gitmoji, git source for conventional commits
	git = { "buffer", "path", "emoji", "git" },

	-- Database: LSP for schemas, buffer for table names
	database = { "lsp", "buffer", "path", "snippets" },

	-- Package manifests: LSP + buffer + path
	package_manifest = { "lsp", "buffer", "path" },

	-- Disabled: nothing
	disabled = {},
}

--- Lua gets special treatment (lazydev source for Neovim API completion).
---@type string[]
---@private
local LUA_SOURCES = { "lsp", "path", "snippets", "buffer", "lazydev" }

-- AI SOURCE INJECTION
--
-- When AI is active, inject the codecompanion source at position 2
-- in each applicable group (after LSP, before snippets).
-- Not injected in: disabled, git, config, database, package_manifest.

--- Groups where AI source should NOT be injected.
---@type table<string, boolean>
---@private
local AI_EXCLUDED_GROUPS = {
	disabled = true,
	git = true,
	config = true,
	database = true,
	package_manifest = true,
}

return {
	FT_GROUPS = FT_GROUPS,
	GROUP_SOURCES = GROUP_SOURCES,
	LUA_SOURCES = LUA_SOURCES,
	AI_EXCLUDED_GROUPS = AI_EXCLUDED_GROUPS,
}
