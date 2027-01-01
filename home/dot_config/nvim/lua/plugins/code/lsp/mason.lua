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

-- LAZY TOOL INSTALLATION
--
-- Tools are still registered globally in Mason so :Mason and
-- :MasonToolsUpdate work. Installation itself is deferred until a filetype
-- that actually needs a language's tools is opened.
local lang_filetypes = {
	["htmlangular"] = { "angular", "tailwind" },
	["yaml.ansible"] = { "ansible" },
	["ansible"] = { "ansible" },
	["yaml.docker-compose"] = { "docker" },
	["dockerfile"] = { "docker" },
	["handlebars"] = { "ember" },
	["html.handlebars"] = { "ember" },
	["heex"] = { "elixir" },
	["eelixir"] = { "elixir" },
	["eruby"] = { "ruby" },
	["bash"] = { "sh" },
	["gomod"] = { "go" },
	["gowork"] = { "go" },
	["lhaskell"] = { "haskell" },
	["cabal"] = { "haskell" },
	["cabalproject"] = { "haskell" },
	["hcl"] = { "terraform" },
	["terraform-vars"] = { "terraform" },
	["less"] = { "css" },
	["scss"] = { "css" },
	["markdown.mdx"] = { "markdown" },
	["rmd"] = { "markdown", "r" },
	["nu"] = { "nushell" },
	["cs"] = { "dotnet" },
	["tex"] = { "tex" },
	["latex"] = { "tex" },
	["plaintex"] = { "tex" },
	["sbt"] = { "scala" },
	["svg"] = { "xml" },
	["xsd"] = { "xml" },
	["xsl"] = { "xml" },
	["jsonc"] = { "json" },
	["javascriptreact"] = { "javascript", "tailwind" },
	["javascript.jsx"] = { "javascript", "tailwind" },
	["typescriptreact"] = { "typescript", "tailwind" },
	["typescript.tsx"] = { "typescript", "tailwind" },
	["helm"] = { "helm" },
	["gotmpl"] = { "helm" },
	["gitcommit"] = { "git" },
	["gitrebase"] = { "git" },
	["git"] = { "git" },
	["html"] = { "html", "tailwind" },
	["css"] = { "css", "tailwind" },
	["javascript"] = { "javascript", "tailwind" },
	["typescript"] = { "typescript", "tailwind" },
	["vue"] = { "vue", "tailwind" },
	["svelte"] = { "svelte", "tailwind" },
	["astro"] = { "astro", "tailwind" },
}

---@type string[]
local pending_tools = {}
---@type table<string, boolean>
local requested_filetypes = {}
local refreshing = false

---@return nil
local function flush_tool_installs()
	if refreshing or #pending_tools == 0 then return end
	refreshing = true
	local mr_ok, mr = pcall(require, "mason-registry")
	if not mr_ok then
		refreshing = false
		pending_tools = {}
		return
	end

	mr.refresh(function()
		local seen = {}
		local installing = 0
		local refresh_scheduled = false
		local function refresh_lsp()
			if installing > 0 or refresh_scheduled then return end
			refresh_scheduled = true
			vim.schedule(function()
				-- Re-run only Neovim's LSP FileType callback. Calling
				-- vim.lsp.enable() again would validate every server and can
				-- abort because an unrelated server binary is still missing.
				local group_id
				for _, autocmd in ipairs(vim.api.nvim_get_autocmds({ event = "FileType" })) do
					if autocmd.group_name == "nvim.lsp.enable" then
						group_id = autocmd.group
						break
					end
				end
				if not group_id then return end
				for _, buf in ipairs(vim.api.nvim_list_bufs()) do
					if vim.api.nvim_buf_is_loaded(buf) then
						pcall(vim.api.nvim_exec_autocmds, "FileType", { buffer = buf, group = group_id })
					end
				end
			end)
		end
		for _, tool in ipairs(pending_tools) do
			if not seen[tool] then
				seen[tool] = true
				local ok, pkg = pcall(mr.get_package, tool)
				if ok and pkg then
					if not pkg:is_installed() and not pkg:is_installing() then
						installing = installing + 1
						pkg:install({}, function()
							installing = installing - 1
							refresh_lsp()
						end)
					end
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
		end
		pending_tools = {}
		refreshing = false
		if installing == 0 then refresh_lsp() end
	end)
end

---@param filetype string
---@return nil
local function install_for_filetype(filetype)
	if filetype == "" or requested_filetypes[filetype] then return end
	requested_filetypes[filetype] = true

	local state = _G.NvimConfig and _G.NvimConfig.state or {}
	local lang_tools = state.lang_tools or {}
	local seen = {}
	for _, lang in ipairs(lang_filetypes[filetype] or { filetype }) do
		for _, tool in ipairs(lang_tools[lang] or {}) do
			if not seen[tool] then
				seen[tool] = true
				pending_tools[#pending_tools + 1] = tool
			end
		end
	end
	if #pending_tools > 0 then vim.defer_fn(flush_tool_installs, 100) end
end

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
			if not settings:get("lsp.auto_install", true) then return end

			local group = vim.api.nvim_create_augroup("NvimEnterpriseLazyMason", { clear = true })
			vim.api.nvim_create_autocmd("FileType", {
				group = group,
				desc = "Mason: install tools for the opened language only",
				callback = function(ev)
					install_for_filetype(vim.bo[ev.buf].filetype)
				end,
			})
			if vim.bo.filetype ~= "" then install_for_filetype(vim.bo.filetype) end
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
