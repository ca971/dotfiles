---@file lua/nvimenterprise/health.lua
---@description nvimenterprise — :checkhealth provider delegating to core.health.
---@module "nvimenterprise.health"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
local M = {}

function M.check()
	require("core.health").check()
end

return M
