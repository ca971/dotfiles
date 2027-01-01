---@file tests/run.lua
---@description Dependency-free unit checks for NvimEnterprise core modules (run: bash tests/run.sh).
---@module "tests.run"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12-21
---
local total = 0
local failed = 0

local function test(name, fn)
	total = total + 1
	local ok, err = xpcall(fn, debug.traceback)
	if ok then
		print(string.format("ok %d - %s", total, name))
	else
		failed = failed + 1
		print(string.format("not ok %d - %s\n%s", total, name, tostring(err)))
	end
end

local function expect_contains(haystack, needle)
	if type(haystack) ~= "string" or not haystack:find(needle, 1, true) then
		error(string.format("expected %q to contain %q", tostring(haystack), needle), 2)
	end
end

-- Helpers for the core.secrets tests: build throwaway dot-secrets caches in a
-- temp directory and clear/restore the AI key environment around a test.
local function write_cache_file(path, value)
	local lines = type(value) == "string" and { value } or { vim.json.encode(value) }
	vim.fn.writefile(lines, path)
end

local function with_cache(meta, values, fn)
	local dir = vim.fn.tempname()
	vim.fn.mkdir(dir, "p")
	if meta ~= nil then write_cache_file(dir .. "/meta.json", meta) end
	if values ~= nil then write_cache_file(dir .. "/env.json", values) end
	local ok, err = xpcall(function()
		fn(dir)
	end, debug.traceback)
	vim.fn.delete(dir, "rf")
	if not ok then error(err) end
end

local function with_clean_env(names, fn)
	local saved = {}
	for _, name in ipairs(names) do
		saved[name] = vim.env[name]
		vim.env[name] = nil
	end
	local ok, err = xpcall(fn, debug.traceback)
	for name, value in pairs(saved) do
		vim.env[name] = value
	end
	if not ok then error(err) end
end

--- Run a test body against a temporary generated host-profile feature list.
---@param features string[] Feature names exposed by the fake generated module
---@param fn function Test body
local function with_generated_features(features, fn)
	local original = package.loaded["generated.host_profile"]
	package.loaded["generated.host_profile"] = { name = "test", features = features }
	local ok, err = xpcall(fn, debug.traceback)
	package.loaded["generated.host_profile"] = original
	if not ok then error(err, 0) end
end

_G.NvimConfig = { settings = {}, state = { active_user = "workstation" } }

test("core.version is semantic and at_least is consistent", function()
	local version = require("core.version")
	local current = version.string()
	assert(type(current) == "string" and current:match("^%d+%.%d+%.%d+") ~= nil, current)
	assert(version.at_least(version.major, version.minor, version.patch))
	assert(not version.at_least(version.major + 1, 0, 0))
end)

test("security validates symlinked config paths and rejects path prefixes", function()
	local security = require("core.security")
	local cfg = vim.fn.stdpath("config")
	local real = vim.fn.fnamemodify(vim.fn.resolve(cfg), ":p"):gsub("/+$", "")

	assert(security:validate_path(cfg .. "/lua/core/security.lua"))
	assert(security:validate_path(real .. "/init.lua"))
	assert(not security:validate_path(real .. "-evil/init.lua"))
	assert(not security:validate_path("/etc/passwd"))
end)

test("security.validate_namespace accepts safe names only", function()
	local security = require("core.security")
	assert(security:validate_namespace("workstation"))
	assert(security:validate_namespace("server-2"))
	assert(not security:validate_namespace("1bad"))
	assert(not security:validate_namespace("../evil"))
	assert(not security:validate_namespace("core"))
	assert(not security:validate_namespace(string.rep("a", 65)))
end)

test("utils.deep_merge merges nested tables without mutating the base", function()
	local utils = require("core.utils")
	local base = { ui = { theme = "dark", font_size = 14 }, plugins = { "a" } }
	local merged = utils.deep_merge(base, { ui = { font_size = 16 }, plugins = { "b" } })
	assert(merged.ui.theme == "dark")
	assert(merged.ui.font_size == 16)
	assert(merged.plugins[1] == "b")
	assert(base.ui.font_size == 14)
end)

