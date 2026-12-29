---
name: tell
description: Writes, fixes and explains programs in Tell, a small language with 25 words of its own, where each app brings the rest. Also brings Tell a new word, and puts Tell inside somebody's own program. Use it for any `.tell` file, for a program or a message of Tell's, for a game, quiz, song, window with buttons or sound made with Tell, for a new word, value or setting in a `words.lua`, and for running Tell inside a game, tool or plugin. Tell looks like other languages and isn't one of them, so use this even when a program seems easy to read.
---

# Tell

Tell is a small language: 25 words of its own, and an app brings all others, for a game, a sound or a window. It looks like Python or Lua and is neither, so write and explain nothing from memory.

## Read first

1. `pages/CARD.md`, all of it, each time.
2. The words of the app the program is for: `pages/apps/NAME.md`. On top it says which apps' words it also has, and which it leaves out. Read those pages too, and theirs, to the end of the chain.
3. If anything is on the screen of `window` or `catch`: `pages/WINDOW.md`. If it is music: `pages/PATTERNS.md`, for what stands in the quotes behind `play` and `loop`. If it has a line `every sample`: `pages/SOUND.md`, for there only a few words and lines are possible.

Which app is it? Look at the folder the program is in, at a `words.lua` near it, and at the words it uses: search `pages/apps/` for them. If it stays open, ask. A program that says nothing about an app and needs none is for `library`.

An app that has no page here: read the `REFERENCE.md` in its folder. If there is none, `lua vocabulary.lua page NAME` in Tell's folder writes it.

## Where the rest is

| You want to know | Page |
|---|---|
| what exactly happens, and when | `pages/RULES.md`: read the seven main rules on top, then look the rule up in the part below that main rule. The exceptions are a list at the end |
| what a program with `every sample` may have: an echo, a filter, a sound for a plugin | `pages/SOUND.md` |
| what a word of the library does, with an example | `pages/EXAMPLES.md` |
| how a whole program of an app looks | `pages/apps/NAME.tell`, for the apps that have one |
| how to bring your own words, and how Tell runs inside something | `pages/KIT.md`: "Build one" from top to bottom, then only the parts you need |

Where a page and this file differ, the page is right.

## Write

- Use only words that stand on those pages, with the values they take there.
- Make what is asked and nothing more.
- At the end go through it line by line, as Tell would. When does this line run? If the value changes later, does anything look again?

## A sound in a plugin

`plugin/README.md` in Tell's folder leads from the example to a plugin of one's own, and to its release. Follow it.

- The person tunes the file by ear while you work on the rest. Read it anew before each change.
- A line they changed is theirs. Say what you want to change in it and why, and wait for their yes. In a project with GSDF, `gsdf tune` lists these lines.
- `src/settings.txt` is never sorted or changed by hand. Saved projects find their knobs by it.
- Only the person can say that it sounds right. Before that there is no release.

## Fix

1. Play the program in your head, and find the first line where it goes another way than the person wants.
2. Look the rule up.
3. Change that. Leave the rest as the person wrote it, with its notes and names.
4. Say in plain words what was wrong, and why the change mends it.
5. Look for the same fault in the rest of the program.

## Explain

Write for somebody who may never have programmed.

- First what the program does as a whole. Then what happens, in the order in which it happens, with the person's own names for things.
- Say when each `when` and `while` acts.
- For "what happens if", play it through, with times.
- Say nothing that you haven't looked up.

## Check it

This needs Tell's folder: the one with `run.lua`, `tell.lua` and `apps/` in it. Type there:

    lua run.lua FILE 5 --app NAME

It plays the program for 5 seconds without a window, and says what happens and what is wrong. A mistake or a problem has its line behind a `!`, and the command ends with 1. A remark has a `?`: that line runs, and it isn't a mistake. Read it, and mend the line if it was a slip. If it was meant so, leave it.

- No `lua`? Try `.luas/bin/lua5.4` or `luajit`.
- `--answers "12|Bob"` answers questions. `--keys "right@0.5-2,space@1"` holds and presses keys, and `--clicks "400,300@1"` clicks, each at its seconds. An app takes only those it has a use for.
- For any other event, like a button of `takes`, and to see all that an app tells, use `player.lua`: see "A host in another language" in `pages/KIT.md`. The events of an app are the `app.event`s in its `words.lua`.
- `./tell check FILE` is only for programs of `library` and `window`. It calls the words of other apps mistakes.

If you can't run it, say so. Never say that you checked it when you didn't.

## Bring Tell a word, or bring Tell into an app

Follow `pages/KIT.md`. It needs Tell's folder too.

For Tell inside a game, a tool or a plugin, "Build one" has it all in steps 5 and 6: `start` for the first program, and `replace` when somebody changed it, so the rest goes on. `reload` begins all of it anew. An app has to say `goes_on = true`, or `replace` does that too: read "An app that keeps something" before. Hear `problem` and `remark` apart. For a program that isn't written in Lua: "A host in another language". For a beat whose tempo changes: "When its length changes". For lines that an event does later: "Lines that you do later". For a pause of one thing: "One that stands still". For a game that is saved, or has rooms: "Saving a program". It also says what a program must not do in its first lines, for they are done again with each load.

For a new word in an app that is there:

1. Read its `words.lua`, and do it as its other words do.
2. Use the word in a program and play that.
3. Add a check to its `tests.lua`, and run it: `lua tests/host.lua main apps/NAME`.
4. `lua vocabulary.lua release NAME`, then `lua vocabulary.lua page NAME`. If `skill/make.sh` is there, `bash skill/make.sh` too.
