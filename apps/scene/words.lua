-- A room with doors, lamps and a cat, as an editor has it: many objects, and one program that says what each kind does.
-- In a real editor the engine has the objects. Here it is the table `scene`.
-- Whoever draws the room reads the offer `lines`, all of it each time:
--   kind NAME                  a thing of the program, so `add` can bring one more
--   object N on|held|off X Y LIGHT CALLED TEXT    held: it stands still. off: the program has no lines for it.
--                              CALLED: `lamp 2`
--   row N NAME KIND own|line FROM TO M VALUE     below its object: a value on its card. KIND is empty if Tell can't
--                              know it. own: set on the card, line: as its lines say. FROM, TO: how far a number goes,
--                              empty if it has no end. M: the object that it holds, or 0
--   word N NAME VALUES         below its rows: a word for `do`, and the names of its values
--   answer N yes|no TEXT       what became of the last `card`, `do` or `hold`, and for which object
-- and sends the events at the end. How values stand in a line: wire.lua.
local ROOM, BRIGHTEST = { x = 400, y = 300 }, 10                     -- chosen 2026-12-26
local AT_FIRST = { { "door", 50, 110 }, { "lamp", 130, 70 }, { "lamp", 200, 70 }, { "lamp", 270, 70 },
  { "door", 350, 110 }, { "cat", 200, 230 } }                        -- a door comes before the lamps it may hold
local PLAIN = { yes = true, no = false }

local function number(text)
  local v = tonumber(text)
  return v and v - v == 0 and v or nil                               -- some Luas read `inf` and `nan` as numbers too
