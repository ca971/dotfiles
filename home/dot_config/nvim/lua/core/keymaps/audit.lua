---@file lua/core/keymaps/audit.lua
---@description Keymap registry audit, prefix-conflict health check and language group accessors.
---@module "core.keymaps.audit"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12
---
---@see core.keymaps Keymap registry, setup and conflict detection

return function(M)
	-- AUDIT & DEBUGGING
	--
	-- Tools for reviewing the full keymap landscape:
	-- • audit(): dumps registry to a scratch buffer, grouped by source
	-- • check_health(): detects prefix conflicts using termcode comparison
	-- • get_lang_groups(): returns registered language groups for display

	--- Print all registered keymaps to a scratch buffer, grouped by source module.
	---
	--- Opens a vertical split with a read-only buffer containing:
	--- - Total keymap count and language group/keymap summary
	--- - All keymaps sorted by source module then by registry key
	--- - Language-specific keymaps with their filetype icons
	---
	--- **Usage:** `:lua require("core.keymaps").audit()`
	function M.audit()
		---@type table<string, { key: string, desc: string }[]>
		local by_source = {}
		for key, entry in pairs(M._registry) do
			local src = entry.source
			if not by_source[src] then by_source[src] = {} end
			by_source[src][#by_source[src] + 1] = {
				key = key,
				desc = entry.desc,
			}
		end

		---@type string[]
		local lines = {
			"========================================",
			"       Keymap Registry Audit            ",
			"========================================",
			"",
			string.format("Total keymaps registered: %d", vim.tbl_count(M._registry)),
			string.format("Language groups: %d", vim.tbl_count(M._lang_groups)),
			string.format("Language keymaps: %d filetypes", vim.tbl_count(M._lang_maps)),
			"",
		}

		local sources = vim.tbl_keys(by_source)
		table.sort(sources)

		for _, src in ipairs(sources) do
			local entries = by_source[src]
			table.sort(entries, function(a, b)
				return a.key < b.key
			end)
			lines[#lines + 1] = string.format("-- %s (%d) --", src, #entries)
			for _, entry in ipairs(entries) do
				lines[#lines + 1] = string.format("  %-30s  %s", entry.key, entry.desc)
			end
			lines[#lines + 1] = ""
		end

		if next(M._lang_maps) then
			lines[#lines + 1] = "-- Language Keymaps --"
			for ft, maps in pairs(M._lang_maps) do
				local lg = M._lang_groups[ft]
				local ft_icon = lg and (lg.icon .. " ") or ""
				lines[#lines + 1] = string.format("  %s%s: %d keymaps", ft_icon, ft, #maps)
				for _, km in ipairs(maps) do
					lines[#lines + 1] = string.format("    %-20s  %s", km.lhs, km.opts.desc or "(no desc)")
				end
			end
			lines[#lines + 1] = ""
		end

		local buf = vim.api.nvim_create_buf(false, true)
		vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
		vim.api.nvim_set_option_value("modifiable", false, { buf = buf })
		vim.api.nvim_set_option_value("bufhidden", "wipe", { buf = buf })
		vim.api.nvim_set_option_value("filetype", "keymapaudit", { buf = buf })
		vim.cmd.vsplit()
		vim.api.nvim_win_set_buf(0, buf)
	end

	--- Detect prefix conflicts in the keymap registry.
	---
	--- A prefix conflict occurs when one key sequence is both a direct mapping
	--- and a prefix for longer mappings in the same mode. While which-key
	--- handles these gracefully via timeout, they may indicate unintentional
	--- keymap design issues.
	---
	--- Uses `vim.api.nvim_replace_termcodes()` to compare actual internal
	--- byte representations, avoiding false positives from raw string matching.
	---
	--- **Usage:** `:lua require("core.keymaps").check_health()`
	function M.check_health()
		local all_keys = vim.tbl_keys(M._registry)
		table.sort(all_keys)

		--- Convert a key sequence to its internal byte representation.
		---@param lhs string Key sequence (e.g. `"<leader>ff"`, `"<M-j>"`)
		---@return string internal Internal byte representation
		local function to_internal(lhs)
			return vim.api.nvim_replace_termcodes(lhs, true, true, true)
		end

		---@type string[]
		local conflicts = {}
		for i, k1 in ipairs(all_keys) do
			local m1, lhs1 = k1:match("^(.)|(.+)$")
			if m1 and lhs1 then
				local internal1 = to_internal(lhs1)
				for j = i + 1, #all_keys do
					local k2 = all_keys[j]
					local m2, lhs2 = k2:match("^(.)|(.+)$")
					if m2 and lhs2 and m1 == m2 then
						local internal2 = to_internal(lhs2)
						if internal2:sub(1, #internal1) == internal1 and #internal2 > #internal1 then
							conflicts[#conflicts + 1] = string.format(
								"  mode '%s': '%s' (%s) <- prefix of -> '%s' (%s)",
								m1,
								lhs1,
								M._registry[k1].desc,
								lhs2,
								M._registry[k2].desc
							)
						end
					end
				end
			end
		end

		if #conflicts > 0 then
			vim.notify(
				string.format("Found %d prefix conflict(s):\n%s", #conflicts, table.concat(conflicts, "\n")),
				vim.log.levels.WARN,
				{ title = "Keymap Health Check" }
			)
		else
			vim.notify("No prefix conflicts detected", vim.log.levels.INFO, { title = "Keymap Health Check" })
		end
	end

	--- Get a deep copy of all registered language groups.
	---
	--- Useful for statusline or dashboard display, where you want to list
	--- which language-specific which-key groups are available.
	---
	--- ```lua
	--- local groups = require("core.keymaps").get_lang_groups()
	--- for ft, info in pairs(groups) do
	---   print(info.icon .. " " .. info.label)  --> " Python"
	--- end
	--- ```
	---
	---@return table<string, core.keymaps.LangGroup> groups Map of filetype to `{label, icon}`
	function M.get_lang_groups()
		return vim.deepcopy(M._lang_groups)
	end
end
