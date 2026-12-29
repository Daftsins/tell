# Bring your own words

Tell is a small language for programs. It knows no games and no bells. An app brings such words, and they work like Tell's own. This page shows how. You need a little Lua, and some Tell: `CARD.md` has all of it on one page, and `RULES.md` each rule with examples. Two words you meet here: a thing is a part of a program with a name and lines of its own, like a cat in a game, and lines with no spaces in front stand at the left edge.

- [Build one](#build-one) is what every app needs, in eight steps: a word, a value, what is told when somebody slips, a program inside your own, changing it while it runs, a test, and what to do before others get it. Read it from top to bottom.
- [When you need it](#when-you-need-it) has a part for each thing that only some apps need. Pick yours.
- [All of it](#all-of-it) lists all that an app can say and do, and [What a host can do](#what-a-host-can-do) all for the program around it. Look things up there.
- [Change it later](#change-it-later) says what you may change once others have your app, and [what Tell promises you](#what-tell-promises-you).

A test does every step of this page, so what stands here is what you get.

You need Tell's folder and a Lua: 5.1, 5.4, 5.5 or LuaJIT. Open a terminal in Tell's folder. All commands here are typed there. They are for the terminal of a Mac or of Linux. If your Lua is called something else, like `luajit`, write that where `lua` stands.

# Build one

## 1. A word

An app is a folder in `apps/` with a file `words.lua`. Ours has a bell in it.

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 3, uses = { "library" }, setup = function(app)
      app.word { name = "ring", help = "Lets the bell ring.", example = "ring",
        run = function() app.tell("print", "ding") end }
    end }

`name` is the name of the folder. `kit = 3` says which kit the app was written for. The kit is what Tell has for apps, all that this page shows, and 3 is the newest. `uses` brings the words of another app: `library` has `print`, `ask` and many more.

`setup` gets `app`, and `app` is all you need from Tell. Here it brings one word. `help` and `example` are for people: messages and pages show them. `run` is what the word does. With `app.tell` it says something to the program around Tell, here the terminal. `print` is what the library calls a text to show.

Now a program that uses the word.

Save this as `apps/bells/first.tell`:

    ring
    ring

Type:

    lua watch.lua apps/bells/first.tell bells

It prints:

    ding
    ding

Behind `watch.lua` stand the program and the app.

## 2. A value

A setting is a value that programs may change. This one says how loud the bell is.

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 3, uses = { "library" }, setup = function(app)
      app.setting { name = "loudness", kind = "number", from = 0, to = 10, start = 5, whole = true,
        help = "How loud the bell is." }

      app.word { name = "ring", help = "Lets the bell ring.", example = "ring",
        run = function() app.tell("print", "ding " .. app.text(app.program().loudness)) end }
    end }

It goes from 0 to 10, and it is 5 until a program says something else. `whole = true` means that there is one for the whole program. `app.program()` is the program, and it has the value. `app.text` makes a text of a value, as `print` shows it.

Save this as `apps/bells/first.tell`:

    ring
    loudness = 8
    ring

Type:

    lua watch.lua apps/bells/first.tell bells

It prints:

    ding 5
    ding 8

What if somebody writes 11? You wrote no check for that. Tell takes it from your description.

Save this as `apps/bells/loud.tell`:

    loudness = 11
    ring

Type:

    lua watch.lua apps/bells/loud.tell bells

It says:

    line 1: `loudness` is always a number from 0 to 10, and this is the number 11.

## 3. When somebody slips

People make mistakes. Tell finds them in your words as it does in its own. You do nothing for it.

What can't be done is a mistake. If Tell sees it ahead, the program doesn't begin. Some only show while it runs: step 5 has one.

Save this as `apps/bells/word.tell`:

    rign

Type:

    lua watch.lua apps/bells/word.tell bells

It says:

    line 1: There is no word `rign`. Did you mean `ring`? If it is a thing, put its lines under it, moved in.

What can be done, but maybe wasn't meant so, gets a remark. The program runs. Here nobody uses the name, and it looks like another one. Without that likeness Tell would say nothing.

Save this as `apps/bells/value.tell`:

    loudnes = 8
    ring

Type:

    lua watch.lua apps/bells/value.tell bells

It prints:

    ding 5

It says:

    remark, line 1: `loudnes` gets a value, but nothing ever uses it. Did you mean `loudness`?
    loudnes = 8
    ^^^^^^^

## 4. When you slip

You make the app, so you are the maker. Your mistakes are told to you, and never as if the person had made them.

First a slip in the description. Look at `exmaple`.

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 3, uses = { "library" }, setup = function(app)
      app.setting { name = "loudness", kind = "number", from = 0, to = 10, start = 5, whole = true,
        help = "How loud the bell is." }

      app.word { name = "ring", help = "Lets the bell ring.", exmaple = "ring",
        run = function() app.tell("print", "ding " .. app.text(app.program().loudness)) end }
    end }

Type:

    lua watch.lua apps/bells/first.tell bells

It says:

    lua: bells, word `ring`: there is no field `exmaple`. Did you mean `example`?

The app doesn't load, so you see this at once. Below it Lua adds a `stack traceback`: the way through the files. This page leaves that out.

Now a slip inside `run`. Look at `app.txet`.

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 3, uses = { "library" }, setup = function(app)
      app.setting { name = "loudness", kind = "number", from = 0, to = 10, start = 5, whole = true,
        help = "How loud the bell is." }

      app.word { name = "ring", help = "Lets the bell ring.", example = "ring",
        run = function() app.tell("print", "ding " .. app.txet(app.program().loudness)) end }
    end }

Type:

    lua watch.lua apps/bells/first.tell bells

It says:

    bells, word `ring`: bells: there is no part of `app` called `txet`. Did you mean `text`?
    line 1: Something went wrong in `ring` itself. It isn't your mistake.

The first line is for you. It names the app, the word and what is wrong, and the traceback has the line in your file. The last line is for the person. In a window they see only that one.

The next step puts the file right again.

## 5. Inside your program

So far a terminal ran our programs. Your own program can do it too: a game, a tool, a plugin. We call that the host.

A host can say what happens. For that the app has an event, `pull`: somebody pulls the rope. The word `pulled` tells it to programs. It says yes for one step, and `after step` it is no again. This is the whole app now.

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 3, uses = { "library" }, setup = function(app)
      app.setting { name = "loudness", kind = "number", from = 0, to = 10, start = 5, whole = true,
        help = "How loud the bell is." }

      app.word { name = "ring", help = "Lets the bell ring.", example = "ring",
        run = function() app.tell("print", "ding " .. app.text(app.program().loudness)) end }

      local pulled = false
      app.event { name = "pull", run = function() pulled = true end }
      app.on("after step", function() pulled = false end)
      app.word { name = "pulled", help = "Was the rope pulled just now?", example = "when pulled",
        gives = "yes or no", changes = "always", run = function() return pulled end }
    end }

`gives` says that `pulled` is a value, and of which kind. `changes = "always"` says that it changes by itself, so a `when` can wait for it.

Save this as `apps/bells/rope.tell`:

    loudness = 8
    ring
    when pulled
      ring
      wait 0.5s
      ring

And here is a host. It plays this program for two seconds and pulls the rope in the middle. Then it starts three others, and each has something wrong.

Save this as `apps/bells/host.lua`:

    local tell = dofile("tell.lua")
    local function show(what)
      return function(line, text) print(what .. ", line " .. tostring(line) .. ": " .. text) end
    end
    local run = tell.open { apps = { "bells" }, hears = {
      print = function(text) print("heard: " .. text) end,
      problem = show("problem"),
      remark = show("remark"),
    } }
    local function start(source)
      local ok, line, text = run:start(source)
      if not ok then show("not started")(line, text) end
    end

    local file = io.open("apps/bells/rope.tell")
    start(file:read("*a"))
    file:close()
    for _ = 1, 60 do run:step() end                  -- one second
    run:send("pull")
    for _ = 1, 60 do run:step() end                  -- one more

    start("rign")
    start("ring\nprint 10 / 0")
    start("loudnes = 3\nring")
    run:stop()

Type:

    lua apps/bells/host.lua

It prints:

    heard: ding 8
    heard: ding 8
    heard: ding 8
    not started, line 1: There is no word `rign`. Did you mean `ring`? If it is a thing, put its lines under it, moved in.
    heard: ding 5
    problem, line 2: Nothing can be divided by 0.
    remark, line 1: `loudnes` gets a value, but nothing ever uses it. Did you mean `loudness`?
    heard: ding 5

- `open` makes Tell ready. `hears` has what the host wants to hear: here what `print` says, and what is wrong.
- `start` begins a program. If the program can't begin, it gives `nil`, the line and what is wrong.
- `step` goes on by 1/60 of a second. A game with 60 pictures a second calls it once for each. If yours has more or less, take `go_to`: it stands in the next step.
- `send` says that something happened.
- `stop` ends it.

There are three ways to hear that something is wrong, and a host needs all three.

- `start` gives it back: nothing began.
- `problem`: it went wrong while the program runs. The rest of the program goes on.
- `remark`: it can be done, but maybe it wasn't meant so. Show it quietly beside its line, and never stop for it.

When a new program begins, what was said about the old one is over. So take the old problems and remarks away then: that is when you hear `begins`, or `replaced`, which comes in the next step. Behind the text, `start`, `problem` and `remark` also give the first and the last wrong letter, if they are known. If you don't listen to `problem` or `remark`, Tell prints them.

All that a host can hear stands under "own", and all that `run` can do under "run", both in [What a host can do](#what-a-host-can-do).

## 6. Change it while it runs

Somebody edits a program in your host while it runs. With `replace` only what they changed begins anew, and the rest goes on.

An app has to say that it can go along, with `goes_on = true`. Ours keeps nothing but the pull of the rope, and that comes from the host. So this is enough.

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 3, goes_on = true, uses = { "library" }, setup = function(app)
      app.setting { name = "loudness", kind = "number", from = 0, to = 10, start = 5, whole = true,
        help = "How loud the bell is." }

      app.word { name = "ring", help = "Lets the bell ring.", example = "ring",
        run = function() app.tell("print", "ding " .. app.text(app.program().loudness)) end }

      local pulled = false
      app.event { name = "pull", run = function() pulled = true end }
      app.on("after step", function() pulled = false end)
      app.word { name = "pulled", help = "Was the rope pulled just now?", example = "when pulled",
        gives = "yes or no", changes = "always", run = function() return pulled end }
    end }

