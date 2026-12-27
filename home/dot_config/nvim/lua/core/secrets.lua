---@file lua/core/secrets.lua
---@description Secrets — AI provider keys from the dot-secrets env vault (cache fast path + CLI fallback)
---@module "core.secrets"
---@author ca971
---@license MIT
---@version 2.0.0
---@since 2026-01
---
---@see core.security Security module (complementary — runtime security policies)
---@see core.platform Platform detection (macOS/Linux path conventions)
---@see core.bootstrap Bootstrap calls Secrets.init() during startup
---@see plugins.ai.avante Avante reads API keys from vim.env
---@see plugins.ai.codecompanion CodeCompanion reads API keys from vim.env
---@see docs/SECRETS.md dot-secrets vault, session cache and unlock procedure
---
--- ┌─ Where keys come from ──────────────────────────────────────────────────┐
--- │ dot-secrets vault → session cache → this module → vim.env → AI plugins  │
--- └─────────────────────────────────────────────────────────────────────────┘
---
--- `dot-secrets` keeps the machine-local env vault in an age file and decrypts
--- it into a short-lived 0600 session cache:
---
---   macOS:    $TMPDIR/dotfiles-secrets-<uid>/{meta.json,env.json,env.sh}
---   Linux:    $XDG_RUNTIME_DIR/dotfiles-secrets/{meta.json,env.json,env.sh}
---   override: $DOTFILES_SECRETS_CACHE_DIR
---
--- The shell already exports the cache at startup (~/.zshenv), so Neovim
--- started from a terminal inherits the AI keys. A GUI-launched Neovim does
--- not, so this module reads the cache itself.
---
--- Design — cache first, CLI only as an async fallback:
---   • Fast path: read `meta.json` + `env.json` directly and accept them when
---     `meta.expires > os.time()` (the same test the CLI uses). Two tiny local
---     reads, well under a millisecond, no subprocess.
---   • `dot-secrets export --shell json` costs ~45 ms (python startup), so it
---     is never called synchronously. It runs through `vim.system` only when
---     the direct cache read is not usable (e.g. a future cache-layout change).
---   • Only the variables listed in AI_KEYS are copied into `vim.env` — never
---     the whole vault, which also holds BTC_*, STARSHIP_THEME, …
---   • Loading is deferred: init.lua Phase 6 calls `init()` from
---     `vim.schedule`, so startup does no vault I/O. When any known AI key is
---     already in `vim.env` (shell export) nothing is read; missing vault keys
---     are topped up on the next tick. When no key is present, `init()` reads
---     the cache on that first scheduled tick — before lazy.nvim's VeryLazy
---     callback loads the AI plugin specs. A locked/expired cache never blocks
---     startup or spams errors: `:AIStatus` reports the state and `:AIReload`
---     retries after unlocking.
---
local M = {}

-- CACHED REFERENCES

local uv = vim.uv or vim.loop
local env = vim.env
local notify = vim.notify
local fmt = string.format
local rep = string.rep

-- CONSTANTS

--- Known AI provider API key definitions.
---
--- Each entry maps an environment variable name to a human-readable
--- provider name and display icon for `:AIStatus` output. Only these
--- variables are ever copied out of the dot-secrets vault.
---
---@type { env: string, name: string, icon: string }[]
M.AI_KEYS = {
	{ env = "ANTHROPIC_API_KEY", name = "Claude", icon = "🧠" },
	{ env = "OPENAI_API_KEY", name = "GPT-5", icon = "🤖" },
	{ env = "GEMINI_API_KEY", name = "Gemini", icon = "💎" },
	{ env = "DEEPSEEK_API_KEY", name = "DeepSeek", icon = "🔍" },
	{ env = "DASHSCOPE_API_KEY", name = "Qwen", icon = "🌐" },
	{ env = "GLM_API_KEY", name = "GLM-5", icon = "🐉" },
	{ env = "MOONSHOT_API_KEY", name = "Kimi", icon = "🌙" },
	{ env = "GITHUB_PERSONAL_ACCESS_TOKEN", name = "GitHub", icon = "🐙" },
	{ env = "GROQ_API_KEY", name = "Groq", icon = "⚡" },
	{ env = "OPENROUTER_API_KEY", name = "OpenRouter", icon = "🔀" },
	{ env = "OPENROUTER_FREE_API_KEY", name = "OpenRouter Free", icon = "🆓" },
	{ env = "OLLAMA_API_KEY", name = "Ollama Cloud", icon = "☁️" },
}

--- Environment variable that overrides the session-cache directory.
--- Mirrors `cache_dir()` in the dot-secrets CLI.
---@type string
---@private
local CACHE_OVERRIDE_ENV = "DOTFILES_SECRETS_CACHE_DIR"

