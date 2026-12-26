-- Saying and asking, saying that something is wrong, and doing a word by its name.
return function(app)
app.tells { name = "print", takes = { { "text", "text" } } }
app.word { name = "print", help = "Writes texts and values on a line.", example = 'print "hello"',
  takes = { { "values", "shown", many = true } },
  run = function(_, ...) app.tell("print", table.concat({ ... }, " ")) end }

-- Questions wait in a line, and only the first one is asked. The next one comes when it has its answer, or when nobody
-- waits for it any more: its thing was taken away, or the lines it stood in were stopped.
app.tells { name = "ask", takes = { { "question", "text" } } }
app.tells { name = "answered" }                                      -- it doesn't wait any more, answered or not
local asking = app.memory()                                          -- lines that began anew don't wait any more either
local function over()                                                -- the first one is
  if table.remove(asking, 1).asked then app.tell("answered") end
end
local function ask_first()
  while asking[1] and not asking[1].waits() do over() end
  local q = asking[1]
  if q and not q.asked then q.asked = true; app.tell("ask", q.text) end
end
local DIGITS = 15                                                    -- a double keeps this many exactly (DBL_DIG in C)
-- a number if it is one. 007 is a code, and 20 digits are more than a number can hold
local function answer_of(s)
  local n = app.of(s, "number")
  local _, digits = s:gsub("%d", "")
  if n == app.nothing or s:find("^%s*%-?0%d") or digits > DIGITS then return s end
  return n
end
-- to the question that was asked. The next one comes after a step, so what this one's lines say goes first
app.event { name = "answer", takes = { { "text", "text" } }, run = function(text)
  local q = asking[1]
  if not q or not q.asked then return end                         -- it doesn't wait any more: that may cross on the way
  q.answer = answer_of(text)
  over()
end }
app.on("after step", ask_first)
app.on("stop", function() while asking[1] do over() end end)
app.word { name = "ask", help = "Asks the person, and gives the answer: a number if it is one, else a text.",
  example = 'name = ask "What is your name?"', takes = { { "question", "shown" } }, gives = "text number",
  takes_time = true,
  run = function(_, question)
    local q = { text = question, waits = app.waiting() }
    asking[#asking + 1] = q
    ask_first()
    while q.answer == nil do app.frame() end
    return q.answer
  end }

app.word { name = "fail",
  help = "Says that something is wrong, in your own words. A `try` around it goes on with its `else`.",
  example = 'fail "no such player"', takes = { { "why", "shown" } }, gives = "never",
  run = function(_, why) app.fail_with(why) end }
app.word { name = "run", help = "Does a taught word by its name, so that name can stand in a value.",
  example = { 'run "jump"', 'x = run "double" 5' }, takes_time = true,
  takes = { { "word", "taught word" }, { "values", "any", many = true, maybe = true } },
  run = function(_, word, ...) return word(...) end }
end
