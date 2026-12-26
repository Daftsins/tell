# Bring your own words

Tell knows no games and no bells. An app brings such words, and they work like Tell's own. This page shows how. You need a little Lua.

The first part builds a small app, step by step. The second part has all there is, to look things up. A test does every step of this page, so what stands here is what you get.

You need Tell's folder and a Lua: 5.1, 5.4, 5.5 or LuaJIT. Open a terminal in Tell's folder. All commands here are typed there. If your Lua is called something else, like `luajit`, write that where `lua` stands.

# Build one

## 1. A word

An app is a folder in `apps/` with a file `words.lua`. Ours has a bell in it.

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 1, uses = { "library" }, setup = function(app)
      app.word { name = "ring", help = "Lets the bell ring.", example = "ring",
        run = function() app.tell("print", "ding") end }
    end }

`name` is the name of the folder. `kit = 1` says which kit it was written for. `uses` brings the words of another app: `library` has `print`, `ask` and many more.

`setup` gets `app`, and `app` is all you need from Tell. Here it brings one word. `help` and `example` are for people: messages and pages show them. `run` is what the word does. It tells the library's `print` what to write.

Now a program that uses the word.

Save this as `apps/bells/first.tell`:

    ring
    ring

Type:

    lua watch.lua apps/bells/first.tell bells

It prints:

    ding
    ding

Behind `watch.lua` stand the program and the app. While a program runs, you can change it and save: the new one takes over.

## 2. A value

A setting is a value that programs may change. This one says how loud the bell is.

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 1, uses = { "library" }, setup = function(app)
      app.setting { name = "loudness", kind = "number", from = 0, to = 10, start = 5, whole = true,
        help = "How loud the bell is." }

      app.word { name = "ring", help = "Lets the bell ring.", example = "ring",
        run = function() app.tell("print", "ding " .. app.text(app.program().loudness)) end }
    end }

It goes from 0 to 10, and it is 5 until a program says something else. `whole = true` means that there is one for the whole program. `app.program()` is the program, and it has the value.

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

## 3. A unit

Tell knows seconds. Your app may count time in something else. One swing of our bell is half a second.

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 1, uses = { "library" }, setup = function(app)
      app.setting { name = "loudness", kind = "number", from = 0, to = 10, start = 5, whole = true,
        help = "How loud the bell is." }
      app.unit { name = "swing", shown = "swings", seconds = function() return 0.5 end }

      app.word { name = "ring", help = "Lets the bell ring.", example = "ring",
        run = function() app.tell("print", "ding " .. app.text(app.program().loudness)) end }
    end }

Save this as `apps/bells/first.tell`:

    loudness = 8
    ring
    wait 2swings
    ring
    print "{clock.passed} s"

Type:

    lua watch.lua apps/bells/first.tell bells

It prints:

    ding 8
    ding 8
    1 s

## 4. When somebody slips

People make mistakes. Tell finds them in your words as it does in its own. A wrong word:

Save this as `apps/bells/word.tell`:

    rign

Type:

    lua watch.lua apps/bells/word.tell bells

It says:

    line 1: There is no word `rign`. Did you mean `ring`? If it is a thing, put its lines under it, moved in.

A wrong value:

Save this as `apps/bells/value.tell`:

    loudnes = 8
    ring

Type:

    lua watch.lua apps/bells/value.tell bells

It says:

    line 1: `loudnes` gets a value, but nothing ever uses it. Did you mean `loudness`?

A wrong unit:

Save this as `apps/bells/unit.tell`:

    wait 2swigns

Type:

    lua watch.lua apps/bells/unit.tell bells

It says:

    line 1: There is no unit `swigns` here. Tell knows only `s`, `ms`, `swings` and `%`.

## 5. When you slip

You make the app, so you are the maker. Your mistakes are told to you, and never as if the person had made them.

