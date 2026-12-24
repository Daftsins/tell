# The library
These words, and `print` and `ask`, are in every Tell program, with a window or without. A word that gives a value stands among other things in brackets: `print (sorted bag)`.
## Lists
- `sorted bag` puts it in order, `sorted bag "age"` by what each one has there, `reversed bag` turns it round, `shuffled bag` mixes it.
- `piece bag 2 4` is from the second to the fourth, `position bag "key"` is where that stands. `inserted bag 2 "key"` and `removed bag 2` give the list with one more or one less.
- `sum bag` adds it up, `smallest bag` and `biggest bag` pick one, `random bag` picks any.
- `numbers 1 10` is a list from 1 to 10. So `each (numbers 1 10) n` counts.
- Values by a name, with `price = nothing` first: `price."apple" = 5`, `price.(fruit)`, `price.names`, `price has "fig"`, `price -= "fig"`. `count.(fruit) += 1` counts from 0.
## Texts
- `upper name` and `lower name` make all letters big or small. `trimmed name` takes the spaces off both ends.
- `replaced name "a" "o"` puts one text in the place of another, everywhere in it.
- `piece "hello" 2 4` is `"ell"`, `position "hello" "l"` is 3 (or `nothing`), `repeated "ab" 3` is `"ababab"`. `code "a"` is 97 and `letter 97` is `"a"`.
- `filled 5 2` is `"05"`, for a time like 2:05. A text gets spaces after it.
- `matches "a1 b22" "%d+"` finds all that look like a pattern of Lua, here the numbers.
- `split "a,b,c" ","` makes a list of it, and `joined bag ", "` makes a text of a list.
## Numbers
- `random 1 6`, `rounded 2.7`, `rounded 2.7 down`, `rounded 2.1 up`, `rounded 2.718 2` with 2 digits, `remainder 7 3`.
- `root 9` is 3, `log 8 2` is 3 because `2 ^ 3` is 8. `sin 90` and `cos 90` count in degrees: a whole turn is 360. `tan` too, and `angle 3 4` is the way to a point 3 to the right and 4 down. `positive -5` is 5.
- `tobase 255 16` is `"ff"`, `frombase "ff" 16` is 255. Bit by bit: `bitand 6 3`, `bitor`, `bitxor`, `shifted 1 4`. `bytes text` and `frombytes bag` are for files that aren't text.
## Time
- `date` is today, like `"2026-12-24"`. `date 7` is a week later, and so is `date "2026-12-24" 7` from that day.
- `days "2026-12-24"` is how many days until then. With two dates it is how many from the first to the second.
- `clock.hour` `clock.minute` `clock.second` `clock.day` `clock.month` `clock.year` `clock.weekday` are now. `clock.passed` is how many seconds the program has run, `deltatime` or `dt` how long one step takes.
## Keep things
- `save "score" score` keeps any value or list in a file, and `load "score"` gives it back, also tomorrow. Before the first time it is `nothing`, or what you say: `load "score" 0`.
- `read "notes.txt"` gives the text of a file, or `nothing`. `write "notes.txt" text` makes it new, `append "notes.txt" text` adds a line. `delete`, and `rename "a.txt" "b.txt"`.
- Files are in the folder of the program.
## When something goes wrong
- `try` does the lines under it, and if one can't be done, those under its `else`, where `it` says why. `fail "no such player"` makes something go wrong.
## More than one program
- `use "tools"` at the left edge brings the words of the program `tools`, from the same folder.
- `run "hop"` does a word you taught by its name, so the name can come from a list. `x = run "double" 5` gives its value back.
## A whole program
    bag = load "shopping"
    each bag
      print it
    repeat
      item = ask "What do you need?"
      if item is ""
        stop
      bag += item
      save "shopping" bag
