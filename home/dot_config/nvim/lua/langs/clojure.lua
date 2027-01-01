---@file lua/langs/clojure.lua
---@description Clojure — REPL-driven development, LSP, linter, Conjure, paredit
---@module "langs.clojure"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings              Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps               Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons                 Icon provider (`lang.clojure`, `ui`, `dev`, `diagnostics`)
---@see core.mini-align-registry   Alignment preset registration for Clojure maps/let
---@see langs.java                 Java support (shared JVM ecosystem)
---
-- GUARD
--
-- Early return if Clojure support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("clojure") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

---@type string Clojure Nerd Font icon (trailing whitespace stripped)
local clj_icon = icons.lang.clojure:gsub("%s+$", "")

-- WHICH-KEY GROUP
--
-- Registers the <leader>l group as " Clojure" in which-key for
-- clojure buffers. All lang_map() calls below bind into this group.

keys.lang_group("clojure", "Clojure", clj_icon)

require("langs.clojure.keymaps")

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations. Each spec adds only the Clojure-specific
-- parts (servers, linters, parsers, REPL tools).
--
-- Loading strategy:
-- │ Plugin             │ How it lazy-loads for Clojure                │
-- │ nvim-lspconfig     │ opts merge (clojure_lsp added to servers)    │
-- │ mason.nvim         │ opts merge (tools added to ensure_installed) │
-- │ nvim-lint          │ opts merge (linters_by_ft.clojure)           │
-- │ nvim-treesitter    │ opts merge (clojure parser to ensure_install)│
-- │ conjure            │ ft = "clojure" (true lazy load)              │
-- │ nvim-paredit       │ ft = "clojure" (true lazy load)              │
--
-- NOTE: No formatter spec is included because clojure-lsp embeds
-- cljfmt and provides formatting via the standard LSP textDocument/
-- formatting interface.

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for Clojure
return {
	-- ── LSP SERVER ─────────────────────────────────────────────────────
	-- clojure-lsp: comprehensive Clojure language server providing
	-- completions, refactoring, diagnostics, code actions, and embedded
	-- cljfmt formatting. Works with Clojure, ClojureScript, and EDN.
	--
	-- NOTE: clojure-lsp provides formatting via LSP, so no separate
	-- conform.nvim configuration is needed for Clojure.
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				clojure_lsp = {
					settings = {},
				},
			},
		},
		init = function()
			-- ── Filetype detection ──────────────────────────────────
			-- Map all Clojure-family extensions to the "clojure" filetype.
			-- Includes:
			-- • .clj   — Clojure source
			-- • .cljs  — ClojureScript source
			-- • .cljc  — Clojure reader conditionals (cross-platform)
			-- • .cljd  — ClojureDart source
			-- • .edn   — Extensible Data Notation (config/data files)
			-- • .bb    — Babashka scripts
			vim.filetype.add({
				extension = {
					clj = "clojure",
					cljs = "clojure",
					cljc = "clojure",
					cljd = "clojure",
					edn = "clojure",
					bb = "clojure",
				},
			})

			-- ── Buffer-local options for Clojure files ────────────────
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "clojure" },
				callback = function()
					local opt = vim.opt_local

					-- ── Layout ────────────────────────────────────────
					opt.wrap = false
					opt.colorcolumn = "100"
					opt.textwidth = 100

					-- ── Indentation (Lisp convention: 2 spaces) ──────
					opt.tabstop = 2
					opt.shiftwidth = 2
					opt.softtabstop = 2
					opt.expandtab = true

					-- ── Lisp-aware indentation ────────────────────────
					-- Vim's built-in lisp indent mode recognizes special
					-- forms listed in lispwords and applies Lisp-style
					-- indentation (body forms align under the first arg).
					opt.lisp = true
					opt.lispwords:append({
						-- Core special forms
						"defn",
						"defmacro",
						"defmethod",
						"defmulti",
						"defonce",
						"defprotocol",
						"defrecord",
						"deftype",
						-- Binding forms
						"let",
						"when",
						"when-let",
						"when-not",
						"if-let",
						"if-not",
						"cond",
						"condp",
						"case",
						-- Function/loop forms
						"fn",
						"loop",
						"for",
						"doseq",
						"dotimes",
						-- Testing forms
						"testing",
						"deftest",
						"are",
						-- Error handling
						"try",
						"catch",
						-- core.async
						"go",
						"go-loop",
						"thread",
					})

					-- ── Line numbers ──────────────────────────────────
					opt.number = true
					opt.relativenumber = true

					-- ── Folding (treesitter-based) ────────────────────
					opt.foldmethod = "expr"
					opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
					opt.foldlevel = 99

					-- ── Comments ──────────────────────────────────────
					opt.commentstring = ";; %s"
				end,
				desc = "NvimEnterprise: Clojure buffer options",
			})
		end,
	},

	-- ── MASON TOOLS ────────────────────────────────────────────────────
	-- Ensures clojure-lsp and clj-kondo are installed and managed
	-- by Mason.
	--
	-- NOTE: clj-kondo is also used internally by clojure-lsp for
	-- analysis, but having it separately allows standalone linting
	-- via nvim-lint and the <leader>ll keymap.
	{
		"williamboman/mason.nvim",
		opts = {
			ensure_installed = {
				"clojure-lsp",
				"clj-kondo",
			},
		},
	},

	-- ── LINTER ─────────────────────────────────────────────────────────
	-- clj-kondo: fast static analysis for Clojure/ClojureScript/EDN.
	-- Provides inline diagnostics via nvim-lint that complement the
	-- LSP diagnostics from clojure-lsp.
	{
		"mfussenegger/nvim-lint",
		optional = true,
		opts = {
			linters_by_ft = {
				clojure = { "clj-kondo" },
			},
		},
	},

	-- ── TREESITTER PARSERS ─────────────────────────────────────────────
	-- clojure: syntax highlighting, folding, form extraction,
	-- text objects, and indentation for .clj/.cljs/.cljc/.edn files.
	-- Also powers Conjure's tree-sitter form detection.
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"clojure",
			},
		},
	},

	-- ── CONJURE (Interactive REPL client) ──────────────────────────────
	-- Conjure provides interactive REPL-driven development for Clojure.
	-- Lazy-loaded on ft = "clojure".
	--
	-- Configuration (via vim.g global variables):
	-- • Mapping prefix: <localleader> (for Conjure-native keymaps)
	-- • HUD log: enabled, SE-anchored, 42% width
	-- • Tree-sitter: form extraction enabled
	-- • nREPL: auto-connect + auto-require enabled
	-- • Highlight: eval result flash (150ms timeout)
	{
		"Olical/conjure",
		ft = { "clojure" },
		init = function()
			-- ── Conjure global configuration ──────────────────────────
			-- These must be set before Conjure loads (hence init, not config)
			vim.g["conjure#mapping#prefix"] = "<localleader>"
			vim.g["conjure#log#wrap"] = true
			vim.g["conjure#log#hud#enabled"] = true
			vim.g["conjure#log#hud#width"] = 0.42
			vim.g["conjure#log#hud#anchor"] = "SE"
			vim.g["conjure#extract#tree_sitter#enabled"] = true
			vim.g["conjure#client#clojure#nrepl#connection#auto_repl#enabled"] = true
			vim.g["conjure#client#clojure#nrepl#eval#auto_require"] = true
			vim.g["conjure#highlight#enabled"] = true
			vim.g["conjure#highlight#timeout"] = 150
		end,
	},

	-- ── PAREDIT (Structural editing) ───────────────────────────────────
	-- nvim-paredit provides structural editing for s-expressions:
	-- slurp, barf, raise, splice, wrap, and more. Essential for
	-- efficient Lisp/Clojure editing without manually tracking parens.
	--
	-- Lazy-loaded on ft = "clojure". Uses default keymaps which
	-- follow the Emacs paredit conventions.
	{
		"julienvincent/nvim-paredit",
		ft = { "clojure" },
		opts = {
			use_default_keys = true,
			indent = {
				enabled = true,
			},
		},
	},
}
