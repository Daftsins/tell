-- Tell's own words, and what sort of word each is, as plain data: for the compiler, the kit and whoever colors a
-- program. This list is the budget: tests/language.lua fails if it changes. How a word becomes Lua stands in
-- `DO` in compiler/lines.lua, by its name. An entry has:
--   line: a line may begin with it. "rule": such a line stands on its own, beside the others; "run": its lines belong
--     to the same run as those around it; "plain": anything else
--   opens: it has lines under it. alone: it may stand alone on its line
--   goes_with: the words whose lines have to stand right above
--   followed_by: a word that may come right after it, with that one's test
--   loops: its lines go round. for_ever: with this after it they do so without an end: `yes`, or "alone", nothing
--   to_end: what to do instead, told when a line after such a loop never gets its turn
--   wants: what comes after it: a "test", a "time", a "thing", a "value", a "new name". example: for when it's missing
--   takes_time: "always", or "uncounted": but for `repeat 5`
--   value: it stands for a value. If it is always the same one: { its Lua, its sort }
--   between: it stands between two values
local FOREVER = "Give it a number (`repeat 4`), or use `every` or `while`."
return {
  ["when"] = { line = "rule", opens = true, wants = "test" },
  ["while"] = { line = "rule", opens = true, wants = "test", example = "while score < 5", loops = true,
    for_ever = "yes", to_end = "Give it a test that ends, or put this line above it.", takes_time = "always" },
  ["every"] = { line = "rule", opens = true, wants = "time", example = "every 2s", loops = true },
  ["teach"] = { line = "rule", opens = true, wants = "new name", example = "teach explode" },
  ["if"] = { line = "run", opens = true, wants = "test", example = "if score > 5" },
  ["else"] = { line = "run", opens = true, alone = true, goes_with = { "if", "try" }, followed_by = "if" },
  ["try"] = { line = "run", opens = true, alone = true },
  ["repeat"] = { line = "run", opens = true, alone = true, wants = "value", followed_by = "while", loops = true,
    for_ever = "alone", to_end = FOREVER, takes_time = "uncounted" },
  ["each"] = { line = "run", opens = true, wants = "thing", loops = true },
  ["wait"] = { line = "plain", wants = "time", example = "wait 2s", takes_time = "always" },
  ["tell"] = { line = "plain", wants = "thing", example = "tell door open" },      -- lines under it are about that one
  ["give"] = { line = "plain", alone = true, wants = "value" },
  ["stop"] = { line = "plain", alone = true },
  ["use"] = { line = "plain" },
  ["is"] = { between = true, wants = "text" },
  ["has"] = { between = true, wants = "value" },
  ["and"] = { between = true },
  ["or"] = { between = true },
  ["not"] = { value = true },
  ["it"] = { value = true },
  ["me"] = { value = true },
  ["yes"] = { value = { "true", "yesno" } },
  ["no"] = { value = { "false", "yesno" } },
  ["nothing"] = { value = { "T.nothing", "nothing" } },
  ["everyone"] = { value = { "T.everyone", "thing" } },
}
