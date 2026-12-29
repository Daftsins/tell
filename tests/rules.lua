-- RULES.md: this reads the page itself, runs every example on it and compares with what the page says. There is no second copy.
-- `page` and `programs` do the same for another page of this shape: the library's tests use them for apps/library/EXAMPLES.md.
-- The page: `# ` a part, `## ` one rule, paragraphs (one line each) and code moved in by 4 spaces. An example is, in this order:
--   Save this as `tools` first:            only with a second program, whose code follows
--   (the program)
--   When it asks, type `Ann`, then `5`.    only if it asks
--   It prints:                             the printed lines follow as code
--   On line 3 Tell says: ...               one for each message, exactly, to the end of the line
--   On line 3 Tell remarks: ...            the same for each remark: the program runs, and that line may not be meant so
-- What the page doesn't say didn't happen. With no `On line` nothing may be told, and with no `It prints:` nothing may be printed.
local PAGE = "RULES.md"
local PROMISED = "tests/promised/RULES.md"                           -- the page of the last version that is out, 1.2. Each rule and each program on it stays: people and the skill find them by their heading
local WIDE = 40                                                      -- letters of a code line: the longest on apps/library/WORDS.md, which the window shows unbroken
local AFTER, QUIET = 10, 5                                           -- seconds played after the last answer, and how many of them nothing may happen in. Chosen for this page: no example may take longer than 5
local APPS = { { "window", 2 }, { "library", 0 } }                   -- where it runs, and how long the person thinks. How fast one types may change nothing

