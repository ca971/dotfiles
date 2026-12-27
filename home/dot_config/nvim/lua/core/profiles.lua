---@file lua/core/profiles.lua
---@description Host profile registry and resolver.
---@module "core.profiles"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see scripts/generate.py (writes lua/generated/host_profile.lua)
---@see definitions/profiles.toml (dotfiles source of truth)

local M = {}

--- Default host profile used when no generated profile is available.
---@type string
M.DEFAULT = "workstation"

--- Canonical host profiles, from the least to the most capable.
---@type string[]
M.NAMES = { "minimal", "server", "workstation" }

---@type table<string, boolean>
local managed = {}
for _, name in ipairs(M.NAMES) do
	managed[name] = true
end

--- Check whether a name is one of the dotfiles-managed host profiles.
---@param name any Candidate profile name
---@return boolean managed
function M.is_managed(name)
	return type(name) == "string" and managed[name] == true
end

--- Resolve the active host profile from the generated dotfiles artifact.
---
--- The generated file is written by `scripts/generate.py` from the active
--- profile in `definitions/profiles.toml`. When the file is absent (for
--- example in an isolated test), the default profile name is returned with
--- an empty feature list.
---@return string name Active host profile name
---@return string[] features Effective dotfiles toolchain features
function M.current()
	local ok, generated = pcall(require, "generated.host_profile")
	if ok and type(generated) == "table" and type(generated.name) == "string" and generated.name ~= "" then
		local features = type(generated.features) == "table" and generated.features or {}
		return generated.name, features
	end
	return M.DEFAULT, {}
end

--- Return a copy of the active host profile's effective feature list.
---
--- Features come from the generated `host_profile` module, which includes
--- the profile's own features plus any `DOTFILES_FEATURES` extras. Returns
--- an empty list when no generated profile is available.
---@return string[] features Effective feature names
function M.features()
	local _, features = M.current()
	local copy = {}
	for _, feature in ipairs(features) do
		if type(feature) == "string" then copy[#copy + 1] = feature end
	end
	return copy
end

--- Check whether the active host profile provides a feature.
---@param name any Candidate feature name
---@return boolean present `true` when the generated feature list contains `name`
function M.has_feature(name)
	if type(name) ~= "string" then return false end
	for _, feature in ipairs(M.features()) do
		if feature == name then return true end
	end
	return false
end

--- Return a copy of the canonical host profile names.
---@return string[] names Profile names
function M.list()
	local names = {}
	for _, name in ipairs(M.NAMES) do
		names[#names + 1] = name
	end
	return names
end

return M