-- INTERNAL STATE

--- Guard flag to prevent double command registration.
---@type boolean
---@private
local commands_registered = false

--- True while an async `dot-secrets export` is in flight.
---@type boolean
---@private
local cli_pending = false

--- Last refresh outcome, for `:AIStatus` and diagnostics.
---@type { state: string, source: string|nil, count: number, expires: number|nil }
---@private
local last = { state = "unknown", source = nil, count = 0 }

-- CACHE LOCATION

--- Current numeric user id (used by the macOS cache directory name).
---@return number uid
---@private
local function current_uid()
	if uv.getuid then return uv.getuid() end
	return 0
end

--- Resolve the dot-secrets session-cache directory exactly like the CLI.
---
--- Precedence (same as `cache_dir()` in dot-secrets):
---   1. `$DOTFILES_SECRETS_CACHE_DIR`
---   2. `$XDG_RUNTIME_DIR/dotfiles-secrets` (Linux)
---   3. `$TMPDIR/dotfiles-secrets-<uid>` (macOS/BSD; `/tmp` when TMPDIR is unset)
---
---@param e? table Environment table (defaults to `vim.env`, injectable for tests)
---@return string dir Absolute cache directory
function M.cache_dir(e)
	e = e or env

	local override = e[CACHE_OVERRIDE_ENV]
	if override and override ~= "" then return override end

	local runtime = e.XDG_RUNTIME_DIR
	if runtime and runtime ~= "" then return runtime:gsub("/+$", "") .. "/dotfiles-secrets" end

	local tmp = e.TMPDIR
	if not tmp or tmp == "" then tmp = "/tmp" end
	return tmp:gsub("/+$", "") .. "/dotfiles-secrets-" .. tostring(current_uid())
end

-- SMALL FILE / JSON HELPERS

--- Read a small local file with libuv.
---@param path string File path
---@return string|nil data File contents, or `nil` when missing/unreadable
---@private
local function read_file(path)
	local fd = uv.fs_open(path, "r", 438) -- 438 = 0o666 (created by dot-secrets as 0600)
	if not fd then return nil end

	local stat = uv.fs_fstat(fd)
	if not stat or not stat.size then
		uv.fs_close(fd)
		return nil
	end

	local data = uv.fs_read(fd, stat.size, 0)
	uv.fs_close(fd)
	return data
end

--- Decode a JSON object string, returning `nil` on any failure.
---@param raw string|nil Raw JSON text
---@return table|nil decoded
---@private
local function decode_object(raw)
	if type(raw) ~= "string" or raw == "" then return nil end
	local ok, decoded = pcall(vim.json.decode, raw)
	if ok and type(decoded) == "table" then return decoded end
	return nil
end

-- CACHE READER

---@class SecretsCacheResult
---@field state "ok"|"locked"|"expired"|"corrupt"
---@field env? table<string,string> Decoded env.json (only when state == "ok")
---@field meta? table Decoded meta.json
---@field expires? number Expiry epoch (seconds)
---@field count? number Number of vault variables reported by meta.json

--- Read the dot-secrets session cache directly (no subprocess).
---
--- `meta.json` holds `{"expires": epoch, "count": N}`; `env.json` is the flat
--- `name → value` map. The cache is valid while `expires > os.time()` — the
--- same test the CLI uses. Never raises: a missing, expired or corrupt cache
--- is returned as a state for the caller to display.
---
---@param dir? string Cache directory (defaults to `M.cache_dir()`)
---@return SecretsCacheResult
function M.read_cache(dir)
	local cache_dir = dir or M.cache_dir()
	local meta_path = cache_dir .. "/meta.json"
	local meta = decode_object(read_file(meta_path))
	if not meta then
		-- Missing meta.json means the vault is locked; a file that exists but
		-- cannot be decoded is corrupt.
		if uv.fs_stat(meta_path) then return { state = "corrupt" } end
		return { state = "locked" }
	end

	local expires = tonumber(meta.expires)
	if not expires then return { state = "corrupt", meta = meta } end
	if expires <= os.time() then return { state = "expired", meta = meta, expires = expires } end

	local values = decode_object(read_file(cache_dir .. "/env.json"))
	if not values then return { state = "corrupt", meta = meta, expires = expires } end

	return {
		state = "ok",
		env = values,
		meta = meta,
		expires = expires,
		count = tonumber(meta.count) or vim.tbl_count(values),
	}
end

-- ENV APPLICATION

