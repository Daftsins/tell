-- What `save` writes: any value as JSON (RFC 8259), so other programs can read it. A time is
-- {"time":{"s":2},"tell":1}, so a person's own `time` is never taken for one. Gives pack(value) and unpack(text).
return function(app)
local kind, letter = app.kind, app.file("words/alphabet").letter
local ESCAPE = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
local function quoted(s)
  return '"' .. s:gsub('[%c"\\]', function(c) return ESCAPE[c] or ("\\u%04x"):format(c:byte()) end) .. '"'
end
local PACK, pack = {}, nil
function PACK.nothing() return "null" end
PACK["yes or no"], PACK.text = tostring, quoted
function PACK.number(v)
  return v == math.floor(v) and math.abs(v) < 9007199254740992 and ("%d"):format(v) or ("%.17g"):format(v)
end
function PACK.time(v)
  local r = {}
  for unit, n in pairs(v) do r[#r + 1] = quoted(unit) .. ":" .. pack(n) end
  return '{"time":{' .. table.concat(r, ",") .. '},"tell":1}'
end
function PACK.list(v)
  local r = {}
  for i, x in ipairs(v) do r[i] = pack(x) end
  return "[" .. table.concat(r, ",") .. "]"
end
function PACK.named(v)
  local r = {}
  for i, k in ipairs(v.order) do r[i] = quoted(k) .. ":" .. pack(v.by[k]) end
  return "{" .. table.concat(r, ",\n") .. "}"
end
function pack(v)
  local how = PACK[kind(v)]
  if how then return how(v) end
  app.fail(("Only numbers, texts, times, yes, no and lists can be saved, and this is %s."):format(app.what(v)))
end

-- ---------------------------------------------------------------- and back
-- Each reads from `s.at` on in `s.text` and moves it along. What isn't JSON ends in an error, which `unpack` catches.
local BACK = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t", ['"'] = '"', ["\\"] = "\\", ["/"] = "/" }
local WORDS = { ["true"] = true, ["false"] = false, ["null"] = app.nothing }
local value
local function next_sign(s)                                          -- past the spaces
  s.at = s.text:find("[^ \t\r\n]", s.at) or #s.text + 1
  return s.text:sub(s.at, s.at)
end
local function code(s, a)                                            -- `\u010d`, also in two halves
  local n = tonumber(s.text:match("^%x%x%x%x", a + 2) or error(), 16)
  s.at = a + 6
  local low = n >= 0xD800 and n < 0xDC00 and s.text:match("^\\u(%x%x%x%x)", s.at)
  if low then n = 0x10000 + (n - 0xD800) * 1024 + tonumber(low, 16) - 0xDC00; s.at = s.at + 6 end
  return letter(n)
end
local function text(s)
  local r = {}
  s.at = s.at + 1
  while true do
    local a = s.text:find('["\\]', s.at) or error()
    r[#r + 1] = s.text:sub(s.at, a - 1)
    if s.text:sub(a, a) == '"' then s.at = a + 1; return table.concat(r) end
    local c = s.text:sub(a + 1, a + 1)
    if c == "u" then r[#r + 1] = code(s, a) else r[#r + 1] = BACK[c] or error(); s.at = a + 2 end
  end
end
local function several(s, close, one)                                -- with commas between them
  s.at = s.at + 1
  if next_sign(s) == close then s.at = s.at + 1 return end
  while true do
    one()
    local c = next_sign(s)
    s.at = s.at + 1
    if c == close then return elseif c ~= "," then error() end
  end
end
local function by_name(s)
  local r = app.named()
  several(s, "}", function()
    if next_sign(s) ~= '"' then error() end
    local k = text(s)
    if next_sign(s) ~= ":" then error() end
    s.at = s.at + 1
    if r.by[k] == nil then r.order[#r.order + 1] = k end
    r.by[k] = value(s)
  end)
  local t = r.by.time
  if #r.order == 2 and r.by.tell == 1 and kind(t) == "named" and #t.order > 0 then return app.time(t.by) end
  return r
end
function value(s)
  local c = next_sign(s)
  if c == '"' then return text(s) elseif c == "{" then return by_name(s) end
  if c == "[" then
    local r = {}
    several(s, "]", function() r[#r + 1] = value(s) end)
    return app.list(r)
  end
  for w, v in pairs(WORDS) do if s.text:sub(s.at, s.at + #w - 1) == w then s.at = s.at + #w return v end end
  local n = s.text:match("^%-?%d+%.?%d*[eE]?[-+]?%d*", s.at) or error()
  s.at = s.at + #n
  return tonumber(n) or error()
end
local function unpack_text(source)                                   -- the value, or nil if it isn't JSON
  local s = { text = source, at = 1 }
  local ok, v = pcall(function()
    local all = value(s)
    if next_sign(s) ~= "" then error() end
    return all
  end)
  if ok then return v end
end
return { pack = pack, unpack = unpack_text }
end