First a slip in the description. Look at `exmaple`.

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 1, uses = { "library" }, setup = function(app)
      app.setting { name = "loudness", kind = "number", from = 0, to = 10, start = 5, whole = true,
        help = "How loud the bell is." }
      app.unit { name = "swing", shown = "swings", seconds = function() return 0.5 end }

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

    return { name = "bells", kit = 1, uses = { "library" }, setup = function(app)
      app.setting { name = "loudness", kind = "number", from = 0, to = 10, start = 5, whole = true,
        help = "How loud the bell is." }
      app.unit { name = "swing", shown = "swings", seconds = function() return 0.5 end }

      app.word { name = "ring", help = "Lets the bell ring.", example = "ring",
        run = function() app.tell("print", "ding " .. app.txet(app.program().loudness)) end }
    end }

Type:

    lua watch.lua apps/bells/first.tell bells

It says:

    bells, word `ring`: bells: there is no part of `app` called `txet`. Did you mean `text`?
    line 2: Something went wrong in `ring` itself. It isn't your mistake.

The first line is for you. It names the app, the word and what is wrong, and the traceback has the line in your file. The last line is for the person. In a window they see only that one.

## 6. A test

Put the file right again.

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 1, uses = { "library" }, setup = function(app)
      app.setting { name = "loudness", kind = "number", from = 0, to = 10, start = 5, whole = true,
        help = "How loud the bell is." }
      app.unit { name = "swing", shown = "swings", seconds = function() return 0.5 end }

      app.word { name = "ring", help = "Lets the bell ring.", example = "ring",
        run = function() app.tell("print", "ding " .. app.text(app.program().loudness)) end }
    end }

A test plays a program and compares what comes out. It doesn't wait: a second takes no time in it. Each line begins with its time.

Save this as `apps/bells/tests.lua`:

    local PROGRAM = "loudness = 8\nring\nwait 2swings\nring"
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

The second check is Tell's own: did the whole file run to its end? `small` has the programs of the test, for a Lua that can't load text. `bash tests/one.sh apps/bells` tries four Luas at once, and `bash tests/get-luas.sh` gets those you don't have.

## 7. Inside something else

So far a terminal ran our programs. Your own program can do it too: a game, a tool, a plugin. We call that the host.

A host can say what happens. For that the app has an event: somebody pulls the rope. The word `pulled` tells it to programs. This is the whole app now.