--- Copy known AI keys from a vault map into `vim.env`.
---
--- Non-AI vault variables are ignored. By default an existing non-empty
--- environment value wins (the shell may carry a deliberate override);
--- `override = true` replaces it with the vault value.
---
---@param values table<string,string> Vault name → value map
---@param override? boolean Replace existing environment values
---@return number count Number of AI keys supplied by the vault
---@private
local function apply_values(values, override)
	local count = 0
	local keys = M.AI_KEYS
	for i = 1, #keys do
		local name = keys[i].env
		local value = values[name]
		if type(value) == "string" and value ~= "" then
			count = count + 1
			if override or env[name] == nil or env[name] == "" then env[name] = value end
		end
	end
	if count > 0 then
		-- Keep the runtime flag in sync when keys arrive later (e.g. :AIReload).
		local config = _G.NvimConfig
		if type(config) == "table" and type(config.state) == "table" then config.state.secrets_loaded = true end
	end
	return count
end

-- REFRESH

--- Load AI provider keys from the dot-secrets session cache into `vim.env`.
---
--- Fast path only: reads the cache directly and never starts a subprocess.
--- When the cache is not usable (locked/expired/corrupt), the state is
--- recorded and — unless `opts.fallback == false` — an asynchronous
--- `dot-secrets export --shell json` is scheduled as a fallback.
---
--- Existing non-empty `vim.env` values are kept unless `opts.override` is
--- set. Returns the number of AI keys the vault supplied (0 when unavailable).
---
--- ```lua
--- local count, state = require("core.secrets").refresh()
--- ```
---
---@param opts? { dir?: string, override?: boolean, fallback?: boolean }
---@return number count Number of AI provider keys supplied by the vault
---@return string state "ok" | "locked" | "expired" | "corrupt"
function M.refresh(opts)
	opts = opts or {}
	local cache = M.read_cache(opts.dir)
	if cache.state == "ok" then
		local count = apply_values(cache.env, opts.override)
		last = { state = "ok", source = "cache", count = count, expires = cache.expires }
		return count, "ok"
	end

	last = { state = cache.state, source = nil, count = 0, expires = cache.expires }
	if opts.fallback ~= false and opts.dir == nil then
		-- Never spawn the python CLI on the synchronous path.
		vim.schedule(function()
			M.refresh_via_cli({ override = opts.override })
		end)
	end
	return 0, cache.state
end

--- Alias for `refresh()`: load AI provider keys from the dot-secrets vault.
M.load_dot_secrets = M.refresh

--- Return a copy of the last refresh outcome.
---@return { state: string, source: string|nil, count: number, expires: number|nil }
function M.state()
	return vim.deepcopy(last)
end

-- CLI FALLBACK

--- Locate the dot-secrets CLI.
---
--- Checks PATH first, then `~/.local/bin/dot-secrets`: GUI-launched Neovim
--- often inherits a minimal PATH that omits `~/.local/bin`.
---
---@return string|nil path Executable name or absolute path, `nil` when missing
function M.cli_path()
	if vim.fn.executable("dot-secrets") == 1 then return "dot-secrets" end
	local home = env.HOME
	if home and home ~= "" then
		local candidate = home:gsub("/+$", "") .. "/.local/bin/dot-secrets"
		if vim.fn.executable(candidate) == 1 then return candidate end
	end
	return nil
end

--- Fallback: ask the CLI for the vault as JSON, asynchronously.
---
--- Used only when the direct cache read is not usable (for example if a
--- future dot-secrets changes the cache layout) or when called explicitly.
--- `vim.system` never blocks the UI; the callback applies the same
--- AI-key-only filter. Failures are recorded silently — no message is shown
--- unless the user asks for status.
---
---@param opts? { override?: boolean, on_done?: fun(count: number, state: string) }
---@return boolean started `true` when a CLI call was launched
function M.refresh_via_cli(opts)
	opts = opts or {}
	if cli_pending then return false end

	local exe = M.cli_path()
	if not exe then
		last = { state = "unavailable", source = nil, count = 0 }
		if opts.on_done then opts.on_done(0, "unavailable") end
		return false
	end

	cli_pending = true
	vim.system({ exe, "export", "--shell", "json" }, { text = true }, function(res)
		vim.schedule(function()
			cli_pending = false

			local values = nil
			if res.code == 0 and type(res.stdout) == "string" then values = decode_object(res.stdout) end

			if values then
				local count = apply_values(values, opts.override)
				last = { state = "ok", source = "cli", count = count }
				if opts.on_done then opts.on_done(count, "ok") end
				return
			end

			local stderr = type(res.stderr) == "string" and res.stderr:lower() or ""
			local state = "unavailable"
			if stderr:find("expired", 1, true) then
				state = "expired"
			elseif stderr:find("locked", 1, true) then
				state = "locked"
			end
			last = { state = state, source = nil, count = 0 }
			if opts.on_done then opts.on_done(0, state) end
		end)
	end)
	return true
