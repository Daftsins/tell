-- lua5.4 apps/window/tests/fresh/check.lua <task> <program> [came-out]     from the top folder: is every fact of round 1 a yes?
-- Tools are played by run.lua. Games are played by player.lua itself, as the window does it, and the facts are looked for in the
-- pictures it sends: every thing and every text counts, whatever it is called in the program. [came-out]: a file for the second
-- judge, who sees what came out and not the program.
local number, path, to = tonumber(arg[1]), arg[2], arg[3]
local came, facts = {}, {}
local function note(s) came[#came + 1] = s end
local function fact(n, ok, why) facts[n] = facts[n] or { ok = true }; if not ok then facts[n].ok = false; facts[n].why = facts[n].why or why end end

-- ---------------------------------------------------------------- tools
local LUA = arg[-1]
local function tool(answers, seconds)                                -- what it asks and what it prints
  local p = io.popen(("'%s' run.lua '%s' %d --app window --answers '%s' 2>&1"):format(LUA, path, seconds, answers))
  local asks, prints = {}, {}
  note("typed, one after the other: " .. answers:gsub("|", " | "))
  for l in p:lines() do
    note("  " .. l)
    local text = l:match("^ *[%d.]+  (.*)$")
    if not text then fact(0, false, l)                               -- a mistake or a problem
    elseif text:find("^asks: ") then asks[#asks + 1] = text:sub(7)
    elseif not text:find("^screen: ") then prints[#prints + 1] = text end
  end
  p:close()
  return asks, prints, table.concat(prints, "\n")
end
local function holds(prints, want) for _, l in ipairs(prints) do if l == want then return true end end return false end

-- ---------------------------------------------------------------- games
local COLORS = { ["1 0.25 0.3"] = "red", ["1 0.6 0.2"] = "orange", ["1 0.85 0.25"] = "yellow", ["0.3 0.85 0.45"] = "green", ["0.3 0.55 1"] = "blue",
  ["0.65 0.4 1"] = "purple", ["1 0.5 0.75"] = "pink", ["1 1 1"] = "white", ["0.5 0.5 0.55"] = "gray", ["0 0 0"] = "black", ["0.55 0.35 0.2"] = "brown" }
local function parse(lines)
  local pic = { things = {}, texts = {}, printed = {}, told = {} }
  local function text(s, x, y, how) if s ~= "" then pic.texts[#pic.texts + 1] = { text = s, x = x, y = y, how = how } end end
  for _, l in ipairs(lines) do
    local kind, rest = l:match("^(%a+) ?(.*)$")
    if kind == "back" then pic.back = COLORS[rest] or rest
    elseif kind == "thing" then
      local shape, x, y, size, _, r, g, b, s = rest:match("^(%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (.*)$")
      local t = { shape = shape, x = tonumber(x), y = tonumber(y), size = tonumber(size), color = COLORS[r .. " " .. g .. " " .. b], text = s }
      pic.things[#pic.things + 1] = t; text(s, t.x, t.y, "on a thing")
    elseif kind == "show" then text(rest, 10, 10, "top left")
    elseif kind == "say" then
      local x, y, s = rest:match("^(%S+) (%S+) (.*)$")
      text(s, tonumber(x) or 400, tonumber(y) or 580, x == "-" and "at the bottom" or "by a thing")
    elseif kind == "print" then pic.printed[#pic.printed + 1] = rest; note("    printed below the screen: " .. rest)
    elseif kind == "mistake" or kind == "problem" then fact(0, false, l) note("    " .. l) end
  end
  return pic
end
local function look(pic)                                             -- a picture in words
  local r = { "screen " .. tostring(pic.back) }
  for _, t in ipairs(pic.things) do
    r[#r + 1] = ("%s %s, size %.4g, at %.4g %.4g%s"):format(tostring(t.color), t.shape, t.size, t.x, t.y, t.text ~= "" and ', "' .. t.text .. '" on it' or "")
  end
  for _, t in ipairs(pic.texts) do if t.how ~= "on a thing" then r[#r + 1] = ('"%s" %s'):format(t.text, t.how) end end
  return table.concat(r, " | ")
end
local function same_but_moved(a, b)                                  -- for what the second judge gets: is only a place or a size another one?
  if not a or #a.things ~= #b.things or #a.texts ~= #b.texts or a.back ~= b.back then return false end
  for i, t in ipairs(b.things) do local o = a.things[i]; if o.color ~= t.color or o.shape ~= t.shape or o.text ~= t.text then return false end end
  for i, t in ipairs(b.texts) do if a.texts[i].text ~= t.text then return false end end
  return true
end
-- plays: act(now, pic, api) is asked before each frame, with the last picture (none before the first). Gives all pictures; pics[i] is frame i
local function game(seconds, act, every, seed)
  local pics, out, frame, last = {}, {}, 0, nil
  local send, held = {}, {}
  local api = {}
  function api.press(key) send[#send + 1] = "down " .. key; send[#send + 1] = "up " .. key; note(("%6.2f  -- %s is pressed"):format(frame / 60, key)) end
  function api.hold(key, yes) if (held[key] or false) ~= yes then held[key] = yes; send[#send + 1] = (yes and "down " or "up ") .. key; note(("%6.2f  -- %s goes %s"):format(frame / 60, key, yes and "down" or "up")) end end
  function api.click(x, y) send[#send + 1] = ("click %g %g"):format(x, y); note(("%6.2f  -- a click at %g %g"):format(frame / 60, x, y)) end
  local queue, step = {}, false
  local function line()                                              -- what the player reads next
    if #queue > 0 then return table.remove(queue, 1) end
    if frame > 0 then
      local lines = {}
      for l in table.concat(out):gmatch("(.-)\n") do lines[#lines + 1] = l end
      out = {}
      local pic = parse(lines); pic.now = frame / 60; pics[frame] = pic
      if not same_but_moved(last, pic) or frame % math.floor(every * 60) == 0 then note(("%6.2f  %s"):format(pic.now, look(pic))) end
      last = pic
    end
    if frame >= seconds * 60 then return nil end
    send = {}; act(frame / 60, last, api); queue = send
    queue[#queue + 1] = "step 1"; frame = frame + 1
    return table.remove(queue, 1)
  end
  local real_in, real_out, real_print, real_arg = io.stdin, io.stdout, print, arg
  io.stdin = { lines = function() return line end }
  io.stdout = { setvbuf = function() end, flush = function() end, write = function(_, ...) for _, s in ipairs { ... } do out[#out + 1] = tostring(s) end end }
  math.randomseed(seed or 1); arg = { [0] = "player.lua", ".", path, "window" }
  note(("a game, played for %g s%s"):format(seconds, seed and ", chance " .. seed or ""))
  dofile("player.lua")
  io.stdin, io.stdout, print, arg = real_in, real_out, real_print, real_arg
  return pics
end
local function plan(list)                                            -- { key or {x, y}, at } -> act
  local done = {}
  return function(now, _, api)
    for i, p in ipairs(list) do
      if not done[i] and now >= p[2] - 1e-6 then
        done[i] = true
        if type(p[1]) == "table" then api.click(p[1][1], p[1][2]) else api.press(p[1]) end
      end
    end
  end
end
local function holding(list) return function(now, _, api) for _, h in ipairs(list) do api.hold(h[1], now >= h[2] - 1e-6 and now < h[3] - 1e-6) end end end
local function near(a, b, by) return math.abs(a - b) <= (by or 1e-3) end
local function thing(pic, test) for _, t in ipairs(pic.things) do if test(t) then return t end end end
local function seen(pic, text, where)                                -- on the screen, or printed in that frame
  for _, t in ipairs(pic.texts) do if t.text:find(text, 1, true) and (not where or where(t)) then return true end end
  if not where then for _, p in ipairs(pic.printed) do if p:find(text, 1, true) then return true end end end
  return false
end
local function first(pics, test) for i, p in ipairs(pics) do if test(p) then return i end end end
local function f(seconds) return math.floor(seconds * 60 + 0.5) end   -- the frame at that time

local check = {}
check[1] = function()
  local asks, prints = tool("Tom|York", 3)
  fact(1, #asks == 2 and asks[1] == "What is your name?" and asks[2] == "What town do you live in?", table.concat(asks, " / "))
  fact(2, #prints == 1 and prints[1] == "Hello Tom from York!", table.concat(prints, " / "))
end
check[2] = function()
  local _, a, all = tool("An apple is red", 2); fact(1, holds(a, "Vowels: 5"), all)
  local _, b, more = tool("OUR Blue Igloo", 2); fact(2, holds(b, "Vowels: 7"), more)
end
check[3] = function()
  local asks, a, all = tool("2.50|4.25|0", 5); fact(1, table.concat(asks, "/") == ("Next price?/"):rep(3):sub(1, -2), #asks); fact(2, holds(a, "Total: 6.75"), all)
  local again, b, more = tool("1.50|3|0.75|2.25|0", 5); fact(1, table.concat(again, "/") == ("Next price?/"):rep(5):sub(1, -2), #again); fact(3, holds(b, "Total: 7.50"), more)
end
check[4] = function()
  for i, c in ipairs { { "abc", "Too short" }, { "elephants", "Add a digit" }, { "elephant5", "Good password" } } do local _, _, all = tool(c[1], 2); fact(i, all == c[2], all) end
end
check[5] = function()
  local KEYS = { { "up", 0.5, 2, 0, -1 }, { "down", 2.5, 5, 0, 1 }, { "left", 5.5, 8, -1, 0 }, { "right", 8.5, 12, 1, 0 } }
  local pics = game(13, holding(KEYS), 0.1)
  local function blue(p) return thing(p, function(t) return t.color == "blue" and t.shape == "square" end) end
  local s = blue(pics[1]); fact(1, s and s.size == 40 and near(s.x, 400) and near(s.y, 300), look(pics[1]))
  if not s then return end
  local got
  for i, p in ipairs(pics) do
    local b, before = blue(p), blue(pics[i - 1] or p)
    if not b then fact(3, false, "it is gone") return end
    local r = b.size / 2
    fact(3, b.x - r >= -1e-3 and b.x + r <= 800.001 and b.y - r >= -1e-3 and b.y + r <= 600.001, look(p))
    if b.x + r >= 799.999 then got = got or i end
    for _, k in ipairs(KEYS) do
      if i > f(k[2]) + 2 and i <= f(k[3]) - 1 then                   -- the first two frames and the last: when a key counts
        local far = k[4] > 0 and 800 - before.x - r or k[4] < 0 and before.x - r or k[5] > 0 and 600 - before.y - r or before.y - r
        local go = math.min(5, far)
        fact(2, near(b.x - before.x, k[4] * go) and near(b.y - before.y, k[5] * go), ("%s at %.2f s: from %g %g to %g %g"):format(k[1], p.now, before.x, before.y, b.x, b.y))
      end
    end
  end
  local said = first(pics, function(p) return seen(p, "You made it!") end)
  local top = first(pics, function(p) return seen(p, "You made it!", function(t) return t.y <= 150 end) end)
  fact(4, got and said and top and said >= got and top <= got + 6, ("at the edge in frame %s, seen in frame %s, at the top in frame %s"):format(tostring(got), tostring(said), tostring(top)))
end
check[6] = function()
  local HIGH = { 140, 300, 460 }
  local function blue(p) return thing(p, function(t) return t.color == "blue" and t.shape == "square" end) end
  local function reds(p) local r = {} for _, t in ipairs(p.things) do if t.color == "red" and t.shape == "square" then r[#r + 1] = t end end return r end
  local function row(p, y) for _, t in ipairs(reds(p)) do if near(t.y, y) then return t end end end
  local function touch(p) local b = blue(p); for _, t in ipairs(reds(p)) do if b and math.abs(t.x - b.x) < (t.size + b.size) / 2 and math.abs(t.y - b.y) < (t.size + b.size) / 2 then return true end end end
  local a = game(30, plan { { "up", 0.5 }, { "up", 0.8 }, { "up", 1.1 } }, 0.2)
  local s = blue(a[1]); fact(1, s and near(s.x, 400) and near(s.y, 580), look(a[1]))
  if not s then return end
  local _, n = nil, #reds(a[1]); fact(2, n == 3, n .. " red squares")
  for _, y in ipairs(HIGH) do
    local far, back, last = false, false, nil
    for _, p in ipairs(a) do
      local t = row(p, y)
      if t then
        if last and t.x < last - 200 then back = true elseif last and t.x < last - 1e-3 then fact(2, false, "it went back a little") end
        if t.x >= 700 then far = true end
        last = t.x
      end
    end
    fact(2, far and back, ("the one at %d: got to the right %s, came again %s"):format(y, tostring(far), tostring(back)))
  end
  local met = first(a, touch)
  local home = met and first(a, function(p) return p.now >= a[met].now and near(blue(p).x, 400) and near(blue(p).y, 580) end)
  local hits = first(a, function(p) return p.now > 1.3 and near(blue(p).y, 580) end)      -- the frame of the touch may already show it back at its start
  fact(1, near(blue(a[f(0.7)]).y, 540) and near(blue(a[f(1)]).y, 500), "after two presses it is at " .. blue(a[f(1)]).y)
  fact(3, hits and (not met or home and home <= met + 2), ("touched in frame %s, back in %s"):format(tostring(met), tostring(home or hits)))
  local pressed, arrived = -1, nil
  local b = game(60, function(now, p, api)
    if not p or arrived then return end
    local me = blue(p)
    if near(me.y, 20) then arrived = true return end
    if now < 0.5 or now < pressed + 0.2 then return end
    for _, t in ipairs(reds(p)) do if math.abs(t.x - 400) < 200 and (math.abs(t.y - (me.y - 40)) < 40 or math.abs(t.y - me.y) < 40) then return end end
    pressed = now; api.press("up")
  end, 0.2)
  local top, safe = first(b, function(p) return near(blue(p).y, 20) end), first(b, function(p) return seen(p, "Safe!") end)
  fact(4, top and safe and safe >= top and safe <= top + 6, ("at the top in frame %s, seen in frame %s"):format(tostring(top), tostring(safe)))
end
check[7] = function()
  local times = {}
  for seed = 1, 3 do
    local a = game(7, plan { { "space", 5.5 } }, 1, seed)
    fact(1, a[1].back == "red" and seen(a[1], "Wait..."), look(a[1]))
    local green = first(a, function(p) return p.back == "green" end)
    fact(2, green and green >= 119 and green <= 301, "green in frame " .. tostring(green)); times[seed] = green
    local want, got = green and (f(5.5) + 1 - green) / 60 * 1000, nil
    for i = f(5.5), f(5.5) + 6 do
      for _, t in ipairs(a[i].texts) do got = got or t.text:match("^%D*(%d+) ?ms") end
      for _, t in ipairs(a[i].printed) do got = got or t:match("^%D*(%d+) ?ms") end
    end
    fact(3, want and got and math.abs(tonumber(got) - want) <= 34, ("it says %s, and it was %s"):format(tostring(got), tostring(want)))
    local b = game(2, plan { { "space", 1 } }, 1, seed)
    local early = first(b, function(p) return seen(p, "Too early!") end)
    fact(4, early and early >= f(1) and early <= f(1) + 6, "seen in frame " .. tostring(early))
  end
  fact(2, not (times[1] == times[2] and times[2] == times[3]), "always the same time")
end
check[8] = function()
  local X, prizes = { 200, 400, 600 }, {}
  for seed = 1, 6 do                                                 -- put right after round 1: Lua 5.4 rolls 2 and 2 with 1, with 2 and with 3 (see results.md)
    local p = game(17, plan { { { 200, 300 }, 0.5 }, { { 400, 300 }, 3 }, { { 600, 300 }, 5.5 }, { "r", 8 }, { { 200, 300 }, 9 }, { { 400, 300 }, 11.5 }, { { 600, 300 }, 14 } }, 3, seed)
    local function at(pic, x) return thing(pic, function(t) return t.shape == "square" and near(t.x, x) and near(t.y, 300) end) end
    for i, x in ipairs(X) do
      local s = at(p[1], x); fact(1, s and s.color == "gray" and s.size == 100, look(p[1]))
      local again = at(p[f(8.5)], x); fact(3, again and again.color == "gray", look(p[f(8.5)]))
    end
    for round, times in ipairs { { 0.5, 3, 5.5 }, { 9, 11.5, 14 } } do
      local greens = 0
      for i, t in ipairs(times) do
        local pic = p[f(t) + 6]
        local s = at(pic, X[i])
        local won = s and s.color == "green"
        if won then greens = greens + 1; prizes[#prizes + 1] = i end
        fact(round == 1 and 2 or 3, s and (won and seen(pic, "Found it!") or s.color == "red" and seen(pic, "Empty")), look(pic))
      end
      fact(round == 1 and 2 or 3, greens == 1, greens .. " turn green")
    end
  end
  local other = false for _, x in ipairs(prizes) do other = other or x ~= prizes[1] end
  fact(4, other, "always the same square")
end
check[9] = function()
  for _, c in ipairs { { "2024", 1, "leap year" }, { "2000", 1, "leap year" }, { "2023", 2, "not a leap year" }, { "1900", 2, "not a leap year" } } do local _, _, all = tool(c[1], 2); fact(c[2], all == c[3], c[1] .. ": " .. all) end
end
check[10] = function()
  local _, a, all = tool("5|4", 3); fact(1, holds(a, "Area: 20") and holds(a, "Around: 18"), all)
  local _, b, more = tool("3.5|2", 3); fact(2, holds(b, "Area: 7") and holds(b, "Around: 11"), more)
end
check[11] = function()
  local asks, _, all = tool("Zoe|Ben|Mia|Adam|Lily", 5); fact(1, #asks == 5, #asks); fact(2, all == "1. Adam\n2. Ben\n3. Lily\n4. Mia\n5. Zoe", all)
  local again, _, more = tool("Tom|Tim|Ann|Sue|Eva", 5); fact(1, #again == 5, #again); fact(3, more == "1. Ann\n2. Eva\n3. Sue\n4. Tim\n5. Tom", more)
end
check[12] = function()
  local _, a, all = tool("250|6|2", 4); fact(1, holds(a, "Fuel cost: 30.00"), all)
  local _, b, more = tool("120|5.5|1.8", 4); fact(2, holds(b, "Fuel cost: 11.88"), more)
end
check[13] = function()
  local press = { { "space", 0.5 }, { "space", 0.7 }, { "space", 0.9 }, { "space", 1.1 }, { "space", 1.3 } }
  for i = 0, 120 do press[#press + 1] = { "space", 8 + i / 10 } end
  local p = game(21, plan(press), 0.1)
  local function ball(pic) return thing(pic, function(t) return t.shape == "circle" and t.color == "purple" end) end
  local s = ball(p[1]); fact(1, s and near(s.size, 20) and near(s.x, 400) and near(s.y, 300), look(p[1]))
  if not s then return end
  for _, t in ipairs { 0.5, 0.7, 0.9, 1.1, 1.3 } do
    local by = ball(p[f(t) + 3]).size - ball(p[f(t)]).size
    fact(2, by <= 6.001 and by >= 6 - 5.001, ("a press makes it %g wider"):format(by))      -- it may shrink in these 3 frames, by half a second's worth at most
  end
  local a, b = ball(p[f(1.5)]).size / 2, ball(p[f(2.5)]).size / 2
  local at = { ball(p[f(1.5)]).size / 2, ball(p[f(3.5)]).size / 2 }
  fact(3, near(math.max(at[1] - 10, 10), at[2], 5.001) and b < a, ("radius %g, a second later %g, two seconds later %g"):format(a, b, at[2]))
  fact(3, near(ball(p[f(7.9)]).size, 20), "before the next presses it is " .. ball(p[f(7.9)]).size)
  local big, pop
  for i, pic in ipairs(p) do
    local c = ball(pic)
    if c then fact(3, c.size >= 19.999, ("it is %g at %.2f s"):format(c.size, pic.now)); if c.size >= 399.999 then big = big or i end end
    if seen(pic, "POP!") then pop = pop or i end
  end
  fact(4, pop and (not big or pop >= big and pop <= big + 6), ("200 in frame %s, POP! in frame %s"):format(tostring(big), tostring(pop)))
  if pop then
    local before = ball(p[pop - 1]); fact(4, before and before.size >= 400 - 6.5, "POP! comes at " .. (before and before.size / 2 or "?"))
    local last = ball(p[pop])
    for i = pop + 1, #p do local c = ball(p[i]); if c and last and c.size > last.size + 1e-3 then fact(4, false, "it still grows after POP!") end last = c end
  end
end
check[14] = function()
  for seed = 1, 3 do
    local function letter(p) for _, t in ipairs(p.texts) do if t.text:find("^%u$") and math.abs(t.x - 400) <= 100 and math.abs(t.y - 300) <= 100 then return t.text end end end
    local shown, done = {}, {}
    local p = game(22, function(now, pic, api)
      for t = 1, 6 do if not done[t] and now >= t then done[t] = true; local l = letter(pic); shown[#shown + 1] = l; if l then api.press(l:lower()) end end end
      if not done[8] and now >= 8 then done[8] = true; local l = letter(pic); if l then api.press(l == "Z" and "a" or string.char(l:lower():byte() + 1)) end end
    end, 2, seed)
    fact(1, letter(p[1]), look(p[1]))
    local other = false for _, l in ipairs(shown) do other = other or l ~= shown[1] end
    fact(2, #shown == 6 and other, table.concat(shown, " "))
    local up = first(p, function(pic) return seen(pic, "Time is up") end)
    fact(3, up and math.abs(up - f(20)) <= 6, "Time is up in frame " .. tostring(up))
    if up then
      local pic = p[math.min(up + 6, #p)]
      local score = false for _, t in ipairs(pic.texts) do if t.text:find("%f[%d]6%f[%D]") then score = true end end
      for i = up, #p do for _, t in ipairs(p[i].printed) do if t:find("%f[%d]6%f[%D]") then score = true end end end
      fact(3, score and not letter(pic), look(pic))
    end
  end
end
check[15] = function()
  local X, Y = { 290, 400, 510 }, { 190, 300, 410 }
  local spots, list = {}, { { { 290, 190 }, 0.5 }, { { 290, 190 }, 1 } }
  for _, y in ipairs(Y) do for _, x in ipairs(X) do spots[#spots + 1] = { x, y }; list[#list + 1] = { { x, y }, 1.5 + 0.3 * (#spots - 1) } end end
  local p = game(5, plan(list), 1)
  local function at(pic, s) return thing(pic, function(t) return t.shape == "square" and t.size == 100 and near(t.x, s[1]) and near(t.y, s[2]) end) end
  fact(1, p[1].back == "gray", look(p[1]))
  local want = {}
  local function all(pic, n) for i, s in ipairs(spots) do local t = at(pic, s); fact(n, t and t.color == (want[i] and "yellow" or "black"), look(pic)) end end
  all(p[1], 1)
  for _, c in ipairs(list) do
    for i, s in ipairs(spots) do if s[1] == c[1][1] and s[2] == c[1][2] then want[i] = not want[i] end end
    all(p[f(c[2]) + 5], 2)
  end
  local last = f(list[#list][2])
  local lit = first(p, function(pic) return seen(pic, "Lights on!") end)
  local below = first(p, function(pic) return seen(pic, "Lights on!", function(t) return t.y > 460 end) end)
  fact(3, lit and below and lit > last - 1 and below <= last + 7, ("seen in frame %s, below the grid in %s, and the last click is in %d"):format(tostring(lit), tostring(below), last))
end
check[16] = function()
  local function low(p) local b for _, t in ipairs(p.things) do if t.text == "" and (not b or t.size < b.size) then b = t end end return b end      -- the lander: the smallest without a text
  local a = game(6, function() end, 0.1)
  local s = low(a[1]); fact(1, s and s.y - 50 >= -1e-3 and s.y - 50 <= 0.151, look(a[1]))      -- put right after round 1: the first picture is a frame after the start, and falling has begun
  if not s then return end
  -- with other things about (a ground), the lander is the one that starts at 50 in the first picture and moves
  local ground = first(a, function(p) return low(p).y >= 549.999 end)
  fact(1, ground and ground >= f(2.2) and ground <= f(2.5), "on the ground in frame " .. tostring(ground))
  for i = 4, (ground or 60) - 2 do
    local v, w = low(a[i]).y - low(a[i - 1]).y, low(a[i + 1]).y - low(a[i]).y
    fact(1, near(w - v, 0.05), ("in frame %d the speed goes from %.3f to %.3f"):format(i, v, w))
  end
  local speed, last = 0, nil
  local b = game(20, function(_, p, api) if p then local y = low(p).y; speed = last and y - last or 0; last = y; if speed > 2 then api.hold("up", true) elseif speed < 1 then api.hold("up", false) end end end, 0.1)
  local c = game(6, holding { { "up", 0.5, 1.5 } }, 0.1)
  local fast, slow, top = low(c[f(0.5)]).y - low(c[f(0.5) - 1]).y, low(c[f(0.75)]).y - low(c[f(0.75) - 1]).y, low(c[f(1.4)]).y - low(c[f(1.4) - 1]).y
  fact(2, slow < fast and top < 0, ("speed %.2f, then %.2f, then %.2f"):format(fast, slow, top))
  local crash, good = first(a, function(p) return seen(p, "Crash") end), first(b, function(p) return seen(p, "Good landing") end)
  local down = first(b, function(p) return low(p).y >= 549.999 end)
  fact(3, crash and ground and crash >= ground - 1 and crash <= ground + 6 and not first(a, function(p) return seen(p, "Good landing") end), "without keys: Crash in frame " .. tostring(crash))
  fact(3, good and down and good >= down - 1 and good <= down + 6 and not first(b, function(p) return seen(p, "Crash") end), ("on the ground in frame %s, Good landing in %s"):format(tostring(down), tostring(good)))
  for _, r in ipairs { { a, ground, 7.1 }, { b, down, 3 } } do
    if r[2] then for i = r[2], #r[1] do local y = low(r[1][i]).y; fact(4, y >= 549.999 and y <= 550 + r[3], "it is at " .. y) end; fact(4, near(low(r[1][#r[1]]).y, low(r[1][math.min(r[2] + 3, #r[1])]).y), "it goes on") else fact(4, false, "never on the ground") end
  end
end

fact(0, true)
local ok, err = pcall(check[number])
if not ok then fact(0, false, "the check itself stopped: " .. tostring(err)) end
if to then local h = assert(io.open(to, "wb")); h:write(table.concat(came, "\n"), "\n"); h:close() end
local r, all = {}, true
for i = 0, 4 do if facts[i] then all = all and facts[i].ok; r[#r + 1] = (i == 0 and "no mistake told" or "fact " .. i) .. ": " .. (facts[i].ok and "yes" or "NO (" .. tostring(facts[i].why) .. ")") end end
print(("%-5s task %d  %s"):format(all and "right" or "MISS", number, table.concat(r, "   ")))
os.exit(all and 0 or 1)
