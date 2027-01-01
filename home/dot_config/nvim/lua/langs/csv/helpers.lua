---@file lua/langs/csv/helpers.lua
---@description CSV delimiter detection and line parsing helpers.
---@module "langs.csv.helpers"
---@author ca971
---@license MIT
---@version 1.0.0
---@since 2026-12
---
---@see langs.csv.keymaps CSV buffer-local keymaps consuming these helpers

-- HELPERS — DELIMITER DETECTION & CSV PARSING
--
-- CSV files use different delimiters depending on locale and tool:
-- ├─ Comma (,)     — RFC 4180 standard, most common internationally
-- ├─ Tab (\t)      — TSV files, common in bioinformatics and spreadsheets
-- ├─ Semicolon (;) — common in European locales (where , is decimal sep)
-- └─ Pipe (|)      — PSV files, common in legacy systems and databases
--
-- The detect function counts delimiter occurrences in the first line
-- and returns the most frequent one. On ties, the priority order is:
-- TAB > semicolon > pipe > comma.

--- Auto-detect the delimiter from the first line of the buffer.
---
--- Counts occurrences of four candidate delimiters (tab, comma,
--- semicolon, pipe) and returns the one with the highest frequency.
--- Falls back to comma if no delimiters are found (single-column data).
---
--- ```lua
--- local delim = detect_delimiter()
--- -- Returns "\t" for TSV, "," for CSV, ";" for European CSV, "|" for PSV
--- ```
---
---@return string delimiter Single-character delimiter string
---@private
local function detect_delimiter()
	local first_line = vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] or ""

	---@type integer
	local tab_count = select(2, first_line:gsub("\t", ""))
	---@type integer
	local comma_count = select(2, first_line:gsub(",", ""))
	---@type integer
	local semi_count = select(2, first_line:gsub(";", ""))
	---@type integer
	local pipe_count = select(2, first_line:gsub("|", ""))

	local max = math.max(tab_count, comma_count, semi_count, pipe_count)
	if max == 0 then return "," end
	-- Priority order on ties: TAB > semicolon > pipe > comma
	if max == tab_count then return "\t" end
	if max == semi_count then return ";" end
	if max == pipe_count then return "|" end
	return ","
end

--- Split a CSV line into fields, respecting RFC 4180 quoting rules.
---
--- Handles:
--- - Quoted fields containing the delimiter: `"hello, world"`
--- - Escaped quotes (doubled): `"say ""hello"""`  → `say "hello"`
--- - Empty fields: `a,,c` → `{"a", "", "c"}`
--- - Mixed quoted and unquoted fields
---
--- Does NOT handle:
--- - Multi-line quoted fields (each line is parsed independently)
--- - BOM characters (should be stripped before parsing)
---
--- ```lua
--- local fields = split_csv_line('name,"age, years",city', ",")
--- -- Returns: {"name", "age, years", "city"}
--- ```
---
---@param line string Raw CSV line to parse
---@param delim string Single-character delimiter
---@return string[] fields List of field values (quotes stripped)
---@private
local function split_csv_line(line, delim)
	---@type string[]
	local fields = {}
	---@type string
	local field = ""
	---@type boolean
	local in_quote = false
	---@type integer
	local i = 1

	while i <= #line do
		local c = line:sub(i, i)
		if c == '"' then
			if in_quote and line:sub(i + 1, i + 1) == '"' then
				-- Escaped quote: "" → "
				field = field .. '"'
				i = i + 1
			else
				in_quote = not in_quote
			end
		elseif c == delim and not in_quote then
			fields[#fields + 1] = field
			field = ""
		else
			field = field .. c
		end
		i = i + 1
	end
	fields[#fields + 1] = field
	return fields
end

return {
	detect_delimiter = detect_delimiter,
	split_csv_line = split_csv_line,
}