end

-- KEY VALIDATION

--- Check if an API key environment variable is set and non-empty.
---
---@param env_var string Environment variable name (e.g. `"ANTHROPIC_API_KEY"`)
---@return boolean available `true` if the variable is set and non-empty
function M.has_key(env_var)
	local val = env[env_var]
	return val ~= nil and val ~= ""
end

--- Count how many AI provider keys are configured.
---
---@return number available Number of providers with valid API keys
---@return number total Total number of known providers
function M.count_keys()
	local available = 0
	local keys = M.AI_KEYS
	for i = 1, #keys do
		if M.has_key(keys[i].env) then available = available + 1 end
	end
	return available, #keys
end

-- MASKED DISPLAY

--- Get a masked representation of an API key for safe display.
---
--- Display rules:
--- • Not set:   `"❌ not set"`
--- • ≤10 chars: first 3 + asterisks (e.g. `"sk-***"`)
--- • >10 chars: first 7 + `"***…"` + last 3 (e.g. `"sk-proj***…xyz"`)
---
---@param env_var string Environment variable name
---@return string masked Safe-to-display representation
function M.masked(env_var)
	local val = env[env_var]
	if not val or val == "" then return "❌ not set" end
	local len = #val
	if len <= 10 then return val:sub(1, 3) .. rep("*", len - 3) end
	return val:sub(1, 7) .. "***…" .. val:sub(-3)
end

-- VAULT STATUS

--- Format the time left until an expiry epoch, e.g. `"5h46m"`.
---@param expires number Expiry epoch in seconds
---@return string remaining
function M.format_remaining(expires)
	local remaining = math.max(0, (tonumber(expires) or 0) - os.time())
	local hours = math.floor(remaining / 3600)
	local minutes = math.floor((remaining % 3600) / 60)
	if hours > 0 then return fmt("%dh%02dm", hours, minutes) end
	if minutes > 0 then return fmt("%dm", minutes) end
	return fmt("%ds", remaining)
end

--- Describe the session cache for display (never includes values).
---
---@param dir? string Cache directory (defaults to `M.cache_dir()`)
---@return { state: string, text: string, count?: number, expires?: number }
function M.vault_info(dir)
	local cache = M.read_cache(dir)

	if cache.state == "ok" then
		return {
			state = "ok",
			count = cache.count,
			expires = cache.expires,
			text = fmt("unlocked — %d variables, expires in %s", cache.count or 0, M.format_remaining(cache.expires)),
		}
	elseif cache.state == "expired" then
		return {
			state = "expired",
			expires = cache.expires,
			text = "session expired — run `dot-secrets unlock`, then :AIReload",
		}
	elseif cache.state == "corrupt" then
		return { state = "corrupt", text = "cache unreadable — run `dot-secrets unlock`, then :AIReload" }
	end

	return { state = "locked", text = "locked — run `dot-secrets unlock`, then :AIReload" }
end

-- STATUS DISPLAY

