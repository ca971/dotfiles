---@file lua/users/server/settings.lua
---@description Server host profile — terminal-oriented defaults without desktop-only extras.
---@module "users.server.settings"
---@license MIT
---
---@see core.profiles
---@see core.settings

---@type NvimEnterpriseSettings
return {
	ui = {
		animations = false,
	},

	lsp = {
		-- Servers should not silently download language servers.
		auto_install = false,
	},

	ai = {
		enabled = false,
	},

	lazyvim_extras = {
		enabled = false,
	},

	plugins = {
		dashboard = { enabled = false },
		no_neck_pain = { enabled = false },
		presenting = { enabled = false },
	},
}
