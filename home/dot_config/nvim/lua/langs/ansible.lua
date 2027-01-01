---@file lua/langs/ansible.lua
---@description Ansible — Playbook execution, vault, galaxy, LSP, formatter, linter
---@module "langs.ansible"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings              Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps               Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons                 Icon provider (`lang.ansible`, `dev`, `ui`, `diagnostics`)
---@see core.mini-align-registry   Alignment preset registration for Ansible YAML
---@see langs.python               Python support (Ansible runtime dependency)
---@see langs.yaml                 YAML support (shared treesitter / formatter tooling)
---
-- GUARD
--
-- Early return if Ansible support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("ansible") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

---@type string Ansible Nerd Font icon (trailing whitespace stripped)
local ans_icon = icons.lang.ansible:gsub("%s+$", "")

-- WHICH-KEY GROUP
--
-- Registers the <leader>l group as " Ansible" in which-key for
-- yaml.ansible buffers. All lang_map() calls below bind into this group.

keys.lang_group("yaml.ansible", "Ansible", ans_icon)

require("langs.ansible.keymaps")

-- FILETYPE DETECTION (TOP LEVEL)
--
-- Ansible playbooks and role files use YAML syntax but need the
-- dedicated yaml.ansible filetype for ansiblels and ansible-lint.

local ansible_patterns = {}
for _, dir in ipairs({ "playbooks" }) do
	for _, ext in ipairs({ "yml", "yaml" }) do
		ansible_patterns[".*/" .. dir .. "/.*%." .. ext] = "yaml.ansible"
	end
end
for _, name in ipairs({ "playbook", "site" }) do
	for _, ext in ipairs({ "yml", "yaml" }) do
		ansible_patterns[".*/" .. name .. "%." .. ext] = "yaml.ansible"
	end
end
for _, dir in ipairs({ "tasks", "handlers", "vars", "defaults", "meta" }) do
	for _, ext in ipairs({ "yml", "yaml" }) do
		ansible_patterns[".*/roles/.*/" .. dir .. "/.*%." .. ext] = "yaml.ansible"
	end
end
vim.filetype.add({ pattern = ansible_patterns })

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations. Each spec adds only the Ansible-specific
-- parts (servers, formatters, linters, parsers).
--
-- Loading strategy:
-- │ Plugin             │ How it lazy-loads for Ansible                │
-- │ nvim-lspconfig     │ opts merge (ansiblels added to servers)      │
-- │ mason.nvim         │ opts merge (tools added to ensure_installed) │
-- │ conform.nvim       │ opts merge (formatters_by_ft.yaml.ansible)   │
-- │ nvim-lint          │ opts merge (linters_by_ft.yaml.ansible)      │
-- │ nvim-treesitter    │ opts merge (parsers added to ensure_installed)│

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for Ansible
return {
	-- ── LSP SERVER ─────────────────────────────────────────────────────
	-- ansiblels: Ansible Language Server providing completions for
	-- module names, module options, Jinja2 filters, and role/collection
	-- references. Includes built-in ansible-lint integration.
	--
	-- Key settings:
	-- • useFullyQualifiedCollectionNames: enforce FQCN for all modules
	-- • validation.lint.enabled: run ansible-lint through the LSP
	-- • completion.provideRedirectModules: suggest module redirects
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				ansiblels = {
					settings = {
						ansible = {
							ansible = {
								useFullyQualifiedCollectionNames = true,
							},
							validation = {
								enabled = true,
								lint = {
									enabled = true,
									path = "ansible-lint",
								},
							},
							python = {
								interpreterPath = "python3",
							},
							completion = {
								provideRedirectModules = true,
								provideModuleOptionAliases = true,
							},
						},
					},
				},
			},
		},
		init = function()
			-- ── Filetype detection ──────────────────────────────────
			-- Ansible YAML files use the compound filetype "yaml.ansible"
			-- which inherits YAML treesitter/indent support while enabling
			-- Ansible-specific LSP and linting.
			--
			-- Pattern matching covers the standard Ansible project layout:
			-- playbooks/, roles/*/tasks|handlers|defaults|vars|meta/,
			-- inventory/, group_vars/, host_vars/
			vim.filetype.add({
				pattern = {
					[".*/playbooks?/.+%.ya?ml"] = "yaml.ansible",
					[".*/roles/.+/tasks/.+%.ya?ml"] = "yaml.ansible",
					[".*/roles/.+/handlers/.+%.ya?ml"] = "yaml.ansible",
					[".*/roles/.+/defaults/.+%.ya?ml"] = "yaml.ansible",
					[".*/roles/.+/vars/.+%.ya?ml"] = "yaml.ansible",
					[".*/roles/.+/meta/.+%.ya?ml"] = "yaml.ansible",
					[".*/inventory/.+%.ya?ml"] = "yaml.ansible",
					[".*/group_vars/.+%.ya?ml"] = "yaml.ansible",
					[".*/host_vars/.+%.ya?ml"] = "yaml.ansible",
				},
				filename = {
					["ansible.cfg"] = "ini",
				},
			})

			-- ── Buffer-local options for Ansible YAML files ──────────
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "yaml.ansible" },
				callback = function()
					local opt = vim.opt_local

					-- ── Layout ────────────────────────────────────────
					opt.wrap = false
					opt.colorcolumn = "120"
					opt.textwidth = 120
					opt.conceallevel = 0

					-- ── Indentation (YAML standard: 2 spaces) ────────
					opt.tabstop = 2
					opt.shiftwidth = 2
					opt.softtabstop = 2
					opt.expandtab = true

					-- ── Line numbers ──────────────────────────────────
					opt.number = true
					opt.relativenumber = true

					-- ── Folding (treesitter-based) ────────────────────
					opt.foldmethod = "expr"
					opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
					opt.foldlevel = 99

					-- ── Comments ──────────────────────────────────────
					opt.commentstring = "# %s"
				end,
				desc = "NvimEnterprise: Ansible YAML buffer options",
			})
		end,
	},

	-- ── MASON TOOLS ────────────────────────────────────────────────────
	-- Ensures Ansible Language Server, ansible-lint, and Prettier are
	-- installed and managed by Mason.
	{
		"williamboman/mason.nvim",
		opts = {
			ensure_installed = {
				"ansible-language-server",
				"ansible-lint",
				"prettier",
			},
		},
	},

	-- ── FORMATTER ──────────────────────────────────────────────────────
	-- Prettier for Ansible YAML files. Prettier auto-detects YAML syntax
	-- and handles Jinja2 template strings within YAML values.
	{
		"stevearc/conform.nvim",
		optional = true,
		opts = {
			formatters_by_ft = {
				["yaml.ansible"] = { "prettier" },
			},
		},
	},

	-- ── LINTER ─────────────────────────────────────────────────────────
	-- ansible-lint via nvim-lint for inline diagnostics.
	-- Complements the LSP's built-in lint integration with additional
	-- rules and configurable profiles (.ansible-lint config file).
	--
	-- NOTE: Uses "ansible_lint" (underscore) as the linter name per
	-- nvim-lint's naming convention.
	{
		"mfussenegger/nvim-lint",
		optional = true,
		opts = {
			linters_by_ft = {
				["yaml.ansible"] = { "ansible_lint" },
			},
		},
	},

	-- ── TREESITTER PARSERS ─────────────────────────────────────────────
	-- yaml: syntax highlighting, folding, indentation for Ansible files
	-- json: ansible-lint config (.ansible-lint.json), Galaxy metadata
	--       (galaxy.yml → JSON schema), inventory plugins
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"yaml",
				"json",
			},
		},
	},
}
