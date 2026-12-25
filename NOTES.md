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
  - `sound/`: a program with `every sample`, see `## A sound, and Tell in C++`. `roles.lua` there: what a word or a setting can be in one. A role isn't called like a word of an app, so the compiler still names none
  - `here.lua`: what the lines around a line bring for it, with one table of what each kind of body takes over
  - `giving.lua`: `score = 5`, `player.lives -= 1` to Lua. `lines.lua`: each other kind of line
  - `begins.lua`: when something begins: gates, `Later`, `Never`, loops without an end
  - `doubts.lua`: what only the whole program can say
  - `write.lua`: the Lua text and its map
  - `place.lua`, `wanted.lua`, `suggest.lua`, `typed.lua`, `parts_said.lua`: which words fit at the caret, see `## The list while somebody types`
- `runtime.lua`: values, the clock, things, words. One file: its parts share locals on the hottest paths, and between files each would be looked up in a table.
- `moment.lua`: when something is due, small and pure. `maths.lua`: the sums that computers do a little differently, all comparing with tolerance, and chance. `patience.lua`: how long a calculation may go on.
- `letters.lua`: letters and names, for both halves and the kit: capitals, slips (`near`), `PART`.
- `language.lua`: Tell's 25 words, one entry each: what sort of line it begins, what it wants, whether it loops, its example, and what the list says of it (`help`). The compiler, the kit and the colors of the window ask it. Another word would be
  an entry here, a writer in `DO` in `compiler/lines.lua`, the count in `tests/language.lua`, and its place in `CARD.md` and `RULES.md`: nothing else. `tests/word.lua` proves that with a 26th.
- `version.lua`: which Tell this is, and the number of the kit. Nowhere else: an app, a host, the command, a built program and the windows (`shell/finish.sh`) all get it from there. See `## A new version`.
- `sources.lua`: which file a line is from, in a program made of several.
- `parts.lua`: what may stand after a dot (`bag.count`), for both halves. `limits.lua`: how each Lua says that something is too much for it, the only place where its texts are looked through.
- `kit.lua`: loads apps, and puts what they bring where the compiler and the runtime look. Its parts are in `kit/`:
  - `describe.lua`: the fields and kinds of a description, as data, and what is wrong with one
  - `check.lua`: the check of what a word gets, before the app's function runs, and every message about it
  - `surface.lua`: `app`, all that an app can use
  - `outside.lua`: events, `tells` and offers, what stands between an app and whoever runs Tell
  - `page.lua`, `list.lua`, `changes.lua`: what an app brings, written down in plain words and as facts, and which of these programs count on
