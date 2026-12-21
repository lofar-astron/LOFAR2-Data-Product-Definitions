-- lofarschema.lua
--
-- Render LOFAR JSON Schemas (see schemas/) as LaTeX tables. Loaded by
-- lofarschema.sty; requires LuaLaTeX.
--
-- The layout of a table comes from the schema's "x-table" annotation:
--   kind      "attributes": one row per entry of "properties" (in file order),
--             columns Field/Keyword, Type, Example, Description.
--             "enum": one row per entry of a "oneOf"/"enum" list; columns
--             given by x-table.columns, lists by x-table.sections.
--   caption, short-caption, label, placement, colspec, x-latex-note.
-- Plain-text fields are escaped for TeX; fields named "x-latex-<field>"
-- override "<field>" and are passed on unchanged.

local M = {}

---------------------------------------------------------------------------
-- A small JSON decoder that remembers the order of object keys.
---------------------------------------------------------------------------

local key_order = setmetatable({}, { __mode = "k" })
M.null = setmetatable({}, { __tostring = function() return "null" end })

local function decode(str, source)
  local pos = 1

  local function fail(msg)
    local line = select(2, str:sub(1, pos):gsub("\n", "")) + 1
    error(string.format("lofarschema: %s: JSON error at line %d: %s", source, line, msg), 0)
  end

  local function skip_ws()
    pos = str:find("[^ \t\r\n]", pos) or (#str + 1)
  end

  local function utf8_char(cp)
    return utf8.char(cp)
  end

  local parse_value

  local function parse_string()
    pos = pos + 1 -- opening quote
    local parts = {}
    while true do
      local c = str:sub(pos, pos)
      if c == "" then fail("unterminated string") end
      if c == '"' then pos = pos + 1; break end
      if c == "\\" then
        local e = str:sub(pos + 1, pos + 1)
        local simple = { ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }
        if simple[e] then
          parts[#parts + 1] = simple[e]
          pos = pos + 2
        elseif e == "u" then
          local cp = tonumber(str:sub(pos + 2, pos + 5), 16) or fail("bad \\u escape")
          pos = pos + 6
          if cp >= 0xD800 and cp <= 0xDBFF and str:sub(pos, pos + 1) == "\\u" then
            local lo = tonumber(str:sub(pos + 2, pos + 5), 16)
            if lo and lo >= 0xDC00 and lo <= 0xDFFF then
              cp = 0x10000 + (cp - 0xD800) * 0x400 + (lo - 0xDC00)
              pos = pos + 6
            end
          end
          parts[#parts + 1] = utf8_char(cp)
        else
          fail("bad escape \\" .. e)
        end
      else
        local stop = str:find('["\\]', pos) or (#str + 1)
        parts[#parts + 1] = str:sub(pos, stop - 1)
        pos = stop
      end
    end
    return table.concat(parts)
  end

  local function parse_object()
    pos = pos + 1
    local obj, keys = {}, {}
    key_order[obj] = keys
    skip_ws()
    if str:sub(pos, pos) == "}" then pos = pos + 1; return obj end
    while true do
      skip_ws()
      if str:sub(pos, pos) ~= '"' then fail("expected object key") end
      local k = parse_string()
      skip_ws()
      if str:sub(pos, pos) ~= ":" then fail("expected ':'") end
      pos = pos + 1
      if obj[k] == nil then keys[#keys + 1] = k end
      obj[k] = parse_value()
      skip_ws()
      local c = str:sub(pos, pos)
      pos = pos + 1
      if c == "}" then return obj end
      if c ~= "," then fail("expected ',' or '}'") end
    end
  end

  local function parse_array()
    pos = pos + 1
    local arr = {}
    skip_ws()
    if str:sub(pos, pos) == "]" then pos = pos + 1; return arr end
    while true do
      arr[#arr + 1] = parse_value()
      skip_ws()
      local c = str:sub(pos, pos)
      pos = pos + 1
      if c == "]" then return arr end
      if c ~= "," then fail("expected ',' or ']'") end
    end
  end

  parse_value = function()
    skip_ws()
    local c = str:sub(pos, pos)
    if c == "{" then return parse_object()
    elseif c == "[" then return parse_array()
    elseif c == '"' then return parse_string()
    end
    for word, value in pairs({ ["true"] = true, ["false"] = false, ["null"] = M.null }) do
      if str:sub(pos, pos + #word - 1) == word then pos = pos + #word; return value end
    end
    local num = str:match("^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
    if num and #num > 0 then
      pos = pos + #num
      return math.tointeger(tonumber(num)) or tonumber(num)
    end
    fail("unexpected character '" .. c .. "'")
  end

  local value = parse_value()
  skip_ws()
  if pos <= #str then fail("trailing characters") end
  return value
end

--- Keys of a decoded JSON object, in file order.
function M.keys(obj)
  return key_order[obj] or {}
end

M.decode = decode

---------------------------------------------------------------------------
-- Loading schemas and resolving references
---------------------------------------------------------------------------

local cache = {}

local function find_file(path)
  local f = io.open(path, "r")
  if f then f:close(); return path end
  if kpse and kpse.find_file then
    return kpse.find_file(path)
  end
end

function M.load(path)
  if cache[path] then return cache[path] end
  local found = find_file(path)
  if not found then error("lofarschema: cannot find schema file '" .. path .. "'", 0) end
  local f = assert(io.open(found, "r"))
  local text = f:read("a")
  f:close()
  local doc = decode(text, path)
  cache[path] = doc
  return doc
end

local function dirname(path)
  return path:match("^(.*/)") or ""
end

--- Resolve a "$ref"-style reference ("file.json", "#/ptr", "file.json#/ptr")
--- relative to the schema file `base_path`. Returns the node and its file.
function M.resolve(ref, base_path)
  local file, pointer = ref:match("^([^#]*)#?(.*)$")
  local path = (file == "" and base_path) or (dirname(base_path) .. file)
  local node = M.load(path)
  for part in pointer:gmatch("[^/]+") do
    part = part:gsub("~1", "/"):gsub("~0", "~")
    node = node[math.tointeger(tonumber(part)) and (tonumber(part) + 1) or part]
    if node == nil then error("lofarschema: cannot resolve '" .. ref .. "' in " .. base_path, 0) end
  end
  return node, path
end

---------------------------------------------------------------------------
-- Formatting
---------------------------------------------------------------------------

local tex_specials = {
  ["\\"] = "\\textbackslash{}", ["{"] = "\\{", ["}"] = "\\}", ["#"] = "\\#",
  ["$"] = "\\$", ["%"] = "\\%", ["&"] = "\\&", ["_"] = "\\_",
  ["~"] = "\\textasciitilde{}", ["^"] = "\\textasciicircum{}",
}

function M.escape(s)
  return (tostring(s):gsub("[\\{}#$%%&_~^]", tex_specials))
end

--- The LaTeX text of field `key` of `node`: x-latex-<key> as is, else <key> escaped.
local function field(node, key)
  local latex = node["x-latex-" .. key]
  if latex ~= nil then return latex end
  local v = node[key]
  if v == nil or v == M.null then return nil end
  return M.escape(v)
end

local function scalar_text(v)
  if type(v) == "table" then
    local items = {}
    for _, x in ipairs(v) do items[#items + 1] = tostring(x) end
    return table.concat(items, ",")
  end
  return tostring(v)
end

--- A value as typeset in the tables: strings quoted, everything in typewriter.
local function value_text(v)
  if type(v) == "string" or type(v) == "table" then
    return "\\texttt{`" .. M.escape(scalar_text(v)) .. "'}"
  end
  return "\\texttt{" .. M.escape(scalar_text(v)) .. "}"
end

local function table_env(spec, placement, body_lines)
  local out = {}
  local function add(s) out[#out + 1] = s end
  add("\\begin{table}[" .. placement .. "]")
  add("\\centering")
  add("\\begin{tabular}{" .. spec.colspec .. "}")
  for _, l in ipairs(body_lines) do add(l) end
  add("\\end{tabular}")
  local caption = spec["x-latex-caption"] or (spec.caption and M.escape(spec.caption))
  if caption then
    local short = spec["short-caption"] and ("[" .. M.escape(spec["short-caption"]) .. "]") or ""
    add("\\caption" .. short .. "{" .. caption .. "}")
  end
  if spec.label then add("\\label{" .. spec.label .. "}") end
  add("\\end{table}")
  return out
end

---------------------------------------------------------------------------
-- Table kinds
---------------------------------------------------------------------------

local function attributes_body(schema, path, spec)
  local required = {}
  for _, name in ipairs(schema.required or {}) do required[name] = true end
  local lines = {
    "\\hline",
    "\\textsc{Field/Keyword} & \\textsc{Type} & \\textsc{Example} & \\textsc{Description} \\\\",
    " & & & \\\\",
    "\\hline \\hline",
  }
  for _, name in ipairs(M.keys(schema.properties or {})) do
    local p = schema.properties[name]
    if p.deprecated ~= true then
      local key = required[name] and ("\\small\\texttt{" .. M.escape(name) .. "}")
        or ("\\small\\textit{" .. M.escape(name) .. "}")
      local typ = "\\small\\texttt{" .. M.escape(p["x-ddd-type"] or p.type or "") .. "}"
      local example = "---"
      if p.examples and p.examples[1] ~= nil then example = value_text(p.examples[1]) end
      local desc = field(p, "description") or ""
      lines[#lines + 1] = string.format("%s & %s & %s & %s \\\\", key, typ, example, desc)
    end
  end
  lines[#lines + 1] = "\\hline"
  return lines
end

local function enum_entries(node)
  if node.oneOf then return node.oneOf end
  if node.anyOf then return node.anyOf end
  local entries = {}
  for _, v in ipairs(node.enum or {}) do entries[#entries + 1] = { const = v } end
  return entries
end

local function enum_body(schema, path, spec)
  local columns = spec.columns or {
    { key = "const", header = "\\textsc{Value}", format = "value" },
    { key = "description", header = "\\textsc{Description}" },
  }
  local headers = {}
  for i, c in ipairs(columns) do headers[i] = c.header or M.escape(c.key) end
  local lines = { "\\hline", table.concat(headers, " & ") .. " \\\\", "\\hline \\hline" }
  for _, section in ipairs(spec.sections or { { ref = "#" } }) do
    if section["x-latex-heading"] then
      lines[#lines + 1] = section["x-latex-heading"] .. " \\\\"
      lines[#lines + 1] = "\\hline"
    end
    local node = M.resolve(section.ref, path)
    for _, entry in ipairs(enum_entries(node)) do
      local cells = {}
      for i, c in ipairs(columns) do
        local v = entry[c.key]
        if c.format == "value" and v ~= nil then
          cells[i] = value_text(v)
        else
          cells[i] = field(entry, c.key) or ""
        end
      end
      lines[#lines + 1] = table.concat(cells, " & ") .. " \\\\"
    end
    lines[#lines + 1] = "\\hline"
  end
  if spec["x-latex-note"] then lines[#lines + 1] = spec["x-latex-note"] .. " \\\\" end
  return lines
end

local kinds = {
  attributes = { body = attributes_body, colspec = "|lp{1.5cm}rp{5cm}|" },
  enum = { body = enum_body, colspec = "|lp{9cm}|" },
}

--- The LaTeX lines of the table for the schema in `path`.
function M.table_lines(path, placement)
  local schema = M.load(path)
  local spec = schema["x-table"] or {}
  local kind = kinds[spec.kind or "attributes"]
  if not kind then error("lofarschema: unknown x-table.kind '" .. tostring(spec.kind) .. "' in " .. path, 0) end
  local s = {}
  for k, v in pairs(spec) do s[k] = v end
  s.colspec = s.colspec or kind.colspec
  if placement == nil or placement == "" then placement = spec.placement or "htbp" end
  return table_env(s, placement, kind.body(schema, path, s))
end

--- Typeset the table (called from \schemaTable in lofarschema.sty).
function M.print_table(path, placement)
  local ok, result = pcall(M.table_lines, path, placement)
  if not ok then
    tex.error(tostring(result))
    return
  end
  for _, line in ipairs(result) do tex.sprint(line) end
end

return M