test("host profiles are generated, managed and backed by namespaces", function()
	local profiles = require("core.profiles")
	local name, features = profiles.current()
	assert(profiles.is_managed(name))
	assert(#features > 0, "generated host profile has no features")
	local settings = require("core.settings"):load()
	assert(settings:get("active_user") == name)

	for _, profile in ipairs(profiles.NAMES) do
		local path = vim.fn.stdpath("config") .. "/lua/users/" .. profile
		assert(vim.fn.isdirectory(path) == 1, "missing host profile namespace: " .. profile)
	end
end)

test("profiles.features and Settings:has_feature reflect the generated features", function()
	local profiles = require("core.profiles")
	local settings = require("core.settings"):load()
	local _, features = profiles.current()

	assert(
		vim.deep_equal(profiles.features(), features),
		"profiles.features() must mirror generated host_profile features"
	)
	for _, feature in ipairs(features) do
		assert(profiles.has_feature(feature), "missing profile feature: " .. feature)
		assert(settings:has_feature(feature), "missing settings feature: " .. feature)
	end

	assert(not profiles.has_feature("not-a-feature"))
	assert(not settings:has_feature("not-a-feature"))
	assert(not profiles.has_feature(nil))
	assert(not settings:has_feature(nil))
end)

test("devops and data features gate their languages without changing the default list", function()
	local settings = require("core.settings"):load()
	local default_languages = vim.deepcopy(settings:get("languages.enabled", {}))

	with_generated_features({ "core" }, function()
		assert(not settings:has_feature("devops"))
		assert(not settings:has_feature("data"))
	end)

	with_generated_features({ "core", "devops" }, function()
		for _, lang in ipairs({ "docker", "helm", "terraform", "ansible", "nix", "rego" }) do
			assert(settings:is_language_enabled(lang), "devops should enable " .. lang)
		end
	end)

	with_generated_features({ "core", "data" }, function()
		for _, lang in ipairs({ "sql", "csv", "r" }) do
			assert(settings:is_language_enabled(lang), "data should enable " .. lang)
		end
	end)

	assert(
		vim.deep_equal(settings:get("languages.enabled", {}), default_languages),
		"feature gates must not mutate languages.enabled"
	)
end)

test("the ai feature gates the AI master switch and plugin specs", function()
	local settings = require("core.settings"):load()
	local merged = settings:all()
	local saved_enabled = merged.ai.enabled
	local saved_codecompanion = merged.ai.codecompanion.enabled
	local saved_mcphub = merged.plugins.mcphub.enabled
	local saved_sidekick = merged.plugins.sidekick.enabled

	assert(saved_enabled == true, "root ai.enabled default should be true")
	assert(saved_codecompanion == true, "CodeCompanion should be enabled by default")
	assert(saved_mcphub == true, "MCPHub should be enabled by default")
	assert(saved_sidekick == true, "Sidekick should be enabled by default")
	assert(merged.ai.inline.enabled == true, "AI inline completion should be enabled by default")

	local modules = {
		"plugins.ai.codecompanion",
		"plugins.ai.mcphub",
		"plugins.ai.sidekick",
	}

	local function reset_modules()
		for _, module in ipairs(modules) do
			package.loaded[module] = nil
		end
		package.loaded["plugins.ai.codecompanion.helpers"] = nil
	end

	local ok, err = xpcall(function()
		with_generated_features({ "core" }, function()
			assert(not settings:has_feature("ai"))
			assert(not settings:is_ai_enabled())
			for _, module in ipairs(modules) do
				reset_modules()
				assert(vim.deep_equal(require(module), {}), module .. " must be disabled without the ai feature")
			end
		end)

		with_generated_features({ "core", "ai" }, function()
			assert(settings:has_feature("ai"))
			assert(settings:is_ai_enabled())
			assert(settings:is_ai_enabled("codecompanion"))

			merged.ai.enabled = false
			assert(not settings:is_ai_enabled(), "ai.enabled must remain the master switch")
			merged.ai.enabled = saved_enabled

			for _, module in ipairs({ "plugins.ai.codecompanion", "plugins.ai.sidekick" }) do
				reset_modules()
				local spec = require(module)
				assert(type(spec) == "table" and type(spec[1]) == "string", module .. " must load with the ai feature")
			end

			reset_modules()
			local mcphub = require("plugins.ai.mcphub")
			assert(type(mcphub) == "table" and mcphub[1] == "ravitemer/mcphub.nvim", "mcphub must load when enabled")

			merged.plugins.mcphub.enabled = false
			reset_modules()
			assert(vim.deep_equal(require("plugins.ai.mcphub"), {}), "mcphub must respect its plugin flag")
			merged.plugins.mcphub.enabled = saved_mcphub
		end)
	end, debug.traceback)

	merged.ai.enabled = saved_enabled
	merged.ai.codecompanion.enabled = saved_codecompanion
	merged.plugins.mcphub.enabled = saved_mcphub
	merged.plugins.sidekick.enabled = saved_sidekick
	reset_modules()
	if not ok then error(err, 0) end
end)

test("dev, diagnostics and personal features gate their plugin specs", function()
	local settings = require("core.settings"):load()
	local default_languages = vim.deepcopy(settings:get("languages.enabled", {}))

	local modules = {
		"plugins.editor.trouble",
		"plugins.ui.tiny-inline-diagnostic",
		"plugins.ui.dashboard",
		"plugins.code.dap",
		"plugins.code.neotest",
	}
	local dev_languages = { "javascript", "typescript", "go", "rust", "java", "c", "cpp" }

	local function reset_modules()
		for _, module in ipairs(modules) do
			package.loaded[module] = nil
		end
	end

	local function require_spec(module)
		reset_modules()
		local spec = require(module)
		assert(type(spec) == "table", module .. " must return a plugin spec table")
		return spec
	end

	local ok, err = xpcall(function()
		with_generated_features({ "core" }, function()
			for _, module in ipairs(modules) do
				assert(vim.deep_equal(require_spec(module), {}), module .. " must be disabled without its feature")
			end
		end)

		with_generated_features({ "core", "diagnostics" }, function()
			assert(next(require_spec("plugins.editor.trouble")) ~= nil, "trouble needs the diagnostics feature")
			assert(
				next(require_spec("plugins.ui.tiny-inline-diagnostic")) ~= nil,
				"tiny-inline-diagnostic needs the diagnostics feature"
			)
		end)

		with_generated_features({ "core", "personal" }, function()
			assert(next(require_spec("plugins.ui.dashboard")) ~= nil, "dashboard needs the personal feature")
		end)

		with_generated_features({ "core", "dev" }, function()
			assert(next(require_spec("plugins.code.dap")) ~= nil, "dap needs the dev feature")
			assert(next(require_spec("plugins.code.neotest")) ~= nil, "neotest needs the dev feature")
			for _, lang in ipairs(dev_languages) do
				assert(settings:is_language_enabled(lang), "dev should enable " .. lang)
			end
		end)
	end, debug.traceback)

	reset_modules()
	if not ok then error(err, 0) end

	assert(
		vim.deep_equal(settings:get("languages.enabled", {}), default_languages),
		"feature gates must not mutate languages.enabled"
	)
	assert(settings:get("plugins.neotest.enabled", false) == true, "neotest should be a documented plugin flag")

	local minimal = require("users.minimal.settings")
	local server = require("users.server.settings")
	for _, plugin in ipairs({ "trouble", "dashboard", "dap" }) do
		assert(minimal.plugins[plugin] == nil, "minimal must not explicitly disable feature-gated " .. plugin)
	end
	for _, plugin in ipairs({ "dashboard" }) do
		assert(server.plugins[plugin] == nil, "server must not explicitly disable feature-gated " .. plugin)
	end
end)

test("settings load and the merged defaults pass type validation", function()
	local security = require("core.security")
	local settings = require("core.settings")
	settings:load()
	local valid, errors = security:validate_settings(settings:all())
	assert(valid, table.concat(errors, "\n"))
	assert(type(settings:get("ui.colorscheme")) == "string")
	assert(settings:get("no.such.setting", "fallback") == "fallback")
end)

test("security.validate_settings reports a bad type", function()
	local security = require("core.security")
	local valid, errors = security:validate_settings({ editor = { tab_size = "4" } })
	assert(not valid)
	expect_contains(table.concat(errors, "\n"), "editor.tab_size")
end)

test("plugin spec collection does not eagerly require LuaSnip or Snacks picker", function()
	require("core.settings"):load()
	package.loaded["luasnip"] = nil
	package.loaded["snacks.picker"] = nil

	assert(type(require("plugins.code.luasnips")) == "table")
	assert(package.loaded["luasnip"] == nil, "LuaSnip was required while collecting its spec")

	assert(type(require("plugins.ui.snacks")) == "table")
	assert(package.loaded["snacks.picker"] == nil, "Snacks picker was required while collecting its spec")
end)

test("the active colorscheme is installed or the builtin habamax fallback", function()
	local settings = require("core.settings"):load()
	local colorschemes = settings:get("colorschemes", {})
	local active = settings:get("ui.colorscheme")
	assert(colorschemes[active] ~= nil or active == "habamax")

	local themes = require("config.colorscheme_manager.themes")
	assert(vim.tbl_count(themes) == 26)
	assert(require("config.colorscheme_manager").THEME_REGISTRY == themes)
end)

test("Go exposes only the neotest-golang adapter", function()
	local settings = require("core.settings"):load()
	local original = vim.deepcopy(settings:get("languages.enabled", {}))
	if not vim.tbl_contains(settings:all().languages.enabled, "go") then
		table.insert(settings:all().languages.enabled, "go")
	end
	package.loaded["langs.go"] = nil
	local ok, specs = pcall(require, "langs.go")
	settings:all().languages.enabled = original
	assert(ok, specs)

	local adapters = {}
	for _, spec in ipairs(specs) do
		if spec[1] == "nvim-neotest/neotest" then
			for _, dependency in ipairs(spec.dependencies or {}) do
				local name = type(dependency) == "string" and dependency or dependency[1]
				if name and name:find("neotest-", 1, true) then adapters[#adapters + 1] = name end
			end
		end
	end
	assert(#adapters == 1, "expected one Go neotest adapter, got " .. #adapters)
	assert(adapters[1] == "fredrikaverpil/neotest-golang")
end)

test("the default language set is the expected sorted list", function()
	local settings = require("core.settings"):load()
	local enabled = settings:get("languages.enabled", {})
	local expected = {
		"angular",
		"ansible",
		"astro",
		"c",
		"clojure",
		"cmake",
		"cpp",
		"css",
		"csv",
		"dart",
		"docker",
		"dotnet",
		"elixir",
		"elm",
		"ember",
		"erlang",
		"fish",
		"git",
		"gleam",
		"go",
		"haskell",
		"helm",
		"html",
		"java",
		"javascript",
		"json",
		"julia",
		"kotlin",
		"lean",
		"lua",
		"markdown",
		"nix",
		"nushell",
		"ocaml",
		"php",
		"prisma",
		"python",
		"r",
		"rego",
		"ruby",
		"rust",
		"scala",
		"sh",
		"solidity",
		"sql",
		"svelte",
		"tailwind",
		"terraform",
		"tex",
		"thrift",
		"toml",
		"twig",
		"typescript",
		"vim",
		"vue",
		"xml",
		"yaml",
		"zig",
		"zsh",
	}
	assert(vim.deep_equal(enabled, expected), "unexpected default language list")
	for _, lang in ipairs(enabled) do
		local path = vim.fn.stdpath("config") .. "/lua/langs/" .. lang .. ".lua"
		assert(vim.fn.filereadable(path) == 1, "missing language module: " .. lang)
	end
end)

test("Markdown uses render-markdown as the only inline renderer", function()
	local settings = require("core.settings"):load()
	assert(settings:get("plugins.markview") == nil)

	assert(type(require("langs.markdown.keymaps")) == "table")

	local ids = {}
	for _, spec in ipairs(require("langs.markdown")) do
		if type(spec) == "table" and type(spec[1]) == "string" then ids[spec[1]:lower()] = true end
	end
	assert(ids["meanderingprogrammer/render-markdown.nvim"])
	assert(not ids["lukas-reineke/headlines.nvim"])
	assert(not ids["oxy2dev/markview.nvim"])
end)

test("treesitter auto_install is a resolved boolean", function()
	require("core.settings"):load()
	local spec
	for _, item in ipairs(require("plugins.code.treesitter")) do
		if type(item) == "table" and item[1] == "nvim-treesitter/nvim-treesitter" then
			spec = item
			break
		end
	end
	assert(spec, "nvim-treesitter spec not found")
	assert(type(spec.opts.auto_install) == "boolean", type(spec.opts.auto_install))
end)

test("utils facade preserves helpers from every extracted section", function()
	local utils = require("core.utils")
	for _, name in ipairs({
		"deep_merge",
		"trim",
		"read_file",
		"require_or",
		"defer",
		"augroup",
		"icon",
		"validate_type",
		"format_ms",
		"measure",
	}) do
		assert(type(utils[name]) == "function", "missing utils." .. name)
	end
end)

test("lualine split modules expose the expected facade", function()
	require("core.settings"):load()
	local shared = require("plugins.ui.lualine.shared")
	local components = require("plugins.ui.lualine.components")
	assert(type(shared.comp) == "function")
	assert(type(shared.setting) == "function")
	assert(type(shared.C) == "table")
	assert(type(components.lang_runtime) == "function")
	assert(type(components.apply_datetime_hl) == "function")
	assert(type(require("plugins.ui.lualine")) == "table")
end)

test("neo-tree split preserves the action module facade", function()
	require("core.settings"):load()
	local actions = require("plugins.editor.neo-tree.actions")
	assert(type(actions) == "table")
	assert(type(actions.apply_highlights) == "function")
	assert(type(actions.copy_path) == "function")
	assert(type(actions.file_info_popup) == "function")
	assert(type(actions.NO_REPLACE_TYPES) == "table")
	assert(type(require("plugins.editor.neo-tree")) == "table")
end)

test("secrets.read_cache parses a valid temp cache and detects locked, expired and corrupt states", function()
	local secrets = require("core.secrets")
	local now = os.time()

	with_cache({ expires = now + 3600, count = 2 }, {
		["ANTHROPIC_API_KEY"] = "test-anthropic-key",
		["DEEPSEEK_API_KEY"] = "test-deepseek-key",
	}, function(dir)
		local cache = secrets.read_cache(dir)
		assert(cache.state == "ok", cache.state)
		assert(cache.env.ANTHROPIC_API_KEY == "test-anthropic-key")
		assert(cache.count == 2)
		assert(cache.expires == now + 3600)
	end)

	with_cache({ expires = now - 1, count = 2 }, { ["ANTHROPIC_API_KEY"] = "test-anthropic-key" }, function(dir)
		assert(secrets.read_cache(dir).state == "expired")
	end)

	with_cache(nil, nil, function(dir)
		assert(secrets.read_cache(dir).state == "locked")
	end)

	with_cache("{not json", { ["ANTHROPIC_API_KEY"] = "x" }, function(dir)
		assert(secrets.read_cache(dir).state == "corrupt")
	end)

	with_cache({ expires = now + 60, count = 1 }, nil, function(dir)
		assert(secrets.read_cache(dir).state == "corrupt")
	end)
end)

test("secrets.cache_dir mirrors the dot-secrets CLI resolution", function()
	local secrets = require("core.secrets")
	assert(secrets.cache_dir({ DOTFILES_SECRETS_CACHE_DIR = "/tmp/custom-cache" }) == "/tmp/custom-cache")
	assert(secrets.cache_dir({ XDG_RUNTIME_DIR = "/run/user/1000/" }) == "/run/user/1000/dotfiles-secrets")
	local uid = vim.uv.getuid and vim.uv.getuid() or 0
	assert(secrets.cache_dir({ TMPDIR = "/var/folders/x/T/" }) == "/var/folders/x/T/dotfiles-secrets-" .. uid)
	assert(secrets.cache_dir({}) == "/tmp/dotfiles-secrets-" .. uid)
end)

test("secrets.refresh loads only AI keys from a temp cache and keeps existing env by default", function()
	local secrets = require("core.secrets")
	local names = {}
	for _, entry in ipairs(secrets.AI_KEYS) do
		names[#names + 1] = entry.env
	end
	names[#names + 1] = "DOTFILES_SECRETS_TEST_NON_AI"

	with_clean_env(names, function()
		with_cache({ expires = os.time() + 600, count = 3 }, {
			["ANTHROPIC_API_KEY"] = "test-anthropic-value",
			["DEEPSEEK_API_KEY"] = "test-deepseek-value",
			DOTFILES_SECRETS_TEST_NON_AI = "must-not-be-copied",
		}, function(dir)
			vim.env["ANTHROPIC_API_KEY"] = "already-set"
			local count, state = secrets.refresh({ dir = dir, fallback = false })
			assert(state == "ok", state)
			assert(count == 2, count)
			assert(vim.env.ANTHROPIC_API_KEY == "already-set", "existing env must win by default")
			assert(vim.env.DEEPSEEK_API_KEY == "test-deepseek-value")
			assert(vim.env.DOTFILES_SECRETS_TEST_NON_AI == nil, "non-AI vault variables must not be copied")

			assert(secrets.refresh({ dir = dir, override = true, fallback = false }) == 2)
			assert(vim.env.ANTHROPIC_API_KEY == "test-anthropic-value", "override replaces env")
		end)
	end)
end)

test("secrets.masked hides key material and shows a placeholder", function()
	local secrets = require("core.secrets")
	local name = secrets.AI_KEYS[1].env
	local saved = vim.env[name]
	local ok, err = pcall(function()
		vim.env[name] = nil
		assert(secrets.masked(name) == "❌ not set")
		vim.env[name] = "ab-1234567"
		assert(secrets.masked(name) == "ab-" .. string.rep("*", 7))
		vim.env[name] = "ab-ant-1234567890"
		assert(secrets.masked(name) == "ab-ant-***…890")
	end)
	vim.env[name] = saved
	if not ok then error(err) end
end)

test("secrets.AI_KEYS includes Groq, OpenRouter and Ollama Cloud keys", function()
	local secrets = require("core.secrets")
	local names = {}
	for _, entry in ipairs(secrets.AI_KEYS) do
		assert(type(entry.name) == "string" and entry.name ~= "", entry.env .. " needs a name")
		assert(type(entry.icon) == "string" and entry.icon ~= "", entry.env .. " needs an icon")
		names[entry.env] = entry.name
	end

	assert(#secrets.AI_KEYS == 12, #secrets.AI_KEYS)
	assert(names.GROQ_API_KEY == "Groq")
	assert(names.OPENROUTER_API_KEY == "OpenRouter")
	assert(names.OPENROUTER_FREE_API_KEY == "OpenRouter Free")
	assert(names.OLLAMA_API_KEY == "Ollama Cloud")
end)

test("secrets.status_lines shows masked provider keys and the vault state", function()
	local secrets = require("core.secrets")
	local names = {}
	for _, entry in ipairs(secrets.AI_KEYS) do
		names[#names + 1] = entry.env
	end

	with_clean_env(names, function()
		with_cache({ expires = os.time() + 3600, count = 1 }, {
			["ANTHROPIC_API_KEY"] = "ab-ant-secret-1234567890",
		}, function(dir)
			assert(secrets.refresh({ dir = dir, fallback = false }) == 1)
			local text = table.concat(secrets.status_lines({ dir = dir }), "\n")
			expect_contains(text, "1/12 providers configured")
			expect_contains(text, "Vault: unlocked — 1 variables")
			expect_contains(text, "ab-ant-***…890")
			expect_contains(text, "Groq")
			expect_contains(text, "OpenRouter Free")
			expect_contains(text, "Ollama Cloud")
			assert(not text:find("not mapped to providers", 1, true), "mapped keys must not be reported as unmapped")
			assert(not text:find("ab-ant-secret-1234567890", 1, true), "full key leaked in status")

			local locked = table.concat(secrets.status_lines({ dir = dir .. "/missing" }), "\n")
			expect_contains(locked, "Vault: locked")
			expect_contains(locked, "dot-secrets unlock")
		end)
	end)
end)

test("secrets.status_lines lists unmapped vault keys by name only", function()
	local secrets = require("core.secrets")
	local names = {}
	for _, entry in ipairs(secrets.AI_KEYS) do
		names[#names + 1] = entry.env
	end

	with_clean_env(names, function()
		with_cache({ expires = os.time() + 3600, count = 3 }, {
			["ANTHROPIC_API_KEY"] = "ab-ant-secret-1234567890",
			["BTC_ADDRESS"] = "bc1q-secret-address-value",
			["STARSHIP_THEME"] = "tokyo-night",
		}, function(dir)
			assert(secrets.refresh({ dir = dir, fallback = false }) == 1)
			local text = table.concat(secrets.status_lines({ dir = dir }), "\n")
			expect_contains(text, "Vault: 2 keys not mapped to providers: BTC_ADDRESS, STARSHIP_THEME")
			assert(not text:find("bc1q-secret-address-value", 1, true), "unmapped vault value leaked")
			assert(not text:find("tokyo-night", 1, true), "unmapped vault value leaked")
		end)
	end)
end)

test("codecompanion exposes Groq and OpenRouter openai-compatible adapters", function()
	require("core.settings"):load()
	package.loaded["plugins.ai.codecompanion"] = nil
	package.loaded["plugins.ai.codecompanion.helpers"] = nil
	local saved_adapters = package.loaded["codecompanion.adapters"]
	package.loaded["codecompanion.adapters"] = {
		extend = function(_, cfg)
			return cfg
		end,
	}

	local ok, err = pcall(function()
		local spec = require("plugins.ai.codecompanion")
		local opts = spec.opts({}, {})

		local groq = opts.adapters.groq()
		assert(groq.env.api_key == "GROQ_API_KEY")
		assert(groq.url == "https://api.groq.com/openai/v1/chat/completions")
		assert(groq.schema.model.default == "llama-3.3-70b-versatile")

		local openrouter = opts.adapters.openrouter()
		assert(openrouter.env.api_key == "OPENROUTER_API_KEY")
		assert(openrouter.url == "https://openrouter.ai/api/v1/chat/completions")
		assert(openrouter.schema.model.default == "openrouter/auto")

		assert(type(opts.adapters.anthropic) == "function", "existing adapters must stay")
		assert(type(opts.adapters.ollama) == "function", "existing adapters must stay")
	end)

	package.loaded["codecompanion.adapters"] = saved_adapters
	if not ok then error(err) end
end)

test("plugin specs do not bind the same lhs in the same mode", function()
	local config = vim.fn.stdpath("config")
	local root = config .. "/lua/"
	local files = vim.fn.globpath(config .. "/lua/plugins", "**/*.lua", false, true)
	assert(#files > 0, "no plugin spec files found")

	local function normalize_mode(mode)
		if type(mode) == "table" then
			local modes = {}
			for _, item in ipairs(mode) do
				modes[#modes + 1] = tostring(item)
			end
			table.sort(modes)
			return table.concat(modes, ",")
		end
		return tostring(mode)
	end

	local function entry_mode(entry)
		local mode
		if type(entry) == "table" then
			mode = entry.mode
			if mode == nil then
				local trailing = entry[#entry]
				if type(trailing) == "table" and trailing.mode ~= nil then
					mode = trailing.mode
				elseif type(entry[3]) == "table" and entry[3].mode ~= nil then
					mode = entry[3].mode
				end
			end
		end
		if mode == nil then return "n" end
		return normalize_mode(mode)
	end

	local bindings = {}
	local duplicates = {}

	local function collect(mod, plugin, where, keys)
		for index, entry in ipairs(keys) do
			local lhs
			if type(entry) == "string" then
				lhs = entry
			elseif type(entry) == "table" and type(entry[1]) == "string" then
				lhs = entry[1]
			end
			if lhs then
				local mode = entry_mode(entry)
				local key = mode .. "\0" .. lhs
				local source = string.format("%s (%s, %s[%d])", mod, tostring(plugin), where, index)
				if bindings[key] then
					duplicates[#duplicates + 1] = string.format("%s in mode %s: %s vs %s", lhs, mode, bindings[key], source)
				else
					bindings[key] = source
				end
			end
		end
	end

	local walk_spec
	local function walk_list(list, mod, where, seen)
		if type(list) ~= "table" or seen[list] then return end
		seen[list] = true
		for index, item in ipairs(list) do
			if type(item) == "table" then walk_spec(item, mod, where .. "." .. index, seen) end
		end
	end

	walk_spec = function(spec, mod, where, seen)
		if type(spec) ~= "table" then return end
		if type(spec[1]) == "string" then
			if seen[spec] then return end
			seen[spec] = true
			if type(spec.keys) == "table" then collect(mod, spec[1], where .. ".keys", spec.keys) end
			if type(spec.dependencies) == "table" then walk_list(spec.dependencies, mod, where .. ".dependencies", seen) end
		else
			walk_list(spec, mod, where, seen)
		end
	end

	for _, file in ipairs(files) do
		local module = file:sub(#root + 1):gsub("%.lua$", ""):gsub("/", ".")
		package.loaded[module] = nil
		local ok, spec = pcall(require, module)
		if ok and type(spec) == "table" then walk_spec(spec, module, "spec", {}) end
	end

	assert(#duplicates == 0, "duplicate keymaps:\n" .. table.concat(duplicates, "\n"))
end)

test("every Lua file has a consistent Luadoc header and resolvable @see references", function()
	local config = vim.fn.stdpath("config")
	local files = vim.fn.globpath(config, "**/*.lua", false, true)
	assert(#files > 0, "no Lua files found")

	local fields = { "file", "description", "module", "author", "license", "version", "since" }
	local problems = {}

	local resolved = vim.fn.fnamemodify(vim.fn.resolve(config), ":p"):gsub("/+$", "")
	local repo = vim.fn.fnamemodify(resolved, ":h:h:h")
	local function exists(path)
		return vim.fn.filereadable(path) == 1 or vim.fn.isdirectory(path) == 1
	end

	for _, file in ipairs(files) do
		local relative = file:gsub("^" .. vim.pesc(config) .. "/", "")
		local lines = vim.fn.readfile(file)
		local block = {}
		for _, line in ipairs(lines) do
			if line:match("^%-%-") then
				block[#block + 1] = line
			else
				break
			end
		end

		if not block[1] or not block[1]:match("^%-%-%-@file%s") then
			problems[#problems + 1] = relative .. ": does not start with ---@file"
		end
		local positions = {}
		for index, line in ipairs(block) do
			for _, field in ipairs(fields) do
				if not positions[field] and line:match("^%-%-%-@" .. field .. "%s") then positions[field] = index end
			end
		end
		for index, field in ipairs(fields) do
			if not positions[field] then
				problems[#problems + 1] = relative .. ": missing @" .. field
			elseif index > 1 and positions[field] < positions[fields[index - 1]] then
				problems[#problems + 1] = relative .. ": @" .. field .. " is out of order"
			end
		end

		for _, line in ipairs(lines) do
			local rest = line:match("^%-%-%-@see%s+(.+)")
			if rest then
				local token = rest:match("^([^%s]+)"):gsub("[,;:]+$", "")
				local http = token:match("^https?://") ~= nil
				local extension = token:match("%.([%w]+)$")
				local skip_extension = extension == "md" or extension == "py" or extension == "sh" or extension == "toml"
				if not http and not token:find("/", 1, true) and not skip_extension and token:match("^[%w%.%-]+$") then
					local lua_path = config .. "/lua/" .. token:gsub("%.", "/")
					local module = exists(lua_path .. ".lua") or exists(lua_path .. "/init.lua")
					local repo_path = exists(config .. "/" .. token) or exists(repo .. "/" .. token)
					local directory = vim.fn.isdirectory(config .. "/lua/" .. token) == 1
					if not module and not repo_path and not directory then
						problems[#problems + 1] = string.format("%s: @see %s does not resolve", relative, token)
					end
				end
			end
		end
	end

	assert(#problems == 0, "header problems:\n" .. table.concat(problems, "\n"))
end)

test("AI defaults enable inline completion, Sidekick, MCPHub and Noice cmdline", function()
	local settings = require("core.settings"):load()
	assert(settings:get("ai.enabled", false) == true)
	assert(settings:get("ai.inline.enabled", false) == true)
	assert(settings:is_plugin_enabled("mcphub"), "MCPHub should be enabled")
	assert(settings:is_plugin_enabled("sidekick"), "Sidekick should be enabled")
	assert(settings:get("plugins.noice.enabled", false) == true, "Noice cmdline popup should be enabled")
	assert(settings:get("plugins.presenting") == nil, "presenting should be removed")
	local ok_noice, noice = pcall(require, "plugins.ui.noice")
	assert(ok_noice and type(noice) == "table", "Noice cmdline spec should load")
	local noice_opts = noice.opts()
	assert(noice_opts.cmdline.enabled == true, "Noice cmdline popup should be enabled")
	assert(noice_opts.messages.enabled == false, "Noice messages should stay disabled")
	assert(noice_opts.popupmenu.enabled == false, "blink.cmp should own the popupmenu")
	assert(not pcall(require, "core.cmdline"), "the custom cmdline mirror must stay removed")
	for _, mod in ipairs({
		"plugins.ui.presenting",
		"plugins.ui.dressing",
		"plugins.ui.indent-blankline",
		"plugins.ai.avante",
	}) do
		assert(not pcall(require, mod), mod .. " must be removed")
	end
end)

test("MCP server template is valid JSON with curated servers", function()
	local path = vim.fn.stdpath("config") .. "/mcpservers.json.tmpl"
	local content = table.concat(vim.fn.readfile(path), "\n"):gsub("{{[^}]+}}", "/tmp/home")
	local data = vim.json.decode(content)
	for _, name in ipairs({ "filesystem", "github", "context7", "fetch", "memory", "sequential-thinking" }) do
		assert(data.mcpServers[name], "missing MCP server: " .. name)
	end
	assert(data.mcpServers.github.env.GITHUB_PERSONAL_ACCESS_TOKEN == "${GITHUB_PERSONAL_ACCESS_TOKEN}")
	assert(not content:find("ghp_", 1, true), "no GitHub token may be embedded in the template")
end)

test("AI keymaps use leader i and language filetype patterns have no trailing $", function()
	local config = vim.fn.stdpath("config")
	local cc = table.concat(vim.fn.readfile(config .. "/lua/plugins/ai/codecompanion.lua"), "\n")
	assert(not cc:find("<leader>cc", 1, true), "CodeCompanion keymaps must not use <leader>cc")
	assert(cc:find("<leader>ia", 1, true), "CodeCompanion actions keymap missing")
	local mcp = table.concat(vim.fn.readfile(config .. "/lua/plugins/ai/mcphub.lua"), "\n")
	assert(mcp:find("<leader>im", 1, true), "MCP keymap must use <leader>im")
	local sk = table.concat(vim.fn.readfile(config .. "/lua/plugins/ai/sidekick.lua"), "\n")
	assert(sk:find("<leader>iT", 1, true), "Sidekick CLI keymap missing")

	for _, file in ipairs(vim.fn.globpath(config .. "/lua/langs", "**/*.lua", false, true)) do
		for _, line in ipairs(vim.fn.readfile(file)) do
			assert(not line:match('%["[^"]*%$"%]'), "trailing $ in filetype pattern: " .. file .. ": " .. line)
		end
	end
end)

print(string.format("%d passed, %d failed", total - failed, failed))
if failed > 0 then vim.cmd("cquit 1") end
