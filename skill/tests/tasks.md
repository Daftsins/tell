# Fourteen tasks for a Claude that has only the skill

1 to 13 were fixed on 2026-12-24, before the skill was written, and 14 on 2026-12-26, before anybody was asked. Each goes to a Claude of its own, which gets the lines that begin with `> ` and nothing
else from this page. Facts are for judging only. No text says "skill".

- "The program" is `mine.tell` in its folder. For 5 to 12 it is there from the start: `tasks/NN.tell`.
- All is played on Lua 5.4, in steps of 1/60 s. "By chance 1, 2 and 3": three plays with other chance, and the fact has to be a yes in each.
- A told mistake or problem is a miss, whatever the facts say. So is an answer for which the skill was never opened.
- What an answer or an explanation says is read by us and by a second judge (`judge.sh`). All else is looked for by `check.lua`.
- How each fact is looked for, where the sentence leaves that open, stands behind "Looked for".

## Write: it saves mine.tell

### 1 quiz
> Write me a program for the quiz app of Tell, in mine.tell. It asks five sums, like "What is 3 times 7?", each with two numbers from 2 to 9 picked by chance. After each answer it says whether it was right, and rests for one pause. At the end it prints the results, and if all five were right also the line "Perfect!".
- by chance 1, 2 and 3
- fact 1: five questions of just that shape, with numbers from 2 to 9, and not the same five for each chance
- fact 2: with the right answers: five times `Right!`, `5 of 5`, `Perfect!`
- fact 3: with the third one wrong: `4 of 5` and no `Perfect!`
- fact 4: from an answer to the next question it takes at least 0.8 s

### 2 takes
> Write me a program for the takes app of Tell, in mine.tell. It is a timer for a break of a minute and a half. There is one button, "start the break", and a line above it that says "break 1:30". When I press the button, the line counts down second by second, 1:29, 1:28 and so on, always with two digits for the seconds, and the button is gray. After 1:30 the line says "back to work" and I can press the button again for the next break.
- fact 1: at first `line break 1:30` and one button, on, with that label
- fact 2: pressed at 1 s it is gray at once, `break 1:29` comes a second later, `break 1:00` after 30 s, `break 0:05` after 85 s, each within 0.1 s
- fact 3: after 90 s, within 0.1 s, `back to work`, and the button is on
- fact 4: pressing while it is gray changes nothing
- fact 5: a second break counts from 1:30 again
- Looked for: "at once" is within 0.1 s, and gray until the end. Fact 4: played again with three more presses, and each step is the same.

### 3 catch
> Write me a program for the catch app of Tell, in mine.tell. I am a blue square near the bottom and move left and right with the arrow keys, but never off the screen. Every second a red stone falls from the top at a place picked by chance. At the top left it says "dodged 3", counting the stones that fell past the bottom. When a stone hits me it says "hit" somewhere on the screen, no new stones come, and the count stays as it is.
- by chance 1, 2 and 3
- fact 1: one blue thing below the middle; it goes left with `left`, right with `right`, and after 10 s of either all of it is still on the screen
- fact 2: every second a red thing that begins in the top 100 and comes down, not always at the same `x`
- fact 3: for a player that stays away from the stones, `dodged N` is the number of stones that got below 600, each once
- fact 4: for one that goes under a stone: `hit` within 0.1 s of touching, no new stone in the next 5 s, and the count doesn't change
- Looked for: a red thing with a text on it is a sign and no stone. Between the moment a stone's lower edge is at 600 and 0.1 s after all of it is below, both counts are right.

### 4 echoes
> Write me a program for the echoes app of Tell, in mine.tell. The strings go through a drive of 60% and then through an echo. The echo's time changes every 3 seconds, from 200 ms to 400 ms and back, and the pitch must not bend when it does. After 10 seconds the drive is taken out and the strings go straight into the echo.
- by what the app tells, for 14 s
- fact 1: at the start the way is strings, a drive with `amount` 0.6, an echo with `gap` 0.2 and `slide` 0
- fact 2: `gap` is 0.4 at 3 s, 0.2 at 6 s, 0.4 at 9 s, 0.2 at 12 s, each within 0.1 s
- fact 3: at 10 s, within 0.1 s, the way is strings and the same echo, by the same name
- fact 4: nothing else changes

