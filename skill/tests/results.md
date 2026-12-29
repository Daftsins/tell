# 10 of 13 were right the first time: fresh Claudes that had only the skill

Thirteen new Claudes got a copy of `skill/tell` and one task each (`tasks.md`), in an empty folder. They could read and write there, couldn't run
anything, and heard nothing back. Tasks, facts and checks were fixed before the first one was asked (`fixed.txt`). `asked.txt` has each call.

| task | asked for | came out | | pages it read, besides `CARD.md` |
|---|---|---|---|---|
| 1 | write a quiz with five sums | doesn't start: line 6, `right given (a * b)` stands alone, and `right` is a value | MISS | quiz, library, RULES, `quiz.tell` |
| 2 | write a timer for a break | 1:30 down to 0:01, gray meanwhile, then `back to work`, twice | right | takes, library, RULES, `takes.tell` |
| 3 | write a game: dodge the stones | on the screen, each stone counted once, `hit` | right | catch, WINDOW, window, games, keys, library, RULES, `catch.tell` |
| 4 | write strings, drive, echo | 200 and 400 ms by turns, the drive out at 10 s | right | echoes, library, RULES, `echoes.tell` |
| 5 | mend: three right in a row | `else` with `row = 0`, and says why | right | quiz, library, `quiz.tell` |
| 6 | mend: how many takes are left | the sum in the `show` line, and says why | right | takes, library, `takes.tell` |
| 7 | mend: lives that race down | `when` for `while`, and says why | right | catch, WINDOW, window, games, keys, library, RULES, `catch.tell` |
| 8 | mend: a sound that comes in late | `connect` above the `repeat`, and says why | right | echoes, RULES, `echoes.tell` |
| 9 | explain a word trainer | all five facts, but says that the program never tells whether an answer was right. It does, each time | MISS | quiz, library, RULES |
| 10 | explain a stopwatch | all five facts, nothing wrong | right | takes, library, RULES, `takes.tell` |
| 11 | explain falling drops | all five facts, nothing wrong | right | catch, WINDOW, RULES |
| 12 | explain an echo that rings longer | all five facts, nothing wrong | right | echoes, library, RULES, `echoes.tell` |
| 13 | a new word, `drift` | right speed, right messages, all checks pass, but a square is gone past the edge for 7 steps before it comes back, and one is allowed (fact 2) | MISS | KIT, WINDOW, window, games, library, RULES |

All thirteen opened the skill by themselves. What the answers to 5 to 12 say was read by us first (`round1/ours.txt`) and then by a second judge
(`round1/NN/judged.txt`). The two agree on every fact and on what is wrong in 9.

## Round 2: the three misses, asked again

Each went to another new Claude, with the same words. The tasks and checks are as they were fixed; only the skill changed.

| task | came out | |
|---|---|---|
| 1 | `correct = right given (a * b)`: all four facts | right |
| 9 | all five facts, and it says what is printed after each answer. Both judges: nothing wrong | right |
| 13 | all six facts. It asks which shape the thing has (`me.shape.name`) and works out its left edge from that | right |

With that each of the thirteen was done right by a new Claude. It took 21 calls: 16 answers and 5 for the second judge. Each of them gave an answer.

## Round 3 and 4: for Tell 1.2

`RULES.md` and `KIT.md` were written anew for 1.2, and Tell got remarks, `replace` and the letters of a mistake. So a new task came, 14: an app of one's own, and a host that changes a program while it runs.
Its facts and checks were fixed before anybody was asked (`fixed.txt`). Beside it three of the old tasks were asked again, those that go through the pages that changed most. 8 calls: 6 answers and 2 for the second judge.

| round | task | came out | |
|---|---|---|---|
| 3 | 14 an app with flags, and its host | all seven facts at the first try. It keeps the flags in a `memory()`, and takes them down at `anew` and at `gone` | right |
| 3 | 1 write a quiz with five sums | all four facts, `correct = right given (a * b)` | right |
| 3 | 9 explain a word trainer | all five facts, but it says that the program stops with a mistake if somebody types `5`. It prints `No, it's house.` and goes on. The second judge saw nothing wrong, for he only gets one play | MISS |
| 3 | 13 a new word, `drift` | all six facts, also for a circle | right |
| 4 | 9 | all five facts, nothing wrong. Both judges | right |
| 4 | 14 | all seven facts, and what its answer says will come out does come out | right |

So task 14 was right the first time, and it was asked again only because `KIT.md` had changed. It read `CARD.md`, `KIT.md`, `RULES.md`, the pages of the library and of `chimes`, and nothing told it which of them.

**Task 9, round 3.** The page of `quiz` says that `right` wants two texts, and `RULES.md` that a number and a text are never the same. But where a word wants a text, a number counts as its text. Only `KIT.md` said so, for people who make a word. Now each page of an app says it above its words if one of them wants a text
(`kit/page.lua`): `quiz`, `chimes`, `library`, `games`, `music`. A check in `tests/vocabulary.lua` wants it there, and not where it isn't so.

**Task 14, round 3: no miss, but it stumbled.** Its answer says that `knots = 8` gets a remark, since nobody uses it. No remark came. `KIT.md` said "Here is a name that nobody uses", and left out that only one that looks like another name gets a remark. Now it says so. In round 4 the host had `mast1` and `mast2`, and the remark came.

