-- A sound made of parts: a program names them, sets them and connects them, and never makes a sound itself. After each
-- step the description is compared with the last one, and whoever runs Tell is told only when it differs. mac/core.h
-- plays it. A part is known by its name and by what it is, never by its place or its settings.
--   value NAME SETTING NUMBER, volume NUMBER    one value is another one now. A time is in seconds, yes is 1
--   sound ... done                              all of it, between these two:
--     part NAME WHAT                            `strings` is a part of that name
--     value, volume                             as above, all there are
--     connect NAME NAME ...                     one way through the parts to the ear
--   note TEXT                                   what keeps a part from being heard, or nothing any more

-- What each part has. tests/test.sh compares this and the settings below with the table in mac/parts.cpp.
local HAS = { filter = { "cutoff" }, drive = { "amount" }, echo = { "gap", "again", "amount", "slide" } }
local SETTINGS = { "cutoff", "gap", "again", "amount", "slide" }     -- all of them
local AMOUNT = { drive = 0.3, echo = 0.5 }                           -- it begins with another one in each
local MOST = 32                                                      -- parts in one sound: ROOM in mac/core.h

local HINTS = {
  ["wire plug patch route chain"] = "Write `connect`, like: `connect strings wah`",
  ["lowpass"] = "Write `part = filter` in a thing.", ["distortion overdrive"] = "Write `part = drive` in a thing.",
  ["reverb"] = "Write `part = echo` in a thing.",
}
local GIVEN = { ["frequency freq"] = "How bright a filter sounds is its `cutoff`.",
  ["feedback"] = "How much of an echo comes again is `again`, like: `again = 40%`",
  ["mix wet"] = "How much of a part is heard is its `amount`, like: `amount = 50%`",
  ["delay"] = "The time between two echoes is their `gap`, like: `gap = 300ms`" }

local function settings(app)
  app.setting { name = "part", kind = "part", start = app.nothing,
    help = "What this thing does to the sound: `filter`, `drive` or `echo`." }
  app.setting { name = "cutoff", kind = "number", start = 800, from = 20, to = 20000,
    help = "How bright a filter lets the sound be: nearly nothing above so many Hz is heard." }
  app.setting { name = "gap", kind = "time", start = app.time(300, "ms"), from = app.time(1, "ms"),
    to = app.time(2, "s"), help = "How long after a sound its echo comes." }
  app.setting { name = "again", kind = "number", start = 0.4, from = 0, to = 0.9,
    help = "How much of an echo comes back once more: with 40% each one is 40% as loud as the last." }
  app.setting { name = "amount", kind = "number", from = 0, to = 1, follows = { "part" },
    start = function(t) return AMOUNT[t.part.name] or 0 end,
    help = "How strong it is: of a drive how rough, and of an echo how loud the echoes are." }
  app.setting { name = "slide", kind = "yes or no", start = true,
    help = "Does the pitch bend when `gap` changes, as on a tape? With `no` the echo fades over to its new place." }
  app.setting { name = "volume", kind = "number", start = 0.5, from = 0, to = 1, whole = true,
    help = "How loud everything is." }
end

-- ---------------------------------------------------------------- what the program says
local function quoted(names) return "`" .. table.concat(names, "`, `") .. "`" end
-- Whether a way through the parts can be part of a sound. Gives what is wrong with it, if anything
local function ways(app)
  local r = {}
  function r.is_source(p) return app.kind(p) == "source" end
  function r.name(p)                                                 -- `rack.wah`: two racks may both have a `wah`
    if r.is_source(p) then return p.name end
    local outer = app.outer(p)
    return (outer and r.name(outer) .. "." or "") .. app.text(p)
  end
  function r.wrong_part(p)
    if r.is_source(p) then return nil end
    if p.part == app.nothing then
      return ("`%s` is no part of a sound yet. Give it one, like: `part = filter`"):format(r.name(p)) end
    local own = HAS[p.part.name]
    local has = {}
    for _, name in ipairs(own) do has[name] = true end
    for _, name in ipairs(SETTINGS) do
      if not has[name] and app.given(p, name) then
        return ("`%s` is `part = %s`, and that has no `%s`. It has: %s."):format(r.name(p), p.part.name, name,
          quoted(own)) end
    end
  end
  -- links: name -> the names it leads to
  local function leads(links, from, to, seen)
    if from == to then return true end
    seen[from] = true
    for one in pairs(links[from] or {}) do if not seen[one] and leads(links, one, to, seen) then return true end end
    return false
  end
  function r.wrong_way(all)                                          -- the last one, beside those before it
    local links, seen, count = {}, {}, 0
    for _, way in ipairs(all) do for i, p in ipairs(way) do
      local name, before = r.name(p), way[i - 1] and r.name(way[i - 1])
      if not seen[name] then seen[name], count = true, count + 1 end
      if before and r.is_source(p) then
        return ("`%s` makes a sound of its own, so nothing goes into it. It comes first, like: connect %s wah")
          :format(name, name) end
      if before and leads(links, name, before, {}) then
        return ("The sound would go round in a circle here: `%s` leads to `%s` already."):format(name, before) end
      if before then links[before] = links[before] or {}; links[before][name] = true end
    end end
    if count > MOST then return ("One sound has room for %d parts, and these are more."):format(MOST) end
  end
  return r
end

-- ---------------------------------------------------------------- what is told
local function number_of(app, v)
  if app.kind(v) == "time" then return app.seconds(v) end
  if app.kind(v) == "yes or no" then return v and 1 or 0 end
  return v
