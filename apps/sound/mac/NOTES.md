# The window of `sound`

The program at the left, its knobs at the right. It is for tuning: what is shipped is the C++ of the same sound (`compiler/sound/`), and nothing of this folder is in it.

    bash apps/sound/tests/live.sh       what plays the sound, without a window and without speakers (some 60 s)
    bash shell/tests/shell.sh sound     builds the app and lets it try itself, and says where its pictures are

(from the top folder).

## How a save gets to the ear
1. The window around it (`shell/`) saves and lets Tell read the program. A mistake stops here: it is told on its line, and the sound that plays knows nothing of it.
2. The app tells the Lua of the sound and its knobs, as lines (on top of `../words.lua`). `View.swift` gives them to `live_load`.
3. `live.cpp` makes a new Lua of its own with only the four sums that the text needs, lets it play for a second into nothing, and sets it back to its beginning. That is done on the main thread: for the dearest program of `../programs` it takes a quarter of a second, for the others hardly anything.
4. The audio thread takes it at the beginning of its next block, and both cross for 20 ms. The old one is freed by `live_tidy`, on the main thread.

## The files
- `live.h`, `live.cpp`: plays the Lua of a sound. It knows no Tell and no Mac, so that a plugin can use it too: see below. `rules.h`: its fade, its limit and its patience, so the tests can hear it without them.
- `swap.h`: one thing exchanged for another while it plays, without a lock. The sounds and what goes through them both use it.
- `core.h`, `core.cpp`: what goes through the program (notes, a drum, one's own file), round and round. `View.swift` reads the file.
- `../../../shell/Output.mm`: the Mac's output, the same one that `echoes` has.
- `../tests/parts/warm.h`: a C++ part for `live.sh`. No program of the window has one.
- `needs-lua`: an empty file. It tells `shell/build.sh` to put Lua in, the one that `tests/get-luas.sh` keeps in `.luas/lua5.4`.
- `View.swift`: what one sees, and at its end what it tries by itself.

## Inside a plugin
Driven as `live.h` says at its end, it gives the bits of the C++ from the first sample on. What differs from the window:
- **The values come on the audio thread**, all of them before each block (`live_values`). The knob whose value is another than last time is turned at this very sample, as a plugin turns the C++. In the block after `live_begin` or `live_reset` all of them are there at once (`snap`), so nothing glides from the first values of the program to those of the project. A sound that was loaded meanwhile stands where the values are, too.
- **It begins at once** (`live_begin`), with no fade: the C++ has none. A sound that was loaded while the DAW stood still is there from the first sample on after a `live_reset`, without crossing: nothing sounds on that it could cross with.
- What drives it there is `plugin/tune.cpp`.
- **Nothing is cut**, with an infinite `most`. What isn't a number is still 0.
- **A bounce may take its time**: `live_patient`.
- While it rests its sounds belong to the thread that asks for things. Then `live_values` and `live_reset` only write down what they were told, and it is done when it plays.
- **A word made of C++** (`KIT.md`) is called from the made Lua, through `LivePart`. Each side and each place has one of its own, made and freed with the Lua it belongs to. `next` and `reset` are `ON_AUDIO`, so the compiler refuses there what could wait. The host's file with the parts needs `-ffp-contract=off`, like the C++ that is shipped.

## Good to know
- **Nothing takes memory on the audio thread.** The collector is off, and the made Lua only writes into lists that are there. Two things in Lua itself did take some, and are taken care of: it keeps a note for each call inside another, at the first one that is so deep
  (`DEEP` in `live.cpp`), and a Lua built without `LUA_USE_POSIX` asks the system at each `pcall`. No LuaJIT: it takes memory for its machine code as it goes.
- The compiler refuses whatever could wait there, but it can't see into Lua. So there is one place in `live.cpp` where it doesn't look, and `live.sh` counts instead.
- The bits are those of `../tests/render.lua` as long as nothing fades and nothing is beyond 1.
- A knob that was turned stays where it is after a save, if its name and kind are the same. One that nobody turned gets the start the program says now. What a memory holds begins empty.
- Nothing beyond 1 comes out: it is cut there. If three blocks in a row take longer than they last, the sound fades out and says so. `play` or the next save tries again.
- The notes and the drum are made up here, and nobody has tuned them by ear yet.
- A file of one's own is read up to its tenth minute. Its two ends fade for 20 ms, so nothing clicks where it goes round.
