# Tell

**Tell is meant to be one of the easiest programming languages there is.** 25 words, five ideas, one layout rule. You can read all of it on [one page](CARD.md).

This is a whole game. The cat walks while you hold the arrow key, and catches coins:

```
score = 0
show "score {score}"

cat
  color = orange
  while key right
    move right 5

coin
  x = 600
  when touches cat
    score += 1
    x = random 50 750
```

## The five ideas

1. **Do.** `jump` does it.
2. **Remember.** `score = 0` keeps a value.
3. **React.** `when` something happens, `while` something is so, `if` something is so right now.
4. **Again.** `repeat 4`, `every 2s`, `each coin`.
5. **Teach.** `teach dance` makes a new word, and from then on `dance` is one.

The layout rule: lines moved in belong to the line above them.

## Why it is easy

- **It is small.** 25 words, and they stay 25. All else are the words of the app you are in, like `jump` in a game.
- **It says what is wrong.** In plain words, on the right line, and nearly always with what to write instead:

      line 2: There is no `orang` here. Did you mean `orange`?

- **It shows what there is.** While you type, the words that fit there come by themselves, each with what it does and an example.
- **It reads as it runs.** `when touches cat` means just that. No brackets around everything, no semicolons, nothing to set up.
- **It changes while it runs.** Save, and the new program is there. Save a mistake, and the old one goes on. Save while it is busy, and the new one waits for its turn.
- **It fits into other things.** Tell knows nothing about games or music. An app brings those words, and they work like Tell's own. It becomes Lua, so it runs wherever Lua does, also in a web browser. And whoever runs a program can exchange it in the middle: what nobody changed goes on, and the score stays.

## Try it

On a Mac with Apple's chip. It needs Xcode's tools (`xcode-select --install`):

    bash install.sh

That puts Tell into `~/Applications`: a window where you write a program and see it run, with nine small steps to your first game. Beside it are seven examples to open and change: `quiz` asks questions, `chimes` rings bells and marks a wrong letter, `takes` has buttons, `catch` is a game, `scene` is a room where each thing has a card with values of its own, `echoes` makes a sound of parts, and in `sound` you write one yourself.

Or in a terminal, with any Lua (`brew install lua`):

    ./tell hello.tell            runs it
    ./tell check hello.tell      looks for mistakes, runs nothing
    ./tell build hello.tell      makes one Lua file of it that needs nothing else
    ./tell sound warm.tell       makes warm.h of it, the C++ of a sound for a plugin

## Read

- [The card](CARD.md): all of Tell on one page
- [The first 10 minutes](apps/window/FIRST.md): from nothing to a small game
- [The rules](RULES.md): the five ideas are what you can do, and these seven rules are how Tell does it. Each has examples
- [Sounds](SOUND.md): an echo or a filter, worked out sample by sample. You tune it as Tell, and it becomes C++ with nothing of Tell in it
- [A plugin](plugin/README.md): an echo for your DAW whose sound is written in Tell. You change it while your music plays, and what you ship is C++
- [The library](apps/library/EXAMPLES.md): words for numbers, lists, texts, dates and files
- [Your own words](KIT.md): bring Tell into your app
- [A skill for Claude](skill/tell/SKILL.md): so Claude can write, fix and explain Tell. Copy or link `skill/tell` into `~/.claude/skills/`
- [How it works inside](NOTES.md)

## Good to know

- This is Tell 1.3, and programs do what they did. New in it: a game made with Tell can be saved and goes on another day, one thing can stand still while the rest goes on, and four bars stay four bars when the tempo changes. [What is new, for whoever has an app](NOTES.md#from-12-to-13-for-whoever-has-a-host-or-an-app).
- As long as the first number stays, what works goes on working: [the promise](KIT.md#what-tell-promises-you).
- To run the tests you need a Mac with Chrome. `brew install lua luajit` and `bash tests/get-luas.sh` get the Luas, and `bash tests/all.sh` runs every check in some two and a half minutes.

## Licence

[MIT](LICENSE). Whoever shares Tell, or something with Tell in it, passes that notice on. `tell build` puts it into the program by itself. The window also has Lua and two fonts in it, with their own licences beside them.
