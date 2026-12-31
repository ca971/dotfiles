---@file lua/plugins/code/lsp/mason.lua
---@description Mason — tool installer for LSP servers, DAP adapters, linters and formatters with mason-lspconfig bridge
---@module "plugins.code.lsp.mason"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings Settings singleton (ui.float_border, lsp.auto_install)
---@see core.icons Centralized icon definitions (UI, misc.Mason)
---@see plugins.code.lsp LSP subsystem entry point
---@see plugins.code.lsp.lspconfig LSP server configurations
---@see langs Language modules (each adds tools via opts_extend)
---
---@see https://github.com/williamboman/mason.nvim
---@see https://github.com/williamboman/mason-lspconfig.nvim
---
local settings = require("core.settings")
local icons = require("core.icons")

---@type lazy.PluginSpec[]
return {
	-- MASON CORE
	{
		"williamboman/mason.nvim",
		cmd = { "Mason", "MasonInstall", "MasonUpdate", "MasonUninstall", "MasonLog" },
		build = ":MasonUpdate",
		keys = {
			{ "<leader>cm", "<Cmd>Mason<CR>", desc = icons.misc.Mason .. " Mason" },
		},

		opts_extend = { "ensure_installed" },

		opts = {
			-- ── UI ───────────────────────────────────────────────────
			ui = {
				border = settings:get("ui.float_border", "rounded"),
				width = 0.8,
				height = 0.8,
				icons = {
					package_installed = icons.ui.Check,
					package_pending = icons.ui.Circle,
					package_uninstalled = icons.ui.BoldClose,
				},
				keymaps = {
					toggle_help = "?",
					toggle_package_expand = "<CR>",
					install_package = "i",
					update_package = "u",
					uninstall_package = "X",
					cancel_installation = "<C-c>",
					check_package_version = "c",
					check_outdated_packages = "C",
					update_all_packages = "U",
					apply_language_filter = "<C-f>",
				},
			},

			-- ── Tools to install ─────────────────────────────────────
			-- Empty base. Each langs/*.lua adds tools via opts_extend:
			--   opts = { ensure_installed = { "gopls", "gofumpt" } }
			---@type string[]
			ensure_installed = {},

			-- ── Concurrency ──────────────────────────────────────────
			-- 4 parallel installs. Higher values may hit GitHub rate
			-- limits. Lower values slow down initial setup.
			max_concurrent_installers = 4,

			-- ── Logging ──────────────────────────────────────────────
			-- WARN in production. Change to INFO for debugging:
			--   :MasonLog
			log_level = vim.log.levels.WARN,
		},

		---@param _ table Plugin spec (unused)
		---@param opts table Resolved options (with merged ensure_installed)
		config = function(_, opts)
			require("mason").setup(opts)

			-- ── Deferred auto-install ────────────────────────────────
			-- Runs AFTER startup is complete (vim.defer_fn) to avoid
			-- blocking the UI during editor initialization.
			--
			-- Flow:
			-- 1. Deduplicate ensure_installed from 55+ lang files
			-- 2. Refresh registry (cached — only hits network if stale)
			-- 3. Install any missing packages in parallel
			--
			-- Using defer_fn(fn, 100) instead of vim.schedule because:
			-- • vim.schedule runs on the NEXT event loop tick (too early)
			-- • defer_fn with 100ms ensures UI has fully rendered first
			-- • User sees the editor immediately, installs run in bg

			local tools = opts.ensure_installed or {}
			-- Share the merged list (opts_extend across the language specs) with
			-- mason-tool-installer: its ensure_installed option is a separate
			-- spec and has no other source for these tools.
			if _G.NvimConfig and _G.NvimConfig.state then _G.NvimConfig.state.mason_tools = tools end
			if #tools == 0 or not settings:get("lsp.auto_install", true) then return end

			vim.defer_fn(function()
				local mr_ok, mr = pcall(require, "mason-registry")
				if not mr_ok then return end

				-- Deduplicate (O(n) with hash set)
				---@type table<string, boolean>
				local seen = {}
				---@type string[]
				local unique = {}
				for _, tool in ipairs(tools) do
					if not seen[tool] then
						seen[tool] = true
						unique[#unique + 1] = tool
					end
				end

				-- Refresh registry then install missing
				mr.refresh(function()
					for _, tool in ipairs(unique) do
						local ok, pkg = pcall(mr.get_package, tool)
						if ok and pkg then
							if not pkg:is_installed() and not pkg:is_installing() then pkg:install() end
						else
							vim.schedule(function()
								vim.notify(
									string.format("Package '%s' not found in registry", tool),
									vim.log.levels.WARN,
									{ title = "Mason" }
								)
							end)
						end
					end
				end)
			end, 100)
		end,
	},

	-- MASON-LSPCONFIG BRIDGE
	--
	-- automatic_installation = false because each langs/*.lua manages
	-- its own installation with prerequisite checks:
	--   • python.lua: checks for venv, basedpyright
	--   • dotnet.lua: checks for dotnet SDK
	--   • ocaml.lua: checks for opam
	--   • r.lua: checks for R runtime
	--
	-- Enabling automatic_installation here would bypass those checks
	-- and silently fail on missing system dependencies.
	{
		"williamboman/mason-lspconfig.nvim",
		lazy = true,
		dependencies = { "williamboman/mason.nvim" },
		opts = {
			automatic_installation = false,
			-- Servers are enabled explicitly by plugins/code/lsp/lspconfig.lua
			-- from langs/*.lua; do not auto-enable every Mason-installed
			-- server (a stale taplo package kept starting the deprecated
			-- taplo LSP server).
			automatic_enable = false,
		},
	},

	-- MASON TOOL INSTALLER (Extension)
	--
	-- Adds the :MasonToolsUpdate and :MasonToolsUpdateSync commands.
	-- Uses the same `ensure_installed` list as Mason (via opts_extend).
	-- Ideal for automated updates in headless mode.
	{
		"WhoIsSethDaniel/mason-tool-installer.nvim",
		-- Load the plugin only when one of these commands is called
		cmd = { "MasonToolsUpdate", "MasonToolsUpdateSync", "MasonToolsInstall", "MasonToolsInstallSync" },
		dependencies = { "williamboman/mason.nvim" },
		opts = function(_, opts)
			-- Reuse the list mason.nvim received from the 21 language specs
			-- (opts_extend). Without it ensure_installed is empty and
			-- :MasonToolsUpdateSync waits forever (total == 0).
			local state = _G.NvimConfig and _G.NvimConfig.state or {}
			if type(state.mason_tools) == "table" and #state.mason_tools > 0 then
				local tools = {}
				for _, tool in ipairs(state.mason_tools) do
					if tool == "jdtls" then
						-- The upstream jdtls registry entry currently points at a
						-- removed Eclipse snapshot (v1.64.0 -> 404). Keep the
						-- installed copy and only attempt an install when missing.
						table.insert(tools, {
							"jdtls",
							condition = function()
								local ok, registry = pcall(require, "mason-registry")
								if not ok then return false end
								local ok_pkg, pkg = pcall(registry.get_package, "jdtls")
								return ok_pkg and pkg and not pkg:is_installed()
							end,
						})
					else
						table.insert(tools, tool)
					end
				end
				opts.ensure_installed = tools
			end
			-- Do not run automatically at startup (we retain control)
			opts.run_on_start = false
			return opts
		end,
	},
}
