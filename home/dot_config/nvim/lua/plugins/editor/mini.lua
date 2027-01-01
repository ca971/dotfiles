---@file lua/plugins/editor/mini.lua
---@description mini.nvim — single monorepo plugin hosting icons, ai, pairs, surround and align
---@module "plugins.editor.mini"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2027-01-01
---
---@see core.settings              Plugin enable/disable flags
---@see core.icons                 Shared icon definitions
---@see core.mini-align-registry   Alignment preset registration system
---@see plugins.editor.mini-align.core    Alignment helpers and presets
---@see plugins.editor.mini-align.commands Alignment commands and autocmds
---@see https://github.com/nvim-mini/mini.nvim
---
-- GUARD
local settings = require("core.settings")
local icons = require("core.icons")

local icons_enabled = settings:is_plugin_enabled("mini_icons")
local ai_enabled = settings:is_plugin_enabled("mini_ai")
local pairs_enabled = settings:is_plugin_enabled("mini_pairs")
local surround_enabled = settings:is_plugin_enabled("mini_surround")
local align_enabled = settings:is_plugin_enabled("mini_align")

if not (icons_enabled or ai_enabled or pairs_enabled or surround_enabled or align_enabled) then return {} end

---@return nil
local function setup_icons()
	if not icons_enabled then return end
	require("mini.icons").setup({
		file = {
			[".keep"] = { glyph = "󰊢", hl = "MiniIconsGrey" },
			["devcontainer.json"] = { glyph = "", hl = "MiniIconsAzure" },
		},
		filetype = {
			dotenv = { glyph = "", hl = "MiniIconsYellow" },
		},
	})
end

---@return nil
local function setup_ai()
	if not ai_enabled then return end
	local ai = require("mini.ai")

	---@type table
	local opts = {
		n_lines = 500,
		search_method = "cover_or_next",
		silent = false,
		mappings = {
			around = "a",
			inside = "i",
			around_next = "an",
			inside_next = "in",
			around_last = "al",
			inside_last = "il",
			goto_left = "g[",
			goto_right = "g]",
		},
	}

	-- ── Custom text objects ──────────────────────────────────────────
	-- stylua: ignore
	opts.custom_textobjects = {
		-- Code blocks: if/for/while/loops/conditionals
		o = ai.gen_spec.treesitter({
			a = { "@block.outer", "@conditional.outer", "@loop.outer" },
			i = { "@block.inner", "@conditional.inner", "@loop.inner" },
		}),

		-- Functions
		f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),

		-- Classes
		c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),

		-- HTML/JSX tags: <div class="x">...</div>
		t = { "<([%p%w]-)%f[^<%w][^<>]->.-</%1>", "^<.->().googletag()-()$" },

		-- Digit sequences: 42, 3.14, 0xFF
		d = { "%f[%d]%d+" },

		-- CamelCase / snake_case word parts: "get" in "getUser"
		e = {
			{ "%u[%l%d]+%f[^%l%d]", "%f[%S][%l%d]+%f[^%l%d]", "%f[%P][%l%d]+%f[^%l%d]", "^[%l%d]+%f[^%l%d]" },
			"^().*()$",
		},

		-- Function calls including dot notation: vim.fn.expand()
		u = ai.gen_spec.function_call(),

		-- Function calls without dot notation: expand()
		U = ai.gen_spec.function_call({ name_pattern = "[%w_]" }),
	}

	require("mini.ai").setup(opts)
end