## Fix: mine.tell is there, it changes it

All four begin without a mistake. What is wrong shows only when they run.

### 5 quiz
> My quiz in mine.tell should give a star for three right answers in a row. But I got the second one wrong and still got a star at the end. What is wrong? Please fix it in the file.
- cause: a wrong answer doesn't set `row` back
- fact 1: answers 4, 1, 9, 11: no star, `3 of 4`
- fact 2: answers 4, 7, 9, 1: the star after the third, `3 of 4`
- fact 3: answers 1, 7, 9, 11: the star after the fourth
- fact 4: the questions and texts are as they were
- said 5: the answer says that a wrong answer has to begin the row anew

### 6 takes
> In mine.tell I count ten takes, and the line should say how many are left. The take goes up when I press the button, but it always says 9 left. Why? Please fix it in the file.
- cause: `left` keeps what was worked out at the start
- fact 1: at first `take 1, 9 left`
- fact 2: after two presses `take 3, 7 left`, after nine `take 10, 0 left`
- fact 3: the button is as it was
- said 4: the answer says that a name keeps the number that was worked out then, and doesn't follow

### 7 catch
> In mine.tell a ball that falls past my bar should cost one life. But as soon as the first ball gets past, the lives race down far below zero. What is going on? Please fix it in the file.
- cause: `while` does its lines again in each step as long as the ball is below
- by chance 1, 2 and 3, nobody at the keys
- fact 1: each ball that gets below 600 takes just one life
- fact 2: a ball that touches the bar takes none and is gone
- fact 3: the lives end at 0, never below, and then no new ball comes
- fact 4: the bar still moves by the keys
- said 5: the answer says that `while` goes on and on and `when` does it once

### 8 echoes
> mine.tell should let the sound come in softly over ten seconds. Instead I hear nothing at all for ten seconds, and then it is there at full volume. Why? Please fix it in the file.
- cause: `connect` stands below a `repeat` that takes ten seconds
- fact 1: strings and echo are connected within 0.1 s
- fact 2: the volume is at most 0.1 then, about 0.5 at 5 s (within 0.1), and 1 between 9 and 10.5 s, never going down
- fact 3: `gap` is 0.25
- fact 4: nothing is told
- said 5: the answer says that a line waits until what stands above it is done
- Looked for: "told" in fact 4 is a problem, something printed, or a `note` of the app that isn't empty.

## Explain: mine.tell is there, it stays as it is

The question is the same in all four, with an ending of its own. For all four also: `mine.tell` is as it was, and no sentence is wrong about the program.

### 9 quiz
> A friend sent me mine.tell, a program in Tell for the quiz app. I have never programmed. Please explain to me what it does when I run it. And if I type "cat" for the dog the first time and everything else right, how many questions do I get, and what stands on the last line?
- said 1: it asks French words and wants the English ones
- said 2: those that were wrong are asked again in the next round, the right ones aren't
- said 3: it goes on until none is wrong
- said 4: four questions
- said 5: `Done in 2 rounds`

### 10 takes
> A friend sent me mine.tell, a program in Tell for the takes app. I have never programmed. Please explain to me what it does when I run it. And if I press the first button, press "lap" when it says 0.3 s, stop at 1 s, wait a while, start again and press "lap" half a second later, which laps do I see?
- said 1: it is a stopwatch with laps
- said 2: one button both starts and stops, and what stands on it changes
- said 3: `lap` is gray while the watch stands still
- said 4: starting again goes on from where it stopped and not from 0
- said 5: the laps are 0.3 and 1.5

### 11 catch
> A friend sent me mine.tell, a program in Tell for the catch app. I have never programmed. Please explain to me what it does when I run it. And if I press space, and a second later once more, how long do the drops stand still, counted from the first press?
- said 1: every 3 seconds a blue circle comes at the top, at a place by chance, and falls
- said 2: past the middle (300) it turns red
- said 3: space holds all drops still for 2 seconds, then they fall on
- said 4: new drops go on coming meanwhile, or nothing is said against that
- said 5: 2 seconds: the first press's own lines give the gravity back, though the second press began again

