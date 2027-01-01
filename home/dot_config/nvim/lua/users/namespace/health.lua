---@file lua/users/namespace/health.lua
---@description Health check implementation for user namespaces.
---@module "users.namespace.health"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2027-01-01
---
---@see users.namespace User namespace class consuming this check
local utils = require("core.utils")
local platform = require("core.platform")

return function(ns)
	local checks = {}

	--- Add a check result to the report.
	---@param name string Check name
	---@param ok boolean Whether the check passed
	---@param detail string Human-readable detail
	local function add(name, ok, detail)
		checks[#checks + 1] = {
			name = name,
			status = ok and "ok" or "error",
			detail = detail,
		}
	end

	-- ── Check 1: Directory exists ─────────────────────────────────────
	add("Directory", ns:exists(), ns.path)

	-- ── Check 2: init.lua ─────────────────────────────────────────────
	if utils.file_exists(ns.init_path) then
		local ok, err = pcall(dofile, ns.init_path)
		add("init.lua", ok, ok and "Loads without errors" or tostring(err))
	else
		add("init.lua", false, "File missing")
	end

	-- ── Check 3: settings.lua ─────────────────────────────────────────
	if utils.file_exists(ns.settings_path) then
		local ok, result = pcall(dofile, ns.settings_path)
		if ok and type(result) == "table" then
			add("settings.lua", true, string.format("Valid table (%d keys)", utils.tbl_count(result)))
		else
			add("settings.lua", false, ok and "Does not return a table" or tostring(result))
		end
	else
		add("settings.lua", false, "File missing")
	end

	-- ── Check 4: keymaps.lua ──────────────────────────────────────────
	if utils.file_exists(ns.keymaps_path) then
		local ok, result = pcall(dofile, ns.keymaps_path)
		if ok and type(result) == "table" and result.setup then
			add("keymaps.lua", true, "Valid module with setup()")
		else
			add("keymaps.lua", false, ok and "Missing setup() function" or tostring(result))
		end
	else
		add("keymaps.lua", false, "File missing")
	end

	-- ── Check 5: plugins/ ─────────────────────────────────────────────
	if utils.dir_exists(ns.plugins_path) then
		local files = utils.list_dir(ns.plugins_path, "file")
		local lua_count = 0
		local errors = {}
		for _, f in ipairs(files) do
			if utils.ends_with(f, ".lua") then
				lua_count = lua_count + 1
				local fpath = platform:path_join(ns.plugins_path, f)
				local ok, err = pcall(dofile, fpath)
				if not ok then errors[#errors + 1] = f .. ": " .. tostring(err) end
			end
		end
		if #errors > 0 then
			add("plugins/", false, string.format("%d files, %d errors: %s", lua_count, #errors, errors[1]))
		else
			add("plugins/", true, string.format("%d plugin files, all valid", lua_count))
		end
	else
		add("plugins/", false, "Directory missing")
	end

	-- ── Check 6: Metadata ─────────────────────────────────────────────
	local meta = ns:load_meta()
	add(
		"Metadata",
		meta.created_at ~= nil,
		meta.created_at and string.format("Created %s, %d switches", meta.created_at, meta.switch_count or 0)
			or "No metadata (legacy namespace)"
	)

	-- ── Overall result ────────────────────────────────────────────────
	local all_ok = true
	for _, c in ipairs(checks) do
		if c.status ~= "ok" then
			all_ok = false
			break
		end
	end

	return { ok = all_ok, checks = checks }
end
