---@file lua/core/health/ai.lua
---@description AI and dot-secrets vault health check.
---@module "core.health.ai"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.health Health check registry (checkhealth nvimenterprise)

return function(helpers)
	local health = vim.health
	local info = helpers.info
	local ok = helpers.ok
	local warn = helpers.warn

	-- SECTION 10: AI & VAULT
	--
	-- Reports the dot-secrets session cache state and how many AI providers have
	-- keys in vim.env. A missing vault or CLI is a warning, never an error: AI is
	-- optional and a fresh machine may not have dot-secrets installed yet.

	--- Check the dot-secrets session cache and AI provider key availability.
	---@return nil
	---@private
	local function check_ai()
		health.start("NvimEnterprise — AI & vault")

		local secrets_ok, secrets = pcall(require, "core.secrets")
		if not secrets_ok then
			warn("core.secrets could not be loaded — AI vault status unavailable")
			return
		end

		local cache = secrets.read_cache()
		local cli = secrets.cli_path()
		local state = cache.state

		if state == "ok" then
			ok(
				string.format(
					"Vault: unlocked — %d variables, expires in %s",
					cache.count or 0,
					secrets.format_remaining(cache.expires)
				)
			)
		elseif state == "expired" then
			warn("Vault: session expired — run `dot-secrets unlock`, then :AIReload")
		elseif state == "corrupt" then
			warn("Vault: cache unreadable — run `dot-secrets unlock`, then :AIReload")
		elseif cli then
			warn("Vault: locked — run `dot-secrets unlock`, then :AIReload")
		else
			warn("Vault: missing — no session cache and dot-secrets CLI not found (PATH / ~/.local/bin)")
		end

		if cli then
			ok("dot-secrets CLI: " .. cli)
		elseif state ~= "locked" then
			warn("dot-secrets CLI not found (PATH / ~/.local/bin)")
		end

		local available, total = secrets.count_keys()
		local configured = {}
		for _, entry in ipairs(secrets.AI_KEYS) do
			if secrets.has_key(entry.env) then configured[#configured + 1] = entry.name end
		end

		if available > 0 then
			ok(string.format("AI providers configured: %d/%d (%s)", available, total, table.concat(configured, ", ")))
		elseif state == "ok" then
			warn("AI providers configured: 0/" .. total .. " — run `dot-secrets unlock` if locked, then :AIReload")
		else
			info("AI providers configured: 0/" .. total)
		end
	end

	return check_ai
end
