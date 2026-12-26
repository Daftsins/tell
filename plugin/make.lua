-- Makes of a sound in Tell what a plugin needs. The build calls it (tell.cmake). With any Lua from 5.1 on:
--   lua make.lua SOUND.tell SETTINGS.txt OUT_FOLDER [--parts FOLDER]... [--add]
-- OUT_FOLDER is there already, and gets two files, written only when something in them has changed:
--   sound.h      what `tell sound` makes. The struct is always `tell_made::Sound`
--   settings.h   the places a DAW has for the knobs, and what is known of each
-- SETTINGS.txt has a line `name kind unit = first` for each knob there ever was, and its place in there is its place in
-- a DAW: `number`, `number %`, `time ms`, `time s` or `yes`. A DAW saves a value in the unit it shows, so that stays
-- what it was at first, also when the knob gets another range. Behind the = is the first value the knob had last, in
-- that unit: a copy that is made while the knob is gone saves it, and has it when the knob is there again. A new knob
-- goes to the end with --add, which writes first values anew too, and without it the build stops. A knob that is gone
-- keeps its place, hidden, and gets it back when it is there again.
-- --parts: a folder with a `words.lua`, an app that uses `sound` or the one before it. The last one goes first when a
-- header is looked for.
-- --add is for a tuning build, which plays the Lua of the sound (tune.h). OUT_FOLDER gets parts.cpp then too: where all
-- of it is, the sound as it is now, and each word made of C++, also those that the sound doesn't use yet.
-- A mistake is told like a compiler does it, `sound.tell:LINE: text`, and it ends with 1. A remark stops nothing:
-- `sound.tell:LINE: remark: text`.
local here = arg[0]:match("^(.*)[/\\]") or "."
local top = here .. "/.."

