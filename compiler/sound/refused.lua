-- What isn't possible in a sound: for each a row with why, and what to write instead. One place for all of it: SOUND.md
-- has an example of each row, and tests/sound.lua and tests/sound_page.lua fail for one that has none.
-- In a text <name> is what whoever tells it hands over. <past> is the word of the app with that role (roles.lua) and
-- <past example> its example, so no word of an app is named here. If the app has no such word, that text is left out.
return function(need)
local messages = need("compiler/messages")
local ANEW = "Its lines are done anew for each sample, "
local ROWS = {
  -- lines
  ["wait"] = { "`wait` isn't possible in a sound. " .. ANEW .. "so none of them can wait.",
    " For what was a while ago, write `<past>`, like: `<past example>`" },
  ["when"] = { "`when` isn't possible in a sound. " .. ANEW .. "so write `if` under `every <turn>`." },
  ["while"] = { "`while` isn't possible in a sound. " .. ANEW .. "so write `if` under `every <turn>`." },
  ["each"] = { "`each` isn't possible in a sound: there are no lists in it. To do lines several times: `repeat 4`" },
  ["try"] = { "`try` isn't possible in a sound: nothing stops in it, and what can't be worked out is 0. Leave out "
    .. "`try` and its `else`." },
  ["tell"] = { "`tell` isn't possible in a sound: there are no things in it. Teach a word at the left edge, and write "
    .. "its name on a line." },
  ["every"] = { "`<typed>` isn't possible in a sound: only `every <turn>` is. To know how much time went by, count it: "
    .. "`passed += <turn>`" },
  ["second"] = { "There is an `every <turn>` already, on <line>. A sound has only one, so put these lines under "
    .. "that one." },
  ["thing"] = { "`<name>` is a thing, and there are none in a sound. Its first values go to the left edge, and its "
    .. "other lines under `every <turn>`." },
  ["left edge"] = { "This line can't stand at the left edge of a sound. Only first values, like `x = 0`, and `teach` "
    .. "and `use` can. Put it under `every <turn>`." },
  ["repeat while"] = { "`repeat while` isn't possible in a sound: nobody knows how long it takes. Write how often at "
    .. "most, like `repeat 4`, and leave it with `stop`." },
  ["how often"] = { "In a sound `repeat` needs a number typed right behind it, like `repeat 4`, so it is always done "
    .. "in time. To end it sooner, write `stop` under an `if`." },
  ["itself"] = { "`<name>` does itself, and in a sound no word can. To do lines several times: `repeat 4`" },
  ["in repeat"] = { "`<name>` can't stand in a `repeat`: it remembers what came before, and each round would count as "
    .. "a sample." },
  -- values
  ["text"] = { "A text isn't possible in a sound: there are only numbers, times, and yes or no. For a note write `--` "
    .. "in front of it." },
  ["list"] = { "A list isn't possible in a sound: there are only numbers, times, and yes or no.",
    " To keep what comes in, write `<store>`, like: `<store example>`" },
  ["has"] = { "`has` isn't possible in a sound: there are no lists in it. Compare with each one: `x is 1 or x is 2`" },
  ["part"] = { "`.<name>` isn't possible in a sound: a number, a time, and a yes or no have no parts. Give it a name "
    .. "of its own, like `x = 0`." },
  ["nothing"] = { "`nothing` isn't possible in a sound: there each name always has a value. Begin with 0, like "
    .. "`x = 0`." },
  ["me"] = { "`me` isn't possible in a sound: there are no things in it. Write only the name, without `me`." },
  ["unit"] = { "`<typed>` isn't possible in a sound: there a time has `s` or `ms` behind it, like `300ms`." },
  -- words of apps
  ["word"] = { "`<name>` isn't possible in a sound. These words are: <possible>." },
  ["person"] = { "`<name>` isn't possible in a sound: a sound can't wait for a person.",
    " For something to change while it plays, use a <control>: `<control example>`" },
  ["wants"] = { "`<name>` needs <wants> here, and this is <kind>.", " For example: `<example>`" },
  ["too many"] = { "In a sound `<name>` takes only one value. To round to tenths: `(<name> (x * 10)) / 10`" },
  ["typed list"] = { "In a sound `<name>` needs its list right there, in brackets: `<name> (x, 1)`" },
  -- names and their kinds
  ["always"] = { "`<name>` is always <was>, and here it gets <kind>." },
  ["two kinds"] = { "`<name>` was <was> before, on <line>, and here it gets <kind>. In a sound a name keeps its kind, "
    .. "so take another name for this." },
  ["one kind"] = { "`<name>` gives <was> on <line> and <kind> here. In a sound a word always gives the same kind." },
  ["no value"] = { "`<name>` may have no value yet when this line is done. Give it one first, at the left edge or "
    .. "right under `every <turn>`: `<name> = 0`" },
  ["no give"] = { "`<name>` may end without a `give`, and then it has no value. End it with a line like `give 0`." },
  ["other kinds"] = { "Can't do <a> <sign> <b>.<more>" },
  ["compare"] = { "Can't compare <a> with <b>. Both have to be of one kind." },
  ["test"] = { "A test is a yes or no, and this is <kind>. Compare it with something, like: is, >, <" },
  ["too early"] = { "`<name>` is only there while the sound plays, so it can't be in a first value. Put this line "
    .. "under `every <turn>`." },
  ["both ways"] = { "This sound has `<other>` on <line> and `<name>` here. Write `<each side>` for both sides alike, "
    .. "or `<left side>` and `<there>` everywhere." },
  -- what somebody turns
  ["turned by hand"] = { "`<name>` is a <control>, and only a hand turns it. For a value that these lines change, take "
    .. "another name: `now = <name>`" },
  ["where"] = { "`<word>` stands at the left edge and gives a name its first value, like: `<example>`" },
  ["ends"] = { "`<word>` needs its first value, the least and the most, all typed and of one kind, like: `<example>`" },
  ["outside"] = { "This begins with <start>, and that isn't between <from> and <to>. First comes where it begins, then "
    .. "the least, then the most, like: `<example>`" },
  -- what keeps the sound
  ["how long"] = { "`<word>` needs a time typed right behind it, more than 0 and at most <most>, like: `<example>`" },
  ["put in"] = { "`<name>` is a <store>, and it takes only `+=`, like: `<name> += <each side>`" },
  ["put once"] = { "`<name> += ...` stands once in a sound, straight under `every <turn>`, or it would miss a sample "
    .. "or get two. Work the value out first, and put it in there." },
  ["memory alone"] = { "`<name>` is a <store>. What was in it a while ago is `<past>`, like: `<past> <name> 300ms`" },
  ["never filled"] = { "Nothing is ever put into `<name>`. Write a line under `every <turn>`, like: "
    .. "`<name> += <each side>`" },
  -- all of it
  ["too much"] = { "This is too much for one sample: here the sound gets to <count> steps, and a computer has time for "
    .. "<most>. Take away lines, or let `repeat` go round less often." },
  ["no sound"] = { "`<name>` is only for a sound, and this program is none: it has no line `every <turn>` with lines "
    .. "under it." },
}

