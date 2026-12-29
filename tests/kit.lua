-- The kit: what an app may say, what Tell checks for it, and who hears what. All apps here are made up.
local me = "tests/kit"

-- ---------------------------------------------------------------- an app with each kind and each field in it
-- Settings of two kinds, each in both orders, and each also as one for the whole program: { name, kinds, the other order, start }
local PAIRS = { { "tone", "number text", "text number", 5 }, { "calm", "yes or no time", "time yes or no", false },
  { "skin", "number metal", "metal number", 5 }, { "tune", "list text", "text list", "la" } }
-- the kinds, as a message has them
local SAID = { ["number text"] = "a number or a text", ["text number"] = "a text or a number", ["yes or no time"] = "yes or no or a time", ["time yes or no"] = "a time or yes or no",
  ["number metal"] = "a number or a metal", ["metal number"] = "a metal or a number", ["list text"] = "a list or a text", ["text list"] = "a text or a list" }
local function each_order(fn)                                        -- fn(name, kinds, start, whole)
  for _, c in ipairs(PAIRS) do for i = 1, 2 do
    fn(c[1] .. "_" .. i, c[i + 1], c[4]); fn("all_" .. c[1] .. "_" .. i, c[i + 1], c[4], true) end end
end
-- what may stand behind a value of the kind `live`, by its kind: the value
local BEHIND = { ["text"] = { "text", maybe = true }, ["number"] = { "number", maybe = true }, ["any"] = { "any", maybe = true }, ["shown"] = { "shown", maybe = true },
  ["time"] = { "time", maybe = true }, ["yes or no"] = { "yes or no", maybe = true }, ["list"] = { "list", maybe = true }, ["thing"] = { "thing", maybe = true }, ["metal"] = { "metal", maybe = true },
  ["name"] = { "name", choices = { "left", "right" }, maybe = true } }