local function stop(text) io.stderr:write(text, "\n") os.exit(1) end
local function last(path) return path:match("[^/\\]*$") end
local function options(list)
  local r, parts, add, i = {}, {}, false, 1
  while list[i] do
    if list[i] == "--parts" then i = i + 1; parts[#parts + 1] = list[i]
    elseif list[i] == "--add" then add = true
    else r[#r + 1] = list[i] end
    i = i + 1
  end
  if #r ~= 3 then stop("lua make.lua SOUND.tell SETTINGS.txt OUT_FOLDER [--parts FOLDER]... [--add]") end
  return r[1], r[2], r[3], parts, add
end
local sound_file, settings_file, out, parts, add = options(arg)
local function wrong_at(line, text) stop(("%s:%s: %s"):format(last(sound_file), tostring(line or 1), text)) end

-- ---------------------------------------------------------------- the program
local ok, take = pcall(dofile(here .. "/take.lua"), top, parts)
if not ok then stop(tostring(take)) end
local tell, files = take.tell, take.files
local program, line, text = take.sound(sound_file,
  files.read(sound_file) or stop(("There is no program %s"):format(sound_file)))
if not program then if line then wrong_at(line, text) else stop(text) end end
for _, r in ipairs(program.remarks) do
  io.stderr:write(("%s:%s: remark: %s\n"):format(last(sound_file), tostring(r.line or 1), r.text)) end
local sound = program.sound
local function wrong_knob(k, why) wrong_at(take.place(program, k.line, why)) end

-- ---------------------------------------------------------------- the places
local KIND = { ["number"] = "number", ["time"] = "time", ["yes or no"] = "yes" }
local NOTES = [[
-- The knobs this plugin ever had, in the order in which they came. Tell adds new ones at the end, and writes behind
-- the = what a new copy begins with. Nobody sorts this file, changes a line or takes one out: a DAW finds a saved
-- setting by its place in here, and saves it in the unit that stands there.
]]
-- How a DAW shows it: the number of `kind_of` in settings.h, its unit, and how many of these are 1 in Tell
local SHOWN = { ["number"] = { 0, "", 1 }, ["number %"] = { 1, "%", 100 }, ["time ms"] = { 2, "ms", 1000 },
  ["time s"] = { 3, "s", 1 }, ["yes"] = { 4, "", 1 } }
local function shown_first(k)                                        -- for a knob that is new
  if k.percent then return "number %" end
  if k.kind == "time" then return k.to <= 1 and "time ms" or "time s" end
  return KIND[k.kind]
end
local function key(name, kind) return take.low(name) .. " " .. kind end
local function places_in(text)
  local list, at, number = {}, {}, 0
  for l in (text .. "\n"):gmatch("(.-)\r?\n") do
    number = number + 1
    if l:find("%S") and not l:find("^%s*%-%-") then
      local name, kind, unit, first = l:match("^%s*(%S+)%s+(%a+)%s*([^%s=]*)%s*=%s*(%S+)%s*$")
      local how = name and (unit == "" and kind or kind .. " " .. unit)
      if not SHOWN[how] or not tonumber(first) then
        stop(("%s:%d: a line is a name, then `number`, `number %%`, `time ms`, `time s` or `yes`, and `= 5`.")
          :format(last(settings_file), number)) end
      if at[key(name, kind)] then
        stop(("%s:%d: `%s` is in here twice."):format(last(settings_file), number, name)) end
      list[#list + 1] = { name = name, kind = kind, how = how, first = first, line = number }
      at[key(name, kind)] = list[#list]
    end
  end
  return list, at
end
local function write(path, text)
  if files.read(path) == text then return end
  local ok, why = files.at(".").write(path, text)
  if not ok then stop(("%s can't be written: %s"):format(path, why)) end
end
local function all_places()
  local was = files.read(settings_file)
  local text = was or NOTES
  local list, at = places_in(text)
  local function first_of(k, how) return ("%.9g"):format(k.start * SHOWN[how][3]) end      -- all the digits a float has
  local function line_of(p) return ("%s %s = %s"):format(p.name, p.how, p.first) end
  local other = {}                                                   -- number of a line -> what it has to be now
  for i, k in ipairs(sound.knobs) do
    local kind = KIND[k.kind]
    local p = at[key(k.name, kind)]
    if not p then
      if not add then
        stop(("`%s` isn't in settings.txt yet. Build the tuning build once, or DAWs can't find it again.")
          :format(k.name)) end
      p = { name = k.name, kind = kind, how = shown_first(k) }
      p.first = first_of(k, p.how)
      list[#list + 1] = p
      text = text .. (text:find("\n$") and "" or "\n") .. line_of(p) .. "\n"
    elseif p.line and p.first ~= first_of(k, p.how) then
      p.first = first_of(k, p.how)
      other[p.line] = line_of(p)
    end
    p.knob, p.number = k, i - 1
  end
  local number = 0
  text = text:gsub("[^\n]*\n?", function(l)
    number = number + 1
    return other[number] and other[number] .. (l:match("\r?\n$") or "")
  end)
  if add then write(settings_file, text) end
  return list
end

-- ---------------------------------------------------------------- the headers
local function mark(from) return ("// made by plugin/make.lua of Tell %s from %s. Change that, not this.\n"):format(
  tell.version.text, from) end
local function number(v)                                             -- all of its digits, as C++ writes a double
  local s = ("%.17g"):format(v)
  return s:find("[.eE]") and s or s .. ".0"
end
-- A text of C++, plain ASCII: MSVC reads other bytes as it likes
local function quoted(s)
  return '"' .. s:gsub('[%c"\\\127-\255]', function(c) return ("\\%03o"):format(c:byte()) end) .. '"'
end
local function sound_header()
  local ok, text = pcall(tell.cpp, sound, "Sound")
  if not ok then stop(tostring(text)) end
  local from, to = text:find("\nstruct Sound {\n", 1, true)
  assert(from and not text:find("\nstruct Sound {\n", to, true), "to_cpp.lua writes its struct in another way now")
  return mark(last(sound_file)) .. text:sub(1, from) .. "namespace tell_made {" .. text:sub(from) .. "}\n"
end
-- What a hidden place may hold, whatever its knob goes to when it comes back: a DAW cuts a saved value at the ends.
-- 2^30, which a float has exactly
local WIDE = 1073741824
local function row(p, id)
  local label = p.name:gsub("_", " ")
  if p.kind == "yes" then
    return ("{%s, %s, \"\", 0.0f, 1.0f, %s, 2, nullptr, no_yes, 2, %s, %s}"):format(quoted(id), quoted(label),
      tonumber(p.first) == 1 and "1.0f" or "0.0f", tostring(p.knob ~= nil), tostring(p.knob == nil)) end
  if not p.knob then
    return ("{%s, %s, \"\", -%d.0f, %d.0f, float(%s), 0, nullptr, nullptr, 0, false, true}"):format(quoted(id),
      quoted(label), WIDE, WIDE, number(tonumber(p.first))) end
  local k, how = p.knob, SHOWN[p.how]
  local from, to = k.from * how[3], k.to * how[3]
  -- a float has some 7 digits and stays below 10^30 in the SDK (paramInfoProblem in its plugin.h)
  if not (to - from > math.max(math.abs(from), math.abs(to)) * 1e-6) or math.max(math.abs(from), math.abs(to)) >= 1e30
  then wrong_knob(k, ("A DAW can't turn `%s`: its least and its most are too near, or too big."):format(k.name)) end
  local skew = "1.0f"                                                -- as the window of `sound` does it, View.swift
  if k.from > 0 and k.to >= 100 * k.from then
    skew = ("gsdf::skewForCentre(float(%s), float(%s), float(std::sqrt(%s * %s)))"):format(number(from), number(to),
      number(from), number(to)) end
  return ("{%s, %s, %s, float(%s), float(%s), float(%s), 0, nullptr, nullptr, 0, true, false, false, %s}"):format(
    quoted(id), quoted(label), quoted(how[2]), number(from), number(to), number(k.start * how[3]), skew)
end
local SETTINGS = [[
#pragma once
#define GSDF_NUM_PARAMS @places@
#include <cmath>
#include <gsdf/plugin.h>
namespace tell_made {
constexpr int places = @places@;      // what a DAW has, also for knobs that are gone
constexpr int shown = @shown@;       // how many of them are knobs of the sound now
constexpr bool has_memory = @memory@;  // it sounds on when nothing comes in any more: a memory, or a part in C++
// For each place. A list in C++ has at least one, so without a knob there is one that nobody asks for
constexpr int knob_of[] = {@knob@};     // the number of its knob in the sound, or -1
constexpr int kind_of[] = {@kind@};     // what a DAW has: 0 the number itself, 1 %, 2 ms, 3 s, 4 yes or no
constexpr double first_of[] = {@first@};  // the first value, as the sound has it
inline const char *const no_yes[] = {"no", "yes"};
inline const gsdf::ParamInfo params[] = {
    @rows@};
}  // namespace tell_made
]]
local function settings_header()
  local list, seen, count = all_places(), {}, 0
  local knob, kind, first, rows = {}, {}, {}, {}
  for i, p in ipairs(list) do
    local low = take.low(p.name)
    rows[i] = row(p, seen[low] and p.name .. "." .. p.kind or p.name)
    seen[low] = true
    if p.knob then count = count + 1 end
    knob[i] = p.knob and p.number or -1
    kind[i] = SHOWN[p.how][1]
    first[i] = p.knob and number(p.knob.start) or "0.0"
  end
  local function all(r, none) return #r > 0 and table.concat(r, ", ") or none end
  local has = { places = tostring(#list), shown = tostring(count), knob = all(knob, "-1"), kind = all(kind, "0"),
    memory = tostring(#sound.stores + #sound.parts > 0), first = all(first, "0.0"),
    rows = #rows > 0 and table.concat(rows, ",\n    ") or "{}" }
  return mark(last(sound_file) .. " and " .. last(settings_file)) .. SETTINGS:gsub("@(%l+)@", has)
end

-- ---------------------------------------------------------------- for a tuning build
local PARTS = [[
#include "@tune@"
@headers@
namespace {
@each@
const char *const folders[] = {@folders@};
const tell_plugin::tune::Knob knobs[] = {@knobs@};
const LivePart parts[] = {@parts@};
const char lua[] =
@lua@;
}  // namespace
const tell_plugin::tune::Made tell_made_tune{@file@, @top@, folders, @folder count@, lua, knobs, @knob count@,
                                             parts, @part count@};
]]
-- What live.h wants of a word that a C++ struct works out
local ONE = [[
void *make@n@(double rate) {
  auto it = std::make_unique<@struct@>();
  it->prepare(rate);
  return it.release();
}
void free@n@(void *it) { delete static_cast<@struct@ *>(it); }
void reset@n@(void *it) ON_AUDIO { static_cast<@struct@ *>(it)->reset(); }
double next@n@(void *it, const double *v) ON_AUDIO { return static_cast<@struct@ *>(it)->next(@values@); }
]]
local function put_in(text, values) return (text:gsub("@([%l ]+)@", values)) end
local function parts_file()
  local headers, each, list, seen = {}, {}, {}, {}
  for i, x in ipairs(take.parts()) do
    local values = {}
    for k = 1, x.count do values[k] = ("v[%d]"):format(k - 1) end
    if not seen[x.header] then headers[#headers + 1] = ("#include %s"):format(quoted(x.header)) end
    seen[x.header] = true
    each[i] = put_in(ONE, { n = tostring(i), struct = "::" .. x.struct, values = table.concat(values, ", ") })
    list[i] = ("{%s, make%d, free%d, reset%d, next%d}"):format(quoted(x.made_of), i, i, i, i)
  end
  local folders, knobs, lines = {}, {}, {}
  for i, folder in ipairs(parts) do folders[i] = quoted(folder) end
  for i, k in ipairs(sound.knobs) do
    knobs[i] = ("{%s, %s, %s, %s, 0}"):format(quoted(k.name), quoted(take.low(k.name)), quoted(k.kind), number(k.start))
  end
  for l in sound.lua:gmatch("[^\n]*\n?") do if l ~= "" then lines[#lines + 1] = "    " .. quoted(l) end end
  local function all(r, none) return #r > 0 and table.concat(r, ", ") or none end      -- C++ has no list of nothing
  return mark(last(sound_file)) .. put_in(PARTS, { tune = here .. "/tune.h", headers = table.concat(headers, "\n"),
    each = table.concat(each), folders = all(folders, "nullptr"), knobs = all(knobs, "{}"), parts = all(list, "{}"),
    lua = table.concat(lines, "\n"), file = quoted(sound_file), top = quoted(top),
    ["folder count"] = tostring(#folders), ["knob count"] = tostring(#knobs), ["part count"] = tostring(#list) })
end

local settings = settings_header()                                   -- both are there, or none is written
local header = sound_header()
local tuned = add and parts_file()
write(out .. "/settings.h", settings)
write(out .. "/sound.h", header)
if tuned then write(out .. "/parts.cpp", tuned) end
