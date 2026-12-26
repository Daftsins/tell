-- A value of a word may have a `check` (kit/describe.lua). Here it looks at all texts that were typed behind such
-- words, before the program begins: also where nothing ever comes along, and on lines that are off. While it runs the
-- same `check` is asked for each text that a word gets (kit/check.lua).
-- Takes a runtime with the apps, `typed` as the compiler gives it, and the files the program is made of (sources.lua).
-- Gives nothing if all are right. Else the line and the text of the first mistake, and its first and last wrong
-- letter: bytes from 1 in that line, as it was typed. In a file of `use` there are no letters: the line is another one.
return function(need)
local sources = need("sources")
-- The value of the word that this text is for. In any order it is the one with the `check`: no other takes a text then
local function value_of(w, i)
  if not w.says.any_order then return w.takes[math.min(i, #w.takes)] end
  for _, t in ipairs(w.takes) do if t.looked then return t end end
end
return function(T, typed, parts)
  for _, x in ipairs(typed) do
    local t = value_of(T.vocabulary.words[x.word], x.value)
    local said, from, to
    if t and t.looked then said, from, to = t.looked(x.text) end
    if said then
      local before = x.from - 1
      return sources.place(parts, x.line, (said:gsub("^%l", string.upper)), from and before + from, to and before + to)
    end
  end
end
end
