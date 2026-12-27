---@file lua/snippets/all.lua
---@description Global snippets shared by every filetype.
---@module "snippets.all"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-01
---
local ls = require("luasnip")
local s = ls.snippet
local t = ls.text_node
local i = ls.insert_node
local f = ls.function_node
local c = ls.choice_node

return {
	-- Dynamic date (not possible in JSON)
	s("ddate", {
		f(function()
			return os.date("%Y-%m-%d")
		end),
	}),

	-- Header with a choice of comment style
	s("hdr", {
		c(1, {
			t("-- "),
			t("// "),
			t("# "),
		}),
		t(
			"═══════════════════════════════════════"
		),
		t({ "", "" }),
		c(2, {
			t("-- "),
			t("// "),
			t("# "),
		}),
		i(3, "Section Title"),
		t({ "", "" }),
		c(4, {
			t("-- "),
			t("// "),
			t("# "),
		}),
		t(
			"═══════════════════════════════════════"
		),
	}),
}
