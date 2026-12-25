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
--   help: what it does, for the list while somebody types (compiler/suggest.lua): one sentence of at most 60 letters,
--     what a row there shows (chosen 2026-12-25). like: an example for that list alone, where there is no `example`. So
--     no message changes with it. asks: what the number or time behind it says, for the row that shows how to type it
local FOREVER = "Give it a number (`repeat 4`), or use `every` or `while`."
return {
  ["when"] = { line = "rule", opens = true, wants = "test",
    help = "Does its lines each time this becomes true.", like = "when score is 5" },
  ["while"] = { line = "rule", opens = true, wants = "test", example = "while score < 5", loops = true,
    for_ever = "yes", to_end = "Give it a test that ends, or put this line above it.", takes_time = "always",
    help = "Does its lines over and over as long as this is so." },
  ["every"] = { line = "rule", opens = true, wants = "time", example = "every 2s", loops = true,
    help = "Does its lines again and again, with this time between.",
    asks = "How much time lies between: a time, like `2s` or `500ms`." },
  ["teach"] = { line = "rule", opens = true, wants = "new name", example = "teach explode",
    help = "Makes a new word that does the lines under it." },
  ["if"] = { line = "run", opens = true, wants = "test", example = "if score > 5",
    help = "Looks once, now: if this is so, it does its lines." },
  ["else"] = { line = "run", opens = true, alone = true, goes_with = { "if", "try" }, followed_by = "if",
    help = "Does its lines if the `if` wasn't so, or a `try` went wrong.", like = "else" },
  ["try"] = { line = "run", opens = true, alone = true,
    help = "If one of its lines goes wrong, `else` below does its own.", like = "try" },
  ["repeat"] = { line = "run", opens = true, alone = true, wants = "value", followed_by = "while", loops = true,
    for_ever = "alone", to_end = FOREVER, takes_time = "uncounted",
    help = "Does its lines so many times. Without a number: forever.", like = "repeat 4",
    asks = "How often: a number." },
  ["each"] = { line = "run", opens = true, wants = "thing", loops = true,
    help = "Does its lines for each one in a list. `it` is that one.", like = "each bag" },
  ["wait"] = { line = "plain", wants = "time", example = "wait 2s", takes_time = "always",
    help = "The next line comes after this time.",
    asks = "How long to wait: a time, like `2s` or `500ms`." },
  -- if there are lines under it, they are about that one
  ["tell"] = { line = "plain", wants = "thing", example = "tell door open",
    help = "Makes a thing do a word that it knows." },
  ["give"] = { line = "plain", alone = true, wants = "value",
    help = "Hands a value back from a word you taught, and ends it.", like = "give a + b" },
  ["stop"] = { line = "plain", alone = true,
    help = "Leaves the `repeat` or `each` around it.", like = "stop" },
  ["use"] = { line = "plain",
    help = "Brings the words of another program of yours.", like = 'use "tools"' },
  ["is"] = { between = true, wants = "text",
    help = "Are the two the same? `is not` asks if they differ.", like = "if score is 5" },
  ["has"] = { between = true, wants = "value",
    help = "Is this one in the list?", like = 'if bag has "key"' },
  ["and"] = { between = true,
    help = "Both have to be so.", like = "if ready and score > 5" },
  ["or"] = { between = true,
    help = "One of the two is enough.", like = "if ready or score > 5" },
  ["not"] = { value = true,
    help = "Turns it round: yes becomes no.", like = "if not ready" },
  ["it"] = { value = true,
    help = "The one that the lines around are about.", like = "last = it" },
  ["me"] = { value = true,
    help = "The thing itself that these lines belong to.", like = "friend = me" },
  ["yes"] = { value = { "true", "yesno" },
    help = "For what is so, or is on.", like = "ready = yes" },
  ["no"] = { value = { "false", "yesno" },
    help = "For what isn't so, or is off.", like = "ready = no" },
  ["nothing"] = { value = { "T.nothing", "nothing" },
    help = "No value yet, or an empty list.", like = "bag = nothing" },
  ["everyone"] = { value = { "T.everyone", "thing" },
    help = "All the things there are.", like = "tell everyone hello" },
}
