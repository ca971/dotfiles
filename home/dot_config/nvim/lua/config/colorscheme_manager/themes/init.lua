---@file lua/config/colorscheme_manager/themes/init.lua
---@description Theme registry data for config.colorscheme_manager.
---@module "config.colorscheme_manager.themes"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12
---
---@see config.colorscheme_manager Theme manager consuming this registry

-- The registry is split into three thematic modules to keep every file
-- below the repository's 800-line limit and make theme reviews easier.
-- `require("config.colorscheme_manager.themes")` keeps returning the
-- merged table, so callers do not need to change.

local groups = {
	require("config.colorscheme_manager.themes.ui"),
	require("config.colorscheme_manager.themes.extra"),
	require("config.colorscheme_manager.themes.classic"),
}

local themes = {}
for _, group in ipairs(groups) do
	themes = vim.tbl_deep_extend("force", themes, group)
end

return themes
