-- <lua5.4> skill/tests/prove.lua     from Tell's folder: does check.lua notice what is wrong? Each right answer has to pass, each program
-- that is to be mended has to fail, and so has each right answer with one thing made wrong, at the fact that thing belongs to.
local LUA, HERE = arg[-1], arg[0]:match("^(.*)/[^/]*$")
local WRONG = {                                                      -- { task, fact, what is wrong, file, from, to }
  { "01", 1, "sums up to 10", "mine", "b = random 2 9", "b = random 2 10" },
  { "01", 1, "the same sums each time", "mine", "b = random 2 9", "b = 4", "a = random 2 9", "a = 3" },
  { "01", 1, "another shape", "mine", "{b}%?", "{b}" },
  { "01", 2, "no last line", "mine", 'print "Perfect!"', 'print "Perfect"' },
  { "01", 3, "always perfect", "mine", "points is 5", "points > 3" },
  { "01", 4, "no rest", "mine", "wait 1pause", "wait 0.5pauses" },
  { "02", 1, "another label", "mine", '"start the break"', '"start"' },
  { "02", 2, "never gray", "mine", "off = yes", "off = no" },
  { "02", 2, "one digit", "mine", "seconds < 10", "seconds < 0" },
  { "02", 2, "a slow second", "mine", "wait 1s", "wait 1010ms" },
  { "02", 3, "it says something else", "mine", 'says = "back to work"', 'says = "break 0:00"' },
  { "02", 3, "it stays gray", "mine", "    off = no", "    off = yes" },
  { "02", 4, "pressing begins anew", "mine", "off = yes", "off = no" },
  { "02", 5, "the second goes on from 0", "mine", "    left = 90\n", "", "^", "left = 90\n" },
  { "03", 1, "off the screen", "mine", "key right and x < 760", "key right" },
  { "03", 1, "at the top", "mine", "y = 540", "y = 40" },
  { "03", 1, "the arrows changed over", "mine", "move left 5", "move up 0" },
  { "03", 2, "every two seconds", "mine", "wait 1s", "wait 2s" },
  { "03", 2, "always the same place", "mine", "x = random 0 760", "x = 100" },
  { "03", 2, "from the middle", "mine", "y = %-40", "y = 200" },
  { "03", 3, "counted twice", "mine", "dodged %+= 1", "dodged += 2" },
  { "03", 3, "counted as it is made", "mine", "y > 600 and not over", "y > 0 and not over" },
  { "03", 4, "says nothing", "mine", 'text = "hit"', 'text = "ouch"' },
  { "03", 4, "goes on", "mine", "while not over", "while yes" },
  { "03", 4, "counts on", "mine", "y > 600 and not over", "y > 600" },
  { "04", 1, "half as rough", "mine", "60%%", "30%%" },
  { "04", 1, "the pitch bends", "mine", "slide = no", "slide = yes" },
  { "04", 2, "every two seconds", "mine", "wait 3s", "wait 2s" },
  { "04", 2, "once and no more", "mine", "  repeat\n", "  repeat 1\n" },
  { "04", 3, "the drive stays", "mine", "\nconnect strings tail\n", "\nconnect strings rough tail\n" },
  { "04", 3, "too late", "mine", "wait 10s", "wait 11s" },
  { "04", 4, "it gets louder", "mine", "wait 10s", "wait 10s\nvolume = 80%%" },
  { "05", 1, "three in all", "mine", "\n  else\n    row = 0", "" },
  { "05", 2, "never a star", "mine", "row is 3", "row is 9" },
  { "05", 3, "after a wrong one it takes four", "mine", "else\n    row = 0", "else\n    row = -1" },
  { "05", 4, "another question", "mine", '"5 %+ 4"', '"5 plus 4"' },
  { "06", 1, "one too many", "mine", "{10 %- take}", "{11 - take}" },
  { "06", 2, "stays 9", "mine", "{10 %- take}", "{9}" },
  { "06", 3, "another label", "mine", '"next take"', '"next"' },
  { "07", 1, "two lives", "mine", "lives %-= 1", "lives -= 2" },
  { "07", 2, "the ball stays", "mine", "when touches bar\n    remove", "when touches bar\n    y -= 0" },
  { "07", 3, "it goes on", "mine", "while lives > 0\n  make", "while yes\n  make" },
  { "07", 4, "the bar stands still", "mine", "move left 10", "move left 0" },
  { "08", 1, "connected late", "mine", "connect strings", "wait 200ms\nconnect strings" },
  { "08", 2, "twice as fast", "mine", "wait 500ms", "wait 250ms" },
  { "08", 2, "full at once", "mine", "volume = 0\n", "volume = 50%%\n" },
  { "08", 3, "another gap", "mine", "250ms", "300ms" },
  { "08", 4, "a part nobody hears", "mine", "$", "more\n  part = drive\n" },
  { "13", 1, "as gravity says", "words", "far %* app.step", "far * app.program().gravity * app.step" },
  { "13", 1, "by steps, not by time", "words", "far %* app.step%(%) %* STEPS", "far" },
  { "13", 2, "never back", "words", "me.x > RIGHT", "me.x > 1e9" },
  { "13", 2, "late", "words", "me.x > RIGHT", "me.x > RIGHT + me.width" },
  { "13", 2, "back in the middle", "words", "me.x = %-me.width", "me.x = 300" },
  { "13", 3, "takes texts too", "words", '"far", "number", from = 0 } }, sets = { "x" }', '"far", "any" } }, sets = { "x" }' },
  { "13", 4, "one that was there is gone", "words", 'name = "fall"', 'name = "sink"' },
  { "13", 5, "fall is broken", "words", "me.y %+ far", "me.y + 2 * far" },
  { "13", 6, "nothing drifts", "clouds", "drift 2", "x += 0" },
  { "13", 6, "a mistake in it", "clouds", "drift 2", 'drift "a"' },
  { "14", 1, "for an older kit", "words", "kit = 3, goes_on = true", "kit = 2" },
  { "14", 1, "it doesn't load", "words", "app%.offers", "app.ofers" },
  { "14", 2, "all at once", "words", "if not first then .- end", "" },
  { "14", 2, "the last one first", "words", "table%.insert%(kept%.flags, ", "table.insert(kept.flags, 1, " },
  { "14", 2, "no yellow one", "words", "yellow = true, ", "" },
  { "14", 3, "only told as it runs", "words", ", check = colors", "", "for color in text:gmatch%(\"%%S%+\"%) do", "%0 if colors(color) then app.fail((colors(color))) end" },
  { "14", 3, "no letters", "words", ", at, at %+ #word %- 1", "" },
  { "14", 3, "one letter too far", "words", "at %+ #word %- 1", "at + #word" },
  { "14", 3, "letters of the first one like it", "words", ", at, at %+ #word %- 1", ", text:find(word:sub(1, 3), 1, true), #word" },
  { "14", 4, "all of it begins anew", "words", "goes_on = true, ", "" },
  { "14", 4, "the host begins all anew", "host", "run:replace", "run:reload" },
  { "14", 4, "the host only starts", "host", "run:replace", "run:start" },
  { "14", 5, "twice", "words", 'app%.on%("anew", take_down%)', "" },
  { "14", 4, "the flags of all others go too", "words", "if kept%.flags%[i%]%.who == thing then (.-) end", "%1" },
  { "14", 6, "a refused one leaves its flags", "words", "app%.memory%(%)", "{}" },
  { "14", 7, "it hears no remark", "host", ', remark = show%("maybe a slip"%)', "" },
  { "14", 7, "both look alike", "host", '"maybe a slip"', '"MISTAKE"' },
  { "14", 7, "no letters", "host", "if from then .- end\n", "\n" },
  { "14", 7, "a refused program isn't told", "host", "check%(run:replace%(%(PROGRAM:gsub%(\"yellow\", \"black\"%)%)%)%)", 'run:replace((PROGRAM:gsub("yellow", "black")))' },
  { "15", 1, "for an older kit", "words", "kit = 4", "kit = 3" },
  { "15", 1, "it doesn't say that it saves", "words", "saves = true, ", "" },
  { "15", 2, "only `grow` stops, and the waits go on", "words", "if asleep%[n%] then app%.hold.- end", "", "me%.height = app%.plus%(me%.height, much%)", "if not asleep[number_of[me]] then %0 end" },
  { "15", 2, "by the clock of the computer", "words", "if asleep%[n%] then app%.hold.- end", "if asleep[n] then asleep.till = os.clock() + 9 end",
    "me%.height = app%.plus%(me%.height, much%)", "if not (asleep.till and os.clock() < asleep.till) then %0 end" },
  { "15", 2, "all of them sleep", "words", "asleep%[n%] = true; settle%(n%)", "asleep[n] = true; for _, t in pairs(thing_of) do app.hold(t) end" },
  { "15", 2, "it wakes up at its first line", "words", "asleep%[n%] = nil; settle%(n%)", 'asleep[n] = nil; app.remove(thing_of[n]); thing_of[n] = app.put("flower", nil, n); number_of[thing_of[n]] = n' },
  { "15", 3, "the program begins with what is typed", "words", "give%(app%.program%(%), state%.program%)", "" },
  { "15", 3, "the flowers begin with what is typed", "words", "give%(thing_of%[f%.number%], f%.values%)", "" },
  { "15", 3, "a name that holds a flower is lost", "words", 'kind == "thing" and number_of%[v%]', "false" },
  { "15", 3, "its own program grows with each load", "garden", "wait 2s\n    grow 2", "grow 2\n    wait 2s" },
  { "15", 4, "each is put twice", "words", 'local thing, why = app%.put%("flower", nil, n%)', '%0 app.put("flower", nil, n)' },
  { "15", 4, "one is missing", "host", ", { number = 3 }", "" },
  { "15", 4, "in no order", "words", "table%.sort%(r%)", "table.sort(r, function(a, b) return a > b end)" },
  { "15", 5, "all are awake after loading", "words", "asleep = asleep%[n%], values", "values" },
  { "15", 5, "held before its first line", "words", "fresh%.yes = true", "for n in pairs(thing_of) do settle(n) end" },
  { "15", 5, "it says that it sleeps, and grows", "words", "fresh%.yes = true", "" },
  { "15", 6, "what was reached is on a card", "words", "give%(thing_of%[f%.number%], f%.values%)", "app.change(thing_of[f.number], f.values or {})" },
  { "15", 6, "all of it begins anew", "words", "goes_on = true, ", "" },
  { "15", 7, "it loads another file", "host", "dofile%(FILE%)", 'dofile("saved.lua")' },
  { "15", 7, "a slip in its program", "garden", "grow 2", "grwo 2" },
}
local function read(path) local f = assert(io.open(path, "rb"), path); local s = f:read("*a"); f:close(); return s end
local function write(path, s) local f = assert(io.open(path, "wb"), path); f:write(s); f:close() end
local function run(command) local p = io.popen(command .. ' 2>&1; echo "ended $?"'); local s = p:read("*a"); p:close(); return s:match("ended (%d+)%s*$"), s end
local function check(task, where) return run(("'%s' '%s/check.lua' %s '%s'"):format(LUA, HERE, task, where)) end
local bad, count = 0, 0
local function say(ok, name, said) count = count + 1; if not ok then bad = bad + 1; print("FAIL " .. name .. "\n" .. said) end end