local app = { name = "bells", kit = 3, setup = function(app)
  local outs, live_text = {}, nil
  app.offers { name = "outs", run = function() return outs end }
  app.offers { name = "live", run = function() return app.peek(live_text) end }
  local function out(s) outs[#outs + 1] = s end
  local function word(d) d.help = d.help or "Made up."; app.word(d) end
  -- says what `run` got: its kind and its text
  local function got(_, ...)
    local r = {}
    for i = 1, select("#", ...) do local v = select(i, ...); r[i] = v == nil and "-" or app.kind(v) .. " " .. app.text(v) end
    out(table.concat(r, ", "))
  end
  local gold = app.value { name = "gold", sort = "metal", holds = { shine = 9 } }
  app.value { name = "tin", sort = "metal", holds = { shine = 1 } }
  app.value { name = "north", sort = "way" }
  app.value { name = "plain" }
  app.unit { name = "swing", shown = "swings", seconds = function() return 0.5 end }
  app.unit { name = "odd", shown = "odds", seconds = function() return "no" end }
  app.setting { name = "gap", kind = "time", start = app.time(0.3, "s"), help = "Time between two." }
  app.setting { name = "short", kind = "time", start = app.time(1, "s"), from = app.time(0, "s"), to = app.time(2, "s"), help = "No more than 2s." }
  app.setting { name = "loudness", kind = "number", start = 5, from = 0, to = 10, help = "How loud." }
  app.setting { name = "notes", kind = "list", start = app.list { 1, 2 }, help = "What it plays." }
  app.setting { name = "metal", kind = "metal", start = gold, help = "What it is of." }
  app.setting { name = "cover", kind = "metal", start = app.nothing, help = "What is over it, if anything." }
  app.setting { name = "count_of_all", kind = "number", start = 1, whole = true, help = "One for the program." }
  app.setting { name = "size", kind = "number", start = 4, two = { "wide", "high" }, help = "Both." }
  app.setting { name = "wide", kind = "number", start = function(t) return t.size * 2 end, follows = { "size" }, help = "Twice the size." }
  app.setting { name = "high", kind = "number", start = 3, help = "How high." }
  app.setting { name = "x", kind = "number", start = 0, moves_along = true, help = "Where." }
  app.setting { name = "label", kind = "text", start = "a", help = "What it says." }
  app.setting { name = "still", kind = "yes or no", start = false, help = "Is it quiet?" }
  app.setting { name = "speed", kind = "number metal", start = 1, above = 0, help = "How fast, or what it is of." }
  each_order(function(name, kinds, start, whole) app.setting { name = name, kind = kinds, start = start, whole = whole, help = "Of two kinds." } end)
  app.setting { name = "drift", kind = "text number", start = 0, moves_along = true, help = "Moves along, if it is a number." }
  -- a value that is a thing or a name, in both orders. `reverb` and `level` are words too
  local FX = { "reverb", "delay", "level" }
  word { name = "reverb", example = "reverb 20%", takes = { { "much", "number" } }, run = got }
  word { name = "level", gives = "number", run = function() return 3 end }
  for i, kind in ipairs { "thing name", "name thing" } do
    word { name = "send_" .. i, example = "send_" .. i .. " reverb 20%", takes = { { "where", kind, choices = FX }, { "much", "number", start = 1 } }, run = got }
    word { name = "mix_" .. i, example = "mix_" .. i .. " reverb 20%", any_order = true, takes = { { "where", kind, choices = FX }, { "much", "number", start = 1 } }, run = got }
    word { name = "after_" .. i, example = "after_" .. i .. " 5 reverb", takes = { { "much", "number" }, { "where", kind, choices = FX } }, run = got }
    word { name = "heard_" .. i, example = "x = heard_" .. i .. " reverb", gives = "text", takes = { { "where", kind, choices = FX } }, run = function(_, v) return app.kind(v) .. " " .. app.text(v) end }
  end
  for i, kind in ipairs { "number name", "name number" } do
    word { name = "set_" .. i, example = "set_" .. i .. " level", takes = { { "to", kind, choices = FX } }, run = got }
    word { name = "sign_" .. i, example = "sign_" .. i .. " a", takes = { { "to", kind, choices = FX, signs = true } }, run = got }
  end
  word { name = "loose", example = "loose reverb", takes = { { "what", "name number" } }, run = got }
  app.sort { name = "spot" }                                         -- no value has it
  app.hint { names = "gong chime", says = "Write `ring`." }
  app.hint { names = "colour", says = "It is of a `metal`.", given = true }

  word { name = "out", example = "out 5", takes = { { "values", "shown", many = true } }, run = function(_, ...) out(table.concat({ ... }, " ")) end }
  -- a word for each kind, by its name
  local KINDS = { a_number = "number", a_text = "text", a_shown = "shown", a_yes = "yes or no", a_time = "time", a_list = "list", a_named = "named",
    a_thing = "thing", an_any = "any", a_file = "file", a_name = "name", a_metal = "metal", a_nothing = "nothing number", either = "list named", one_or_two = "text time" }
  for name, kind in pairs(KINDS) do word { name = name, example = name .. " 5", takes = { { "v", kind } }, run = got } end
  -- a word for each field of a value
  word { name = "ranged", example = "ranged 5", takes = { { "n", "number", from = 0, to = 10 } }, run = got }
  word { name = "from_one", example = "from_one 5", takes = { { "n", "number", from = 1 } }, run = got }
  word { name = "to_nine", example = "to_nine 5", takes = { { "n", "number", to = 9 } }, run = got }
  word { name = "wholes", example = "wholes 5", takes = { { "n", "number", whole = true } }, run = got }
  word { name = "brief", example = "brief 1s", takes = { { "long", "time", from = app.time(0, "s"), to = app.time(2, "s") } }, run = got }
  word { name = "turn", example = "turn left", takes = { { "way", "name", choices = { "left", "right" } } }, run = got }
  word { name = "swung", example = "swung 5 left", takes = { { "n", "number" }, { "way", "name", choices = { "left", "north" }, start = "left" } }, run = got }
  word { name = "started", example = "started 5", takes = { { "n", "number" }, { "loud", "number", start = 7 } }, run = got }
  word { name = "maybe", example = "maybe 5", takes = { { "n", "number" }, { "m", "number", maybe = true }, { "k", "any", maybe = true } }, run = got }
  word { name = "several", example = "several 5 1 2", takes = { { "n", "text" }, { "rest", "number", many = true } }, run = got }
  word { name = "four", example = "four 1 2 3 4", takes = { { "a", "number" }, { "b", "any" }, { "c", "text" }, { "d", "number", start = 9 } }, run = got }
  word { name = "all_whole", example = "all_whole bag", run = got, takes = { { "l", "list", of = "number", from = 0, to = 255, whole = true } } }
  word { name = "all_numbers", example = "all_numbers bag", takes = { { "l", "list named", of = "number", from = 0 } }, run = got }
  word { name = "mixed", example = "mixed 5 2s", any_order = true, run = got,
    takes = { { "n", "number", from = 0 }, { "long", "time", maybe = true }, { "what", "text", start = "x" }, { "way", "name", choices = { "up" }, maybe = true } } }
  word { name = "positive", example = "positive 5", takes = { { "n", "number", above = 0 } }, run = got }
  word { name = "between", example = "between 5", takes = { { "n", "number", above = 0, to = 9 } }, run = got }
  -- the same, with all digits: `text` would hide the last one
  local function digits(...)
    local r = {}
    for i, v in ipairs { ... } do
      if app.kind(v) == "list" or app.kind(v) == "named" then r[i] = "(" .. digits((table.unpack or unpack)(app.items(v))) .. ")"
      else r[i] = ("%.17g"):format(type(v) == "table" and app.seconds(v) or v) end
    end
    return table.concat(r, " ")
  end
  local function exact(_, ...) out(digits(...)) end
  local LOW, HIGH = app.time(0.2, "s"), app.time(0.3, "s")
  word { name = "tight", example = "tight 0.25", takes = { { "n", "number", from = 0.2, to = 0.3 } }, run = exact }
  word { name = "tight_time", example = "tight_time 0.25s", takes = { { "long", "time", from = LOW, to = HIGH } }, run = exact }
  word { name = "tight_two", example = "tight_two 0.25 0.25s", any_order = true, takes = { { "n", "number", from = 0.2, to = 0.3 }, { "long", "time", from = LOW, to = HIGH } }, run = exact }
  word { name = "tight_all", example = "tight_all bag", takes = { { "l", "list named", of = "number", from = 0.2, to = 0.3 } }, run = exact }
  word { name = "tight_times", example = "tight_times bag", takes = { { "l", "list named", of = "time", from = LOW, to = HIGH } }, run = exact }
  word { name = "over_times", example = "over_times bag", takes = { { "l", "list", of = "time", above = HIGH } }, run = exact }
  word { name = "tight_start", example = "tight_start 0.25", takes = { { "n", "number", to = 0.3, start = 0.1 + 0.2 } }, run = exact }
  word { name = "over", example = "over 0.5", takes = { { "n", "number", above = 0.3 } }, run = exact }
  app.setting { name = "tiny", kind = "number", start = 0.25, from = 0.2, to = 0.3, help = "Between two that are near." }
  app.setting { name = "tiny_time", kind = "time", start = LOW, from = LOW, to = HIGH, help = "The same, as a time." }
  app.setting { name = "tiny_whole", kind = "number", start = 0.25, from = 0.2, to = 0.3, whole = true, help = "One for the program." }
  app.setting { name = "tiny_over", kind = "number", start = 1, above = 0.3, help = "More than that." }
  word { name = "say_tiny", run = function(self) exact(self, self.tiny, self.tiny_time, app.program().tiny_whole) end }
  word { name = "say_fits", run = function(self) exact(self, app.fits("tiny", 0.1 + 0.2), app.fits("tiny", 0.3 - 0.1)) end }
  word { name = "press", example = "press left", takes = { { "which", "name", choices = { "left", "right" }, signs = true } }, run = got }
  word { name = "go", example = "go north", takes = { { "where", "way spot" }, { "far", "number text", maybe = true } }, any_order = true, run = got }
  word { name = "place", gives = "spot", run = function() return { name = "place", sort = "spot" } end }
  word { name = "bring_one", example = "bring_one cat", takes = { { "what", "new thing" }, { "loud", "number", maybe = true } }, any_order = true, run = got }
  -- and each field of a word
  word { name = "ring", help = "Lets a bell sound.", example = 'ring "C" 3', hints = { more = "One bell at a time." },
    advice = { { typed = "to NUMBER", says = "A bell stays where it is." }, { typed = "VALUE with TEXT END", says = "First how it sounds: ", write = "3 1" } },
    takes = { { "note", "text" }, { "loud", "number", from = 0, to = 10, start = 5 } }, run = got }
  word { name = "ringing", gives = "yes or no", changes = "always", run = function() return false end }
  word { name = "seldom", gives = "yes or no", changes = "between", run = function() return true end }
  word { name = "weight", gives = "number", run = function() return 3 end }
  word { name = "finish", example = 'finish "no"', gives = "never", takes = { { "why", "shown" } }, run = function(_, why) app.fail_with(why) end }
  word { name = "tower", gives = "any", parts = { height = "number" }, run = function() return { height = 9 } end }
  word { name = "yard", gives = "parts", parts = { width = "number" }, run = function() return { width = 7 } end }
  -- parts of what a word gives that takes values. Its app shows it as nobody can write it, as one of kit 2 may
  local function spot(name, more) more.name, more.parts, more.run = name, { x = "number", y = "number" }, function(_, who, add) return { x = who and 1 or 0, y = 2 + (add or 0) } end; word(more) end
  spot("on_screen", { example = "x = on_screen.x cat", takes = { { "who", "thing" } }, gives = "parts" })
  spot("seen", { example = { "x = seen cat", "out seen.y cat -1" }, takes = { { "who", "thing" }, { "add", "number", maybe = true } }, gives = "any" })
  spot("near", { example = "out (near cat)", takes = { { "who", "thing", maybe = true } }, gives = "parts" })
  word { name = "hears", example = "hears cat", takes = { { "who", "thing" } }, finds = true, run = function(self, who) for _, t in ipairs(app.items(who)) do if t ~= self then return t end end end }
  word { name = "rest", example = "rest 1s", takes = { { "long", "time" } }, takes_time = true, run = function(_, long) app.wait(long) end }
  word { name = "asks", example = "x = asks 5", takes = { { "n", "any" } }, takes_time = true, gives = "any", run = function(_, n) app.frame() return n end }
  word { name = "until_then", takes_time = true, run = function() app.wait_until(app.later(app.moment(), app.time(0.1, "s"))); out(app.text(app.seconds(app.moment()))) end }
  word { name = "has_parts", gives = "yes or no", run = function(self) return app.has_parts(self) end }
  word { name = "slide", example = "slide 1s", takes = { { "long", "time" } }, takes_time = true, sets = { "x" },
    run = function(self, long) local from = self.x; app.during(long, function(k) self.x = from + 10 * k end) end }
  word { name = "round", example = "round 2", takes = { { "n", "number", maybe = true } }, opens = "round", run = function(self, n, lines) out("round " .. tostring(n)); if lines then lines(app.layer(self)) end end }
  word { name = "fold", example = "fold 2", takes = { { "n", "number" }, { "note", "text", maybe = true } }, any_order = true, opens = "fold",
    run = function(self, n, note, lines) lines(app.layer(self, function(length) return app.seconds(length) == n end)) out(app.text(note or "-")) end }
  word { name = "again", under = "round", opens = "round", run = function(on, lines) out("again " .. app.text(on)); lines(app.layer(on)) end }
  word { name = "faster", example = "faster 2", takes = { { "n", "number" } }, under = "round", run = function(on, n) out("faster " .. app.text(n) .. " " .. app.kind(on)) end }
  word { name = "bring", example = "bring cat", takes = { { "what", "new thing" } }, run = function(who, kind) return app.new(kind, who) end }
  -- gives back what it brings, and one that takes a while for that
  word { name = "hand_out", example = "hand_out cat", any_order = true, gives = "thing", takes = { { "what", "new thing" }, { "loud", "number", maybe = true } },
    run = function(who, kind, loud) out("loud " .. app.text(loud or "-")) return app.new(kind, who) end }
  word { name = "send_for", example = "send_for cat", gives = "thing", takes_time = true, takes = { { "what", "new thing" } }, run = function(who, kind) app.wait(app.time(0.1, "s")) return app.new(kind, who) end }
  word { name = "drop", example = "drop cat", takes = { { "who", "thing", own = true } }, run = function(_, who) for _, t in ipairs(app.items(who)) do app.remove(t) end end }
  word { name = "sign", example = 'sign "{x}"', takes = { { "what", "live" } }, run = function(_, fn) live_text = fn end }
  -- one that stays up to date, and behind it one of each kind. up_KIND and in_any_KIND stand on a line, says_KIND gives a text
  for kind, more in pairs(BEHIND) do
    local function takes() local second = { "at" }; for k, v in pairs(more) do second[k == 1 and 2 or k] = v end return { { "words", "live" }, second } end
    local function shown(words, at)
      local first, second = app.place("words"), app.place("at")
      local where = (first and first.from and first.from .. "-" .. first.to or "-") .. (second and second.from and " " .. second.from .. "-" .. second.to or "")
      return ("%s / %s / %s"):format(words(), at == nil and "-" or app.kind(at) .. " " .. app.text(at), where)
    end
    local called = kind:gsub(" ", "_")
    word { name = "up_" .. called, example = "up_" .. called .. ' "a"', takes = takes(), run = function(_, words, at) live_text = words; out(shown(words, at)) end }
    word { name = "says_" .. called, example = "x = says_" .. called .. ' "a"', takes = takes(), gives = "text", run = function(_, words, at) live_text = words; return shown(words, at) end }
    word { name = "in_any_" .. called, example = "in_any_" .. called .. ' "a"', any_order = true, takes = takes(), run = function(_, words, at) live_text = words; out(shown(words, at)) end }
    word { name = "calls_" .. called, example = "calls_" .. called .. ' "a"', takes = { { "words", "any" }, { "at", "any", maybe = true } }, run = function(me, words, at)
      for _, how in ipairs { "up_", "in_any_" } do app.call(how .. called, me, words, at) end
      app.call("up_" .. called, me, function() return "f" end, at); out(app.call("says_" .. called, me, words, at)) end }
  end
  -- `many` of them: each one stays up to date, whichever it is. behind_KIND: one of them, and many of another kind behind it. Those are values
  local function board(...)
    local all, r = { ... }, {}
    for i = 1, #all do local p = app.place("words", i); r[i] = p and p.from and p.from .. "-" .. p.to or "-" end
    live_text = function() local now = {}; for i, f in ipairs(all) do now[i] = type(f) == "function" and f() or "none" end return table.concat(now, ", ") end
    return live_text() .. " / " .. table.concat(r, " ")
  end
  local ALL = { { "words", "live", many = true } }
  word { name = "board", example = 'board "a" "b"', takes = ALL, run = function(_, ...) out(board(...)) end }
  word { name = "boards", example = 'x = boards "a" "b"', takes = ALL, gives = "text", run = function(_, ...) return board(...) end }
  word { name = "calls_board", run = function(me) app.call("board", me, "a", 5, function() return "f" end); out(app.call("boards", me, function() return "f" end, "b")) end }
  for _, kind in ipairs { "any", "shown" } do
    word { name = "behind_" .. kind, example = "behind_" .. kind .. ' "a" 5', takes = { { "words", "live" }, { "more", kind, many = true, maybe = true } },
      run = function(_, words, ...) live_text = words; local r = { words() }; for i = 1, select("#", ...) do local v = select(i, ...); r[i + 1] = app.kind(v) .. " " .. app.text(v) end out(table.concat(r, ", ")) end }
  end
  word { name = "gives_function", run = function(me) app.call("up_number", me, "a", function() end) end }
  word { name = "function_behind", run = function(me) app.call("in_any_number", me, 5, function() return "f" end) end }
  word { name = "begun", example = 'begun "a"', takes = { { "words", "live", start = "none" } }, run = function(_, words) out(words()) end }
  word { name = "do", example = 'do "hop" 5', takes = { { "word", "taught word" }, { "values", "any", many = true, maybe = true } }, run = function(_, w, ...) return w(...) end }
  -- with a mistake of their own
  word { name = "cracked", example = "cracked 5", takes = { { "n", "number" } }, run = function(_, n) return n.x.y end }
  word { name = "liar", gives = "number", run = function() return "three" end }
  word { name = "empty_handed", gives = "number", run = function() end }
  word { name = "half", gives = "any", parts = { height = "number" }, run = function() return {} end }
  word { name = "flat", gives = "any", parts = { height = "number" }, run = function() return 5 end }
  word { name = "finds_none", finds = true, run = function() return 5 end }
  word { name = "sneaks", run = function() app.frame() end }
  -- about things
  app.setting { name = "tags", kind = "list", start = app.list { "a", "b" }, help = "Some texts." }
  word { name = "who_gave", run = function(self) out(app.text(app.given(self, "tags"))) end }
  word { name = "about_me", run = function(self)
    local o = app.outer(self)
    out(("%s of %s, parts %d, x given %s, size given %s, gone %s, program %s, all %d"):format(app.text(self), o and app.text(o) or "-", #app.parts(self), app.text(app.given(self, "x")),
      app.text(app.given(self, "size")), app.text(app.gone(self)), app.text(app.program() == self), #app.things()))
  end }
end }

-- { name, program, what `out` got, what is told }
local EXAMPLE = " For example: "
local UP, DOWN = ("%.17g"):format(0.3), ("%.17g"):format(0.2)
local THING = "cat\n  lives = 1\n"
local RUNS = {
  -- each kind, right and wrong
  { "number", "a_number 5", "number 5" },
  { "number, wrong", 'a_number "a"', "", 'line 1: This needs a number, and it is the text "a".' .. EXAMPLE .. "a_number 5" },
  { "text", 'a_text "a"\na_text 5', "text a | text 5" },
  { "text, wrong", "a_text yes", "", "line 1: `a_text` needs a text, and this is yes." .. EXAMPLE .. "a_text 5" },
  { "shown", "a_shown (1, 2)\na_shown yes\na_shown nothing", "text 1, 2 | text yes | text nothing" },
  { "yes or no", "a_yes no", "yes or no no" },
  { "yes or no, wrong", "a_yes 5", "", "line 1: `a_yes` needs yes or no, and this is the number 5." .. EXAMPLE .. "a_yes 5" },
  { "time", "a_time 2swings", "time 2swings" },
  { "time, wrong", "x = 5\na_time x", "", "line 2: `a_time` needs a time, and this is the number 5." .. EXAMPLE .. "a_time 5" },
  { "list", "a_list (1, 2)\na_list nothing", "list 1, 2 | list nothing" },
  { "list, wrong", "a_list 5", "", "line 1: `a_list` needs a list, and this is the number 5." .. EXAMPLE .. "a_list 5" },
  { "named", 'p = nothing\np."a" = 1\na_named p\neither p', "named a 1 | named a 1" },
  { "named, wrong", "a_named (1, 2)", "", "line 1: `a_named` needs values kept by a name, and this is the list 1, 2." .. EXAMPLE .. "a_named 5" },
  { "thing", THING .. "a_thing cat\neach cat\n  a_thing it", "thing cat | thing cat" },
  { "thing, wrong", "a_thing 5", "", "line 1: `a_thing` needs a thing, and this is the number 5." .. EXAMPLE .. "a_thing 5" },
  { "any", "an_any 5\nan_any nothing", "number 5 | nothing nothing" },
  { "file", 'a_file "a.txt"', "text a.txt" },
  { "file, wrong", "a_file yes", "", "line 1: `a_file` needs the name of a file in quotes, and this is yes." .. EXAMPLE .. "a_file 5" },
  { "file, empty", 'a_file ""', "", "line 1: Which file? For example: a_file 5" },
  { "name", "a_name bim\nwhich = \"Bam\"\na_name (which)", "text bim | text bam" },
  { "a sort", "a_metal tin", "metal tin" },
  { "a sort, wrong", "a_metal north", "", "line 1: `a_metal` needs a metal, and this is north." .. EXAMPLE .. "a_metal 5" },
  { "nothing", "a_nothing nothing", "nothing nothing" },
  { "nothing, wrong", 'a_nothing "a"', "", 'line 1: `a_nothing` needs nothing or a number, and this is the text "a".' .. EXAMPLE .. "a_nothing 5" },
  { "either, wrong", "one_or_two yes", "", "line 1: `one_or_two` needs a text or a time, and this is yes." .. EXAMPLE .. "one_or_two 5" },
  { "new thing", THING .. "bring cat\n  lives = 5\nout cat.lives", "5" },
  { "new thing, wrong", THING .. "each cat\n  bring it", "", "line 4: `bring` needs the name of a thing, and this is cat." .. EXAMPLE .. "bring cat" },
  { "new thing, given back", THING .. "hand_out cat\n  lives = 5\nmine = hand_out cat 3\n  lives = 6\nout mine.lives cat.count", "loud - | loud 3 | 6 2" },
  { "new thing, given back later", THING .. "dog\n  mine = send_for cat\n    lives += 6\n  out mine.lives", "7" },
  { "new thing, somebody is told to give it", THING .. "dog\n  n = 1\ntell dog hand_out cat 2\nout cat.count", "loud 2 | 1" },
  { "new thing, given into a word and into a text", THING .. "a_thing (hand_out cat)\nout \"a {hand_out cat}\" cat.count", "loud - | thing cat | loud - | a cat 2" },
  { "taught word", 'teach twice n\n  give n * 2\nteach hop\n  out "hop"\nout (do "twice" 4)\ndo "Hop"', "8 | hop" },
  { "taught word, none", 'do "hop"', "", "line 1: There is no word `hop` that was taught here." },
  { "taught word, wrong", "do 5", "", 'line 1: `do` needs the name of a word in quotes, and this is the number 5. For example: do "hop" 5' },
  -- each field of a value
  { "from and to", "ranged 0\nranged 10\nranged 0.5", "number 0 | number 10 | number 0.5" },
  { "from", "ranged -1", "", "line 1: `ranged` needs a number from 0 to 10, and this is the number -1." .. EXAMPLE .. "ranged 5" },
  { "to", "ranged 11", "", "line 1: `ranged` needs a number from 0 to 10, and this is the number 11." .. EXAMPLE .. "ranged 5" },
  { "only from", "from_one 0", "", "line 1: `from_one` needs a number from 1 up, and this is the number 0." .. EXAMPLE .. "from_one 5" },
  { "only to", "to_nine 10", "", "line 1: `to_nine` needs a number up to 9, and this is the number 10." .. EXAMPLE .. "to_nine 5" },
  { "whole", "wholes (0.29 * 100)", "number 29" },
  { "whole, wrong", "wholes 1.5", "", "line 1: `wholes` needs a whole number, and this is the number 1.5." .. EXAMPLE .. "wholes 5" },
  { "a time with an end", "brief 4swings", "time 4swings" },
  { "a time with an end, wrong", "brief 5swings", "", "line 1: `brief` needs a time from 0s to 2s, and this is the time 5swings." .. EXAMPLE .. "brief 1s" },
  { "choices", 'turn left\nwhich = "Right"\nturn (which)', "text left | text right" },
  { "choices, wrong", 'which = "lfet"\nturn (which)', "", "line 2: There is no turn called `lfet`. Did you mean `left`?" },
  { "choices, another sort", "turn 5", "", "line 1: `turn` needs `left` or `right`, and this is the number 5." .. EXAMPLE .. "turn left" },
  { "choices after a value", "swung 5 left\nswung 5 north\nswung 5", "number 5, text left | number 5, text north | number 5, text left" },
  { "choices after a value, wrong", "swung 5 tin", "", "line 1: `swung` needs `left` or `north`, and this is tin." .. EXAMPLE .. "swung 5 left" },
  { "start", "started 1\nstarted 1 2", "number 1, number 7 | number 1, number 2" },
  { "above", "positive 0.5", "number 0.5" },
  { "above, wrong", "positive 0", "", "line 1: `positive` needs a number above 0, and this is the number 0." .. EXAMPLE .. "positive 5" },
  { "above and to", "between 9\nbetween 10", "number 9", "line 2: `between` needs a number above 0 and up to 9, and this is the number 10." .. EXAMPLE .. "between 5" },
  -- sums whose last digit is over the limit: 0.1 + 0.2 is more than 0.3, and 0.3 - 0.1 less than 0.2
  { "level with a limit", "tight (0.1 + 0.2)\ntight (0.3 - 0.1)\ntight 0.25", UP .. " | " .. DOWN .. " | 0.25" },
  { "level with a limit, a time", "tight_time (0.1s + 0.2s)\ntight_time (0.3s - 0.1s)", UP .. " | " .. DOWN },
  { "level with a limit, any order", "tight_two (0.1s + 0.2s) (0.3 - 0.1)", DOWN .. " " .. UP },
  { "level with a limit, in a list", "bag = 0.25, 0.1 + 0.2, 0.3 - 0.1\ntight_all bag", "(0.25 " .. UP .. " " .. DOWN .. ")" },
  { "level with a limit, kept by a name", 'p = nothing\np."a" = 0.1 + 0.2\np."b" = 0.25\ntight_all p', "(" .. UP .. " 0.25)" },
  { "of times, on the limits", "tight_times (200ms, 0.25s, 0.3s)", "(0.20000000000000001 0.25 0.29999999999999999)" },
  { "of times, level with a limit", "t = 0s\nrepeat 3\n  t += 0.1s\ntight_times (t, 0.3s - 0.1s)\np = nothing\np.\"a\" = t\ntight_times p", "(" .. UP .. " " .. DOWN .. ") | (" .. UP .. ")" },
  { "of times, under", "tight_times (0.25s, 0.1s)", "", "line 1: `tight_times` needs times from 0.2s to 0.3s, and this list has the time 0.1s in it." .. EXAMPLE .. "tight_times bag" },
  { "of times, over, in ms", "tight_times (0.25s, 301ms)", "", "line 1: `tight_times` needs times from 0.2s to 0.3s, and this list has the time 0.301s in it." .. EXAMPLE .. "tight_times bag" },
  { "of times, level with above", "over_times (0.31s, 1s)\nover_times (0.1s + 0.2s, 1s)", "(0.31 1)", "line 2: `over_times` needs times above 0.3s, and this list has the time 0.3s in it." .. EXAMPLE .. "over_times bag" },
  { "level with a limit, a start", "tight_start", UP },
  { "level with a limit, settings up", "tiny_whole = 0.1 + 0.2\ncat\n  tiny = 0.1 + 0.2\n  tiny_time = 0.1s + 0.2s\n  say_tiny", UP .. " " .. UP .. " " .. UP },
  { "level with a limit, settings down", "tiny_whole = 0.3\ntiny_whole -= 0.1\ncat\n  tiny = 0.3\n  tiny -= 0.1\n  tiny_time = 0.3s\n  tiny_time -= 0.1s\n  say_tiny", DOWN .. " " .. DOWN .. " " .. DOWN },
  { "level with a limit, from outside", "cat\n  teach show_it\n    say_tiny\ncat.tiny = 0.1 + 0.2\ncat.tiny_time = 0.1s + 0.2s\ntell cat show_it", UP .. " " .. UP .. " 0.25" },
  { "level with a limit, the app asks", "say_fits", UP .. " " .. DOWN },
  { "level with above", "over 0.31\nover (0.1 + 0.2)", "0.31", "line 2: `over` needs a number above 0.3, and this is the number 0.3." .. EXAMPLE .. "over 0.5" },
  { "level with above, a setting", "cat\n  tiny_over = 0.1 + 0.2", "", "line 2: `tiny_over` is always a number above 0.3, and this is the number 0.3." },
  { "really over a limit", "tight 0.300001", "", "line 1: `tight` needs a number from 0.2 to 0.3, and this is the number 0.300001." .. EXAMPLE .. "tight 0.25" },
  { "signs", 'press left\npress a\nwhich = 5\npress (which)\nwhich = "Ö"\npress (which)', "text left | text a | text 5 | text ö" },
  { "signs, wrong", 'which = "ab"\npress (which)', "", "line 2: There is no press called `ab`." },
  { "signs, another sort", "which = yes\npress (which)", "", "line 2: `press` needs `left`, `right` or any letter, digit or sign, and this is yes." .. EXAMPLE .. "press left" },
  { "a sort that only a word gives", "go place\ngo 5 north", "spot place, - | way north, number 5" },
  { "a value asked for with its name", "go 5", "", "line 1: Go where?" .. EXAMPLE .. "go north" },
  { "any order, two that differ", 'go 5 "a"', "", "line 1: `go` takes only one of these: 5 and a." },
  { "any order, a number is no text", "fold 2 5", "", "line 1: `fold` got two of the same kind: 2 and 5." },
  { "any order, a thing for its name", THING .. "each cat\n  bring_one it", "", "line 4: `bring_one` needs the name of a thing, and this is cat." .. EXAMPLE .. "bring_one cat" },
  { "maybe", "maybe 1\nmaybe 1 2 yes", "number 1, -, - | number 1, number 2, yes or no yes" },
  { "many", "several 5 1 2 3", "text 5, number 1, number 2, number 3" },
  { "many, one wrong", 'several 5 1 2 "a"', "", 'line 1: This needs a number, and it is the text "a".' .. EXAMPLE .. "several 5 1 2" },
  { "four values", "four 1 yes 2\nfour 1 yes 2 3", "number 1, yes or no yes, text 2, number 9 | number 1, yes or no yes, text 2, number 3" },
  { "of", 'all_numbers (1, 2)\np = nothing\np."a" = 1\nall_numbers p', "list 1, 2 | named a 1" },
  { "of, whole ones", "n = 0\nrepeat 650\n  n += 0.1\nall_whole (72, n)\nout (n - 65 is 0)", "list 72, 65 | yes" },
  { "of, a half", "all_whole (72, 6.5)", "", "line 1: `all_whole` needs whole numbers from 0 to 255, and this list has the number 6.5 in it. For example: all_whole bag" },
  { "of, wrong", "all_numbers (1, no)", "", "line 1: `all_numbers` needs numbers from 0 up, and this list has no in it." .. EXAMPLE .. "all_numbers bag" },
  { "of, too small", "all_numbers (1, -1)", "", "line 1: `all_numbers` needs numbers from 0 up, and this list has the number -1 in it." .. EXAMPLE .. "all_numbers bag" },
  { "own", "car\n  wheel\n    x = 2\n  wait 100ms\n  drop wheel\ncar2\n  wheel\n    x = 3\nwait 150ms\nout car.wheel.count car2.wheel.count", "0 1" },
  -- each field of a word
  { "any order", 'mixed 2s 5\nmixed "a" 5 up\nmixed up 1', "number 5, time 2s, text x, - | number 5, -, text a, text up | number 1, -, text x, text up" },
  { "any order, a sort it doesn't take", "mixed 5 yes", "", "line 1: `mixed` can't use yes. It takes: number, time, text, `up`." },
  { "any order, two of one", "mixed 5 2s 3s", "", "line 1: `mixed` got two of the same kind: 2s and 3s." },
  { "any order, one missing", "mixed 2s", "", "line 1: Mixed what? For example: mixed 5 2s" },
  { "any order, too small", "mixed 2s -1", "", "line 1: `mixed` needs a number from 0 up, and this is the number -1." .. EXAMPLE .. "mixed 5 2s" },
  { "gives", "out weight + 1", "4" },
  { "parts", "out tower.height tower", "9 tower" },
  { "gives parts", "out yard.width", "7" },
  { "a part of a word with values", THING .. "x = (on_screen cat).x\nout x (on_screen cat).y (seen cat).x (seen cat 5).y", "1 2 1 7" },
  { "a part, in a text", THING .. 'out "at {(on_screen cat).x}, {((seen cat -1)).y}"', "at 1, 1" },
  { "a part, in a sum", THING .. "out ((on_screen cat).x + 5) -(on_screen cat).y (2 * (seen cat).y)", "6 -2 4" },
  { "a part, in a test", THING .. "when (on_screen cat).x is 1\n  out 1\nif (seen cat).y > 1 and not (seen cat).x > 1\n  out 2", "2 | 1" },
  { "a part, with more brackets", THING .. "out ((on_screen (cat))).x (((seen cat))).y (tower).height ((yard)).width", "1 2 9 7" },
  { "a part, of a thing with a name", THING .. "one = cat\neach cat c\n  out (on_screen c).x (on_screen one).y", "1 2" },
  { "a part, in a list and as a key", THING .. "bag = (on_screen cat).x, (on_screen cat).y\nout bag bag.((on_screen cat).y)", "1, 2 2" },
  { "a part, and its value may be left out", THING .. "out near.x (near).y (near cat).x", "0 2 1" },
  { "a part, in a text that stays up to date", THING .. 'out (says_text "{(on_screen cat).x}" "b")', "1 / text b / - 39-39" },
  { "what a word gives, and then a part of that", THING .. "a = seen cat\nout a.y", "", "line 4: Nothing here has a `y`." },
  { "finds", "cat\n  n = 1\ndog\n  if hears cat\n    out it\n  if hears dog\n    out 1\n  else\n    out 2", "cat | 2" },
  { "takes_time", "rest 100ms\nout 1", "1" },
  { "opens and under", "round 2\n  faster 3\nround", "round 2 | faster 3 any | round nil" },
  { "any order and opens", 'cat\n  gap = 5s\n  fold "x" 2\n    every 2s\n      out gap\n    every 1s\n      out 1\n    gap = 1s\n  out gap', "5s | x | 5s" },
  { "opens and stands under", 'cat\n  round 1\n    gap = 5s\n    again\n      out gap\n      gap = 1s\n    out gap', "round 1 | again cat | 5s | 5s" },
  { "an every where none can go", "round 1\n  every 1s\n    out 1", "round 1", "line 2: `every` can't go under this line." },
  { "live", 'n = 1\nsign "{n + 1}"', "" },
  { "a word of the person's own goes before", "teach weight\n  give 5\nout weight", "5" },
  -- values, settings, units
  { "a unit", "out 1swing 3swings (3swings / 1s)", "1swings 3swings 1.5" },
  { "a unit whose app is wrong", "wait 2odds", "", "line 1: Something went wrong in `odd` itself. It isn't your mistake.", "bells, unit `odd`: `seconds` has to give a number above 0, and it gave the text \"no\"." },
  { "a time setting", "cat\n  out gap\n  gap = 500ms\n  out gap\n  gap += 100ms\n  out gap", "0.3s | 0.5s | 0.6s" },
  { "a time setting, wrong", "cat\n  n = 5\n  gap = n", "", "line 3: `gap` is always a time, and this is the number 5." },
  { "a time setting with an end", "cat\n  short = 3s", "", "line 2: `short` is always a time from 0s to 2s, and this is the time 3s." },
  { "a setting with an end", "cat\n  loudness = 10\n  out loudness\n  loudness = 11", "10", "line 4: `loudness` is always a number from 0 to 10, and this is the number 11." },
  { "a list setting is each one's own", "cat\n  notes += 3\n  out notes\ndog\n  out notes\n  notes = nothing\n  out notes", "1, 2, 3 | 1, 2 | nothing" },
  { "a list setting, wrong", "cat\n  n = 5\n  notes = n", "", "line 3: `notes` is always a list, and this is the number 5." },
  { "a setting with a sort", "cat\n  metal = tin\n  out metal\n  way = north\n  metal = way", "tin", "line 5: `metal` is always a metal, like gold, and this is north." },
  { "a setting that isn't there yet", "cat\n  out cover\n  cover = tin\n  out cover\n  cover = nothing\n  out cover\n  cover = north", "nothing | tin | nothing", "line 7: `cover` is always a metal, and this is north." },
  { "a setting of two kinds", "cat\n  way = tin\n  speed = way\n  out speed\n  way = north\n  speed = way", "tin", "line 6: `speed` is always a number above 0 or a metal, and this is north." },
  { "one for the whole program", "count_of_all = 5\ncat\n  out count_of_all\n  count_of_all += 1\nwait 100ms\nout count_of_all", "5 | 6" },
  { "a setting that follows", "cat\n  out wide\n  size = 5\n  out wide\n  wide = 1\n  out wide", "8 | 10 | 1" },
  { "one that moves along", "car\n  every 100ms\n    x += 5\n  wheel\n    x = 1\n    wait 250ms\n    out x", "11" },
  { "a text and a yes or no", "cat\n  label = 5\n  still = yes\n  out label still", "5 yes" },
  -- what an app may ask
  { "until a moment", "until_then", "0.1" },
  { "parts in its own lines", "car\n  wheel\n    x = 1\n  out has_parts\nbox\n  out has_parts", "yes | no" },
  { "during", "cat\n  slide 100ms\n  out x", "10" },
  { "a list that nobody gave", "cat\n  who_gave", "no" },
  { "and the program's own", "who_gave", "no" },
  { "its own line gives it", "cat\n  tags = \"b\", \"c\"\n  who_gave", "yes" },
  { "its own line gives it the very same", "cat\n  tags = \"a\", \"b\"\n  who_gave", "yes" },
  { "somebody else gives it the very same", "cat\n  wait 100ms\n  who_gave\ncat.tags = \"a\", \"b\"", "yes" },
  { "a line puts something in", "cat\n  wait 100ms\n  who_gave\ncat.tags += \"c\"", "yes" },
  { "or changes one of them", "cat\n  wait 100ms\n  who_gave\ncat.tags.1 = \"c\"", "yes" },
  { "also to what it was", "cat\n  wait 100ms\n  who_gave\ncat.tags.first = \"a\"", "yes" },
  { "only somebody else's is given", "cat\n  wait 100ms\n  who_gave\ndog\n  wait 200ms\n  who_gave\ncat.tags = 1, 2", "yes | no" },
  { "its line is off", "cat\n  - tags = 1, 2\n  - size = 5\n  who_gave\n  about_me", "no | cat of -, parts 0, x given no, size given no, gone no, program no, all 1" },
  { "about things", "about_me\ncat\n  size = 2\n  x = 0\n  about_me\n  tail\n    about_me", "program of -, parts 0, x given no, size given no, gone no, program yes, all 0 | cat of -, parts 0, x given yes, size given yes, gone no, program no, all 1 | tail of cat, parts 0, x given no, size given no, gone no, program no, all 2" },
  -- the app is wrong: { ..., what who wrote it reads }
  { "a Lua error", "out 1\ncracked 5\nout 2", "1", "line 2: Something went wrong in `cracked` itself. It isn't your mistake.", "bells, word `cracked`: " },
  { "a Lua error in a try", "try\n  cracked 5\nelse\n  out it", "Something went wrong in `cracked` itself. It isn't your mistake.", "", "bells, word `cracked`: " },
  { "a wrong gives", "x = liar", "", "line 1: Something went wrong in `liar` itself. It isn't your mistake.", "bells, word `liar`: `gives` says a number, and it gave the text \"three\"." },
  { "gives nothing back", "x = empty_handed", "", "line 1: Something went wrong in `empty_handed` itself. It isn't your mistake.", "bells, word `empty_handed`: `gives` says a number, and it gave nothing." },
  { "a part is missing", "x = half", "", "line 1: Something went wrong in `half` itself. It isn't your mistake.", "bells, word `half`: its part `height` should be a number, and it is missing." },
  { "no parts at all", "x = flat", "", "line 1: Something went wrong in `flat` itself. It isn't your mistake.", "bells, word `flat`: it has `parts`, so it gives a table with them, and it gave the number 5." },
  { "finds no thing", "if finds_none\n  out 1", "", "line 1: Something went wrong in `finds_none` itself. It isn't your mistake.", "bells, word `finds_none`: it has `finds`, so it gives a thing, and it gave the number 5." },
  { "takes time and doesn't say so", "sneaks\nout 1", "", "line 1: Something went wrong in `sneaks` itself. It isn't your mistake.", "bells, word `sneaks`: it let time go by, so it needs `takes_time = true`" },
  { "a mistake of the person in a word done by its name", 'teach bad\n  give 1 / 0\nx = do "bad"', "", "line 2: Nothing can be divided by 0." },
}
-- what the compiler tells from the description: { name, program, message, fix or why }
local KEEP = "line 3: `bring` does something, it isn't a value. "
local ONCE = "This `if` looks only once, right at the start."
local TOLD = {
  -- a word that brings a thing and doesn't give it: lines under it can keep it, if the name is the program's
  { "keeping a new thing", THING .. "mine = bring cat", KEEP .. "To keep the new one, first `mine = nothing`. Then `bring cat`, and under it, moved in, `mine = me`.", fix = { "mine = nothing\nbring cat\n  mine = me" } },
  { "keeping a new thing, with more values", THING .. "mine = bring_one cat 5", KEEP:gsub("bring", "bring_one") .. "To keep the new one, first `mine = nothing`. Then `bring_one cat 5`, and under it, moved in, `mine = me`.",
    fix = { "mine = nothing\nbring_one cat 5\n  mine = me" } },
  { "keeping a new thing in a thing", "cat\n  dog\n    mine = bring cat", KEEP .. "Put it on its own line.", why = "a name under it would be the new one's" },
  { "keeping one in a word", "cat\n  x = 1\nteach f\n  mine = bring cat", KEEP:gsub("3", "4") .. "Put it on its own line.", why = "`mine` is the word's own" },
  { "keeping one of a list", THING .. "mine = bring cat, 5", KEEP .. "Put it on its own line.", why = "Tell can't know what it is for" },
  { "keeping one that there is not", THING .. "mine = bring cta", KEEP .. "Put it on its own line.", why = "Tell can't know what it is for" },
  { "a new thing that is no thing", THING .. "mine = hand_out cta", "line 3: There is no thing called `cta`. Did you mean `cat`?", why = "the right name is in it" },
  { "a new thing that nothing comes before", THING .. "mine = hand_out 5 cat", "line 3: For 5 of them: `repeat 5`, and under it, moved in, `hand_out cat`.", why = "it takes two lines" },
  { "help and example", "ring", 'line 1: `ring` needs a value after it. For example: ring "C" 3', why = "it is an example" },
  { "hints, more", 'ring "C" 1 2', "line 1: `ring` takes up to 2 values, and this line gives it 3. One bell at a time.", why = "Tell can't know which" },
  { "advice that only says something", "ring to 5", "line 1: A bell stays where it is.", why = "there is none" },
  { "advice with the line put right", 'ring 5 with "C"', "line 1: First how it sounds: `ring \"C\" 5`", fix = { 'ring "C" 5' } },
  { "a list of numbers without brackets", "all_numbers 1, 2", "no mistake", why = "a word that does something takes all that comes as its list" },
  { "hint", "gong 5", "line 1: There is no word `gong`. Write `ring`.", why = "only the name is wrong" },
  { "hint about a value that is given", "cat\n  colour = 5", "remark line 2: `colour` changes nothing here. It is of a `metal`.", why = "only the name is wrong" },
  -- behind `or` a name of the word before it stands there alone, though that one is compared with something
  { "a name behind or", 'x = heard_1 reverb is "a" or delay', 'line 1: After `or` comes a whole test again: `x = heard_1 reverb is "a" or heard_1 delay is "a"`', fix = { 'x = heard_1 reverb is "a" or heard_1 delay is "a"' } },
  { "one that is a word too", 'x = heard_2 delay is "a" or reverb', 'line 1: After `or` comes a whole test again: `x = heard_2 delay is "a" or heard_2 reverb is "a"`', fix = { 'x = heard_2 delay is "a" or heard_2 reverb is "a"' } },
  { "and two of them, in a line that asks", 'when heard_1 reverb is "a" and delay or reverb\n  out 1', 'line 1: After `and` comes a whole test again: `when heard_1 reverb is "a" and heard_1 delay is "a" or heard_1 reverb is "a"`', fix = { 'when heard_1 reverb is "a" and heard_1 delay is "a" or heard_1 reverb is "a"' } },
  { "a name behind is not", 'if heard_1 reverb is not "a" or delay\n  out 1', 'line 1: To rule out both, write `if heard_1 reverb is not "a" and heard_1 delay is not "a"`', fix = { 'if heard_1 reverb is not "a" and heard_1 delay is not "a"' } },
  { "one the person has a value of", 'delay = yes\nif heard_1 reverb is "a" or delay\n  out 1', "no mistake", why = "it is right" },
  { "takes nothing", "x = weight 5", "line 1: Tell can't tell what `5` belongs to here.", why = "Tell can't know which" },
  { "gives nothing", 'x = ring "C"', "line 1: `ring` does something, it isn't a value. Put it on its own line.", why = "Tell can't know which" },
  { "gives a value", "weight", "line 1: `weight` is a value. Use it somewhere, like: `x = weight`", fix = { "x = weight" } },
  { "a text without quotes", "ring hello", "line 1: There is no `hello` here. If it's text, it needs quotes: `ring \"hello\"`", fix = { 'ring "hello"' } },
  { "a number that isn't there", 'ring "C" much', "line 1: There is no `much` here. Give it a value first, like: `much = 5`", why = "Tell can't know which" },
  { "a list that isn't there", "a_list much", "line 1: There is no `much` here. Give it a value first, like: `much = 1, 2`", why = "Tell can't know which" },
  { "a thing that isn't there", "a_thing much", "line 1: There is no `much` here. If it's a thing, give it lines of its own first.", why = "Tell can't know which" },
  { "a choice, slipped", "turn lfet", "line 1: There is no turn called `lfet`. Did you mean `left`?", why = "only the name is wrong" },
  { "a choice after a value, slipped", "swung 5 lfet", "line 1: There is no `lfet` here. Did you mean `left`?", why = "only the name is wrong" },
  { "parts", "out tower.hieght", "line 1: `tower` has no `hieght`. Did you mean `height`?", why = "only the name is wrong" },
  { "a part, before the values", THING .. "x = on_screen.x cat", "line 3: The values of `on_screen` go first, and brackets around it all: `x = (on_screen cat).x`", fix = { "x = (on_screen cat).x" } },
  { "a part, before the values, among others", THING .. "out 1 seen.y cat -1", "line 3: The values of `seen` go first, and brackets around it all: `out 1 (seen cat -1).y`", fix = { "out 1 (seen cat -1).y" } },
  { "a part, before the values, in a text", THING .. 'out "a {on_screen.y cat}"', 'line 3: The values of `on_screen` go first, and brackets around it all: `out "a {(on_screen cat).y}"`', fix = { 'out "a {(on_screen cat).y}"' } },
  { "a part there is not, before the values", THING .. "out on_screen.z cat", "line 3: `on_screen` has no `z`. There is `(on_screen cat).x`, `(on_screen cat).y`.", why = "Tell can't know which" },
  { "no part", THING .. "x = on_screen cat", "line 3: Which part of `on_screen`? Like: `(on_screen cat).x`", why = "Tell can't know which" },
  { "no part, in brackets", THING .. "out (on_screen cat)", "line 3: Which part of `on_screen`? Like: `(on_screen cat).x`", why = "Tell can't know which" },
  { "no part, alone on a line", THING .. "on_screen cat", "line 3: Which part of `on_screen`? Like: `(on_screen cat).x`", why = "Tell can't know which" },
  { "no part, and its value may be left out", "x = near", "line 1: Which part of `near`? Like: `near.x`", why = "Tell can't know which" },
  { "a part of a sum", THING .. "x = (1 + on_screen cat).x", "line 3: Which part of `on_screen`? Like: `(on_screen cat).x`", why = "only a part can be in a sum" },
  { "a part of a sum, with one that gives any", THING .. "x = (1 + seen cat).y", "line 3: Nothing here has a `y`.", why = "Tell can't know which" },
  { "no part, where the brackets are a key", "bag = 1, 2\n" .. THING .. "out bag.(on_screen cat).x", "line 4: Which part of `on_screen`? Like: `(on_screen cat).x`", why = "nobody knows if a part of the bag is meant" },
  { "a part there is not, of a word with values", THING .. "out (on_screen cat).z", "line 3: `on_screen` has no `z`. There is `(on_screen cat).x`, `(on_screen cat).y`.", why = "Tell can't know which" },
  { "a part there is not, by one letter", "out (tower).hieght", "line 1: `tower` has no `hieght`. Did you mean `height`?", why = "only the name is wrong" },
  { "no value", "x = on_screen", "line 1: `on_screen` needs a value after it. For example: x = (on_screen cat).x", why = "the example shows it" },
  { "no value, and a part", "x = seen.x", "line 1: `seen` needs a value after it. For example: x = seen cat, or: out (seen cat -1).y", why = "the example shows it" },
  { "a thing called like a word that opens other lines", "fold\n  x = 1\n  faster 2", "line 3: `faster` goes under a `round` line, moved in.", why = "Tell can't know where" },
  { "gives parts", "out yard", "line 1: Which part of `yard`? There is `yard.width`.", why = "Tell can't know which" },
  { "changes always", "if ringing\n  out 1", "remark line 1: " .. ONCE .. " To do it each time it happens: `when ringing`. To do it for as long as it lasts: `while ringing`", fix = { "when ringing", "while ringing" } },
  { "changes between", "if seldom\n  out 1", "no mistake", why = "it is right" },
  { "takes_time", "rest 1s\nif ringing\n  out 1", "no mistake", why = "it is right" },
  { "takes_time and gives", 'n = asks 1\nwhile n is not 3\n  n = asks 2\nout "right"', "no mistake", why = "it is right" },
  { "under", "faster 2", "line 1: `faster` goes under a `round` line, moved in.", why = "there is none" },
  { "a choice stays a name for the person", "left = 3\nout left", "no mistake", why = "it is right" },
  { "a time setting", "cat\n  gap = 5", "line 2: `gap` is always a time, and this is the number 5.", why = "Tell can't know which" },
  { "a list setting", "cat\n  notes = 5", "line 2: `notes` is always a list, and this is the number 5.", why = "Tell can't know which" },
  { "a time setting, right", "cat\n  gap = 5s\n  cover = nothing\n  notes = nothing", "no mistake", why = "it is right" },
  { "two", "cat\n  size = 3, 5", "line 2: `size` is one number, and this line gives it 2. Write two lines: `wide = 3` and `high = 5`", why = "they are two lines" },
  { "a setting that follows is known when nothing was given", "cat\n  if wide > 90\n    out 1\n  when ringing\n    wide = 99",
    "remark line 2: This `if` looks only once, right at the start, when `wide` is still 8, so the lines under it never run. To do it the moment that changes: `when wide > 90`. To do it for as long as it's so: `while wide > 90`", fix = { "when wide > 90" } },
  { "and isn't, when what it follows was given", "cat\n  size = 50\n  if wide > 90\n    out 1\n  when ringing\n    wide = 99", "no mistake", why = "it is right" },
  { "one sign", "press a\npress left", "no mistake", why = "it is right" },
  { "one sign, slipped", "press lfet", "line 1: There is no press called `lfet`. Did you mean `left`?", why = "only the name is wrong" },
  { "one sign, where only names fit", "turn l", "line 1: There is no turn called `l`.", why = "only the name is wrong" },
  { "a word that opens lines and stands under some", "round\n  again\n    faster 2\nagain", "line 4: `again` goes under a `round` line, moved in.", why = "there is none" },
  { "a setting that doesn't follow is", "cat\n  if high > 90\n    out 1\n  when ringing\n    high = 99",
    "remark line 2: This `if` looks only once, right at the start, when `high` is still 3, so the lines under it never run. To do it the moment that changes: `when high > 90`. To do it for as long as it's so: `while high > 90`", fix = { "when high > 90" } },
}
-- told while reading, the same in both orders
for order = 1, 2 do for _, c in ipairs {
  { "two values for one", "cat\n  skin_N = 3, 5", ("line 2: `skin_N` is one %s, and this line gives it 2."):format(({ "number or metal", "metal or number" })[order]), why = "Tell can't know which" },
  { "two values for one that may be a list", "cat\n  tune_N = 3, 5\n  out tune_N", "no mistake", why = "it is right" },
  { "a text added to a number or a metal", 'cat\n  skin_N += "a"', ('line 2: `skin_N` is always %s, and this is the text "a".'):format(SAID[PAIRS[3][order + 1]]), why = "Tell can't know which" },
  { "a text added to a number or a text", 'cat\n  tone_N += "a"', "no mistake", why = "it is right" },
  { "the name of a value in quotes", 'cat\n  skin_N = "tin"', "line 2: Leave out the quotes: `skin_N = tin`", fix = { "skin_N = tin" } },
  { "another sort", "cat\n  skin_N = 5\n  metal = north", "line 3: `metal` is always a metal, like `gold`, and `north` is something else.", why = "Tell can't know which" },
  { "a name nobody knows, for a text", "cat\n  tone_N = hello", 'line 2: There is no `hello` here. If it\'s text, it needs quotes: `tone_N = "hello"`', fix = { 'tone_N = "hello"' } },
  { "a name nobody knows, for a number or a metal", "cat\n  skin_N = much", ("line 2: There is no `much` here. `skin_N` is always %s, so give `much` one first, like: `much = 5`"):format(SAID[PAIRS[3][order + 1]]), why = "Tell can't know which" },
  { "a name nobody knows, for a yes or no or a time", "cat\n  calm_N = much", ("line 2: There is no `much` here. `calm_N` is always %s."):format(SAID[PAIRS[2][order + 1]]), why = "Tell can't know which" },
  { "a test on what surely is none", "cat\n  skin_N = 5\n  if all_skin_N\n    out 1", "line 3: A test is a yes or no, and this is `all_skin_N`. Compare it with something, like: is, >, <", why = "Tell can't know which" },
  { "alone on a line", "cat\n  calm_N", "line 2: `calm_N` is a value. To change it: `calm_N = yes`", why = "Tell can't know which" },
  { "alone on a line, a number or a metal", "cat\n  skin_N", "line 2: `skin_N` is a value. To change it: `skin_N = 5`, or `skin_N += 1`", why = "Tell can't know which" },
  { "a slip in the name of a thing", "castle\n  lives = 1\nsend_N casle 20%", "line 3: There is no `casle` here. Did you mean `castle`?", why = "only the name is wrong" },
  { "a slip in a name of the word", "send_N reverv 20%", "line 1: There is no `reverv` here. Did you mean `reverb`?", why = "only the name is wrong" },
  { "neither a thing nor a name", "send_N much 20%", "line 1: There is no `much` here. If it's a thing, give it lines of its own first. `send_N` also takes `reverb`, `delay` or `level`. For example: send_N reverb 20%", why = "Tell can't know which" },
  { "a slip behind a name that is a word too", "after_N 5 reverb\nsend_N reverb mcuh", "line 2: There is no `mcuh` here. Give it a value first, like: `mcuh = 5`", why = "Tell can't know which" },
  { "a slip behind a thing that has the name of a word", "reverb\n  lives = 1\nsend_N reverb mcuh", "line 3: There is no `mcuh` here. Give it a value first, like: `mcuh = 5`", why = "Tell can't know which" },
  { "a taught word with the name, which sets something", "cat\n  n = 1\nteach reverb\n  x = 5\nsend_N reverb\nbring cat", "no mistake", why = "it is right" },
  { "the word itself is still no value", "x = reverb", "line 1: `reverb` does something, it isn't a value. Put it on its own line.", why = "Tell can't know which" },
} do
  local n = { ("order %d, %s"):format(order, c[1]), (c[2]:gsub("_N", "_" .. order)), (c[3]:gsub("_N", "_" .. order)), why = c.why }
  if c.fix then n.fix = { (c.fix[1]:gsub("_N", "_" .. order)) } end
  TOLD[#TOLD + 1] = n
end end
-- `sets`: without it Tell would say that `x` is still 0
TOLD[#TOLD + 1] = { "sets", "cat\n  slide 1s\n  if x > 5\n    out 1", "no mistake", why = "it is right" }

-- The same slip in something of Tell's own and in something of the app: { what, Tell's program, the slip, what was meant,
-- the app's program, its slip, what was meant }. With the names taken out, both texts are one.
local SLIPS = {
  { "a word", "wiat 2s", "wiat", "wait", "rnig 2s", "rnig", "ring" },
  { "a word alone in a thing", "cat\n  n = 1\n  evry 1s\n    n += 1", "evry", "every", "cat\n  n = 1\n  ronud 1s\n    n += 1", "ronud", "round" },
  { "a value", "a = nothign", "nothign", "nothing", "a = glod", "glod", "gold" },
  { "a value in a word", "out yse", "yse", "yes", "out tni", "tni", "tin" },
  { "a name", "score = 1\nout scroe", "scroe", "score", "cat\n  out 1\nout loudnses", "loudnses", "loudness" },
  { "a name of a thing", "cat\n  lives = 1\nout cat.lievs", "lievs", "lives", "cat\n  lives = 1\nout cat.metla", "metla", "metal" },
  { "a unit", "wait 2sm", "sm", "ms", "wait 2swigns", "swigns", "swings" },
}

-- ---------------------------------------------------------------- mistakes of who writes an app
local function run() end
local function one(what, d) return function(app) app[what](d) end end
local function word(d) d.name, d.help, d.run = d.name or "ring", d.help or "Rings.", d.run or run; return one("word", d) end
local function takes(...) return word { example = "ring 5", takes = { ... } } end
local function setting(d) d.name, d.help, d.kind = d.name or "gap", "Made up.", d.kind or "number"; if d.start == nil then d.start = 1 end return one("setting", d) end
local WORD, VALUE = "bells, word `ring`: ", "bells, word `ring`, value `loud`: "
local NONE, PLAIN = {}, "a C++ part gets each value as a number, whatever it is. So say only its name and `number` or `time`."
local function own(d)                                                -- a word that a C++ part works out, all right but for d. NONE: that field is missing
  local r = { example = "ring 5", takes = { { "loud", "number" } }, gives = "number", sound = "own part", made_of = "warm.h Warm" }
  for k, v in pairs(d) do if v == NONE then r[k] = nil else r[k] = v end end
  return word(r)
end
local MAKER = {
  { word { exmaple = "ring" }, WORD .. "there is no field `exmaple`. Did you mean `example`?" },
  { word { zzz = 1 }, WORD .. "there is no field `zzz`. There are: `advice`, `any_order`, `changes`, `empty_until`, `example`, `finds`, `gives`, `help`, `hints`, `made_of`, `name`, `opens`, `parts`, `run`, `sets`, `sound`, `takes`, `takes_time`, `under`." },
  { one("word", { name = "ring", run = run }), WORD .. "`help` is missing." },
  { one("word", { name = "ring", help = "Rings." }), WORD .. "`run` is missing." },
  { one("word", { help = "Rings.", run = run }), "bells, word `nil`: `name` is missing." },
  { word { help = 5 }, WORD .. "`help` has to be a text, and it is a number." },
  { word { any_order = "yes" }, WORD .. "`any_order` has to be true, and it is a text." },
  { word { example = {} }, WORD .. "`example` has to be a text, or a list of texts, and it is a table." },
  { word { changes = "often" }, WORD .. "`changes` has to be \"always\" or \"between\", and it is a text." },
  { word { sets = "x" }, WORD .. "`sets` has to be a list of names, like { \"one\", \"two\" }, and it is a text." },
  { one("word", "ring"), "bells: `app.word` takes a table, like { name = \"ring\" }" },
  { word { name = "Ring" }, "bells, word `Ring`: there is a capital in its name. Names in Tell are lower case: `ring`" },
  { word { name = "ring it" }, "bells, word `ring it`: a name is one word of letters, and numbers after them." },
  { word { name = "5th" }, "bells, word `5th`: a name is one word of letters, and numbers after them." },
  { word { name = "wait" }, "bells, word `wait`: that is one of Tell's own words. Pick another name." },
  { word { takes = { { "loud", "number" } } }, WORD .. "`example` is missing. Every message about its values has it." },
  { word { example = "rnig 5" }, WORD .. "its example doesn't use it: rnig 5" },
  { word { example = { "ring 5", "ringing" } }, WORD .. "its example doesn't use it: ringing" },
  -- its values
  { takes("loud"), "bells, word `ring`, value 1: it is described by a table, like { name = \"ring\" }" },
  { takes({}), "bells, word `ring`, value 1: its name is missing. It comes first, like { \"loud\", \"number\" }" },
  { takes({ "loud" }), "bells, word `ring`, value 1: its kind is missing. It comes second, like { \"loud\", \"number\" }" },
  { takes({ "loud", "nubmer" }), VALUE .. "there is no kind `nubmer`. Did you mean `number`?" },
  { takes({ "loud", "" }), "bells, word `ring`, value 1: `2` has to be a text with something in it." },
  { word { help = "" }, WORD .. "`help` has to be a text with something in it." },
  { word { example = "" }, WORD .. "`example` has to be a text with something in it." },
  { word { opens = "" }, WORD .. "`opens` has to be a text with something in it." },
  { takes({ "loud", " " }), VALUE .. "its kind is empty." },
  { takes({ "loud", "any text" }), VALUE .. "the kind `any` stands alone: whatever comes fits it." },
  { takes({ "loud", "number", form = 1 }), "bells, word `ring`, value 1: there is no field `form`. Did you mean `from`?" },
  { takes({ "loud", "text", whole = true }), VALUE .. "`whole` is for a number." },
  { takes({ "loud", "text", from = 1 }), VALUE .. "`from` is a number, and its kind isn't." },
  { takes({ "loud", "text", above = 1 }), VALUE .. "`above` is a number, and its kind isn't." },
  { takes({ "loud", "number", from = 1, above = 1 }), VALUE .. "it has `from` and `above`. Only one of them can be where it begins." },
  { takes({ "loud", "name", signs = true }), VALUE .. "`signs` goes with `choices`: any one sign is right too." },
  { takes({ "loud", "number", start = 0, above = 0 }), VALUE .. "its `start` doesn't fit. It needs a number above 0, and this is the number 0." },
  { takes({ "loud", "number", start = 12, from = 0, to = 10 }), VALUE .. "its `start` doesn't fit. It needs a number from 0 to 10, and this is the number 12." },
  { takes({ "loud", "list", of = "number", start = "a" }), VALUE .. "its `start` doesn't fit. It needs a list of numbers, and this is the text \"a\"." },
  { takes({ "loud", "number", start = 1, maybe = true }), VALUE .. "it has `maybe` and `start`. With a `start` it may be left out already." },
  { takes({ "loud", "number", choices = { "a" } }), VALUE .. "`choices` are for the kind `name`." },
  { takes({ "loud", "name", choices = { "A" } }), "bells, word `ring`, value `loud`, choice `A`: there is a capital in its name. Names in Tell are lower case: `a`" },
  { takes({ "loud", "number", of = "text" }), VALUE .. "`of` says what is in a list, and its kind isn't one." },
  { takes({ "loud", "number", own = true }), VALUE .. "`own` is for a thing." },
  { takes({ "loud", "text", check = "yes" }), "bells, word `ring`, value 1: `check` has to be a function, and it is a text." },
  { takes({ "loud", "number list", check = run }), VALUE .. "`check` looks at a text, and its kind has no `text`." },
  { takes({ "loud", "text name", check = run }), VALUE .. "it has a `check` and may be a name, so `choices` has to say which names." },
  { word { example = "ring 5", any_order = true, takes = { { "loud", "text", check = run }, { "how", "number name", choices = { "up" } } } },
    VALUE .. "it has a `check`, and `how` may be a text too. In any order nobody knows then which one is meant." },
  { word { example = "ring 5", any_order = true, takes = { { "how", "taught word" }, { "loud", "text", check = run } } },
    VALUE .. "it has a `check`, and `how` may be a text too. In any order nobody knows then which one is meant." },
  { takes({ "loud", "number", many = true }, { "note", "text" }), VALUE .. "only the last value can be `many`, in order." },
  { takes({ "note", "text", maybe = true }, { "loud", "number" }), VALUE .. "it must be given, and `note` before it may be left out. Which one is meant then?" },
  { takes({ "loud", "text" }, { "loud", "number" }), VALUE .. "there are two of that name." },
  { takes({ "note", "text" }, { "loud", "live" }), VALUE .. "only the first value can be a `live`." },
  -- the whole word
  { word { any_order = true }, WORD .. "`any_order` is for two values or more." },
  { word { gives = "nubmer" }, "bells, word `ring`, `gives`: there is no kind `nubmer`. Did you mean `number`?" },
  { word { gives = "parts" }, WORD .. "it gives \"parts\", and `parts` is missing." },
  { word { parts = { high = "number" } }, WORD .. "it has `parts`, so it needs `gives` too: \"any\" or \"parts\"." },
  { word { gives = "any", parts = { "high" } }, WORD .. "`parts` has each part with its kind, like { year = \"number\" }" },
  { word { gives = "any", parts = { high = "nubmer" } }, "bells, word `ring`, part `high`: there is no kind `nubmer`. Did you mean `number`?" },
  { word { finds = true, gives = "thing" }, WORD .. "`finds` gives yes or no already, so leave out `gives`." },
  { word { changes = "always" }, WORD .. "`changes` is about what it gives, and it gives nothing." },
  { word { advice = { { typed = "NUMBER", says = "a", write = "2" } } }, WORD:gsub(": $", "") .. ", advice 1: `write` has the numbers of pieces in `typed`, from 1 to 1, and this is `2`." },
  { word { advice = { { typed = "NUMBR END", says = "a" } } }, WORD:gsub(": $", "") .. ", advice 1: there is no piece `NUMBR`. Did you mean `NUMBER`?" },
  { word { advice = { { typed = "NUMBER" } } }, WORD:gsub(": $", "") .. ", advice 1: `says` is missing." },
  { word { empty_until = "ring" }, WORD .. "`empty_until` is about what it gives, and it gives nothing." },
  { word { gives = "any", empty_until = "rign" }, WORD:gsub(": $", "") .. ", `empty_until`: there is no word `rign`. Did you mean `ring`?" },
  -- what it is in a sound
  { word { sound = "square root" }, "" },
  { word { sound = 5 }, WORD .. "`sound` has to be a text, and it is a number." },
  { word { sound = "sqare root" }, "bells, word `ring`, `sound`: there is no role `sqare root`. Did you mean `square root`?" },
  { word { sound = "left side" }, "bells, word `ring`, `sound`: there is no role `left side`. There are: `control`, `cosine`, `hiss`, `least`, `left over`, `logarithm`, `most`, `own part`, `past`, `share`, `sine`, `softened`, `square root`, `store`, `turn`, `whole`, `without minus`." },
  -- one that only its app knows
  { setting { name = "Gap", hidden = true }, "bells, setting `Gap`: `hidden` came with kit 3, so it needs `kit = 3`." },
  { setting { hidden = true }, "bells, setting `gap`: it is `hidden`, so its name begins with a capital: no program can have such a name." },
  { setting { name = "GapOf", hidden = true }, "bells, setting `GapOf`: there is a capital in its name. Names in Tell are lower case: `gapof`" },
  { setting { name = "Rules", hidden = true }, "bells, setting `Rules`: Tell keeps something by that name itself. Pick another one." },
  { setting { name = "Gap", hidden = true, sound = "each side" }, "bells, setting `Gap`: it is `hidden`, so `sound` and `two` say nothing." },
  -- one that is in the host
  { setting { get = run, set = run }, "bells, setting `gap`: `get` came with kit 3, so it needs `kit = 3`." },
  { setting { get = run }, "bells, setting `gap`: it has `get`, so `set` is missing. A value that is in the host is read there and written there." },
  { setting { set = run }, "bells, setting `gap`: it has `set`, so `get` is missing. A value that is in the host is read there and written there." },
  { setting { get = run, set = "x" }, "bells, setting `gap`: `set` has to be a function, and it is a text." },
  { setting { get = run, set = run, moves_along = true },
    "bells, setting `gap`: with `get` it is the host that has the place, so the host moves the parts along, and `moves_along` can't. What a part belongs to says `app.outer`." },
  { setting { sound = "each side" }, "" },
  { setting { sound = "left sid" }, "bells, setting `gap`, `sound`: there is no role `left sid`. Did you mean `left side`?" },
  { setting { sound = "sine" }, "bells, setting `gap`, `sound`: there is no role `sine`. There are: `each side`, `left side`, `right side`." },
  -- and worked out by a C++ part
  { own({}), "" },
  { own { made_of = "parts/warm-2.hpp plum::tree::Warm_2", takes = { { "a", "time" }, { "b", "number" }, { "c", "number" }, { "d", "number" } } }, "" },
  { own { made_of = NONE }, WORD .. "it is an `own part` in a sound, so `made_of` has to say which one, like \"warm.h Warm\"." },
  { own { sound = NONE }, WORD .. "`made_of` goes with the role of a C++ part, so write `sound = \"own part\"` too." },
  { own { sound = "sine" }, WORD .. "`made_of` goes with the role of a C++ part, so write `sound = \"own part\"` too." },
  { own { made_of = 5 }, WORD .. "`made_of` has to be a header and a struct, like \"warm.h Warm\", and it is a number." },
  { own { takes = {} }, WORD .. "a C++ part takes one to four values, in one order." },
  { own { takes = { { "a", "number" }, { "b", "number" }, { "c", "number" }, { "d", "number" }, { "e", "number" } } }, WORD .. "a C++ part takes one to four values, in one order." },
  { own { takes = { { "a", "number" }, { "b", "time" } }, any_order = true }, WORD .. "a C++ part takes one to four values, in one order." },
  { own { takes = { { "loud", "text" } } }, VALUE .. PLAIN }, { own { takes = { { "loud", "number time" } } }, VALUE .. PLAIN },
  { own { takes = { { "loud", "number", maybe = true } } }, VALUE .. PLAIN }, { own { takes = { { "loud", "number", from = 0 } } }, VALUE .. PLAIN },
  { own { gives = NONE }, WORD .. "a C++ part gives a number, so write `gives = \"number\"`." },
  { own { gives = "time" }, WORD .. "a C++ part gives a number, so write `gives = \"number\"`." },
  { word { hints = { mroe = "a" } }, "bells, word `ring`, `hints`: there is no field `mroe`. Did you mean `more`?" },
  { word { example = "ring", gives = "any", takes = { { "word", "taught word" } } }, WORD .. "it gives what the taught word gives, so leave out `gives` and `finds`." },
  { word { example = "ring", opens = "round", takes = { { "what", "live" } } }, WORD .. "a word with a `live` value can't open lines." },
  { word { opens = "round", under = "round" }, WORD .. "there is no word that opens `round`." },
  { function(app) word { name = "turn", opens = "round" } (app); word { under = "ronud" } (app) end, WORD .. "there is no word that opens `ronud`. Did you mean `round`?" },
  { function(app) setting {} (app); word { sets = { "gpa" } } (app) end, "bells, word `ring`, `sets`: there is no setting `gpa`. Did you mean `gap`?" },
  -- values, settings, units, hints, moments
  { one("value", { name = "gold", sort = "text" }), "bells, value `gold`: `text` is a kind of Tell's own, so a sort can't be called that." },
  { one("value", { name = "gold", holds = { name = "a" } }), "bells, value `gold`: `holds` can't have a `name`: the value has one." },
  { one("value", { name = "yes" }), "bells, value `yes`: that is one of Tell's own words. Pick another name." },
  { one("sort", { name = "text" }), "bells, sort `text`: `text` is a kind of Tell's own, so a sort can't be called that." },
  { one("sort", {}), "bells, sort `nil`: `name` is missing." },
  { one("setting", { name = "Gap", kind = "number", start = 1, help = "a" }), "bells, setting `Gap`: there is a capital in its name. Names in Tell are lower case: `gap`" },
  { one("value", { name = "Gold" }), "bells, value `Gold`: there is a capital in its name. Names in Tell are lower case: `gold`" },
  { function(app) setting { name = "size" } (app); setting { follows = { "size" }, start = function() return "a" end } (app) end, "bells, setting `gap`: its `start` doesn't fit. It needs a number, and this is the text \"a\"." },
  { function(app) setting { name = "size" } (app); setting { follows = { "size" }, start = function() error("no song", 0) end } (app) end, "bells, setting `gap`: its `start` can't work it out for a new thing: no song" },
  { setting { start = 12, from = 0, to = 10 }, "bells, setting `gap`: its `start` doesn't fit. It needs a number from 0 to 10, and this is the number 12." },
  { setting { kind = "any" }, "bells, setting `gap`: a setting is a number, a text, yes or no, a time, a list or one of the app's sorts." },
  { setting { kind = "metla" }, "bells, setting `gap`: there is no kind `metla`. There are: `any`, `file`, `list`, `live`, `name`, `named`, `new thing`, `nothing`, `number`, `shown`, `taught word`, `text`, `thing`, `time`, `yes or no`." },
  { setting { follows = { "gap" } }, "bells, setting `gap`: it has `follows`, so `start` is a function of the thing that works it out." },
  { setting { start = run }, "bells, setting `gap`: its `start` is a function, so `follows` has to say which settings it depends on." },
  { setting { start = run, follows = { "gpa" } }, "bells, setting `gap`, `follows`: there is no setting `gpa`. Did you mean `gap`?" },
  { setting { two = { "gap" } }, "bells, setting `gap`: `two` has two names of settings." },
  { setting { kind = "text", start = "a", moves_along = true }, "bells, setting `gap`: `moves_along` is for a number." },
  { setting { whole = true, moves_along = true }, "bells, setting `gap`: there is one for the whole program, so it can't follow or move along with a thing." },
  { one("unit", { name = "swing" }), "bells, unit `swing`: `seconds` is missing." },
  { one("unit", { name = "ms", seconds = run }), "bells, unit `ms`: `ms` is Tell's own unit." },
  { one("unit", { name = "swing", shown = "Swings", seconds = run }), "bells, unit `swing`: there is a capital in its name. Names in Tell are lower case: `swings`" },
  { one("hint", { names = "gong" }), "bells, hint `gong`: `says` is missing." },
  { one("hint", { names = "gong Chime", says = "a" }), "bells, hint `gong Chime`, name `Chime`: there is a capital in its name. Names in Tell are lower case: `chime`" },
  { function(app) app.on("strat", run) end, "bells: there is no moment `strat`. Did you mean `start`?" },
  { function(app) app.on("start") end, "bells: `app.on(\"start\")` needs a function." },
  -- between an app and whoever runs Tell
  { one("event", { name = "knock" }), "bells, event `knock`: `run` is missing." },
  { one("event", { name = "knock", run = run, last = true }), "bells, event `knock`: there is no field `last`. Did you mean `lasts`?" },
  { one("event", { name = "Knock", run = run }), "bells, event `Knock`: there is a capital in its name. Names in Tell are lower case: `knock`" },
  { one("event", { name = "knock", run = run, takes = { { "a", "nubmer" } } }), "bells, event `knock`, value `a`: there is no kind `nubmer`. Did you mean `number`?" },
  { one("event", { name = "knock", run = run, takes = { { "a", "live" } } }), "bells, event `knock`: only a word can take a `live`." },
  { one("event", { name = "knock", run = run, takes = { { "a", "text", check = run } } }), "bells, event `knock`, value `a`: only a value of a word can have a `check`." },
  { one("tells", { name = "rang", takes = { { "a", "text", check = run } } }), "bells, tells `rang`, value `a`: only a value of a word can have a `check`." },
  { one("tells", { name = "rang", run = run }), "bells, tells `rang`: there is no field `run`. There are: `name`, `takes`." },
  { one("tells", { name = "problem" }), "bells, tells `problem`: Tell tells that itself. Pick another name." },
  { one("offers", { name = "bells" }), "bells, offers `bells`: `run` is missing." },
  { function(app) app.tells { name = "rang" }; app.on("start", run); app.tell("rnag") end, "bells: there is no `tells` `rnag`." },
  { function(app) app.look("tower") end, "bells: there is no offer `tower`." },
  { function(app) return app.host.fiels end, "app.host: there is no part `fiels`. Did you mean `files`?" },
  { function(app) app.host.files = 5 end, "app.host: `files` can't be given a value: whoever runs Tell brings it." },
  -- `app` itself
  { function(app) app.wrod {} end, "bells: there is no part of `app` called `wrod`. Did you mean `word`?" },
  { function(app) app.count = 5 end, "bells: `app.count` can't be given a value. Keep it in a `local`." },
}
-- two of one name: { the apps, what is told }
local function gives(name, ...)
  local fns = { ... }
  return { name = name, kit = 1, setup = function(app) for _, fn in ipairs(fns) do fn(app) end end }
end
local function named(what, name)
  if what == "word" then return word { name = name } elseif what == "setting" then return setting { name = name } end
  return one(what, { name = name, names = what == "hint" and name or nil, says = what == "hint" and "a" or nil, seconds = what == "unit" and run or nil })
end
local CLASHES = {
  { { gives("games", named("word", "ring")), gives("tunes", named("word", "ring")) }, "games and tunes both bring the word `ring`." },
  { { gives("games", named("value", "gold")), gives("tunes", named("value", "gold")) }, "games and tunes both bring the value `gold`." },
  { { gives("games", named("setting", "gap")), gives("tunes", named("setting", "gap")) }, "games and tunes both bring the setting `gap`." },
  { { gives("games", named("unit", "swing")), gives("tunes", named("unit", "swing")) }, "games and tunes both bring the unit `swing`." },
  { { gives("games", one("unit", { name = "swing", shown = "swings", seconds = run })), gives("tunes", named("unit", "swings")) }, "games and tunes both bring the unit `swings`." },
  { { gives("games", one("hint", { names = "gong", says = "a" })), gives("tunes", one("hint", { names = "chime gong", says = "b" })) }, "games and tunes both bring the hint `gong`." },
  { { gives("bells", named("word", "ring"), named("word", "ring")) }, "bells: the word `ring` is here twice." },
  { { gives("bells", named("word", "ring"), named("value", "ring")) }, "bells: `ring` is here twice, as a value and as a word." },
  { { gives("games", named("word", "ring")), gives("tunes", named("setting", "ring")) }, "games brings the word `ring`, and tunes the setting `ring`." },
  { { gives("games", named("unit", "ring")), gives("tunes", named("word", "ring")) }, nil },
  { { gives("games", setting { name = "gap" }), { name = "tunes", kit = 3, setup = setting { name = "Gap", hidden = true } } }, nil },
  { { { name = "games", kit = 3, setup = setting { name = "Gap", hidden = true } }, { name = "tunes", kit = 3, setup = setting { name = "Gap", hidden = true } } }, "games and tunes both bring the setting `Gap`." },
  { { gives("games", one("event", { name = "ring", run = run })), gives("tunes", one("event", { name = "ring", run = run })) }, "games and tunes both bring the event `ring`." },
  { { gives("games", one("tells", { name = "ring" })), gives("tunes", one("tells", { name = "ring" })) }, "games and tunes both bring the tells `ring`." },
  { { gives("games", one("offers", { name = "ring", run = run })), gives("tunes", one("offers", { name = "ring", run = run })) }, "games and tunes both bring the offers `ring`." },
  -- a word, an event, a `tells` and an offer may have one name: each is asked for in its own way
  { { gives("bells", named("word", "ring"), one("event", { name = "ring", run = run }), one("tells", { name = "ring" }), one("offers", { name = "ring", run = run })) }, nil },
}

-- A word taught at the left edge may be done by a thing, and what that is given keeps its sort. The program may give such a name anything.
for _, c in ipairs {
  { "a taught word, done by a thing", 'teach f\n  x = "a"\nball\n  f\nout 1', "1", 'line 2: `x` is always a number, and this is the text "a".' },
  { "a taught word that adds", 'teach f\n  loudness += 9\nball\n  f\nout 1', "1", "line 2: `loudness` is always a number from 0 to 10, and this is the number 14." },
  { "in a while of a taught word", 'teach f\n  while x is 0\n    x = "a"\nball\n  f\nout 1', "1", 'line 3: `x` is always a number, and this is the text "a".' },
  { "a taught word, done by the program", 'teach f\n  x = "a"\nf\nout x', "a" },
  { "a taught word that fits", 'teach f\n  x = 5\nball\n  f\n  out x', "5" },
} do RUNS[#RUNS + 1] = c end
-- Both orders do the same, wherever the value is given. X is the name of the setting, V the value
local WAYS = { { "in a thing", "cat\n  X = V\n  out X" }, { "of it", "cat\n  n = 1\neach cat\n  it.X = V\n  out it.X" }, { "from a name", "cat\n  v = V\n  X = v\n  out X" },
  { "from outside", "cat\n  teach say\n    out X\ncat.X = V\ntell cat say" }, { "known while it runs", "teach pick\n  give V\ncat\n  X = (pick)\n  out X" },
  { "one for all", "all_X = V\nout all_X" }, { "one for all, while it runs", "teach pick\n  give V\nall_X = pick\nout all_X" }, { "one for all, in a thing", "cat\n  all_X = V\nwait 100ms\nout all_X" } }
-- { which, the values that are right and what comes out, one that is wrong and how a message calls it, its line in each way that is read before it runs }
local GIVEN = { { "tone", { { "7", "7" }, { '"hi"', "hi" } }, "yes", "yes" }, { "calm", { { "yes", "yes" }, { "2s", "2s" } }, "5", "the number 5" },
  { "skin", { { "7", "7" }, { "tin", "tin" } }, '"a"', 'the text "a"' }, { "tune", { { "(1, 2)", "1, 2" }, { '"hi"', "hi" }, { "5", "5" }, { "nothing", "nothing" } }, "yes", "yes" } }
local WRONG_AT = { 2, 4, 3, 4, 4, 1, 3, 2 }
for k, g in ipairs(GIVEN) do for order = 1, 2 do
  local name, said = g[1] .. "_" .. order, SAID[PAIRS[k][order + 1]]
  for i, way in ipairs(WAYS) do
    local function program(v) return (way[2]:gsub("X", name):gsub("V", (v:gsub("%%", "%%%%")))) end
    for _, v in ipairs(g[2]) do RUNS[#RUNS + 1] = { ("two kinds, %s, %s, %s"):format(name, way[1], v[1]), program(v[1]), v[2] } end
    RUNS[#RUNS + 1] = { ("two kinds, %s, %s, wrong"):format(name, way[1]), program(g[3]), "",
      ("line %d: `%s%s` is always %s, and this is %s."):format(WRONG_AT[i], i > 5 and "all_" or "", name, said, g[4]) }
  end
end end
for order = 1, 2 do for _, c in ipairs {
  { "in a sum", "cat\n  tone_N = 5\n  out tone_N + 1\n  tone_N = \"a\"\n  out tone_N + 1", "6 | a1" },
  { "added to", "cat\n  tone_N = \"a\"\n  tone_N += \"b\"\n  out tone_N\n  tone_N = 5\n  tone_N += 1\n  out tone_N\n  tune_N = 1, 2\n  tune_N += \"c\"\n  out tune_N", "ab | 6 | 1, 2, c" },
  { "in a test", "cat\n  if calm_N\n    out 1\n  else\n    out 2\n  calm_N = yes\n  if calm_N and not all_calm_N\n    out 3\n  calm_N = 2s\n  if calm_N > 1s\n    out 4", "2 | 3 | 4" },
  { "a test on what is no yes or no", "teach pick\n  give 2s\ncat\n  calm_N = (pick)\n  out 1\n  if calm_N\n    out 2", "1", "line 6: A test is a yes or no, and this is the time 2s. Compare it with something, like: is, >, <" },
  { "in a text", "cat\n  tune_N = 1, 2\n  out \"{tune_N} {tune_N.count}\"", "1, 2 2" },
  { "a thing, and a name", THING .. "send_N cat\nsend_N reverb 20%\nsend_N delay", "thing cat, number 1 | text reverb, number 0.2 | text delay, number 1" },
  { "a thing goes first", "reverb\n  lives = 1\nsend_N reverb 20%\nmix_N 5 reverb\nafter_N 5 reverb\nout (heard_N reverb)", "thing reverb, number 0.2 | thing reverb, number 5 | number 5, thing reverb | thing reverb" },
  { "a value goes first", THING .. "reverb = cat\nsend_N reverb", "thing cat, number 1" },
  { "a taught word that gives something goes first", THING .. "teach reverb\n  give cat\nsend_N reverb", "thing cat, number 1" },
  { "a taught word that gives nothing doesn't", "teach reverb\n  out 1\nsend_N reverb\nreverb", "text reverb, number 1 | 1" },
  { "a name, in any order", THING .. "mix_N 20% reverb\nmix_N reverb 20%\nmix_N cat 5\nmix_N delay", "text reverb, number 0.2 | text reverb, number 0.2 | thing cat, number 5 | text delay, number 1" },
  { "a name, the second value", THING .. "after_N 5 reverb\nafter_N 5 cat", "number 5, text reverb | number 5, thing cat" },
  { "a name, in a word that gives something", THING .. "x = heard_N reverb\nout x (heard_N (reverb)) (heard_N cat)\nif heard_N reverb is \"text reverb\"\n  out 1", "text reverb text reverb thing cat | 1" },
  { "a name, in a text", "out \"{heard_N reverb}\"", "text reverb" },
  { "a name, told", THING .. "wait 100ms\ntell cat send_N reverb 20%", "text reverb, number 0.2" },
  { "a name, in brackets", "send_N (reverb) 5", "text reverb, number 5" },
  { "a name that is a text of the program", 'which = "Reverb"\nsend_N which', "text reverb, number 1" },
  { "a word that gives what the value takes stays the word", "set_N level\nset_N reverb\nset_N (level + 1)\nafter_N level delay\nmix_N level delay\nsend_N delay level", "number 3 | text reverb | number 4 | number 3, text delay | text delay, number 3 | text delay, number 3" },
  { "and is a name where the value can't be that", "send_N level 5\nafter_N 5 level", "text level, number 5 | number 5, text level" },
  { "one sign, beside another kind", "sign_N a\nsign_N 5", ({ "text a | number 5", "text a | text 5" })[order] },
  { "a wrong name", 'which = "revreb"\nsend_N which', "", "line 2: There is no send_N called `revreb`. Did you mean `reverb`?" },
} do RUNS[#RUNS + 1] = { ("order %d, %s"):format(order, c[1]), (c[2]:gsub("_N", "_" .. order)), c[3], c[4] and (c[4]:gsub("_N", "_" .. order)) } end end
RUNS[#RUNS + 1] = { "a name beside another kind, without choices", "loose bim\nloose 5", "text bim | text 5" }
RUNS[#RUNS + 1] = { "a number that is a text at times moves along", 'car\n  every 100ms\n    drift += 5\n  wheel\n    drift = 1\n    wait 250ms\n    out drift\n    drift = "a"\n    out drift', "11 | a" }
-- { its kind, how it is typed, what the word gets, whether it has letters } behind a text that stays up to date
for _, c in ipairs { { "text", '"b"', "text b", true }, { "number", "-2", "number -2" }, { "any", '"b"', "text b", true }, { "any", "(n + 1)", "number 6" }, { "shown", '"b{n}"', "text b5" }, { "shown", "cat", "text cat" },
  { "time", "2s", "time 2s" }, { "yes or no", "yes", "yes or no yes" }, { "list", "(1, 2)", "list 1, 2" }, { "thing", "cat", "thing cat" }, { "metal", "tin", "metal tin" }, { "name", "left", "text left" } } do
  local kind, typed, got = c[1], c[2], c[3]
  local called, head = kind:gsub(" ", "_"), "cat\n  lives = 1\nn = 5\n"
  local function add(what, line, first, from)                        -- from: where the text in quotes begins, in a line that has one
    local place = first and "-" or ("%d-%d"):format(from + 1, from + 1)
    local second = c[4] and (" %d-%d"):format(from + 5, from + 5) or ""
    if first then second = c[4] and (" %d-%d"):format(from + #first + 4, from + #first + 4) or "" end
    RUNS[#RUNS + 1] = { ("live, and %s %s, %s"):format(kind, typed, what), head .. line, ("%s / %s / %s"):format(first and "a5" or "a", got, place .. second) }
  end
  local up, says, any = "up_" .. called, "says_" .. called, "in_any_" .. called
  add("on a line", ('%s "a" %s'):format(up, typed), nil, #up + 2)
  add("that changes", ('%s "a{n}" %s'):format(up, typed), "a{n}", #up + 2)
  add("told", ('tell cat %s "a" %s'):format(up, typed), nil, #up + 11)
  add("in a value", ('x = %s "a" %s\nout x'):format(says, typed), nil, #says + 6)
  add("in a value in brackets", ('out (%s "a{n}" %s)'):format(says, typed), "a{n}", #says + 7)
  add("in any order", ('%s "a" %s'):format(any, typed), nil, #any + 2)
  local plain = ("a / %s / -"):format(got)
  RUNS[#RUNS + 1] = { ("live, and %s %s, called by an app"):format(kind, typed), ('%scalls_%s "a" %s'):format(head, called, kind == "name" and '"left"' or typed == "-2" and "-2" or typed:find(" ") and "(" .. typed .. ")" or typed),
    table.concat({ plain, plain, (plain:gsub("^a", "f")), plain }, " | ") }
end
for kind in pairs(BEHIND) do
  local called = kind:gsub(" ", "_")
  RUNS[#RUNS + 1] = { ("live, and no %s"):format(kind), ('n = 5\nup_%s "a{n}"\nup_%s n\nin_any_%s "a"\nx = says_%s "a{n}"\nout x (says_%s 7)\ncalls_%s 5'):format(called, called, called, called, called, called),
    ("a5 / - / - | 5 / - / - | a / - / %d-%d | a5 / - / - 7 / - / - | 5 / - / - | 5 / - / - | f / - / - | 5 / - / -"):format(#called + 10, #called + 10) }
end
for _, c in ipairs {
  { "in any order, the first is the one", 'in_any_number 5 7\nin_any_number 5 "a"', "5 / number 7 / -", "line 2: `in_any_number` can't use the text \"a\" here. It takes: text, number. The text comes first." },
  { "in any order, two of one kind", 'in_any_number "a" 5 6', "", "line 1: One text can hold all of it: `in_any_number \"a 5 6\"`" },
  { "in any order, two texts", 'n = "c"\nin_any_number "a" n', "", "line 2: `in_any_number` can't use the text \"c\" here. It takes: text, number. The text comes first." },
  { "behind it a wrong one", 'n = "b"\nup_number "a{n}" n', "", "line 2: This needs a number, and it is the text \"b\". For example: up_number \"a\"" },
  { "a mistake in it, on a line", 'n = 0\n\nup_text "a{5 / n}" "b"', "", "line 3: Nothing can be divided by 0." },
  { "a mistake in it, in a value", 'n = 0\n\nx = says_text "a{5 / n}" "b"\nout x', "", "line 3: Nothing can be divided by 0." },
  { "a mistake in it, in a value in a value", 'n = 0\n\nout "x" (says_text (says_text "a{5 / n}") "b")', "", "line 3: Nothing can be divided by 0." },
  { "one in one", 'n = 5\nout (says_text (says_text "a{n}" "b") "c")', "a5 / text b / - 35-35 / text c / - 40-40" },
  { "with `it` and `me`", 'cat\n  n = 1\n  each 7, 8\n    out (says_number "{it}{n}{me}" it)', "71cat / number 7 / - | 81cat / number 8 / -" },
  { "in a word of one's own", 'teach f a\n  give says_any "{a}" a\nout (f 3)', "3 / number 3 / -" },
  { "in a test", 'n = 5\nif says_number "a{n}" 2 is "a5 / number 2 / -"\n  out 1', "1" },
  { "what brings a thing", THING .. 'x = says_text (hand_out cat)', "", "line 3: `hand_out cat` brings a new one each time, so it can't stand in a test that is asked again and again, or in a line that stays up to date. Do it first and give the new one a name: `mine = hand_out cat`" },
  { "behind it, what brings a thing", THING .. 'x = says_thing "a" (hand_out cat)\nout x', "loud - | a / thing cat / 17-17" },
  { "told to one of several, and one was taught it", 'cat\n  teach up_text a\n    out "own" a\ndog\n  n = 1\neach cat, dog\n  tell it up_text "a"', "own a | a / - / -" },
  { "many of them", 'n = 5\nboard "a{n}" "b" n "c{n}"', "a5, b, 5, c5 / - 15-15 - -" }, { "many, and only one", 'board "a"', "a / 8-8" },
  { "many, told", 'cat\n  n = 5\ntell cat board "a{cat.n}" "b"', "a5, b / - 28-28" },
  { "many, in a value", 'n = 5\nx = boards "a{n}" (n + 1) "b"\nout x', "a5, 6, b / - - 28-28" }, { "many, in a value in brackets", 'out (boards "a" "b") 7', "a, b / 14-14 18-18 7" },
  { "many, called by an app", "calls_board", "a, 5, f / - - - | f, b / - -" },
  { "many, and a mistake in the second one", 'n = 0\nboard "a" "b{5 / n}"', "", "line 2: Nothing can be divided by 0." },
  { "many, and the second one brings a thing", THING .. 'board "a" (hand_out cat)', "", "line 3: `hand_out cat` brings a new one each time, so it can't stand in a test that is asked again and again, or in a line that stays up to date. Do it first and give the new one a name: `mine = hand_out cat`" },
  { "behind it many of any kind", 'n = 5\nbehind_any "a{n}" "b{n}" n 2s', "a5, text b5, number 5, time 2s" }, { "behind it many that are shown", 'n = 5\nbehind_shown "a{n}" "b{n}" n', "a5, text b5, text 5" },
  { "a function where none goes", "gives_function", "", "line 1: This needs a number, and it is a function. For example: up_number \"a\"" },
  { "a function, not the first one", "function_behind", "f / number 5 / -" },
  { "left out, with a start", 'begun\nbegun "a"', "none | a" },
} do RUNS[#RUNS + 1] = { "live, " .. c[1], c[2], c[3], c[4] } end
local STAYS = {                                                      -- { what, the program, what it is some steps later, what is told then }
  { "many on a line", 'n = 1\nboard "{n}" "a" "{n}" n\nwait 100ms\nn = 2', "2, a, 2, 2" }, { "many, told", 'cat\n  n = 1\n  wait 100ms\n  n = 2\ntell cat board "{cat.n}" cat.n', "2, 2" },
  { "many in a value", 'n = 1\nx = boards "{n}" "{n}"\nwait 100ms\nn = 2', "2, 2" }, { "many in a value in brackets", 'n = 1\nout (boards "{n}" n)\nwait 100ms\nn = 2', "2, 2" },
  { "one with many behind it", 'n = 1\nbehind_any "{n}" n\nwait 100ms\nn = 2', "2" },
  { "on a line", 'n = 1\nup_text "{n}" "b"\nwait 100ms\nn = 2', "2" }, { "told", 'cat\n  n = 1\n  wait 100ms\n  n = 2\ntell cat up_any "{cat.n}" 5', "2" },
  { "in a value", 'n = 1\nx = says_text "{n}" "b"\nwait 100ms\nn = 2', "2" }, { "in any order", 'n = 1\nin_any_number "{n}" 5\nwait 100ms\nn = 2', "2" },
  { "from an app", 'bag = 1, 2\ncalls_text bag\nwait 100ms\nbag += 3', "1, 2" },
  { "a mistake, on a line", 'n = 1\nup_text "{5 / n}" "b"\nwait 100ms\nn = 0', "nil", "line 2: Nothing can be divided by 0." },
  { "a mistake, in a value", 'n = 1\n\nx = says_text "{5 / n}" "b"\nwait 100ms\nn = 0', "nil", "line 3: Nothing can be divided by 0." },
}
local WITH_PART = "car\n  x = 5\n  wheel\n    x = 1"
local small = {}
for _, c in ipairs(RUNS) do small[c[1]] = c[2] end
for _, c in ipairs(STAYS) do small["stays, " .. c[1]] = c[2] end

local function load(H, apps, ...)                                    -- a runtime with these made-up apps in it: name -> app
  local T, names = H.module("runtime")(), { ... }
  local bring = H.module("kit").open(T, function(path) return apps[path] end)
  local ok, why = pcall(function() for _, name in ipairs(names) do bring(name) end end)
  return T.vocabulary, ok and "" or tostring(why), T
end
local function is(H, name, got, want) H.check("kit: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end

local function runs(H)
  for _, c in ipairs(RUNS) do
    H.try("kit: " .. c[1], function()
      local run, _, hears = H.fresh(7, me)
      local told, said = {}, nil
      hears.problem = function(line, text) told[#told + 1] = ("line %s: %s"):format(tostring(line or "?"), text) end
      if c[5] then hears.bug = function(detail) said = tostring(detail) end end
      local ok, line, text = run:start(c[2])
      if not ok then told[1] = ("line %d: %s"):format(line, text) end
      for _ = 1, ok and 30 or 0 do run:step() end
      is(H, c[1], table.concat(run:look("outs"), " | "), c[3])
      is(H, c[1] .. ", told", table.concat(told, " | "), c[4] or "")
      if c[5] then H.check("kit: " .. c[1] .. ", to who wrote it", said ~= nil and said:sub(1, #c[5]) == c[5], tostring(said)) end
      if c[1] == "live" then is(H, "live, asked", run:look("live"), "2") end
    end)
  end
  for _, c in ipairs(STAYS) do H.try("kit: stays up to date, " .. c[1], function()
    local run, _, hears = H.fresh(7, me)
    local told = {}
    hears.problem = function(line, text) told[#told + 1] = ("line %s: %s"):format(tostring(line or "?"), text) end
    assert(run:start(c[2]))
    for _ = 1, 30 do run:step() end
    is(H, "stays up to date, " .. c[1], tostring(run:look("live")), c[3])
    is(H, "stays up to date, " .. c[1] .. ", told", table.concat(told, " | "), c[4] or "")
  end) end
end
local function slips(H)
  local vocabulary = H.vocabulary(me)
  local function told(source, slip, meant)
    local ok, _, text = H.compiler.compile(source, vocabulary)
    return ok and "no mistake" or (text:gsub("`" .. slip .. "`", "`SLIP`"):gsub("Did you mean `" .. meant .. "`", "Did you mean `MEANT`"))
  end
  for _, c in ipairs(SLIPS) do
    local ours, theirs = told(c[2], c[3], c[4]), told(c[5], c[6], c[7])
    H.check("kit: a slip in " .. c[1], ours == theirs and ours:find("SLIP", 1, true) ~= nil and (c[1] == "a unit" or ours:find("MEANT", 1, true) ~= nil), ("`%s` and `%s`"):format(ours, theirs))
  end
end
local function makers(H)
  for i, c in ipairs(MAKER) do
    local _, why = load(H, { ["bells/words"] = gives("bells", c[1]) }, "bells")
    is(H, ("told to who wrote it, %d"):format(i), why, c[2])
  end
  for i, c in ipairs(CLASHES) do
    local apps, names = {}, {}
    for k, a in ipairs(c[1]) do apps[a.name .. "/words"], names[k] = a, a.name end
    local _, why = load(H, apps, names[1], names[2])
    is(H, ("a clash, %d"):format(i), why, c[2] or "")
  end
end
-- Old apps count on what their first kind did: a first value that says `name` first takes any of its names as such, whatever else is
-- called so. From kit 3 on what the person made goes first. kinds, choice, the program, then what goes into the word in kit 2 and in kit 3
local FIRST = {
  { "a thing", "name thing", "echo", "echo\n  trees = 3\nsend echo", '"echo"', "T.kinds.echo" },
  { "a value", "name number", "echo", "echo = 5\nsend echo", '"echo"', "G.echo" },
  { "a text", "name text", "echo", 'echo = "zz"\nsend echo', '"echo"', "G.echo" },
  { "a list", "name list", "echo", "echo = 5\nsend echo", '"echo"', "G.echo" },
  { "a word that gives a number", "name number", "level", "send level", '"level"', 'T.call(me,"level")' },
  { "nothing else", "name", "echo", "echo\n  trees = 3\nsend echo", '"echo"', '"echo"' },
  -- the other way round 1.1 took everything else first, and a name only if nothing else is called so
  { "a word that gives something else", "thing name", "level", "send level", 'T.call(me,"level")', 'T.name("level")' },
  { "a taught word that gives nothing", "thing name", "echo", "teach echo\n  x = 1\nsend echo", "nil", 'T.name("echo")' },
  { "a name of its own, and nothing is called so", "thing name", "echo", "send echo", "nil", 'T.name("echo")' },
}
local function first_kinds(H)
  local function app(kit, more) return { ["a/words"] = { name = "a", kit = kit, setup = function(a)
    a.word { name = "level", help = "How high.", gives = "number", run = function() return 7 end }; more(a) end } } end
  for _, c in ipairs(FIRST) do for kit = 2, 3 do
    local vocabulary, why = load(H, app(kit, function(a)
      a.word { name = "send", help = "Sends.", example = "send " .. c[3], takes = { { "where", c[2], choices = { c[3], "other" } } }, run = function() end } end), "a")
    local lua, line, text = H.compiler.compile(c[4], vocabulary)
    is(H, ("a name of the app or %s, kit %d"):format(c[1], kit), why .. tostring((lua or tostring(line) .. text):match('T%.call%(me, "send", (.-)%) ')), kit == 2 and c[5] or c[6])
  end end
  local function does(kinds) return function(a)
    a.word { name = "doit", help = "Does it.", example = 'x = doit "jump"', gives = "number", takes = { { "what", kinds } }, run = function() return 3 end } end end
  local OWN = "a, word `doit`: it gives what the taught word gives, so leave out `gives` and `finds`."
  for kinds, want in pairs { ["number taught word"] = "", ["text taught word"] = "", ["taught word number"] = OWN } do
    is(H, "kit 2 gives a number, " .. kinds, select(2, load(H, app(2, does(kinds)), "a")), want)
    is(H, "kit 3 gives a number, " .. kinds, select(2, load(H, app(3, does(kinds)), "a")), OWN)
  end
end
-- A word that brings a thing and gives something: in kit 1 and 2 it is only a value, whatever it gives. In kit 3 it may stand alone and have lines under
-- it if what it gives is that thing
local function brings_and_gives(H)
  local function told(kit, gives, source)
    local vocabulary, why = load(H, { ["a/words"] = { name = "a", kit = kit, setup = function(a)
      a.word { name = "fetch", help = "Brings one.", example = "x = fetch cat", gives = gives, takes = { { "what", "new thing" } }, run = function() end }
    end } }, "a")
    local lua, line, text = H.compiler.compile("cat\n  n = 1\n" .. source .. "\ndog\n  m = 1", vocabulary)
    return why .. (lua and "fine" or ("line %d: %s"):format(line, text))
  end
  local ALONE, LINES = "line 3: `fetch` is a value. Use it somewhere, like: `x = fetch cat`", "line 4: These lines are moved in, but `x` doesn't take lines under it."
  for _, c in ipairs { { 1, "thing" }, { 2, "thing" }, { 3, "number" }, { 3, "thing nothing" }, { 3, "thing", "fine", "fine" } } do
    local name = ("brings one and gives a %s, kit %d"):format(c[2], c[1])
    is(H, name .. ", as a value", told(c[1], c[2], "x = fetch cat"), "fine")
    is(H, name .. ", alone", told(c[1], c[2], "fetch cat"), c[3] or ALONE)
    is(H, name .. ", with lines", told(c[1], c[2], "x = fetch cat\n  n = 2"), c[4] or LINES)
    is(H, name .. ", told to", told(c[1], c[2], "tell dog fetch cat"), c[3] or "line 3: No `dog` knows how to `fetch`. To teach it: `teach fetch`")
  end
end
local function loading(H)
  local KIT = H.module("version").kit
  local count = 0
  local function app(name, d) d.name, d.kit = name, d.kit or 1; d.setup = d.setup or function() count = count + 1 end; return d end
  local apps = { ["one/words"] = app("one", { uses = { "two", "three" } }), ["two/words"] = app("two", { uses = { "three" } }), ["three/words"] = app("three", {}),
    ["round/words"] = app("round", { uses = { "about" } }), ["about/words"] = app("about", { uses = { "round" } }), ["new/words"] = app("new", { kit = 99 }),
    ["odd/words"] = app("odd", { stup = 1 }), ["bare/words"] = {}, ["loud/words"] = gives("loud", named("word", "sound"), named("word", "ring")),
    ["quiet/words"] = app("quiet", { uses = { "loud" }, without = { "sound" }, setup = function(a) a.word { name = "sound", help = "Another one.", gives = "number", run = function() return 1 end } end }),
    ["slip/words"] = app("slip", { uses = { "loud" }, without = { "suond" } }) }
  local vocabulary, why = load(H, apps, "one", "two")
  is(H, "each app once, used ones first", why .. table.concat(vocabulary.apps, " ") .. " " .. count, "three two one 3")
  is(H, "apps that use each other", select(2, load(H, apps, "round")), "round: it uses an app that uses it again.")
  is(H, "a newer kit", select(2, load(H, apps, "new")), ("new: it needs kit 99, and this Tell has kit %d. A newer Tell can run it."):format(KIT))
  is(H, "a newer kit, with a field that isn't there yet", select(2, load(H, { ["new/words"] = app("new", { kit = 99, glows = true }) }, "new")),
    ("new: it needs kit 99, and this Tell has kit %d. A newer Tell can run it."):format(KIT))
  is(H, "a kit that is no number", select(2, load(H, { ["a/words"] = app("a", { kit = "99" }) }, "a")), "a: `kit` has to be a number, and it is a text.")
  is(H, "a field of the app", select(2, load(H, apps, "odd")), "odd: there is no field `stup`. Did you mean `setup`?")
  for _, part in ipairs { "place", "memory", "put", "thing", "card", "change", "let", "taught" } do for kit = 1, KIT do
    local got = select(2, load(H, { ["a/words"] = app("a", { kit = kit, setup = function(a) return a[part] end }) }, "a"))
    is(H, ("`app.%s` in kit %d"):format(part, kit), got, kit < 3 and ("a: `app.%s` came with kit 3, so it needs `kit = 3`."):format(part) or "")
  end end
  for _, c in ipairs {                                                  -- { what, the app, what is told }
    { "goes_on that is no yes", app("a", { kit = 3, goes_on = "yes" }), "a: `goes_on` has to be true, and it is a text." },
    { "goes_on in kit 2", app("a", { kit = 2, goes_on = true }), "a: `goes_on` came with kit 3, so it needs `kit = 3`." },
    -- each of these breaks on Tell 1.1, where kit 2 is
    { "`check` in kit 2", app("a", { kit = 2, setup = function(a) a.word { name = "ring", help = "Rings.", example = "ring 5", takes = { { "what", "text", check = function() end } }, run = function() end } end }), "a, word `ring`, value `what`: `check` came with kit 3, so it needs `kit = 3`." },
    { "on `anew` in kit 2", app("a", { kit = 2, setup = function(a) a.on("anew", function() end) end }), "a: `app.on(\"anew\")` came with kit 3, so it needs `kit = 3`." },
    { "on `gone` in kit 1", app("a", { kit = 1, setup = function(a) a.on("gone", function() end) end }), "a: `app.on(\"gone\")` came with kit 3, so it needs `kit = 3`." },
    { "on `replaced` in kit 2", app("a", { kit = 2, setup = function(a) a.on("replaced", function() end) end }), "a: `app.on(\"replaced\")` came with kit 3, so it needs `kit = 3`." },
    { "on `replaced` in kit 3", app("a", { kit = 3, setup = function(a) a.on("replaced", function() end) end }), "" },
    { "things of a name in kit 2", app("a", { kit = 2, setup = function(a) a.things("cat") end }), "a: `app.things(name)` came with kit 3, so it needs `kit = 3`." },
    { "all things in kit 1", app("a", { kit = 1, setup = function(a) a.things() end }), "" },
    { "the newest kit", app("a", { kit = KIT, goes_on = true, setup = function(a) a.on("gone", function() end) return a.put end }), "" },
    { "goes_on in kit 3", app("a", { kit = 3, goes_on = true }), "" },
    { "a setting that only its app knows", app("a", { kit = 3, setup = setting { name = "Gap", hidden = true } }), "" },
    -- 1.1 let an app tell something called `replaced`, so one that says kit 1 or 2 still may
    { "tells `replaced` in kit 1", gives("a", one("tells", { name = "replaced" })), "" },
    { "tells `begins` in kit 1", gives("a", one("tells", { name = "begins" })), "a, tells `begins`: Tell tells that itself. Pick another name." },
    { "tells `remark` in kit 2", app("a", { kit = 2, setup = one("tells", { name = "remark" }) }), "" },
    { "tells `remark` in kit 3", app("a", { kit = 3, setup = one("tells", { name = "remark" }) }), "a, tells `remark`: Tell tells that itself. Pick another name." },
    { "tells `replaced` in kit 3", app("a", { kit = 3, setup = one("tells", { name = "replaced" }) }), "a, tells `replaced`: Tell tells that itself. Pick another name." },
    { "a moment there is not", app("a", { kit = 3, setup = function(a) a.on("anwe", run) end }), "a: there is no moment `anwe`. Did you mean `anew`?" },
  } do is(H, c[1], select(2, load(H, { ["a/words"] = c[2] }, "a")), c[3]) end
  do                                                                 -- one that only its app knows: it is there for the app, and not for what reads the vocabulary
    local said, why, T = load(H, { ["a/words"] = app("a", { kit = 3, setup = setting { name = "Gap", hidden = true } }) }, "a")
    is(H, "a hidden setting is only the app's", why .. tostring(said.settings.Gap) .. T.settings.Gap.start .. H.module("kit/list").facts(T, "a"), "nil1\n")
  end
  do                                                                 -- what Tell keeps on a thing is known to who describes a setting, or an app could write over it
    local T = H.small("games", WITH_PART, 2)
    local free = {}
    for _, t in ipairs(T.things) do for k in next, t do if type(k) == "string" and k:find("^%u") then
      local why = select(2, load(H, { ["a/words"] = app("a", { kit = 3, setup = setting { name = k, hidden = true } }) }, "a"))
      -- or it has a capital in its middle, so there can be no such setting in any kit
      if not why:find("Tell keeps something by that name", 1, true) and not why:find("there is a capital in its name", 1, true) then free[#free + 1] = k end
    end end end
    is(H, "no hidden setting has a name that Tell uses", #T.things .. table.concat(free, " "), "3")
  end
  is(H, "an app without a name", select(2, load(H, apps, "bare")), "bare: `name` is missing.")
  local said, bad = load(H, apps, "quiet")
  is(H, "without", bad .. tostring(said.words.sound.value) .. tostring(said.words.ring ~= nil) .. said.words.sound.app, "truetruequiet")
  is(H, "without a word that isn't there", select(2, load(H, apps, "slip")), "slip, `without`: there is no word `suond`. Did you mean `sound`?")

  local all = H.runtime(me)
  is(H, "changes, for a program that waits for it", tostring(all.vocabulary.words.seldom.changes) .. tostring(all.vocabulary.words.ringing.changes) .. tostring(all.vocabulary.words.weight.changes), "betweenalwaysnil")
  is(H, "holds", all.names.gold.shine, 9)
  local reach = {}
  for _, k in ipairs { "tasks", "vocabulary", "hear" } do
    load(H, { ["bells/words"] = gives("bells", function(a) reach[#reach + 1] = tostring(pcall(function() return a.host[k] end)) .. tostring(pcall(function() a.host[k] = 1 end)) end) }, "bells")
  end
  is(H, "the runtime can't be reached", table.concat(reach, " "), "falsefalse falsefalse falsefalse")
end
-- A description can get new fields: here a kit whose words may have one more, `glow`. Nothing that was written before notices
local function another_field(H)
  local KIT = H.module("version").kit
  local need = H.file("need")(function(name)
    local file = H.file(name)
    if name ~= "kit/describe" then return file end
    return function(inner)
      local r = file(inner)
      table.insert(r.FIELDS.word, { "glow", "a text" })
      return r
    end
  end)
  local function opened(app, fetch)
    local T = need("runtime")()
    local ok, why = pcall(need("kit").open(T, fetch), app)
    return T, ok and "" or tostring(why)
  end
  local list = H.apps()
  for _, name in ipairs(list) do
    local T, why = opened(name, function(path) return H.file("apps/" .. path) end)
    is(H, "one more field, and the app " .. name, why, "")
    local old, new = H.expected("apps/" .. name .. "/vocabulary.txt"), need("kit/list").facts(T, name)
    is(H, "one more field changes nothing in the list of " .. name, #need("kit/changes")(old, new) == 0 and old == new, true)
  end
  local folders = {}
  for _, path in ipairs(H.files("apps", "/words.lua")) do folders[#folders + 1] = path:match("^apps/([^/]+)/words%.lua$") end
  is(H, "one more field, in every app there is", table.concat(list, " "), table.concat(folders, " "))
  local bells = gives("bells", word { glow = "yes" })
  local T, why = opened("bells", function() return bells end)
  is(H, "one more field, and an app that has it", why .. tostring(why == "" and T.vocabulary.words.ring.says.glow), "yes")
  H.check("kit: today's kit doesn't know it", select(2, load(H, { ["bells/words"] = bells }, "bells")):find("there is no field `glow`", 1, true) ~= nil, "it takes it")
  bells.kit = KIT + 1
  is(H, "and says which kit has it", select(2, load(H, { ["bells/words"] = bells }, "bells")), ("bells: it needs kit %d, and this Tell has kit %d. A newer Tell can run it."):format(KIT + 1, KIT))
end
-- an app does a word of one that it uses, with the checks that word has
local function calls(H)
  local low = gives("low", word { name = "half", example = "half 4", takes = { { "of", "number" } }, gives = "number", run = function(_, n) return n / 2 end })
  local got
  local top = { name = "top", kit = 1, uses = { "low" }, setup = function(app)
    got = function(name, v) local ok, r = pcall(app.call, name, app.program(), v); return ok and tostring(r) or type(r) == "table" and r.text or tostring(r) end
  end }
  local _, why = load(H, { ["low/words"] = low, ["top/words"] = top }, "top")
  is(H, "a word of an app that it uses", why .. got("half", 5), "2.5")
  is(H, "with a wrong value", got("half", "a"), "This needs a number, and it is the text \"a\". For example: half 4")
  is(H, "one that isn't there", got("hafl", 5), "top: there is no word `hafl`. Did you mean `half`?")
end
local function left_out(H)                                            -- `without`, and more than one app that is asked for
  local function app(name, uses, without) return { name = name, kit = 1, uses = uses, without = without, setup = function(a) word { name = name .. "_word" }(a) end } end
  local apps = { ["low/words"] = app("low"), ["mid/words"] = app("mid", { "low" }), ["a/words"] = app("a", { "low" }, { "low_word" }), ["b/words"] = app("b", { "mid" }, { "low_word" }) }
  local function told(...) return select(2, load(H, apps, ...)) end
  local why = "a: it leaves out `low_word`, and %s needs that word. The two can't run together."
  is(H, "leaves out a word", told("a"), ""); is(H, "two leave out the same", told("a", "b"), "")
  is(H, "one was asked for before", told("low", "a"), why:format("low")); is(H, "or after", told("a", "low"), why:format("low"))
  is(H, "or has it by another one", told("a", "mid"), why:format("mid"))
end
local PROGRAM = { map = { 0, 1 }, run = function(U) U.kind("Program", false, "", function() end, function() end) end }
local function moments(H)
  local said, apps = {}, {}
  local function say(name, when) return function() said[#said + 1] = name .. " " .. when end end
  for i, name in ipairs { "c", "b", "a" } do                         -- a uses b, b uses c
    apps[name .. "/words"] = { name = name, kit = 1, uses = i > 1 and { ({ "c", "b" })[i - 1] } or nil, setup = function(app)
      for _, when in ipairs { "start", "new", "before step", "after step", "stop" } do app.on(when, say(name, when)) end
      if name == "b" then app.on("after step", function() local x; return x.y end) end
    end }
  end
  local _, why, T = load(H, apps, "a")
  local told, bug = {}, nil
  function T.hear(what, a, b) if what == "problem" then told[#told + 1] = b elseif what == "bug" then bug = bug or a end end
  T.run(PROGRAM)
  T.step(); T.stop(); T.stop()
  is(H, "three apps, each moment in order", why .. table.concat(said, ", "),
    "c start, b start, a start, c new, b new, a new, c before step, b before step, a before step, c after step, b after step, a after step, c stop, b stop, a stop")
  is(H, "a mistake in a moment", table.concat(told, " | "), "Something went wrong in `b` itself. It isn't your mistake.")
  H.check("kit: a mistake in a moment, to who wrote it", tostring(bug):find("^b, `after step`: ") ~= nil, tostring(bug))
  T.step()
  is(H, "nothing goes on after stop", #T.things, 0)
end
-- An app has `app` and nothing else: no file of its words names the runtime or what the runtime keeps on a thing, and a `T` that
-- happens to be there isn't asked for anything
local INSIDES = { "Kind", "Rules", "Never", "Outer", "Gone", "Own", "Then", "Parts", "Lines", "Later" }
local function apps_stay_outside(H)
  local found, files = {}, 0
  for _, path in ipairs(H.files("apps", ".lua")) do if path:find("^apps/[^/]+/words") then
    files = files + 1
    local n = 0
    for l in (H.source(path) .. "\n"):gmatch("(.-)\n") do
      n = n + 1
      local past = l:match("%f[%w_]T%s*[.%[:]")
      for _, field in ipairs(INSIDES) do past = past or l:match("%." .. field .. "%f[^%w_]") end
      if past then found[#found + 1] = ("%s:%d `%s`"):format(path, n, past) end
    end
  end end
  H.check("kit: no app reaches past `app`", #found == 0 and files > 15, files .. " files, " .. table.concat(found, ", "))
  local asked = {}
  T = setmetatable({}, { __index = function(_, k) asked[#asked + 1] = tostring(k) end, __newindex = function(_, k) asked[#asked + 1] = tostring(k) end })
  for _, name in ipairs(H.apps()) do H.vocabulary(name) end
  T = nil
  is(H, "no app asks for a T", table.concat(asked, " "), "")
end
return { app = app, small = { games = { with_part = WITH_PART }, [me] = small }, main = function(H)
  runs(H)
  for _, c in ipairs(TOLD) do c[1] = "kit, before it runs: " .. c[1]:gsub("^kit, before it runs: ", "") end
  H.planted(me, TOLD)
  slips(H); makers(H); first_kinds(H); brings_and_gives(H); loading(H); another_field(H); calls(H); left_out(H); moments(H); apps_stay_outside(H)
end }
