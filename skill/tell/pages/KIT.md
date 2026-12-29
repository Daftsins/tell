# Bring your own words

Tell is a small language for programs. It knows no games and no bells. An app brings such words, and they work like Tell's own. This page shows how. You need a little Lua, and some Tell: `CARD.md` has all of it on one page, and `RULES.md` each rule with examples. Two words you meet here: a thing is a part of a program with a name and lines of its own, like a cat in a game, and lines with no spaces in front stand at the left edge.

- [Build one](#build-one) is what every app needs, in eight steps: a word, a value, what is told when somebody slips, a program inside your own, changing it while it runs, a test, and what to do before others get it. Read it from top to bottom.
- [When you need it](#when-you-need-it) has a part for each thing that only some apps need. Pick yours.
- [All of it](#all-of-it) lists all that an app can say and do, and [What a host can do](#what-a-host-can-do) all for the program around it. Look things up there.
- [Change it later](#change-it-later) says what you may change once others have your app, and [what Tell promises you](#what-tell-promises-you).

For a game engine, read these five in this order: [Change it while it runs](#6-change-it-while-it-runs), [Many objects](#many-objects), [One that stands still](#one-that-stands-still), [Saving a program](#saving-a-program), [From one room to the next](#from-one-room-to-the-next).

For a music app, these five: [Change it while it runs](#6-change-it-while-it-runs), [A unit](#a-unit), [A host that gives the beat](#a-host-that-gives-the-beat), [Lines that you do later](#lines-that-you-do-later), [Which letter is wrong](#which-letter-is-wrong).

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

`name` is the name of the folder. `kit = 3` says which kit the app was written for. The kit is what Tell has for apps, all that this page shows, and 4 is the newest. Write the lowest one that has all you use, so your app also runs in an older Tell. `uses` brings the words of another app: `library` has `print`, `ask` and many more.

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

Which Tell does your app need? The number behind `kit` says it, and you wrote it in the first step. Kit 4 comes with Tell 1.3, kit 3 came with 1.2, kit 2 with 1.1 and kit 1 with 1.0. Where something on this page needs more than kit 1, it says so. An older Tell refuses your app. A newer Tell takes it, as long as the first number of Tell stays the same: see [what Tell promises you](#what-tell-promises-you).

That is a whole app. What follows is to look up.

# When you need it

Each part goes by itself. Where a part uses the app `bells`, it is the one that step 6 ends with. A row that is moved in stands inside the part above it.

**Words and what they take**

- [A thing or a name](#a-thing-or-a-name): a value may be a thing of the program, or one of the names your app knows.
- [Parts of what a word gives](#parts-of-what-a-word-gives): a word gives several values at once, like a place.
- [Which letter is wrong](#which-letter-is-wrong): a word takes a text with a little language of its own, like the notes of a tune.
- [Lines that you do later](#lines-that-you-do-later): your app keeps the lines under a word, and an event does them. Or it keeps a text that stays up to date.
- [A word made of C++](#a-word-made-of-c): a struct of yours works out a part of a sound.

**Time**

- [A unit](#a-unit): your app counts time in something else than seconds, like beats.
  - [When its length changes](#when-its-length-changes): the tempo changes while somebody waits, or the clock stops.
  - [A host that gives the beat](#a-host-that-gives-the-beat): your host sends each beat at its exact time, whatever the tempo does.

**While a program changes**

- [An app that keeps something](#an-app-that-keeps-something): your words change something in Lua, and programs are replaced.
- [What goes on and what begins anew](#what-goes-on-and-what-begins-anew): somebody saves a change, and you want to know what `replace` does with each value and each wait.

**Things, games and levels**

- [Many objects](#many-objects): a level or an editor has the objects, each with its own values.
  - [Where a card counts](#where-a-card-counts): a line gives a value, and so does the editor. Which one is it?
  - [A value that is in the host](#a-value-that-is-in-the-host): the place of a thing belongs to your engine, and programs read and change it.
  - [A card in an editor](#a-card-in-an-editor): show a slider, a list or a box for each value of a thing.
  - [One certain thing](#one-certain-thing): a program means this one bell and not all of them.
  - [One that stands still](#one-that-stands-still): a pause for one thing, or for all but the menu, and later each goes on from where it was.
- [Saving a program](#saving-a-program): a game is saved, ends, and goes on another day with what was reached.
  - [From one room to the next](#from-one-room-to-the-next): the level changes, and the score goes along.

**The program around it**

- [A host in another language](#a-host-in-another-language): your program isn't written in Lua.
- [A host that counts samples](#a-host-that-counts-samples): a plugin, or whatever needs the exact time.
- [An editor of your own](#an-editor-of-your-own): show which words fit while somebody types.
- [A folder of your own](#a-folder-of-your-own): your project and its apps don't stand in Tell's folder.
- [Without files](#without-files): your Lua has no `io` and no `require`.
- [Made ready ahead](#made-ready-ahead): programs start without the compiler.
- [The same on every computer](#the-same-on-every-computer): not one digit may differ.
- [Which Tell, and which kit](#which-tell-and-which-kit): what came when, and who can run your app.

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

## Parts of what a word gives

A place is two numbers. So a word that says where something is gives a table with both, and `parts` says what is in it. `gives = "parts"` means that a program always has to say which one it wants. If the word takes values, as here, this works with every kit, but only from Tell 1.3 on. An older Tell takes the app and then refuses the program. So it says `kit = 4` here, and an older Tell says at once that it is too old.

Save this as `apps/view/words.lua`:

    return { name = "view", kit = 4, uses = { "library" }, setup = function(app)
      app.word { name = "on_screen", help = "Says where a thing is on the screen.", example = "x = (on_screen bell).x",
        takes = { { "who", "thing" } }, gives = "parts", parts = { x = "number", y = "number" },
        run = function(me, who) return { x = app.of(who, "far") * 10, y = 200 } end }
    end }

This word takes a value. So in a program brackets go around the word and its value, and the part behind them.

Save this as `apps/view/where.tell`:

    bell
      far = 3
    print (on_screen bell).x
    print "at {(on_screen bell).x}, {(on_screen bell).y}"

Type:

    lua watch.lua apps/view/where.tell view

It prints:

    30
    at 30, 200

A word that takes no values needs no brackets: `clock.hour`.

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

And where does that text stand later? Somebody puts a line on top and saves, and now it stands one line further down. Keep the table that `app.place` gave you, and ask `app.place` with it. That needs kit 4.

Save this as `apps/marks/words.lua`:

    return { name = "marks", kit = 4, goes_on = true, uses = { "library" }, setup = function(app)
      local kept = app.memory()
      app.word { name = "mark", help = "Marks a text.", example = 'mark "c e"',
        takes = { { "text", "text" } },
        run = function(me, text) kept.noted = kept.noted or app.place("text") end }
      app.on("replaced", function()
        local now = app.place(kept.noted)
        app.tell("print", "It was on line " .. kept.noted.line)
        app.tell("print", now and "It is on line " .. now.line or "It is gone")
      end)
    end }

Save this as `apps/marks/host.lua`:

    local tell = dofile("tell.lua")
    local run = tell.open { apps = { "marks" }, hears = { print = print } }
    run:start('bell\n  mark "c e"')
    run:replace('-- my bell\nbell\n  mark "c e"')
    run:replace('-- my bell\nbell\n  mark "c g"')

Type:

    lua apps/marks/host.lua

It prints:

    It was on line 2
    It is on line 3
    It was on line 2
    It is gone

The example `chimes` in `apps/` does the first two of these, and prints what it rings.

## Lines that you do later

A word that `opens` gets the lines under it as a function. You may keep that function and call it later: when the clock strikes, or with each bar of a song. But somebody has a slip in the lines of one bell. Do the others still ring?

They do, if your app says `kit = 4`. What goes wrong in such lines is told to the person, on the line where it is wrong, and your function goes on behind it.

Save this as `apps/hours/words.lua`:

    return { name = "hours", kit = 4, goes_on = true, uses = { "library" }, setup = function(app)
      local kept = app.memory()
      kept.bells = {}
      app.word { name = "hang", help = "Hangs up a bell. The lines under it ring it.",
        example = 'hang "big"', opens = "ring", takes = { { "called", "text" } },
        run = function(me, called, lines)
          table.insert(kept.bells, { who = me, called = called, lines = lines })
        end }
      app.word { name = "strike", help = "Strikes so many times.", example = "strike 3",
        under = "ring", takes = { { "times", "number" } },
        run = function(me, times) app.tell("print", "ding " .. app.text(times)) end }
      local function forget(thing)
        for i = #kept.bells, 1, -1 do
          if kept.bells[i].who == thing then table.remove(kept.bells, i) end
        end
      end
      app.on("anew", forget)
      app.on("gone", forget)
      app.event { name = "hour", run = function()
        for _, bell in ipairs(kept.bells) do
          local lines = bell.lines
          if lines and lines(app.layer(bell.who)) then
            app.tell("print", bell.called .. " rang")
          else
            app.tell("print", bell.called .. " is silent")
          end
        end
      end }
    end }

Here are two bells, and the first one divides by 0. The host lets the clock strike twice. Then somebody mends the bell.

Save this as `apps/hours/host.lua`:

    local tell = dofile("tell.lua")
    local BELLS = [[
    much = 0
    big
      hang "big"
        strike 12 / much
    small
      hang "small"
        strike 1
    ]]
    local run = tell.open { apps = { "hours" }, hears = { print = print, problem = print } }
    local function hour()
      run:send("hour")
      run:step()
    end
    run:start(BELLS)
    hour()
    hour()
    run:replace((BELLS:gsub("strike 12 / much", "strike 12")))
    hour()

Type:

    lua apps/hours/host.lua

It prints:

    4	Nothing can be divided by 0.
    big is silent
    ding 1
    small rang
    big is silent
    ding 1
    small rang
    ding 1
    small rang
    ding 12
    big rang

The slip is told on line 4, and the small bell rings each time. The mended bell hangs behind the other now, for its lines began anew.

- The function gives `true` if all lines were done, and `nil` if something went wrong. So you know whether there is something to play. If no lines stand under the word, you get no function.
- What the lines did before the slip stays done.
- The same slip is told once. If it is still there after a save, it is told again.
- Lines without an end, like `repeat while yes`, are given up after 5 seconds, and that is told. Then they aren't begun again, or each hour would hang as long. After a save that is taken they are tried again, and told again if they still have no end. A program that isn't taken changes nothing.
- 5 seconds are long for a host with sound, and each such save costs them once more. So give it a `patience` that counts rounds, like `tell.patience.by_rounds(1000, 100000)`: that is some hundredths of a second. Then honest lines that take more rounds than that are given up too. See [The same on every computer](#the-same-on-every-computer).
- All these lines are done at one moment. So a `wait` in them is told to the person, and a `tell` too. A `repeat` without a number takes time with each round, so it is told at once, before the first one. `repeat 4` is fine.
- `app.layer(bell.who)` stands for the thing in these lines, and we call it a layer. You may hand it to all in `app` that asks for a thing. While the `run` of the word is being done, `tell me hop` in these lines goes to the thing.
- `app.place` with a name works in these lines as ever: each word there knows where its own text stands.
- `live` and `taught word` give you a function too, and the same holds for it. It gives its value, or `nil` if something went wrong.
- While the `run` of that word is still being done, all is as ever: what goes wrong ends your `run`, and with it the lines of the program that use your word.
- A mistake of your own is still yours, before these lines and behind them, and you hear where it was. So is one in a function that you hand to the lines, like `every` of `app.layer`.
- With kit 3 or lower the mistake is thrown at whoever calls the function. If you don't catch it, your loop is over, and the person reads that your app went wrong.

A text that stays up to date is such a function too. Its kind is `live`, only the first value can be one, and others may stand behind it. These others need Tell 1.3, whatever the kit. This board has rows, and shows a text again when it is another one.

Save this as `apps/board/words.lua`:

    return { name = "board", kit = 4, uses = { "library" }, setup = function(app)
      local rows, shown = {}, {}
      app.word { name = "board", help = "Shows a text in a row of the board.",
        example = 'board "{n} bells" 2',
        takes = { { "words", "live" }, { "row", "number", from = 1, start = 1 } },
        run = function(me, words, row) rows[row] = words end }
      app.on("after step", function()
        for row, words in pairs(rows) do
          local now = words()
          if now and now ~= shown[row] then
            shown[row] = now
            app.tell("print", "row " .. app.text(row) .. ": " .. now)
          end
        end
      end)
    end }

Save this as `apps/board/bells.tell`:

    bells = 1
    board "{bells} bells hang here" 2
    wait 1s
    bells = 5
    wait 1s
    board "Come in"

Type:

    lua watch.lua apps/board/bells.tell board

It prints:

    row 2: 1 bells hang here
    row 2: 5 bells hang here
    row 1: Come in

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

There is a whole one to follow. [A plugin with its sound in Tell](plugin/README.md) leads from an empty folder to a plugin, and `warm` is in it: `plugin/example/parts/words.lua` has the word, and `warm.h` beside it the struct. It needs a C++ compiler.

Compile it with `-ffp-contract=off` wherever it is used. Without that a compiler may round `a * b + c` once and not twice, and then the sound you ship isn't quite the one you tuned.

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

### When its length changes

A setting says how many swings a bell does in a minute, and the unit works out one swing from it. What if the program changes the setting while a bell waits?

Save this as `apps/church/words.lua`:

    return { name = "church", kit = 3, goes_on = true, uses = { "library" }, setup = function(app)
      app.setting { name = "pace", kind = "number", above = 0, start = 120, whole = true,
        help = "How many swings a bell does in a minute." }
      app.unit { name = "swing", shown = "swings",
        seconds = function()
          local program = app.program()
          return 60 / (program and program.pace or 120)
        end }
    end }

`app.program()` is `nil` until a program has begun, and somebody may ask for a length before that. So `seconds` has an answer for then too.

Save this as `apps/church/slower.tell`:

    pace = 120
    big
      wait 4swings
      print "{clock.passed} s"
    wait 1s
    pace = 60

Type:

    lua watch.lua apps/church/slower.tell church

It prints:

    2 s

The swings get twice as long after one second, and the big bell doesn't care: how long it waits was worked out when it began. In a song that is wrong. With `goes_along = true` it is another way: when a swing gets longer or shorter while somebody waits, so does what is left of the wait. That needs `kit = 4`. This app can also stop the clock of its bells: then `seconds` gives `math.huge`.

Save this as `apps/church/words.lua`:

    return { name = "church", kit = 4, goes_on = true, uses = { "library" }, setup = function(app)
      local kept = app.memory()
      app.setting { name = "pace", kind = "number", above = 0, start = 120, whole = true,
        help = "How many swings a bell does in a minute." }
      app.unit { name = "swing", shown = "swings", goes_along = true,
        seconds = function()
          if kept.stopped then return math.huge end
          local program = app.program()
          return 60 / (program and program.pace or 120)
        end }
      app.event { name = "hold", run = function() kept.stopped = true end }
      app.event { name = "resume", run = function() kept.stopped = false end }
    end }

Type:

    lua watch.lua apps/church/slower.tell church

It prints:

    3 s

After one second two swings were over and two were left, and these take a second each now.

Say `whole = true` at such a setting, as here. Without it each thing has a `pace` of its own, and `seconds` only sees the one of the program. Then `pace = 60` in the lines of a bell changes nothing for the others, and nobody is told. Only at the left edge it does what the person meant.

Now a host stops the clock after one second and lets it go on after three.

Save this as `apps/church/stopped.lua`:

    local tell = dofile("tell.lua")
    local S = tell.SECOND
    local run = tell.open { apps = { "church" }, hears = { print = print } }
    run:start('wait 4swings\nprint "{clock.passed} s"')
    local function due() print(("due at %g s"):format(run:waiting() / S)) end
    due()
    run:send_at(1 * S, "hold")
    run:go_to(2.5 * S)
    due()
    run:send_at(3 * S, "resume")
    run:go_to(3.5 * S)
    due()
    run:go_to(5 * S)

Type:

    lua apps/church/stopped.lua

It prints:

    due at 2 s
    due at 2.5 s
    due at 4 s
    4 s

While the clock stands still nobody knows when the wait ends, so `waiting()` gives the next step. When it goes on, what was left is still left.

What goes along, and what doesn't:

- `wait` does, also in a taught word or a `try`. With `every 4swings` the round that is on its way does, and each one after it.
- A word of yours with `app.wait` or `app.during` does. So let a word that plays several things in a row wait from one to the next, with `app.wait(app.time(1, "swing"))`.
- `app.later(app.moment(), t)`, the moment that is `t` from now, and `app.wait_until` don't. A moment is worked out once and stays. So does a time that you told the host.
- `1s + 4swings` is one wait. If half of it is over, half of the new length is left.
- A unit without `goes_along` doesn't. How long a wait in it takes is worked out when it begins.

When it counts:

- Tell asks for the length after each moment in which something was done, and when the host goes on. So a line, an event with `send_at` and your `app.on("before step")` count right there.
- What the host sends at a moment comes before the waits that end there. So if an event stops the clock just then, they don't end. A line that stops it is one of the lines of that moment, and the others are still done.
- Does your host change the length by itself, without an event? Then it goes up to that time first with `go_to`, changes it, and goes on.
- A length that glides is many small changes, one in each step.
- `seconds` is asked often while something waits in that unit, and else only when a line uses a time in it. So it only looks and changes nothing.
- Does `seconds` go wrong, or give no number above 0? You are told once, and the last length that was right holds: for the waits on their way, and for each that begins meanwhile, like the next round of an `every`. As soon as `seconds` gives one again, what is left goes along with that.
- The last right length is from when Tell last asked. So if nothing has used the unit for a while, it may be an old one. If `seconds` never gave a right one, the line that needs it goes wrong.

### A host that gives the beat

In a song the host tells the app each beat: that is an event at an exact time. But the beats get longer when a line changes the tempo, or when somebody turns a knob in the host, and there are none while the song stands still. So the host never knows more than the next one.

This app has a tempo, a beat that goes along, and three events. `stopped` has `lasts = true`, so a new program hears it too.

Save this as `apps/march/words.lua`:

    return { name = "march", kit = 4, goes_on = true, uses = { "library" }, setup = function(app)
      local kept = app.memory()
      app.setting { name = "tempo", kind = "number", above = 0, start = 120, whole = true,
        help = "How many beats there are in a minute." }
      local function length()
        if kept.stopped then return math.huge end
        local program = app.program()
        return 60 / (program and program.tempo or 120)
      end
      app.unit { name = "beat", shown = "beats", goes_along = true, seconds = length }
      app.offers { name = "length", run = length }
      app.event { name = "beat", takes = { { "number", "number" } },
        run = function(n) app.tell("print", "beat " .. app.text(n)) end }
      app.event { name = "tempo", takes = { { "tempo", "number" } },
        run = function(tempo) app.program().tempo = tempo end }
      app.event { name = "stopped", takes = { { "still", "yes or no" } }, lasts = true,
        run = function(still) kept.stopped = still end }
    end }

The host keeps how much of a beat is left. It goes on to the next thing that is due, whatever that is, and then asks how long a beat is by now.

Save this as `apps/march/host.lua`:

    local tell = dofile("tell.lua")
    local S = tell.SECOND
    local run
    local function heard(text) print(("%.3f s  %s"):format(run:reached() / S, text)) end
    run = tell.open { apps = { "march" }, hears = { print = heard } }

    -- `left` of a beat is still to come, counted from the time `at`, and that is beat `number`. Tell's times
    -- are whole numbers, so `rest` is what lies behind `at`. Tell counts its own waits just so
    local at, rest, left, long, number = 0, 0, 0, 0, 1
    local function look(now)                             -- how long is a beat since then?
      local was = long
      long = run:look("length") * S
      if long ~= was and at < now then
        left, at, rest = left - (now - at - rest) / was, now, 0
      end
    end
    local function go(seconds)
      local to = math.floor(seconds * S + 0.5)
      look(run:reached())
      while run:reached() < to do
        local now, due, over = run:reached(), run:waiting() or to, rest + left * long
        local next, beat = math.min(to, due), at + math.floor(over + 0.5)
        -- What is due one time later Tell does in the same moment. So a beat there comes now
        if beat <= next or next == due and beat == due + 1 then
          next = math.max(now, math.min(next, beat))
          run:send_at(next, "beat", number)
          number, left, at, rest = number + 1, 1, beat, over - (beat - at)
        elseif due <= now then
          run:go_to(now + 1)                         -- what is due right now, and may change the length
          look(now)
        end
        if next > now then run:go_to(next) end
      end
    end

    run:start [[
    wait 1s
    tempo = 60
    print "slower"
    wait 4beats
    print "four beats later"
    ]]
    go(2.5)
    run:send_at(run:reached(), "tempo", 240)
    go(3)
    run:send_at(run:reached(), "stopped", true)
    go(5)
    run:send_at(run:reached(), "stopped", false)
    go(5.6)

Type:

    lua apps/march/host.lua

It prints:

    0.000 s  beat 1
    0.500 s  beat 2
    1.000 s  beat 3
    1.000 s  slower
    2.000 s  beat 4
    2.625 s  beat 5
    2.875 s  beat 6
    5.125 s  beat 7
    5.125 s  four beats later
    5.375 s  beat 8

After one second a line of the program makes the beats twice as long. At 2.5 s the host makes them four times as fast, when half of a beat is left. From 3 to 5 s the song stands still, and half of a beat is left all that time. The four beats that the program waits end right where the seventh beat is.

- Take `go` as it is. It may go on by a picture, by a block of samples or by a whole minute: the beats come at the same times.
- `number` is the host's, so the beats count on after `replace`. With `start` a song may begin again: set `at` to `run:reached()`, `left` to 0 and `number` to 1 there.
- Does your app change the length in `app.on("before step")`? `waiting()` doesn't know about that. Then let `go` go on by one step at most.

## An app that keeps something

Say a word hangs up a sign, and your app keeps all signs in a table. Now somebody replaces the program. The lines of a thing begin anew, they hang up their sign again, and now it hangs there twice. A thing that isn't in the program any more leaves its sign behind, and so does a program that isn't taken.

`start` and `reload` need no help: for each program that begins there, Tell does all of your `setup` again, so every table in it is a new one. What the host said with an event that `lasts` is said again.

For `replace` there are three helpers. What words change goes into `app.memory()`: if a new program isn't taken, all in it is again as it was. `app.on("anew", fn)` tells you which thing begins anew, and `app.on("gone", fn)` which one is gone, so you can forget what its lines did.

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

What you changed may be right, and still the new program isn't taken: something else in it hangs in its first moment, like a test without an end. A program that hangs never comes to its first wait, and Tell can't know that somebody will mend it later. So the old one goes on. Mend what hangs and save again. If it hangs only because of what others have reached by now, `reload` helps, for then all begins anew. But one that hangs by itself isn't taken by `reload` either.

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
      app.on("gone", function(thing) number_of[thing] = nil end)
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
- `replace` leaves every bell with its card. If somebody writes `bel` by mistake and saves, all bells go, and with the name right again the same ones come back. They have their cards then, and not what they had reached.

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

The example `scene` in `apps/` has all of this in a window: it also adds things, takes them away and holds one still.

### One certain thing

How does somebody hold one certain bell? If it is there already, they write `my_bell = nothing`, and your app puts the picked one on the card. When that one is taken away, `my_bell is nothing` is true. If nothing was picked, `tell my_bell strike` says so: "`my_bell` is nothing, so nobody does `strike`."

`my_bell = bell` is another thing: there `my_bell` is a name for all bells. So `my_bell is nothing` is no, even if none is there. Ask `my_bell.count` instead.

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

### One that stands still

A pause for one thing, and the others go on: **a held thing's clock stands still. It does none of its lines, and let go it goes on from where it was, as if no time had gone by for it.**

This app goes on top of the level above. `app.on("new", ...)` tells it which thing is which object, for `app.put` hands the number on to every app.

Save this as `apps/pause/words.lua`:

    return { name = "pause", kit = 4, goes_on = true, uses = { "level" }, setup = function(app)
      local thing_of = app.memory()
      app.on("new", function(thing, n)                 -- one that a line brings has no number
        if type(n) == "number" then thing_of[n] = thing end
      end)
      app.event { name = "hold", takes = { { "object", "number" }, { "still", "yes or no" } },
        run = function(n, still)
          local ok, why = (still and app.hold or app.let_go)(thing_of[n])
          if not ok then app.tell("print", why) end
        end }
    end }

Three bells ring each second. The third one is held in the middle of its wait, with 0.7 seconds left. Meanwhile it is told something, and gets another tone on its card.

Save this as `apps/pause/host.lua`:

    local tell = dofile("tell.lua")
    local run
    run = tell.open { apps = { "pause" }, hears = { print = function(text)
      print(("%.1f %s"):format(run:reached() / tell.SECOND, text))
    end } }
    run:send("level", { { name = "bell", card = {} }, { name = "bell", card = { tone = "d" } },
      { name = "bell", card = { tone = "e" } } })
    run:start [[
    bell
      tone = "c"
      teach strike
        print "{tone} is struck"
      repeat
        wait 1s
        print tone
    ]]
    local function go(seconds) run:go_to(seconds * tell.SECOND) end
    go(1.3)
    run:send("hold", 3, true)
    go(2.4)
    run:send("let", 3, "strike")
    run:send("edit", 3, "tone", "f")
    go(2.6)
    run:send("hold", 3, false)
    go(4.5)

Type:

    lua apps/pause/host.lua

It prints:

    1.0 c
    1.0 d
    1.0 e
    2.0 c
    2.0 d
    2.4 `bell` is held still, so it doesn't do `strike`.
    3.0 c
    3.0 d
    3.3 f
    4.0 c
    4.0 d
    4.3 f

It was let go at 2.6. The 0.7 seconds that were left are over at 3.3, and then it rings with its new tone.

What stands still:

- Waits, moves, `every`, `while` and `when`, its parts, and lines that it was told and is in the middle of. A question it asked stays open.
- A `when` that became true meanwhile does its lines when the thing goes on. One that is no again by then doesn't.
- Lines under a word that your app does later: they aren't done and give `nil`. So a part of a song is silent, and is back in time when it is let go. But a `wait` in lines that had begun does its rest. Ask `app.held` if it matters.
- What the thing had made isn't a part of it, so that goes on. And what another app moves in each step without lines of Tell goes on too. Such an app asks `app.held(thing)` first. One of kit 1 to 3 doesn't know of it, and does the lines that it keeps for later too.

What the others notice:

- Its values are there. Lines, your app and a card can read and change them.
- Who tells it something goes on at once, with a remark on that line, and it is never done. `tell everyone` passes by without a word, and `app.let` gives `nil` and a text.
- A line that needs a value which the held thing hasn't given yet waits until it goes on, with a remark. Nobody else waits for it.

What your app has to know:

- Hold in a word, an event, `app.on` or the `set` of a setting, like `active = no`, but not in a `get`. What the host sends at a moment comes before the waits that end there.
- If a word holds the thing whose line it is, none of its next lines is done. If a `set` does it, they still go on up to the next word or wait, and that word is still done. Either way somebody else has to let the thing go.
- `app.hold` takes one thing, or `app.program()`, see below. For a name of several go through `app.items`. To stop all of it, the host just doesn't go on.
- A thing that comes during a pause isn't held. Hold it in `app.on("new", ...)`, and it stands still before its first line. Until its lines run it has only what every thing begins with, and whoever asks for a value of it waits. After loading that is too early, see [Saving a program](#saving-a-program).
- Holds aren't counted. One `let_go` is enough, and one too many does nothing. If there are two reasons, like a pause and a mute button, keep both and let go when none is left.
- For a certain time: keep the moment of `app.later(app.moment(), t)`, and let go in `app.on("before step", ...)` once `app.passed` says yes. A wait in the lines of somebody who may stop is no good for it.
- `app.on("held", ...)` tells you when to draw it in another way. It never comes before the `new` of that thing. If the thing is taken away you hear `gone`, and not that it goes on.
- With `replace` its new lines begin when it is let go, and others see the values it had until then. A setting that your app keeps with `get` and `set` is at its start until then, unless somebody had changed it while the program ran. If its lines go and come back, one that your app put is still held, and any other is a new thing that isn't. After `start` and `reload` nothing is held.
- A wait and a move take just as long as they should. But a `while`, which does a round in each step, may lose one with each hold.

The left edge can stand still too. `app.hold(app.program())` holds its own lines: each `wait`, `every`, `when` and `while` there. It holds no thing, not even one that a line there made. All that stands above goes for it as for a thing, and this besides:

- A word that is taught there goes on if a thing does it.
- If it is held before its first line, at `start` or in `new`, the things begin without it. But one that uses a value of it waits for that value, as ever.

So a pause for all but the menu holds the left edge, and each thing but `menu`. The parts of a thing are in `app.things()` too, and they are held with it.

Save this as `apps/menu/words.lua`:

    return { name = "menu", kit = 4, uses = { "library" }, setup = function(app)
      local kept = app.memory()
      local function all_but_the_menu(what)
        what(app.program())
        for _, thing in ipairs(app.things()) do
          if app.text(thing) ~= "menu" and not app.outer(thing) then what(thing) end
        end
      end
      app.setting { name = "paused", kind = "yes or no", start = false, whole = true,
        help = "Does all but the menu stand still?",
        get = function() return kept.paused end,
        set = function(_, yes)
          kept.paused = yes
          all_but_the_menu(yes and app.hold or app.let_go)
        end }
    end }

Save this as `apps/menu/game.tell`:

    score = 0
    repeat 3
      wait 1s
      score += 1
      print "score {score}"
    cat
      repeat 3
        wait 1s
        print "meow"
    menu
      wait 1.5s
      paused = yes
      print "the menu, at {clock.passed} s"
      wait 3s
      paused = no
      print "and on, at {clock.passed} s"

Type:

    lua watch.lua apps/menu/game.tell menu

It prints:

    score 1
    meow
    the menu, at 1.5 s
    and on, at 4.5 s
    score 2
    meow
    score 3
    meow

This small one lets go of everything, also of what was off before. The next part has a pause that doesn't.

## Saving a program

A game is saved, ends, and goes on tomorrow. Tell saves values, and not the place in the lines.

- **What comes back** is each value that begins straight at the left edge, or straight in a thing.
- **What begins from the top** is the rest: all lines, and with them waits, clocks and questions. The lines are done again, with the saved values in the place of the typed ones.

The example is a small game engine with the three things that meet in each: a pause that doesn't wake what was off before, a save, and two rooms with a door each. Three files do it. The first turns one of Tell's values into plain data, and back. A thing is the number of its object there.

Save this as `apps/house/plain.lua`:

    -- One of Tell's values as plain data, and back. A thing is a number there.
    -- What can't be saved goes into `lost`
    local function gone(app, v) return app.kind(v) == "thing" and app.gone(v) end
    local function plain(app, v, number_of, lost)
      local kind = app.kind(v)
      if kind == "number" or kind == "text" or kind == "yes or no" then return v end
      if v == app.nothing or gone(app, v) then return { is = "nothing" } end
      local r = { is = kind }
      if kind == "list" then                             -- without those that were taken away
        for _, x in ipairs(v) do
          if not gone(app, x) then r[#r + 1] = plain(app, x, number_of, lost) end
        end
      elseif kind == "named" then                        -- like `price."apple" = 5`
        for _, name in ipairs(v.order) do
          local x = v.by[name]
          if not gone(app, x) then r[#r + 1] = { name, plain(app, x, number_of, lost) } end
        end
      elseif kind == "time" then
        r.of = {}
        for unit, n in pairs(v) do r.of[unit] = n end
      elseif app.name(v) then                            -- `lamp`: all lamps there are
        r.is, r.name = "name", app.name(v)
      elseif kind == "thing" and number_of[v] then
        r.number = number_of[v]
      else
        lost[#lost + 1] = app.what(v)
      end
      return r
    end
    local function back(app, p, thing_of)
      if type(p) ~= "table" then return p end
      local r, by = {}, {}
      if p.is == "nothing" then return app.nothing end
      if p.is == "name" then return app.called(p.name) or app.nothing end
      if p.is == "thing" then return thing_of[p.number] or app.nothing end
      if p.is == "time" then
        for unit, n in pairs(p.of) do r[unit] = n end
        return app.time(r)
      end
      if p.is == "list" then
        for i, x in ipairs(p) do r[i] = back(app, x, thing_of) end
        return app.list(r)
      end
      for i, x in ipairs(p) do r[i], by[x[1]] = x[1], back(app, x[2], thing_of) end
      return app.named(r, by)
    end
    return { plain = plain, back = back }


If your app brings values of its own, like a color, add them: `kind` is their sort, and `v.name` their name. What can't be saved is in `lost`, so the host can say so and leave the old file as it is.

The app says `saves = true`. Then `app.give(thing, { light = 3 })` gives a thing what it had reached before, each value once, and `app.give(app.program(), { score = 7 })` does the same at the left edge. If the line `light = ...` hasn't had its turn yet, 3 stands there in place of the typed one. So it does if you give it in `app.on("anew")`, for the new lines are still to come. If it had, `light` is 3 at once. After that it is a value like any other: a line changes it, and if somebody types another `light = ...` while the game runs, that one counts. What you don't name stays as it is.

A card is something else. `app.change(thing, card)` is for what somebody sets in an editor, and it goes before the typed line for as long as it is there. A thing may have both. Then the given value counts, for it was reached later, and the card is still there for the next `start`.

Save this as `apps/house/words.lua`:

    local values = dofile("apps/house/plain.lua")
    return { name = "house", kit = 4, goes_on = true, saves = true, uses = { "library" },
      setup = function(app)
      local state = { program = {}, objects = {} }
      local thing_of, number_of, off = app.memory(), app.memory(), app.memory()
      local made, room = app.memory(), app.memory()
      room.last = 0                                      -- the highest number so far
      app.puts(function() return true end)
      app.word { name = "make", help = "Brings one more.", example = "make coin", gives = "thing",
        takes = { { "what", "new thing" } },
        run = function(me, what) return app.new(what, me) end }
      app.on("new", function(thing, n)
        if thing == app.program() or app.outer(thing) then return end
        if type(n) ~= "number" then                      -- a line made it, so it gets a number here
          n = room.last + 1
          room.last, made[thing], room.is_new = n, n, true
        end
        thing_of[n], number_of[thing] = thing, n
      end)
      app.on("gone", function(thing)                     -- one that the app put may still come back
        if made[thing] then thing_of[made[thing]] = nil end
        number_of[thing], off[thing], made[thing] = nil, nil, nil
      end)

      -- Two reasons to stand still: the room pauses, or this one is off
      local function settle(thing)
        if room.pauses or off[thing] then app.hold(thing) else app.let_go(thing) end
      end
      local function settle_all()
        for _, thing in pairs(thing_of) do
          if not app.gone(thing) then settle(thing) end
        end
      end
      app.setting { name = "active", kind = "yes or no", start = true, help = "Does it go on?",
        get = function(thing) return not off[thing] end,
        set = function(thing, yes) off[thing] = not yes; settle(thing) end }
      app.event { name = "pause", takes = { { "on", "yes or no" } },
        run = function(on) room.pauses = on; settle_all() end }

      local function give(what, saved)
        local r = {}
        for name, v in pairs(saved) do r[name] = values.back(app, v, thing_of) end
        local _, why = app.give(what, r)
        if why then app.tell("print", why) end
      end
      local function bring()
        local stays, new = {}, {}
        for _, o in ipairs(state.objects) do
          stays[o.number], room.last = true, math.max(room.last, o.number)
        end
        for n, thing in pairs(thing_of) do
          if not stays[n] then app.remove(thing); thing_of[n] = nil end
        end
        for _, o in ipairs(state.objects) do             -- first all of them
          local n = o.number
          if not thing_of[n] or app.gone(thing_of[n]) then
            local thing, why = app.put(o.name, nil, n)
            if thing then
              thing_of[n], number_of[thing], off[thing] = thing, n, o.off
              new[#new + 1] = o
            else app.tell("print", why) end
          end
        end
        for _, o in ipairs(new) do give(thing_of[o.number], o.values or {}) end
        give(app.program(), state.program)               -- at last, for a value may be any thing
        room.is_new = true
      end
      app.on("start", bring)
      app.on("after step", function()                    -- by now their first lines are done
        if room.is_new then room.is_new = false; settle_all() end
      end)
      app.event { name = "load", takes = { { "state", "any" } }, lasts = true,
        run = function(new)
          state = new
          if app.program() then bring() end              -- there is none before `start`
        end }

      local function saved(what, lost)
        local r = {}
        for _, row in ipairs(app.card(what)) do
          local v = row.now
          if v == nil then v = row.waits end             -- its line hasn't had its turn yet
          if v ~= nil then r[row.name] = values.plain(app, v, number_of, lost) end
        end
        return r
      end
      app.offers { name = "save", run = function()
        local lost, objects = {}, {}
        for _, thing in ipairs(app.things()) do
          if number_of[thing] then                       -- a part has none
            local own = {}                               -- what is lost of this one
            objects[#objects + 1] = { number = number_of[thing], name = app.text(thing),
              off = off[thing], values = saved(thing, own), lost = own }
            for _, what in ipairs(own) do lost[#lost + 1] = what end
          end
        end
        return { program = saved(app.program(), lost), objects = objects, lost = lost }
      end }
      app.event { name = "do", takes = { { "object", "number" }, { "word", "text" } },
        run = function(n, word) app.let(thing_of[n], word) end }
      app.event { name = "take", takes = { { "object", "number" } },
        run = function(n) app.remove(thing_of[n]) end }
    end }

The host has the rooms, the file and the time. The lines at the left edge and the cat are the same in both rooms. Each door gives its points once.

Save this as `apps/house/game.lua`:

    local tell = dofile("tell.lua")
    local FILE = "apps/house/saved.lua"
    local ALL = [[
    score = 0
    picked = nothing
    won = no
    when score > 12 and not won
      won = yes
      print "You win!"
    teach look
      print "score {score}, coins {coin.count}, nobody is picked: {picked is nothing}"
    coin
      worth = 5
    cat
      steps = 0
      every 1s
        steps += 1
        print "cat {steps}"
    ]]
    local game = {
      hall = { program = ALL .. [[
    door
      known = no
      if not known
        known = yes
        score += 10
        print "a door in the hall"
    lamp
      light = 1
      every 1s
        print "lamp {light}"
      teach touch
        light += 2
        picked = me
      teach rest
        active = no
    ]], objects = { { number = 1, name = "door" }, { number = 2, name = "lamp" },
        { number = 3, name = "lamp" }, { number = 9, name = "cat" } } },
      cellar = { program = ALL .. [[
    door
      mine = make coin
      known = no
      if not known
        known = yes
        score += 5
        print "a door in the cellar"
    ]], objects = { { number = 4, name = "door" } } },
    }
    local CAT = 9                                        -- it comes along
    local here, rooms = "hall", { hall = game.hall.objects, cellar = game.cellar.objects }
    local run = tell.open { apps = { "house" }, hears = { print = print } }
    local function go(seconds) run:go_to(run:reached() + seconds * tell.SECOND) end
    local function send(...) run:send(...); run:step() end

    local function tell_lost(lost)                       -- was anything?
      if lost[1] then print("This can't be saved: " .. table.concat(lost, ", ")) end
      return lost[1] ~= nil
    end
    local function enter(name)
      local was, stays = run:look("save").objects, {}
      for _, o in ipairs(was) do
        if o.number == CAT then stays[1] = o else tell_lost(o.lost) end
      end
      send("load", { program = {}, objects = stays })    -- the room is empty now
      local ok, line, text = run:replace(game[name].program)
      if ok then
        rooms[here], here = was, name
      else print(line, text) end                         -- then the old things come back
      local objects = { stays[1] }
      for _, o in ipairs(ok and rooms[name] or was) do
        if o.number ~= CAT then objects[#objects + 1] = o end
      end
      send("load", { program = {}, objects = objects })
    end

    local function written(v)                            -- plain data as a text that Lua reads
      if type(v) == "number" then return ("%.17g"):format(v) end
      if type(v) == "string" then return ("%q"):format(v) end
      if type(v) ~= "table" then return tostring(v) end
      local r = {}
      for name, x in pairs(v) do r[#r + 1] = ("[%s] = %s"):format(written(name), written(x)) end
      return "{ " .. table.concat(r, ", ") .. " }"
    end
    local function save()
      local now = run:look("save")
      if tell_lost(now.lost) then return end             -- the old file stays as it is
      local file = assert(io.open(FILE, "w"))
      file:write("return ", written { here = here, rooms = rooms, now = now }, "\n")
      file:close()
    end
    local function load_it()
      local saved = dofile(FILE)
      here, rooms = saved.here, saved.rooms
      run:send("load", saved.now)
      run:start(game[here].program)
    end

    if arg[1] == "new" then
      run:send("load", { program = {}, objects = rooms.hall })
      run:start(game.hall.program)
      go(1.5)
      send("do", 2, "touch")
      send("do", 3, "rest")
      send("pause", true)
      go(5)
      print("-- on")
      send("pause", false)
      go(1)
      print("-- to the cellar")
      enter("cellar")
      go(1)
      send("do", CAT, "look")
      save()
    elseif arg[1] == "load" then
      load_it()
      go(1.5)
      send("do", CAT, "look")
      print("-- to the hall")
      enter("hall")
      go(1)
      send("do", CAT, "look")
    end

In the new game one lamp is touched and the other one goes to rest. Then comes a pause of 5 seconds. Nobody does anything in it, and the lamp that rests still does when it is over. In the cellar the game is saved, and ends. The second command goes on with it, and back into the hall.

Type:

    lua apps/house/game.lua new

It prints:

    a door in the hall
    cat 1
    lamp 1
    lamp 1
    -- on
    cat 2
    lamp 3
    -- to the cellar
    a door in the cellar
    You win!
    cat 3
    score 15, coins 1, nobody is picked: yes

Type:

    lua apps/house/game.lua load

It prints:

    cat 4
    score 15, coins 1, nobody is picked: yes
    -- to the hall
    cat 5
    lamp 3
    score 15, coins 0, nobody is picked: yes

**Whoever writes the program** has to know this:

- What is to be saved begins straight at the left edge, or straight in a thing. A name that begins in a `when`, under an `if`, in a `repeat` or in a taught word isn't in the save, and nobody is told.
- A list still has a thing that was taken away. After loading it hasn't.
- Only the first line `name = ...` is replaced. Each line below it is done again with each load, and also when somebody comes back into a room. With `score += 10` straight in the door, the score gets 10 more each time. `bag += "key"` puts in one more key, and a line `make coin` makes one more coin. So ask first, as the doors do with `known`. `mine = make coin` needs no asking: `mine` has its coin already, so none is made.
- A `when` that is true after loading does its lines again. Let it remember, like `won` here. Without it, `You win!` comes with each load.
- If a part moves along with its thing, begin the place of the thing above its first `wait`. Behind a `wait` the thing gets there late, and the part, which is already back in its place, moves along once more.
- What a word still had to do behind a `wait` isn't done any more, and waits begin anew. An `every 2s` never comes if each visit is shorter than that. A question that was open is asked again.

**What the app does:**

- It puts all things first, then gives each of them its values, and then the program. A value may be any of the things, so all have to be there. Note the number when `app.put` gives you the thing: at `start` the moment `new` comes only after your function.
- It takes `now` of a row, and `waits` as long as there is no `now`. Then the line hasn't had its turn. If there is neither, leave the value out, for the line gives the typed one.
- `app.give` refuses the whole table if one value in it is wrong. Give them one by one, and a wrong one harms no other. If no line gives a name any more, the text behind `true` says so. Keep that value in your file, or the next save loses it.
- A setting without a line has no row. You know your settings, so save them yourself, as `off` here.
- A value may be a name: with `mate = lamp` it is each lamp there is, and not a certain one. `app.name` gives that name, and `app.called` makes the value of it again, also when no lamp is there yet. With `each lamp l`, `l.bulb` may be several bulbs of one lamp. That is no name, so it can't be saved.
- A thing that a line made, like the coin, gets a number in `new`. So it is saved as all others are, and the next load puts it there. For that `app.puts` says yes for its name.
- What was held is held again after loading. First let the first lines run, one step, and then hold: here `after step` does it. A thing that you hold in `new`, before its first line, doesn't have its given values yet. They come with its lines, and only a setting without a line is there at once. Whoever asks for a value of it waits.
- A thing that begins by itself, for `app.puts` says no for it, isn't there yet at `start`. An event right behind `start` can give it as a value, or take it away if it was gone. By then its first lines are done.
- Between two days somebody may have typed `lives = 5` in place of `lives = 3`. A loaded game still has 3. If the new line shall count, save each row's `typed` too, and leave a value out if `typed` is another one now. A line that works its value out, like `random 100`, has no `typed`: save that always.

**What the host does:**

- It loads with `start`, also in the middle of a game: first `load`, then `start`, as `load_it` here. Don't give the saved values to a game whose lines go on. A word in the middle of its wait would still pay afterwards.
- An event that `lasts` is heard again with each `start` and `reload`, so they go back to what was loaded last. For a new game it sends the first rooms.
- It does one `step` before it saves. What it has just sent, like an answer, isn't in the values before.
- It writes the plain data in its own way, here as a text that Lua reads.
- Dice fall in another way after loading. If they shall go on, bring a `chance` of your own in `open`, and save where it is.

### From one room to the next

A room is a program too. Each has the same lines at the left edge and other things below, and a `replace` leads from one to the next. **What is in both goes on, the rest goes, and what is new begins.** `enter` in the example above does it, in this order:

1. Ask `save` what is in the room. That is what it keeps while nobody is there. If a value of a thing that stays behind can't be saved, say so and go on: when somebody comes back it begins with the typed one. What the program and the cat have goes on by itself, whatever it is.
2. Take its things away, all but those that come along, and do one step. Now the room is empty.
3. `replace` with the program of the next room.
4. Put the things of that room, with what they had reached.

- The second one matters. For Tell a door is a door, in both rooms. If the door of the hall were still there, it would do the first lines of the cellar's door, and the points would come twice.
- Nobody changed the left edge, so it goes on: the score counts through all rooms.
- The cat has the same number in both rooms, so nobody touches it. It goes on in the middle of its wait.
- If the next room isn't taken, the old things are put again, with what they had, and you are still in the old room. Their lines run from the top then, as whenever somebody comes in. `tell.compile` finds what is wrong with a text before, but not a slip that only shows when it runs. Such a slip at the left edge keeps you out too. One in the lines of a thing doesn't, for the things come behind the program: you are in the new room, and it is told there.
- `picked` was a lamp of the hall. It stayed behind, so `picked is nothing` from then on, also when you come back: that is a new lamp. If it shall be picked again, keep its number and give it to the program behind the last step.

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
        problem = function(line, text)                   -- if nobody knows the line, it is nil
          print((line and "line " .. line .. ": " or "") .. text)
        end } }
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

## The same on every computer

However you cut time, the same comes out. Three things can still differ from one computer to the next, and you can bring your own for each.

- Chance: bring `chance`, a function that is called like `math.random` and gives the same row of numbers each time.
- Sines, roots and powers: their last digit may differ. Bring `maths`.
- A long calculation lets the others have a turn every now and then, and one that can't is stopped after 5 seconds. A slow computer gets less far in that time. Bring `patience = tell.patience.by_rounds(1000, 100000)`: it counts rounds, not seconds. After the first number the others get a turn, and after the second Tell gives up.

The step must be the same too: a `while` without a wait goes round once in each step.

# All of it

Each part of a description stands here. What isn't marked `must` may be left out. Where nothing about a kit stands, kit 1 is enough.

## app: the file words.lua

- `name`: must. The name of the folder.
- `kit`: must. The kit it was written for. Today that is 4. If the app uses something of a newer kit than it says here, Tell tells you which one it needs.
- `uses`: apps whose words it also has, like `{ "library" }`.
- `without`: words of those apps that it leaves out.
- `goes_on`: `true` if its things may go on while a program is replaced. Needs `kit = 3`. See "Change it while it runs".
- `saves`: `true` if it gives things or the program itself values that they had reached before, with `app.give`, as after loading a game. Needs `kit = 4`. See "Saving a program".
- `setup`: must. The function that gets `app` and brings everything.

## word: app.word { ... }

- `name`: must. One word of small letters. Numbers may follow.
- `help`: must. What it does, in a sentence.
- `example`: a line that uses it, or a list of them. A must if it takes values. Messages show it.
- `takes`: a list of the values it takes, in order. See `take`.
- `any_order`: `true` if the values may come in any order. Tell sorts them by their kind.
- `gives`: the kind of value it gives back. Such a word can't stand alone on a line: write `x = ...` or `if ...`. `"never"` means that no line after it runs, so it can also end a word that does itself, and `"parts"` that one of its parts must be named. A word that brings a `new thing` and gives just that, `"thing"`, may do both: `hang bell` and `mine = hang bell`. That needs kit 3.
- `parts`: what stands behind a dot, each with its kind, like `{ height = "number" }`. Then `run` gives a table with them. If the word takes values, brackets go around it all, `(on_screen bell).x`, and that needs Tell 1.3, whatever the kit. See [Parts of what a word gives](#parts-of-what-a-word-gives).
- `finds`: `true` if it looks for a thing. `run` gives that thing or nothing. The program gets yes or no, and `it` is the thing.
- `changes`: what it gives changes by itself. `"always"`: at any moment, so `when` can wait for it. `"between"`: only from one use to the next.
- `takes_time`: `true` if it waits for something. The next line waits too.
- `sets`: the settings of a thing that it changes, like `{ "x" }`.
- `opens`: lines may stand under it. This names what sort of lines. `run` gets them as a function, after all values. See "Lines that you do later".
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
- `many`: `true` if as many as you like may come. Only for the last one. `run` gets each as a value of its own, not a table of them: `run = function(me, what, ...)`. How many there are says `select("#", ...)`.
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
- `live`: a text that stays up to date. You get a function that gives the text of now. See "Lines that you do later". Only for the first value. In `any_order` it is the one that is typed first. If that value is `many`, each of the texts stays up to date, and you get a function for each.
- `file`: the name of a file.
- `taught word`: the name of a word that the program taught, typed in quotes: `does "hop"`. You get it as a function. See "Lines that you do later". Only for the first value.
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
- `seconds`: must. A function that gives how many seconds one is, more than 0. It is asked each time, so it may change. With `goes_along` it may give `math.huge`: the clock of that unit stands still, and no wait in it ends.
- `goes_along`: `true` if what is left of a wait gets longer or shorter with the unit. Needs kit 4. See "When its length changes".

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
- `call(name, me, ...)`: does a word, with its values, and gives what it gives. It may be a word of an app that you use, like `app.call("lower", me, text)`. A plain value for a text that stays up to date needs Tell 1.3, whatever the kit. Does that word wait? Then yours needs `takes_time` too.
- `file(path)`: another Lua file of your folder, without `.lua`. It is loaded once.
- `host`: what the host brings. See `host`.
- `again()`: the program wants to begin again.
- `uses(word)`: is that word in the program?
- `place(name)`: where the text stands that `run` got for its value `name`, as a table, or `nil`. For a value with `many`, `place(name, 2)` is the second. Needs kit 3. See below.
- `place(noted)`: where a text stands now. `noted` is a table that `place(name)` gave before. Needs kit 4. See below.
- `memory()`: an empty table for what your words change. If a program that replaces another isn't taken, all in it is again as it was, tables in tables too. With `replace` it goes on. With `start` and `reload` it is empty again. Needs kit 3. See "An app that keeps something".
- `sound()`: what the program became if it has a line `every sample`, or `nil`. `lua` is the text that plays it, and `knobs` has the `name`, `kind`, `start`, `from` and `to` of each, and `percent`: was it typed with a `%`? Needs kit 2.

There are four answers to where a text stands.

- It was typed right there: `line`, and `from` and `to`, the first and the last letter between the quotes. They are bytes from 1, in the line as it was typed. The letter `i` of the text stands at `from + i - 1`. An empty text has a `to` that is one less than `from`.
- It was typed there with `{ }` in it: only `line`. Its letters aren't those that your word gets.
- It comes from a name, a sum, a list, a taught word or `app.call`, or no word is being done, as in an event: `nil`. If the event does lines of the person, a word in them knows its place.
- It stands in a file that the program uses: the same as above, for a line of that file, and `file` is the name behind `use`.

`place(noted)` gives a new table with the same four, as they are now, or `nil`.

- You may ask it at any time: in an event, in an offer, in the moment `replaced`. You may also hand the table to your host and get it back.
- It gives `nil` if the lines the text stood in are others now, or gone. That goes by all lines of the thing it stood in, or by all at the left edge: one of them changed, and the answer is `nil`. If the word is done again, `place(name)` gives you the new place.
- Notes, empty lines, wider gaps and other things around it only move it. If a minus turns the whole thing off, the text still stands there.
- It has to be the very table you got. A copy, or a table of your own, is a mistake of your app.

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
- `wait(t)`: waits that long. It goes along with a unit that says `goes_along`.
- `frame()`: waits for the next step.
- `during(t, fn)`: calls `fn` in each step for that long, with a number that goes from 0 to 1. It goes along like `wait`.
- `waiting()`: gives a function that says whether anybody still waits here.
- `moment()`: this very moment, as a value. In an event it is the next step. The moment of the event itself is what `run:reached()` gives the host.
- `later(moment, t)`: the moment that much later. This adds up exactly, however often. Seconds don't. It stays, whatever becomes of a unit in `t`.
- `wait_until(moment)`: waits up to then, and goes along with nothing.
- `passed(moment)`: is it over?

These are about the things of a program.

- `program()`: the program itself. It has the settings that are `whole`.
- `things()`: all things that are there, and their parts. `things(name)`: a list of all of that name, like `"bell"`, or `"tower.bell"` for a part. If the program has no such thing it is empty, and behind it comes a text. A name needs kit 3.
- `thing(name)`: the one of that name, or `nil` and a text if there is none or more than one. Needs kit 3.
- `new(kind, from)`: brings a new thing. `kind` is what a value of the kind `new thing` gives you. Its lines run at once, before you get it.
- `put(name, values, from)`: one more of a thing that you said `puts` for, with these values on its card. It gives the thing, or `nil`, a text and a list, see below. You get it before its lines have run. They run after your function, and no time goes by in between. If they need a value that isn't there yet, they wait for it. In the moment `start` it works already. `from` goes to your `new`, there and in `new(kind, from)`. Needs kit 3.
- `card(what)`: with which values a thing begins, for a name or a thing. For `app.program()` it is the left edge. A list of rows, see below. Needs kit 3, and an app that says `puts` or `saves`.
- `change(thing, values)`: gives the thing another card, all of it. What is another value than on the card before is given at once, the outer thing first and then its parts. What isn't on it any more is again what its line says, if that is typed. All else goes as if a line had changed the thing: a part whose value on the card is the same moves along with the thing it is in. It gives `true`, or `nil`, a text and a list, see below, and then nothing changed. Needs kit 3, and an app that says `puts`.
- `give(thing, values)`: gives a thing, or `app.program()`, values that it had reached before, each one once. Each counts in the place of the first typed one and of the one on the card, or right now if that line had its turn. After that it is a value like any other. What isn't named stays as it is. It gives the same as `change`. For a part, give `["bulb.size"]` to the thing it is in. Needs kit 4, and an app that says `saves`. See "Saving a program".
- `taught(what)`: which words the program taught, for a name or a thing. A list of rows, see below. For those of the left edge, which every thing can do too, it is `taught("Program")`. Needs kit 3, and an app that says `puts` or `saves`.
- `let(thing, word, ...)`: lets a thing do a word that the program taught, with its values, also one that waits. It gives `true`, or `nil` and a text. A thing that hasn't begun does it as soon as it has, also if the program is replaced meanwhile. If it can't do that word any more by then, that is told as a problem, with the same text. What goes wrong in the lines of the word is told to the person as ever. Needs kit 3.
- `name(value)`: the name, like `"lamp"`, if the value stands for each thing called so, as in `mate = lamp`. For a part it is `"lamp.bulb"`, and for all things `"everyone"`. For all else, also for a certain lamp, it is `nil`. Needs kit 4. See "Saving a program".
- `called(name)`: the value that `name` gives this name for. It works in the moment `start` already, and while no such thing is there. If the program has no lines for it, it gives `nil` and a text. Needs kit 4.
- `remove(thing)`: takes it away. For the program itself it gives `nil` and a text, if your app says `kit = 4`.
- `gone(thing)`: was it taken away? With `kit = 4` it says yes for a thing of an earlier run too.
- `hold(thing)`: its clock stands still up to `let_go`, and that of its parts too. `hold(app.program())` holds the lines at the left edge. It gives `true`, or `nil` and a text. Needs kit 4. See "One that stands still".
- `let_go(thing)`: a thing that is held goes on. It gives `true`, or `nil` and a text. Needs kit 4.
- `held(thing)`: is it held, or what it is a part of? Needs kit 4.
- `outer(thing)`: the thing it is a part of, or `nil`.
- `parts(thing)`: its parts that are there.
- `has_parts(thing)`: do its lines bring any parts?
- `given(thing, name)`: did anybody give it a value for that setting?
- `peek(fn)`: what a function of the program gives right now. For the kind `live`.
- `layer(me, every)`: what lines under your word are about. Hand it to the function that you get for `opens`. See "Lines that you do later".

A card takes names from the lines of the thing, and settings. For a part it is `["bulb.size"] = 4`. Each value has to be one of Tell's own or one of your app's, and a setting is checked as a typed one.

- If one of the values can't be on a card, `put` and `change` refuse all of it: they give `nil`, a text that says why, and a Lua table with that name.
- If no line gives a name, maybe since the program changed, all else is done. They give what they always give, and behind it a text and a Lua table with each such name. The value stays on the card and waits. It counts as soon as a program has a line for it.

A row of `card` has:

- the name as `name`, and its line as `line`, in the order of the lines. If that is in a file that the program uses, `file` is the name behind `use`.
- its kind as `kind`, a text, if it can be told. For a setting that is all it can be, like `"number text"`.
- if the value is typed there: the value as `start`, and how it stands there as `typed`, like `2s`.
- for a setting its limits, as the app says them: `from`, `above` and `to`.
- if its kind is a sort of an app, like `color`: `choices`, a Lua table with all values of that sort, in the order in which they were brought.
- for a thing also what is on its card, as `card`, and what it is by now, as `now`. The program has no `card`.
- if an app says `saves`: no `now` before its line had its turn. Until then `waits` is what will stand there in place of the typed value: what was given, or else what is on the card.

A row of `taught` has the `name` of the word, its `line`, and `takes`: a Lua table with the names of its values, in their order. `file` is as above. Before a program runs, `tell.compile` gives them too.

## moment: when app.on does something

- `start`: a program begins. Its things are known, but none has begun, and the program itself hasn't got its settings yet.
- `new`: a new thing is there. The function gets it. It comes for the program itself too, before all things.
- `before step`: before each step.
- `after step`: after each step.
- `stop`: the program ends.
- `anew`: the lines of a thing begin anew, because the program was replaced. The function gets the thing, or the program for the left edge, before they do. The old lines aren't stopped yet, so a word that was still at it can put right what it did: a `jump` of the games lands here. You may take things away here, and put new ones. One that is gone by then hears nothing, and each other one does. Needs kit 3.
- `gone`: a thing was taken away, by a word, or because it isn't in the program any more. The function gets it. An app of kit 4 hears it only behind the `new` of that thing, and never of one that had none. Needs kit 3.
- `replaced`: a new program was taken, and what wasn't changed goes on. Needs kit 3.
- `held`: a thing is held from now on, or goes on again. The function gets the thing, or the program for the left edge, and `true` if it is held, else `false`. It comes for each of its parts too, and only behind the `new` of that one. Needs kit 4.

What your functions for `anew` and `gone` change belongs into a `memory()`: the new program may still turn out wrong.

## host: what app.host has

- `files`: reads and writes files. It is `nil` if the host has none.
- `calendar`: a function that gives the seconds since 1970.

# What a host can do

A host says no kit. Where it says here that something needs kit 3, that is Tell 1.2 or newer, whatever the apps say. And where it says kit 4, that is Tell 1.3 or newer.

## open: tell.open { ... }

- `apps`: must. The apps, like `{ "bells" }`.
- `folder`: where the program is. `use "tools"` looks there.
- `name`: what the program is called.
- `hears`: functions by the name of what an app `tells`. For what Tell itself says, see `own`.
- `files`: functions that read and write files, in place of real ones. See below.
- `calendar`: a function that gives the seconds since 1970.
- `maths`: functions in place of Tell's own for sines, roots and the like. See below.
- `chance`: a function in place of `math.random`.
- `patience`: how long a calculation may go on before others get their turn. The limits a person meets stand in `RULES.md`, under "what doesn't come to an end is stopped".
- `step`: how long one step is. 1/60 of a second if you say nothing.

`files` has up to four functions. Leave out what a program may not do here: whoever uses such a word is told so.

    read(name)              the text; nil if there is no such file; nil and why if it can't be read
    write(name, text, more) true, or nil and why. If `more` is true, the text goes behind what is there
    delete(name)            true, or nil and why
    rename(name, new)       true, or nil and why

`maths` may have these five. Bring those that your computers do differently, and leave out the others. Angles are in radians.

    power(a, b)             `a` to the power of `b`, for `a ^ b`
    root(a)                 the square root of `a`
    log(a)                  the natural logarithm of `a`
    sin(a)                  the sine of the angle `a`
    angle(y, x)             the angle of the way to the point `x`, `y`, as `atan2(y, x)` in C gives it

Leave `slack` and `level` alone: with them Tell looks whether two numbers are the same. And for chance there is `chance`.

## own: what Tell itself says

- `problem`: something went wrong in the program, and the rest of it goes on. It comes with the line and a text. The line is `nil` if nobody knows it, as when an event of your app goes wrong. Behind them come `from` and `to`, the first and the last wrong letter in that line, if they are known: bytes from 1, as the line was typed. These two need kit 3.
- `remark`: a line of the program can be done, but maybe it wasn't meant so. It comes like a `problem`, with the line, a text, `from` and `to`, and nothing stops. Show it quietly beside its line. Right after `begins` or `replaced` you hear all that are known by then, and the others when they show, once for each line. An `if` at the start that asks something like `clock.hour` gets one only when it says no. Each new program tells all of its own anew, so forget the old ones at `begins` and `replaced`. Needs kit 3.
- `bug`: an app is wrong. It comes with a text for the maker.
- `again`: the program wants to begin again. Tell leaves that to you: `start` it once more, when `step` or `go_to` is done.
- `begins`: a new program begins.
- `replaced`: a new program has taken over with `replace`, and the rest goes on. If all of it begins anew, you hear `begins` instead. Needs kit 3.
- `changed`: an app changed a card, or gave a value with `app.give` that is another one than before. The problems you heard before say nothing any more, so take them away. One comes again if its lines go wrong again, but not if those lines had already ended. A program that couldn't be taken isn't meant. Needs kit 3.

If you don't listen to `problem`, `remark` or `bug`, Tell prints it.

## run: what open gives you

- `start(source)`: begins a program: its text, or one that was made ready ahead. It gives `true`, or `nil`, the line and what is wrong. A remark changes nothing in that: it still gives `true`, and `hears` gets the remark. The line is 0 if a ready one doesn't fit. Behind these come `from` and `to`, the first and the last wrong letter in that line, if they are known. They need kit 3. In a file that the program uses they aren't known.
- `reload(source)`: the same, but the old program also goes on if the first lines of the new one go wrong when they run.
- `replace(source)`: the same as `reload`, but what nobody changed goes on, and what somebody reached stays. If an app doesn't say `goes_on`, or for a sound, it is `reload`. Needs kit 3. See "Change it while it runs".
- `step()`: goes on by one step.
- `go_to(time)`: goes on up to that time, and stops right before what is due just there. That is done when you go on, so there something may still happen.
- `send(name, ...)`: an event happened. The program hears it when it goes on, together with whatever is due next, and at the latest with the next step.
- `send_at(time, name, ...)`: it happened at that time. After `go_to` with the same time it is still to come. For right now it is `run:send_at(run:reached(), name)`.
- `look(name)`: what an app offers.
- `reached()`: the time it is at.
- `waiting()`: when something is due next, or `nil` if nothing can happen any more. If something waits for a clock that stands still, or is held still, it is the next step.
- `stop()`: ends it.

If somebody presses ctrl-C while a program calculates, Lua throws `interrupted!`, and it comes out of `start`, `replace`, `step` or whatever you were doing. Nobody made a mistake, so nothing is told.

All times here are numbers, and `tell.SECOND` of them are one second. For sample `n` the time is `n * tell.SECOND / rate`. Tell takes each to the nearest whole number. So do that yourself, with `math.floor(time + 0.5)`, before you compare one with `reached()`. Else `while run:reached() < to` may never end: `reached()` stays a little below `to`.

## tell: what dofile("tell.lua") gives you

- `open(options)`: makes Tell ready for one program after another. See `open` and `run`.
- `compile(options, source)`: looks through a program and does nothing of it. It takes the same options. It gives a table with the program's Lua as `lua`, or `nil`, the line and what is wrong. If an app says `puts` or `saves` there is also `cards`: the rows of each thing by its name, as `app.card` has them, and those of the left edge as `Program`. Beside it is `taught`, with the rows of `app.taught` in the same way, and those of a part as `taught["tower.bell"]`. All of it is plain data: `start` is only there for a number, a text or yes and no, a limit only if it is a number, and `choices` has the names. Needs kit 3. If the program has a line `every sample` there is also `sound`, for `tell.cpp`. What may not be meant stands in `remarks`, a list. Each has its `line`, its `text`, and `from` and `to` if they are known. A remark with `once = true` only holds if the test on its line says no at the start, so leave it out unless the program runs.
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
- say `goes_along` at a unit later. But programs that change its length in the middle of a wait do something else then, so tell the people who use your app. Best say it from the start
- say `saves` later. But values that nobody could save before aren't in an old save, so say it from the start if there is a game to save

## Never

- take a word, value, setting or unit away, or give it another name
- change its kind, or the order of its values
- let a value go less far
- ask for a new value that must be given
- change a `start`
- take `goes_along` away from a unit, or `saves` from an app: then nobody can load what they saved. The command below doesn't notice these two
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

What came with which kit, and in which Tell:

- kit 1, Tell 1.0: all that says nothing about a kit here.
- kit 2, Tell 1.1: a word in a sound. `sound` and `made_of` of a word, and `app.sound`.
- kit 3, Tell 1.2: a new program takes over, and an editor. `goes_on`, `app.memory`, `anew`, `gone` and `replaced`, cards with `app.puts` and all that belongs to them, `app.place`, `check` of a text, `choices` that are words, and a word that brings a thing and gives it.
- kit 4, Tell 1.3: a song and a game that is saved. `goes_along` of a unit, `app.hold` with `app.let_go` and `held`, `saves` with `app.give`, `app.name` and `app.called`, a slip in lines that you do later, and a noted place.
- Every kit, but from Tell 1.3 on: `(on_screen bell).x`, other values behind a text that stays up to date, and a plain value for such a text in `app.call`. No kit asks for these. So say `kit = 4` if you use one, or an older Tell takes your app and then refuses the program.

What is new in 1.3, and what may look different, stands in `NOTES.md` in Tell's folder: [From 1.2 to 1.3](NOTES.md#from-12-to-13-for-whoever-has-a-host-or-an-app).

Which Tell is it? An app asks `app.version`, a host asks `tell.version`, and in a terminal it is `tell --version`. Compare the numbers, not the text: as texts, "1.10" comes before "1.9". This line is for something that came with 1.2:

    local has_it = app.version.major == 1 and app.version.minor >= 2

# Not yet

- Tell in C++, all but a sound: a program with a line `every sample` can be written as C++, any other can't.

It will come as something you may add. No app breaks by it.
