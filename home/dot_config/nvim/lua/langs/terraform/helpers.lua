---@file lua/langs/terraform/helpers.lua
---@description Terraform CLI helpers, filetype detection and buffer options.
---@module "langs.terraform.helpers"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12
---
---@see langs.terraform.keymaps Terraform buffer-local keymaps consuming these helpers

-- HELPERS
--
-- Utility functions used by keymaps throughout this module.
-- All functions are module-local and not exposed to consumers.

--- Detect the Terraform / OpenTofu CLI binary.
---
--- Resolution order:
--- 1. `tofu` → OpenTofu (open-source fork, preferred)
--- 2. `terraform` → HashiCorp Terraform
--- 3. `nil` → not found
---
--- ```lua
--- local cmd = tf_cmd()
--- if cmd then
---   vim.cmd.terminal(cmd .. " plan")
--- end
--- ```
---
---@return string|nil cmd The CLI binary name, or `nil` if not found
---@private
local function tf_cmd()
	if vim.fn.executable("tofu") == 1 then return "tofu" end
	if vim.fn.executable("terraform") == 1 then return "terraform" end
	return nil
end

--- Detect the CLI and notify the user if not found.
---
--- Wraps `tf_cmd()` with a user-facing error notification.
--- All keymaps should call this instead of `tf_cmd()` directly
--- to ensure consistent error messaging.
---
---@return string|nil cmd The CLI binary name, or `nil` (with notification)
---@private
local function check_tf()
	local cmd = tf_cmd()
	if not cmd then vim.notify("terraform/tofu not found in PATH", vim.log.levels.ERROR, { title = "Terraform" }) end
	return cmd
end

--- Check whether the project has been initialized (`.terraform/` exists).
---
--- Plan and Apply require initialization. This guard prevents confusing
--- error messages from the CLI by checking upfront.
---
---@return boolean initialized `true` if `.terraform/` directory exists in CWD
---@private
local function is_initialized()
	return vim.fn.isdirectory(vim.fn.getcwd() .. "/.terraform") == 1
end

--- Guard that checks initialization and notifies if needed.
---
--- Combines `check_tf()` and `is_initialized()` for keymaps that
--- require both the CLI and an initialized project.
---
---@return string|nil cmd The CLI binary name, or `nil` (with notification)
---@private
local function check_tf_initialized()
	local cmd = check_tf()
	if not cmd then return nil end
	if not is_initialized() then
		vim.notify("Run init first (terraform init)", vim.log.levels.WARN, { title = "Terraform" })
		return nil
	end
	return cmd
end

-- FILETYPE DETECTION (TOP LEVEL)
--
-- Registered at module load time (outside lazy specs) to guarantee
-- execution before any FileType event fires, regardless of lazy.nvim
-- init order. This is a deliberate design decision — see header docs.

vim.filetype.add({
	extension = {
		tf = "terraform",
		tfvars = "terraform-vars",
		hcl = "hcl",
		tfstate = "json",
	},
	filename = {
		[".terraformrc"] = "hcl",
		["terraform.rc"] = "hcl",
		[".terraform.lock.hcl"] = "hcl",
	},
	pattern = {
		[".*%.tfbackend"] = "hcl",
	},
})

-- BUFFER OPTIONS (TOP LEVEL)
--
-- Registered at module load time (outside lazy specs) for the same
-- reason as filetype detection above. Applies to terraform,
-- terraform-vars, and hcl filetypes.

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("TerraformBufferOptions", { clear = true }),
	pattern = { "terraform", "terraform-vars", "hcl" },
	callback = function()
		local opt = vim.opt_local

		opt.wrap = false
		opt.colorcolumn = "120"
		opt.textwidth = 120

		opt.tabstop = 2
		opt.shiftwidth = 2
		opt.softtabstop = 2
		opt.expandtab = true

		opt.number = true
		opt.relativenumber = true

		opt.foldmethod = "expr"
		opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
		opt.foldlevel = 99

		opt.commentstring = "# %s"
	end,
})

return {
	tf_cmd = tf_cmd,
	check_tf = check_tf,
	is_initialized = is_initialized,
	check_tf_initialized = check_tf_initialized,
}
