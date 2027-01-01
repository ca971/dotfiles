---@file lua/plugins/ai/sidekick.lua
---@description Sidekick — AI CLI terminal, context prompts and Copilot Next Edit Suggestions
---@module "plugins.ai.sidekick"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2027-01-01
---
---@see core.settings Settings (ai.enabled, plugins.sidekick.enabled)
---@see core.icons Shared icon definitions
---@see plugins.ai.codecompanion Chat, inline edits and MCP integration
---@see plugins.ui.snacks Snacks picker and terminal integration
---
---@see https://github.com/folke/sidekick.nvim
---
-- GUARD

local settings_ok, settings = pcall(require, "core.settings")
if settings_ok then
	if not settings:is_plugin_enabled("sidekick") then return {} end
	if not settings:has_feature("ai") then return {} end
	if not settings:get("ai.enabled", false) then return {} end
end

local icons_ok, icons = pcall(require, "core.icons")
local ai_icon = (icons_ok and icons.misc and icons.misc.AI) or "󰧑"

--- Check whether the Copilot language server is installed.
---@return boolean available
local function copilot_available()
	return vim.fn.executable("copilot-language-server") == 1
end

-- PLUGIN SPEC

return {
	"folke/sidekick.nvim",
	event = { "InsertEnter" },
	cmd = { "Sidekick" },

	keys = {
		{
			"<leader>iT",
			function()
				require("sidekick.cli").toggle()
			end,
			desc = ai_icon .. " Toggle AI CLI",
		},
		{
			"<leader>iL",
			function()
				require("sidekick.cli").select({ filter = { installed = true } })
			end,
			desc = ai_icon .. " Select AI CLI",
		},
		{
			"<leader>iK",
			function()
				require("sidekick.cli").close()
			end,
			desc = ai_icon .. " Close AI CLI",
		},
		{
			"<leader>iX",
			function()
				require("sidekick.cli").send({ msg = "{this}" })
			end,
			mode = { "n", "x" },
			desc = ai_icon .. " Send this to AI CLI",
		},
		{
			"<leader>iY",
			function()
				require("sidekick.cli").send({ msg = "{file}" })
			end,
			desc = ai_icon .. " Send file to AI CLI",
		},
		{
			"<leader>iZ",
			function()
				require("sidekick.cli").send({ msg = "{selection}" })
			end,
			mode = { "x" },
			desc = ai_icon .. " Send selection to AI CLI",
		},
		{
			"<leader>iR",
			function()
				require("sidekick.cli").prompt()
			end,
			mode = { "n", "x" },
			desc = ai_icon .. " AI CLI prompt library",
		},
		{
			"<leader>iN",
			function()
				require("sidekick.cli").toggle({ name = "claude", focus = true })
			end,
			desc = ai_icon .. " Toggle Claude CLI",
		},
		{
			"<C-.>",
			function()
				require("sidekick.cli").focus()
			end,
			mode = { "n", "t", "i", "x" },
			desc = ai_icon .. " Focus AI CLI",
		},
	},

	opts = {
		-- Next Edit Suggestions require the Copilot language server and a
		-- Copilot session. Keep NES dormant when the server is not installed;
		-- the CLI integration works independently.
		nes = {
			enabled = function(buf)
				return copilot_available() and vim.g.sidekick_nes ~= false and vim.b[buf].sidekick_nes ~= false
			end,
		},
		cli = {
			picker = "snacks",
			watch = true,
			mux = { enabled = false },
		},
	},

	config = function(_, opts)
		require("sidekick").setup(opts)
		if copilot_available() then vim.lsp.enable("copilot") end
	end,
}
