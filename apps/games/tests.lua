-- what the tests run for the games: every program played, and what its task asked
local function prepare(T, hears)
  T.said = {}
  hears.say = function(_, s) T.said[#T.said+1] = s end
  T.middle = function(t) local half = t.shape.name == "circle" and 0 or 0.5; return t.x + half * t.width, t.y + half * t.height end
  T.press = function(key) T.event("down", key) T.event("up", key) end
  T.click = function(x, y) T.event("click", x, y) T.event("free") end
  T.find = function(...) for _, n in ipairs{...} do for _, t in ipairs(T.things) do if t.Kind.name == n then return t end end end end
  T.pick = function(test) for _, t in ipairs(T.things) do if t ~= T.main and test(t) then return t end end end
  T.saidit = function(p) for _, s in ipairs(T.said) do if s:lower():find(p) then return true end end return T.shown():lower():find(p) ~= nil end
end
local tests = {
 ["1_catch"] = function(T) local seen = T.shown(); T.pass(40); return T.saidit("game over"), "misses until game over; screen: " .. T.shown() end,
 ["2_shooter"] = function(T) local best = seen; local top = T.shown(); local changed
     T.pass(30, function() local p, e = T.find("player","ship"), T.find("enemy"); if p and e then p.x = e.x end; if math.floor(T.now / T.TICK) % 20 == 0 then T.press("space") end; if (T.shown():match("[1-9]0") or tonumber(rawget(T.main,"score") or 0) >= 10) then changed = true end end)
     return changed, "shoot enemies; screen: " .. T.shown() end,
 ["3_pong"] = function(T) local b = T.find("ball"); local out = 0; T.pass(30, function() if b.x < -20 or b.x > 820 or b.y < -20 or b.y > 620 then out = out + 1 end end); local x, y = b.x, b.y; T.pass(0.3); return out == 0 and (b.x ~= x or b.y ~= y), "ball stays in and moves; frames outside " .. out end,
 ["4_boss"] = function(T) local b = T.find("boss"); local red, sp = false, 0; T.pass(1)
     for i = 1, 10 do if not b.Gone then T.click(T.middle(b)) end T.pass(0.2); if i == 6 then red = b.color == T.names.red end; local n = 0 for _, t in ipairs(T.things) do if t.Kind.name:find("spark") then n = n + 1 end end; sp = math.max(sp, n) end
     T.pass(6); local left = 0 for _, t in ipairs(T.things) do if t.Kind.name:find("spark") then left = left + 1 end end
     return red and sp == 8 and left == 0, ("red %s, sparks %d, left %d"):format(tostring(red), sp, left) end,
 ["5_dice"] = function(T) local b = T.find("button","roll_button","roll","dice_button") or T.pick(function(t) return t.text ~= "" end); if not b then return false, "no button" end
     for _ = 1, 3 do T.click(T.middle(b)); T.pass(1.2) end; local txt = T.shown() for _, t in ipairs(T.things) do txt = txt .. " / " .. T.text(t.text) end return txt:match("%d.*%d.*%d.*%d") ~= nil, txt end,
 ["7_quiz"] = function(T) T.pass(1); for _ = 1, 3 do T.press("b"); T.pass(6) end; return T.saidit("[0-3]") and (T.saidit("right") or T.saidit("correct") or T.saidit("yes") or T.saidit("wrong") or T.saidit("no")), "said: " .. table.concat(T.said, " | ") .. "; screen: " .. T.shown() end,
 ["8_simon"] = function(T) T.pass(20); local n = #T.things; local sq = T.pick(function(t) return t.color ~= T.names.white end); if sq then for _ = 1, 10 do T.click(T.middle(sq)); T.pass(3) end end; T.pass(5); return n >= 5 and (#T.said > 0 or T.shown() ~= ""), "said: " .. table.concat(T.said, " | ") .. "; screen: " .. T.shown() end,
}
local MORE = {
  ["examples/clicker"] = { 2, clicks = "400,300@1" },                -- the button is in the middle
  ["examples/coin_rush"] = { 3, keys = "right@0.5-2" },
  ["examples/first"] = { 2, keys = "space@1", clicks = "400,300@1.8" },   -- the jump takes 0.6 s; before it lands the click misses
  ["d/7_timer"] = { 3, clicks = "200,500@0.5" },                     -- where each one put its start button
  ["e/7_timer"] = { 3, clicks = "300,400@0.5" },
}
local small = {
  -- the first `y` is taken as it is by then: it was reached
  anew = 'score = 1\nshow "score {score}"\ncat\n  y = 300\n  show "cat"\n  say "hello"\n  jump 100 1s',
  anew_then = 'score = 1\nm = 2\nshow "score {score}"\ncat\n  y = 300\n  z = m\n  show "cat"\n  say "hello"\n  jump 100 1s',
  sums = "cat\n  size = 2\nx = distance cat", by_chance = "cat\n  size = 2\nmake cat anywhere",
  leftover = 'big = 123456789 * 987654321\nshow "{remainder big 97} {remainder -7 3} {remainder 7 -3} {remainder 5.5 2}"',
  by_zero = 'x = 7\ny = remainder x 0',
  own_x = 'x = 0\nball\n  every 100ms\n    x += 5\n  when x > 400\n    say "there {x}"',
  key_capital = 'letter = "K"\nscore = 0\nwhen key (letter)\n  score += 1',
  own_name = 'cat\n  teach paint circle\n    color = circle\n  paint red\neach (red, blue) up\n  background = up',
  made_center = 'x = "Tom"\ny = 0\nbox\n  size = 10\nmake box\nshow "{x} {y}"',
  move_in_test = 'cat\n  teach go\n    move right 5\n    give x\n  when go > 420\n    say "there"',
  it_after_if = 'cat\n  y = 200\n  speed = 0\n  repeat\n    speed += 1\n    y += speed\n    if touches floor\n      y = it.y - 40\n      speed = 0\nfloor\n  y = 500\n  height = 60\n  width = 800',
  outer_it = 'n = 0\ncat\n  when touches coin\n    if n is 0\n      it.text = "a"\n    if not touches wall\n      it.text = "{it.text}b"\n    if touches bell and n is 0\n      it.text = "c"\n    else if touches coin\n      it.text = "no"\n    it.text = "{it.text}d"\ncoin\n  size = 30\nbell\n  size = 30\nwall\n  x = 700',
  click_and_on = 'n = 0\nm = 0\nshow "{n} {m}"\ncat\n  x = 100\n  when clicked\n    n += 1\ndog\n  x = 380\n  y = 80\n  when clicked\n    m += 1',
  mouse_down = 'dot\n  size = 10\nwhile mouse.down\n  make dot mouse',
  wide_and_high = 'wall\n  width = 20\n  height = 200\n  width += 10\n  when touches coin\n    text = "hit"\ncoin\n  y = 399\nball\n  x = 416\n  size = 50\n  when touches wall\n    text = "hit"',
  screen_size = 'coin\n  x = random 50 (screen.width - 50)\n  y = screen.height - 50\n  text = "{screen.width} x {screen.height}"',
  one_background = 'ball\n  when key space\n    background = red',
  one_screen = 'background = black\nball\n  when key space\n    background = red',
  parts_0 = 'tube\n  x = 800\n  while yes\n    x -= 5\n  top\n    y = 0\n  bottom\n    y = 600\n    x = tube.x + 10\nshow "{tube.x - top.x} {top.y} {bottom.x - top.x} {bottom.y}"',
  parts_1 = 'n = 0\nall = nothing\nrepeat 2\n  n += 1\n  make tube\nshow all\ntube\n  number = n * 100\n  x = number\n  top\n    all += tube.number + x',
  parts_2 = 'n = 0\nrepeat 2\n  n += 1\n  make tube\ncolors = nothing\neach top t\n  colors += t.color\nshow colors\ntube\n  if n is 1\n    top.color = red\n  top\n    y = 0',
  parts_3 = 'tube\n  top\n    y = 0\n  remove\nshow "{tube.count} {top.count}"',
  parts_4 = 'hits = nothing\nbird\n  x = 370\n  y = 0\n  when touches tube\n    hits += x\n    if it is tube\n      hits += "tube"\nfish\n  x = 400\n  y = 300\n  when touches tube\n    hits += "fish"\ntube\n  top\n    x = 400\n    y = 0\nshow hits',
  parts_5 = 'said = 0\ntube\n  teach pop\n    said += 1\n  top\n    y = 0\n    tell tube pop\nshow said',
  parts_6 = 'tube\n  x = 100\n  repeat 2\n    make seed\n  x = 130\n  seed\n    y = 0\nplaces = nothing\neach seed s\n  places += s.x\nshow places',
  parts_7 = 'a\n  x = 10\n  b\n    x = 20\n    c\n      x = 30\na.x = 110\na.b.color = red\nshow "{a.x} {b.x} {c.x} {b.color}"',
  parts_8 = 'tube\n  color = red\n  - top\n    y = 0\nshow "{tube.count}"',
  part_gone = 'tube\n  top\n    remove\n  bottom\n    y = 0\n    tube.top.color = red',
  corner = 'found = nothing\nwall\n  x = 0\n  y = 0\n  width = 100\n  height = 60\n  when touches ball\n    found += "ball"\n  when touches far\n    found += "far"\n  when touches box\n    found += "box"\n  when touches next\n    found += "next"\nball\n  shape = circle\n  x = 119\n  y = 30\nfar\n  shape = circle\n  x = 121\n  y = 30\nbox\n  x = 99\n  y = 59\nnext\n  x = 100\n  y = 0\nshow "{found.1} {found.2}"',
  by_middle = 'cat\n  x = 0\n  y = 0\n  size = 40\n  move ball 95\n  make seed\nball\n  shape = circle\n  x = 115\n  y = 20\nseed\n  size = 10\ngap = 0\neach cat c\n  gap = c.x\nshow "{gap - 30} {ball.x - 20} {seed.x + 5}"',
  no_place = 'cat\n  y = 0\nball\n  shape = circle\nwall\n  width = 100\n  height = 600\nshow "{cat.x} {ball.x} {wall.x} {wall.y}"',
  at_edges = 'found = nothing\na\n  x = 0\n  y = 0\n  when touches edge\n    found += "wrong"\nb\n  x = 761\n  when touches edge\n    found += "out"\nc\n  shape = circle\n  x = 19\n  when touches edge\n    found += "circle"\nshow found',
  names_two = 'found = nothing\ntube\n  top\n    y = 1\ndoor\n  top\n    y = 2\n    inside = top.y + tube.top.y * 10\n  outside = top.y\nshow "{door.top.inside} {door.outside} {tube.top.y} {door.top.y}"',
  names_touch = 'found = nothing\ntube\n  top\n    x = 390\n    y = 0\ndoor\n  top\n    y = 500\nbird\n  x = 400\n  y = 10\n  when touches tube.top\n    found += "tube {it}"\n  when touches door.top\n    found += "door"\nshow found',
  names_deep = 'a\n  b\n    top\n      y = 1\nc\n  b\n    top\n      y = 2\nshow "{a.b.top.y} {c.b.top.y}"',
  own_remove = 'n = 0\nrepeat 3\n  n += 1\n  make tube\nshow "{tube.count} {top.count}"\ntube\n  number = n\n  top\n    y = 5\n    when tube.number is 2\n      remove tube',
  part_gone_it = 'tube\n  top\n    remove\nwait 10ms\neach tube t\n  print t.top.x',
  many_parts = 'cat\n  x = 5\ntube\n  repeat 3\n    make drop\n  drop\n    y = 5\n  remove\nshow "{drop.count}"',
  many_touch = 'found = nothing\nn = 0\ntube\n  repeat 2\n    n += 1\n    make drop\n  drop\n    x = n * 200\n    y = 0\nbird\n  x = 210\n  y = 0\n  when touches tube\n    found += "first"\nfish\n  x = 410\n  y = 0\n  when touches tube\n    found += "second"\nshow found',
  many_told = 'found = nothing\ntube\n  repeat 2\n    make drop\n  drop.size = 7\n  tell drop fall\n  drop\n    teach fall\n      found += size\nshow found',
  part_names = 'found = nothing\ntube\n  top\n    y = 1\ncat\n  top = 3\n  when 1 is 1\n    top += 5\n    found += top\ndog\n  teach top\n    found += "dog"\n  top\nteach grow top\n  found += top\ngrow 5\nbag = 1, 2\neach bag top\n  found += top\nshow "{found.count} {tube.top.y}"',
  hidden_all = 'found = nothing\ncoin\n  x = 300\n  y = 280\n  hidden = yes\n  when touches player\n    found += "touch"\n  when sees player\n    found += "sees"\nplayer\n  x = 300\n  y = 280\nshow "{found} {nearest coin}"',
  nearest_gone = 'cat\n  move (nearest coin) 20\n  text = "ok"\ncoin\n  remove\nshow cat.text',
  one_wheel = 'car\n  wheel\n    size = 5\n  many = wheel.count\ncart\n  repeat 3\n    make wheel\n  many = wheel.count\n  wheel\n    size = 5\nshow "{car.many} {cart.many}"',
  jumps = 'cat\n  x = 100\n  y = 300\n  color = orange\n  when key space\n    jump\n  while key right\n    x += 1\n',
  jump_stops = 'cat\n  x = 100\n  y = 300\n  color = orange\n  while key space\n    jump\n',
  jump_again = 'player\n  while key space\n    jump\n  when key a\n    jump\n    text = "done"',
  number_key = 'n = 1\ncat\n  when key (n)\n    text = "one"',
  fast_tell = 'door\n  open = no\n  knocks = 0\n  teach knock\n    knocks += 1\n  wait 100ms\n  open = yes\nrepeat while door.open is no\n  tell door knock\ndoor.text = "open"',
  rabbits = 'teach rabbits n\n  if n < 3\n    give 1\n  give (rabbits (n - 1)) + (rabbits (n - 2))\ncat\n  n = 0\n  while yes\n    n += 1\nx = rabbits 60\nshow x',
  slow_test = 'teach rabbits n\n  if n < 3\n    give 1\n  give (rabbits (n - 1)) + (rabbits (n - 2))\nwhen (rabbits 60) is 5\n  show "no"\ncat\n  n = 0\n  while yes\n    n += 1',
  chain = 'c = 0\nmake ball\nball\n  c += 1\n  wait 10ms\n  make ball\n  remove',
  each_part = 'car\n  wheel\n    size = 7\n  each wheel\n    it.size = 9\n  many = 0\n  each car c\n    many = c.wheel.count\nshow "{car.wheel.size} {car.many}"',
  told_gone = 'found = nothing\nwizard\n  teach haunt\n    found += "banish"\n    remove ghost\nghost\n  teach haunt\n    found += "boo"\ntell everyone haunt\nshow found',
  told_says = 'door\n  open = no\n  teach unlock\n    say "click"\n    open = yes\n  teach lock\n    open = no\ncat\n  x = 100\n  teach hop\n    move right 50\ntell door unlock\nwas = door.open\ntell door lock\ntell cat hop\nshow "{was} {door.open} {cat.x}"',
  told_row = 'fallen = 0\nn = 0\nrepeat 300\n  n += 1\n  make stone\nstone\n  number = n\n  teach fall\n    fallen += 1\n    each stone s\n      if s.number is number + 1\n        tell s fall\n        stop\neach stone s\n  if s.number is 1\n    tell s fall\nshow fallen',
  all_know = 'teach explode\n  size = 100\n  y -= 50\nbomb\n  size = 20\n  y = 100\ncat\n  y = 90\nteach go\n  remove\ntell everyone explode\nbirds = cat.count + bomb.count\nwas = bomb.y + cat.y\ntell everyone go\nshow "{birds} {was} {bomb.count}"',
  minus = 'a = 9\ntube\n  x = a -3\n  y = a - 3\n  size = a -3 - 1\n  show "{x} {y} {size}"', painted = 'teach paint\n  color = green\nteach both\n  paint\ncat\n  x = 5\n  paint\ndog\n  x = 6\ntell dog both\nteach area\n  width = 5\n  height = 4\n  give width * height\nteach long\n  width = 6\n  give me.width\nshow "{cat.color} {dog.color} {area} {long}"', by_text = 'x = "a"\ny = remainder x 2',
  made_places = 'cat\n  x = 100\n  make box\nbox\n  start = x\n  y = 50\n  show "{start} {x} {y}"',
  made_grid = 'n = 0\nbox\n  n += 1\n  x = 100 * n\n  show "{x}"\nrepeat 3\n  make box',
  made_anywhere = 'box\n  start = x\n  x = -5\n  show "{x > 0} {start is x}"\nmake box anywhere',
}
-- mistakes while it runs: { program, the line and what is told }
local WRONG = {
  { 'x = 0\nshow "{5 / x}"', "line 2: Nothing can be divided by 0." },
  { 'cat\n  word = "a"\n  x = word\n  when touches edge\n    say "hi"', 'line 3: `x` is always a number, and this is the text "a".' },
  { 'cat\n  word = "red"\n  color = word', 'line 3: `color` is always a color, like white, and this is the text "red".' },
  { 'cat\n  way = left\n  color = way', "line 3: `color` is always a color, like white, and this is left." },
  { 'x = distance 5', "line 1: `distance` needs a thing, a spot or a list of things or spots, and this is the number 5. For example: if distance player < 50" },
  { 'remove 5', "line 1: `remove` needs a thing or a list of things, and this is the number 5. For example: remove, or: remove it" },
  { 'move yes', "line 1: `move` can't use yes. It takes: direction, thing, spot, number, time." },
  { 'move 5', "line 1: Move where? For example: move left 5, or: move player" },
  { 'jump "a"', "line 1: `jump` can't use the text \"a\". It takes: number, time." },
  { 'jump 5 6', "line 1: `jump` got two of the same kind: 5 and 6." },
  { 'cat\n  size = 10\neach cat\n  make it', "line 4: `make` needs the name of a thing, and this is cat. For example: make coin" },
  { 'say "you have" 5', 'line 1: `say` takes only one of these: you have and 5. To put a value in it: say "score {score}"' },
  { 'say 2s', 'line 1: Say what? For example: say "hello"' },
  { 'x = root -4', "line 1: -4 is below 0, so it has no root." },
  { 'x = rounded 2.5 left', "line 1: `rounded` can't use left. It takes: number, `down` or `up`." },
  { 'x = rounded 2.5 1.5', "line 1: `rounded` needs a whole number from 0 to 9, and this is the number 1.5. For example: rounded 2.718 2, or: rounded 2.7 down" },
  { 'x = random "a"', 'line 1: `random` needs a number or a list, and this is the text "a". For example: random 1 6' },
  { 'x = sees 5', "line 1: Sees what? For example: while sees player" },
  { 'cat\n  make dog\ndog\n  make cat\nmake cat', "line 2: Each new `dog` brought another, more than 150 deep, so no more of them come. For many of them, use `repeat` or `every`." },
}
for _, color in ipairs { "blue", "red", "pink" } do                   -- what `in_the_air` saves
  for _, name in ipairs { "jumps", "jump_stops" } do small[name .. " " .. color] = small[name]:gsub("orange", color) end
end
small.jumps_wrong = small.jumps .. "print 1 / 0\n"
for i, c in ipairs(WRONG) do small["wrong" .. i] = c[1] end
-- told before it starts: { name, program, message, fix }, as in tests/planted.lua
local ONCE = "This `if` looks only once, right at the start. To do it each time it happens: `when %s`. To do it for as long as it lasts: `while %s`"
local PLANTED = {
  { "games: a number as the background", 'background = 5', "line 1: `background` is always a color, like `black`, and this is the number 5.", why = "Tell can't know which" },
  { "games: a direction as the background", 'background = left', "line 1: `background` is always a color, like `black`, and `left` is something else.", why = "Tell can't know which" },
  { "games: a text as height", 'cat\n  height = "tall"', "line 2: `height` is always a number, and this is the text \"tall\".", why = "it is told what it is" },
  { "games: random of three", 'x = random 1 5 9\nshow x', "line 1: `random` takes up to 2 values, and this line gives it 3. To pick one of several, put them in a list: `bag = 2, 5, 9`, then `random bag`", why = "it can't know that a list is meant, but the way is in it" },
  { "games: nothing like it after screen", 'cat\n  x = screen.getsize', "line 2: `screen` has no `getsize`. There is `screen.height`, `screen.width`.", why = "it can't know which" },
  { "games: size 3, 5", 'tube\n  size 3, 5', "line 2: `size` is one number, and this line gives it 2. Write two lines: `width = 3` and `height = 5`", fix = { "width = 3\nheight = 5" } },
  { "games: size 3 5", 'tube\n  size 3 5', "line 2: `size` is one number, and this line gives it 2. Write two lines: `width = 3` and `height = 5`", fix = { "width = 3\nheight = 5" } },
  { "games: size = 3, 5", 'tube\n  size = 3, 5', "line 2: `size` is one number, and this line gives it 2. Write two lines: `width = 3` and `height = 5`", fix = { "width = 3\nheight = 5" } },
  { "games: size = 3x5", 'tube\n  size = 3x5', "line 2: `size` is one number, and this line gives it 2. Write two lines: `width = 3` and `height = 5`", fix = { "width = 3\nheight = 5" } },
  { "games: size = 3 x 5", 'tube\n  size = 3 x 5', "line 2: `size` is one number, and this line gives it 2. Write two lines: `width = 3` and `height = 5`", fix = { "width = 3\nheight = 5" } },
  { "games: size of another", 'tube\n  color = green\ntube.size = 3, 5', "line 3: `size` is one number, and this line gives it 2. Write two lines: `tube.width = 3` and `tube.height = 5`", fix = { "tube.width = 3\ntube.height = 5" } },
  { "games: two for x", 'tube\n  x = 3, 5', "line 2: `x` is one number, and this line gives it 2.", why = "it can't know which" },
  { "games: three for size", 'tube\n  size = 3, 5, 7', "line 2: `size` is one number, and this line gives it 3.", why = "it can't know which" },
  { "games: two colors", 'tube\n  color = red, blue', "line 2: `color` is one color, and this line gives it 2.", why = "it can't know which" },
  { "games: teach where a thing is meant", 'teach tube\n  color = green\n  x = 700\n  while yes\n    x -= 5\nevery 3s\n  tube', "remark line 1: The program itself does `tube`, and the program isn't a thing, so `color` changes nothing. To bring a thing: write `tube` here, without `teach`, and `make tube` on line 7.", why = "it takes two lines" },
  { "games: a word in a word that nobody's thing does", 'teach paint\n  color = green\nteach both\n  paint\nboth', "remark line 1: The program itself does `paint`, and the program isn't a thing, so `color` changes nothing. To bring a thing: write `paint` here, without `teach`, and `make paint` on line 4.", why = "it takes two lines" },
  { "games: a thing that isn't made", 'every 3s\n  tube\ntube\n  color = green', "line 2: `tube` is a thing, so it does nothing here. To bring one, write `make tube`. If it's something to do, write `teach tube` on line 3.", why = "it may be either" },
  { "games: make a taught word", 'teach tube\n  color = green\nevery 3s\n  make tube', "line 4: `tube` is taught on line 1, so it's something to do. If it's a thing, leave out `teach` there.", why = "the line to change is another one" },
  { "games: touches a taught word", 'teach tube\n  color = green\ncat\n  when touches tube\n    remove', "line 4: `tube` is taught on line 1, so it's something to do. If it's a thing, leave out `teach` there.", why = "the line to change is another one" },
  { "games: the value of a taught word", 'teach tube\n  color = green\nprint tube.x', "line 3: `tube` is taught on line 1, so it's something to do. If it's a thing, leave out `teach` there.", why = "the line to change is another one" },
  { "games: a value for a taught word", 'teach tube\n  color = green\ntube.x = 5', "line 3: `tube` is taught on line 1, so it's something to do. If it's a thing, leave out `teach` there.", why = "the line to change is another one" },
  { "games: a thing in every", 'every 3s\n  tube\n    color = green', "line 2: If `tube` is a thing, it goes to the left edge with its lines, or straight into another thing. To bring one from here, write `make tube` on this line.", why = "many lines move" },
  { "games: a value of the thing around it", 'tube\n  speed = 5\n  top\n    while yes\n      x -= speed', "line 5: `speed` belongs to `tube`: `x -= tube.speed`", fix = { "x -= tube.speed" } },
  { "games: two parts with one name", 'tube\n  top\n    y = 0\ndoor\n  top\n    y = 0\nprint top.y', "line 7: There are 2 things called `top`. Say whose: `tube.top` or `door.top`", why = "Tell can't know which" },
  { "games: the same part twice", 'tube\n  top\n    y = 0\n  top\n    y = 0', "line 4: There are two `top`. Put their lines together.", why = "it takes many lines" },
  { "games: a slip of repeat in a thing", 'cat\n  repaet\n    y = 5', "remark line 2: `repaet` is a thing here. Did you mean `repeat`?", why = "the right name is in it" },
  { 'games: when space', 'cat\n  when space\n    jump', 'line 2: First `key`, then which one: `when key space`', fix = { 'when key space' } },
  { 'games: hits', 'cat\n  when hits dog\n    remove\ndog\n  x = 5', 'line 2: There is no `hits` here. Write `touches`, like: `when touches coin`', why = 'Tell can\'t know which' },
  { 'games: click', 'cat\n  when click\n    remove', 'line 2: There is no `click` here. Write `clicked`, like: `when clicked`', why = 'Tell can\'t know which' },
  { 'games: lightblue', 'cat\n  color = lightblue', 'line 2: There is no `lightblue` here. `color` is always a color: `black`, `blue`, `brown`, `gray`, `green`, `orange`, `pink`, `purple`, `red`, `white`, `yellow`.', why = 'Tell can\'t know which' },
  { 'games: a shape there is not', 'cat\n  shape = rectangle', 'line 2: There is no `rectangle` here. `shape` is always a shape: `circle`, `square`, `triangle`.', why = 'Tell can\'t know which' },
  { 'games: yes or no', 'cat\n  hidden = maybe', 'line 2: There is no `maybe` here. `hidden` is always `yes` or `no`.', why = 'Tell can\'t know which' },
  { 'games: a speed without a value', 'cat\n  y -= speed', 'line 2: There is no `speed` here. `y` is always a number, so give `speed` one first, like: `speed = 5`', why = 'Tell can\'t know which' },
  { 'games: speed 5', 'cat\n  speed 5\n  x += speed', 'line 2: There is no word `speed`. To give a value, write `speed = 5`', fix = { 'speed = 5' } },
  { 'games: a new name and a number', 'cat\n  lives 5', 'line 2: There is no word `lives`. To give a value, write `lives = 5`', fix = { 'lives = 5' } },
  { 'games: visible', 'cat\n  visible = no', 'remark line 2: `visible` changes nothing here. To hide it: `hidden = yes`', why = 'Tell can\'t know which' },
  { 'games: hidden alone', 'cat\n  hidden', 'line 2: `hidden` is a value. To change it: `hidden = yes`', why = 'Tell can\'t know which' },
  { 'games: destroy', 'cat\n  destroy', 'line 2: There is no word `destroy`. Write `remove`.', why = 'Tell can\'t know which' },
  { 'games: make 5 cat', 'make 5 cat\ncat\n  x = 5', 'line 1: For 5 of them: `repeat 5`, and under it, moved in, `make cat`.', why = 'Tell can\'t know which' },
  { 'games: tell to', 'tell cat to jump\ncat\n  x = 5', 'line 1: No `to` needed: `tell cat jump`', fix = { 'tell cat jump' } },
  { 'games: me.jump', 'cat\n  me.jump', 'line 2: What a thing does itself goes without `me`: `jump`', fix = { 'jump' } },
  { 'games: 5 dt', 'cat\n  while yes\n    x += 5 dt', 'line 3: To multiply, write `*`: `x += 5 * dt`', fix = { 'x += 5 * dt' } },
  { 'games: the screen has a size', 'print screen.width\nscreen.width = 500', 'line 2: `screen` can\'t be changed, only read.', why = 'Tell can\'t know which' },
  { 'games: screen alone', 'cat\n  when x > screen\n    x = 0', 'line 2: Which part of `screen`? There is `screen.height`, `screen.width`.', why = 'Tell can\'t know which' },
  { 'games: clicked cat', 'cat\n  when clicked cat\n    remove', 'line 2: Tell can\'t tell what `cat` belongs to here. `when clicked` stands with the lines of the thing that is clicked.', why = 'Tell can\'t know which' },
  { 'games: random with a comma', 'x = random 1, 6\nprint x', 'remark line 1: No commas needed: `x = random 1 6`', fix = { 'x = random 1 6' } },
  { 'games: wait alone', 'wait', 'line 1: Something is missing after `wait`. For example: `wait 2s`', why = 'Tell can\'t know which' },
  { 'games: if a not 5', 'a = 5\nif a not 5\n  print 1', 'line 2: To compare, write `is not`: `if a is not 5`', fix = { 'if a is not 5' } },
  { 'games: a print of hello', 'print hello', 'line 1: There is no `hello` here. If it\'s text, it needs quotes: `print "hello"`', fix = { 'print "hello"' } },
  { 'games: two dots', 'score = 0\nprint "score " .. score', 'line 2: `..` isn\'t Tell. To put a value in a text: "score {score}".', why = 'Tell can\'t know which' },
  { 'games: input', 'name = input "Name?"\nprint name', 'line 1: There is no `input` here. Write `ask`, like: `name = ask "Who are you?"`', why = 'Tell can\'t know which' },
  { 'games: move to a place', 'cat\n  move to 100 200', 'line 2: To put it somewhere: `x = 100` and `y = 200`. To move there bit by bit, make a thing there and `move` to it.', why = 'Tell can\'t know which' },
  { 'games: write to', 'write "hello" to "a.txt"', 'line 1: The name of the file comes first: `write "a.txt" "hello"`', fix = { 'write "a.txt" "hello"' } },
  { 'games: random 1-6', 'x = random 1-6\nprint x', 'remark line 1: Write both numbers with a space: `x = random 1 6`', fix = { 'x = random 1 6' } },
  { 'games: counting what was kept', 'n = load "visits"\nn += 1\nprint n', 'remark line 1: There may be nothing there the first time. To count, say what it starts with: `n = load "visits" 0`. For a list: `n = load "visits" nothing`', why = 'Tell can\'t know which' },
  { 'games: a name for a price without a start', 'price."apple" = 5\nprint price', 'line 1: There is no `price` here. It starts empty: `price = nothing`', why = 'Tell can\'t know which' },
  { 'games: a word of another language after print', 'print sqrt 9', 'line 1: There is no `sqrt` here. Write `root`, like: `root 9`', why = 'Tell can\'t know which' },
  { 'games: a number that is not there, compared', 'when score > 5\n  print 1', 'line 1: There is no `score` here. Give it a value first, like: `score = 5`', why = 'Tell can\'t know which' },
  { 'games: a guessing game that ends at once', 'secret = 5\nguess = 0\ntries = 0\nwhile guess is not secret\n  guess = ask "Guess?"\n  tries += 1\nprint "Right, after {tries}"', 'remark line 4: The lines after this `while` don\'t wait for it, so line 7 comes first. To finish it before they go on, write `repeat while guess is not secret`', fix = { 'repeat while guess is not secret' } },
  { "games: a slip after mouse", 'cat\n  while mouse.dwn\n    x = mouse.x', "line 2: `mouse` has no `dwn`. Did you mean `down`?", why = "the right name is in it" },
  { "games: a slip after screen", 'cat\n  x = screen.widht', "line 2: `screen` has no `widht`. Did you mean `width`?", why = "the right name is in it" },
  { "games: a direction as a color", 'cat\n  color = left', "line 2: `color` is always a color, like `white`, and `left` is something else.", why = "Tell can't know which" },
  { "games: a color as a shape", 'cat\n  shape = red', "line 2: `shape` is always a shape, like `square`, and `red` is something else.", why = "Tell can't know which" },
  { "games: if key right in a player", 'player\n  if key right\n    move right 5', "remark line 2: " .. ONCE:format("key right", "key right"), fix = { "when key right", "while key right" } },
  { "games: if touches in a player", 'player\n  if touches coin\n    say "mine"\ncoin\n  size = 10', "remark line 2: " .. ONCE:format("touches coin", "touches coin"), fix = { "when touches coin", "while touches coin" } },
  { "games: if x > 700 in a player that moves", 'player\n  if x > 700\n    say "there"\n  while key right\n    move right 5', "remark line 2: This `if` looks only once, right at the start, when `x` is still 380, so the lines under it never run. To do it the moment that changes: `when x > 700`. To do it for as long as it's so: `while x > 700`", fix = { "when x > 700", "while x > 700" } },
  { "games: make a cat", 'make a cat\ncat\n  size = 10', "line 1: Leave out `a`: `make cat`", fix = { "make cat" } },
  { "games: jump()", 'player\n  when key space\n    jump()', "line 3: No brackets needed: `jump`", fix = { "jump" } },
  { "games: move(left, 5)", 'player\n  move(left, 5)', "line 2: No brackets needed: `move left 5`", fix = { "move left 5" } },
  { "games: key left or right", 'player\n  while key left or right\n    move up', "line 2: After `or` comes a whole test again: `while key left or key right`", fix = { "while key left or key right" } },
  { "games: say hello there", 'player\n  say hello there', 'line 2: Text needs quotes: `say "hello there"`', fix = { 'say "hello there"' } },
  { "games: a color in quotes", 'player\n  color = "red"', "line 2: Leave out the quotes: `color = red`", fix = { "color = red" } },
  { "games: a thing called key", 'key\n  size = 10\nplayer\n  when key space\n    jump', "line 4: Here `key` is your own thing, so the word `key` can't be used. Give your thing another name.", why = "the name is the person's to pick" },
}
-- `mine = make lamp`: a word that brings a thing also gives it. { what, the program, what is printed and told in a second, a key that is pressed then }
local LAMP = "lamp\n  light = 5\n"
local MADE = {
  { "a name holds the one just made", "mine = make lamp\nmake lamp\nmine.light = 9\neach lamp l\n  print l.light\n" .. LAMP, "9 | 5" },
  { "in the lines of a thing", "door\n  mine = make lamp\n  mine.light = 9\n  print mine.light lamp.count\n" .. LAMP, "9 1" },
  { "alone it does what it did", "make lamp\n  light = 6\nprint lamp.count lamp.light\n" .. LAMP, "1 6" },
  { "lines under it are about the new one", "mine = make lamp\n  light += 2\n  x = 30\nmake lamp\nprint mine.light mine.x lamp.count\n" .. LAMP, "7 30 2" },
  { "the value is given before them", "mine = nothing\nmine = make lamp\n  print (mine is me) me\n" .. LAMP, "yes lamp" },
  { "with lines, in a thing", "door\n  mine = make lamp\n    light = 7\n    x = 30\n  print mine.light mine.x lamp.count\n" .. LAMP, "7 30 1" },
  { "with lines that wait", "mine = make lamp\n  wait 0.2s\n  light = 8\nprint mine.light\n" .. LAMP, "8" },
  { "two of a kind, and one goes", "a = make lamp\n  light = 7\nb = make lamp\n  light = 8\nprint a.light b.light lamp.count (a is b)\nremove a\nprint (a is nothing) (b is nothing) b.light lamp.count\n" .. LAMP, "7 8 2 no | yes no 8 1" },
  { "in a list", "all = nothing\nrepeat 3\n  all += make lamp\nall.2.light = 9\neach all l\n  print l.light\n" .. LAMP, "5 | 9 | 5" },
  { "two in one list", "all = (make lamp), make lamp\nprint all.count lamp.count\n" .. LAMP, "2 2" },
  { "in `each`", "each (make lamp)\n  it.light = 3\nprint lamp.count lamp.light\n" .. LAMP, "1 3" },
  { "a part of the new one", "print (make lamp).light lamp.count\n" .. LAMP, "5 1" },
  { "with a second value", "mine = make lamp mouse\nyours = make lamp anywhere\n  light = 2\nprint mine.light yours.light lamp.count\n" .. LAMP, "5 2 2" },
  { "under an `if`", "door\n  n = 1\n  if n is 1\n    mine = make lamp\n      light = 7\n    print mine.light\n" .. LAMP, "7" },
  { "under an `if` that isn't so", "mine = nothing\nn = 1\nif n is 2\n  mine = make lamp\n    light = 7\nprint (mine is nothing) lamp.count\n" .. LAMP, "yes 0" },
  { "in a `repeat`, the last one", "n = 0\nrepeat 3\n  n += 1\n  mine = make lamp\n    light = n\nprint mine.light lamp.count\n" .. LAMP, "3 3" },
  { "in a `try`", "try\n  mine = make lamp\n    light = 1 / 0\nelse\n  print it lamp.count\n" .. LAMP, "Nothing can be divided by 0. 1" },
  { "one of a `when`'s own", "n = 1\nwhen n is 1\n  l = make lamp\n    light = 8\n  l.light += 1\n  print l.light\n" .. LAMP, "9" },
  { "a taught word that gives it", "teach new_lamp much\n  l = make lamp\n  l.light = much\n  give l\na = new_lamp 4\nb = new_lamp 6\nprint a.light b.light lamp.count\n" .. LAMP, "4 6 2" },
  { "given at once", "teach new_lamp\n  give make lamp\na = new_lamp\na.light = 2\nprint lamp.light\n" .. LAMP, "2" },
  { "told to do it", "tell door make lamp\nprint lamp.count\ndoor\n  n = 1\n" .. LAMP, "1" },
  { "its lines wait", "mine = make lamp\nprint mine.light\nprint mine.late\nlamp\n  light = 5\n  wait 0.2s\n  late = 1\n  print \"later\"\n", "5 | later | 1" },
  { "it needs a value that comes later", "wait 0.1s\npower = 3\ndoor\n  mine = make lamp\n  print mine.light\nlamp\n  light = power\n", "3" },
  { "made later, there are none before", "print lamp.count\nwait 0.1s\nmine = make lamp\nprint lamp.count\n" .. LAMP, "0 | 1" },
  { "each has its own", "door\n  mine = make lamp\n    light = 7\nmake door\nmake door\neach door d\n  d.mine.light += d.x\n  d.x += 1\neach lamp l\n  print (l.light - 387)\n" .. LAMP, "0 | 0" },
  { "a line that is turned off", "- mine = make lamp\n-   light = 7\nmake lamp\nprint lamp.light\n" .. LAMP, "5" },
  { "an `if` that asks what the new one changed", "score = 0\nmine = make lamp\nif score is 1\n  print \"yes\"\nlamp\n  score += 1\n", "yes" },
  -- what is told
  { "in a `when`", "when (make lamp).light > 5\n  print 1\n" .. LAMP, "line 1: `make lamp` brings a new one each time, so it can't stand in a test that is asked again and again, or in a line that stays up to date. Do it first and give the new one a name: `mine = make lamp`" },
  { "in a `when`, alone", "when make lamp\n  print 1\n" .. LAMP, "line 1: `make lamp` brings a new one each time, so it can't stand in a test that is asked again and again, or in a line that stays up to date. Do it first and give the new one a name: `mine = make lamp`" },
  { "in a text of a `when`", "when \"{make lamp}\" is \"a\"\n  print 1\n" .. LAMP, "line 1: `make lamp` brings a new one each time, so it can't stand in a test that is asked again and again, or in a line that stays up to date. Do it first and give the new one a name: `mine = make lamp`" },
  { "in a `while`", "while (make lamp).light > 5\n  print 1\n" .. LAMP, "line 1: `make lamp` brings a new one each time, so it can't stand in a test that is asked again and again, or in a line that stays up to date. Do it first and give the new one a name: `mine = make lamp`" },
  { "in a `while` inside other lines", "when key space\n  while (make lamp).light > 5\n    wait 1s\n" .. LAMP, "line 2: `make lamp` brings a new one each time, so it can't stand in a test that is asked again and again, or in a line that stays up to date. Do it first and give the new one a name: `mine = make lamp`" },
  { "in a line that stays up to date", "show \"{(make lamp).light}\"\n" .. LAMP, "line 1: `make lamp` brings a new one each time, so it can't stand in a test that is asked again and again, or in a line that stays up to date. Do it first and give the new one a name: `mine = make lamp`" },
  { "on a line that is off", "- when make lamp\n-   print 1\n" .. LAMP, "line 1: `make lamp` brings a new one each time, so it can't stand in a test that is asked again and again, or in a line that stays up to date. Do it first and give the new one a name: `mine = make lamp`" },
  { "in an `if`, that is asked once", "if (make lamp).light > 4\n  print lamp.count\n" .. LAMP, "1" },
  { "a test about the one that was made first", "mine = make lamp\nwhen mine.light is 5\n  print lamp.count\n" .. LAMP, "1" },
  { "a slip in the name", "mine = make lanp\n" .. LAMP, "line 1: There is no thing called `lanp`. Did you mean `lamp`?" },
  { "a slip in the word", "mine = mkae lamp\n" .. LAMP, "line 1: There is no `mkae` here. Did you mean `make`?" },
  { "a text without quotes is no slip of it", "print wake\n", 'line 1: There is no `wake` here. If it\'s text, it needs quotes: `print "wake"`' },
  { "none for a `when`", "when wake\n  print 1\n", "line 1: There is no `wake` to wait for. For a new word: `teach wake`" },
  { "several at once", "mine = make 3 lamp\n" .. LAMP, "line 1: For 3 of them: `repeat 3`, and under it, moved in, `make lamp`." },
  { "with an article", "mine = make a lamp\n" .. LAMP, "line 1: Leave out `a`: `mine = make lamp`" },
  { "only itself brings one", "lamp\n  mine = make lamp\n  print 1\n", "remark line 1: Only `lamp` itself brings a `lamp`, so there is never a first one." },
  { "lines under `+=`", "all = nothing\nall += make lamp\n  light = 7\n" .. LAMP, "line 3: These lines are moved in, but `all` doesn't take lines under it." },
  { "lines under a list", "all = make lamp, make lamp\n  light = 7\n" .. LAMP, "line 2: These lines are moved in, but `all` doesn't take lines under it." },
  { "lines under one in brackets", "mine = (make lamp)\n  light = 7\n" .. LAMP, "line 2: These lines are moved in, but `mine` doesn't take lines under it." },
  { "lines under a value of a thing", "door\n  mine = nothing\ndoor.mine = make lamp\n  light = 7\n" .. LAMP, "line 4: These lines are moved in, but `door` doesn't take lines under it." },
  { "lines under another value", "mine = 5\n  light = 7\n" .. LAMP, "line 2: These lines are moved in, but `mine` doesn't take lines under it." },
  { "a slip in the lines under it", "mine = make lamp\n  ligth += 7\n" .. LAMP, "line 2: `ligth` has no value to change yet. Did you mean `light`? Give it one first: `ligth = 0`" },
}
for i, c in ipairs(MADE) do small["made " .. i] = c[2] end
-- Saved while one is held: { what, the program, one change in it, what is printed. The key `a` is pressed before and after }
local HELD = 'mine = make lamp\n  light = 7\nwhen key a\n  print (mine is nothing) mine.light lamp.count\nlamp\n  light = 5\n'
local SAVED = {
  { "other lines for all lamps", HELD, "light = 5", "light = 5\n  size = 3", "no 7 1 | <taken> | no 7 1" },
  { "the line that makes it: the new one is held", HELD, "light = 7", "light = 8", "no 7 1 | <taken> | no 8 1" },
  { "no lines under it any more", HELD, "\n  light = 7", "", "no 7 1 | <taken> | no 5 1" },
  { "in a thing", 'door\n  mine = make lamp\n  when key a\n    print mine.light lamp.count\nlamp\n  light = 5\n', "make lamp", "make lamp\n    light = 2", "5 1 | <taken> | 2 1" },
  { "in a list with another", 'one = make cat\nall = one, make lamp\nwhen key a\n  print all.count (all.1 is one) all.2 lamp.count\ncat\n  n = 1\nlamp\n  light = 5\n', "all = one, make lamp", "all = one, make lamp\nmake cat", "2 yes lamp 1 | <taken> | 2 yes lamp 1" },
}
for i, c in ipairs(SAVED) do
  local from, to = c[2]:find(c[3], 1, true)
  small["saved " .. i], small["saved " .. i .. ", then"] = c[2], c[2]:sub(1, from - 1) .. c[4] .. c[2]:sub(to + 1)
end
local function made(H)
  for _, c in ipairs(MADE) do H.try("games: made and held: " .. c[1], function()
    local run, _, hears = H.fresh(7, "games")
    local got = {}
    function hears.print(text) got[#got + 1] = text end
    function hears.problem(line, text) got[#got + 1] = ("line %s: %s"):format(tostring(line), text) end
    function hears.remark(line, text) got[#got + 1] = ("remark line %s: %s"):format(tostring(line), text) end
    local ok, line, text = run:start(c[2])
    if not ok then got[1] = ("line %d: %s"):format(line, text) end
    for _ = 1, ok and 60 or 0 do run:step() end
    got = table.concat(got, " | ")
    H.check("games: made and held: " .. c[1], got == c[3], ("gives `%s` and should give `%s`"):format(got, c[3]))
  end) end
  local function press(run) run:send("down", "a"); run:step(); run:send("up", "a"); run:step() end
  for i, c in ipairs(SAVED) do H.try("games: saved while one is held: " .. c[1], function()
    local got = H.replaced("games", { small["saved " .. i], small["saved " .. i .. ", then"] }, 0.5, 0.5, press, press):gsub("print ", "")
    H.check("games: saved while one is held: " .. c[1], got == c[5], ("gives `%s` and should give `%s`"):format(got, c[5]))
  end) end
end
return {
  small = { games = small },
  examples = { around = 'score = 0\nplayer\n  HERE\n  when touches coin\n    score += 1\ncoin\n  size = 10', remove = 'player\n  when touches coin\n    HERE\ncoin\n  size = 10',
    clicked = "HERE", distance = "cat\n  while yes\n    HERE\nplayer\n  size = 10" },
  main = function(H)
    H.module("tests/programs")(H, { "apps/games/tests/written/d", "apps/games/tests/written/e", "apps/games/examples", "apps/games/tests/hard" }, MORE)
    H.module("tests/check")(H, { "apps/games/tests/written/a", "apps/games/tests/written/b", "apps/games/tests/written/c" }, tests, prepare)
    made(H)
    local function expect(name, source, screen, problem)
      H.try(name, function()
        local T, told = H.small("games", source, 1)
        local s, p = T.shown and T.shown() or "", told
        H.check(name, s == screen and p == problem, ("shows `%s`, problems `%s`; it should be `%s`, `%s`"):format(s, p, screen, problem))
      end)
    end
    expect("what is left over of a big number", small.leftover, "1 2 -2 1.5", "")
    expect("remainder by 0", small.by_zero, "", "line 2: Nothing can be divided by 0.")
    for i, c in ipairs(WRONG) do
      H.try("games: " .. c[1], function() local _, told = H.small("games", c[1], 2); H.check("games: " .. c[1]:gsub("\n", " / "), told == c[2], ("tells `%s` and should tell `%s`"):format(told, c[2])) end)
    end
    H.planted("games", PLANTED)
    H.try("a ball moves its own x", function()
      local lines = {}
      local _, T = H.play("games", small.own_x, function(l) lines[#lines + 1] = l end, 1)
      local got = table.concat(lines, "\n")
      H.check("a ball moves its own x", got == "  0.02  screen: \n  0.50  ball says: there 405" and T.main.x == 0, got)
    end)
    H.try("a thing changes the one background there is", function()
      local run, T = H.fresh(7, "games")
      run:start(small.one_screen); run:step(); run:send("down", "space"); run:step(); run:step()
      H.check("a thing changes the one background there is", T.main.background == T.names.red, T.text(T.main.background))
    end)
    H.try("a name after teach or each that the app has too", function()
      local T, told = H.small("games", small.own_name, 2)
      H.check("a name after teach or each that the app has too", told == "" and T.kinds.cat.all[1].color == T.names.red and T.main.background == T.names.blue, told)
    end)
    H.try("a thing made by the program stands in the middle", function()
      local T, told = H.small("games", small.made_center, 2)
      local box = T.kinds.box and T.kinds.box.all[1]
      H.check("a thing made by the program stands in the middle", told == "" and box and box.x == 395 and box.y == 295, told)
    end)
    H.try("a word that takes no time, in a test", function()
      local T, told = H.small("games", small.move_in_test, 30)
      H.check("a word that takes no time, in a test", told == "" and #T.look("picture").says == 1 and T.look("picture").says[1].text == "there", told)
    end)
    H.try("it after if", function()
      local T, told = H.small("games", small.it_after_if, 120)
      local cat = T.kinds.cat and T.kinds.cat.all[1]
      H.check("it after if", told == "" and cat and cat.y >= 460 and cat.y <= 461, told .. " " .. tostring(cat and cat.y))
    end)
    H.try("it of the when stays", function()
      local T, told = H.small("games", small.outer_it, 3)
      H.check("it of the when stays", told == "" and T.kinds.coin.all[1].text == "abd" and T.kinds.bell.all[1].text == "c", told .. " " .. T.kinds.coin.all[1].text .. " " .. T.kinds.bell.all[1].text)
    end)
    H.try("the mouse held down", function()
      local T, told, run = H.small("games", small.mouse_down, 1)
      run:send("click", 100, 120); for _ = 1, 5 do run:step() end
      run:send("free"); local n = #T.kinds.dot.all; for _ = 1, 5 do run:step() end
      H.check("the mouse held down", told == "" and n >= 4 and #T.kinds.dot.all == n and T.kinds.dot.all[1].x == 95 and T.kinds.dot.all[1].y == 115, told .. " " .. n .. " " .. #T.kinds.dot.all)
    end)
    H.try("a click, and the mouse goes on at once", function()       -- all of it in one step
      local _, told, run = H.small("games", small.click_and_on, 1)
      run:send("click", 120, 300); run:send("free"); run:send("mouse", 400, 100); run:step()
      local shown = run:look("shows")
      H.check("a click counts where it was", told == "" and shown[1] == "1 0", told .. " " .. tostring(shown[1]))
    end)
    H.try("width and height", function()
      local T, told = H.small("games", small.wide_and_high, 2)
      local wall, ball = T.kinds.wall and T.kinds.wall.all[1], T.kinds.ball and T.kinds.ball.all[1]
      H.check("width and height", told == "" and wall and wall.width == 30 and wall.height == 200 and wall.text == "hit" and ball.text == "" and ball.width == 50 and ball.height == 50, told)
    end)
    H.try("the size of the screen", function()
      local T, told = H.small("games", small.screen_size, 2)
      local coin = T.kinds.coin and T.kinds.coin.all[1]
      H.check("the size of the screen", told == "" and coin and coin.y == 550 and coin.text == "800 x 600" and coin.x >= 50 and coin.x <= 750, told)
    end)
    H.try("a key named by a capital letter", function()
      local run, T = H.fresh(7, "games")
      run:start(small.key_capital); run:step(); run:send("down", "k"); run:step(); run:step()
      H.check("a key named by a capital letter", T.main.score == 1, T.text(T.main.score))
    end)
    H.try("the same, with none at the left edge", function()
      local run, T = H.fresh(7, "games")
      run:start(small.one_background); run:step(); run:send("down", "space"); run:step(); run:step()
      H.check("the same, with none at the left edge", T.main.background == T.names.red, T.text(T.main.background))
    end)
    expect("a made thing comes where its maker is, and its own lines may put it elsewhere", small.made_places, "100 100 50", "")
    expect("three made things, each at a place of its own", small.made_grid, "100 | 200 | 300", "")
    expect("made anywhere: its lines know the place, and it stays there", small.made_anywhere, "yes yes", "")
    expect("parts move along and x stays the place on the screen", small.parts_0, "0 0 10 600", "")
    expect("each part knows its own thing", small.parts_1, "200, 400", "")
    expect("a thing changes its own part", small.parts_2, "red, white", "")
    expect("parts go with their thing", small.parts_3, "0 0", "")
    expect("a bird touches the parts, and not the empty middle", small.parts_4, "370, tube", "")
    expect("a part tells its thing", small.parts_5, "1", "")
    expect("a line that brings a part", small.parts_6, "130, 130", "")
    expect("three in each other, by name from outside", small.parts_7, "110 120 130 red", "")
    expect("a part that was taken away", small.part_gone, "", "line 6: This `tube` has no `top` right now.")
    H.try("a part of `it` that was taken away", function()
      local _, told = H.small("games", small.part_gone_it, 3)
      H.check("a part of `it` that was taken away", told == "line 6: This `tube` has no `top` right now.", told)
    end)
    expect("a part that is turned off", small.parts_8, "1", "")
    expect("x and y are the corner, and of a circle the middle", small.corner, "ball box", "")
    expect("move, distance and make go by the middle", small.by_middle, "65 95 115", "")
    expect("where a thing is until its lines say it", small.no_place, "380 400 350 0", "")
    expect("a thing at the edge of the screen", small.at_edges, "out, circle", "")
    expect("each has its own top", small.names_two, "12 2 1 2", "")
    expect("touching the top of one", small.names_touch, "tube top", "")
    expect("parts of parts with one name", small.names_deep, "1 2", "")
    expect("a part takes its own thing away", small.own_remove, "2 2", "")
    expect("remove takes all parts of one kind", small.many_parts, "0", "")
    expect("each of many parts can be touched", small.many_touch, "first, second", "")
    expect("all own parts of one name", small.many_told, "7, 7", "")
    expect("a part takes no name away from others", small.part_names, "5 1", "")
    expect("what is hidden touches and sees nothing", small.hidden_all, "nothing nothing", "")
    expect("to the nearest when there is none", small.nearest_gone, "ok", "")
    expect("counting its own parts", small.one_wheel, "1 3", "")
    H.try("a jump that was stopped, and the next one", function()
      local T, told, run = H.small("games", small.jump_again, 1)
      run:send("down", "space"); for _ = 1, 10 do run:step() end run:send("up", "space"); for _ = 1, 5 do run:step() end
      run:send("down", "a"); run:step(); run:send("up", "a"); for _ = 1, 60 do run:step() end
      H.check("a jump that was stopped, and the next one", told == "" and T.kinds.player.all[1].text == "done", told)
    end)
    H.try("a key by its number", function()
      local T, told, run = H.small("games", small.number_key, 1)
      run:send("down", "1"); run:step(); run:step()
      H.check("a key by its number", told == "" and T.kinds.cat.all[1].text == "one", told)
    end)
    H.try("tell in a fast loop lets time go by", function()
      local T, told = H.small("games", small.fast_tell, 20, 0.001)     -- the processor's clock goes on a thousandth each time it is asked
      H.check("tell in a fast loop lets time go by", told == "" and T.kinds.door.all[1].text == "open", told)
    end)
    H.try("a word that does itself for ages lets the rest go on", function()
      local T, told = H.small("games", small.rabbits, 10, 0.001)
      H.check("a word that does itself for ages lets the rest go on", told == "" and T.kinds.cat.all[1].n >= 9, told .. " " .. tostring(T.kinds.cat.all[1] and T.kinds.cat.all[1].n))
    end)
    H.try("a test that takes for ever is asked once", function()
      local T, told = H.small("games", small.slow_test, 30, 0.01)
      H.check("a test that takes for ever is asked once", told == "line 4: This has been going round for 5 seconds without an end." and T.kinds.cat.all[1].n >= 29, told)
    end)
    H.try("a chain of things that isn't nested", function()
      local T, told = H.small("games", small.chain, 200)
      H.check("a chain of things that isn't nested", told == "" and T.main.c > 160 and #T.kinds.ball.all == 1, told .. " " .. tostring(T.main.c))
    end)
    expect("each of its own parts, before it was asked for", small.each_part, "9 1", "")
    expect("one that is gone isn't told", small.told_gone, "banish", "")
    expect("a told word that says something is done before the next line", small.told_says, "yes no 150", "")
    expect("a long row, each telling the next", small.told_row, "300", "")
    expect("everyone does a word taught at the left edge, and the program is no thing", small.all_know, "2 90 0", "")
    expect("a minus with and without a space is one value", small.minus, "6 6 5", "")
    expect("words that a thing does, and words that only count", small.painted, "green green 20 6", "")
    expect("remainder of a text", small.by_text, "", 'line 2: This needs a number, and it is the text "a". For example: remainder 7 3')
    H.try("games: its lines begin anew", function()
      local _, run, T = H.replaced("games", { small.anew, small.anew_then }, 0.75, 0.15)
      local says = run:look("picture").says
      H.check("games: nothing is there twice", T.shown() == "score 1 | cat" and #says == 1 and says[1].text == "hello", T.shown() .. " " .. #says)
      -- the last step was at 0.8833 s, 0.1333 s into a jump of 1 s: 4 * 100 * 0.1333 * 0.8667 = 46.2 up from 300, where the first jump began
      local y = T.kinds.cat.all[1].y
      H.check("games: and the jump begins anew, from the ground", math.abs(y - (300 - 46.2)) < 0.1, y)
    end)
    -- act does the saving, and 3 s later the cat has to be there
    local function in_the_air(name, source, act, want)
      H.try("games: " .. name, function()
        local run, T = H.fresh(7, "games")
        local function on(seconds) run:go_to(run:reached() + seconds * run.SECOND) end
        assert(run:start(source)); on(0.5)
        act(run, on, function(color) assert(run:replace((source:gsub("orange", color)))) end)
        on(3)
        local cat = T.kinds.cat.all[1]
        local got = ("%.4g %.4g"):format(cat.x, cat.y)
        H.check("games: " .. name, got == want, ("it is at %s and should be at %s"):format(got, want))
      end)
    end
    local function saves(run, on, save)
      run:send("down", "space"); run:send("up", "space"); on(0.2)
      for _, color in ipairs { "blue", "red", "pink" } do save(color); on(0.1); run:send("down", "space"); run:send("up", "space"); on(0.15) end
    end
    in_the_air("three saves in the air", small.jumps, saves, "100 300")
    in_the_air("and it goes to the side meanwhile", small.jumps, function(run, on, save) run:send("down", "right"); saves(run, on, save); run:send("up", "right") end, "157 300")      -- a key for 0.95 s, so 57 steps
    in_the_air("a save that isn't taken in the air", small.jumps, function(run, on)
      run:send("down", "space"); run:send("up", "space"); on(0.2)
      assert(not run:replace(small.jumps_wrong))
    end, "100 300")
    -- its last step was 0.0833 s into 0.6 s: 4 * 120 * 0.1389 * 0.8611 = 57.4 up
    in_the_air("a jump that its `while` stopped stays where it is", small.jump_stops, function(run, on, save)
      run:send("down", "space"); on(0.1); run:send("up", "space"); on(0.2); save("blue")
    end, "100 242.6")
    H.module("tests/maths").asks(H, "games", small.sums, "root")
    H.module("tests/maths").asks(H, "games", small.by_chance, "chance")
    local function begin()                                           -- a whole game, however its host cuts time: the picture of each step
      local run, T, hears = H.fresh(7, "games")
      local got = {}
      assert(H.begin(run, "apps/games/examples/coin_rush.tell"))
      local after = T.after_step
      function T.after_step()
        after()
        local r = { T.shown() }
        for _, t in ipairs(run:look("picture").things) do r[#r + 1] = ("%s %.9g %.9g"):format(t.shape, t.x, t.y) end
        got[#got + 1] = table.concat(r, " ")
      end
      hears.sound = function(name, at) got[#got + 1] = ("%.9f %s"):format(at, name) end
      return run, function() return table.concat(got, "\n") end
    end
    local SECOND = H.module("moment").SECOND
    local function down(key) return function(send) send("down", key) end end
    local function up(key) return function(send) send("up", key) end end
    local seen = H.module("tests/time").every_way(H, "a game", begin, { { 24000 * 14700, down "right" }, { SECOND * 1.5, up "right" }, { SECOND * 1.5, down "up" }, { SECOND * 2.21, up "up" }, { SECOND * 3, down "left" } }, 8 * SECOND)
    H.check("games: the whole game was seen", #seen > 5000 and seen:find("lives 2", 1, true) ~= nil, seen:sub(-300))
  end,
  slips = function(H)
    -- the floor: measured 2026-12-23, together with the music's 1882 of 1952
    H.module("tests/slips")(H, { name = "games and general programs", floor = { 1682, 1725 }, named = 1627, through = "apps/games/tests/slips-through.txt",
      folders = { "apps/games/examples", "apps/games/tests/hard", "apps/games/tests/written/c", "apps/games/tests/written/e" } })
  end,
}
