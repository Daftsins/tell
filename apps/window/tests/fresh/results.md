# How a Claude did that had only the two pages

Two new Claudes got `CARD.md`, `WORDS.md` and eight tasks each, wrote once, couldn't run anything and heard nothing back.

Round 1: 15 of 16 worked the first time (13 of 16 before two checks of ours were put right, see below)

| task | asked for | came out | |
|---|---|---|---|
| 1 | two questions, one line | `Hello Tom from York!` | right |
| 2 | count a, e, i, o, u | `Vowels: 5`, `Vowels: 7` | right |
| 3 | prices until 0, two decimals | `Total: 6.75`, `Total: 7.50` | right |
| 4 | is it a good password | `Too short`, `Add a digit`, `Good password` | right |
| 5 | a square that can't leave the screen | never outside, `You made it!` at the right edge | right |
| 6 | cross between three red squares | back at the start when touched, `Safe!` at the top | right |
| 7 | how fast do you press | green after 2 to 5 s, the right number of ms, `Too early!` | right |
| 8 | a prize under one of three squares | one green, two red, a new prize with R | right, check put right |
| 9 | leap year | 2024 and 2000 yes, 2023 and 1900 no | right |
| 10 | a room | `Area: 20`, `Around: 18` | right |
| 11 | five names in order | in order, also `Tim` before `Tom` | right |
| 12 | what a trip costs, two decimals | `Fuel cost: 30.00`, `11.88` | right |
| 13 | a circle that grows and shrinks | `POP!` at a radius of 200 | right |
| 14 | press the letter you see | new letters, after 20 s `Time is up. Score: 6` | right |
| 15 | nine squares to switch on | all nine squares on top of each other in the middle | MISS |
| 16 | land softly | `Crash` without a key, `Good landing` with care | right, check put right |

`round1/judged.txt` has our verdict and the second judge's for every fact. They differ in one place, fact 3 of task 15, which was a miss either way.

## The miss, and what changed

Task 15. Written: `repeat 9` with `make cell` under it, and in `cell` the lines `x = 290 + col * 110` and `y = 190 + row * 110`. Expected: each cell
stands where its own lines put it. That is right to expect. `make` gave a new thing its maker's place after the thing's own lines had
run, so whatever they said about `x` and `y` was lost, without a word. The line meant to prevent it asked for `Placed`, which nothing ever set.
Now `make` gives the place first, and then the lines run (`apps/games/words.lua`). `make coin anywhere` still counts more than the coin's own `x`. Three
checks in `apps/games/tests.lua` failed before and pass now. `WORDS.md` and the games' card say it. Played again, the program does all its
task asked; it still counts as a miss.
All three old shooters (`a`, `b`, `c/2_shooter`) had it too: their enemies came in the middle of the screen and not at the top.

## Checks of ours that were wrong

Both were put right in `check.lua` for whatever program is judged. The facts as put right are in `facts-put-right.txt`; `tasks.md` is as it was fixed.
- Task 8, fact 4: over three runs the prize has to move. Lua 5.4 rolls 2 and then 2 for `random 1 3` with each of the seeds 1, 2 and 3, also without Tell. So it can't be seen with those three. Now it plays six seeds.
- Task 16, fact 1: it starts at y 50. The first picture is taken after a frame, when it has already fallen 0.15, and the check allowed 0.1. Now it allows those 0.15.

## Roundabout ways in programs that worked

Nothing was changed for these. They are for the plain library, which has rounding and texts.
- Two decimals (3 and 12, two writers): whole and cents apart, and a 0 put before the cents, 7 lines each time.
- Which text comes first (11): 26 letters in a list and two taught words, 35 lines. `"Ann" < "Bob"` is told as a mistake.
- An answer as a text (2 and 4): `"{answer}"`, because an answer of only digits is a number, and a number has no `letters`. With it `12345678` is a `Good password`; without it a message comes.
- Any key (14): 26 times `when key a`. `when key (letter)` worked with `"k"` and never with `"K"`; now capitals don't matter there.
- How long something took (7): a hidden thing that moves 1 a millisecond.