-- ---------------------------------------------------------------- the words of the app with these roles
local function with_role(list, role)                                 -- the first by its name, so it is always the same
  local r
  for v, x in pairs(list) do if x.sound == role and (not r or v < r) then r = v end end
  return r
end
local function example(w)
  local e = w and w.says and w.says.example
  return type(e) == "table" and e[1] or e
end
local function of_app(app, what)
  local role = what:match("^(.*) example$")
  if role then return example(app.words[with_role(app.words, role) or ""]) end
  return with_role(app.words, what) or with_role(app.settings, what)
end
-- form with what stands between < and > filled in. If the app has no such word: nothing, or with `must` the role itself
local function fill(P, form, given, must)
  local list, from = {}, 1
  for a, what, b in form:gmatch("()<([^>]+)>()") do
    local x = given[what] or of_app(P.app, what) or must and what
    if not x then return nil end
    list[#list + 1] = form:sub(from, a - 1)
    list[#list + 1] = what == "line" and { line = x } or x
    from = b
  end
  list[#list + 1] = form:sub(from)
  return messages.join(list)
end
local function text_of(P, row, given)
  local text = fill(P, ROWS[row][1], given, true)
  for _, more in ipairs { ROWS[row][2] } do text = messages.join(text, fill(P, more, given) or "") end
  return text
end
-- Tells that this line can't be in a sound. It isn't a slip: nobody guesses what else may have been meant (`late`)
local function refuse(P, line, row, given)
  error({ line = line, text = text_of(P, row, given or {}), late = true, row = row }, 0)
end
-- The same for what can be done, but may not be meant. t: the piece it is about
local function remark(P, line, t, row, given) messages.remark(P, line, t.from, t.to, text_of(P, row, given)) end
return { ROWS = ROWS, refuse = refuse, remark = remark, with_role = with_role, example = example }
end
