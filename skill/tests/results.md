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

## The misses, each with its cause and what was mended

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

## Checks of ours that were wrong

None since the first one was asked. Two things were made exact before that, while the checks were proved: after the first step a thing that drifts may have moved twice (as it begins, and
in the step), so in fact 1 of task 13 one second is measured from there; and what "at once" and "below" mean is written in `tasks.md` behind "Looked for".
`prove.lua` shows that `check.lua` passes the nine right answers, and notices the four programs that are to be mended and 58 wrong ones made on purpose, each at its fact.

## Ways round that worked, but say something about Tell

- Task 3: `while key right and x < 760` with `move right 10` stops at the edge only because 10 fits into the way there. The answer says so itself, and tells the person which numbers
  fit. Our own `apps/catch/program.tell` has it too: with 12 a step its basket goes 8 past the left edge. There is no word that keeps a thing on the screen. Nothing was changed.
- Task 3: the sign `hit` is a black thing on a black screen that is hidden at first, 9 lines.
- Task 13: a word of an app has no way to ask for the edges of a thing. It works them out from `x`, the width and the shape.

## What this doesn't show

- One model, and thirteen tasks. Another round with other tasks may find other misses. The two rounds aren't a rate: the three that were asked again were chosen because they had failed.
- Nobody could run anything. In real use a Claude can try its program out, and the mistake of task 1 is told at once.
- Each answer came once. The ten that were right the first time might fail at another try.
- No fix was tested on a task that it wasn't made for.
- The sound of 4, 8 and 12 was checked by what the app is told, not by ear.