---@return nil
local function setup_pairs()
	if not pairs_enabled then return end
	require("mini.pairs").setup({
		modes = {
			insert = true,
			command = true,
			terminal = false,
		},
		skip_next = [=[[%w%%%'%[%"%.%`%$]]=],
		skip_ts = { "string" },
		skip_unbalanced = true,
		markdown = true,
	})
end

---@return nil
local function setup_surround()
	if not surround_enabled then return end
	require("mini.surround").setup({
		mappings = {
			add = "gsa",
			delete = "gsd",
			find = "gsf",
			find_left = "gsF",
			highlight = "gsh",
			replace = "gsr",
			update_n_lines = "gsn",
			suffix_last = "l",
			suffix_next = "n",
		},
		n_lines = 50,
		respect_selection_type = false,
		custom_surroundings = nil,
		highlight_duration = 500,
		search_method = "cover",
	})
end

---@return nil
local function setup_align()
	if not align_enabled then return end

	local core = require("plugins.editor.mini-align.core")
	local apply_highlights = core.apply_highlights
	local get_mini_align = core.get_mini_align
	local notify = core.notify
	local register_which_key_group = core.register_which_key_group
	local setup_keymaps = core.setup_keymaps

	local commands = require("plugins.editor.mini-align.commands")
	local export_lualine_component = commands.export_lualine_component
	local setup_autocommands = commands.setup_autocommands
	local setup_user_commands = commands.setup_user_commands

	-- ── 1. Highlights ────────────────────────────────────────────────
	apply_highlights()

	-- ── 2. mini.align setup ──────────────────────────────────────────
	require("mini.align").setup({
		mappings = {
			start = "ga",
			start_with_preview = "gA",
		},

		-- Interactive modifiers active after pressing ga/gA.
		modifiers = {
			["s"] = function(_, opts)
				local input = MiniAlign.user_input(icons.ui.Search .. "  Split pattern: ")
				if input == nil then return end
				opts.split_pattern = input
			end,

			["j"] = function(_, opts)
				---@type table<string, string>
				local cycle = { left = "right", right = "center", center = "none", none = "left" }
				opts.justify_side = cycle[opts.justify_side] or "left"
				---@type table<string, string>
				local icon_map = {
					left = icons.ui.BoldArrowLeft,
					right = icons.ui.BoldArrowRight,
					center = "|",
					none = icons.ui.Close,
				}
				notify(
					string.format("Justification -> %s  %s", icon_map[opts.justify_side] or "?", opts.justify_side),
					vim.log.levels.INFO,
					icons.ui.Pencil
				)
			end,

			["t"] = function(steps)
				local ma = get_mini_align()
				if not ma then return end
				table.insert(steps.pre_justify, ma.gen_step.trim())
				notify("Trim whitespace enabled", vim.log.levels.INFO, icons.ui.BoldClose)
			end,

			["p"] = function(steps)
				local ma = get_mini_align()
				if not ma then return end
				table.insert(steps.pre_justify, ma.gen_step.pair())
				notify("Pair parts enabled", vim.log.levels.INFO, icons.ui.Code)
			end,

			["f"] = function(steps)
				local input = MiniAlign.user_input(icons.ui.Search .. "  Filter (Lua pattern): ")
				if not input or input == "" then return end
				local ma = get_mini_align()
				if not ma then return end
				table.insert(steps.pre_justify, ma.gen_step.filter(input))
				notify(string.format("Filter: %s", input), vim.log.levels.INFO, icons.ui.Search)
			end,

			["i"] = function(steps)
				local input = MiniAlign.user_input(icons.ui.Search .. "  Ignore split pattern: ")
				if not input or input == "" then return end
				local ma = get_mini_align()
				if not ma then return end
				table.insert(steps.pre_justify, ma.gen_step.ignore_split({ input }))
				notify(string.format("Ignoring '%s' in split", input), vim.log.levels.INFO, icons.diagnostics.Info)
			end,

			["m"] = function(steps)
				local input = MiniAlign.user_input(icons.ui.Pencil .. "  Merge delimiter: ")
				if input == nil then return end
				local ma = get_mini_align()
				if not ma then return end
				table.insert(steps.pre_justify, ma.gen_step.merge(input))
				notify(string.format("Merge delimiter: '%s'", input), vim.log.levels.INFO, icons.ui.Code)
			end,

			["\b"] = function(steps)
				if #steps.pre_justify > 0 then
					table.remove(steps.pre_justify)
					notify("Last modifier removed", vim.log.levels.WARN, icons.ui.BoldClose)
				end
			end,
		},

		options = {
			split_pattern = "",
			justify_side = "left",
			merge_delimiter = "",
		},

		steps = {
			pre_split = {},
			split = nil,
			pre_justify = {},
			justify = nil,
			pre_merge = {},
			merge = nil,
		},

		silent = false,
	})

	-- ── 3–7. Post-setup initialization ───────────────────────────────
	register_which_key_group()
	setup_keymaps()
	setup_autocommands()
	setup_user_commands()
	export_lualine_component()
end

---@type lazy.PluginSpec
local spec = {
	"echasnovski/mini.nvim",
	version = false,

	-- Load once on the first real buffer or after startup. Every module is
	-- configured below; modules disabled in settings stay untouched.
	event = { "BufReadPost", "BufNewFile", "VeryLazy" },

	dependencies = {
		{ "nvim-treesitter/nvim-treesitter-textobjects" },
		{ "folke/which-key.nvim", optional = true },
	},

	-- INIT — package.preload mock (runs before plugin loads)
	-- Redirects nvim-web-devicons calls to mini.icons' compatibility layer.
	init = function()
		if not icons_enabled then return end
		---@diagnostic disable-next-line: duplicate-set-field
		package.preload["nvim-web-devicons"] = function()
			require("mini.icons").mock_nvim_web_devicons()
			return package.loaded["nvim-web-devicons"]
		end
	end,

	config = function()
		setup_icons()
		setup_ai()
		setup_pairs()
		setup_surround()
		setup_align()
	end,
}

if icons_enabled then spec.specs = { { "nvim-tree/nvim-web-devicons", enabled = false, optional = true } } end

return spec
