---@file lua/core/health/keymaps.lua
---@description Keymap registry health check (initialization, language groups, conflicts).
---@module "core.health.keymaps"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.health Health check registry (checkhealth nvimenterprise)

return function(helpers)
	local health = vim.health
	local ok = helpers.ok
	local warn = helpers.warn
	local error_msg = helpers.error_msg

	-- Several language modules register keymaps for a filetype name that differs
	-- from the module filename (for example dotnet -> cs).
	---@type table<string, string[]>
	---@private
	local lang_group_aliases = {
		angular = { "htmlangular" },
		ansible = { "yaml.ansible" },
		docker = { "dockerfile", "yaml.docker-compose" },
		dotnet = { "cs" },
		ember = { "handlebars", "html.handlebars" },
		git = { "gitcommit", "gitrebase", "gitconfig" },
		nushell = { "nu" },
	}

	--- Supplementary modules add a nested `lang_group` to existing filetypes
	--- instead of owning a primary group (for example tailwind's `<leader>lw`).
	---@type table<string, boolean>
	---@private
	local supplemental_lang_groups = { tailwind = true }

	-- SECTION 9: KEYMAPS
	--
	-- Comprehensive audit of the keymap system: initialization status,
	-- FileType autocmd registration, which-key integration, registry
	-- stats (global + language-specific), language group alignment with
	-- enabled languages, and prefix conflict detection.
	--
	-- Prefix conflict detection scans all registered keymaps within
	-- the same mode and reports cases where one LHS is a strict prefix
	-- of another (e.g., `<leader>g` vs `<leader>gd`), which can cause
	-- unexpected delays or shadowing in which-key.

	--- Audit the keymap system: initialization, registry, language groups, conflicts.
	---@return nil
	---@private
	local function check_keymaps()
		health.start("NvimEnterprise — Keymaps")

		-- ── 1. Core keymap system initialization ─────────────────────────
		local keys_ok, keys = pcall(require, "core.keymaps")
		if not keys_ok then
			error_msg("Failed to load core.keymaps: " .. tostring(keys))
			return
		end

		if keys._initialized then
			ok("Keymap system initialized")
		else
			error_msg("Keymap system NOT initialized", {
				"keymaps.setup() is called automatically by which-key.lua — no manual call needed",
				"Must be called BEFORE plugin_manager collects specs",
			})
		end

		-- ── 2. FileType autocmd ──────────────────────────────────────────
		local autocmds = vim.api.nvim_get_autocmds({
			group = "CoreKeymapLang",
			event = "FileType",
		})
		if #autocmds > 0 then
			ok("FileType autocmd registered (CoreKeymapLang)")
		else
			error_msg("FileType autocmd NOT found", {
				"keys.setup() may not have been called early enough",
				"keys.setup() creates this autocmd to apply lang keymaps",
			})
		end

		-- ── 3. Which-key integration ─────────────────────────────────────
		local wk_ok = pcall(require, "which-key")
		if wk_ok then
			ok("which-key is loaded")
		else
			warn("which-key not loaded yet (VeryLazy — normal at startup)")
		end

		-- ── 4. Registry stats ────────────────────────────────────────────
		local reg_count = vim.tbl_count(keys._registry)
		ok(string.format("Global keymaps registered: %d", reg_count))

		-- ── 5. Language groups ───────────────────────────────────────────
		local lang_groups = keys._lang_groups
		local group_count = vim.tbl_count(lang_groups)

		if group_count > 0 then
			ok(string.format("%d language group(s) registered:", group_count))
			local sorted = vim.tbl_keys(lang_groups)
			table.sort(sorted)
			for _, ft in ipairs(sorted) do
				local lg = lang_groups[ft]
				ok(string.format("  %s %s (filetype: %s)", lg.icon, lg.label, ft))
			end
		else
			warn("No language groups registered", {
				"Check that langs/*.lua files call keys.lang_group()",
				"Check settings.languages.enabled includes your languages",
			})
		end

		-- ── 6. Language keymaps ──────────────────────────────────────────
		local lang_maps = keys._lang_maps
		local lang_count = vim.tbl_count(lang_maps)

		if lang_count > 0 then
			local sorted = vim.tbl_keys(lang_maps)
			table.sort(sorted)
			for _, ft in ipairs(sorted) do
				local maps = lang_maps[ft]
				ok(string.format("%s: %d keymap(s)", ft, #maps))
				for _, km in ipairs(maps) do
					local mode = type(km.mode) == "table" and table.concat(km.mode, ",") or km.mode
					ok(string.format("  [%s] %-20s %s", mode, km.lhs, km.opts.desc or "(no desc)"))
				end
			end
		else
			warn("No language keymaps registered")
		end

		-- ── 7. Enabled languages sync ────────────────────────────────────
		local settings_ok, settings = pcall(require, "core.settings")
		if settings_ok then
			local enabled = settings:get("languages.enabled", {})
			ok(string.format("Enabled languages: %d", #enabled))

			-- Detect enabled languages with a config file but no lang_group
			local missing = {}
			for _, lang in ipairs(enabled) do
				local has_group = lang_groups[lang] ~= nil
				if not has_group then
					for _, ft in ipairs(lang_group_aliases[lang] or {}) do
						if lang_groups[ft] then
							has_group = true
							break
						end
					end
				end
				if not has_group and not supplemental_lang_groups[lang] then
					local file = vim.fn.stdpath("config") .. "/lua/langs/" .. lang .. ".lua"
					if vim.fn.filereadable(file) == 1 then missing[#missing + 1] = lang end
				end
			end

			if #missing > 0 then
				warn(
					string.format("%d enabled language(s) have a file but no lang_group:", #missing),
					vim.tbl_map(function(l)
						return string.format("langs/%s.lua exists but didn't call keys.lang_group()", l)
					end, missing)
				)
			else
				ok("All lang files with keymaps are properly registered")
			end
		end

		-- ── 8. Prefix conflict detection ─────────────────────────────────
		local all_keys = vim.tbl_keys(keys._registry)
		table.sort(all_keys)
		local conflicts = 0

		for i, k1 in ipairs(all_keys) do
			local m1, lhs1 = k1:match("^(.)│(.+)$")
			if m1 and lhs1 then
				for j = i + 1, #all_keys do
					local k2 = all_keys[j]
					local m2, lhs2 = k2:match("^(.)│(.+)$")
					if m2 and lhs2 and m1 == m2 then
						if lhs2:sub(1, #lhs1) == lhs1 and #lhs2 > #lhs1 then
							warn(
								string.format(
									"Prefix conflict [%s]: '%s' (%s) ← prefix of → '%s' (%s)",
									m1,
									lhs1,
									keys._registry[k1].desc,
									lhs2,
									keys._registry[k2].desc
								)
							)
							conflicts = conflicts + 1
						end
					end
				end
			end
		end

		if conflicts == 0 then ok("No prefix conflicts detected") end
	end

	return check_keymaps
end
