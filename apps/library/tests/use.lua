-- `use "tools"`: a program in several files. This belongs to tell.lua, for a Lua that can load text, so Luau hasn't got it.
--   <lua> apps/library/tests/use.lua     from the top folder. all.sh runs it on every Lua that can
local FILES = { ping = 'use "pong"\nteach pi n\n  give n + 1', pong = 'use "ping"\nteach po n\n  give n - 1', tools = 'rate = 2\nteach double n\n  give n * rate\nteach bad\n  print 1 / 0', wrong = 'x = 1\nprint x\nprnt x', more = 'use "tools"\nteach four n\n  give double (double n)', ring = 'use "ring"\nteach r\n  print "r"' }
local USE = {
  { "words from another file", 'use "tools"\nprint (double 5)', "10" },
  { "one file uses another", 'use "more"\nuse "tools"\nprint (four 5)', "20" },
  { "a file that uses itself", 'use "ring"\nr', "r" },
  { "a mistake in the other file", 'print 1\nuse "wrong"', "line 2: In `wrong`, line 3: There is no word `prnt`. Did you mean `print`?" },
  { "a mistake after it", 'use "tools"\nprint (double 5)\nprnt 5', "line 3: There is no word `prnt`. Did you mean `print`?" },
  { "a word of one's own much like one from the file", 'use "tools"\nteach duoble n\n  give n\nprint (double 5)', "10" },
  { "a line that is named", 'use "tools"\ncalc\ncalc\n  x = 5\n  print (double x)', "line 2: `calc` is a thing, so it does nothing here. If it's something to do, write `teach calc` on line 3." },
  { "a problem in the other file", 'print "a"\nuse "tools"\nprint (double 2)\nbad', "a / 4 / ! line 2: In `tools`, line 5: Nothing can be divided by 0." },
  { "a line in the person's own words", 'use "tools"\nfail "see line 9"', "! line 2: See line 9" },
  { "a line in a text", 'use "tools"\nx = "line 9"\nprint 5 + (x * 2)', "! line 3: Can't do the text \"line 9\" * the number 2. A text can't be counted with. If there is a number in it, `.number` gives it, like: `a.number * 2`" },
  { "a line in what was typed", 'use "tools"\nx = "a"\nif "line 9"\n  print x', 'line 3: A test is a yes or no, and this is the text "line 9". Compare it with something, like: is, >, <' },
  { "no such file", 'use "nowhere"', 'line 1: There is no program called `nowhere` in this folder.' },
  { "use with a capital and a note", 'Use "tools"   -- mine\nprint (double 5)', "10" },
  { "use is fixed", 'teach use a\n  print a\nuse "tools"', "line 1: `use` is one of Tell's own words. Pick another name for the word." },
  { "files that use each other", 'use "ping"\nprint (pi 2) (po 2)', "3 1" },
  { "use turned off", '- use "nowhere"\nprint 1', "1" },
  { "use without quotes", 'use tools', 'line 1: `use` stands at the left edge, with the name of a program in quotes, like: `use "tools"`' },
  { "use inside a thing", 'cat\n  use "tools"', 'line 2: `use` stands at the left edge, with the name of a program in quotes, like: `use "tools"`' },
}

local tell, player = dofile("tell.lua"), dofile("play.lua")
local files = { read = function(name) return FILES[name:match("^(.*)%.tell$")] end }
local function open(hears) return tell.open { apps = { "library" }, files = files, hears = hears } end
local bad = 0
for _, c in ipairs(USE) do
  local lines = {}
  player.play(open, c[2], function(l) lines[#lines + 1] = l:gsub("^%s*[%d.]+  ", "") end, 3)
  local got = table.concat(lines, " / ")
  if got ~= c[3] then bad = bad + 1; print(("FAIL use: %s  gives `%s` and should give `%s`"):format(c[1], got, c[3])) end
end
print(("use: %d checks, %d failed"):format(#USE, bad))
os.exit(bad == 0 and 0 or 1)