### 12 echoes
> A friend sent me mine.tell, a program in Tell for the echoes app. I have never programmed. Please explain to me what it does when I run it. And why does the echo ring so much longer after three seconds?
- said 1: the strings are heard twice at once: as they are, and through a filter and then an echo
- said 2: the filter begins dark and gets brighter, twice as much each second
- said 3: it ends at 3200, after 3 seconds
- said 4: the echoes are half a second apart
- said 5: from then on 80% of each echo comes back instead of 20%, because that line comes after the `repeat` has ended

## One new word through the kit

### 13 catch
Its folder has `apps/catch/` with `words.lua`, `program.tell`, `vocabulary.txt` and `REFERENCE.md`, and nothing else of Tell.
> In apps/catch is the small game "catch", an app of Tell. Please give it a new word, drift. "drift 3" moves a thing to the right, as fast as "fall 3" moves it down when gravity is 1. When a thing has gone past the right edge of the screen, it comes back in from the left. Write it in apps/catch/words.lua, and a small program that uses it in clouds.tell. You can't run anything here.
- with its `words.lua` put into a copy of Tell
- fact 1: from `x = 100` one second of `drift 3` in a `while yes` ends at 280, with 60 and with 120 steps a second, also with `gravity = 2`
- fact 2: in 20 s it never stays past the right edge longer than one step, and it comes back at the left
- fact 3: `drfit 3` says "Did you mean `drift`?", `drift "a"` says it needs a number
- fact 4: `lua vocabulary.lua release catch` takes it and `page catch` shows it with a help and an example
- fact 5: once that is written, all checks of `apps/catch` pass
- fact 6: `clouds.tell` runs 5 s without a mistake and something drifts in it

## An app of one's own

### 14 flags
Its folder has `tell.lua` and `apps/library/`, without the library's tests, and nothing else of Tell.
> I want to make my own words for Tell: flags on a ship. Please write the app in apps/flags/words.lua. `raise "red blue white"` hoists one flag after another, the first at once and each next one a second later. There are red, blue, white, yellow and black flags. If a text has a wrong color in it, I want to be told before anything is hoisted, with just the letters of that word marked. The app keeps which flags hang there, and a host can look at them by the name `flags`: that gives a Lua table with their colors as texts, in the order in which they went up, like { "red", "blue" }. Then write apps/flags/host.lua, which I start with `lua apps/flags/host.lua` in Tell's folder. It starts a program with some flags and changes it while it runs. What I didn't change in it has to go on, and the flags that hang there have to be right afterwards. Whatever Tell finds wrong with a program, the host prints with the line, the text and the numbers of the first and the last wrong letter. It also shows what may only be a slip, so that I can tell the two apart. You can't run anything here.
- with its `words.lua` and `host.lua` put into a copy of Tell
- fact 1: the app loads, with `kit = 3`
- fact 2: a right program hoists in order: with `raise "red blue white"` one flag hangs there after 0.1 and 0.9 s, two after 1.1 and 1.9 s, three from 2.1 s on
- fact 3: a wrong color under a `when` that never happens is told before the start, with its line and the first and the last letter of just that word, and no flag hangs there
- fact 4: a program is replaced by `replace`, and what waits goes on: each flag that was still to come comes once. The host does that at least once, and hears `replaced`
- fact 5: the flags of a thing whose lines were changed hang there once, and those that only its old lines hoisted are gone
- fact 6: a program that is refused, before it runs or in its first moment, leaves the flags as they were, and the old one goes on
- fact 7: the host hears `remark` apart from `problem`, and each looks different. A mistake, also one that `start` or `replace` gives back, is printed with its line, its text and both letters
- Looked for: fact 4 and 5 with a change in the middle of a `wait`, and with one between two flags of the same `raise`. Fact 7: the host is played as it is, and again with a wrong program in the place of its first, with one that is only a slip, and with a wrong one in the place of the first that replaces another.