Save this as `apps/bells/words.lua`:

    return { name = "bells", kit = 1, uses = { "library" }, setup = function(app)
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

Save this as `apps/bells/rope.tell`:

    loudness = 8
    ring
    when pulled
      ring
      wait 1swing
      ring

And here is a host.

Save this as `apps/bells/host.lua`:

    local tell = dofile("tell.lua")
    local run = tell.open { apps = { "bells" }, hears = {
      print = function(text) print("heard: " .. text) end,
      problem = function(line, text) print("line " .. tostring(line) .. ": " .. text) end,
    } }
    local file = io.open("apps/bells/rope.tell")
    run:start(file:read("*a"))
    file:close()
    for _ = 1, 60 do run:step() end                  -- one second
    run:send("pull")
    for _ = 1, 60 do run:step() end                  -- one more
    local ok, line, text = run:reload("rign")
    if not ok then print("not taken, line " .. line .. ": " .. text) end
    run:reload("loudness = 3\nring")
    run:stop()

Type:

    lua apps/bells/host.lua

It prints:

    heard: ding 8
    heard: ding 8
    heard: ding 8
    not taken, line 1: There is no word `rign`. Did you mean `ring`? If it is a thing, put its lines under it, moved in.
    heard: ding 3

- `open` makes Tell ready. `hears` has what the host wants to hear.
- `start` begins a program. `step` goes on by 1/60 of a second.
- `send` says that something happened.
- `reload` takes a new program. If something is wrong with it, the old one goes on.
- `stop` ends it.

Is your host written in another language? Then start `player.lua` and talk to it in lines. Three lines go in here: `step 1`, `pull` and `step 40`.

Type:

    printf 'step 1\npull\nstep 40\n' | lua player.lua . apps/bells/rope.tell bells

It prints:

    print ding 8
    end
    print ding 8
    print ding 8
    end

Each `end` closes the answer to one `step`. All lines there are stand at the top of `player.lua`.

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

The rope is pulled at sample 700, and the bell rings at sample 700. One swing later is 24000 samples more. The size of the blocks changes nothing.

# All of it

Each part of a description stands here. What isn't marked `must` may be left out.

## app: the file words.lua

- `name`: must. The name of the folder.
- `kit`: must. The kit it was written for. Today that is 2.
- `uses`: apps whose words it also has, like `{ "library" }`.
- `without`: words of those apps that it leaves out.
- `setup`: must. The function that gets `app` and brings everything.

## word: app.word { ... }

- `name`: must. One word of small letters. Numbers may follow.
- `help`: must. What it does, in a sentence.
- `example`: a line that uses it, or a list of them. A must if it takes values. Messages show it.
- `takes`: a list of the values it takes, in order. See `take`.
- `any_order`: `true` if the values may come in any order. Tell sorts them by their kind.
- `gives`: the kind of value it gives back. Such a word can't stand alone on a line: write `x = ...` or `if ...`. `"never"` means that no line after it runs, and `"parts"` that one of its parts must be named.
- `parts`: what stands behind a dot, each with its kind, like `{ height = "number" }`. Then `run` gives a table with them.
- `finds`: `true` if it looks for a thing. `run` gives that thing or nothing. The program gets yes or no, and `it` is the thing.
- `changes`: what it gives changes by itself. `"always"`: at any moment, so `when` can wait for it. `"between"`: only from one use to the next.
- `takes_time`: `true` if it waits for something. The next line waits too.
- `sets`: the settings of a thing that it changes, like `{ "x" }`.
- `opens`: lines may stand under it. This names what sort of lines. `run` gets them as a function, after all values.
- `under`: it stands only under a word that opens that sort.
- `hints`: more to say in messages. See `hints`.
- `advice`: ways people write it wrongly, and what to write. See `advice`.
- `empty_until`: a word that has to run before this one gives anything. Tell uses it for a better message.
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
- `choices`: the names it may be, for the kind `name`.
- `signs`: `true` if any one letter, digit or sign is right too, beside the `choices`.
- `start`: what it is when left out.
- `maybe`: `true` if it may be left out. Then `run` gets `nil`.
- `many`: `true` if as many as you like may come. Only for the last one.
- `of`: what a list has in it, as a kind.
- `own`: `true` if a name means the thing's own part first.

## kind: what a value can be

Several may stand in one text, like `"number text"`.

- `number`: a number.
- `text`: a text. A number counts as its text.
- `shown`: anything. You get the text that `print` would show.
- `yes or no`: `true` or `false` in Lua.
- `time`: a time, like `2s`. `app.seconds` makes a number of it.
- `list`: a list. An empty one is fine.
- `named`: values kept by a name, like `price."apple"`.
- `thing`: a thing of the program. It may be a name for several: `app.items` gives each.
- `new thing`: the name of a thing that the word brings. Only for the first value.
- `any`: anything, as it is.
- `live`: a text that stays up to date. You get a function that gives the text of now. Only for the first value.
- `file`: the name of a file.
- `taught word`: the name of a word that the program taught. You get it as a function. Only for the first value.
- `name`: a bare word, like `down` in `rounded 2.7 down`.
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

## A word made of C++

Is there something that you have in C++ already, or that no line of Tell can say? Then a struct of yours can work a word out in a sound. It is the same struct while the sound is tuned and in what you ship.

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

## hints: more for messages

- `more`: a sentence for somebody who gives a word too many values.

## advice: a wrong way to write a word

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
- `kind`: must. A number, a text, yes or no, a time, a list or a sort of an app.
- `help`: must. What it means.
- `start`: must. What it is until a program says something else. `app.nothing` if there is none yet.
- `from`: the least it may be.
- `above`: it must be more than this.
- `to`: the most it may be.
- `whole`: `true` if there is one for the whole program. Else each thing has its own.
- `follows`: other settings that it is worked out from. Then `start` is a function that gets the thing.
- `moves_along`: `true` if it changes with the one of the thing it is a part of, like a place.
- `two`: the names of two settings that this one stands for, like `{ "width", "height" }`.
- `sound`: what the setting is in a sound, like `"each side"`. Without it, it isn't possible there. See `role`. Needs kit 2.

In a word, `me.loudness` is that setting of the thing that does it, and `app.program().loudness` one that is `whole`. You can read and change them, also those of an app that you use.

## unit: app.unit { ... }

- `name`: must. The name for one of it: `1swing`.
- `shown`: the name for more of it: `2swings`.
- `seconds`: must. A function that gives how many seconds one is. It is asked each time, so it may change.

## hint: app.hint { ... }

For words that people know from other places.

- `names`: must. Those words, in one text with spaces between.
- `says`: must. What to tell the person.
- `given`: `true` if it is about giving such a name a value.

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

## offers: app.offers { ... }

Something the host may look at whenever it likes, with `run:look(name)`.

- `name`: must. The name.
- `run`: must. The function that gives it.

## inside: what app can do

These bring something. Each takes a description from above.

- `word`, `value`, `sort`, `setting`, `unit`, `hint`, `event`, `tells`, `offers`: see there.
- `on(moment, fn)`: does something at a moment. See `moment`.

These are for the host and the files of your app.

- `tell(name, ...)`: tells the host something. It may be a `tells` of an app that you use.
- `look(name)`: what an offer gives. It may be of an app that you use.
- `call(name, me, ...)`: does a word, with its values, and gives what it gives. It may be a word of an app that you use, like `app.call("lower", me, text)`. Does that word wait? Then yours needs `takes_time` too.
- `file(path)`: another Lua file of your folder, without `.lua`. It is loaded once.
- `host`: what the host brings. See `host`.
- `again()`: the program wants to begin again.
- `uses(word)`: is that word in the program?
- `sound()`: what the program became if it has a line `every sample`, or `nil`. `lua` is the text that plays it, and `knobs` has the `name`, `kind`, `start`, `from` and `to` of each. Needs kit 2.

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
- `things()`: all things that are there.
- `new(kind, from)`: brings a new thing. `kind` is what a value of the kind `new thing` gives you.
- `remove(thing)`: takes it away.
- `gone(thing)`: was it taken away?
- `outer(thing)`: the thing it is a part of, or `nil`.
- `parts(thing)`: its parts that are there.
- `has_parts(thing)`: do its lines bring any parts?
- `given(thing, name)`: did anybody give it a value for that setting?
- `peek(fn)`: what a function of the program gives right now. For the kind `live`.
- `layer(me, every)`: what lines under your word are about. Hand it to the function that you get for `opens`.

## moment: when app.on does something

- `start`: a program begins.
- `new`: a new thing is there. The function gets it.
- `before step`: before each step.
- `after step`: after each step.
- `stop`: the program ends.

## host: what app.host has

- `files`: reads and writes files. It is `nil` if the host has none.
- `calendar`: a function that gives the seconds since 1970.

# What a host can do

## open: tell.open { ... }

- `apps`: must. The apps, like `{ "bells" }`.
- `folder`: where the program is. `use "tools"` looks there.
- `name`: what the program is called.
- `hears`: functions by the name of what an app `tells`. For what Tell itself says, see `own`.
- `files`: functions that read and write files, in place of real ones.
- `calendar`: a function that gives the seconds since 1970.
- `maths`: functions in place of Tell's own for sines, roots and the like.
- `chance`: a function in place of `math.random`.
- `patience`: how long a calculation may go on before others get their turn.
- `step`: how long one step is. 1/60 of a second if you say nothing.

## own: what Tell itself says

- `problem`: something went wrong in the program. It comes with the line and a text.
- `bug`: an app is wrong. It comes with a text for the maker.
- `again`: the program wants to begin again.
- `begins`: a new program begins.

## run: what open gives you

- `start(source)`: begins a program. It gives `true`, or `nil`, the line and what is wrong.
- `reload(source)`: the same, but if something is wrong the old program goes on.
- `step()`: goes on by one step.
- `go_to(time)`: goes on up to that time.
- `send(name, ...)`: an event happened.
- `send_at(time, name, ...)`: it happened at that time.
- `look(name)`: what an app offers.
- `reached()`: the time it is at.
- `waiting()`: when something is due next, or `nil` if nothing can happen any more.
- `stop()`: ends it.

All times here are numbers, and `tell.SECOND` of them are one second. For sample `n` the time is `n * tell.SECOND / rate`.

`tell.version` says which Tell it is, with the same table as `app.version`.

## The same on every computer

However you cut time, the same comes out. Three things can still differ from one computer to the next, and you can bring your own for each.

- Chance: bring `chance`, a function that begins with a number you know.
- Sines, roots and powers: their last digit may differ. Bring `maths`.
- A calculation without an end is stopped after some seconds, and a slow computer gets less far. Bring `patience = tell.patience.by_rounds(1000, 100000)`: it counts rounds, not seconds.

The step must be the same too: a `while` without a wait goes round once in each step.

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

# Change it later

People write programs with your words. A change must not break them.

## You may

- bring a new word, value, setting or unit
- let a value go further, or take one more kind
- add a value at the end that may be left out
- write better help, examples and hints

## Never

- take a word, value, setting or unit away, or give it another name
- change its kind, or the order of its values
- let a value go less far
- ask for a new value that must be given
- change a `start`

Is a word no good any more? Hide it, but leave it in. Don't show it in your examples, and say in its `help` what to write now. Old programs go on working.

Tell looks after this for you. This writes down what your app brings.

Type:

    lua vocabulary.lua release bells

It prints:

    wrote apps/bells/vocabulary.txt

Do it again whenever you add something. If a change would break programs, it writes nothing and says why.

This makes a page about your words, for people.

Type:

    lua vocabulary.lua page bells

It prints:

    wrote apps/bells/REFERENCE.md

## What Tell promises you

Tell has two numbers, like 1.4.

- The first goes up when something that stands on these pages no longer holds.
- The second goes up with every other new version: when something new came, or a fault was mended.

As long as the first number is the same:

- The 25 words of Tell stay, and no other joins them. Each rule in `RULES.md` holds. So a program that follows them does the same.
- All that stands under "All of it" and "What a host can do" stays, takes no less and means the same. So do the lines of `player.lua` and `typing.lua`.
- The words of an app that comes with Tell stay as its `vocabulary.txt` says.

Does Tell do something else than a rule says? Then the rule is right, and Tell is mended.

This isn't promised:

- What a message says. And a mistake that nobody noticed may be told one day.
- The Lua that a program becomes. Build it again when you change to another Tell.
- How fast it is.
- That a new word or setting of an app never meets a name of yours. Your own words and values go first. But in the lines of a thing, a setting is always the thing's.
- Anything inside Tell that isn't on these pages.

Which Tell is it? An app asks `app.version`, a host asks `tell.version`, and in a terminal it is `tell --version`. Compare the numbers, not the text: as texts, "1.10" comes before "1.9". This line is for something that came with 1.2:

    local has_it = app.version.major == 1 and app.version.minor >= 2

## The number of the kit

The kit has a number of its own, `kit`. It gets a higher one when something is added to it, and only together with the second number of Tell. Nothing you use goes away. Do you want something new from kit 2? Then write `kit = 2` in your app. An older Tell says then that it needs a newer one.

# Not yet

- Tell in C++, all but a sound: a program with a line `every sample` can be written as C++, any other can't.

It will come as something you may add. No app breaks by it.
