-- what the tests run for the chimes: the program people get, a small case for each thing this example shows, and slips. Worked out by hand.
local PROGRAM = "apps/chimes/program.tell"
local BOTH = "There are c, d, e, f, g, a and b."
local P = {
  rings = 'tone = 440\nchime "c"', rings_then = 'tone = 440\nchime "d"',
  right = 'chime "c . e"\nprint clock.passed',
  wrong = 'print "never"\nchime "c x e"', when = 'n = 1\nprint "never"\nwhen n > 5\n  chime "c e h"', joined = 'chime "c eg"',
  late = 'n = "x"\nprint "a"\nchime "c {n}"\nprint "never"', caught = 'n = "x"\ntry\n  chime n\nelse\n  print it',
  places = 'é = "a"\nif yes\n\tchime "c . {é}"\n\tchime "e . g"\nchime é',
  send = 'hall\n  size = 5\nprint hall.size\nsend hall 20%\nsend reverb 20%\nreverb 60%', mine = 'reverb\n  size = 5\nprint reverb.size\nsend reverb 20%\nsend it_too 20%\nit_too\n  size = 5\nprint it_too.size',
  tone = 'chime "c"\ntone = 440\nchime "d"\ntone = "bright"\nchime "e"\nchime "f"', shape = 'tone = yes',
  old = 'print "old"\nwait 1s\nprint "goes on"', slip = 'chmie "c"', alone = 'chime', whom = 'send nobody 20%', loud = 'send reverb 200%',
}
local PLANTED = {
  { "chimes: a slip in chime", P.slip, "line 1: There is no word `chmie`. Did you mean `chime`?", why = "it names the word that was meant" },
  { "chimes: chime without bells", P.alone, 'line 1: `chime` needs a value after it. For example: chime "c e . g"', why = "Tell can't know which bells" },
  { "chimes: send to nobody", P.whom, "line 1: There is no `nobody` here. If it's a thing, give it lines of its own first. `send` also takes `reverb`. For example: send reverb 20%, or: send hall 20%", why = "Tell can't know where" },
  { "chimes: tone with a wrong sort", P.shape, "line 1: `tone` is always a number or a text, and this is yes.", why = "Tell can't know which tone" },
}

