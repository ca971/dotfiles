---@file lua/langs/dart.lua
---@description Dart & Flutter — LSP (dartls), formatter, analyzer, DAP, Flutter CLI
---@module "langs.dart"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings              Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps               Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons                 Icon provider (`lang.dart`, `ui`, `dev`, `diagnostics`)
---@see core.mini-align-registry   Alignment preset registration for Dart params/maps
---@see langs.typescript           TypeScript support (similar web/mobile framework pattern)
---
-- GUARD
--
-- Early return if Dart support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("dart") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

---@type string Dart Nerd Font icon (trailing whitespace stripped)
local dart_icon = icons.lang.dart:gsub("%s+$", "")

-- WHICH-KEY GROUP
--
-- Registers the <leader>l group as "󰣖 Dart" in which-key for dart buffers.
-- All lang_map() calls below bind into this group.

keys.lang_group("dart", "Dart", dart_icon)

require("langs.dart.keymaps")

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations.
--
-- NOTE: Dart LSP (dartls) is managed by flutter-tools.nvim, not
-- nvim-lspconfig directly. flutter-tools.nvim handles the LSP
-- lifecycle, including SDK path resolution and Flutter-specific
-- features (hot reload, device management, widget guides).
--
-- Loading strategy:
-- │ Plugin              │ How it lazy-loads for Dart                  │
-- │ flutter-tools.nvim  │ ft = "dart" (manages dartls lifecycle)      │
-- │ nvim-lspconfig      │ init only (filetype + buffer opts, no LSP)  │
-- │ nvim-treesitter     │ opts merge (dart parser to ensure_installed)│

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for Dart
return {
	-- ── FLUTTER-TOOLS (LSP + Flutter integration) ──────────────────────
	-- flutter-tools.nvim manages the dartls LSP server lifecycle and
	-- provides Flutter-specific features. This replaces the standard
	-- nvim-lspconfig dartls configuration.
	--
	-- Features:
	-- • Widget guides — visual indentation lines for nested widgets
	-- • Closing tags — inline `// Container` comments at closing brackets
	-- • LSP color provider — inline color swatches for Color() values
	-- • Statusline — app version and connected device info
	-- • DAP — run_via_dap enables breakpoint debugging
	--
	-- LSP settings:
	-- • showTodos — highlight TODO/FIXME comments in diagnostics
	-- • completeFunctionCalls — auto-insert parentheses on completion
	-- • renameFilesWithClasses — prompt to rename file when class renamed
	-- • enableSnippets — LSP-provided code snippets
	-- • updateImportsOnRename — auto-update imports on file rename
	{
		"akinsho/flutter-tools.nvim",
		lazy = true,
		ft = { "dart" },
		dependencies = {
			"nvim-lua/plenary.nvim",
			"stevearc/dressing.nvim",
		},
		opts = {
			ui = {
				border = "rounded",
			},
			decorations = {
				statusline = {
					app_version = true,
					device = true,
				},
			},
			widget_guides = {
				enabled = true,
			},
			closing_tags = {
				enabled = true,
				highlight = "Comment",
				prefix = "// ",
			},
			lsp = {
				color = {
					enabled = true,
				},
				settings = {
					showTodos = true,
					completeFunctionCalls = true,
					renameFilesWithClasses = "prompt",
					enableSnippets = true,
					updateImportsOnRename = true,
				},
			},
			debugger = {
				enabled = true,
				run_via_dap = true,
			},
		},
	},

	-- ── FILETYPE DETECTION & BUFFER OPTIONS ────────────────────────────
	-- No LSP server is configured here — dartls is managed by
	-- flutter-tools.nvim above. This entry handles only filetype
	-- registration and buffer option setup.
	{
		"neovim/nvim-lspconfig",
		init = function()
			-- ── Filetype detection ──────────────────────────────────
			vim.filetype.add({
				extension = {
					dart = "dart",
				},
			})

			-- ── Buffer-local options for Dart files ───────────────────
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "dart" },
				callback = function()
					local opt = vim.opt_local

					-- ── Layout ────────────────────────────────────────
					opt.wrap = false
					opt.colorcolumn = "80"
					opt.textwidth = 80

					-- ── Indentation (Dart effective style: 2 spaces) ─
					opt.tabstop = 2
					opt.shiftwidth = 2
					opt.softtabstop = 2
					opt.expandtab = true

					-- ── Line numbers ──────────────────────────────────
					opt.number = true
					opt.relativenumber = true

					-- ── Folding (treesitter-based) ────────────────────
					opt.foldmethod = "expr"
					opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
					opt.foldlevel = 99

					-- ── Comments ──────────────────────────────────────
					opt.commentstring = "// %s"
				end,
				desc = "NvimEnterprise: Dart buffer options",
			})
		end,
	},

	-- ── FORMATTER ──────────────────────────────────────────────────────
	-- `dart format` is the SDK formatter. Register it only when the Dart
	-- SDK is present; otherwise Conform falls back to the flutter-tools LSP.
	{
		"stevearc/conform.nvim",
		optional = true,
		opts = function(_, opts)
			if vim.fn.executable("dart") == 1 then
				opts.formatters_by_ft = opts.formatters_by_ft or {}
				opts.formatters_by_ft.dart = { "dart_format" }
			end
		end,
	},

	-- ── TREESITTER PARSERS ─────────────────────────────────────────────
	-- dart: syntax highlighting, folding, text objects, and indentation
	-- for .dart files. Also powers widget tree structure detection.
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"dart",
			},
		},
	},
}