- `vocabulary.lua`: the command for those three, see `## An app brings its own`.
- `need.lua`: how a file gets another one. One that needs others is `return function(need) ... end`, and `need("letters")` gives that one, loaded once. Files that need each other in a circle are told. Whoever loads
  says how a file is fetched: `tell.lua`, `cli.lua` and `vocabulary.lua` with `dofile`, `tests/harness.lua` through its host (Luau's `require`), and what `tell build` made from functions in the one file.
- `host.lua`: the one way to run a program inside something, see `## Tell inside something`. `tell.lua` adds the compiler, `use`, files and the apps in `apps/`. The start-up stands there and nowhere else.
- `files.lua`: files on the disk in the shape in which a host may give others, and the folder and name of a program.
- `tell`, `cli.lua`, `terminal.lua`: the command, and a program in a terminal. `watch.lua`: one with the words of an app that takes a save while it runs.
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

Built ahead of time (for Luau, or any place that can't load text): save what `--lua` gives as a file, then `need("host").open(options, your way to fetch a file of apps/)` (`need.lua` with your way to fetch a file) and
`run:start(require("the file"))`. No compiler needed.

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
- **Time belongs to the host.** It counts flicks from its own beginning, and a program that begins later changes nothing in that (`T.began`). `step` in `open` is a rhythm for the program, not how time is cut.
- `send` has no time: it is there when the program goes on, before whatever comes first, so what was clicked is where it was seen. `send_at` is a moment of its own, with a look at the tests right then.
- An event with `lasts` (where the mouse is) says how it is from now on: a program that begins later is told too.
- `problem`, `bug`, `again` and `begins` are told by Tell itself. `begins` comes between the last word of the old program and the first of the new one.
- `reload` knows no window and no app: what a new program does to a screen is the host's business. What the first moment of a refused program wrote into a file stays written, and it used up what chance it asked for.
- **In another process**: `player.lua` says on top which lines go in and out. Events and `tells` go by their names, so an app needs nothing more; the offer `lines` is for what is sent all of it each time.
- `terminal.lua` has no clock but whole seconds and what it slept and worked, see there. While a question waits, time goes on.

## Examples with a window
`shell/` is a small window for one app: its program at the left, what the app shows at the right, a save takes over while it runs. An example is `apps/NAME/` with `words.lua`, `program.tell`, `tests.lua` and `mac/` with a view (`shell/Pane.swift` is all it fills),
C++ and Objective-C++ if it needs them; one for the terminal has an empty file `terminal` instead of `mac/`.
- `bash shell/build.sh NAME` makes `.build/NAME.app`, `bash shell/tests/shell.sh NAME` also lets it try itself (without a name: the tiny app in `shell/tests/blank/`). `shell/command.sh` puts one for the terminal in place, `install.sh` all of them and Tell itself.
- The five, each in `apps/NAME/`: `quiz` (terminal; green and red come by the event `colors`, which `terminal.lua` sends), `takes` (lines and buttons), `catch` (the window's words and two more), `echoes` and `sound` (`apps/sound/mac/NOTES.md`).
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

## An app brings its own
An app is `apps/NAME/words.lua`: plain data and one function, `{ name = "bells", kit = 1, uses = { "library" }, setup = function(app) ... end }`. The kit (`kit.lua`, `kit/`) loads it, checks what it says,
and puts it into the vocabulary (`T.vocabulary`): one entry for each word, value, setting, unit and hint, with the names of the description. The compiler reads that and nothing else of an app; the runtime does its
words. Where it is written down:
- Which fields a description may have, and which kinds: `FIELDS` and `KINDS` in `kit/describe.lua`. What stands in an entry: on top of the vocabulary in `kit.lua`. What `app` has: `USES` in `kit/surface.lua`.
- For whoever makes an app: `KIT.md`, from an empty folder to a working app, and then all there is. `bash tests/guide.sh` saves every file and types every command of that page in a copy of Tell, on four Luas, and compares its
  second part with the kit. So a new field fails until it stands there.
- An example of every field, right and wrong: `tests/kit.lua`. Big apps: the library, the games, the music. Small ones: `quiz`, `takes`, `catch`, `echoes` and `sound`.
- What each app brings, in plain words: its `REFERENCE.md`. As facts: its `vocabulary.txt`.

What to know before writing one:
- Checks of kind, range and count go into `takes`. In `run` stay only facts about the world: a date that isn't one, a file that can't be read.
- The person's value is wrong: told on their line, from the description. The app is wrong (a Lua error in `run`, another kind than `gives` says, time goes by without
  `takes_time`): the person reads ``Something went wrong in `ring` itself. It isn't your mistake.``, and `hears.bug` gets app, word, field and trace. The description is wrong, or two apps
  bring one name: thrown when the app loads.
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
Every message has a line, says one thing in plain words and, if it can, shows the person's own line put right. In
`compiler/judge.lua` `judge` looks at a line as a whole for ways of writing from elsewhere, before it becomes Lua. `right(line, lead,
fix)` gives such a line; `compile` tries it first, so no line is ever shown that doesn't work. If more is wrong with it, that is put right or said too.
- Capitals don't matter in names (A to Z and the Latin letters À to Þ; other alphabets keep theirs). Texts keep them.
- Any name works. A thing needs proof only if it is called like a word of an app, a word from another language (`loop`,
  `end`), or one slip away from `else` or `repeat`: its name is used elsewhere, or it has a `when`, `while`, `every`, `teach` or value of its own.
- An `if` straight in the program or a thing looks only once. It is told when its test has a word with `changes`, or when its
  lines can surely never run although other lines change the value later. "Straight": also under `if`, `else`, `each`, `tell cat`,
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
- Known to get through without a message: `pressed = key space` straight at the start (asked once), `a is b` with 5 and "5" in them, and `yes is "yes"` (just
  not the same), `1,000` (a list), an `if key left` under a `repeat 3` or in a taught word done once at the start, a wrong name for a
  thing nobody else names.
- Limits, each with where it comes from beside it: 1000 words inside each other, 150 things bringing things, 1000 rounds in one moment.

## Tests
`bash tests/all.sh` runs every check on Lua 5.1, 5.4, 5.5, LuaJIT, Luau and in a web browser in some 40 seconds (38 s on an M4 Pro, 2026-12-24), and ends with `FAILED` and exit 1
when anything breaks. `bash tests/all.sh apps/music` runs only that app's, `bash tests/one.sh tests/names` one suite on four Luas. Once before: `bash tests/get-luas.sh` puts Lua 5.1, 5.4
and Luau in `.luas/` (not on the system), and wasmoon, real Lua 5.4 for web pages, in `.luas/web/`; 5.5 and LuaJIT come from Homebrew, and Chrome has to be there. One missing is a stop.
- `tests/` knows only Tell. `harness.lua` counts and compares on any Lua; `host.lua` gives it files, `luau.lua` the bundle that
  `bundle.lua` built. All six must report the same number of checks.
- The browser: `bundle.lua` also writes the files as `files.js`, `web.html` puts them into wasmoon's own file system, and `web.lua` runs `host.lua` there as on a computer. `listed.lua` finds files in a list, for it and for Luau.
  `bash tests/web.sh BUNDLE PART [apps/NAME]` opens the page in Chrome with a new empty profile (`$CHROME` says another one), and has a time limit of its own.
- **Before a commit: `bash tests/full.sh`.** It runs everything below and fails if one of them does.
- `clean` reads Tell's own code: lines up to 120 letters, functions up to 80 lines (what a file gives back is the file itself), no local that is never used, no four equal
  lines in a row in two places, no `^`, `math.sin` and the like or `math.random` outside `maths.lua`. It covers all of it but the tests of apps: those are tables of programs. `bash tests/one.sh tests/clean`
- `bash tests/same.sh FOLDER` compares two whole Tells, each with its own apps: does every program still become the same Lua, or get the same message, letter by letter? For work on the inside. It says on top how to
  keep a copy first, and how a list of what may differ works.
- `tests/work.lua` counts what a frame with 500 moving things costs, on Lua 5.4: at most 1,055,000 instructions, which is 4 ms. It says the same on a busy computer.
  `all.sh` runs it; by hand: `.luas/bin/lua5.4 tests/work.lua`. `lua apps/games/tests/speed.lua` gives the milliseconds of the same program.
- Tell's own suites: `word` (a 26th word needs its entry and its writer, no third place), `separate` (compiler and runtime apart, the facts the compiler gives, the trees it keeps), `units`, `run` (all a host can do, `reload` too), `language` (the 25 words; no app in the language, and no word of one in the compiler), `vocabulary` (each app's page and list, and what may change in one), `kit` (each field and kind, right and wrong; mistakes of who writes an app; clashes; the same slip in
  Tell's own and in an app's), `plain`
  (programs with only `print`), `differences` (what once differed between Luas), `time` (however a host cuts time, the same comes out; `every_way` in it does that for the suites of apps), `maths` (each such sum goes through `maths.lua`, patience by rounds), `names` (any name, any place), `own` (a thing's own value first), `mistakes` (told while
  it runs), `once` (an `if` that looks only once), `planted` (slips with their exact message; every line shown is put in and has to compile),
  `small` (224 small programs in `tests/small/`, results worked out by hand, never recorded), `rules` (every example of `RULES.md`, with two apps), `sound` (each step of a sound, worked out by hand, and each message), `sound_page` (every example of `SOUND.md`), `shake` (300 damaged programs, only compiled), `suggest` (the list while somebody types: the places in `places.lua`; each value that is typed is shown, compiles there and is within its limits; each name of each program here has to be in it where it stands; what stands behind each word and setting has to be of the right kind; rows are taken in real programs and the compiler has to take them; no error whatever is typed; how much work it is).
- Tools the apps' `tests.lua` use: `programs.lua` plays and compares, `check.lua` checks what a task asked, `slips.lua` counts
  spelling slips, with floors. A small program inside a suite stands in its `small` table, or Luau can't have it.
- `bash tests/typing.sh` (1 s, `all.sh` runs it) talks to `typing.lua` through a pipe, on four Luas. `lua tests/shown.lua APP FILE` is for the tests of an editor: are the rows it showed those of Tell?
- By hand: `lua tests/taken.lua [WHICH]` takes every row at every place of the programs with WHICH in their name, lets the compiler say what it thinks, and lists what is refused, with a reason where that is right (`RIGHT` in it). `suggest` does it with one row of many.
- `bash skill/make.sh check`: is each page of the skill what its source says now, does `SKILL.md` keep the limits of a skill, is each page there that it names, and does each program in it start? `all.sh` runs it.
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
- `skill/tests/`: can a Claude that has only the skill write, fix and explain programs, and bring a word? `results.md` says how it went. `bash skill/tests/round.sh ROUND TASK...` asks a new Claude for each task,
  `check.lua TASK FOLDER` plays what came, `judge.sh ROUND TASK...` asks a second judge what the answers say; `prove.lua` (30 s, asks nobody) shows that the checks notice what is wrong.
  All thirteen cost 17 calls to Claude and some three minutes, so asking is never part of `all.sh` or `full.sh`. After a change to the skill use a new round: nothing is written over.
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
- Look at what changed in `KIT.md`, `RULES.md`, each `vocabulary.txt` and the top of `player.lua` since then. Something gone or narrower: the first number. Anything else, new or mended: the second, and `kit` too if `app` or a
  description got something new. When the first goes up, the second begins at 0 again, but never `kit`.
- Raise it in `version.lua`, and `lua vocabulary.lua release APP` for each app that got something new.
- `bash skill/make.sh`, then `bash tests/full.sh`.
- Commit, and then `bash public.sh FOLDER` with a clone of the public repo as FOLDER. If it stops, take out what it names, commit and do it again. Then look through what changed there, run `bash tests/all.sh` in it, and only then commit it, give it
  the tag of its version and publish it.
No test notices by itself that a row of `KIT.md` went away together with what it is about, or that something there takes less than before. That is what the second step is for.

## Research behind it
- People agree on what a moment is in a "when" rule (76%) and not on what a lasting state is (37%). So Tell has `when` for the one and `while` for the other. Justin Huang and Maya Cakmak,
  "Supporting mental model accuracy in trigger-action programming", 2015, https://doi.org/10.1145/2750858.2805830
- `debug.sethook` can't stop a loop: code that LuaJIT has compiled ignores it (https://luajit.org/faq.html, about Ctrl-C). So the checks are in the loops that the compiler writes.
- Music: Lua runs on a control thread and sends events ahead with their time, never in the audio callback. The one exception is a sound (`every sample`) while it is tuned: its Lua takes no memory and has no loop without an end. What may take a while has no place there: Ross Bencina, "Real-time audio programming 101",
  http://www.rossbencina.com/code/real-time-audio-programming-101-time-waits-for-nothing
