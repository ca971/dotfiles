---@file lua/config/init.lua
---@description Config — configuration layer entry point and orchestration
---@module "config"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.bootstrap Core bootstrap (loads before this module)
---@see core.logger Structured logging (Logger:for_module)
---@see core.settings Settings singleton (active_user, version)
---@see core.platform Platform singleton (OS, summary)
---@see core.icons Centralized icon definitions
---@see config.lazy lazy.nvim bootstrap and plugin initialization
---@see config.settings_manager Settings UI commands registration
---@see config.commands Advanced NvimEnterprise command registration
---@see users User module loader (user-specific keymaps, plugins, settings)
---@see core.profiles Host profile registry and generated active profile
---
local Logger = require("core.logger")
local log = Logger:for_module("config")

-- STEP 1 — CHECK THE MANAGED HOST PROFILE NAMESPACES
--
-- The dotfiles generator selects the active profile. The three canonical
-- profiles ship with the embedded configuration and must always exist;
-- missing profiles are configuration errors, not something to recreate.

local um_ok, user_manager = pcall(require, "users.user_manager")
if um_ok then
	local profiles = require("core.profiles")
	for _, name in ipairs(profiles.NAMES) do
		if not user_manager:exists(name) then log:error("Missing host profile namespace: %s", name) end
	end
else
	log:warn("Could not load user_manager: %s", tostring(user_manager))
end

-- STEP 2 — BOOTSTRAP LAZY.NVIM AND LOAD ALL PLUGINS
--
-- This is the only step NOT wrapped in pcall(). lazy.nvim is a hard
-- dependency — if it fails to bootstrap or initialize, the entire
-- configuration is non-functional and the error should propagate
-- immediately for visibility.

require("config.lazy")

-- STEP 3 — REGISTER SETTINGS MANAGEMENT COMMANDS
--
-- Creates user-facing commands for managing settings, colorschemes,
-- and user profiles. Logged at error level on failure because these
-- commands are important for the configuration UX.

local sm_ok, settings_manager = pcall(require, "config.settings_manager")
if sm_ok then
	settings_manager:register_commands()
else
	log:error("Failed to load settings_manager: %s", tostring(settings_manager))
end

-- STEP 4 — REGISTER ADVANCED NVIMENTERPRISE COMMANDS
--
-- Creates utility commands (:NvimInfo, :NvimHealth, :NvimExtras,
-- :NvimReload, etc.). Logged at warn level on failure because
-- these are convenience commands, not critical functionality.

local cmd_ok, commands = pcall(require, "config.commands")
if cmd_ok then
	commands.setup()
else
	log:warn("Failed to load config.commands: %s", tostring(commands))
end

-- STEP 5 — LOAD ACTIVE USER'S CUSTOMIZATIONS
--
-- Loads the active user's keymaps, plugin overrides, and settings.
-- On failure, the configuration logs the error and skips profile
-- customizations. Host profiles are verified in Step 1.

local users_ok, users = pcall(require, "users")
if users_ok then
	users.setup()
else
	log:warn("Could not load users module: %s", tostring(users))
end

-- STEP 6 — STARTUP NOTIFICATION (DEFERRED)
--
-- Deferred to the User:VeryLazy event to avoid blocking the initial
-- UI render. Logs a summary of the active configuration and sets
-- the global readiness flag for external integrations.

vim.api.nvim_create_autocmd("User", {
	pattern = "VeryLazy",
	once = true,
	callback = function()
		local settings = require("core.settings")
		local platform = require("core.platform")

		log:info(
			"NvimEnterprise v%s ready — User: %s — OS: %s — %s",
			_G.NvimConfig.version,
			settings:get("active_user", "workstation"),
			platform.os,
			platform:summary()
		)

		-- Global readiness flag for external integrations and health checks
		vim.g.nvim_enterprise_ready = true
	end,
})

log:info("Config layer initialized")
