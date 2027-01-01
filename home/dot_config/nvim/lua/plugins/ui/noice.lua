---@file lua/plugins/ui/noice.lua
---@description Noice — interactive floating command-line popup
---@module "plugins.ui.noice"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings Plugin enable/disable guard, float_border preference
---@see core.icons Icon provider for command-line titles
---@see plugins.code.cmp Blink completion menu positioned from the Noice cmdline
---
local settings = require("core.settings")
if not settings:is_plugin_enabled("noice") then return {} end

local icons = require("core.icons")

return {
	"folke/noice.nvim",
	event = "VeryLazy",
	dependencies = {
		{ "MunifTanjim/nui.nvim", lazy = true },
	},
	opts = function()
		local border_style = settings:get("ui.float_border", "rounded")

		return {
			cmdline = {
				enabled = true,
				view = "cmdline_popup",
				format = {
					cmdline = {
						pattern = "^:",
						icon = icons.ui.ChevronRight,
						lang = "vim",
						title = " Command ",
					},
					search_down = {
						kind = "search",
						pattern = "^/",
						icon = icons.ui.Search .. " " .. icons.ui.BoldArrowDown,
						lang = "regex",
						title = " Search ↓ ",
					},
					search_up = {
						kind = "search",
						pattern = "^%?",
						icon = icons.ui.Search .. " " .. icons.ui.BoldArrowUp,
						lang = "regex",
						title = " Search ↑ ",
					},
					filter = {
						pattern = "^:%s*!",
						icon = icons.ui.Terminal,
						lang = "bash",
						title = " Shell ",
					},
					lua = {
						pattern = { "^:%s*lua%s+", "^:%s*lua%s*=%s*", "^:%s*=%s*" },
						icon = icons.app.Lua,
						lang = "lua",
						title = " Lua ",
					},
					help = {
						pattern = "^:%s*he?l?p?%s+",
						icon = icons.ui.Note,
						title = " Help ",
					},
					substitute = {
						pattern = "^:%%?s/",
						icon = icons.ui.Pencil,
						lang = "regex",
						title = " Substitute ",
					},
					input = {
						icon = icons.ui.Pencil,
						lang = "text",
						title = " Input ",
					},
				},
			},
			messages = { enabled = false },
			notify = { enabled = false },
			lsp = {
				progress = { enabled = false },
				hover = { enabled = false },
				signature = { enabled = false },
				message = { enabled = false },
			},
			popupmenu = { enabled = false },
			presets = {
				command_palette = true,
				bottom_search = true,
				long_message_to_split = false,
				inc_rename = false,
				lsp_doc_border = false,
			},
			views = {
				cmdline_popup = {
					position = { row = "40%", col = "50%" },
					size = { width = 70, height = "auto" },
					border = { style = border_style, padding = { 0, 1 } },
					win_options = {
						winhighlight = {
							Normal = "NoiceCmdlinePopup",
							FloatBorder = "NoiceCmdlinePopupBorder",
							FloatTitle = "NoiceCmdlinePopupTitle",
							IncSearch = "",
							CurSearch = "",
							Search = "",
						},
						cursorline = false,
					},
				},
			},
		}
	end,
	config = function(_, opts)
		require("noice").setup(opts)
	end,
}
