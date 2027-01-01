---@file lua/langs/ruby.lua
---@description Ruby — LSP, formatter, linter, treesitter, DAP & buffer-local keymaps
---@module "langs.ruby"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.settings            Language enable/disable guard (`is_language_enabled`)
---@see core.keymaps             Buffer-local keymap API (`lang_group`, `lang_map`)
---@see core.icons               Shared icon definitions for UI consistency
---@see core.mini-align-registry Alignment preset registration system
---@see langs.python             Python language support (same architecture)
---@see langs.prisma             Prisma language support (same architecture)
---
-- GUARD
--
-- Early return if Ruby support is disabled in core/settings.lua.
-- Returns an empty table so lazy.nvim receives a valid (no-op) spec list.

local settings = require("core.settings")
if not settings:is_language_enabled("ruby") then return {} end

-- IMPORTS

local keys = require("core.keymaps")
local icons = require("core.icons")

---@type string Ruby Nerd Font icon (trailing whitespace stripped)
local rb_icon = icons.lang.ruby:gsub("%s+$", "")

-- WHICH-KEY GROUP
--
-- Registers the <leader>l group label for Ruby buffers.
-- The group is buffer-local and only visible when filetype == "ruby".

keys.lang_group("ruby", "Ruby", rb_icon)

require("langs.ruby.keymaps")

-- LAZY.NVIM PLUGIN SPECS
--
-- All specs are returned as a list and merged by lazy.nvim with the
-- base plugin configurations. Each spec adds only the Ruby-specific
-- parts (servers, formatters, linters, parsers, adapters).
--
-- Loading strategy:
-- │ Plugin             │ How it lazy-loads for Ruby                   │
-- │ nvim-lspconfig     │ opts merge (ruby_lsp server added)          │
-- │ mason.nvim         │ opts merge (ruby-lsp + rubocop ensured)     │
-- │ conform.nvim       │ opts merge (formatters_by_ft.ruby)          │
-- │ nvim-lint          │ opts merge (linters_by_ft.ruby)             │
-- │ nvim-treesitter    │ opts merge (ruby + ERB parsers ensured)     │
-- │ nvim-dap           │ ft = "ruby" (true lazy load, rdbg adapter)  │
--
-- DAP note:
-- • rdbg is NOT available via Mason — install manually: `gem install debug`
-- • The adapter uses a server-based connection on port 38698
-- • Guard checks prevent duplicate adapter/configuration registration

---@return LazyPluginSpec[] specs Lazy.nvim plugin specifications for Ruby
return {
	-- ── LSP SERVER ─────────────────────────────────────────────────────────
	-- ruby_lsp: Shopify's Ruby LSP (completions, diagnostics, formatting,
	-- code actions, document symbols, semantic highlighting)
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				ruby_lsp = {},
			},
		},
		init = function()
			-- ── Filetype extensions ──────────────────────────────────
			vim.filetype.add({
				extension = {
					rb = "ruby",
					rake = "ruby",
					gemspec = "ruby",
					ru = "ruby",
				},
				filename = {
					["Gemfile"] = "ruby",
					["Rakefile"] = "ruby",
					["Guardfile"] = "ruby",
					["Vagrantfile"] = "ruby",
					[".pryrc"] = "ruby",
					[".irbrc"] = "ruby",
				},
			})

			-- ── Buffer-local options for Ruby files ──────────────────
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "ruby" },
				callback = function()
					local opt = vim.opt_local

					opt.wrap = false
					opt.colorcolumn = "120"

					opt.tabstop = 2
					opt.shiftwidth = 2
					opt.softtabstop = 2
					opt.expandtab = true

					opt.number = true
					opt.relativenumber = true

					opt.foldmethod = "expr"
					opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
					opt.foldlevel = 99
				end,
			})
		end,
	},

	-- ── MASON TOOLS ────────────────────────────────────────────────────────
	-- Ensures ruby-lsp and rubocop are installed via Mason.
	-- NOTE: rdbg (debug gem) is NOT available via Mason — install
	-- manually with `gem install debug`.
	{
		"williamboman/mason.nvim",
		opts = {
			ensure_installed = {
				"ruby-lsp",
				"rubocop",
			},
		},
	},

	-- ── FORMATTER ──────────────────────────────────────────────────────────
	-- Rubocop as formatter via conform.nvim.
	-- Enforces Ruby community style guide conventions.
	{
		"stevearc/conform.nvim",
		optional = true,
		opts = {
			formatters_by_ft = {
				ruby = { "rubocop" },
			},
		},
	},

	-- ── LINTER ─────────────────────────────────────────────────────────────
	-- Rubocop as linter via nvim-lint (complements the LSP).
	{
		"mfussenegger/nvim-lint",
		optional = true,
		opts = {
			linters_by_ft = {
				ruby = { "rubocop" },
			},
		},
	},

	-- ── TREESITTER PARSERS ─────────────────────────────────────────────────
	-- ruby:              syntax highlighting, folding, text objects
	-- embedded_template: ERB template support (.erb files)
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"ruby",
				"embedded_template",
			},
		},
	},

	-- ── DAP — RUBY DEBUGGER ────────────────────────────────────────────────
	-- rdbg (ruby/debug gem) is the standard Ruby debug adapter.
	-- It's NOT available via Mason — install manually:
	--   gem install debug
	--
	-- The adapter uses a server-based connection (host: 127.0.0.1,
	-- port: 38698). rdbg starts the debug server and connects Neovim
	-- as a DAP client.
	--
	-- Custom configurations added:
	--   1. Launch current file        — debug the active buffer
	--   2. Launch with arguments      — prompts for CLI args
	--   3. Rails server (debug)       — debug bin/rails server
	--   4. RSpec current file         — debug tests via bundle exec rspec
	--
	-- After loading, ALL core DAP keymaps work in Ruby files:
	--   <leader>dc, <leader>db, <leader>di, <leader>do, F5, F9, etc.
	{
		"mfussenegger/nvim-dap",
		optional = true,
		ft = "ruby",
		config = function()
			local dap = require("dap")

			-- ── Adapter registration (guarded) ───────────────────────
			if not dap.adapters.ruby then
				dap.adapters.ruby = function(callback, config)
					callback({
						type = "server",
						host = "127.0.0.1",
						port = config.port or 38698,
						executable = {
							command = "rdbg",
							args = {
								"-n",
								"--open",
								"--port",
								tostring(config.port or 38698),
								"-c",
								"--",
								"ruby",
								config.program,
							},
						},
					})
				end
			end

			-- ── Launch configurations (guarded) ──────────────────────
			if not dap.configurations.ruby then
				dap.configurations.ruby = {
					--- Debug the current file.
					{
						type = "ruby",
						request = "attach",
						name = "Launch current file",
						program = "${file}",
						port = 38698,
					},
					--- Debug the current file with user-provided arguments.
					{
						type = "ruby",
						request = "attach",
						name = "Launch with arguments",
						program = "${file}",
						port = 38698,
						args = function()
							local input = vim.fn.input("Arguments: ")
							return vim.split(input, " ", { trimempty = true })
						end,
					},
					--- Debug the Rails development server.
					{
						type = "ruby",
						request = "attach",
						name = "Rails server (debug)",
						program = "bin/rails",
						port = 38698,
						args = { "server" },
					},
					--- Debug RSpec tests for the current file.
					{
						type = "ruby",
						request = "attach",
						name = "RSpec (current file)",
						program = "bundle",
						port = 38698,
						args = function()
							return { "exec", "rspec", vim.fn.expand("%:p") }
						end,
					},
				}
			end
		end,
	},
}