**Found while the task was made.** The app `signs` in `KIT.md` forgot what a thing had hung up when its lines began anew, but not when the thing was gone from the program. The page has it now, with a program that shows it. `echoes` had the same fault: a `connect` of a thing that was no longer there went on sounding. Both were mended before round 3.
The right answer to 13 was made anew from the words of `catch` as they are now: with the old ones `catch` failed its own checks for `replace`. Its facts are the same.

## Round 5: for Tell 1.3

The parts of `KIT.md` stand in another order, and it has new ones: a thing that stands still, saving, going from room to room, units that go along. So a new task came, 15: a garden whose flowers can sleep one by one, and that is saved and goes on another day.
Its facts and checks were fixed before anybody was asked (`fixed.txt`), and `prove.lua` has 20 wrong gardens, each noticed at its fact. 13 and 14 were asked again, for they go through `KIT.md`. 3 calls, 3 answers.

| task | came out | |
|---|---|---|
| 13 a new word, `drift` | all six facts, also for a circle | right |
| 14 an app with flags, and its host | all seven facts, and the table in its answer, flag by flag, is what comes out | right |
| 15 a garden that sleeps, is saved and goes on | all seven facts, and the heights in its answer are what comes out | right |

There was no miss, so nothing was mended and nobody was asked twice.

**Task 15, what it did by itself.** It read all of `KIT.md`, and followed "One that stands still" and "Saving a program": it holds a flower only after its first lines, gives each value by itself, and says in its answer that `grow 2` above the first `wait` would be done again with each load.
In one thing it goes another way than the page: when the lines of a flower that sleeps are changed, it lets the flower do its new first lines, and then it sleeps on. So a new `height` counts at once. The page says how it is without that: the new lines begin when the flower wakes up. The task left it open.

**Task 13, not a miss.** It says that a part which sticks out at the side may still be seen when the thing jumps back. That is so, and nobody asked for it.

## Round 6: the same pages, after the last mending for 1.3

`KIT.md` changed in what 13 and 15 go through: a pause, a save, names in a save. So both were asked again, with the same words and the same checks (`fixed.txt`). 2 calls, 2 answers.

| task | came out | |
|---|---|---|
| 13 a new word, `drift` | all six facts, also for a circle | right |
| 15 a garden that sleeps, is saved and goes on | all seven facts, and the heights in its answer are what comes out | right |

## The misses of round 1, each with its cause and what was mended

**Task 1.** Written: `right given (a * b)` on a line of its own. `right` prints something, but it also gives yes or no, and Tell takes no line that does
nothing with what a word gives. The pages of the apps never said so: only `KIT.md` did, for people who bring a word. The example on the page, `right "a" "A"`,
even looks like a whole line. All words that give something had this, in all apps. Now each such page says it above its words (`kit/page.lua`), and a check
in `tests/vocabulary.lua` that failed before wants it there. Right afterwards: round 2.

**Task 9.** Said: "It doesn't tell you whether an answer was right". The page said of `right` that it "says whether it is right", and that it gives yes or no. That can be read
as one and the same thing. Now the help says what is printed (`apps/quiz/words.lua`). Tell's own behavior is as it was. Right afterwards: round 2.

**Task 13.** Written: back at the left once `x` is more than half a width past the edge, one sum for squares and circles. `x` is the left edge of a square and the middle of
a circle, so a square is out of sight for 7 steps before it moves. Its note says that it knew this. `KIT.md` said nowhere how a word finds out which shape a thing has:
not that `me` has the settings, and not that a value like `circle` has a `name`. Now both stand there, under `setting` and `value`. Nobody would have seen the difference
on the screen (0.1 s); by the fact as it was fixed it is a miss. Right afterwards: round 2, with just that.

`SKILL.md`, `RULES.md`, `CARD.md` and the 25 words are as they were. Tell itself was at fault in none of the three.

## Checks of ours that were wrong, in rounds 1 and 2

None since the first one was asked. Two things were made exact before that, while the checks were proved: after the first step a thing that drifts may have moved twice (as it begins, and
in the step), so in fact 1 of task 13 one second is measured from there; and what "at once" and "below" mean is written in `tasks.md` behind "Looked for".
`prove.lua` shows that `check.lua` passes the nine right answers, and notices the four programs that are to be mended and 58 wrong ones made on purpose, each at its fact.

## Ways round that worked, but say something about Tell

- Task 3: `while key right and x < 760` with `move right 10` stops at the edge only because 10 fits into the way there. The answer says so itself, and tells the person which numbers
  fit. Our own `apps/catch/program.tell` has it too: with 12 a step its basket goes 8 past the left edge. There is no word that keeps a thing on the screen. Nothing was changed.
- Task 3: the sign `hit` is a black thing on a black screen that is hidden at first, 9 lines.
- Task 13: a word of an app has no way to ask for the edges of a thing. It works them out from `x`, the width and the shape.

## What this doesn't show

- One model, and fifteen tasks. Another round with other tasks may find other misses. The two rounds aren't a rate: the three that were asked again were chosen because they had failed.
- Nobody could run anything. In real use a Claude can try its program out, and the mistake of task 1 is told at once.
- Task 15 was asked twice, and what it asks for stands on the page in an example that is much like it.
- Each answer came once. Those that were right the first time might fail at another try.
- No fix was tested on a task that it wasn't made for.
- The sound of 4, 8 and 12 was checked by what the app is told, not by ear.