local _, folder = run("mktemp -d"); folder = folder:match("^[^\n]+")
for _, n in ipairs { "01", "02", "03", "04", "05", "06", "07", "08", "13", "14", "15" } do local code, said = check(n, HERE .. "/right/" .. n); say(code == "0", "the right answer to " .. n, said) end
for _, n in ipairs { "05", "06", "07", "08" } do local code, said = check(n, HERE .. "/tasks/" .. n .. ".tell"); say(code == "1", "the program of " .. n .. " as it was given passes", said) end
for i, w in ipairs(WRONG) do
  local task, fact, what, file = w[1], w[2], w[3], w[4]
  local to = folder .. "/" .. i
  run(("cp -R '%s/right/%s' '%s'"):format(HERE, task, to))
  local path = to .. "/" .. file .. ((file == "words" or file == "host") and ".lua" or ".tell")
  local s = read(path)
  for k = 5, #w, 2 do
    local new, n = s:gsub(w[k], w[k + 1]); say(n > 0 and new ~= s, what .. " changes nothing in " .. task, w[k]); s = new end
  write(path, s)
  local code, said = check(task, to)
  say(code == "1" and said:find("fact " .. fact .. ": no", 1, true), ("%s, fact %d, %s, isn't noticed"):format(task, fact, what), said)
end
run("rm -rf '" .. folder .. "'")
print(("prove: %d checks, %d failed"):format(count, bad))
os.exit(bad == 0 and 0 or 1)