local function main(H)
  local function is(name, got, want) H.check("chimes: " .. name, got == want, ("gives `%s` and should give `%s`"):format(tostring(got), tostring(want))) end
  local function hears(said)                                         -- all that is told, one after another
    local r = {}
    for _, name in ipairs { "print", "rings", "problem", "bug" } do
      r[name] = function(...)
        local all = { name }
        for i = 1, select("#", ...) do local v = select(i, ...); all[#all + 1] = type(v) == "number" and ("%d"):format(v) or tostring(v) end
        said[#said + 1] = table.concat(all, " ")
      end
    end
    return r
  end
  local function taken(ok, ...)
    if ok then return "taken" end
    local r = { ... }
    for i = 1, #r do r[i] = type(r[i]) == "number" and ("%d"):format(r[i]) or r[i] end
    return table.concat(r, " ")
  end
  -- the program, and `rings` only if it is wanted
  local function play(program, seconds, rings)
    local said = {}
    local run = H.fresh(7, "chimes", { hears = hears(said) })
    local answer = taken(run:start(program))
    if answer == "taken" then run:go_to(seconds * run.SECOND) end
    local r = {}
    for _, l in ipairs(said) do if rings or not l:find("^rings") then r[#r + 1] = l end end
    return (answer == "taken" and "" or answer .. " / ") .. table.concat(r, ", "), run, said
  end

  local song = "print ding c, print ding e, print ding g, print ding a, print ding g, print ding e, print ding f, print ding d, print ding c, "
  local got, run = play(H.source(PROGRAM), 60)
  local whole = "print reverb 60%, print 20% to the reverb, print 40% to your thing hall, " .. song:rep(8) .. "print ding c, print ding g, print ding c"
  H.check(H.name(PROGRAM), got == whole, got)                        -- its name is what tests/break.sh looks for
  is("and then it ends", run:waiting(), nil)
  is("a bell each quarter of a second", play(P.right, 5), "print ding c, print ding e, print 0.75")

  -- just the wrong letter is told, before anything runs, also under a `when`
  is("a wrong letter", play(P.wrong, 1), "2 There is no bell `x`. " .. BOTH .. " 10 10 / ")
  is("a wrong letter under a when", play(P.when, 1), "4 There is no bell `h`. " .. BOTH .. " 14 14 / ")
  is("two that belong together", play(P.joined, 1), "1 There is no bell `eg`. " .. BOTH .. " 10 11 / ")
  is("one that is only known while it runs", play(P.late, 1), "print a, problem 3 There is no bell `x`. " .. BOTH)
  is("a try gets it", play(P.caught, 1), "print There is no bell `x`. " .. BOTH)
  is("which letter rings now", play(P.places, 5, true),
    "print ding c, rings c 3 nil nil, print ding a, rings a 3 nil nil, print ding e, rings e 4 9 9, print ding g, rings g 4 13 13, print ding a, rings a nil nil nil")
  local _, goes, said = play(P.old, 0)
  is("a wrong letter saved", taken(goes:reload(P.wrong)), "2 There is no bell `x`. " .. BOTH .. " 10 10")
  goes:go_to(2 * goes.SECOND); is("and the old one goes on", table.concat(said, ", "), "print old, print goes on")

  -- Tell by one function that hands over its files, and a program made ready ahead where no compiler is
  local function tell_of(get) return H.file("inside")(get) end
  local function ends(tell, program)
    local all = {}
    local r = tell.open { apps = { "chimes" }, hears = hears(all) }
    local answer = taken(r:start(program)); r:go_to(5 * r.SECOND)
    return answer .. ", " .. table.concat(all, ", ")
  end
  local ready, want = H.ready("chimes", P.right), "taken, print ding c, rings c 1 8 8, print ding e, rings e 1 12 12, print 0.75"
  is("without files", ends(tell_of(H.file), H.load and P.right or ready), want)
  local bare = tell_of(function(name) return not name:find("^compiler") and H.file(name) or nil end)
  is("made ready, and there is no compiler", ends(bare, ready), want)
  is("made ready: a wrong letter is told then", taken(tell_of(H.file).ready({ apps = { "chimes" } }, P.wrong)), "2 There is no bell `x`. " .. BOTH .. " 10 10")
  -- one that was made for other words, or by another Tell
  local function other(field, v)
    local r, made = {}, {}
    for k, x in pairs(ready) do r[k] = x end
    for k, x in pairs(ready.made) do made[k] = x end
    r.made, made[field] = made, v
    return r
  end
  local AGAIN = "It has to be made ready again from its text. / "
  is("made ready for other words", play(other("apps", { chimes = 1, library = ready.made.apps.library }), 1),
    "0 The words of `chimes` aren't the ones this program was made ready for. " .. AGAIN)
  is("made ready by another Tell", play(other("tell", "0.9"), 1), "0 This program was made ready by Tell 0.9, and this is Tell " .. H.module("version").text .. ". " .. AGAIN)

  -- a value that is a thing or a name, and a setting of two kinds
  is("a thing, and a name that is a word too", play(P.send, 1), "print 5, print 20% to your thing hall, print 20% to the reverb, print reverb 60%")
  is("a thing that is called like the name", play(P.mine, 1), "print 5, print 20% to your thing reverb, print 20% to your thing it_too, print 5")
  is("a number and a text", play(P.tone, 5),
    'print ding c, print tone: the number 440, print ding d, print tone: the text "bright", print ding e, print ding f')
  is("the tone is said once, also by lines that begin anew", (H.replaced("chimes", { P.rings, P.rings_then }, 0.1, 0.2):gsub("rings [^|]* | ", ""):gsub(" | rings [^|]*$", "")),
    "print tone: the number 440 | print ding c | <taken> | print ding d")
  is("too much", play(P.loud, 1), "problem 1 `send` needs a number from 0 to 1, and this is the number 2. For example: send reverb 20%, or: send hall 20%")
  H.planted("chimes", PLANTED)
end
return { small = { chimes = P }, examples = { around = 'hall\n  size = 5\nHERE' }, main = main }