end
-- The sound as it is now: { parts = { { name, what } }, values = { { name, setting, number } }, ways, volume }, all in
-- the order in which the program connects them. Or nil and what is wrong with it.
local function describe(app, way, all)
  local r, seen = { parts = {}, values = {}, ways = {}, volume = app.program().volume }, {}
  for _, list in ipairs(all) do
    local names = {}
    for i, p in ipairs(list) do
      local name, wrong = way.name(p), way.wrong_part(p)
      if wrong then return nil, wrong end
      names[i] = name
      if not seen[name] then
        seen[name] = true
        local what = way.is_source(p) and p.name or p.part.name
        r.parts[#r.parts + 1] = { name, what }
        for _, k in ipairs(HAS[what] or {}) do r.values[#r.values + 1] = { name, k, number_of(app, p[k]) } end
      end
    end
    r.ways[#r.ways + 1] = names
  end
  return r
end
local function shape(sound)                                          -- all but the numbers, as one text to compare
  local r = {}
  for _, list in ipairs { sound.parts, sound.ways } do
    for _, names in ipairs(list) do r[#r + 1] = table.concat(names, " ") end
    r[#r + 1] = ""
  end
  return table.concat(r, "\n")
end
local function tell(app, sound, last)
  local whole = not last or shape(sound) ~= shape(last)
  if whole then
    app.tell("sound")
    for _, p in ipairs(sound.parts) do app.tell("part", p[1], p[2]) end
  end
  for i, v in ipairs(sound.values) do
    if whole or v[3] ~= last.values[i][3] then app.tell("value", v[1], v[2], v[3]) end end
  if whole or sound.volume ~= last.volume then app.tell("volume", sound.volume) end
  if not whole then return end
  for _, names in ipairs(sound.ways) do app.tell("connect", (table.unpack or unpack)(names)) end
  app.tell("done")
end
-- No mistake: the program is right, but there is something in it that nobody hears
local function unheard(app, way, all)
  if #all == 0 then return "Nothing is connected, so nothing sounds. Write a line like: `connect strings`" end
  local on, source, left = {}, false, {}
  for _, list in ipairs(all) do
    for _, p in ipairs(list) do on[way.name(p)], source = true, source or way.is_source(p) end end
  if not source then return "No `connect` begins with `strings`, so nothing sounds." end
  for _, t in ipairs(app.things()) do
    if t.part ~= app.nothing and not on[way.name(t)] then left[#left + 1] = way.name(t) end end
  if #left == 0 then return "" end
  return ("%s isn't connected, so nobody hears it."):format(table.concat(left, ", "))
end

return { name = "echoes", kit = 3, goes_on = true, uses = { "library" }, setup = function(app)
  for names, says in pairs(HINTS) do app.hint { names = names, says = says } end
  for names, says in pairs(GIVEN) do app.hint { names = names, says = says, given = true } end
  for name in pairs(HAS) do app.value { name = name, sort = "part" } end
  app.value { name = "strings", sort = "source" }
  settings(app)
  app.tells { name = "sound" }
  app.tells { name = "part", takes = { { "name", "text" }, { "what", "text" } } }
  app.tells { name = "value", takes = { { "name", "text" }, { "setting", "text" }, { "number", "number" } } }
  app.tells { name = "volume", takes = { { "number", "number" } } }
  app.tells { name = "connect", takes = { { "names", "text", many = true } } }
  app.tells { name = "done" }
  app.tells { name = "note", takes = { { "text", "text" } } }

  -- now: all `connect`s of the last moment that had one, each with `by`, whose line it is. open: lines began anew, so
  -- what they say now comes to what others said before. last, noted: what was told
  local way, kept = ways(app), app.memory()
  kept.now = { all = {} }
  local function forget(thing)
    local left = {}
    for _, list in ipairs(kept.now.all) do if list.by ~= thing then left[#left + 1] = list end end
    if #left < #kept.now.all then kept.now = { all = left, open = true } end
  end
  app.on("anew", forget)
  app.on("gone", forget)
  app.word { name = "connect", help = "Leads the sound through these parts, in this order, and then to your ear. "
      .. "Several of these lines sound together. Said again later, it counts from then on.",
    example = "connect strings wah tail", takes = { { "parts", "source thing", many = true } },
    run = function(me, ...)
      local at, now = app.seconds(app.moment()), kept.now
      if now.open then now.at, now.open, now.before = at, nil, { (table.unpack or unpack)(now.all) }
      elseif now.at ~= at then now = { at = at, all = {}, before = now.all }; kept.now = now end
      if now.wrong then return end                                     -- all of a moment or nothing
      local list, wrong = { by = me }, nil
      for i, p in ipairs { ... } do
        local all = way.is_source(p) and { p } or app.items(p)
        if #all ~= 1 then
          app.fail(("Each name after `connect` is one part, and `%s` is %d. Write them one by one, like: "
            .. "connect strings wah tail"):format(app.text(p), #all)) end
        list[i] = all[1]
        wrong = wrong or way.wrong_part(list[i])
      end
      now.all[#now.all + 1] = list
      wrong = wrong or way.wrong_way(now.all)
      if not wrong then return end
      now.all, now.wrong = now.before, true
      app.fail(wrong)
    end }
  app.on("after step", function()
    kept.now.open = nil
    local sound, wrong = describe(app, way, kept.now.all)
    local note = wrong or unheard(app, way, kept.now.all)
    if sound then tell(app, sound, kept.last); kept.last = sound end
    if note ~= kept.noted then app.tell("note", note); kept.noted = note end
  end)
end }
