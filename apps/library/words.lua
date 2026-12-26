-- Tell's library: the words every program may use, with a window or without. They know nothing of any other app.
-- What touches the computer comes from whoever runs Tell: files, the calendar, and what is printed, asked and answered.
-- The words stand in words/, one file for each part of WORDS.md. alphabet.lua and json.lua there bring no words.

-- what people bring from other languages and what it is here. Short on purpose: only what many will type
local HINTS = {
  ["input readline prompt"] = 'Write `ask`, like: `name = ask "Who are you?"`',
  ["rand randint randrange"] = "Write `random`, like: `random 1 6`",
  ["echo puts println printf"] = 'Write `print`, like: `print "hello"`',
  ["sleep delay pause"] = "Write `wait`, like: `wait 2s`",
  ["empty null none undefined"] = "Write `nothing`.",
  ["throw raise"] = "Write `fail \"what went wrong\"`.",
  ["exit quit"] = "A program is done when its last line is done.",
  ["sqrt"] = "Write `root`, like: `root 9`",
  ["int round ceil"] = "Write `rounded`, like: `rounded 2.7 down`",
  ["max"] = "Write `biggest`, like: `biggest bag`",
  ["min"] = "Write `smallest`, like: `smallest bag`",
  ["delta_time delta"] = "Write `deltatime`.",
}
return { name = "library", kit = 3, goes_on = true, setup = function(app)
  for names, says in pairs(HINTS) do app.hint { names = names, says = says } end
  for _, part in ipairs { "asking", "numbers", "lists", "texts", "time", "files" } do
    app.file("words/" .. part)(app)
  end
end }