--- Build the lines displayed by `:AIStatus` (exposed for tests).
---
---@param opts? { dir?: string } Options (`dir` overrides the cache directory)
---@return string[] lines
function M.status_lines(opts)
	opts = opts or {}
	local available, total = M.count_keys()
	local keys = M.AI_KEYS
	local sep = rep("─", 55)

	local lines = {
		"🔐 AI API Keys Status",
		sep,
	}
	local n = 2

	for i = 1, #keys do
		local entry = keys[i]
		local has = M.has_key(entry.env)
		n = n + 1
		lines[n] = fmt("  %s %s %-10s %s", has and "✅" or "❌", entry.icon, entry.name, M.masked(entry.env))
	end

	n = n + 1
	lines[n] = sep
	n = n + 1
	lines[n] = "  🦙 Ollama      (no key needed — local)"
	n = n + 1
	lines[n] = sep
	n = n + 1
	lines[n] = fmt("  📊 %d/%d providers configured", available, total)

	local info = M.vault_info(opts.dir)
	n = n + 1
	lines[n] = "  🔐 Vault: " .. info.text

	if info.state ~= "ok" and not M.cli_path() then
		n = n + 1
		lines[n] = "     ⚠️  dot-secrets CLI not found (PATH / ~/.local/bin)"
	end

	if last.state == "ok" and last.source == "cli" then
		n = n + 1
		lines[n] = "  📥 Last load: dot-secrets CLI"
	end

	-- Names only: any vault variable that has no provider in AI_KEYS is shown
	-- so it is obvious why it is not copied into vim.env. Values never appear.
	local cache = M.read_cache(opts.dir)
	if cache.state == "ok" and cache.env then
		local mapped = {}
		for i = 1, #keys do
			mapped[keys[i].env] = true
		end
		local unmapped = {}
		for name in pairs(cache.env) do
			if not mapped[name] then unmapped[#unmapped + 1] = name end
		end
		table.sort(unmapped)
		if #unmapped > 0 then
			n = n + 1
			lines[n] = fmt("  🗝️  Vault: %d keys not mapped to providers: %s", #unmapped, table.concat(unmapped, ", "))
		end
	end

	return lines
end

--- Display a formatted status notification for all AI API keys.
---
--- Shows each provider with a ✅/❌ indicator, masked key value, the
--- dot-secrets vault state (locked/unlocked/expired) and an unlock hint.
function M.status()
	notify(table.concat(M.status_lines(), "\n"), vim.log.levels.INFO, { title = "AI Secrets" })
end

-- USER COMMANDS

--- Register user commands for secrets management.
---
--- Commands:
--- • `:AIStatus`  — Show AI provider keys (masked) and the dot-secrets vault state
--- • `:AISecrets` — Alias for `:AIStatus`
--- • `:AIReload`  — Re-read the AI keys from the dot-secrets vault and show status
---
--- Guarded by `commands_registered` flag — safe to call multiple times.
function M.setup_commands()
	if commands_registered then return end
	commands_registered = true

	local cmd = vim.api.nvim_create_user_command

	cmd("AIStatus", function()
		M.status()
	end, { desc = "🔐 Show AI provider keys and dot-secrets vault state" })

	cmd("AISecrets", function()
		M.status()
	end, { desc = "🔐 Show AI provider keys and dot-secrets vault state (alias)" })

	cmd("AIReload", function()
		M.reload()
	end, { desc = "🔐 Reload AI provider keys from the dot-secrets vault" })
end

-- EXPLICIT RELOAD

--- Re-read the AI keys from the vault on explicit request (`:AIReload`).
---
--- Always overrides existing `vim.env` values with the vault's. Tries the
--- session cache first; if that is not usable, falls back to the
--- `dot-secrets export --shell json` CLI asynchronously and reports the
--- outcome. A missing CLI or a locked vault produces one clear message.
---
---@return number count Number of AI keys loaded synchronously from the cache
function M.reload()
	local count = M.refresh({ override = true, fallback = false })
	if count > 0 then
		notify(fmt("🔐 Loaded %d AI key(s) from the dot-secrets session cache", count), vim.log.levels.INFO, {
			title = "AI Secrets",
		})
		M.status()
		return count
	end

	if M.cli_path() then
		M.refresh_via_cli({
			override = true,
			on_done = function(n)
				if n > 0 then
					notify(fmt("🔐 Loaded %d AI key(s) from dot-secrets", n), vim.log.levels.INFO, { title = "AI Secrets" })
				else
					notify("🔐 No AI keys loaded — " .. M.vault_info().text, vim.log.levels.WARN, { title = "AI Secrets" })
				end
				M.status()
			end,
		})
		return 0
	end

	notify(
		"🔐 No AI keys loaded — "
			.. M.vault_info().text
			.. "\n   dot-secrets CLI not found (looked on PATH and ~/.local/bin)",
		vim.log.levels.WARN,
		{ title = "AI Secrets" }
	)
	M.status()
	return 0
end

-- INITIALIZATION

--- Initialize the secrets module — register commands and load keys when needed.
---
--- Called from init.lua's deferred Phase 6 callback. When any known AI key is
--- already in `vim.env` (shell-launched Neovim), no vault I/O happens now:
--- missing vault keys are topped up on the next tick. Otherwise the session
--- cache is read directly — two small local file reads, not a subprocess —
--- on that first scheduled tick, before lazy.nvim's VeryLazy callback loads
--- the AI plugin specs. A locked, expired or missing cache is recorded
--- silently and never blocks startup.
---
---@param opts? { override?: boolean, fallback?: boolean }
---@return number available Number of AI provider keys present after init
function M.init(opts)
	M.setup_commands()

	local available = M.count_keys()
	if available > 0 then
		-- The shell exported the vault (terminal-launched Neovim). Defer any
		-- top-up of missing vault keys so startup stays untouched.
		last = { state = "env", source = "env", count = available }
		vim.schedule(function()
			M.refresh({ override = opts and opts.override, fallback = opts and opts.fallback })
		end)
		return available
	end

	return M.refresh(opts)
end

return M