local function length(s) return select(2, s:gsub("[^\128-\191]", "")) end
-- more(l, example): for a page whose examples say what happens in another way (tests/sound_page.lua). Gives yes if it took the line, or yes and what is wrong with it
local function examples(source, more)                                    -- { rule, says, program, at, other, answers, prints, tells, remarks }, and what is wrong with the page
  local list, wrong, names = {}, {}, {}
  local rule, example, code, wants, n = nil, nil, nil, "program", 0  -- wants: what the next piece of code is
  local function bad(line, why) wrong[#wrong + 1] = ("line %d: %s"):format(line, why) end
  local function example_ends()
    if not example then return end
    if not example.program then bad(example.at, "there is no program here")
    elseif not example.prints and not example.shows and #example.tells + #example.remarks == 0 then bad(example.at, "this example doesn't say what happens")
    else list[#list + 1] = example; if rule then rule.count = rule.count + 1; example.number = rule.count end end
    if wants == "prints" then bad(n, "`It prints:` and nothing after it") end
    example, wants = nil, "program"
  end
  local function rule_ends()
    example_ends()
    if rule and rule.count == 0 then bad(rule.at, ("`%s` has no example"):format(rule.name)) end
  end
  local function begins(at) example = { rule = rule.name, says = rule, at = at, answers = {}, tells = {}, remarks = {} } end
  local function code_ends()
    if not code then return end
    local text, at = table.concat(code, "\n"), code.at
    code = nil
    if not rule then bad(at, "this code stands under no rule") return end
    if wants == "other" then example.other.code = text; wants = "program"
    elseif wants == "prints" then example.prints = text; example.prints_at = at; wants = "done"
    else
      if example and example.program then example_ends() end
      if not example then begins(at) end
      example.program, example.at, wants = text, at, "done"
    end
  end
  for l in (source .. "\n"):gmatch("(.-)\n") do
    n = n + 1
    local c = l:match("^    (.*)$")
    if c then
      if length(c) > WIDE then bad(n, "this code is wider than " .. WIDE) end
      if not code then code = { at = n } end
      code[#code + 1] = c
    else
      code_ends()
      local takes, why
      if more and example and example.program then takes, why = more(l, example) end
      if l == "" then                                                -- only ends what stands above it
      elseif l:find("^## %S") then
        rule_ends()
        local name = l:sub(4)
        if names[name] then bad(n, "there are two rules called " .. name) end
        names[name] = true; rule = { name = name, at = n, text = "", count = 0 }
      elseif l:find("^# %S") then rule_ends(); rule = nil
      elseif not l:find("^[%a`]") then bad(n, "only parts, rules, paragraphs and code may stand here")
      elseif not rule then                                           -- what a part begins with
        if l:find("^It prints") or l:find("^On line") or l:find("^When it asks") or l:find("^Save this as") then bad(n, "this belongs to an example") end
      elseif wants == "other" or wants == "prints" then bad(n, "code has to follow here")
      elseif l:find("^Save this as") then
        example_ends()
        local name = l:match("^Save this as `(%w+)` first:$")
        if name then begins(n); example.other = { name = name }; wants = "other" else bad(n, "write: Save this as `tools` first:") end
      elseif l:find("^When it asks") then
        local rest = l:match("^When it asks, type (.+)%.$")
        if not rest or not example or example.prints or #example.tells + #example.remarks > 0 or #example.answers > 0 then bad(n, "write: When it asks, type `Ann`, then `5`. It stands right below the program")
        else
          rest = rest .. ", then "
          local whole = rest:gsub("`([^`]+)`, then ", function(a) example.answers[#example.answers + 1] = a return "" end)
          if whole ~= "" then bad(n, "write: When it asks, type `Ann`, then `5`.") end
        end
      elseif l:find("^It prints") then
        if l ~= "It prints:" or not example or example.prints or #example.tells + #example.remarks > 0 then bad(n, "write: It prints: It stands below the program, before `On line`") else wants = "prints" end
      elseif takes then
        if why then bad(n, why) end
      elseif l:find("^On line %d+ Tell remarks") then
        local line, text = l:match("^On line (%d+) Tell remarks: (.+)$")
        if not line or not example then bad(n, "write: On line 3 Tell remarks: ... It stands below the program")
        else example.remarks[#example.remarks + 1] = { line = tonumber(line), text = text, at = n } end
      elseif l:find("^On line") then
        if example and #example.remarks > 0 then bad(n, "what Tell says stands above what it remarks") end
        local line, text = l:match("^On line (%d+) Tell says: (.+)$")
        if not line or not example then bad(n, "write: On line 3 Tell says: ... It stands below the program")
        else example.tells[#example.tells + 1] = { line = tonumber(line), text = text, at = n } end
      else example_ends(); rule.text = rule.text .. l .. "\n" end
    end
  end
  code_ends(); rule_ends()
  if #list == 0 then bad(1, "there are no examples") end
  return list, wrong
end

-- what Tell makes of `use`, for a Lua that got its programs built ahead: the other program's lines, then these with that line left empty
local function joined(e)
  if not e.other then return e.program end
  return e.other.code .. "\n" .. e.program:gsub('use "' .. e.other.name .. '"', "", 1)
end
local function played(H, app, e, think)                              -- { prints = { line, ... }, tells = { { line, text }, ... }, remarks = the same, odd = what never may be }
  local run, T, hears = H.fresh(7, app)
  local got, left = { prints = {}, tells = {}, remarks = {} }, {}
  for i, a in ipairs(e.answers) do left[i] = a end
  local since, asked = 0, nil                                        -- steps since the last answer, and since the question
  local late = (AFTER - QUIET) * run.SECOND / run.length
  local function happened() if since > late and not got.odd then got.odd = ("something still happens after %d s"):format(AFTER - QUIET) end end
  hears.print = function(s) happened(); for l in (s .. "\n"):gmatch("(.-)\n") do got.prints[#got.prints + 1] = l end end
  hears.problem = function(line, text) happened(); got.tells[#got.tells + 1] = { line = line, text = text } end
  hears.remark = function(line, text) happened(); got.remarks[#got.remarks + 1] = { line = line, text = text } end
  hears.ask = function(s) asked = 0; if #left == 0 then got.odd = "nobody answers `" .. s .. "`" end end
  local source = e.program
  if e.other then
    if H.load then T.host.files.write(e.other.name .. ".tell", e.other.code) else source = joined(e) end
  end
  local ok, line, text = run:start(source)
  if not ok then got.tells[1] = { line = line, text = text } return got end
  while since < AFTER * run.SECOND / run.length do
    run:step(); since = since + 1
    if asked then
      asked = asked + 1
      if left[1] and asked >= think * run.SECOND / run.length then
        asked, since = nil, 0                                        -- first, because the answer may bring the next question
        run:send("answer", table.remove(left, 1))
      end
    end
  end
  if #left > 0 then got.odd = "nobody asked for the answer `" .. left[1] .. "`" end
  return got
end
local function told_other(e, got)                                    -- of the messages and the remarks. Nothing if they are as the page says
  for _, kind in ipairs { "tells", "remarks" } do
    local want, is, what = e[kind], got[kind], kind == "tells" and "message" or "remark"
    for i = 1, math.max(#want, #is) do
      local function said(t) return t and ("line %s: %s"):format(tostring(t.line), t.text) or "(no " .. what .. ")" end
      if said(want[i]) ~= said(is[i]) then return ("%s %d should be `%s` and is `%s`"):format(what, i, said(want[i]), said(is[i])) end
    end
  end
end
local function differs(e, got)                                       -- nil, or the first thing that isn't as the page says
  if got.odd then return got.odd end
  local n, want = 0, (e.prints and e.prints .. "\n" or ""):gmatch("(.-)\n")
  while true do
    n = n + 1
    local x, y = want(), got.prints[n]
    if x ~= y then
      local told = got.tells[1] and (" (told on line %s: %s)"):format(tostring(got.tells[1].line), got.tells[1].text) or ""
      return ("printed line %d should be `%s` and is `%s`"):format(n, x or "(the end)", y or "(the end)") .. told
    end
    if not x then break end
  end
  return told_other(e, got)
end

local function words_of(code)                                        -- every name in it. In a text only what stands in { }, and nothing in a note
  local r = {}
  for l in (code .. "\n"):gmatch("(.-)\n") do
    local bare = l:gsub('"([^"]*)"', function(s) local inside = " " for x in s:gmatch("{([^}]*)}") do inside = inside .. x .. " " end return inside end):gsub("%-%-.*$", "")
    for w in bare:gmatch("[%a_][%w_]*") do r[w:lower()] = true end
  end
  return r
end
local function uncovered(list, language)                             -- the words with no rule that names them and shows them in an example that works
  local has, r = {}, {}
  for _, e in ipairs(list) do if #e.tells == 0 then
    e.words = e.words or words_of(e.program)
    if not e.named then e.named = {} for s in e.says.text:gmatch("`([^`]*)`") do for w in pairs(words_of(s)) do e.named[w] = true end end end
    for w in pairs(e.words) do if e.named[w] then has[w] = true end end
  end end
  for w in pairs(language) do if not has[w] then r[#r + 1] = w end end
  table.sort(r); return r
end

local BROKEN = {                                                     -- pages that aren't right
  { "no result", "## a\n    print 1\n" },
  { "code that belongs to nothing", "# a\n    print 1\n## b\n    print 1\nIt prints:\n    1\n" },
  { "a rule without an example", "## a\nIt is so.\n## b\n    print 1\nIt prints:\n    1\n" },
  { "a row", "## a\n- It is so.\n    print 1\nIt prints:\n    1\n" },
  { "two rules with one name", "## a\n    print 1\nIt prints:\n    1\n## a\n    print 1\nIt prints:\n    1\n" },
  { "a message without its line", "## a\n    print 1\nOn line x Tell says: no\n" },
  { "a remark without its text", "## a\n    print 1\nOn line 1 Tell remarks:\n" },
  { "a message below a remark", "## a\n    print 1\nOn line 1 Tell remarks: a\nOn line 1 Tell says: b\n" },
  { "nothing after it prints", "## a\n    print 1\nIt prints:\n" },
  { "a line that is almost right", "## a\n    print 1\nIt prints\n    1\n" },
}
local function programs(H, path)                                    -- every one, for both apps: { [app] = { name = source } }
  local all, r = examples(H.source(path)), {}
  for _, app in ipairs(APPS) do
    r[app[1]] = {}
    for _, e in ipairs(all) do r[app[1]][("%s: %s %d"):format(path, e.rule, e.number)] = joined(e) end
  end
  return r
end
-- label: how its checks are called. language: the words that must have an example, as the keys of a table. whose: "Tell's words"
local function page(H, label, path, language, whose)
  local source = H.source(path)
  local list, wrong = examples(source)
  H.check(label .. ": the page has its shape", #wrong == 0, table.concat(wrong, " | "))
  local results = {}
  for _, app in ipairs(APPS) do
    for i, e in ipairs(list) do
      local name = (label .. ": %s %d (%s)"):format(e.rule, e.number, app[1])
      H.try(name, function()
        local got = played(H, app[1], e, app[2])
        if app[1] == "window" then results[i] = got end
        local note = differs(e, got)
        H.check(name, not note, note)
      end)
    end
  end
  local none = uncovered(list, language)
  H.check(label .. ": each of " .. whose .. " has an example", #none == 0, "none for: " .. table.concat(none, " "))

  -- does this test notice it? Each thing the page says is changed on the page, and compared with what was played
  local lines = {}
  for l in (source .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = l end
  local missed, tried = {}, 0
  local function changed(i, at, to)
    local was = lines[at]
    lines[at] = to; local again = examples(table.concat(lines, "\n")); lines[at] = was
    tried = tried + 1
    if to == was or not again[i] or not results[i] or not differs(again[i], results[i]) then missed[#missed + 1] = "line " .. at end
  end
  for i, e in ipairs(list) do
    if e.prints then
      local at = e.prints_at
      for _ in (e.prints .. "\n"):gmatch("(.-)\n") do changed(i, at, lines[at] .. "x"); at = at + 1 end
    end
    for _, all in ipairs { e.tells, e.remarks } do for _, t in ipairs(all) do
      changed(i, t.at, lines[t.at] .. "x")
      changed(i, t.at, (lines[t.at]:gsub("%d+", t.line + 1, 1)))
    end end
  end
  H.check(label .. ": a changed result is noticed", #missed == 0 and tried > 0, table.concat(missed, ", "))
  missed = {}
  for w in pairs(language) do
    local rest, found = {}, false
    for _, e in ipairs(list) do if not (e.words or words_of(e.program))[w] then rest[#rest + 1] = e end end
    for _, x in ipairs(uncovered(rest, language)) do found = found or x == w end
    if not found then missed[#missed + 1] = w end
  end
  table.sort(missed); H.check(label .. ": a word without an example is noticed", #missed == 0, table.concat(missed, " "))
end
-- what stands on the page of 1.2 and not on this one: a heading, or a program with what it did. The words of a message aren't promised, but its line is
local function lost(old, new)
  local rules, stands, r, said = {}, {}, {}, {}
  local function does(e)
    local t = { e.other and e.other.name .. "\n" .. e.other.code or "", table.concat(e.answers, "\n"), e.prints or "" }
    for _, kind in ipairs { "tells", "remarks" } do for _, x in ipairs(e[kind]) do t[#t + 1] = kind .. " " .. x.line end end
    return table.concat(t, "\0")
  end
  for _, e in ipairs(new) do
    rules[e.rule] = true
    local all = stands[e.program] or {}
    stands[e.program] = all; all[#all + 1] = does(e)
  end
  for _, e in ipairs(old) do
    if not rules[e.rule] and not said[e.rule] then said[e.rule] = true; r[#r + 1] = ("the rule `%s` is gone"):format(e.rule) end
    local all, at = stands[e.program], nil
    for i, x in ipairs(all or {}) do if x == does(e) then at = i end end
    if at then table.remove(all, at)
    else r[#r + 1] = ("under `%s` the program that begins with `%s` %s"):format(e.rule, e.program:match("[^\n]*"), all and "does something else now" or "is gone") end
  end
  return r
end
local function promised(H)
  local source, was = H.source(PAGE), H.source(PROMISED)
  local old, wrong = examples(was)
  local gone = lost(old, (examples(source)))
  H.check("rules: nothing of 1.2 is lost", #wrong == 0 and #old > 0 and #gone == 0, table.concat(#wrong > 0 and wrong or gone, " | "))
  -- does this notice it? Of the page of 1.2 each heading, each program, each result and each line of a message is changed, one at a time
  local lines, missed = {}, {}
  for l in (was .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = l end
  local function noticed(at, to, what)
    local now = lines[at]
    lines[at] = to; local r = lost(old, (examples(table.concat(lines, "\n")))); lines[at] = now
    if to == now or not table.concat(r, "\n"):find(what, 1, true) then missed[#missed + 1] = "line " .. at end
  end
  for _, e in ipairs(old) do
    local first = "`" .. e.program:match("[^\n]*") .. "`"
    if e.number == 1 then noticed(e.says.at, lines[e.says.at] .. " x", ("the rule `%s` is gone"):format(e.rule)) end
    noticed(e.at, lines[e.at] .. " x", first .. " is gone")
    if e.prints then noticed(e.prints_at, lines[e.prints_at] .. "x", first .. " does something else now") end
    for _, t in ipairs(e.tells) do noticed(t.at, (lines[t.at]:gsub("%d+", t.line + 1, 1)), first .. " does something else now") end
  end
  H.check("rules: what is lost is noticed", #missed == 0, table.concat(missed, ", "))
end
return {
  long = "long", examples = examples, joined = joined, uncovered = uncovered, told_other = told_other, page = page, programs = programs,
  small = function(H) return programs(H, PAGE) end,
  main = function(H)
    page(H, "rules", PAGE, H.compiler.language, "Tell's words")
    promised(H)
    for _, b in ipairs(BROKEN) do H.check("rules: a page with " .. b[1], #select(2, examples(b[2])) > 0, "nothing was said about it") end
  end,
}
