---@file lua/core/icons/lang.lua
---@description Per-language icons keyed by lowercase language name.
---@module "core.icons.lang"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
---@see core.icons Central icon registry facade

local M = {}

-- PROGRAMMING LANGUAGES
--
-- Per-language icons keyed by lowercase language name. Used by
-- langs/*.lua modules for which-key group icons, lualine filetype
-- display, and treesitter language indicators.
-- Keys match the filenames in lua/langs/ for direct lookup:
--   icons.lang[vim.bo.filetype] or icons.lang["python"]

M.lang = {
	angular = "",
	ansible = "󱂚",
	astro = "",
	bash = "",
	c = "",
	clojure = "",
	cmake = "",
	cpp = "",
	csharp = "",
	css = "",
	csv = "",
	dart = "",
	docker = "",
	elixir = "",
	elm = "",
	ember = "",
	erlang = "",
	fish = "󰈺",
	git = "",
	gleam = "󰲵",
	go = "",
	graphql = "",
	handlebars = "󰛖",
	haskell = "",
	helm = "⎈",
	html = "",
	java = "",
	javascript = "",
	json = "",
	julia = "",
	kotlin = "",
	lean = "󰮣",
	less = "",
	lua = "",
	markdown = "",
	nix = "",
	nushell = "",
	ocaml = "",
	perl = "",
	php = "󰌟",
	powershell = "",
	prisma = "",
	python = "",
	r = "",
	rego = "",
	rego_official = " ",
	ruby = "",
	rust = "",
	sass = "",
	scala = "",
	sh = " ",
	solidity = "",
	sql = "",
	stylus = "",
	svelte = "",
	swift = "",
	systemverilog = "",
	tailwind = "󱏿",
	terraform = "",
	tex = "",
	thrift = "",
	thrift_official = " ",
	toml = "",
	twig = "",
	typescript = "",
	verilog = "",
	vim = "",
	vue = "",
	xml = "󰗀",
	yaml = "",
	zig = "",
	zsh = "󱆃",
}

return M
