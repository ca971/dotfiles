---@file lua/langs/javascript.lua
---@description JavaScript — LSP, formatter, linter, treesitter, DAP & buffer-local keymaps
---@module "langs.javascript"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings            Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps             Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons               Shared icon definitions for UI consistency
---@see core.mini-align-registry Alignment preset registration system
---@see langs.typescript         TypeScript language support (shared vtsls LSP)
---@see langs.python             Python language support (same architecture)
---@see langs.java               Java language support (same architecture)
---
-- GUARD
--
-- Early return if JavaScript support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("javascript") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

---@type string JavaScript Nerd Font icon (trailing whitespace stripped)
local js_icon = icons.lang.javascript:gsub("%s+$", "")

-- WHICH-KEY GROUPS
--
-- Registers the <leader>l group label for JavaScript buffers.
-- Both `javascript` and `javascriptreact` get the same group label
-- since JSX is a superset of JavaScript.

keys.lang_group("javascript", "JavaScript", js_icon)
keys.lang_group("javascriptreact", "JavaScript", js_icon)

require("langs.javascript.keymaps")

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations. Each spec adds only the JavaScript-specific
-- parts (servers, formatters, linters, parsers, adapters).
--
-- Loading strategy:
-- │ Plugin             │ How it lazy-loads for JavaScript             │
-- │ nvim-lspconfig     │ opts merge (vtsls server added on require)   │
-- │ mason.nvim         │ opts merge (tools added to ensure_installed) │
-- │ conform.nvim       │ opts merge (formatters_by_ft.javascript)     │
-- │ nvim-lint          │ opts merge (linters_by_ft.javascript)        │
-- │ nvim-treesitter    │ opts merge (parsers added to ensure_installed│
-- │ mason-nvim-dap     │ opts merge (js adapter added)                │
--
-- NOTE: vtsls serves both JavaScript and TypeScript. If both languages
-- are enabled, the server is shared — no duplicate instances.

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for JavaScript
return {
	-- ── LSP SERVER ─────────────────────────────────────────────────────────
	-- vtsls: fast TypeScript/JavaScript language server (alternative to
	-- tsserver). Provides completions, diagnostics, code actions, inlay
	-- hints, and auto-import management.
	--
	-- Configured for JavaScript-specific filetypes here. If TypeScript
	-- is also enabled, the server instance is shared automatically.
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				vtsls = {
					filetypes = {
						"javascript",
						"javascriptreact",
						"javascript.jsx",
						"typescript",
						"typescriptreact",
						"typescript.tsx",
					},
					settings = {
						javascript = {
							updateImportsOnFileMove = { enabled = "always" },
							suggest = { completeFunctionCalls = true },
							inlayHints = {
								parameterNames = { enabled = "literals" },
								variableTypes = { enabled = true },
								functionLikeReturnTypes = { enabled = true },
							},
						},
					},
				},
			},
		},
		init = function()
			-- ── Filetype extensions ──────────────────────────────────
			vim.filetype.add({
				extension = {
					js = "javascript",
					mjs = "javascript",
					cjs = "javascript",
					jsx = "javascriptreact",
				},
				filename = {
					[".npmrc"] = "dosini",
				},
			})

			-- ── Buffer-local options for JavaScript files ────────────
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "javascript", "javascriptreact" },
				callback = function()
					local opt = vim.opt_local
					opt.wrap = false
					opt.colorcolumn = "100"
					opt.tabstop = 2
					opt.shiftwidth = 2
					opt.softtabstop = 2
					opt.expandtab = true
					opt.number = true
					opt.relativenumber = true
					opt.foldmethod = "expr"
					opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
					opt.foldlevel = 99
				end,
			})
		end,
	},

	-- ── MASON TOOLS ────────────────────────────────────────────────────────
	-- Ensures all JavaScript tooling is installed via Mason:
	--   • vtsls             — TypeScript/JavaScript LSP server
	--   • prettier          — opinionated code formatter
	--   • eslint_d          — ESLint daemon (instant linting)
	--   • js-debug-adapter  — DAP adapter for Node.js/Chrome debugging
	{
		"williamboman/mason.nvim",
		opts = {
			ensure_installed = {
				"vtsls",
				"prettier",
				"eslint_d",
				"js-debug-adapter",
			},
		},
	},

	-- ── FORMATTER ──────────────────────────────────────────────────────────
	-- prettier: opinionated code formatter supporting JS, JSX, JSON,
	-- CSS, HTML, and many more formats. The de-facto standard in the
	-- JavaScript ecosystem.
	{
		"stevearc/conform.nvim",
		optional = true,
		opts = {
			formatters_by_ft = {
				javascript = { "prettier" },
				javascriptreact = { "prettier" },
			},
		},
	},

	-- ── LINTER ─────────────────────────────────────────────────────────────
	-- eslint_d: ESLint running as a daemon process. Eliminates the cold-
	-- start penalty of ESLint by keeping a persistent process that handles
	-- all lint requests. 10-20x faster than spawning eslint per file.
	{
		"mfussenegger/nvim-lint",
		optional = true,
		opts = {
			linters_by_ft = {
				javascript = { "eslint_d" },
				javascriptreact = { "eslint_d" },
			},
		},
	},

	-- ── TREESITTER PARSERS ─────────────────────────────────────────────────
	-- javascript: syntax highlighting, folding, text objects, indentation
	-- jsdoc:      JSDoc comment highlighting and structure
	-- jsx:        JSX/React template syntax support (embedded HTML in JS)
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"javascript",
				"jsdoc",
				"jsx",
			},
		},
	},

	-- ── DAP (JavaScript debugger) ──────────────────────────────────────────
	-- js-debug-adapter: Microsoft's VS Code JavaScript debugger.
	-- Supports Node.js launch/attach and Chrome DevTools Protocol.
	-- Auto-configured by mason-nvim-dap on first use.
	{
		"jay-babu/mason-nvim-dap.nvim",
		optional = true,
		opts = {
			ensure_installed = { "js" },
		},
	},
	{
		"nvim-neotest/neotest",
		optional = true,
		dependencies = {
			{ "marilari88/neotest-vitest", lazy = true },
		},
		opts = function(_, opts)
			opts.adapters = opts.adapters or {}
			-- Guard duplicate (JS + TS both add vitest)
			for _, adapter in ipairs(opts.adapters) do
				if type(adapter) == "table" and adapter.name == "neotest-vitest" then return end
			end
			table.insert(opts.adapters, require("neotest-vitest"))
		end,
	},
}