Do your words change something in Lua that they need later, like a list of all bells? Then read [An app that keeps something](#an-app-that-keeps-something) before you write `goes_on`.

Here are two bells that count together. The small one rings every second, the big one twice as often. The host replaces the program at 1.3 seconds, while both of them wait. `go_to` goes on up to a time, and `tell.SECOND` is one second.

Save this as `apps/bells/tower.lua`:

    local tell = dofile("tell.lua")
    local OLD = [[
    rung = 0
    small
      repeat
        rung += 1
        print "small {rung}"
        wait 1s
    big
      repeat
        rung += 1
        print "big {rung}"
        wait 0.5s
    ]]
    local run = tell.open { apps = { "bells" }, hears = {
      print = function(text) print("heard: " .. text) end,
      begins = function() print("a program begins") end,
      replaced = function() print("a new program goes on") end,
    } }
    local function replace(source)
      local ok, line, text = run:replace(source)
      if not ok then print("not taken, line " .. line .. ": " .. text) end
    end
    run:start(OLD)
    run:go_to(1.3 * tell.SECOND)
    local new = OLD:gsub("big {", "BIG {")
    replace(new)
    run:go_to(2.4 * tell.SECOND)
    replace(new .. "late\n  print 10 / (rung - 9)")
    run:go_to(3.1 * tell.SECOND)
    run:reload("ring")

Type:

    lua apps/bells/tower.lua

It prints:

    a program begins
    heard: small 1
    heard: big 2
    heard: big 3
    heard: small 4
    heard: big 5
    a new program goes on
    heard: BIG 6
    heard: BIG 7
    heard: small 8
    heard: BIG 9
    not taken, line 13: Nothing can be divided by 0.
    heard: BIG 10
    heard: small 11
    a program begins
    heard: ding 5

- The small bell didn't notice anything. It rings at 2 seconds, neither twice nor never.
- The big one begins anew, right then. The count stays: nobody changed the line `rung = 0`.
- The third program is right as a text. It only goes wrong when it runs, since the new thing `late` finds the 9 that `rung` is by then. So it isn't taken, and the old one goes on as if nothing had been.
- `reload` begins all of it anew.

Which one do you take?

- `replace`, when somebody changes a program and it should go on.
- `reload`, when all of it should begin anew, but a wrong one shouldn't stop the old one.
- `start`, for a program that begins for the first time, or over again. One that can't begin changes nothing. But if its first lines go wrong when they run, it has taken over already: with `reload` the old one would go on.

This is what stays, in short:

- A thing whose lines mean the same goes on, also in the middle of a `wait`.
- A thing whose lines are different begins anew. The lines at the left edge count as one thing.
- What was reached stays, like the count here, unless somebody changed the line that gives it first.

All of it stands under [What goes on and what begins anew](#what-goes-on-and-what-begins-anew).

If one app doesn't say `goes_on = true`, `replace` does the same as `reload`: all of it begins anew. That is never wrong, so an app written before kit 3 needs no change.

`watch.lua` does this too: change a program while it runs, and save. After ctrl-C it asks whether to begin again: return begins with the file as it is now, and a second ctrl-C ends it. In the middle of a long calculation it does the same.

## 7. A test

A test plays a program and compares what comes out. It doesn't wait: a second takes no time in it. Each line begins with its time.

Save this as `apps/bells/tests.lua`:

    local PROGRAM = "loudness = 8\nring\nwait 1s\nring"
    return {
      small = { bells = { PROGRAM } },
      main = function(H)
        local lines = {}
        H.play("bells", PROGRAM, function(line) lines[#lines + 1] = line end, 2)
        local got = table.concat(lines, "\n")
        H.check("two rings, a second apart", got == "  0.00  ding 8\n  1.00  ding 8", got)
      end,
    }

Type:

    lua tests/host.lua main apps/bells

It prints:

    main: 2 checks, 0 failed

`H.play` takes the app, the program, a function for each line, and how many seconds to play. `H.check` takes a name, whether it is right, and what to show if it isn't. The second check is Tell's own: did the whole file run to its end?

`small` has the programs of the test, for a Lua that can't load text. `bash tests/one.sh apps/bells` tries four Luas at once, and `bash tests/get-luas.sh` gets those you don't have.

## 8. Before others get it

People write programs with your words, and those should go on working when you change the app. This writes down what your app brings.

Type:

    lua vocabulary.lua release bells

It prints:

    wrote apps/bells/vocabulary.txt

Do it again whenever you add something. If a change would break programs, it writes nothing and says why. [Change it later](#change-it-later) has what you may change.

This makes a page about your words, for people.

Type:

    lua vocabulary.lua page bells

It prints:

    wrote apps/bells/REFERENCE.md

Which Tell does your app need? The number behind `kit` says it, and you wrote it in the first step. Kit 3 came with Tell 1.2, kit 2 with 1.1 and kit 1 with 1.0. Where something on this page needs more than kit 1, it says so. An older Tell refuses your app. A newer Tell takes it, as long as the first number of Tell stays the same: see [what Tell promises you](#what-tell-promises-you).

That is a whole app. What follows is to look up.

# When you need it

Each part goes by itself. Where a part uses the app `bells`, it is the one that step 6 ends with.

- [A unit](#a-unit): your app counts time in something else than seconds.
- [A thing or a name](#a-thing-or-a-name): a value may be a thing of the program, or one of the names your app knows.
- [Which letter is wrong](#which-letter-is-wrong): a word takes a text with a little language of its own.
- [A host in another language](#a-host-in-another-language): your program isn't written in Lua.
- [A host that counts samples](#a-host-that-counts-samples): a plugin, or whatever needs the exact time.
- [An app that keeps something](#an-app-that-keeps-something): your words change something in Lua, and programs are replaced.
- [What goes on and what begins anew](#what-goes-on-and-what-begins-anew): all about `replace`.
- [Many objects](#many-objects): a level or an editor has the objects, each with its own values.
- [A folder of your own](#a-folder-of-your-own): your project and its apps don't stand in Tell's folder.
- [Without files](#without-files): your Lua has no `io` and no `require`.
- [Made ready ahead](#made-ready-ahead): programs start without the compiler.
- [An editor of your own](#an-editor-of-your-own): show which words fit while somebody types.
- [The same on every computer](#the-same-on-every-computer): not one digit may differ.
- [A word made of C++](#a-word-made-of-c): a struct of yours works out a part of a sound.

## A unit

Tell knows seconds. Your app may count time in something else. One swing of our bell is half a second.

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 3, goes_on = true, uses = { "library" }, setup = function(app)
      app.setting { name = "loudness", kind = "number", from = 0, to = 10, start = 5, whole = true,
        help = "How loud the bell is." }
      app.unit { name = "swing", shown = "swings", seconds = function() return 0.5 end }

      app.word { name = "ring", help = "Lets the bell ring.", example = "ring",
        run = function() app.tell("print", "ding " .. app.text(app.program().loudness)) end }

      local pulled = false
      app.event { name = "pull", run = function() pulled = true end }
      app.on("after step", function() pulled = false end)
      app.word { name = "pulled", help = "Was the rope pulled just now?", example = "when pulled",
        gives = "yes or no", changes = "always", run = function() return pulled end }
    end }

Save this as `apps/bells/swing.tell`:

    loudness = 8
    ring
    wait 2swings
    ring
    print "{clock.passed} s"

Type:

    lua watch.lua apps/bells/swing.tell bells

It prints:

    ding 8
    ding 8
    1 s

And a wrong unit:

Save this as `apps/bells/unit.tell`:

    wait 2swigns

Type:

    lua watch.lua apps/bells/unit.tell bells

It says:

    line 1: There is no unit `swigns` here. Tell knows only `s`, `ms`, `swings` and `%`.

## A thing or a name

A value may be of more than one kind. Say an app of its own sends the sound of a bell into a thing of the program, or to a place that the app knows by a name. One of those names, `echo`, is a word too: that is fine. `takes` lists the values behind a word, each with its name and its kind. `whole = true` means whole numbers only here, for it is about a value of a word and not about a setting. `run` gets `me`, who does the word, and then these values.

Save this as `apps/hall/words.lua`:

    return { name = "hall", kit = 3, uses = { "library" }, setup = function(app)
      app.word { name = "echo", help = "Lets the bell echo.", example = "echo 3",
        takes = { { "times", "number", from = 1, whole = true } },
        run = function(me, times) app.tell("print", app.text(times) .. " echoes") end }

      app.word { name = "send", help = "Sends the sound somewhere.", example = "send echo",
        takes = { { "where", "thing name", choices = { "echo", "outside" } } },
        run = function(me, where)
          local what = app.kind(where) == "thing" and "the thing " or "the name "
          app.tell("print", what .. app.text(where))
        end }
    end }

Save this as `apps/hall/send.tell`:

    hall
      seats = 90
    outside
      trees = 3
    echo 3
    send hall
    send echo
    send outside

Type:

    lua watch.lua apps/hall/send.tell hall

It prints:

    3 echoes
    the thing hall
    the name echo
    the thing outside

`outside` is a name of the app, but this program has a thing called so. What the person made goes first.

## Which letter is wrong

Some words take a text with a little language of its own, like the bells to ring. You know which letters are right, so you say it. A value may have a `check`: a function that gets the text. It gives nothing if all is right. Else it gives what is wrong, and the first and the last wrong letter in the text.

Save this as `apps/tunes/words.lua`:

    local function bells(text)
      for at, bell in text:gmatch("()(%S+)") do
        if not bell:find("^[a-g]$") then
          return "There is no bell `" .. bell .. "`. They go from a to g.", at, at + #bell - 1
        end
      end
    end

    return { name = "tunes", kit = 3, uses = { "library" }, setup = function(app)
      app.word { name = "play", help = "Rings one bell after another.", example = 'play "c e g"',
        takes = { { "bells", "text", check = bells } },
        run = function(me, text)
          local place = app.place("bells")
          for at, bell in text:gmatch("()(%S+)") do
            local where = "not typed there"
            if place and place.from then
              where = "line " .. place.line .. ", letter " .. place.from + at - 1
            end
            app.tell("print", bell .. ": " .. where)
          end
        end }
    end }

Here is a wrong bell under a `when`. That one never happens.

Save this as `apps/tunes/wrong.tell`:

    n = 1
    play "c e g"
    when n > 5
      play "c x e"

Type:

    lua watch.lua apps/tunes/wrong.tell tunes

It says:

    line 4: There is no bell `x`. They go from a to g.
      play "c x e"
              ^

Tell looks at every text that is typed behind your words before the program begins. So the wrong one is told at once, and no bell has rung yet.

And where does a right text stand? `app.place` knows it while your word runs. So you could light up each letter as its bell rings.

Save this as `apps/tunes/where.tell`:

    play "c e"
    x = "g"
    play x

Type:

    lua watch.lua apps/tunes/where.tell tunes

It prints:

    c: line 1, letter 7
    e: line 1, letter 9
    g: not typed there

The last text comes from a name, so it stands nowhere behind `play`. Its `check` is asked when the word gets it. All answers of `app.place` stand under "inside".

The example `chimes` in `apps/` does all of this, and prints what it rings.

## A host in another language

Is your host written in another language? Then start `player.lua` and talk to it in lines. Behind it stand Tell's folder, the program and the app. Three lines go in here: `step 1`, `pull` and `step 40`.

Type:

    printf 'step 1\npull\nstep 40\n' | lua player.lua . apps/bells/rope.tell bells

It prints:

    print ding 8
    end
    print ding 8
    print ding 8
    end

Each `end` closes the answer to one `step`. The first `step` starts the program. What is wrong comes in lines too.

Type:

    printf 'step 1\n' | lua player.lua . apps/bells/value.tell bells

It prints:

    remark 1 `loudnes` gets a value, but nothing ever uses it. Did you mean `loudness`?
    marks 1 7
    print ding 5
    end

- `mistake`, `problem` and `remark` come with the line and a text. `mistake` means that this program can't start.
- `marks` comes right behind one of these, with the first and the last wrong letter, if they are known. If your app tells something called `marks`, only that comes.
- The file was saved? Send `go-on`: that is `replace`, and `loaded` comes back, in the answer to the next `step`. Send `start-over` to begin all of it anew: that is `reload`, and `again` comes back. Both take the file as it is now. If the new program is wrong, also if that only shows in its first moment, `mistake` comes back instead and the old one goes on. At `loaded` and `again` the old problems and remarks are over.
- `load` is an older line: like `start-over` it is `reload`, but `loaded` comes back. Tell 1.1 knows only this one.
- No event of an app has a `-` in its name. So a line of Tell's own that is new since 1.2 has one, and never meets an event of yours.
- A program that calculates gives no answer until it is done. Give it time before you end it: what somebody reached would be gone. A line you send meanwhile is read as soon as it answers.

All lines there are stand at the top of `player.lua`.

## A host that counts samples

A plugin counts samples, not steps, and gets them in blocks. `go_to` goes on up to a time, and `send_at` says when something happened, also in the middle of a block.

Save this as `apps/bells/blocks.lua`:

    local tell = dofile("tell.lua")
    local RATE, PULL = 48000, 700                    -- samples in a second, and the one where the rope is pulled
    local SAMPLE = tell.SECOND / RATE
    local file = io.open("apps/bells/rope.tell")
    local source = file:read("*a")
    file:close()

    local function play(size)
      local run
      local function heard(text) print(("%s at sample %d"):format(text, run:reached() / SAMPLE)) end
      run = tell.open { apps = { "bells" }, hears = { print = heard } }
      run:start(source)
      for from = 0, RATE - 1, size do
        local to = from + size
        if PULL >= from and PULL < to then run:send_at(PULL * SAMPLE, "pull") end
        run:go_to(to * SAMPLE)
      end
    end
    print("blocks of 512")
    play(512)
    print("blocks of 64")
    play(64)

Type:

    lua apps/bells/blocks.lua

It prints:

    blocks of 512
    ding 8 at sample 0
    ding 8 at sample 700
    ding 8 at sample 24700
    blocks of 64
    ding 8 at sample 0
    ding 8 at sample 700
    ding 8 at sample 24700

The rope is pulled at sample 700, and the bell rings at sample 700. Half a second later is 24000 samples more. The size of the blocks changes nothing.

## An app that keeps something

Say a word hangs up a sign, and your app keeps all signs in a table. Now somebody replaces the program. The lines of a thing begin anew, they hang up their sign again, and now it hangs there twice. A thing that isn't in the program any more leaves its sign behind, and so does a program that isn't taken.

There are three helpers for that. What words change goes into `app.memory()`: if a new program isn't taken, all in it is again as it was. `app.on("anew", fn)` tells you which thing begins anew, and `app.on("gone", fn)` which one is gone, so you can forget what its lines did.

Here is an app of its own that does it. It uses our bells.

Save this as `apps/signs/words.lua`:

    return { name = "signs", kit = 3, goes_on = true, uses = { "bells" }, setup = function(app)
      local kept = app.memory()
      kept.signs = {}
      app.word { name = "sign", help = "Hangs up a sign.", example = 'sign "mind the bell"',
        takes = { { "words", "text" } },
        run = function(me, words) table.insert(kept.signs, { who = me, words = words }) end }
      local function forget(thing)
        for i = #kept.signs, 1, -1 do
          if kept.signs[i].who == thing then table.remove(kept.signs, i) end
        end
      end
      app.on("anew", forget)
      app.on("gone", forget)
      app.offers { name = "signs", run = function()
        local all = {}
        for i, s in ipairs(kept.signs) do all[i] = s.words end
        return table.concat(all, ", ")
      end }
    end }

The host sees the signs with `look`, for the app `offers` them.

Save this as `apps/signs/host.lua`:

    local tell = dofile("tell.lua")
    local OLD = [[
    small
      sign "small"
      ring
    big
      sign "big"
    ]]
    local run = tell.open { apps = { "signs" }, hears = { print = print } }
    run:start(OLD)
    print(run:look("signs"))
    print(run:replace((OLD:gsub("ring", "loudness = 8\n  ring"))))
    print(run:look("signs"))
    print(run:replace(OLD .. '  sign "wrong"\n  print 1 / 0'))
    print(run:look("signs"))
    print(run:replace('big\n  sign "big"'))
    print(run:look("signs"))

Type:

    lua apps/signs/host.lua

It prints:

    ding 5
    small, big
    ding 8
    true
    big, small
    nil	7	Nothing can be divided by 0.
    big, small
    true
    big

- The sign of `big` hangs there once, for it goes on. That of `small` went away and came again, so it stands behind the other.
- The third program isn't taken, and its sign is gone with it.
- The last one has no `small` any more, so that sign is gone too.

## What goes on and what begins anew

This is all about `replace`. Step 6 has it in short.

This goes on:

- each thing whose lines mean the same, also in the middle of a `wait`, a question or a `repeat`. Notes, empty lines and other things around it don't count.
- what happened in the host, like a key that is held.

- a thing that does a word from the left edge, when the lines under its `teach` are different now. If it is in the middle of that word, it does the rest of it with the old lines. The next time it does the new ones.

This begins anew:

- each thing whose lines are different now. Each copy of it stays the thing it is, for whoever holds it.
- the left edge as a whole, when anything in its own lines is different. The lines under a `teach` count too, there and in a thing: they are lines of its own.
- what the lines of these had made with a word like `make`: that goes. The first lines make theirs again. What a `when` or an `every` had made is gone: the coins of an `every 1s` come again one by one. And a thing that isn't in the program any more goes.

What begins anew does its first lines exactly as at a start, with the values they give. When they come to their first wait or to their end, what was reached comes back.

- `n = 0`, then `repeat while n < 5` with `n += 1` in it: the loop goes round 5 times again, whatever `n` is by now. Then `n` is again what it was.
- Meanwhile everybody else sees what was reached, and what they change stays. So in the tower of step 6 the big bell's `rung += 1` counts on from there, for `rung` belongs to the left edge.
- Reached means: it is different by now from what it was at that wait or end the last time. And all the first lines that give it have to be the same, also those in a word they do. `score = 10` in place of `score = 0` counts.
- A list that they fill isn't filled twice. If things that they make stand straight in it, it loses the old ones, and the new ones go to its end: `apple, coin, sword` becomes `apple, sword, coin`.
- If such things are deeper, in a list in a list, or are kept by a name (`team."red" = me`), nobody can say which new one belongs where. Then the whole value begins anew, and what was changed in it is lost.

And this you might not expect:

- The things that these lines make, and each thing whose own lines are different, begin just now. So they see what was reached of all others. Say the left edge counts `i` up to 3 and makes a foe each time, and the foe has the line `x = i * 100`. Change only the foe's color, and all three stand at 300. If `x = i * 100` stands under `make foe`, each stays where it is.
- `move right 100 1s` in the first lines takes time, so it goes on from where the cat is by now: with each change of the cat it walks 100 further.
- What is given after a wait is given again: `wait 1s` and then `color = red` makes it red, whatever it is by now.
- After a wait the lines go on with what was reached. So a clock goes on, but `wait 1s` and then `bag += "apple"` puts in a second apple. And a `repeat` that ends with `stop` takes a step for each round, so from its second round on it goes by what was reached. If it stops when `n is 5`, and `n` is 5 already, it goes past that and never stops, though nobody changed `n`. Ask `n > 4` there. The same goes for `repeat while n is not 5` if a `wait` in it comes before `n += 1`.
- A `when` that is true does its lines again when it begins anew. If they say `speed += 1`, that is once more.
- A thing whose lines add to somebody else's value adds to it again when it begins anew: with `score += 1` in the coin there is one point more.
- A thing that removed itself doesn't come back when its lines are changed. It comes again when the lines that made it begin anew, or when all of it does.
- A program that isn't taken has used up the chance it asked for. The dice of the old one fall in another way then.
- If a program that isn't taken wrote a file, that stays written.

## Many objects

In an editor of levels, or a game, the objects are the host's: three bells here, a rope there, each with its own values. One program says what a bell does. Your app puts the bells into it, and each has a card: first values of its own.

Say the host keeps its level in a Lua table. Each object has a name, a card and a place `x`, and on the rope's card stands which bell it pulls. A second app brings it to the program. It uses our bells.

Save this as `apps/level/words.lua`:

    return { name = "level", kit = 3, goes_on = true, uses = { "bells" }, setup = function(app)
      local level = {}                                 -- the host's own table
      local thing_of, number_of = app.memory(), app.memory()
      app.event { name = "level", takes = { { "objects", "any" } }, lasts = true,
        run = function(objects) level = objects end }

      -- `n` comes from `app.put`. A part has none, and is where its thing is
      app.on("new", function(thing, n) number_of[thing] = n end)
      local function object_of(thing)
        while app.outer(thing) do thing = app.outer(thing) end
        return level[number_of[thing]] or {}
      end
      app.setting { name = "x", kind = "number", start = 0, help = "How far to the right it is.",
        get = function(thing) return object_of(thing).x end,
        set = function(thing, value) object_of(thing).x = value end }
      app.setting { name = "weight", kind = "number", start = 5, from = 1, to = 50,
        help = "How heavy it is." }
      for _, name in ipairs { "brass", "silver", "iron" } do
        app.value { name = name, sort = "metal" }
      end

      local function with(n, what, ...)                -- does it with object n, and says why not
        local thing, r, why = thing_of[n], nil, "The program has no lines for this object."
        if thing then r, why = what(thing, ...) end
        if why then app.tell("print", why) end
        return r
      end
      local function card_of(n)                        -- in Tell's values
        local card = {}
        for name, v in pairs(level[n].card) do
          if type(v) == "table" then v = thing_of[v.object] or app.nothing end
          card[name] = v
        end
        for _, row in ipairs(app.card(level[n].name) or {}) do
          for _, v in ipairs(row.choices or {}) do
            if v.name == card[row.name] then card[row.name] = v end
          end
        end
        return card
      end
      local function put_all()                         -- first all of them, for a card may hold any
        for n, object in ipairs(level) do
          thing_of[n] = thing_of[n] or app.put(object.name, nil, n)
        end
        for n in ipairs(level) do
          if thing_of[n] and not app.gone(thing_of[n]) then with(n, app.change, card_of(n)) end
        end
      end
      app.puts(function() return true end)             -- what isn't in the level isn't there
      app.on("start", put_all)
      app.on("replaced", put_all)                      -- there may be lines now for one that had none

      app.event { name = "let", takes = { { "object", "number" }, { "word", "text" } },
        run = function(n, word) with(n, app.let, word) end }
      app.event { name = "edit", takes = { { "object", "number" }, { "name", "text" }, { "value", "any" } },
        run = function(n, name, value)
          local card = level[n].card
          local was = card[name]
          card[name] = value
          if not with(n, app.change, card_of(n)) then card[name] = was end
        end }
      local function shown(v) return v == nil and "-" or app.text(v) end
      app.event { name = "show", takes = { { "object", "number" } }, run = function(n)
        for _, row in ipairs(with(n, app.card) or {}) do
          app.tell("print", ("%s, line %d, %s: typed %s, on the card %s, now %s"):format(row.name, row.line,
            row.kind or "any kind", shown(row.start), shown(row.card), shown(row.now)))
        end
      end }
      app.offers { name = "bells", run = function()    -- the numbers of those that are there
        local r = {}
        for i, bell in ipairs(app.things("bell")) do r[i] = number_of[bell] end
        return r
      end }
    end }

Save this as `apps/level/host.lua`:

    local tell = dofile("tell.lua")
    local PROGRAM = [[
    bell
      tone = "c"
      times = 1
      weight = 5
      made_of = brass
      teach strike
        repeat times
          print "{tone}"
          wait 0.5s
      teach back
        x = 10
      when x > 100
        print "{tone} is far away"
    rope
      my_bell = nothing
      teach pull
        tell my_bell strike
    ]]
    local LEVEL = {
      { name = "rope", x = 0, card = { my_bell = { object = 3 } } },
      { name = "bell", x = 10, card = {} },
      { name = "bell", x = 20, card = { tone = "e", times = 2, made_of = "silver" } },
      { name = "bell", x = 30, card = { tone = "g" } },
    }
    local options = { apps = { "level" }, hears = { print = print } }
    local run = tell.open(options)
    run:send("level", LEVEL)
    run:start(PROGRAM)
    local function go() run:go_to(run:reached() + 2 * tell.SECOND) end
    run:send("let", 1, "pull")
    run:send("let", 1, "pul")
    go()
    run:send("show", 3)
    go()
    print("another tone on the card")
    run:send("edit", 3, "tone", "f")
    run:send("let", 1, "pull")
    go()
    print("another place in the level")
    LEVEL[2].x = 150
    go()
    run:send("let", 2, "back")
    go()
    print("the bell is at " .. LEVEL[2].x)
    print("other lines for all bells")
    run:replace((PROGRAM:gsub('print "{tone}"', 'print "ding {tone}"')))
    for n = 2, 4 do run:send("let", n, "strike") end
    go()
    print("a line with another name")
    run:replace((PROGRAM:gsub("times", "often")))
    run:send("let", 3, "strike")
    go()

Type:

    lua apps/level/host.lua

It prints:

    e
    `rope` knows no word `pul`. Did you mean `pull`?
    e
    tone, line 2, text: typed c, on the card e, now e
    times, line 3, number: typed 1, on the card 2, now 2
    weight, line 4, number: typed 5, on the card -, now 5
    made_of, line 5, metal: typed brass, on the card silver, now silver
    another tone on the card
    f
    f
    another place in the level
    c is far away
    the bell is at 10
    other lines for all bells
    ding c
    ding f
    ding g
    ding f
    a line with another name
    No line straight in `bell` gives `times` a value.
    f

- `app.puts` says which things your app puts there. Such a thing doesn't begin by itself, so without a bell in the level there is none.
- `app.put` gives you the thing, and you keep it to know which one you mean. Keep it in a `memory()` and not in the host's own table: a new program that isn't taken puts its things too, and they would stay there.
- The lines of one that is put begin when those of all other things do. The rope comes before the bell that it pulls, and that is fine.
- Put things at `start`, and at `replaced` those that are missing. Maybe the first program had no lines for a bell.
- If something can't be done, a text says why. So look at it each time, as `with` does here.
- The last program calls `times` another name. The cards still have the old one: all else on them is done, and `why` says which name has no line. It waits on the card, and has its value again as soon as a line gives that name.
- A thing on a card of the host is a number here, so a level can be written to a file.
- `app.change` gives a thing another card while the program runs. The lines don't begin anew. What was told as a problem before says nothing any more, so your host hears `changed` and takes the old ones away. A problem is told again if its lines go wrong again. If those lines had already ended, it isn't, for they don't go on: then the message is gone, though nobody mended the line.
- `app.taught` gives the words of a thing, so an editor can offer them for `app.let`.
- `replace` leaves every bell with its card. If somebody writes `bel` by mistake and saves, all bells go, and with the name right again the same ones come back.

### Where a card counts

There is one rule for a card: **a value on a card stands where the typed one would stand**, in the first line `name = ...` straight in the lines of the thing. All else follows from it. `times = 1` and then `times += 2` makes 4 with a 2 on the card, and `n = ask "?"` asks nobody. A setting without such a line, like a place, is there from the start.

### A value that is in the host

The place of a bell belongs to the level: whoever drags the bell there changes it, and nobody tells the program. So `x` has `get` and `set`. Tell never keeps a value of it. Each time a line asks, `get` looks it up, so `when x > 100` notices with the next step. Each time a line gives one, `set` writes it.

- `get` is asked very often: by 500 bells with that `when`, 500 times in each step. So it has to be quick, and within one moment it always says the same. It can't wait. Such a `when` costs some three times as much as one that asks a value which Tell keeps: 500 of them take 0.33 ms in a step, and not 0.12 (Lua 5.4 on an M4 Pro, with a Lua table as the host, 2026-12-26).
- Both ways are checked like a typed value. If `get` gives something wrong, that is your mistake and not the person's.
- While a program is tried that may still turn out wrong, nothing reaches the host by `set` or `app.tell`. That waits until the program is taken, and is gone if it isn't. Only a file that it writes is written. But your functions for `new` and `gone` do run then. So keep in a `memory()` which object is which thing, and throw an object away only when the host hears of it by `app.tell`.
- The parts of a thing don't move along by themselves. The host has the place, so it moves them, and `app.outer` says what a part belongs to.
- A thing that is taken away keeps the last value. `get` isn't asked for it any more.
- If a word of yours looks at such a value, and a `when` may ask that word, it needs `changes = "always"`.

### A card in an editor

Each row of a card says which field it needs. These are the rows before a program runs, and the things there are come from the one that does.

Save this as `apps/level/fields.lua`:

    local tell = dofile("tell.lua")
    local options = { apps = { "level" }, hears = { print = print } }
    local PROGRAM = [[
    bell
      tone = "c"
      weight = 5
      made_of = brass
      loud = no
      half = weight / 2
      teach strike
        print tone loud half
    rope
      my_bell = nothing
      teach pull
        tell my_bell strike
    ]]
    local run = tell.open(options)
    run:send("level", { { name = "rope", card = {} }, { name = "bell", card = {} },
      { name = "bell", card = {} } })
    run:start(PROGRAM)

    local function field(row)
      local from = row.from or row.above
      if row.choices then return "a list of names: " .. table.concat(row.choices, ", ")
      elseif row.kind == "thing" then
        return "a list of things: nothing, " .. table.concat(run:look("bells"), ", ")
      elseif row.kind == "number" and from and row.to then
        return ("a slider from %g to %g"):format(from, row.to)
      elseif row.kind == "number" or row.kind == "text" then return "a " .. row.kind .. " to type"
      elseif row.kind == "yes or no" then return "a box to tick" end
      return "no field"
    end
    local program = tell.compile(options, PROGRAM)
    for _, name in ipairs { "bell", "rope" } do
      for _, row in ipairs(program.cards[name]) do print(row.name, field(row)) end
      for _, word in ipairs(program.taught[name]) do print(word.name, "a button") end
    end

Type:

    lua apps/level/fields.lua

It prints:

    tone	a text to type
    weight	a slider from 1 to 50
    made_of	a list of names: brass, silver, iron
    loud	a box to tick
    half	no field
    strike	a button
    my_bell	a list of things: nothing, 2, 3
    pull	a button

- `from`, `above` and `to` are the limits of a setting. A value of the person's own has none, so there is no slider for it.
- `choices` are the names of an app for that kind, in the order in which the app brings them. In `app.card` they are the values themselves, each with its `name`, so you can put the picked one on the card. `card_of` above does it.
- Which things there are to pick from says `app.things`. It takes any name of a thing, so you may also offer all of them.
- No kind, or one that you have no field for? Then show what is there, and leave it to the lines.
- What somebody types may still be refused. Say why, beside the field.

The example `scene` in `apps/` has all of this in a window: it also adds things and takes them away.

### One certain thing

How does somebody hold one certain bell? If it is there already, they write `my_bell = nothing`, and your app puts the picked one on the card. When that one is taken away, `my_bell is nothing` is true. If nothing was picked, `tell my_bell strike` says so: "`my_bell` is nothing, so nobody does `strike`."

If a line of the program makes the bell, the word that brings it can give it back. For that it says `gives = "thing"`.

Save this as `apps/hang/words.lua`:

    return { name = "hang", kit = 3, uses = { "library" }, setup = function(app)
      app.word { name = "hang", help = "Hangs up one more.", example = "hang bell",
        gives = "thing", takes = { { "what", "new thing" } },
        run = function(me, what) return app.new(what, me) end }
    end }

Save this as `apps/hang/first.tell`:

    mine = hang bell
      tone = "g"
    hang bell
    mine.tone = "{mine.tone} sharp"
    each bell b
      print b.tone
    bell
      tone = "c"

Type:

    lua watch.lua apps/hang/first.tell hang

It prints:

    g sharp
    c

`mine` is that one bell and no other. The word may still stand alone, and either way the lines under it are about the new one.

This a card can't tell:

- the `kind` of `my_bell = nothing`, if the lines of the thing don't show it. `tell my_bell strike` and `my_bell.tone` do, but `print my_bell` doesn't, nor does `my_bell.count`, for a list has one too. If they show two kinds, there is none either.
- a value that has to be worked out, like `half = times / 2`. It has a row without a `start`.
- a name that begins only under an `if`, in a loop or in a `when`: it has no row, and a card can't give it.

## A folder of your own

`tell.lua` looks for apps in the folder `apps` beside it, and nowhere else. But your project may stand anywhere, with its own words, and Tell in it or beside it as you got it. Then take `inside.lua`. It gives a function that is asked for each file, by its name without `.lua`, so you say where each of them is.

Here the project is the folder `boats`, with an app of its own.

Save this as `boats/horn.lua`:

    return { name = "horn", kit = 3, uses = { "library" }, setup = function(app)
      app.word { name = "honk", help = "Sounds the horn.", example = "honk",
        run = function() app.tell("print", "honk") end }
    end }

Save this as `boats/main.lua`:

    local TELL = "."                                 -- where Tell's folder is
    local MINE = { ["apps/horn/words"] = "boats/horn.lua" }

    local function get(name)
      local file = io.open(MINE[name] or TELL .. "/" .. name .. ".lua", "rb")
      if not file then return nil end
      local text = file:read("*a")
      file:close()
      return text
    end
    local tell = dofile(TELL .. "/inside.lua")(get)
    local run = tell.open { apps = { "horn" }, hears = { print = print } }
    run:start("honk")

Type:

    lua boats/main.lua

It prints:

    honk

- Both paths go from the folder in which your program was started.
- An app is asked for as `apps/NAME/words`, and its other files as `apps/NAME/FILE`.
- Tell opened like this has no files by itself: see `files` in the next part.
- The commands of this page, like `watch.lua` and `vocabulary.lua`, only find apps in Tell's own `apps`. For those put a link to your app there.

## Without files

Some programs give Lua no files: no `io`, no `dofile`, no `require`. Then hand Tell its files yourself. The file `inside.lua` gives a function for that, and it takes a function of yours. Yours is asked for each file by its name without `.lua`, like `"need"`, `"compiler/pieces"` or `"apps/bells/words"`, and gives the text of that file. What comes back is the same `tell` as from `tell.lua`.

This host gets the names of all files, reads them, and then throws away everything about files. Yours may have the texts inside from the start.

Save this as `apps/bells/bare.lua`:

    local texts = {}
    for path in io.lines() do
      local file = io.open(path)
      texts[path:gsub("%.lua$", "")] = file:read("*a")
      file:close()
    end
    local load = loadstring or load
    io, dofile, require, package = nil, nil, nil, nil

    local function get(name) return texts[name] end
    local tell = load(get("inside"), "=inside.lua")()(get)
    local programs = { ["tools.tell"] = "teach twice\n  ring\n  ring" }
    local run = tell.open { apps = { "bells" },
      files = { read = function(name) return programs[name] end },
      hears = { print = function(text) print("heard: " .. text) end,
        problem = function(line, text) print("line " .. line .. ": " .. text) end } }
    run:start('use "tools"\nloudness = 2\ntwice')
    run:start('write "notes.txt" "two bells"')

Type:

    find *.lua compiler kit apps -name '*.lua' | lua apps/bells/bare.lua

It prints:

    heard: ding 2
    heard: ding 2
    line 1: This program can read files here, but not write them.

- Give whatever file is asked for, and don't count on the names. `nil` means that you haven't got it, and Tell says which one it was.
- `files` has the programs that `use` brings. `read` is asked for `"tools.tell"`. Without `files` there are none.
- The words for files ask the same `files`, so you say what a program may do. With `read` alone it can `read` and `load`, but not `write`, `append`, `save`, `delete` or `rename`. If it tries, the person is told, as here. What each function gets and gives stands under "open".
- Can your Lua not load a text, as in many games? Then your function may give what the file gives, like `require` does. There a program has to be made ready ahead: see below.

This is all that Tell needs of Lua:

`coroutine`, `error`, `getmetatable`, `ipairs`, `math`, `next`, `os`, `pairs`, `pcall`, `print`, `rawget`, `rawset`, `select`, `setmetatable`, `string`, `table`, `tonumber`, `tostring`, `type`, `xpcall`

Of `os` it takes only `clock`, `date`, `time`. To load a text it needs `load`, or `loadstring` in Lua 5.1, which also needs `unpack`. An app of yours may need more.

Tell takes `debug` too, if it is there. Without it a mistake that happens while the program runs has no line (you get `nil` for it), and the same mistake twice in one thing is told once. And what `bug` tells has no traceback. A mistake that Tell finds before the program begins keeps its line.

## Made ready ahead

Reading a program takes the compiler, and some time. You can do that part ahead, keep what comes out as a file, and ship that. Whoever starts it needs nothing of the folder `compiler`.

This makes one.

Save this as `apps/bells/make.lua`:

    local tell = dofile("tell.lua")
    local source = "loudness = 8\nring\nwait 0.5s\nring"
    local text, line, wrong = tell.ready({ apps = { "bells" } }, source)
    if not text then error("line " .. line .. ": " .. wrong) end
    local file = io.open("apps/bells/song.lua", "w")
    file:write(text)
    file:close()
    print("made apps/bells/song.lua")

And this starts it. Its function gives nothing of the compiler.

Save this as `apps/bells/play.lua`:

    local function get(name)
      if name:find("^compiler") then return nil end    -- not here
      return dofile(name .. ".lua")
    end
    local tell = dofile("inside.lua")(get)
    local run = tell.open { apps = { "bells" }, hears = {
      print = function(text) print("heard: " .. text) end,
    } }
    local ok, line, text = run:start(dofile("apps/bells/song.lua"))
    if ok then run:go_to(tell.SECOND) else print("not started: " .. text) end

Type:

    lua apps/bells/make.lua && lua apps/bells/play.lua

It prints:

    made apps/bells/song.lua
    heard: ding 8
    heard: ding 8

`start`, `reload` and `replace` take the text of a program, or what such a file gives. You may start the same one as often as you like.

It fits only the Tell and the words that it was made ready for. Let the bell be louder than before: `loudness` goes to 20 now. (The unit `swing` is that of the part "A unit".)

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 3, goes_on = true, uses = { "library" }, setup = function(app)
      app.setting { name = "loudness", kind = "number", from = 0, to = 20, start = 5, whole = true,
        help = "How loud the bell is." }
      app.unit { name = "swing", shown = "swings", seconds = function() return 0.5 end }

      app.word { name = "ring", help = "Lets the bell ring.", example = "ring",
        run = function() app.tell("print", "ding " .. app.text(app.program().loudness)) end }

      local pulled = false
      app.event { name = "pull", run = function() pulled = true end }
      app.on("after step", function() pulled = false end)
      app.word { name = "pulled", help = "Was the rope pulled just now?", example = "when pulled",
        gives = "yes or no", changes = "always", run = function() return pulled end }
    end }

Type:

    lua apps/bells/play.lua

It prints:

    not started: The words of `bells` aren't the ones this program was made ready for. It has to be made ready again from its text.

Nothing began, and if an old program runs, it goes on. So make it ready again.

Type:

    lua apps/bells/make.lua && lua apps/bells/play.lua

It prints:

    made apps/bells/song.lua
    heard: ding 8
    heard: ding 8

- Make it again with each new Tell, and whenever words, values, settings or units of an app are others, or an app came or went. Tell says so if you forget.
- Another `help`, `example` or hint changes nothing. Tell can't see what you changed inside `run`: the program goes on and does the new thing. Nor inside a `check`: a text that only the new one refuses is told when its line has its turn.
- Remarks aren't in the file, and nobody hears them when it starts. `tell.ready` gives them to you behind the text, as a list, so show them when you make it.
- The file is Lua, and it can do whatever Lua can. So only start one that you made yourself.

## An editor of your own

While somebody types, Tell knows which words fit at that place. `tell.typing` gives you a function for it. It takes the program as it is just now, finished or not, and how many bytes of it stand before the caret.

Save this as `apps/bells/typing.lua`:

    local tell = dofile("tell.lua")
    local fits = tell.typing { apps = { "bells" } }
    local program = "loudness = 8\nr"
    local found = fits(program, #program)
    print("in place of all after byte " .. found.from)
    for _, row in ipairs(found.list) do
      print(row.name .. ": " .. row.help .. " " .. row.example)
    end

Type:

    lua apps/bells/typing.lua

It prints:

    in place of all after byte 13
    ring: Lets the bell ring. ring
    rename: Gives a file another name. rename "notes.txt" "old notes.txt"
    run: Does a taught word by its name, so that name can stand in a value. run "jump"
    repeat: Does its lines so many times. Without a number: forever. repeat 4

- `from`: how many bytes stand before the word that is being typed. What somebody picks takes its place.
- `comes`: should the list come by itself? If not, show it only when somebody asks for it.
- `list`: a row for each word that fits, the likeliest first. Each has `name`, `help`, `example` and `kind`.
- `kind` says whose word it is, so you can give it a color: `tell` for Tell's own, `app` for one of an app, `thing` for a thing of the program, and `own` for another name in it. `typed` is no word: it shows how to type a value that belongs there, like `2s`, and what that value is.

It never runs the program. With `folder` it also knows the words of a program that this one uses.

Is your editor written in another language? Then start `typing.lua` and talk to it in lines. All lines there are stand at the top of that file. In a line, `\s` is a space.

Type:

    printf 'look 1 7 when pu\n' | lua typing.lua . bells

It prints:

    list 1 5 yes
    row app pulled Was\sthe\srope\spulled\sjust\snow? when pulled
    end

## The same on every computer

However you cut time, the same comes out. Three things can still differ from one computer to the next, and you can bring your own for each.

- Chance: bring `chance`, a function that is called like `math.random` and gives the same row of numbers each time.
- Sines, roots and powers: their last digit may differ. Bring `maths`.
- A long calculation lets the others have a turn every now and then, and one that can't is stopped after 5 seconds. A slow computer gets less far in that time. Bring `patience = tell.patience.by_rounds(1000, 100000)`: it counts rounds, not seconds. After the first number the others get a turn, and after the second Tell gives up.

The step must be the same too: a `while` without a wait goes round once in each step.

## A word made of C++

Is there something that you have in C++ already, or that no line of Tell can say? Then a struct of yours can work a word out in a sound. A sound is a program with a line `every sample`: `SOUND.md` shows how to write one and how to make C++ of it. It is the same struct while the sound is tuned and in what you ship.

    app.word { name = "warm", help = "Makes it warmer.", example = "sound = warm sound 2",
      takes = { { "number", "number" }, { "strength", "number" } }, gives = "number",
      sound = "own part", made_of = "warm.h Warm", run = function() end }

The header is found as `#include "warm.h"` finds it. The struct may have a namespace: `"warm.h plumtree::Warm"`. The word takes one to four values, each a `number` or a `time`, and gives a `number`. Say nothing else about a value, like `from` or `maybe`: only the struct looks at it. A time comes in seconds.

    struct Warm {
      void prepare(double rate);
      void reset() noexcept;
      double next(double x, double strength) noexcept;
    };

- `prepare` takes all the memory it needs, for so many samples in a second. It may be called again, with another rate.
- `reset` sets it back to its beginning, as it was after `prepare`.
- `next` does one sample. It gets as many numbers as the word takes.

`reset` and `next` run where the sound plays. No lock, no memory and no file in there, and nothing is thrown. All of it is C++17.

Each side has a struct of its own, and so has each place where the word stands, also in a word that somebody taught. Under an `if` it stands still while its lines aren't done. In a `repeat` it is refused, and in a first value too.

Compile it with `-ffp-contract=off` wherever it is used. Without that a compiler may round `a * b + c` once and not twice, and then the sound you ship isn't quite the one you tuned.

# All of it

Each part of a description stands here. What isn't marked `must` may be left out. Where nothing about a kit stands, kit 1 is enough.

## app: the file words.lua

- `name`: must. The name of the folder.
- `kit`: must. The kit it was written for. Today that is 3. If the app uses something of a newer kit than it says here, Tell tells you which one it needs.
- `uses`: apps whose words it also has, like `{ "library" }`.
- `without`: words of those apps that it leaves out.
- `goes_on`: `true` if its things may go on while a program is replaced. Needs `kit = 3`. See "Change it while it runs".
- `setup`: must. The function that gets `app` and brings everything.

## word: app.word { ... }

- `name`: must. One word of small letters. Numbers may follow.
- `help`: must. What it does, in a sentence.
- `example`: a line that uses it, or a list of them. A must if it takes values. Messages show it.
- `takes`: a list of the values it takes, in order. See `take`.
- `any_order`: `true` if the values may come in any order. Tell sorts them by their kind.
- `gives`: the kind of value it gives back. Such a word can't stand alone on a line: write `x = ...` or `if ...`. `"never"` means that no line after it runs, so it can also end a word that does itself, and `"parts"` that one of its parts must be named. A word that brings a `new thing` and gives just that, `"thing"`, may do both: `hang bell` and `mine = hang bell`. That needs kit 3.
- `parts`: what stands behind a dot, each with its kind, like `{ height = "number" }`. Then `run` gives a table with them.
- `finds`: `true` if it looks for a thing. `run` gives that thing or nothing. The program gets yes or no, and `it` is the thing.
- `changes`: what it gives changes by itself. `"always"`: at any moment, so `when` can wait for it. `"between"`: only from one use to the next.
- `takes_time`: `true` if it waits for something. The next line waits too.
- `sets`: the settings of a thing that it changes, like `{ "x" }`.
- `opens`: lines may stand under it. This names what sort of lines. `run` gets them as a function, after all values.
- `under`: it stands only under a word that opens that sort.
- `hints`: more to say in messages. See `hints`.
- `advice`: ways people write it wrongly, and what to write. See `advice`.
- `empty_until`: a word that has to run before this one gives anything, as `save` has to before `load`. If a program counts with what may not be there yet, like `n = load "visits"` and then `n += 1`, a remark says so. The program runs.
- `sound`: what the word is in a sound, like `"square root"`. Without it, it isn't possible there. See `role`. Needs kit 2.
- `made_of`: the C++ part that works the word out in a sound, for the role `own part`: a header, a space and a struct, like `"warm.h Warm"`. See "A word made of C++". Needs kit 2.
- `run`: must. The function that does it. It gets `me`, who does it, and then the values in the order of `takes`.

`help` and `example` are what somebody sees while typing: your word stands in the list by itself, with both beside it. Behind the word the list shows each value to type: its name, its kind, its limits, and what stands for it in your example. So call a value by what it means.

## take: one value of a word

Like `{ "loud", "number", from = 0, to = 10, start = 5 }`.

- `1`: must. Its name comes first.
- `2`: must. Its kind comes second. See `kind`.
- `from`: the least it may be: a number or a time.
- `above`: it must be more than this.
- `to`: the most it may be.
- `whole`: `true` for whole numbers only.
- `choices`: the names it may be, for the kind `name`. One of them may be a word too, also of an app that you use. Needs kit 3.
- `signs`: `true` if any one letter, digit or sign is right too, beside the `choices`.
- `start`: what it is when left out.
- `maybe`: `true` if it may be left out. Then `run` gets `nil`.
- `many`: `true` if as many as you like may come. Only for the last one.
- `of`: what a list has in it, as a kind.
- `own`: `true` if a name means the thing's own part first.
- `check`: a function that looks at a text, for the kind `text`. It gives nothing if the text is right. Else it gives what is wrong, and the first and the last wrong letter in the text, counted from 1. Without the last it is only the first, and without both it is the whole text. In `any_order` no other value may be a text then, and beside the kind `name` it needs `choices`. Needs kit 3.

Letters are bytes, as Lua counts them: `#"é"` is 2. A `check` is asked before the program begins, about each text typed behind the word, and again for each text the word gets while the program runs. So it has to be quick, and always say the same about the same text.

## kind: what a value can be

Several may stand in one text, like `"number text"`. They may stand in any order. A setting takes a value of each of them, whichever you wrote first. Needs kit 3.

May a value be a name of yours, and is something else called so too? What the person made goes first: a value, a thing, or a taught word that gives something. Then comes your name, but a word that gives a kind which the value takes as well stays that word. A first value of the kind `name` alone is always one of your names. In an app of kit 1 or 2 your name comes last, behind every word that is called so.

`run` gets each value as its own kind: a thing for a thing, and a text for a name. `app.kind` tells them apart.

- `number`: a number.
- `text`: a text. A number counts as its text.
- `shown`: anything. You get the text that `print` would show.
- `yes or no`: `true` or `false` in Lua.
- `time`: a time, like `2s`. `app.seconds` makes a number of it.
- `list`: a list. An empty one is fine.
- `named`: values kept by a name, like `price."apple"`.
- `thing`: a thing of the program. It may be a name for several: `app.items` gives each.
- `new thing`: the name of a thing that the word brings. Only for the first value. To let a program keep the new one, say `gives = "thing"` and give it back.
- `any`: anything, as it is.
- `live`: a text that stays up to date. You get a function that gives the text of now. Only for the first value.
- `file`: the name of a file.
- `taught word`: the name of a word that the program taught. You get it as a function. Only for the first value.
- `name`: a bare word, like `down` in `rounded 2.7 down`. You get it as a text.
- `nothing`: `nothing`.

Each sort of value that an app has is a kind too, like `color`.

## role: what something is in a sound

A sound is worked out sample by sample. Your `run` isn't asked there. Tell does it, and the role says what to do.

These are for words.

- `turn`: the time from one sample to the next.
- `control`: a value that somebody turns while it plays.
- `store`: keeps what was put in, for as long as it says.
- `past`: what was put into a store some time ago.
- `hiss`: chance, another number for each sample.
- `share`: how much of the way to go in one sample, so that all above a pitch gets quieter.
- `sine`: the sine of an angle in degrees.
- `cosine`: the cosine of an angle in degrees.
- `square root`: the number that gives this one when multiplied by itself.
- `without minus`: the number without its minus.
- `logarithm`: of the first number, to the base of the second.
- `left over`: what is left over when one number is divided by another.
- `softened`: what is loud gets rounded off.
- `least`: the smallest of a list.
- `most`: the biggest of a list.
- `whole`: the nearest whole number.
- `own part`: worked out by a C++ part of whoever made the app. `made_of` says which.

These are for settings.

- `each side`: what comes in and goes out, for each side by itself.
- `left side`: what comes in and goes out on the left.
- `right side`: what comes in and goes out on the right.

## hints: more for messages

- `more`: a sentence for somebody who gives a word too many values.

## advice: a wrong way to write a word

If the line can't be done, this is told as a mistake. If it can be done all the same, it is a remark, and the program runs.

- `typed`: must. What stands behind the word: `NUMBER`, `TEXT`, `VALUE`, `END`, or a sign or word as it is.
- `says`: must. What to tell the person.
- `write`: which pieces to show instead, by their numbers, like `"3 1"`.

## value: app.value { ... }

A name that programs can use as a value, like `red`.

- `name`: must. The name.
- `sort`: what sort it is, like `color`. Words can ask for it as a kind.
- `holds`: a table of what your app wants to find in it.

Your word gets such a value as a table. `v.name` is its name, and what stands in `holds` is in it too. That goes for the values of an app that you use as well: if `v` is a color, `v.name` is a text like `"red"`.

## sort: app.sort { ... }

A sort that has no names, because only words give such values.

- `name`: must. Its name.

## setting: app.setting { ... }

- `name`: must. The name.
- `kind`: must. A number, a text, yes or no, a time, a list or a sort of an app. Several may stand together, like `"number text"`. With kit 3 it doesn't matter which comes first.
- `help`: must. What it means.
- `start`: must. What it is until a program says something else. `app.nothing` if there is none yet.
- `from`: the least it may be.
- `above`: it must be more than this.
- `to`: the most it may be.
- `whole`: `true` if there is one for the whole program. Else each thing has its own.
- `follows`: other settings that it is worked out from. Then `start` is a function that gets the thing.
- `moves_along`: `true` if it changes with the one of the thing it is a part of, like a place. Not with `get`.
- `get`: if the value is in the host, a function that gets the thing and gives what it is there. If it gives `nil`, the value is its `start`, and with `follows` it is worked out. For a setting that is `whole` it gets the program. See "Many objects". It goes with `set`. Needs kit 3.
- `set`: a function that gets the thing and the new value, and writes it there. For one with `follows` that value may be `nil`: the thing has none of its own again, because its line was taken out. It goes with `get`. Needs kit 3.
- `two`: the names of two settings that this one stands for, like `{ "width", "height" }`.
- `sound`: what the setting is in a sound, like `"each side"`. Without it, it isn't possible there. See `role`. Needs kit 2.
- `hidden`: `true` if only your app knows it. Its name begins with a capital, like `Answers`, and no program gets at it. A program may have its own `answers` or `Answers`, which is the same name there, and nothing suggests or lists yours. You use it like any setting, as `me.Answers` or `app.program().Answers`, but not with `app.of`. Needs kit 3.

In a word, `me.loudness` is that setting of the thing that does it, and `app.program().loudness` one that is `whole`. You can read and change them, also those of an app that you use.

## unit: app.unit { ... }

- `name`: must. The name for one of it: `1swing`.
- `shown`: the name for more of it: `2swings`.
- `seconds`: must. A function that gives how many seconds one is. It is asked each time, so it may change.

## hint: app.hint { ... }

For words that people know from other places.

- `names`: must. Those words, in one text with spaces between.
- `says`: must. What to tell the person.
- `given`: `true` if it is about giving such a name a value, like `colour = red`. If nothing uses that name, what you say here is told as a remark, and the program runs. Without `given` the hint is for the name as a word, and there the line is a mistake.

If an app that you use has a hint for the same word, yours takes its place.

## event: app.event { ... }

Something the host says to the app.

- `name`: must. The name.
- `takes`: its values, as for a word.
- `lasts`: `true` if it says how things are from now on. It may come before `start`, and each new program hears it.
- `run`: must. The function that gets the values.

Tell's terminal sends one by itself: `colors` with `true`, if your app has such an event, somebody looks at a real terminal and `NO_COLOR` isn't set.

## tells: app.tells { ... }

Something the app says to the host. `app.tell(name, values)` says it.

- `name`: must. The name.
- `takes`: its values, as for a word.

An app of kit 1 or 2 may tell something called `remark`, `replaced` or `changed`, for Tell told nothing by these names then. A host that listens to that name hears the app and not Tell.

## offers: app.offers { ... }

Something the host may look at whenever it likes, with `run:look(name)`.

- `name`: must. The name.
- `run`: must. The function that gives it.

## inside: what app can do

These bring something. Each takes a description from above.

- `word`, `value`, `sort`, `setting`, `unit`, `hint`, `event`, `tells`, `offers`: see there.
- `on(moment, fn)`: does something at a moment. See `moment`.
- `puts(fn)`: your app puts things into the program. `fn(name)` says yes for each one at the left edge that it puts, and that one doesn't begin by itself. It is asked for each new program. Only in `setup`. Needs kit 3. See "Many objects".

These are for the host and the files of your app.

- `tell(name, ...)`: tells the host something. It may be a `tells` of an app that you use.
- `look(name)`: what an offer gives. It may be of an app that you use.
- `call(name, me, ...)`: does a word, with its values, and gives what it gives. It may be a word of an app that you use, like `app.call("lower", me, text)`. Does that word wait? Then yours needs `takes_time` too.
- `file(path)`: another Lua file of your folder, without `.lua`. It is loaded once.
- `host`: what the host brings. See `host`.
- `again()`: the program wants to begin again.
- `uses(word)`: is that word in the program?
- `place(name)`: where the text stands that `run` got for its value `name`, as a table, or `nil`. For a value with `many`, `place(name, 2)` is the second. Needs kit 3. See below.
- `memory()`: an empty table for what your words change. If a program that replaces another isn't taken, all in it is again as it was, tables in tables too. Needs kit 3. See "An app that keeps something".
- `sound()`: what the program became if it has a line `every sample`, or `nil`. `lua` is the text that plays it, and `knobs` has the `name`, `kind`, `start`, `from` and `to` of each, and `percent`: was it typed with a `%`? Needs kit 2.

There are four answers to where a text stands.

- It was typed right there: `line`, and `from` and `to`, the first and the last letter between the quotes. They are bytes from 1, in the line as it was typed. The letter `i` of the text stands at `from + i - 1`. An empty text has a `to` that is one less than `from`.
- It was typed there with `{ }` in it: only `line`. Its letters aren't those that your word gets.
- It comes from a name, a sum, a list, a taught word or `app.call`, or no word is being done, as in an event: `nil`.
- It stands in a file that the program uses: the same as above, for a line of that file, and `file` is the name behind `use`.

These are about values.

- `kind(v)`: its kind, as a text.
- `text(v)`: the text that `print` shows.
- `what(v)`: the same for a message, like `the number 5`.
- `same(a, b)`: are they equal, as `is` says?
- `copy(v)`: a list of its own, with the same in it.
- `list(items)`: makes a list out of a Lua table.
- `named(order, by)`: makes values kept by a name. `order` has the names, `by` the value of each.
- `items(v)`: a Lua table with each item of a list, or each thing.
- `of(v, part)`: what stands behind the dot, like `count`.
- `nothing`: Tell's `nothing`. In Lua, `nil` is something else.
- `plus(a, b)`: adds two numbers as `+` does in a program. In Lua, 0.3 - 0.1 - 0.2 isn't quite 0, and here it is.
- `maths`: roots, sines, chance and the like. Use these, not Lua's own: a host may bring others.
- `fits(name, v)`: does this value fit that setting? It gives it back or tells the person. At the left edge a program may give a name any value. So look there yourself, if a setting isn't `whole`.

This says which Tell it is.

- `version`: a table with the numbers `major`, `minor` and `kit`, and with `text`, like `"1.0"`. See "What Tell promises you".

These say that something is wrong. The lines of the program end there.

- `fail(text)`: tells the person, in Tell's voice.
- `fail_with(text)`: tells the person's own words, as the word `fail` does.

These are about time. A word that waits needs `takes_time = true`.

- `time(n, unit)`: makes a time, like `app.time(2, "s")`.
- `seconds(t)`: how many seconds a time is. For a moment: how many since the program began.
- `now()`: the seconds since the program began, at this step.
- `step()`: how many seconds one step is.
- `wait(t)`: waits that long.
- `frame()`: waits for the next step.
- `during(t, fn)`: calls `fn` in each step for that long, with a number that goes from 0 to 1.
- `waiting()`: gives a function that says whether anybody still waits here.
- `moment()`: this very moment, as a value.
- `later(moment, t)`: the moment that much later. This adds up exactly, however often. Seconds don't.
- `wait_until(moment)`: waits up to then.
- `passed(moment)`: is it over?

These are about the things of a program.

- `program()`: the program itself. It has the settings that are `whole`.
- `things()`: all things that are there. `things(name)`: a list of all of that name, like `"bell"`, or `"tower.bell"` for a part. If the program has no such thing it is empty, and behind it comes a text. A name needs kit 3.
- `thing(name)`: the one of that name, or `nil` and a text if there is none or more than one. Needs kit 3.
- `new(kind, from)`: brings a new thing. `kind` is what a value of the kind `new thing` gives you. Its lines run at once, before you get it.
- `put(name, values, from)`: one more of a thing that you said `puts` for, with these values on its card. It gives the thing, or `nil`, a text and a list, see below. You get it before its lines have run. They run after your function, and no time goes by in between. If they need a value that isn't there yet, they wait for it. In the moment `start` it works already. `from` goes to your `new`, there and in `new(kind, from)`. Needs kit 3.
- `card(what)`: with which values a thing begins, for a name or a thing. A list of rows, see below. Needs kit 3, and an app that says `puts`.
- `change(thing, values)`: gives the thing another card, all of it. What is another value than on the card before is given at once, the outer thing first and then its parts. What isn't on it any more is again what its line says, if that is typed. All else goes as if a line had changed the thing: a part whose value on the card is the same moves along with the thing it is in. It gives `true`, or `nil`, a text and a list, see below, and then nothing changed. Needs kit 3, and an app that says `puts`.
- `taught(what)`: which words the program taught, for a name or a thing. A list of rows, see below. For those of the left edge, which every thing can do too, it is `taught("Program")`. Needs kit 3, and an app that says `puts`.
- `let(thing, word, ...)`: lets a thing do a word that the program taught, with its values, also one that waits. It gives `true`, or `nil` and a text. A thing that hasn't begun does it as soon as it has, also if the program is replaced meanwhile. If it can't do that word any more by then, that is told as a problem, with the same text. What goes wrong in the lines of the word is told to the person as ever. Needs kit 3.
- `remove(thing)`: takes it away.
- `gone(thing)`: was it taken away?
- `outer(thing)`: the thing it is a part of, or `nil`.
- `parts(thing)`: its parts that are there.
- `has_parts(thing)`: do its lines bring any parts?
- `given(thing, name)`: did anybody give it a value for that setting?
- `peek(fn)`: what a function of the program gives right now. For the kind `live`.
- `layer(me, every)`: what lines under your word are about. Hand it to the function that you get for `opens`.

A card takes names from the lines of the thing, and settings. For a part it is `["bulb.size"] = 4`. Each value has to be one of Tell's own or one of your app's, and a setting is checked as a typed one.

- If one of the values can't be on a card, `put` and `change` refuse all of it: they give `nil`, a text that says why, and a Lua table with that name.
- If no line gives a name, maybe since the program changed, all else is done. They give what they always give, and behind it a text and a Lua table with each such name. The value stays on the card and waits. It counts as soon as a program has a line for it.

A row of `card` has:

- the name as `name`, and its line as `line`, in the order of the lines. If that is in a file that the program uses, `file` is the name behind `use`.
- its kind as `kind`, a text, if it can be told. For a setting that is all it can be, like `"number text"`.
- if the value is typed there: the value as `start`, and how it stands there as `typed`, like `2s`.
- for a setting its limits, as the app says them: `from`, `above` and `to`.
- if its kind is a sort of an app, like `color`: `choices`, a Lua table with all values of that sort, in the order in which they were brought.
- for a thing also what is on its card, as `card`, and what it is by now, as `now`.

A row of `taught` has the `name` of the word, its `line`, and `takes`: a Lua table with the names of its values, in their order. `file` is as above. Before a program runs, `tell.compile` gives them too.

## moment: when app.on does something

- `start`: a program begins. Its things are known, but none has begun, and the program itself hasn't got its settings yet.
- `new`: a new thing is there. The function gets it.
- `before step`: before each step.
- `after step`: after each step.
- `stop`: the program ends.
- `anew`: the lines of a thing begin anew, because the program was replaced. The function gets the thing, or the program for the left edge, before they do. The old lines aren't stopped yet, so a word that was still at it can put right what it did: a `jump` of the games lands here. Needs kit 3.
- `gone`: a thing was taken away, by a word, or because it isn't in the program any more. The function gets it. Needs kit 3.
- `replaced`: a new program was taken, and what wasn't changed goes on. Needs kit 3.

What your functions for `anew` and `gone` change belongs into a `memory()`: the new program may still turn out wrong.

## host: what app.host has

- `files`: reads and writes files. It is `nil` if the host has none.
- `calendar`: a function that gives the seconds since 1970.

# What a host can do

A host says no kit. Where it says here that something needs kit 3, that is Tell 1.2 or newer, whatever the apps say.

## open: tell.open { ... }

- `apps`: must. The apps, like `{ "bells" }`.
- `folder`: where the program is. `use "tools"` looks there.
- `name`: what the program is called.
- `hears`: functions by the name of what an app `tells`. For what Tell itself says, see `own`.
- `files`: functions that read and write files, in place of real ones. See below.
- `calendar`: a function that gives the seconds since 1970.
- `maths`: functions in place of Tell's own for sines, roots and the like.
- `chance`: a function in place of `math.random`.
- `patience`: how long a calculation may go on before others get their turn. The limits a person meets stand in `RULES.md`, under "what doesn't come to an end is stopped".
- `step`: how long one step is. 1/60 of a second if you say nothing.

`files` has up to four functions. Leave out what a program may not do here: whoever uses such a word is told so.

    read(name)              the text; nil if there is no such file; nil and why if it can't be read
    write(name, text, more) true, or nil and why. If `more` is true, the text goes behind what is there
    delete(name)            true, or nil and why
    rename(name, new)       true, or nil and why

## own: what Tell itself says

- `problem`: something went wrong in the program, and the rest of it goes on. It comes with the line and a text. Behind them come `from` and `to`, the first and the last wrong letter in that line, if they are known: bytes from 1, as the line was typed. These two need kit 3.
- `remark`: a line of the program can be done, but maybe it wasn't meant so. It comes like a `problem`, with the line, a text, `from` and `to`, and nothing stops. Show it quietly beside its line. Right after `begins` or `replaced` you hear all that are known by then, and the others when they show, once for each line. An `if` at the start that asks something like `clock.hour` gets one only when it says no. Each new program tells all of its own anew, so forget the old ones at `begins` and `replaced`. Needs kit 3.
- `bug`: an app is wrong. It comes with a text for the maker.
- `again`: the program wants to begin again. Tell leaves that to you: `start` it once more, when `step` or `go_to` is done.
- `begins`: a new program begins.
- `replaced`: a new program has taken over with `replace`, and the rest goes on. If all of it begins anew, you hear `begins` instead. Needs kit 3.
- `changed`: an app changed a card. The problems you heard before say nothing any more, so take them away. One comes again if its lines go wrong again, but not if those lines had already ended. A program that couldn't be taken isn't meant. Needs kit 3.

If you don't listen to `problem`, `remark` or `bug`, Tell prints it.

## run: what open gives you

- `start(source)`: begins a program: its text, or one that was made ready ahead. It gives `true`, or `nil`, the line and what is wrong. A remark changes nothing in that: it still gives `true`, and `hears` gets the remark. The line is 0 if a ready one doesn't fit. Behind these come `from` and `to`, the first and the last wrong letter in that line, if they are known. They need kit 3. In a file that the program uses they aren't known.
- `reload(source)`: the same, but the old program also goes on if the first lines of the new one go wrong when they run.
- `replace(source)`: the same as `reload`, but what nobody changed goes on, and what somebody reached stays. If an app doesn't say `goes_on`, or for a sound, it is `reload`. Needs kit 3. See "Change it while it runs".
- `step()`: goes on by one step.
- `go_to(time)`: goes on up to that time.
- `send(name, ...)`: an event happened.
- `send_at(time, name, ...)`: it happened at that time.
- `look(name)`: what an app offers.
- `reached()`: the time it is at.
- `waiting()`: when something is due next, or `nil` if nothing can happen any more.
- `stop()`: ends it.

If somebody presses ctrl-C while a program calculates, Lua throws `interrupted!`, and it comes out of `start`, `replace`, `step` or whatever you were doing. Nobody made a mistake, so nothing is told.

All times here are numbers, and `tell.SECOND` of them are one second. For sample `n` the time is `n * tell.SECOND / rate`.

## tell: what dofile("tell.lua") gives you

- `open(options)`: makes Tell ready for one program after another. See `open` and `run`.
- `compile(options, source)`: looks through a program and does nothing of it. It takes the same options. It gives a table with the program's Lua as `lua`, or `nil`, the line and what is wrong. If an app says `puts` there is also `cards`: the rows of each thing by its name, as `app.card` has them, and those of the left edge as `Program`. Beside it is `taught`, with the rows of `app.taught` in the same way, and those of a part as `taught["tower.bell"]`. All of it is plain data: `start` is only there for a number, a text or yes and no, a limit only if it is a number, and `choices` has the names. Needs kit 3. If the program has a line `every sample` there is also `sound`, for `tell.cpp`. What may not be meant stands in `remarks`, a list. Each has its `line`, its `text`, and `from` and `to` if they are known. A remark with `once = true` only holds if the test on its line says no at the start, so leave it out unless the program runs.
- `ready(options, source)`: makes a program ready ahead, as the text of a Lua file. Behind the text comes the list of its remarks, as in `remarks` of `compile`. That list needs kit 3. Or `nil`, the line and what is wrong. See "Made ready ahead".
- `typing(options)`: the words that fit while somebody types. See "An editor of your own".
- `cpp(sound, name)`: a sound as C++. `sound` is that field of what `compile` gives, and `name` is for the struct.
- `split(path)`: the folder of a program, and its name.
- `SECOND`: how many of Tell's times are one second.
- `patience`: how long a calculation may go on. See "The same on every computer".
- `version`: which Tell it is, with the same table as `app.version`.

# Change it later

People write programs with your words. A change must not break them.

## You may

- bring a new word, value, setting or unit. With a setting that isn't `whole`, take a name that no thing in a program has yet: in the lines of a thing it counts before a name of theirs
- let a value go further, or take one more kind
- add a value at the end that may be left out
- let a word that brings a `new thing` give it back: `gives = "thing"`, with `kit = 3`
- write better help, examples and hints

## Never

- take a word, value, setting or unit away, or give it another name
- change its kind, or the order of its values
- let a value go less far
- ask for a new value that must be given
- change a `start`
- make a `check` stricter: a program that was right wouldn't begin any more

Is a word no good any more? Leave it in. Take it out of your examples, and say in its `help` what to write now. Old programs go on working.

Tell looks after this for you: `lua vocabulary.lua release bells` writes down what your app brings, and if a change would break programs, it writes nothing and says why. Do it whenever you add something. Step 8 shows it.

## What Tell promises you

Tell evolves. Words, fields and functions come, and one day something may be done in another way. Your app can count on this all the same.

Tell has two numbers, like 1.4.

- The first goes up when something that stands on these pages, or a rule in `RULES.md`, is taken back or changed. For your app that means: read what changed before you take that Tell. Until then stay with the one you have. It goes on working.
- The second goes up with every other new version: when something new came, or a fault was mended. Nothing you use goes away by it, so you can take it without changing anything. Only what you made ready ahead has to be made ready again.

As long as the first number is the same:

- The 25 words of Tell stay, and no other joins them. Each rule in `RULES.md` holds. So a program that follows them does the same.
- All that stands under "Build one", "When you need it", "All of it" and "What a host can do" stays, takes no less and means the same. So do the lines of `player.lua` and `typing.lua`, the two programs that talk to other languages.
- The words of an app that comes with Tell stay as its `vocabulary.txt` says.

Does Tell do something else than a rule says? Then the rule is right, and Tell is mended.

This isn't promised:

- What a message or a remark says. And a mistake that nobody noticed may be told one day.
- That a program gets no remark. One that ran without a word may get one some day. It still does the same.
- The Lua that a program becomes. Build it again, or make it ready again, when you change to another Tell.
- How fast it is, and how big.
- That a new word or setting of an app never meets a name of yours. Your own words and values go first. But in the lines of a thing, a setting is always the thing's.
- Anything inside Tell that isn't on these pages. That goes for the names of its files too, but for those that you load here: a host without files hands over whatever is asked for.

## Which Tell, and which kit

The kit has a number of its own. It gets a higher one when something is added to it, and only together with the second number of Tell. Nothing you use goes away.

Your app says which kit it needs: `kit = 3` in its `words.lua`. Do you want something new from a newer kit? Then write that number. An older Tell says then that it needs a newer one. Tell 1.0 and 1.1 may say in place of that that there is no field `goes_on`. It means the same.

Which Tell is it? An app asks `app.version`, a host asks `tell.version`, and in a terminal it is `tell --version`. Compare the numbers, not the text: as texts, "1.10" comes before "1.9". This line is for something that came with 1.2:

    local has_it = app.version.major == 1 and app.version.minor >= 2

# Not yet

- Tell in C++, all but a sound: a program with a line `every sample` can be written as C++, any other can't.

It will come as something you may add. No app breaks by it.
