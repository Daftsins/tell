# Tell: how it works inside

For whoever works on Tell itself. `CARD.md` is Tell on one page, `RULES.md` every rule with an example.

## The language
Five ideas: do, remember, react, again, teach. 25 words: when while every teach if else try repeat each wait tell give is
not and or has it yes no nothing everyone me stop use. Lines moved in belong to the line above. `-` in front = off, still checked.
- `if` now / `when` the moment it becomes true / `while` as long as it is true, stops at once. No states needed.
- **A name belongs to the program or to things, never to both** (the owner, 2026-12-24). So it means the same on every line, and nobody asks whose it is. 1036 programs were
  looked at: only the tests of the old rule had one name at both places. What every thing has (the settings of an app: x, color) is always the thing's own.
  Whose value a name is on a line is said in one place, `owner` in `compiler/meaning.lua`: first what begins in the lines around it, then what there is only one of, then what a word like `fold` opened,
  then the thing's, then the program's. Reading, writing, sorts, gates and doubts all ask it.
  Only `lives = 9` straight in the thing is told: there it looks like one of its own. Under an `if`, `repeat` or `try` it changes the program's.
- A value and a word with one name in one place is told. An item that isn't there is `nothing`, also in an empty list, as in Lua (the owner, 2026-12-23).
- `number += text` is told (`T.math` with `+=`), `text + number` joins. A list in a list is shown in brackets (the owner, 2026-12-23).
- `when` only reacts, `teach` only makes words (the owner's idea). Your names beat the app's.
- Giving a list to a name copies it; `+=` on a list always adds one item. `+` also joins text.
- `repeat while` runs at full speed; `while` goes round in time with the clock.
- An app may have lines that change the one they are under (music: `fast 2` under a `loop`).

## Files
Tell has two halves. The compiler turns Tell into Lua text and runs nothing. The runtime runs what came out and has no compiler in it. Neither knows any app.
- `compiler.lua`: the order of the steps, and what is done with a mistake. The steps are in `compiler/`; each file says on top what it takes and gives:
  - `pieces.lua`: text to pieces, lines to a tree
  - `program.lua`: `P`, all that is known about one program, each field with a line on what it is. Also the person's line as it was typed
  - `elsewhere.lua`: signs and words people bring from other languages, one table: what to say, what to write instead
  - `names.lua`: the first look: things, values, taught words, sorts, whose part a name is, which words take time
  - `meaning.lua`: what a name is at a place, what is wanted there, and what to say about a name nobody knows
  - `messages.lua`: a mistake is a table (`oops`, `right`), and its text may have a line number (`{ line = 9 }`) or a piece of the program (`{ typed = "..." }`) in it as data. `finish` makes the one text at the very end
  - `every_line.lua`: what is wrong wherever it stands. `judge.lua`: ways of writing from elsewhere, only guessed at in a line that surely is wrong. `advice.lua`: what a word of the app says itself about such ways
  - `values.lua`: values and tests to trees, with their sort and facts (does it change by itself, does the runtime work it out, which words are in it)
  - `to_lua.lua`: the Lua of such a tree. On top it says which nodes there are. The trees of a program stay in `P.trees`, for whoever writes something else than Lua
  - `sound/`: a program with `every sample`, see `## A sound, and Tell in C++`.
  - `here.lua`: what the lines around a line bring for it, with one table of what each kind of body takes over
  - `giving.lua`: `score = 5`, `player.lives -= 1` to Lua. `lines.lua`: each other kind of line
  - `begins.lua`: when something begins: gates, `Later`, `Never`, loops without an end. `endless.lua`: may something end a word that does itself?
  - `doubts.lua`: what only the whole program can say
  - `card.lua`: with which values a thing begins, see `## Things with a card`
  - `write.lua`: the Lua text, its map, and what is known of each block (`blocks`), see `## A new program while the old one runs`
  - `place.lua`, `wanted.lua`, `suggest.lua`, `typed.lua`, `parts_said.lua`: which words fit at the caret, see `## The list while somebody types`
- `runtime.lua`: values, the clock, things, words. One file: its parts share locals on the hottest paths, and between files each would be looked up in a table. Lua allows 200 locals in one place, and there is room for 11 more (2026-12-26).
- `where.lua`: the line of a mistake while a program runs, found by walking the levels of Lua and never from the text of a traceback, which leaves out the middle ones.
- `replace.lua`: a new program takes over while the rest goes on. The runtime hands it an inside, and keeps only what runs all the time. See `## A new program while the old one runs`.
- `cards.lua`: copies of a thing that an app puts there, each with a card. The runtime hands it the same inside. See `## Things with a card`.
- `field.lua`: what an app says about the value in a row of a card, limits and names to pick from. For `cards.lua` and for the compiler, which gives the same rows before a program runs.
- `moment.lua`: when something is due, small and pure. `maths.lua`: the sums that computers do a little differently, all comparing with tolerance, and chance. `patience.lua`: how long a calculation may go on.
- `letters.lua`: letters and names, for both halves and the kit: capitals, slips (`near`), `PART`.
- `language.lua`: Tell's 25 words, one entry each: what sort of line it begins, what it wants, whether it loops, its example, and what the list says of it (`help`). The compiler, the kit and the colors of the window ask it. Another word would be
  an entry here, a writer in `DO` in `compiler/lines.lua`, the count in `tests/language.lua`, and its place in `CARD.md` and `RULES.md`: nothing else. `tests/word.lua` proves that with a 26th.
- `version.lua`: which Tell this is, and the number of the kit. Nowhere else: an app, a host, the command, a built program and the windows (`shell/finish.sh`) all get it from there. See `## A new version`.
- `sources.lua`: which file a line is from, in a program made of several.
- `typed_texts.lua`: the look at all texts typed behind words of an app, before the program begins. See `## Where a text stands`.
- `roles.lua`: what a word or a setting can be in a sound, for the compiler and for `kit/describe.lua`, which needs it while a program runs. So it isn't in `compiler/`. A role isn't called like a word of an app, so the compiler still names none.
- `parts.lua`: what may stand after a dot (`bag.count`), for both halves. `limits.lua`: how each Lua says that something is too much for it or that somebody stopped it, the only place where its texts are looked through.
- `kit.lua`: loads apps, and puts what they bring where the compiler and the runtime look. Its parts are in `kit/`:
  - `describe.lua`: the fields and kinds of a description, as data, and what is wrong with one
  - `check.lua`: the check of what a word gets, before the app's function runs, and every message about it
  - `surface.lua`: `app`, all that an app can use
  - `outside.lua`: events, `tells` and offers, what stands between an app and whoever runs Tell
  - `page.lua`, `list.lua`, `changes.lua`: what an app brings, written down in plain words and as facts, and which of these programs count on
- `vocabulary.lua`: the command for those three, see `## An app brings its own`.
- `need.lua`: how a file gets another one. One that needs others is `return function(need) ... end`, and `need("letters")` gives that one, loaded once. Files that need each other in a circle are told. Whoever loads
  says how a file is fetched: `inside.lua` with the function it was given, `cli.lua` and `vocabulary.lua` with `dofile`, `tests/harness.lua` through its host (Luau's `require`), and what `tell build` made from functions in the one file.
- `inside.lua`: all of Tell by one function that is asked for each file, so it goes where Lua has no files. `tell.lua` is that with `dofile` and the folder it lies in. The compiler is fetched only when there is something to read or suggest.
  `debug` is asked for in one place, `where.lua`, and each piece of it may be missing: then a mistake while it runs has no line. A message is told without one then, never left out.
- `ready.lua`: a program made ready ahead, as text, and the look whether it fits: the same Tell, the same apps, and a mark for the words of each. In the mark is all that stands in the vocabulary but functions and what only people read (`FOR_PEOPLE`), so a new
  field counts by itself. What the compiler reads out of a description (`says`) has to stand in `SAID` there. `host.lua` asks it for each program that comes as a table, before anything runs.
- `host.lua`: the one way to run a program inside something, see `## Tell inside something`. `inside.lua` adds the compiler, `use`, files and the apps in `apps/`. The start-up stands there and nowhere else.
- `files.lua`: files on the disk in the shape in which a host may give others, and the folder and name of a program.
- `tell`, `cli.lua`, `terminal.lua`: the command, and a program in a terminal. `watch.lua`: one with the words of an app that takes a save while it runs. What wasn't changed goes on, and ctrl-C asks whether to begin again; it ends with 130 if nobody wants to, so `shell/terminal.command` doesn't ask a second time.
- `player.lua`: a program in a process of its own, for a host in another language.
- `typing.lua`: the words that fit while somebody types, in a process of its own. `wire.lua`: how values stand in a line, for it and `player.lua`.
- `pack.sh FOLDER apps/NAME`: Tell with that app and those it uses, for whoever ships it inside something. `install.sh`: builds and installs all a person opens.
- `public.sh FOLDER [NAMES]`: the public version of Tell in a folder of its own, out of the last commit, and only if nothing private is in it. It says on top what it looks for. It commits and publishes nothing.
- `names.pl`: the look for private names, one for `public.sh` and for each commit. `hooks/pre-commit` looks at all files as git would keep them, the planning too, and `hooks/commit-msg` at the message. A find says the file, the line
  and which line of the list it was, never the name. In a new clone once: `bash hooks/install.sh`. The list is `~/.config/tell/private-names`, and GSDF's own list counts too if it is there. Without the first no commit goes through.
- `plugin/`: a sound in a plugin for a DAW, see `## A plugin`.
- `skill/tell/`: the skill for Claude, and it works on its own when somebody copies it away. Only `SKILL.md` in it is written by hand. `pages/` and `LICENSE` are copies, never changed there: `bash skill/make.sh`
  makes them anew, after each change to `CARD.md`, `RULES.md`, `SOUND.md`, `KIT.md`, `EXAMPLES.md`, the window's `WORDS.md`, the music's `PATTERNS.md`, or a `REFERENCE.md` or `program.tell` of an app. The table of what goes where is `fill` in it. A new app comes by itself.
- `play.lua` plays a program without a window, `run.lua` is that by hand:

    lua run.lua program.tell 5                                                   only Tell and `print`
    lua run.lua apps/music/examples/song.tell 20 --app music                     with an app
    lua run.lua apps/games/examples/clicker.tell 2 --app games --clicks "400,300@1"     and what that app takes
    lua run.lua program.tell 5 --app window --answers "12|Bob" --keys "right@0.5-2"     the window's words; each question takes the next answer
    lua run.lua program.tell --lua                                               the Lua it becomes

Made ready ahead (for Luau, or any place that can't load text or has no room for the compiler): `tell.ready(options, source)` gives the text of a Lua file, and `run:start` takes what that file gives. `KIT.md`, "Made ready ahead", has it step by step.

`CARD.md` is the one card about Tell itself, with nothing from any app. `RULES.md` is every rule, each with an example and what it does; `tests/rules.lua`
reads that page itself (its shape stands on top of that file), so a rule only changes there. Work a result out by hand before it runs. `SOUND.md` is the same for sounds. `apps/library/EXAMPLES.md` is the same for every word of the library: its tests ask the library
which words there are, so a new one fails until it stands there. The window's `library` tab shows `WORDS.md` and that below it. `apps/games/` and `apps/music/` are two examples of an app,
each with its `words.lua`, `words/`, `examples/` and `tests/`. `apps/music/PATTERNS.md` is what stands in the quotes behind `play` and `loop`: the music's tests play each example on it. `apps/keys/` is the word `key`, for both. The games and the music both use `apps/keys/` and `apps/library/`. `apps/library/` is Tell's own library (print, ask, numbers, lists, texts, dates, files): `bring("library")` gives it to an app, and
  a program without an app has it too. `tests/print.lua` has only `print`, for the tests. The library touches the computer through `app.host.files`
  and `app.host.calendar`, which the host brings, and chance comes from `maths.lua`.

## Tell inside something
`host.lua` says on top what a host can do and may bring; this is why it is so.
- **One way.** The terminal, the window's player, playing without a window and every test open a program with `open` and go on with the same functions. A host hears (`hears`), sends (`send`, `send_at`) and looks (`look`); it never reaches
  into the runtime. Which names there are says the app: `app.event`, `app.tells`, `app.offers` (fields in `kit/describe.lua`), checked like the values of a word. A wrong one is thrown at who made the host or the app, never told to the person.
- **Each program has a runtime of its own**, with its apps loaded anew. So nothing of the last one is left, and the first moment of a new one can run beside the old one: that is all `reload` needs. What it tells is held back until it takes over.
  That holds for `start` and `reload`. `replace` puts the new one into the runtime of the old one, see `## A new program while the old one runs`.
- **Time belongs to the host.** It counts flicks from its own beginning, and a program that begins later changes nothing in that (`T.began`). `step` in `open` is a rhythm for the program, not how time is cut.
- `send` has no time: it is there when the program goes on, before whatever comes first, so what was clicked is where it was seen. `send_at` is a moment of its own, with a look at the tests right then.
- An event with `lasts` (where the mouse is) says how it is from now on: a program that begins later is told too.
- `problem`, `remark`, `bug`, `again`, `begins`, `replaced` and `changed` are told by Tell itself. `begins` and `replaced` come between the last word of the old program and the first of the new one.
- `reload` knows no window and no app: what a new program does to a screen is the host's business. What the first moment of a refused program wrote into a file stays written, and it used up what chance it asked for.
- **In another process**: `player.lua` says on top which lines go in and out. Events and `tells` go by their names, so an app needs nothing more; the offer `lines` is for what is sent all of it each time.
- `terminal.lua` has no clock but whole seconds and what it slept and worked, see there. While a question waits, time goes on.

## A new program while the old one runs
`run:replace` (`host.lua`), `replace.lua`, and a few places in `runtime.lua`. What stays and what begins anew says `KIT.md`, "What goes on and what begins anew". Here is why it is done so (tried 2026-12-25).
- **In place, and put back.** Trying the new program aside first refuses right ones (`sum / count`, where only the running one has a count above 0) and misses mistakes (`10 / level`, where the running one has got to 0). So its first moment runs in the
  running one, and if a mistake is told in it, everything is put back. A coroutine can't be copied and doesn't have to be: `replace` comes between two moments, and in the trial only tasks go on that began in it (`trial` in `runtime.lua`). The old ones stand in
  their waits. All else is tables: `note_all` notes each that can be reached, with what is in it, and fills the same tables again. What a function keeps can't be noted, so an app has `app.memory()`.
- **A new local of the runtime that keeps something between two moments belongs in `take` and `give`**, at the end of `runtime.lua`. Else it isn't put back. `tests/replace_all.lua` holds every program against its twin that was left alone, but it only finds what those use.
- **One table for one thing, for good.** A kind, a thing and the program keep their tables when their lines begin anew, so a value, a list or an `it` in the middle of a wait still holds them. A kind that is gone is still found by an old line (`__index` of `T.kinds`).
- **`blocks`** in the Lua of a program: `Program` and each thing with a sum of its Lua (`same`), without what only says how it goes with the others: gates, `Later`, `Never`, `goes_on` (`elsewhere` in `compiler/write.lua` marks that). So a note or a thing above changes nothing,
  and a name that means something else now does. Places of texts are numbered in each block by itself. `gives` has such a sum of the first lines that give a value.
- **What stays** (`values_of`): `settle` in `runtime.lua` notes a value when the lines that gave it come to a wait. Another one by then was reached. Until it is in its place again it is in `Stays` of the thing, beside that place: only so `__index` and `__newindex` see each use of it,
  and the usual way costs one question. The note of a value that stays is kept, since the same lines give it.
- **The first lines run as at a start** (`seen`): until their first wait they see what they gave (`given`), and a setting as a new thing has it (`born`). All others see what was reached. At the wait `settle` hands it back. Nobody works out which values a loop needs: tried 2026-12-25 with a list
  of them from the compiler, and there was always one more way to a loop that never ends. So the compiler only says which lines give a value (`given` in `compiler/begins.lua`).
  Every value comes back at that wait, also one that these lines first give after it: they give it again then, and everybody sees it. An exception for those left a lamp green that said it was red.
- **A `repeat` with `stop` takes a step for each round**, so the second round goes by what was reached, and one that ends with `is` may go past its end. Doing such a loop to its end as at a start would be worse: a game often is one, and it would never hear that somebody else took a life.
- **Things that went** are taken out of each list and out of the notes (`take_out`), so a list that nobody changed begins anew. Into one that was reached go the things that are new since then (`hand_back`, `there`), if they stand straight in it. If they are deeper or kept by a name (`deeper`), the value
  begins anew: which new one belongs where can't be known. Pairing by place made a grid of 3 rows into one of 5, and mixed up two teams that had changed places.
- **A word of the program that gives a thing something** (`x = 100` under `teach`) counts among the first lines of the thing that does it (`given`). All lines that may give a value count, also under an `if` or by `run it`, but none that somebody else is told to do.
- **A setting that only its app knows** (`hidden`) is in `T.settings` and not in the vocabulary, so the compiler, the lists of words, the pages and the marks never see it. Its capital keeps it apart from a value of the program on the same table; `KEPT` in `kit/describe.lua` has what Tell keeps there itself.
- **`anew` comes before the old lines stop**, so `jump` can tell one that still goes on (it lands) from one that its `while` had stopped (it stays up). `move` with a time leaves the thing where it had got to: that is a place that was reached.
- **Why there is no memory for each thing** that is emptied by itself: tried 2026-12-25 with `games` and `takes`. `show` has to keep the order in which it was said over all things, so each entry needs a number and each picture a sort; `takes` got 6 lines longer, and `echoes` keeps whole moments, not things.
- **Who made it** (`Since.maker`): the thing whose lines ran. It goes when its maker, or the maker's maker, begins anew or goes. What an event of an app or the runtime brought has none. A maker that is gone is skipped as soon as its thing makes another.
- **The line of a mistake**: `programs` has each program whose lines may still run, by the name of its text (`tell`, `tell2`), and `line_now` finds the line it is today. For a taught word that was replaced while somebody was in the middle of it there is none, so it is the line that
  does the word. Two that were made ready may be called alike: then only a line counts that both would say. In such a word `app.place` may give a place in the new text.
- **An app that doesn't say `goes_on = true`** gets `reload`, and then `T.replaces` is no: nothing is noted, so for such an app everything runs as it did in Tell 1.1. So does a sound, and a program without `blocks`.
- The step after a moment (`next_frame`) is the first one after `T.clock`: a new program may come just where a step falls, and a `while` without a wait would go round for ever in it.

## Things with a card
Many of a thing in one program, each with first values of its own: `compiler/card.lua` (which lines, the rows, `kind`), `cards.lua` (what an app gets), and a few places in `runtime.lua` and `replace.lua`. `KIT.md`, "Many objects", says what an app gets. Here is why it is done so (tried 2026-12-26).
- **A value on a card stands where the typed one would stand**, and nothing is worked out beyond that. So any question has the answer that the typed line gives, and `tests/cards_all.lua` can hold programs with cards against the same ones with the values typed.
- **The compiler marks the line**: `if not T.card(me, "n") then me.n = 5 end`. Only it knows which giving is the first straight in the lines. A line that takes time (`n = ask "?"`) asks once more when it is done, since the card may have changed meanwhile. The sum of the lines that give a value (`gives`) is without the mark.
- **`app.puts` is said before a program is read.** With it nobody can be sure how many of a thing there are, when one comes, and with which values: so in `doubts.lua` no first value counts as sure in the lines of a thing, and any thing at the left edge may come. Only the left edge is still sure of its own.
  Without it nothing here is there, and the Lua is letter by letter what it was, but for `words` in `blocks`. It is in the mark of an app (`ready.lua`), since a program that was made ready without it has no cards.
- **Why `put` isn't `new`.** 1.1 promised that `new` runs the lines at once. But one that holds another may be put before that one, or two hold each other. So a thing that is put is there at once and stands in `idle` of its kind, which `replace.lua` has for things whose new lines haven't begun, and the kind in `unbegun`: gates, `begin` and `all_begin` do the rest.
  While `all_begin` goes through that list, what is put meanwhile goes into a new one: else one whose kind had its turn already is forgotten.
- **Who asks for one that hasn't begun waits** (`until_begun`): the gate of a door can't know which lamp a value will hold. Not the program's own lines, which would wait for themselves, and not in a word of an app that takes no time. A thing out of a list that is told something, and one that is given a value, begin first too.
- **At a start** the program is put together first, then comes `start`. What is put there waits with its `on("new")` until the program itself is there (`early`).
- **`had` on a card**: whose line had its turn. Before that `change` only changes the card, for what everybody sees isn't from the card yet, like a place that a line gives after a wait. When the lines begin anew it goes by whether the value is still seen (`Stays`).
- **`change` goes from outside in**, on any depth: first the thing, whose parts move along, and then what a part has on its own. It sets only what is another value than on the card before, and all else goes as if a line had changed the thing. So a part that stands on the card with the same value as before moves along with its thing, though a card given at the start would put it there. `tests/cards_all.lua` works that rule out by itself on three levels.
- **A name without a line waits on the card** (decided 2026-12-26; until then all of the card was refused). A line gets another name while a hundred cards have the old one, and nobody should lose the rest of them for it. That is also what the card of a thing does when a new program takes the line away, so there is one rule: a value waits for its line. Whoever calls gets a text and the names, so nothing is lost silently. What can never be on a card, like a table of Lua, a number too high or a setting that is `whole`, still refuses all of it.
- **Limits and `choices` in a row** are looked up when somebody asks (`field.lua`) and don't stand in the program: they belong to the app. `sorts` in the vocabulary has the names in the order in which they were brought. There is no `whole`: a setting can't ask for whole numbers, and its `whole` means something else.
- **What is changed on a card counts as reached** (`REACHED` in `Since.first`), also if it is by chance what the lines gave at first.
- **A changed card is like a changed program** (`forget_told` in `runtime.lua`): what was told on a line is forgotten, tests that broke may be asked and told again, and the host hears `changed`, so a window takes away what the running program told. A mistake in what was saved last stays there (`runs` of a `MessageView`), for that program doesn't run. `change` with the same card is no change.
- **`app.let` is never lost.** It said yes already, so its task (`lets`) isn't ended when the left edge begins anew, and it waits as well while the lines of its thing are gone. When it is due the word is looked at again (`no_such_word`): it may be gone by then or take other values, and a value too few would be `nothing` without anybody having said so. That is told as a problem, since whoever asked got a yes long ago. From where the word begins it is a task like any other, and other lines end it.
- **`taught`** stands in `blocks` only with `puts`, beside `card`: rows for an editor. `words`, with only how many values, stands there for every app, since `let` needs no `puts`.
- **What is lost and comes back**: if the lines of a thing go, or are turned off, what the app had put goes into `lost` of its kind, which outlives the program. When they are there again the same table is filled as a new one (`come_back`), so a value that held it holds it again. It went out of the lists of others, as after any `replace`: a list that nobody changed is given from the card once more.
- **One whose first lines put the next, and no time goes by,** would never end: `deep` counts them as the lines in each other are counted for `make`, and the same message comes.
- **`kind` of `nothing`** goes by the uses in the thing's own lines alone, each by itself, from the trees. It never follows a value to where it goes, nor looks at what others do with it: a wrong kind in an editor is worse than none.

- **What it costs**: a thing takes some 1.3 KB more than in Tell 1.1, 500 of them 0.65 MB (2026-12-26): what its first lines gave is noted, so that `replace` can tell what was reached.

## A word that brings a thing and gives it
- **`gives_new`** (`kit.lua`): a word of kit 3 with a `new thing` that `gives = "thing"`, and nothing else. It may stand alone or be a value, so wherever the compiler asks whether a word does something or gives something, it is both (`does` in `program.lua`). In kit 1 and 2 it is only a value. In `vocabulary.txt` such a word says `alone`, or `kit/changes.lua` couldn't see that nothing breaks.
- As a value it is a line that brings that thing (`brings` in `values.lua`), so none comes by itself. Under `mine = make lamp` the lines are about the new one, and the value is given before them.
- **Not where it is asked again and again** (`brings_none`): in a `when`, a `while` and a line that stays up to date it is refused before the program begins, for there would be a new one at each look. An `if` and a `repeat while` are lines like any other, where a word may take time too. A taught word that brings something isn't looked into.
- **The name in "`my_lamp` is nothing"** is what stands before the dot, as typed: the compiler hands it to `T.part` and `T.set`. `tell my_lamp blink` is only told (`T.picked`) if an app of this program says `puts`, for else nobody outside may give it a value and it was quiet in 1.1, and if no line of the whole program gives that name anything but `nothing`: then only an app could. In doubt it is quiet, for a list that nobody joined may be told something.

## A setting that is in the host
`get` and `set` of a setting: `runtime.lua`, "a setting that is in the host", and a few lines in `replace.lua` and `cards.lua`. `KIT.md`, "Many objects", says what an app gets. Here is why it is done so (tried 2026-12-26).
- **Never is a value of it in its place on the thing**, so `__index` and `__newindex` see each use, and nobody has to notice a change. `read` of a setting says how it is asked, and one that is worked out has it too: so the usual ways cost no question more. The one place where Tell keeps one is a thing that is gone (`last_values`).
- **The program itself is no thing**: `x = "a"` at the left edge is a value of the person's own, so the host isn't asked. For one that is `whole` it is the other way round (`in_host`).
- **What stands aside** (`aside`): all that is written while `T.quietly` does something, so it holds for `replace` and for `reload`. Whoever asks meanwhile finds it. `hand_over` gives it to the host in the order of the first writing, once for each: after the old program has ended, and before anything is told. A `set` that breaks there is told, and the program stays taken.
- **What begins anew** has an entry in `Stays` with `host`: its first lines see their own, as ever, and all others ask the host. So if the value stays, coming back is nothing to do. If it doesn't, the host gets what a new thing has, but only if that is another one (`keep`). If there was none and it is worked out, `set` gets `nil`: a number would no longer follow.
- **The parts are the host's to move.** Tell moves a part along by two numbers that it keeps, its own and what the outer one had then. If the host has the place, there are none, and two that both move it would do it twice. So `moves_along` with `get` is refused.
- **A list is copied both ways.** Else `bag.1 = 5` would change the host's own, also from a program that isn't taken. So what was changed in a list has to be given back: `put_in` does that.
- **Whose mistake it is**: `get` and `set` run inside a `pcall`, and as in a test, so they can't wait. Looking around for itself (`value_of`), Tell takes a `get` that breaks for "nobody knows", and leaves alone what is there. It is told where a line asks.
- **`outside` of a setting** goes to the compiler: with `get`, or worked out from one that has it. A `when` that asks it is looked at with each step (`run:waiting()`), and no first value of it is sure.
- `tests/in_host.lua` puts the settings of every app into a table of its own and holds each program against the same one without.

## Examples with a window
`shell/` is a small window for one app: its program at the left, what the app shows at the right, a save takes over while it runs. An example is `apps/NAME/` with `words.lua`, `program.tell`, `tests.lua` and `mac/` with a view (`shell/Pane.swift` is all it fills),
C++ and Objective-C++ if it needs them; one for the terminal has an empty file `terminal` instead of `mac/`.
- `bash shell/build.sh NAME` makes `.build/NAME.app`, `bash shell/tests/shell.sh NAME` also lets it try itself (without a name: the tiny app in `shell/tests/blank/`). `shell/command.sh` puts one for the terminal in place, `install.sh` all of them and Tell itself.
- The seven, each in `apps/NAME/`: `quiz` (terminal; green and red come by the event `colors`, which `terminal.lua` sends), `chimes` (terminal; a `check`, places, a value that is a thing or a name, a setting of two kinds), `takes` (lines and buttons), `catch` (the window's words and two more), `scene` (what an editor needs: many objects of one program, each with a place in the host, a card to change and words to tell it), `echoes` and `sound` (`apps/sound/mac/NOTES.md`).
- Both that are heard play through `shell/Output.mm`.
- `echoes` makes sound: Tell only says which parts there are, how they are set and connected, as lines. `mac/core.h` and `parts.cpp` play them on the audio thread, where no Tell runs. `bash apps/echoes/tests/test.sh` measures that
  no change clicks, nothing is lost and that thread takes no memory. The two times one sets by ear, `BEND` and `FADE`, stand on top of `parts.cpp`.
- What a view needs to try itself (a key, the mouse, a save, a picture) is in `shell/Pane.swift`.
- The program is `~/Tell examples/NAME.tell`, copied there at the first start. Not in `~/Tell`: Tell's own window would open it without the app's words. Another editor may save it too.

## The window
`apps/window/` is what a person tries Tell in. The window itself is described in `apps/window/mac/NOTES.md`.
- `words.lua`: `print`, `ask` and the games' words, without `sound` (nothing would be heard yet), and the lines its picture becomes. `ask` gives a number when a number
  was typed; `007` and more than 15 digits stay a text, and an empty answer is `""`. Two questions wait in a line. One nobody waits
  for any more leaves it.
- `WORDS.md`: all the window brings, on one page. `FIRST.md`: the first 10 minutes in nine steps, each with the whole program so far.
- The pages use only `# `, `## `, `- ` rows, paragraphs, code moved in by 4 spaces and `code` in backticks: the window draws nothing
  else. A row or paragraph is one line in the file, however long, and a blank line ends a piece of code.

## Where a text stands
An app may ask where a text stands that its word got (`app.place`), and look at it before anything runs (`check`). A place is right, or there is none.
- `placed` in `compiler/values.lua` is the only place that notes it, for every way to do a word: a line, a value, `tell`. Each call of an app's word with a text typed right there gets a number. `P.places` has them, `write.lua` puts them
  into `blocks`, numbered in each block by itself, and the call becomes `T.call_at` or `T.send_at` with `kind.places[2]`. Any other call stays `T.call`.
- Letters are bytes in the line as it was typed. `tree` makes two spaces of a tab at the beginning (`moved` of a line), and the mark some editors put at the very beginning is counted by `sources.lua` (`mark` of a part).
- While it runs the place belongs to the task, beside `app`: `typed`, for the time of `run`. It is put back after a mistake too. `T.unseen` hides it from what isn't that `run`: `app.call`, events, moments. In any order `kit/check.lua` notes which value went where.
- `facts.typed` is the list of all such texts for `typed_texts.lua`, also from lines that are off. `compiled` in `inside.lua` asks it, so `start`, `reload`, `compile`, `ready` and the plugin all do. A ready program was looked at when it was made.
- `looked` in `kit/check.lua` is the one that asks a `check`, before and while it runs, and tells whoever wrote the app if its answer is wrong. `terminal.lua` marks the letters, `player.lua` sends them as `marks`.
- `tests/texts.lua` cuts each place out of the line as it was typed and compares it with the text.

## An app brings its own
An app is `apps/NAME/words.lua`: plain data and one function, `{ name = "bells", kit = 1, uses = { "library" }, setup = function(app) ... end }`. The kit (`kit.lua`, `kit/`) loads it, checks what it says,
and puts it into the vocabulary (`T.vocabulary`): one entry for each word, value, setting, unit and hint, with the names of the description. The compiler reads that and nothing else of an app; the runtime does its
words. Where it is written down:
- Which fields a description may have, and which kinds: `FIELDS` and `KINDS` in `kit/describe.lua`. What stands in an entry: on top of the vocabulary in `kit.lua`. What `app` has: `USES` in `kit/surface.lua`.
- For whoever makes an app: `KIT.md`, from an empty folder to a working app, and then all there is. `bash tests/guide.sh` saves every file and types every command of that page in a copy of Tell, on four Luas, and compares its
  second part with the kit. So a new field fails until it stands there.
- An example of every field, right and wrong: `tests/kit.lua`. Big apps: the library, the games, the music. Small ones: `quiz`, `chimes`, `takes`, `catch`, `echoes` and `sound`.
- What each app brings, in plain words: its `REFERENCE.md`. As facts: its `vocabulary.txt`.

What to know before writing one:
- Checks of kind, range and count go into `takes`. In `run` stay only facts about the world: a date that isn't one, a file that can't be read.
- The person's value is wrong: told on their line, from the description. The app is wrong (a Lua error in `run`, another kind than `gives` says, time goes by without
  `takes_time`): the person reads ``Something went wrong in `ring` itself. It isn't your mistake.``, and `hears.bug` gets app, word, field and trace. The description is wrong, or two apps
  bring one name: thrown when the app loads.
- An app writes the kinds of a value or a setting in any order, so nobody asks for the first one. The compiler asks `kinds_of`, `may_be` and `only_kind` in `compiler/meaning.lua`, the kit `has` in `kit/describe.lua`.
  Only a sort that is sure is told while reading: with several kinds that is "surely no yes or no" if none of them is one. Two places still look at the order: a first value `name ...` without `choices` (`takes_into` in `kit.lua`), and an app of kit 1 or 2, where the first kind of its first value says what that one is (`first_kind`): such apps may count on it.
- A name in a value, in this order (`name` in `compiler/values.lua`): what the person made (a value, a thing, a taught word that gives something); a name in `choices` that a word is called like too; a word; a setting; a value of the app; any other name in `choices`.
  `name_first` in `meaning.lua` decides the second: a word that gives a kind which may stand there stays the word, and with `any_order` each of the values may be meant. `level + 1` and `level.x` are always about the word (`alone`).
  The list while somebody types (`is_name` in `wanted.lua`, `else_meant` in `suggest.lua`), the messages (`taken_by`), and `begins.lua` and `doubts.lua` (`only_a_name`) ask the same.
- With `any_order` each value shows by its kind what it is. So a number is a text there only if the kinds have both.
- A setting with `follows` is worked out from others. What that gives for a new thing is what the compiler takes it to be at first.
- What an app keeps about a thing goes into a table of its own with weak keys, never onto the thing.
- What lines under a word like `loop` are about is `app.layer(me, every)`: it has what they give it, and asks `me` for the rest.
- What only one word knows about how people write it stands with that word (`advice`, `empty_until`). `tests/language.lua` fails if the compiler names a word of an app.
- An app does a word of one that it uses with `app.call`: with that word's own checks, so nothing is written twice.
- What stands between an app and whoever runs Tell is said like a word: `app.event`, `app.tells`, `app.offers`. The games' screen is the offer `picture`: back, things, shows, says, all as data. `app.host` has only the files and the calendar the host brings.
- Nobody notices a wrong `changes` or `sets`: the compiler believes them.

`lua vocabulary.lua` writes down what an app brings: `page APP` its `REFERENCE.md`, `release APP` its `vocabulary.txt`, `list APP` shows the facts, `colors APP` the names an editor draws in color (`build.sh` keeps them for `Tint.swift`).
`tests/vocabulary.lua` fails if a page is an old one, if an example doesn't compile, or if programs that were right would break. For what is in `vocabulary.txt`:
- Never: a word, value, setting or unit that is gone, another kind, another order, a narrower range, a new value that must be given, another `start`, another role in a sound or none.
- Fine: a new word, a wider range, a new value at the end that may be left out, help and hints.
- What is new isn't counted on until it is in the list. The test says so, with the command. `release` refuses what is under Never.

## The clock
Time inside Tell is counted in flicks from the program's beginning: 1/705,600,000 of a second, `T.SECOND` of them in one. All of `T.clock`, `T.now`, `T.TICK`, `wake` and `time` are whole.
- **A moment** is whole flicks and a `rest`, what is over (`moment.lua`). Only the whole ones say what is due. The rest is kept, so 4 hours of one length and of the same in 16 parts end at the same flick.
  A length itself stays amounts of units: `2beats` follows its tempo until it is waited for. An app has moments as values it only hands on: `app.moment()`, `app.later(moment, length)`, `app.wait_until(moment)`,
  `app.passed(moment)`, `app.seconds(moment)`. No app adds up seconds to know when something is due.
- Two due times one flick apart are one moment: the same length reached in two ways may round to both sides.
- **Whoever runs a program says up to when.** `run:go_to(time)` does all that is due before that time, moment by moment, and is there then. What is due just there belongs to the next piece. `run:send_at(time, ...)`:
  something came from outside then. A time that is over is thrown at the host. For sample n the time is `n * T.SECOND / rate`, always from the count. However time is cut, the same comes out.
- At one moment: what happened, one look at the tests, what is due (`when`, `every` and others first, then each `while`, each round followed by a look), and the work of the step if one falls there.
- **The step** is a rhythm from the beginning, the host's choice: `step` in `open`, 1/60 s if it says nothing (`T.TICK`). It has nothing to do with how the host cuts time. `T.now` is the step a moment belongs to, the first one at or
  after it, so a line due at 0.51 s sees 0.5167. `run:step()` goes on to just after the next step: a game calls it 60 times for each second that goes by, apart from how often the screen draws.
- `patience` says when a long calculation lets others go first and when it is given up. By the processor's clock (the usual) that differs from computer to computer; only `by_rounds(way, up)` comes out the same everywhere.
- `maths` and `chance` put other functions in the place of those in `maths.lua`, for that run only.
- `play.lua` counts its seconds for `--keys`, `--clicks` and `--answers` by adding up steps, as when `expected/` was written. 30 times 1/60 is a hair under 0.5 in a double, so a key at 0.5 comes a step later than an exact clock would have it.

| | a game, 1/60 s | a host with another step |
|---|---|---|
| `while` without a wait | once in each step, 60 times a second | once in each of its steps |
| `deltatime`, `dt` | the step's length, always the same | the same: its step |
| `clock.passed` | the time of the step | the same |
| `wait`, `every`, `move ... 2s` | at the exact moment | at the exact moment |

So a `while` that adds `speed * deltatime` is as fast everywhere, and one that adds 1 isn't.

## A sound, and Tell in C++
A program with a line `every sample` is a sound. It is the one place where Tell is done for each sample, and it isn't the runtime that does it: the compiler makes two texts of the same steps, Lua to tune with and C++ to ship. `SOUND.md` has
all that a sound may have, and `apps/sound/` its words. How it goes, in `compiler/sound/`:
- `compiler.lua` reads the program as always, so slips are told as always. `look.lua` then finds `every` with a word of the role `turn`, and looks at each line and value for what no sound can have. Without such a line nothing here happens.
- `refused.lua`: one table of what isn't possible, why, and what to write instead. `<control>` in a text is the word of the app with that role. A new row needs an example in `SOUND.md` and in `tests/sound.lua`, or both tests fail.
- `steps.lua`: the lines and `P.trees` as single steps, each into a place of its own, in the order of the line. A word of one's own is put in where it is done. Each name keeps one kind, and a name is only read where each way has given it a value.
  What fits into one sample is counted (`MOST`; `lua5.4 apps/sound/tests/cost.lua` measures it).
- `sums.lua`: sine, power, logarithm and the like as Tell text. They go through the same steps, so nobody has to write one twice. No `sin` of a computer is ever asked.
- `to_lua.lua` and `to_cpp.lua` write the steps down and decide nothing. On top of the first stands what the Lua gives, in the header of the second what the C++ needs. They stay equal because both have only `+ - * /`, root, floor, comparisons, and three small
  functions (the slack of `maths.lua` and the power of 2 in a number) that are written the same way in both.
- It comes out as `facts.sound` (what is in it stands on top of `steps.lua`), with the Lua as `lua`. `compiler.cpp(facts.sound, "Echo")` gives the C++. The program itself becomes the Lua of an empty one, and `app.sound()` hands the sound to its app, which tells it.
- What can't be worked out is 0 in both. Only the Lua says so, as a number in `told`, so nothing makes a text on an audio thread.
- `told` counts lines with those of `use` before them. `before` in the Lua is how many these are.
- `apps/sound/tests/render.lua` plays the made Lua and says on top which input it makes. `bits.txt` has a number for each program and rate, and all six places of `all.sh` have to get it. It only changes when a sound is meant to come out differently: `lua apps/sound/tests/render.lua --write`.
- In the compiler no field can be called like a word of an app, so the Lua gives `new` and not `make`.

How it is proven that the C++ is the sound that was tuned (`tell sound` in `cli.lua` makes it, `pack.sh` gives its words to every Tell that is packed):
- `bash apps/sound/tests/test.sh` (45 s) plays each program of `apps/sound/programs/` live on Lua 5.4 and as C++, and compares every sample bit for bit, at three rates and however it is cut into blocks. The C++ is built for arm64, x86_64 and
  x86_64 with fused sums, each at `-O0`, `-O2` and `-O3`; x86_64 runs under Rosetta. Also: a second at its pace is the same as a bounce, a knob is heard in the block in which it is turned, no memory is asked for while it plays, the compiler
  refuses what could wait (`-Wfunction-effects`), and a processor that takes tiny numbers for 0 changes nothing. Each check then gets a mistake that it has to notice. It ends with a table.
  Only the C++ is played at its pace: the text of the Lua can't know how fast it is asked. Its audio thread has a test of its own.
  - `play.cpp` is the C++ side, `compare.lua` the Lua side, `build.sh` what the scripts share. A knob is turned at one place for all. If it can't be heard there, the program has a note `-- The test turns ...` that says where; `compare.lua` reads it.
- `bash apps/sound/tests/release.sh` (5 s, `test.sh` runs it too) builds a small library (`library.cpp`) from each header, stripped and with `-g`, for both kinds of Mac and Windows, and `read.lua` looks for every line, name, note and message of the
  program in it, and for Lua. What is in the same library without a sound too is left out, and words of one or two letters are, since they are in any build by chance. It says which.
- `bash apps/sound/listen.sh` makes recordings to compare by ear and a page for them (`tests/page.lua`), from the numbers of the same test. `listen.sh MY.tell` does it for one program of one's own. `install.sh` puts them beside the examples.
- On Windows, with MSVC, `plugin/tests/windows.sh` compares the numbers of all sounds with `bits.txt` (the same, 2026-12-25). **Not tried**: a Mac with an Intel processor (only Rosetta), and
  older Macs (it is built for macOS 13 and later).

## A plugin
`plugin/README.md` is the page for whoever builds one. It needs the GSDF SDK beside Tell (`../gsdf-sdk`), which makes CLAP, VST3, AU and an app of one source. What is where in `plugin/`:
- `tell.cmake`: `tell_add_sound`, the one line in a plugin's `CMakeLists.txt`. `make.lua` makes the headers of the sound, `take.lua` reads it, for the build and after each save. `lua.cmake` finds or builds the Lua for both. `notice.cmake` looks for the licence notice in what was built.
- `sound.h`: `tell_plugin::Sound`, which a plugin's DSP holds. In a release the C++ of `tell sound` is in it, in a tuning build the Lua of `live.h`, turned and reset by the same lines, so both give the same bits.
- `tune.h`, `tune.cpp`: one watcher for all copies in a process. `window.h`: the code beside the plugin's face. `formats.h`: the last line of a plugin. None of the first three is in a release.
- **The list of words** in that code: `Code` in `window.h` asks after each letter, `Words` in `tune.h` hands the text and the caret to `take.look`, and that is `tell.look` with the words of the plugin's parts. The rows, their order and whether they come by themselves are Tell's answer; `List` only draws them, as `Suggest.swift` does.
  It is asked on the main thread, the DAW's: the answer is there before the next key, so nothing is ever old, and a sound is short (1 ms in the example, 8 in one of 200 lines, measured 2026-12-25). It has a Lua of its own, loaded anew after each save since the parts may be others,
  in a tick of the window and not at a key (12 ms). No lock of the watcher is held meanwhile. What takes longer than 100 ms is given up, and it rests until the next save.
  Each answer has a `state`: it fits, it failed or it rests, and the line at the bottom says which if somebody asked and there is no list. **Why it failed** stands in `list failed.txt` in the plugin's `tuning` folder, with the place in Lua and the text it was asked about.
- `example/`: Small Echo. `src/settings.txt` has the place of each knob for a DAW, the unit it is saved in, and its first value. It only grows, and nobody sorts it.
- **A private core** comes in by names that say nothing: `<plugin_core/look.h>`, `<plugin_core/licence.h>` and the property `TELL_PARTS` of the target `gsdf_core`. The SDK takes one that is registered on a computer by itself, so everything here that builds sets
  `GSDF_CORE_FILE` to a path that isn't there, for `cmake --build` as well. `plugin/tests/core/` is a made-up one.

Its tests are in `plugin/tests/`, each says on top what it does, and `full.sh` runs them. What they build stays in `.build/plugin`:
- `make` (the headers, four Luas), `release` (bits, validators, what can be read in it, Windows), `notice`, `settings` (a project in the next version), `tune` (a save while it plays), `window` (the code in it, and the list of words), `same` (tuned is what is shipped; alone, it looks at the clock)
- `core`: with the made-up core another look, sound and licence, and without it the same bytes as if nobody had asked for one
- `windows`: the same for Windows, with Visual Studio there: bits, validators, notice, what can be read, REAPER. `.github/workflows/plugin.yml` runs it at GitHub, only when somebody starts it by hand, and says which commit of the SDK it takes.
  Elsewhere it only builds all of it with mingw-w64. It is in the public version too, so whoever has a copy of Tell at GitHub can run it there. What it fetches has its SHA-256 beside it, and where that is from
- `sums.txt`: what the example plays, as sums. `release.sh --write` writes it, when it is meant to sound otherwise. `release` compares both kinds of Mac with it, `windows` Windows
- `reaper`: three copies in REAPER, in a new one each time, with settings of its own. It ends with 2 if REAPER isn't here or somebody has it open.
  A bounce there was silent now and then, on every
  track, also the one without a plugin: REAPER takes audio offline while it isn't in front. `reaper.lua` puts it online before each bounce
- `page`: types each command of `plugin/README.md` in an empty folder. `stop`: GSDF hands it over, keeps a person's line, and waits with the release for their yes. Both get Lua from lua.org
**Not tried**: a real Intel Mac or an older macOS, other DAWs than REAPER, and on Windows a person who looks at the window (`windows` ran green there on 2026-12-25, with MSVC 19.44).

Still missing, for a program with `when`, `wait` and things in a release: types and greatest sizes for what they keep, a generator for chance with a seed that is kept (`chance` in `maths.lua`), and a runtime in C++. Ready for it: whole time, `go_to` and `send_at`, a step
apart from how time is cut, and the tree of each value (`P.trees`).

## The list while somebody types
`tell.look` gives the words that fit at the caret, each with what it does and an example. An editor sends the text and the caret and draws the rows. It has no list of words and no rule of its own: also whether the list comes by itself (`comes`) is Tell's answer.
No app says more for it than before: `help`, `example`, `takes` and the settings are enough. Only Tell's own words have a `help` in `language.lua`, and the parts behind a dot in `compiler/parts_said.lua`.
- **How the caret is read** (`compiler/place.lua`). A name nobody can type (`HERE`) stands in for the word that is being typed, so the first look of `names.lua` goes over a program with nothing half in it, and an empty line has its place in the tree.
  If that look throws, the line it names is mended and it looks again. Each line gets one turn, so that all names around it stay: the line put right, if the message knows it; another name behind `teach`; one thing out of two of a name.
  If that didn't help, the line is taken out, with an `if yes` in its place if there are lines under it, and the value it gave stays known.
  What the lines around bring is `here`, as for the compiler. The line itself is read from left to right by a small reader (`compiler/wanted.lua`) that keeps which word waits for which value, and which kind came out so far. `values.lua` can't be asked: it throws at the first thing missing.
- **What fits** (`compiler/suggest.lua`) goes by the kinds in the descriptions. The kind of a person's own value, or of what a taught word gives, is worked out by the same reader from the lines that give it; if nobody knows, it fits everywhere. With `knob` it is that of the value typed first. What fits only by a part of it (`bag` for `bag.count`) or in a sum comes further down.
- **It stays away** in a text (not between { and }), a note, a number and its unit, a line that is off, the middle of a word, behind `teach` and `use`, and for the name behind `each bag`.
- **It comes by itself** after the first letter, after a dot, and after a space where the place asks for names or a typed value: colors, directions, `down` and `up` for `rounded`, a thing, a time. Else only when somebody asks.
- **A value to type** (`compiler/typed.lua`): behind `wait ` the first row is `2s`, of the kind `typed`, and it comes by itself. What to type is the first value the app gives, else what stands there in the word's examples, else something plain within the limits. What it is says the name of the value, `phrase` in the vocabulary (kinds and limits in plain words, from `kit/check.lua`), and the first sentence about the word. For `wait`, `every` and `repeat` it is `asks` in `language.lua`.
  In any order the values that must be given come first. Where any value will do, like behind `print`, there is none. It is gone with the first thing typed. Behind `knob` and `memory` there is nothing else, for there all is typed.
- **Where lines stand under the caret's line already**, only what takes lines is there, and behind `tell ` only things.
- **The order**: a value to type, what the place asks for by name, the person's own (the nearest first), settings, words of the open app, those of apps it uses, Tell's own. A name typed in full is on top.
- An app with a word of the role `turn` is one for sounds, and its lists have only what a sound may have, also before there is an `every sample`. What it goes by stands where the compiler refuses, never a second time here: `NEVER`, `EDGE` and `LEFT_EDGE` in `compiler/sound/look.lua`; `PLAYS` (too early for a first value), `both_ways` (`sound`, or `left` and `right`) and `GIVES` (which kinds go together) in `steps.lua`.
- `tell.typing` keeps the words of the apps loaded. `typing.lua` is that for another process, and says on top which lines go in and out. A file that a program `use`s and that isn't there is left out.
- Time: 12 ms in a program of 1000 lines, 16 ms with a mistake in it (Lua 5.4, M4 Pro, 2026-12-25). With many mistakes it takes as many looks as there are.

## Mistakes
**One line lies between a mistake and a remark.** A line that breaks a rule, or that Tell can't do, is refused, or a problem while the program runs. Everything else runs. A line that can be done but never gets its turn, changes nothing or looks like a slip gets a remark. So nobody weighs how likely something is, and no
right program is refused for what it looks like.
- **Where remarks are collected**: the compiler calls `remark` (`compiler/messages.lua`), and they stand in `P.remarks`, each with its line, its letters and maybe the line put right, which is tried before it is shown. `doubts.lua` finds those that only the whole program can show, and it refuses only a value and a word of one name in one place.
  All of them are told, sorted by line. A program that is refused has none. Those that show only while it runs come from `remark` in `runtime.lua` (5 beside "5"), once for each line.
- **How they get to a host**: `sources.lua` puts them on the person's own lines, in the file they are from. `T.tell_remarks` tells them right behind `begins` or `replaced`, as `remark` in `hears`. After a `replace` also those of the old program whose lines go on (`still_remarked`), for a host has forgotten all by then.
  `compile` and `ready` give them as a list. The player says `remark LINE TEXT` and `marks`, the terminal and `tell check` write `remark, line 2: ...`, and if nobody hears them they are printed with a `?`.

Every message has a line, says one thing in plain words and, if it can, shows the person's own line put right. In
`compiler/judge.lua` `judge` looks at a line as a whole for ways of writing from elsewhere, before it becomes Lua. `right(line, lead,
fix)` gives such a line; `compile` tries it first, so no line is ever shown that doesn't work. If more is wrong with it, that is put right or said too.
- Capitals don't matter in names (A to Z and the Latin letters À to Þ; other alphabets keep theirs). Texts keep them.
- Any name works. A thing needs proof only if it is called like a word of an app, a word from another language (`loop`,
  `end`), or one slip away from `else` or `repeat`: its name is used elsewhere, or it has a `when`, `while`, `every`, `teach` or value of its own.
- An `if` straight in the program or a thing looks only once. When its test has a word with `changes`, that is told only if the
  test was looked at and said no, for `if clock.hour < 12` in the morning does what it says. So is a `repeat while` there. The
  compiler marks such a remark `once`, `T.said_no` in `runtime.lua` tells it, `tell check` leaves it out, and one that was made
  ready is silent. Without a run it is told when its lines can surely never run although other lines change the value later. "Straight": also under `if`, `else`, `each`, `tell cat`,
  and only as long as no line above it can take time.
- A guess about what was meant (`judge` in the compiler) is only made about a line that surely is wrong: the program is compiled
  without guesses first. So a guess can never refuse a right program. The few rules that must always be looked at are in `compiler/every_line.lua`.
- `meant`: the line a message shows has to do what was meant, checked by running it.
- An `if touches player` in a thing that a line makes is told too: it looks once, when the thing comes. To look just then on
  purpose, put the `if` under the `make` line.
- `me` (the thing itself), `stop` (leaves a loop) and `use "tools"` (a program from another file, done by tell.lua) came later, and are as
  fixed as the other 22: nothing else may have a name of Tell's own (the owner, 2026-12-23).
- `try` (T.try): its lines are a function in a coroutine of their own, since Lua 5.1 can't wait inside a pcall. `stop` and `give` in it
  hand back what to do after it. A `while` in it gives what goes wrong in its lines to the `else`. `else` is a must.
- A word taught at the left edge works on whoever does it. Done by the program itself, `color = green` in it changes nothing, and Tell says so
  (`done_by_nobody` in `compiler/doubts.lua`). The word whose first value is a `new thing` is the one it names.
- A thing straight inside another is its part (`kind.outer`, `me.Outer`, `me.Parts`). `T.new` brings the parts after the first lines of the outer
  thing, or when they are first asked for (`T.own_part`); `T.remove` takes them along. A setting with `moves_along` (x and y) moves along: see
  `Thing.__index`. `T.kin` finds the one of its own family, for `tube.x` in a part. One that a line makes doesn't come by itself.
  games: `has_body` (one that only holds others isn't drawn), `seen`, `any_body` (what touches), all in `apps/games/words/places.lua`.
- `x` and `y` are the top left corner, of a circle the middle, as in LÖVE (the owner, 2026-12-23). `middle` in `places.lua` is where it is for `move`, `distance`, `touches`, `make`, `clicked` and the picture. Until a line sets x, the
  setting works it out from where the thing was made, so its middle is there.
- `tell` is the command (cli.lua, terminal.lua): run, check, build. A built program is runtime.lua with what it needs (asked from `need`), the library, what the
  compiler made and terminal.lua in one file. `bash tests/command.sh` tries it; all.sh runs that too. The app has it in Contents/Resources/tell/tell.
- `top` in two things: the compiler gives a part the name `top` PART `tube` (`k.shown` is what the person sees) and works out whose is meant
  before anything else (`whose`). `tube.top` is one name.
- Messages: guess little (`near`: one slip in a word of up to 5 letters; if two words are as near, both are named), say what Tell surely knows. An app's hints (`app.hint`): words of other languages,
  short on purpose, told when the program has nothing called that; with `given`: values that change nothing, told only when nothing uses them.
- `me.Parts[name]` is a list: a line may make many. `T.own_part` gives the one, or a kind of its own with all of them.
- `deltatime` is the length of a step, always, as in other game tools. It was the length of the last round for a day: then things jumped after a `wait`.
- A `when` that asks a word with `changes` (the time, files, chance) keeps `tell x.tell` going.
- Two numbers are the same when they differ by less than one part in a million millions (`level`), and never by more than a millionth, so ten times 0.1 `is` 1, as it is shown.
  Two whole numbers are compared exactly.
  What is the same has a difference of 0 (`plus` in `runtime.lua`, for numbers and times), so ten times 0.1 taken from 1 leaves 0 and nothing can be divided by it. There "the same" goes by the size of the
  two numbers alone, or small ones would lose their difference. It can't mend everything: 100 less 0.1 a thousand times leaves 0.0000000000014, which is more than one part in a million millions of what was last taken.
- `try` in `try`, a thing that makes a thing, and a `while` in its own word share one limit, `NESTED_MOST` = 150: Lua takes some 195 coroutines in each
  other. That limit isn't for an `else` (the kind `"too much"` of a mistake, `T.mistake`), or a half done sum would go on as if it were right.
- A list handed to a word is copied when those lines change an item of it (`changed_in`), so the caller keeps their own. Items an `each` hands out of it count too, also of `r.first` or `(r, s)`. The item of an `each`
  is the item itself: `q."age" += 1` changes it in the list.
- A number is shown with 12 digits that count (`clean`), never with an `e`. Whoever wants it short writes `rounded x 2` (the owner, 2026-12-23).
- `tell` does the word at once, as far as it goes without a real `wait`, in a task of its own, so a mistake stops only its own lines. A long
  calculation in it (`breath`) is waited for (`wait_for`), and so is one that is some 140 deep: that one runs outside of the others (`fresh`).
- **What uses a value waits until it was given. If it can't come, Tell says so** (the owner, 2026-12-24). No exceptions: what may be missing begins with `= nothing`.
  It never waits for a later change, so `total = 0`, `total += ask "Price?"` and a `bill` that prints `total` gives 0.
  How: a value that was never given isn't in its place at all, so reading it ends in `T.missing`. Things and rules have a gate, the names they use, also through words, `tell`, `make`
  and other things (`@cat`, `.cat.name`), and begin when all are there (`can_begin`). A line that reads `cat.name` waits there (`until_given`). A test of a rule and a line that stays up to date look
  again later. At the end of the last line that might give a value it goes into `Never` (`never_given` in `compiler/begins.lua`): then whoever uses it begins, and is told. The same in a loop without an end
  (`ending` in `compiler/lines.lua`, `T.goes_on`) for what only later lines give, and once the program's own lines are done. Two that wait for each other are told.
  What a `when`, a word or another thing may still give (`Later`) is waited for also after the first lines are done. A rule of a thing waits for its own values too (`=speed` in a gate), never for what it
  gives itself. A value that begins in a word or a `when` is a Lua local: it is looked at (`T.own`) where not every way through gives it (`"maybe"` in the compiler).
  A line of the program that brings a thing (`tell`, `make`) does that at once.
  The program's own lines go first, up to their first wait or end. A long calculation isn't a wait, but what uses none of the program's values goes on beside it (`calculates`).
  **Don't guess whether a value is finished, and don't add exceptions**: that was tried six times on 2026-12-23, and each time other ordinary programs broke.
- `everyone` is every thing, not the program itself, and all of them know the words taught at the left edge.
- What is changed is read after the new value is worked out (`score += ask "…"`), because that may take time.
- Values by a name (`price."apple"`) are a sort of their own, `T.named`, beside `T.list`. `T.at` and `T.put` are for a key in quotes or brackets.
- Time: see `## The clock`.
- Known to get through without a message or a remark: `pressed = key space` straight at the start (asked once), `a is b` with 5 and "5" in them, and `yes is "yes"` (just
  not the same), `1,000` (a list), an `if key left` under a `repeat 3` or in a taught word done once at the start, a wrong name for a
  thing nobody else names.
- A name whose only line is off is told as that, with the number of that line (`settle` in `giving.lua`). A line that is off gives nothing, so it settles nothing.
- ctrl-C is nobody's mistake. Lua makes an error of it, `interrupted!`, wherever it is just then. `through` in `limits.lua` stands around each `pcall` that would take that for a fault, so it goes on to whoever runs the program: `terminal.lua`, or a host of one's own.
- Limits, each with where it comes from beside it: 1000 words inside each other, 150 things bringing things, 1000 rounds in one moment.

## Tests
`bash tests/all.sh` runs every check on Lua 5.1, 5.4, 5.5, LuaJIT, Luau and in a web browser in some 90 seconds (92 s on an M4 Pro, 2026-12-26), and ends with `FAILED` and exit 1
when anything breaks. `bash tests/all.sh apps/music` runs only that app's, `bash tests/one.sh tests/names` one suite on four Luas. Once before: `bash tests/get-luas.sh` puts Lua 5.1, 5.4
and Luau in `.luas/` (not on the system), and wasmoon, real Lua 5.4 for web pages, in `.luas/web/`; 5.5 and LuaJIT come from Homebrew, and Chrome has to be there. One missing is a stop.
- `tests/` knows only Tell. `harness.lua` counts and compares on any Lua; `host.lua` gives it files, `luau.lua` the bundle that
  `bundle.lua` built. Each program there is one that was made ready on Lua 5.5, so all of them are also a test of `ready.lua`. A suite has those with files of their own in its `ready`. All six must report the same number of checks.
- The browser: `bundle.lua` also writes the files as `files.js`, `web.html` puts them into wasmoon's own file system, and `web.lua` runs `host.lua` there as on a computer. `listed.lua` finds files in a list, for it and for Luau.
  `bash tests/web.sh BUNDLE PART [apps/NAME]` opens the page in Chrome with a new empty profile (`$CHROME` says another one), and has a time limit of its own.
- **Before a commit: `bash tests/full.sh`.** It runs everything below and fails if one of them does.
- `clean` reads Tell's own code: lines up to 120 letters, functions up to 80 lines (what a file gives back is the file itself), no local that is never used, no four equal
  lines in a row in two places, no `^`, `math.sin` and the like or `math.random` outside `maths.lua`. It covers all of it but the tests of apps: those are tables of programs. `bash tests/one.sh tests/clean`
- `bash tests/same.sh FOLDER` compares two whole Tells, each with its own apps: does every program still become the same Lua, or get the same message, letter by letter? For work on the inside. It says on top how to
  keep a copy first, and how a list of what may differ works.
- `tests/work.lua` counts what a frame with 500 moving things costs, on Lua 5.4: at most 1,055,000 instructions, which is 4 ms. And a step with 500 that rest, in five programs: at most 2 % more than in Tell 1.1. It says the same on a busy computer.
  `all.sh` runs it; by hand: `.luas/bin/lua5.4 tests/work.lua`. `lua apps/games/tests/speed.lua` gives the milliseconds of the same program.
- Tell's own suites: `remarks` (what runs with a remark: for each kind a program with its text, line and letters, and one beside it that gets none; who hears it, and when), `off` (a name whose only line is turned off, in each place), `stopped` (ctrl-C at each place that catches mistakes), `word` (a 26th word needs its entry and its writer, no third place), `separate` (compiler and runtime apart, the facts the compiler gives, the trees it keeps), `units`, `run` (all a host can do, `reload` too), `replace` (`run:replace` in small programs: what goes on, what stays, what is refused, and an app that knows nothing of it), `replace_all` (every program of the repo is replaced in the middle, and held against one left alone), `cards` (things with a card: the rows of small programs, and all that an app can do with them), `cards_all` (programs by chance: copies with cards against the same values typed; it runs in a part of its own, `chance`), `cut` (every program of the tests cut off after any piece of any line, and each word of each app at each place where a value may stand, cut off too: that is told in Tell's words and never breaks Tell. A part by chance with `slips`; all of them by hand, see on top of the file), `in_host` (every app with its settings in a host of the test's own, held against the usual way; a part of its own, `hosted`), `inside` (programs in a Lua without files, `require` and `debug`, held against the usual way), `ready` (programs made ready ahead: they do the same, their text is the same on every Lua, and what is refused), `language` (the 25 words; no app in the language, and no word of one in the compiler), `vocabulary` (each app's page and list, and what may change in one), `kit` (each field and kind, right and wrong; mistakes of who writes an app; clashes; the same slip in
  Tell's own and in an app's), `plain`
  (programs with only `print`), `differences` (what once differed between Luas), `time` (however a host cuts time, the same comes out; `every_way` in it does that for the suites of apps), `maths` (each such sum goes through `maths.lua`, patience by rounds), `names` (any name, any place), `own` (a thing's own value first), `mistakes` (told while
  it runs), `once` (an `if` that looks only once), `planted` (slips with their exact message; every line shown is put in and has to compile),
  `small` (224 small programs in `tests/small/`, results worked out by hand, never recorded), `rules` (every example of `RULES.md`, with two apps), `sound` (each step of a sound, worked out by hand, and each message), `sound_page` (every example of `SOUND.md`), `shake` (300 damaged programs, only compiled, and 150 of them in the place of one that runs), `suggest` (the list while somebody types: the places in `places.lua`; each value that is typed is shown, compiles there and is within its limits; each name of each program here has to be in it where it stands; what stands behind each word and setting has to be of the right kind; rows are taken in real programs and the compiler has to take them; no error whatever is typed; how much work it is).
- Tools the apps' `tests.lua` use: `programs.lua` plays and compares, `check.lua` checks what a task asked, `slips.lua` counts
  spelling slips, with floors. A small program inside a suite stands in its `small` table, or Luau can't have it.
- `bash tests/inside.sh` (4 s, `all.sh` runs it) plays the programs of all apps in a process that has only the globals `KIT.md` names, on four Luas. Asking for another one is an error with its name, and so is giving a value to one. A new one goes on that list and on the page.
- `bash tests/typing.sh` (1 s, `all.sh` runs it) talks to `typing.lua` through a pipe, on four Luas. `lua tests/shown.lua APP FILE` is for the tests of an editor: are the rows it showed those of Tell?
- By hand: `lua tests/taken.lua [WHICH]` takes every row at every place of the programs with WHICH in their name, lets the compiler say what it thinks, and lists what is refused, with a reason where that is right (`RIGHT` in it). `suggest` does it with one row of many.
- `bash skill/make.sh check`: is each page of the skill what its source says now, does `SKILL.md` keep the limits of a skill, is each page there that it names, and does each program in it start? `all.sh` runs it.
- `tests/promised/` has `RULES.md` and `KIT.md` as the last version that went out had them. `rules` looks whether each heading, program and result of it still stands on the page, and `guide.sh` whether each row of the lists of `KIT.md` does. They only change when a version has gone out, see `## A new version`.
- `expected/`: what each program must do, line by line. A new program: `lua tests/host.lua record d/9_new`, then read the result
  against its task before believing it. It never writes over one that is there.
- `tests/known-failures.txt`: a/4_boss, b/3_pong, b/7_quiz, d/4_secret, all slips by the AI writers. They are named in every run,
  and so is one that starts to work.
- `apps/*/tests/slips-through.txt`: the spelling slips that get through, by name. A new one fails. `lua tests/host.lua slips apps/games list` prints them.
- `apps/window/tests.lua` checks the pages too: each fits on one page (60 lines of 95 letters), every example compiles, all 25 words
  are on the card and nothing of an app is, `WORDS.md` has all the window brings and nothing more, and each of the nine steps does what it promises.
- `apps/window/tests/fresh/`: can a Claude that has never seen Tell write programs from the two pages alone? `results.md` says how it went.
  A round: the next tasks of `pool.txt` go into `tasks.md` with their inputs and facts and are fixed in `fixed.txt`; `write.sh ROUND WRITER FIRST LAST` has
  one new Claude write them, once; `check.lua` plays them and looks for the facts (its checks are for round 1), `judge.sh ROUND` also asks a second Claude. All asking goes
  through `ask.sh`. The gate is 14 of 16. The 16 tasks of round 1 are used up: Tell was changed after them, so they aren't unseen any more.
  Left in the pool: tools 20 21 24, games 18 21 22 24. The programs that were right are in `apps/window/tests/written/r1/` and run on every test run.
- `skill/tests/`: can a Claude that has only the skill write, fix and explain programs, bring a word, and make an app with a host that changes a program while it runs? `results.md` says how it went. `bash skill/tests/round.sh ROUND TASK...` asks a new Claude for each task,
  `check.lua TASK FOLDER` plays what came, `judge.sh ROUND TASK...` asks a second judge what the answers say; `prove.lua` (45 s, asks nobody) shows that the checks notice what is wrong.
  The first thirteen cost 17 calls to Claude and some three minutes, so asking is never part of `all.sh` or `full.sh`. After a change to the skill use a new round: nothing is written over.
- `bash tests/public.sh` (40 s, `full.sh` runs it) tries `public.sh` on a small made-up repo: the good ways, and that each thing that may not go out stops it. `bash tests/hooks.sh` (5 s) does the same for a commit.
- By hand, 3 s: `bash apps/window/tests/player.sh` talks to the player through a pipe, on Lua 5.4. It plays every example of `RULES.md` and `EXAMPLES.md` too.
- By hand: `tests/shake.sh [seconds]` damages programs at random and runs them on four Luas; `lua tests/shake.lua one SEED` shows one again.
  `lua tests/untold.lua` lists every place that gives a message no check has seen: there has to be none.
- By hand: `tests/break.sh` breaks every program in turn and wants the tests to notice (15 s). `apps/music/tests/notes.sh g`: notes
  per bar of the written songs (f and g are only played here). `apps/games/tests/life.lua`, `speed.lua`.
`apps/music/tests/strudel/truth.txt` was made by the real Strudel with `truth.mjs` (npm: @strudel/core, mini, tonal; AGPL, tests only).

## A new version
What the numbers promise stands in `KIT.md`, "What Tell promises you". Before one goes out:
- Get the last version beside this one, and compare: `bash tests/same.sh FOLDER`. It shows each program that comes out differently, or gets another message. A program that was right and now does something else, or is refused,
  needs a new first number, unless a rule says that it was wrong before.
- That compares only the Lua, and it may be written in another way though a program does the same. So compare what programs do as well: play each with both Tells, each with its own apps, with the same chance, keys and answers, step by step. That is every program in the suites and pages of the last version, every `.tell` file and the damaged
  ones of `tests/shake.lua`, on Lua 5.1 and 5.4. Compared are what is printed, what the host is told and can look at, and the problems with their lines, each with its time. Each difference needs its reason by name, and none that ran without a word may have a remark without one.
- Look at what changed in `KIT.md`, `RULES.md`, each `vocabulary.txt` and the top of `player.lua` since then. Something gone or narrower: the first number. Anything else, new or mended: the second, and `kit` too if `app` or a
  description got something new. When the first goes up, the second begins at 0 again, but never `kit`.
- Raise it in `version.lua`, and `lua vocabulary.lua release APP` for each app that got something new.
- `bash skill/make.sh`, then `bash tests/full.sh`.
- Commit, and then `bash public.sh FOLDER` with a clone of the public repo as FOLDER. If it stops, take out what it names, commit and do it again. Then look through what changed there, run `bash tests/all.sh` in it, and only then commit it, give it
  the tag of its version and publish it.
- Once it is out, copy its `RULES.md` and `KIT.md` into `tests/promised/`: from then on they are what may not get lost.
No test notices by itself that something in `KIT.md` takes less than before, or means something else. That is what the second step is for.

## From 1.1 to 1.2, for whoever has a host or an app
Nothing has to be changed. This is new, or may look different:
- **New for a host**: `run:replace`, and `replaced`, `changed` and `remark` in `hears`. New for an app: kit 3, all of it in `KIT.md`.
- **Refused before, runs now, with a remark**: what can be done but may be a slip. A host that doesn't listen to `remark` gets it printed. So does one that was written for 1.1: add `remark` to `hears`, also if it does nothing.
- **Ran without a word before, may get a remark now**: a quote behind a `{` that could be read in two ways, `5(6)`, `tell` to a thing that is off, and a value or a word that only a line that is off uses. The programs do the same as before.
- **`player.lua`**: `load` is what it was. `go-on` and `start-over` are new. It may also say `remark` and `changed`, which a host of 1.1 can pass over.
- **Patience by rounds** (`by_rounds`) lets others have a turn some 1000 rounds later, for Tell copies no list any more where it looks at the tests. Whoever compares recordings of long calculations makes them anew.
- **`host.open` without a loader** starts only a program that was made ready. In 1.1 it also took a raw table with `run` in it. That stood in `host.lua` and never in `KIT.md`; `tell.open` isn't meant.
- **A choice called like a word**, in `takes` of an app: with kit 3 the choice comes before a word that gives something else. With kit 1 and 2 all is as it was.
- **A view for `shell/`** needs no `again()`: without one `loaded()` is called.

## Research behind it
- People agree on what a moment is in a "when" rule (76%) and not on what a lasting state is (37%). So Tell has `when` for the one and `while` for the other. Justin Huang and Maya Cakmak,
  "Supporting mental model accuracy in trigger-action programming", 2015, https://doi.org/10.1145/2750858.2805830
- `debug.sethook` can't stop a loop: code that LuaJIT has compiled ignores it (https://luajit.org/faq.html, about Ctrl-C). So the checks are in the loops that the compiler writes.
- Music: Lua runs on a control thread and sends events ahead with their time, never in the audio callback. The one exception is a sound (`every sample`) while it is tuned: its Lua takes no memory and has no loop without an end. What may take a while has no place there: Ross Bencina, "Real-time audio programming 101",
  http://www.rossbencina.com/code/real-time-audio-programming-101-time-waits-for-nothing
