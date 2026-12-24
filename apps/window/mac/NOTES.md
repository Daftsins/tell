# The window

A native Mac app, made with `swiftc` from the files here. No packages, nothing to install beside it: Lua, the fonts and Tell itself are inside.

    bash apps/window/mac/build.sh            makes .build/Tell.app (some 10 s)
    bash apps/window/mac/build.sh install    also puts it in ~/Applications. An open Tell keeps its text, quits and comes back
    bash apps/window/tests/window.sh         builds it and lets it try itself, 14 checks in under a minute, and says where its pictures are

(from the top folder).

## Where a person's things are
- `~/Tell`: the programs, one `.tell` file each. It is made at the first start.
- `~/Library/Application Support/Tell`: `unsaved/` has what was typed and not saved, one file for each program (`.from`: what the program's file held when that text was begun); `state.json` the last program, the window's place, the page and the step.
- `--home FOLDER` uses FOLDER for all of that. The checks do, so they never touch anybody's own files.

## The files
- `main.swift`: start, quit, what stands in the menu. `Start.swift`: how such an app starts and ends, the Mac's own menu, `--icon`.
- `Window.swift`: where everything stands, who has the keys, saving, running, the `program` menu, the hint line.
- `Frame.swift`: the lines between the panes, the bar on top, the hint line, the frame around whoever has the keys.
- `Editor.swift`: the text, line numbers, moving lines in, mistakes under their line. `follow` moves them along with their line.
- `Tint.swift`: the colors of a program, in the editor and on the pages. Tell's 25 words, and the words, values and settings of the library and the window (`move`, `red`, `size`), come from `vocabulary.lua colors window` when it is built. They are only drawn (temporary attributes), so undo and
  saving know nothing of them. A color for each kind, while the rest of the window has one (the owner, 2026-12-24).
- `Files.swift`: programs, unsaved text, state. Nothing is ever written over that has that name already: if something else changed the file since the
  text was begun, saving puts that version beside it (`moon 2`). Text that can't be kept stays in the window, and no other program opens over it.
- `Run.swift`: a program as a process of its own, lines in and lines out, with the words of any app. What they say stands on top of `player.lua` at the top of Tell.
- `Picture.swift`: the lines of the window's words as events and a picture. What they are stands in `../words.lua`.
- `Stage.swift`: the screen, keys and mouse, what is printed, the box for an answer.
- `Pages.swift`: the pages. It reads `CARD.md`, `RULES.md`, both `WORDS.md`, `EXAMPLES.md` (below the library's `WORDS.md`, in one tab) and `FIRST.md` and draws only what those use.
- `Style.swift`: every color and size, and the controls. `product` is Tell's own color, one line to change.
- `Check.swift`: what the app does by itself for `window.sh`. A new check also goes in the list of names there.
- `shell/`, the small window for examples, compiles `Style`, `Tint`, `Editor`, `Run`, `Picture`, `Stage`, `Files`, `Frame` and `Start` from here. So nothing in those knows this window: what does stands in `Window`, `Pages`, `Check` and `main`.
- `fonts/` with their licences, `LUA-LICENSE.txt`, `Info.plist`.

## Good to know
- A window in the background gets no first click and isn't the one the Mac's menu acts on, so `Check.swift` gives clicks to the view that lies there and undo to whoever has the keys. All else goes the way a person's keys go.
- The Mac closes a step of undo only when the app takes an event from its queue (`turn` in `Check.swift`).
- On a Czech keyboard a digit needs shift. In a game `key 1` works without it: the key counts under both names.
- The room under a line comes from `paragraphSpacing`; under the last line from the height of the view.
