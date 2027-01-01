---@file lua/plugins/code/conform.lua
---@description Conform.nvim — formatter engine with per-language support
---@module "plugins.code.conform"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
local settings = require("core.settings")
if not settings:is_plugin_enabled("conform") then return {} end

-- PERFORMANCE THRESHOLDS

local MAX_FORMAT_FILE_SIZE = 1024 * 1024 -- 1MB
local uv = vim.uv

-- SETTINGS

local format_timeout = settings:get("lsp.format_timeout", 3000)
local format_on_save_enabled = settings:get("lsp.format_on_save", true)

-- PRETTIER PROJECT PLUGINS
--
-- Prettier 3 does not auto-load parser plugins from node_modules. Add the
-- project-local plugin explicitly for filetypes that require one. This
-- override is shared by all filetypes so language-specific options (Markdown
-- prose wrapping, Handlebars parser selection, framework plugins) compose
-- instead of overwriting one another.
local prettier_plugins = {
	astro = "prettier-plugin-astro",
	svelte = "prettier-plugin-svelte",
	solidity = "prettier-plugin-solidity",
}

--- Resolve the ESM entry point of a project-local Prettier plugin.
---@param root string Project root
---@param name string Package directory name
---@return string|nil path Absolute entry path
local function prettier_plugin_entry(root, name)
	local dir = root .. "/node_modules/" .. name
	local ok, lines = pcall(vim.fn.readfile, dir .. "/package.json")
	if not ok or #lines == 0 then return nil end
	local decoded, pkg = pcall(vim.json.decode, table.concat(lines, "\n"))
	if not decoded or type(pkg) ~= "table" then return nil end

	local entry
	if type(pkg.exports) == "string" then
		entry = pkg.exports
	elseif type(pkg.exports) == "table" then
		local dot = pkg.exports["."]
		if type(dot) == "string" then
			entry = dot
		elseif type(dot) == "table" then
			entry = dot.default or dot.import or dot.require
			if type(entry) == "table" then entry = entry.default or entry.import or entry.require end
		end
	end
	entry = entry or pkg.module or pkg.main
	if type(entry) ~= "string" then return nil end
	return dir .. "/" .. entry:gsub("^%./", "")
end

---@param _ conform.FormatterConfig
---@param ctx conform.Context
---@return string[]
local function prettier_prepend_args(_, ctx)
	local ft = vim.bo[ctx.buf].filetype
	local args = {}

	if ft == "handlebars" or ft == "html.handlebars" or (ctx.filename and ctx.filename:match("%.hbs$")) then
		vim.list_extend(args, { "--parser", "glimmer" })
	end
	if ft == "markdown" or ft == "markdown.mdx" then
		vim.list_extend(args, { "--prose-wrap", "always", "--print-width", "80", "--tab-width", "2" })
	end

	local plugin = prettier_plugins[ft]
	if plugin then
		local root = vim.fs.root(ctx.dirname, { "package.json", "node_modules" })
		if root then
			local entry = prettier_plugin_entry(root, plugin)
			if entry and vim.fn.filereadable(entry) == 1 then vim.list_extend(args, { "--plugin", entry }) end
		end
	end
	return args
end

-- LARGE FILE GUARD

---@type table<number, boolean>
local notified_bufs = {}

---@param bufnr number
---@return boolean
local function is_large_file(bufnr)
	local fname = vim.api.nvim_buf_get_name(bufnr)
	if fname == "" then return false end
	local stat = uv.fs_stat(fname)
	if stat and stat.size > MAX_FORMAT_FILE_SIZE then
		if not notified_bufs[bufnr] then
			notified_bufs[bufnr] = true
			vim.schedule(function()
				vim.notify(
					string.format(
						"⚡ Formatting skipped: %s (%.0fKB, max %dKB)",
						fname:match("[^/\\]+$") or fname,
						stat.size / 1024,
						MAX_FORMAT_FILE_SIZE / 1024
					),
					vim.log.levels.INFO,
					{ title = "Conform" }
				)
			end)
		end
		return true
	end
	return false
end

vim.api.nvim_create_autocmd("BufDelete", {
	group = vim.api.nvim_create_augroup("NvimEnterprise_ConformCleanup", { clear = true }),
	callback = function(ev)
		notified_bufs[ev.buf] = nil
	end,
})

-- PLUGIN SPEC

return {
	"stevearc/conform.nvim",
	event = { "BufWritePre" },
	cmd = { "ConformInfo" },
	keys = {
		{
			"<leader>cF",
			function()
				local bufnr = vim.api.nvim_get_current_buf()
				if is_large_file(bufnr) then return end
				require("conform").format({
					async = true,
					lsp_format = "fallback",
					timeout_ms = format_timeout,
				})
			end,
			mode = { "n", "v" },
			desc = "Format buffer",
		},
	},

	---@type conform.setupOpts
	opts = {
		formatters_by_ft = {
			lua = { "stylua" },
		},

		default_format_opts = {
			timeout_ms = format_timeout,
			async = false,
			quiet = false,
			lsp_format = "fallback",
		},

		---@param bufnr number
		---@return conform.FormatOpts|nil
		format_on_save = function(bufnr)
			if not format_on_save_enabled then return nil end
			if vim.b[bufnr].disable_autoformat then return nil end
			if is_large_file(bufnr) then return nil end
			return {
				timeout_ms = format_timeout,
				lsp_format = "fallback",
			}
		end,

		notify_on_error = true,

		formatters = {
			prettier = {
				prepend_args = prettier_prepend_args,
			},
		},
	},
}
