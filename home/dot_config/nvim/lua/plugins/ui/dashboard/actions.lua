---@file lua/plugins/ui/dashboard/actions.lua
---@description Static two-column action definitions for the Nvim Enterprise dashboard.
---@module "plugins.ui.dashboard.actions"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2027-01-01
---
---@see plugins.ui.dashboard Dashboard renderer consuming these actions
---@see plugins.ui.dashboard.constants Dashboard constants
return function(ic)
	-- stylua: ignore start
	return {
		left = {
			{
				title = ic("documents", "FileFind", { after = true }) .. "Workspace",
				items = {
					{ icon = ic("documents", "FileFind"), desc = "Find File",       key = "f", cmd = "lua Snacks.picker.files()" },
					{ icon = ic("ui", "NewFile"),         desc = "New File",        key = "n", cmd = "ene | startinsert" },
					{ icon = ic("ui", "Search"),          desc = "Grep Search",     key = "g", cmd = "lua Snacks.picker.grep()" },
					{ icon = ic("ui", "History"),         desc = "Recent Files",    key = "r", cmd = "lua Snacks.picker.recent()" },
					{ icon = ic("ui", "Lightbulb"),       desc = "Save Session",    key = "S", cmd = "Persisted save" },
					{ icon = ic("ui", "BookMark"),        desc = "Restore Session", key = "s", cmd = "Persisted load_last" },
					{ icon = ic("ui", "Terminal"),        desc = "Toggle Terminal", key = "T", cmd = "lua Snacks.terminal.toggle()" },
				},
			},
			{
				title = ic("ui", "Gear", { after = true }) .. "Config & Tools",
				items = {
					{ icon = ic("ui", "Gear"),          desc = "Settings",      key = "t", cmd = "Settings" },
					{ icon = ic("ui", "Pencil"),        desc = "Edit Config",   key = "E", cmd = "NvimEditConfig" },
					{ icon = ic("misc", "Lazy"),        desc = "Lazy",          key = "l", cmd = "Lazy" },
					{ icon = ic("misc", "Mason"),       desc = "Mason",         key = "M", cmd = "Mason" },
					{ icon = ic("diagnostics", "Info"), desc = "Health Check",  key = "h", cmd = "NvimHealth" },
					{ icon = ic("misc", "Lsp"),         desc = "LSP Info",      key = "L", cmd = "NvimLspInfo" },
					{ icon = ic("ui", "List"),          desc = "All Commands",  key = "c", cmd = "NvimCommands" },
				},
			},
		},
		right = {
			{
				title = ic("ui", "Rocket", { after = true }) .. "Neovim & Diagnostics",
				items = {
					{ icon = ic("ui", "Dashboard"),    desc = "Nvim Info",      key = "i", cmd = "NvimInfo" },
					{ icon = ic("misc", "Lazy"),       desc = "LazyVim Extras", key = "x", cmd = "NvimExtras" },
					{ icon = ic("misc", "Treesitter"), desc = "Languages",      key = "a", cmd = "NvimLanguages" },
					{ icon = ic("ui", "Rocket"),       desc = "Performance",    key = "P", cmd = "NvimPerf" },
					{ icon = ic("ui", "User"),         desc = "Switch User",    key = "u", cmd = "UserSwitch" },
					{ icon = ic("ui", "File"),         desc = "View Log",       key = "V", cmd = "NvimLogView" },
					{ icon = ic("ui", "BoldClose"),    desc = "Clear Log",      key = "C", cmd = "NvimLogClear" },
				},
			},
			{
				title = ic("misc", "AI", { after = true }) .. "AI & Utilities",
				items = {
					{ icon = ic("misc", "AI"),      desc = "AI Chat",        key = "A", cmd = 'lua require("lazy").load({plugins={"codecompanion.nvim"}}); require("codecompanion").chat()' },
					{ icon = ic("misc", "AI"),      desc = "AI Inline",      key = "I", cmd = 'lua require("lazy").load({plugins={"codecompanion.nvim"}}); require("codecompanion").inline()' },
					{ icon = ic("ui", "Gear"),      desc = "MCP Hub",        key = "m", cmd = "MCPHub" },
					{ icon = ic("ui", "Rocket"),    desc = "Restart Nvim",   key = "R", cmd = "NvimRestart" },
					{ icon = ic("ui", "Lock"),      desc = "Git Protocol",   key = "G", cmd = "NvimGitProtocol" },
					{ icon = ic("misc", "Vim"),     desc = "Neovim Version", key = "v", cmd = "NvimVersion" },
					{ icon = ic("ui", "SignOut"),   desc = "Quit Neovim",    key = "q", cmd = "qa" },
				},
			},
		},
	}
	-- stylua: ignore end
end
