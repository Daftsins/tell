# The window

A native Mac app, made with `swiftc` from the files here. No packages, nothing to install beside it: Lua, the fonts and Tell itself are inside.

    bash apps/window/mac/build.sh            makes .build/Tell.app (some 10 s)
    bash apps/window/mac/build.sh install    also puts it in ~/Applications. An open Tell keeps its text, quits and comes back
    bash apps/window/tests/window.sh         builds it and lets it try itself, 25 checks in some 65 s, and says where its pictures are

(from the top folder).

## Where a person's things are
- `~/Tell`: the programs, one `.tell` file each. It is made at the first start.
- `~/Library/Application Support/Tell`: `unsaved/` has what was typed and not saved, one file for each program (`.from`: what the program's file held when that text was begun); `state.json` the last program, the window's place, the page and the step.
- `--home FOLDER` uses FOLDER for all of that. The checks do, so they never touch anybody's own files.

## The files
- `main.swift`: start, quit, what stands in the menu. `Start.swift`: how such an app starts and ends, the Mac's own menu, `--icon`.
- `Window.swift`: where everything stands, who has the keys, saving, running, the `program` menu, the hint line.
- `Frame.swift`: the lines between the panes, the bar on top, the hint line, the frame around whoever has the keys.
- `Editor.swift`: the text, line numbers, moving lines in, mistakes and remarks under their line, and a line under the letters they are about. `follow` moves them along with their line. It knows the lines of the program that runs (`ran`), of what was last
  saved (`saved`) and of what was just handed to the player (`coming`), so what an old program tells after a wrong save still finds its line. Both windows use that.
- `Suggest.swift`: the words that fit while somebody types. `Words` is a second small process, `typing.lua` from the top of Tell, that stays open with the window and is told which
  file is typed in. `WordList` draws its rows, `Suggest` brings, narrows and closes the list. Which words fit, their order, and when the list comes by itself is Tell's answer: no word and no such rule stands here.
- `Tint.swift`: the colors of a program, in the editor and on the pages. Tell's 25 words, and the words, values and settings of the library and the window (`move`, `red`, `size`), come from `vocabulary.lua colors window` when it is built. They are only drawn (temporary attributes), so undo and
  saving know nothing of them. A color for each kind, while the rest of the window has one (the owner, 2026-12-24).
- `Files.swift`: programs, unsaved text, state. Nothing is ever written over that has that name already: if something else changed the file since the
  text was begun, saving puts that version beside it (`moon 2`). Text that can't be kept stays in the window, and no other program opens over it.
- `Run.swift`: `Lua`, a script of Tell as a process, lines in and answers out, for the two that need one. `Run`, a program as a process of its own, lines in and lines out, with the words of any app. What they say stands on top of `player.lua` at the top of Tell.
- `Picture.swift`: the lines of the window's words as events and a picture. What they are stands in `../words.lua`.
- `Stage.swift`: the screen, keys and mouse, what is printed, the box for an answer.
- `Pages.swift`: the pages. It reads `CARD.md`, `RULES.md`, both `WORDS.md`, `EXAMPLES.md` (below the library's `WORDS.md`, in one tab) and `FIRST.md` and draws only what those use.
- `Style.swift`: every color and size, and the controls. `product` is Tell's own color, one line to change.
- `Check.swift`: what the app does by itself for `window.sh`. A new check also goes in the list of names there.
- `shell/`, the small window for examples, compiles `Style`, `Tint`, `Editor`, `Suggest`, `Run`, `Picture`, `Stage`, `Files`, `Frame` and `Start` from here. So nothing in those knows this window: what does stands in `Window`, `Pages`, `Check` and `main`.
- `fonts/` with their licences, `LUA-LICENSE.txt`, `Info.plist`.

## A save, and from the beginning
- cmd-S sends `go-on` if a program runs: process, picture and printed lines stay, and `replace` (replace.lua) lets go on what wasn't changed.
- **A save never ends a program, only starting over does.** One that calculates reads nothing meanwhile, so the save waits (`waits`), and several are one: the player reads the file when it gets there (`Run.hand`). After `Run.late` the strip says `still busy`, and the hint that the save waits.
  Only a program whose first answer is still to come is begun anew by a save: nothing was reached in it.
- cmd-R and `start over` begin a new process with what the file holds, and save nothing. The examples' window sends `start-over` instead: what plays stays open. Only if no answer comes within `Run.late` there is a new process there too.
- A wrong save: only if nothing ran before it does the run end. Else the strip and the hint say that the last good one goes on.
- A remark is quieter than a mistake: a frame and a thin line in `dim`, nothing red, and it scrolls nothing, takes no keys and says nothing in the strip or the hint. A mistake or a problem on its line goes before it, and it comes back when that goes. It goes with the program that told it, so after a wrong save it stays.
- What one step tells comes and goes at once (`hold`, `letGo`), and room that comes or goes above what one sees moves nothing there.
- `marks` counts bytes of the file, and the text here may be another one (no mark at its beginning, other line ends, an old file with one byte for each letter). So the letters are looked up in the file's own line, and if that isn't what stands here, there is no line under them.

## The list of words
- It comes by itself while typing, or with ctrl-space or option-escape (Edit, Show Words). On some Macs ctrl-space changes the keyboard's language; then option-escape is left.
- Open: tab or a click takes a row, up and down choose, escape closes it until the next word. Return is never taken. Closed: all keys do what they always did.
- It lies under the line somebody types in, or above it if there is no room for a whole list. That goes by the height of a full one, so it doesn't jump while it gets shorter.
- With more rows than one sees the hint line begins with the place, `1 of 18.`, and a thin bar at the right edge shows which part is seen (`PlaceBar`). The Mac's own bar is off there: it comes and goes by itself.
- The name has the color it has in a program. A value to type, like `2s`, also has a line under it.
- Nobody waits for the process. One question is on its way, only the newest waits, an answer to an older text is dropped, and until the new one is there the rows are narrowed by what
  was typed. If it ends, the next letter begins it again; after three ends without an answer it stays off until the window opens again.
- A letter counts as typed if it comes through `insertText` of `Editor.swift` alone. What the editor writes itself, and what is pasted, goes through `put`.
- The checks write what was shown to `shown.txt`, and `tests/shown.lua` compares it with Tell's own answer.

## Good to know
- A window in the background gets no first click and isn't the one the Mac's menu acts on, so `Check.swift` gives clicks to the view that lies there and undo to whoever has the keys. All else goes the way a person's keys go.
- The Mac closes a step of undo only when the app takes an event from its queue (`turn` in `Check.swift`).
- On a Czech keyboard a digit needs shift. In a game `key 1` works without it: the key counts under both names.
- The room under a line comes from `paragraphSpacing`; under the last line from the height of the view.