end
-- `unlock "gold" 2` as the word and a list of its values, or nil and what is wrong
local function words_of(app, text)
  local word, rest = text:match("^%s*([%a_][%w_]*)%s*(.-)%s*$")
  if not word then return nil, 'Write a word that its lines teach, like: `unlock "gold"`' end
  local values = {}
  while rest ~= "" do
    local value, more = rest:match('^"([^"]*)"%s*(.*)$')
    if not value then
      local one = rest:match("^%S+")
      more, value = rest:match("^%S+%s*(.*)$"), PLAIN[one]
      if value == nil then value = one == "nothing" and app.nothing or number(one) end
      if value == nil then
        return nil, ('`%s` is no value. Text needs quotes, like: `%s "gold"`'):format(one, word) end
    end
    values[#values + 1], rest = value, more
  end
  return word, values
end

-- What programs can say. object_of(thing): the object that it is, or an empty table
local function words(app, object_of)
  local function place(name, help)
    app.setting { name = name, kind = "number", start = 0, from = 0, to = ROOM[name], help = help,
      get = function(thing) return object_of(thing)[name] end,
      set = function(thing, value) object_of(thing)[name] = value end }
  end
  place("x", "How far to the right it is.")
  place("y", "How far down it is.")
  app.setting { name = "light", kind = "number", start = 0, from = 0, to = BRIGHTEST, help = "How bright it is." }
  app.setting { name = "text", kind = "text", start = "", help = "What is written over it." }
  app.hint { names = "brightness bright glow", says = "Write `light`, like: `light = 5`", given = true }
  app.hint { names = "title name label", says = 'Write `text`, like: `text = "open"`', given = true }
  app.hint { names = "print write_line say show", says = 'Write it over a thing, like: `text = "hello"`' }
  app.hint { names = "ask", says = "There is no box to type in here. Values are set on the card." }
  app.hint { names = "make remove", says = "Things come and go in the window: `add` and `take away`." }
end

-- The objects, each a thing of the program: { n, name, called, x, y, card, thing }. thing: none as long as the program
-- never had lines for it. Tell keeps that thing for good, also while its lines are gone
local function room_of(app)
  local scene, last, count = {}, 0, {}                               -- scene: N -> an object. count: for each name
  local number_of = app.memory()                                     -- thing -> the N of its object
  app.on("new", function(thing, n) number_of[thing] = n end)         -- n: from `app.put`, so its lines know its place
  app.on("gone", function(thing) number_of[thing] = nil end)
  local room = { scene = scene, kinds = {}, answer = nil }           -- kinds: the things of all programs so far
  function room.object(thing) return scene[number_of[thing]] end
  function room.is_there(o) return o.thing ~= nil and not app.gone(o.thing) end      -- has the program lines for it?
  function room.rows(o) return room.is_there(o) and app.card(o.thing) or {} end
  function room.each()                                               -- in the order in which they came
    local n = 0
    return function()
      repeat n = n + 1 until scene[n] or n > last
      return scene[n]
    end
  end
  function room.give_card(o) return app.change(o.thing, o.card) end      -- a name without a line waits for one
  local function put(o)
    o.thing = o.thing or app.put(o.name, nil, o.n)
  end
  local function new(name, x, y)
    last, count[name] = last + 1, (count[name] or 0) + 1
    scene[last] = { n = last, name = name, called = name .. " " .. count[name], x = x, y = y, card = {} }
    return scene[last]
  end
  function room.add(name) put(new(name, ROOM.x / 2, ROOM.y / 2)) end
  function room.take(o)
    if o.thing then app.remove(o.thing) end
    scene[o.n] = nil
  end
  local function put_all()                                           -- first all of them, for a card may hold any
    for o in room.each() do put(o) end
    for o in room.each() do if room.is_there(o) then room.give_card(o) end end
  end
  for _, o in ipairs(AT_FIRST) do new(o[1], o[2], o[3]) end
  app.puts(function(name)                                            -- all of them: nothing is in the room by itself
    if not room.kinds[name] then room.kinds[#room.kinds + 1], room.kinds[name] = name, true end
    return true
  end)
  app.on("start", put_all)
  app.on("replaced", function()                                      -- there may be lines now for one that had none
    room.answer = nil
    put_all()
  end)
  return room
end

-- What comes from outside. set(object, name, text) changes its card or its place. Gives true, or nil and why not
local function events(app, room, set)
  local function event(name, takes, run)                             -- run(object, values)
    table.insert(takes, 1, { "object", "number", from = 1, whole = true })
    app.event { name = name, takes = takes,
      run = function(n, ...) if room.scene[n] then run(room.scene[n], ...) end end }
  end
  event("move", { { "x", "number" }, { "y", "number" } }, function(o, x, y) set(o, "x", x); set(o, "y", y) end)
  event("card", { { "name", "text" }, { "value", "text" } }, function(o, name, text)
    local ok, why = set(o, name, text)
    room.answer = not ok and { "answer", o.n, false, why } or nil
  end)
  local NO_LINES = "The program has no lines for `%s`."
  -- `move` still moves a held one, for that is the hand of the person. A word for it isn't done, and `app.let` says why
  event("hold", { { "still", "yes or no" } }, function(o, still)
    local ok, why = nil, NO_LINES:format(o.name)
    if room.is_there(o) then ok, why = (still and app.hold or app.let_go)(o.thing) end
    room.answer = not ok and { "answer", o.n, false, why } or nil
  end)
  event("do", { { "text", "text" } }, function(o, text)
    local ok, why = nil, NO_LINES:format(o.name)
    if room.is_there(o) then
      ok, why = words_of(app, text)
      if ok then ok, why = app.let(o.thing, ok, (table.unpack or unpack)(why)) end
    end
    room.answer = { "answer", o.n, ok ~= nil, ok and ("`%s` does `%s`."):format(o.called, text) or why }
  end)
  event("take", {}, room.take)
  app.event { name = "add", takes = { { "name", "text" } }, run = room.add }
end
local function setter(app, room)
  local MAKE = { number = number, text = tostring,                   -- a value of that kind out of a text, or nil
    ["yes or no"] = function(text) return PLAIN[text] end,
    thing = function(text)
      if text == "nothing" then return app.nothing end
      return (room.scene[number(text)] or {}).thing
    end }
  return function(o, name, text)
    local kind = ROOM[name] and "number"
    for _, row in ipairs(room.rows(o)) do if row.name == name then kind = row.kind end end
    if not MAKE[kind] then return nil, ("`%s` can't be changed here."):format(name) end
    local was, value = o.card[name], MAKE[kind](text)
    if value == nil then return nil, ("`%s` can't be `%s`. It takes: %s."):format(name, text, kind) end
    if ROOM[name] then o[name] = math.max(0, math.min(ROOM[name], value)) return true end
    o.card[name] = value
    local ok, why = room.give_card(o)
    if not ok then o.card[name] = was end                            -- `light = 11` is refused, and nothing changed
    return ok, why
  end
end

-- What there is to see
local function offer(app, room)
  local function held(v)                                             -- the N of the object that it holds, and its text
    if v == nil then return 0, "" end                                -- its line hasn't had its turn
    local all = app.kind(v) == "thing" and app.items(v) or {}
    local o = #all == 1 and room.object(all[1])
    if #all == 1 and app.gone(all[1]) then return 0, "nothing" end
    return o and o.n or 0, o and o.called or app.text(v)
  end
  local function show(r, o)
    local there, rows, has = room.is_there(o), room.rows(o), {}
    local how = there and (app.held(o.thing) and "held" or "on") or "off"
    r[#r + 1] = { "object", o.n, how, o.x, o.y, there and o.thing.light or 0, o.called,
      there and o.thing.text or "" }
    for _, row in ipairs(rows) do has[row.name] = true end
    for _, name in ipairs { "x", "y" } do                            -- a place is on every card, also without a line
      if there and not has[name] then
        rows[#rows + 1] = { name = name, kind = "number", from = 0, to = ROOM[name], now = o[name] } end
    end
    for _, row in ipairs(rows) do
      local own, n, text = o.card[row.name] ~= nil and "own" or "line", held(row.now)
      r[#r + 1] = { "row", o.n, row.name, row.kind or "", own, row.from or "", row.to or "", n, text }
    end
    for _, whose in ipairs(there and { o.thing, "Program" } or {}) do      -- it does those of the left edge too
      for _, w in ipairs(app.taught(whose) or {}) do
        r[#r + 1] = { "word", o.n, w.name, table.concat(w.takes, " ") }
      end
    end
  end
  app.offers { name = "lines", run = function()
    local r = {}
    for _, name in ipairs(room.kinds) do
      if not select(2, app.things(name)) then r[#r + 1] = { "kind", name } end
    end
    for o in room.each() do show(r, o) end
    r[#r + 1] = room.answer
    return r
  end }
end

return { name = "scene", kit = 4, goes_on = true, uses = { "library" }, without = { "print", "ask" },
  setup = function(app)
  local room = room_of(app)
  words(app, function(thing)
    while app.outer(thing) do thing = app.outer(thing) end           -- a part is where its object is
    return room.object(thing) or {}
  end)
  events(app, room, setter(app, room))
  offer(app, room)
end }
