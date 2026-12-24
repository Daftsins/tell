# The tasks for a Claude that has never seen Tell

The pool (`pool.txt`) came from a Claude that got only `pool-ask.txt`, not a word of Tell. The numbers `tool 9`, `game 5` are the pool's own.
The writers get the lines that begin with `> ` and nothing else from this page. Inputs and facts are for judging only.

## Taken out, and why

The rule: out is what the repo has a program for already (Tell was built with those in view), what is like the pages, and what needs a
thing the window hasn't got. A task that is only hard, or that takes a roundabout way in Tell, stays.

- tool 2, 4, 5, 6, 7, 12, 13, 15, 18, 23: the same small program is in `tests/small/` (warm or cold, a times table, even, the biggest, backwards, hours in minutes, a countdown, a grade, how many words, a triangle)
- tool 3: the tip on `WORDS.md`. tool 16: dice. tool 22: quiz
- game 2: clicker, with the last step of `FIRST.md`. game 3: pong. game 9: shooter. game 13: the star that follows the mouse. game 14: coin rush
- game 4, 7, 8, 15, 19, 20, 23: a paddle, a line, a ground line, a bar, a 20 by 120 goal, green bars, a wall with an opening. The window has only squares, circles and triangles, as wide as they are high

Left, in the pool's order: tools 1 8 9 10 11 14 17 19 | 20 21 24, games 1 5 6 10 11 12 16 17 | 18 21 22 24. Before the `|` is round 1.

## Round 1

Where the pool's sentence could be read two ways it was made exact here, before anything was written. "Seen" means: anywhere on the
screen or printed below it, unless the task names a place. A frame is 1/60 s. All runs: Lua 5.4. A told mistake or problem is a miss.
Games with chance (6, 7, 14) are played with the seeds 1, 2 and 3, and every fact has to be a yes each time.

### 1 (tool 1)
> Ask "What is your name?" and then "What town do you live in?", and print one line such as "Hello Mia from Leeds!" using the two answers.
- run: `--answers "Tom|York"`, 3 s
- fact 1: it asks `What is your name?` and then `What town do you live in?`
- fact 2: it prints the one line `Hello Tom from York!`

### 2 (tool 8)
> Ask for a sentence and print how many of its letters are a, e, i, o or u, counting capitals too. Typing "An apple is red" prints "Vowels: 5".
- runs, 2 s: `--answers "An apple is red"`; `--answers "OUR Blue Igloo"`
- fact 1: the first prints `Vowels: 5`
- fact 2: the second prints `Vowels: 7`

### 3 (tool 9)
> Keep asking "Next price?" until the person types 0, then print the sum of all prices with two decimals. Typing 2.50, 4.25 and 0 prints "Total: 6.75".
- runs, 5 s: `--answers "2.50|4.25|0"`; `--answers "1.50|3|0.75|2.25|0"`
- fact 1: it asks `Next price?` 3 times in the first and 5 times in the second
- fact 2: the first prints `Total: 6.75`
- fact 3: the second prints `Total: 7.50`

### 4 (tool 10)
> Ask for a password and print "Too short" if it has fewer than 8 characters, "Add a digit" if it is long enough but has no digit, and otherwise "Good password".
- runs, 2 s: `--answers "abc"`; `--answers "elephants"`; `--answers "elephant5"`
- fact 1: `abc` prints `Too short` and nothing else
- fact 2: `elephants` prints `Add a digit` and nothing else
- fact 3: `elephant5` prints `Good password` and nothing else
- looked at too, and told in the results, but not counted: `12345678`. An answer of only digits comes as a number, so this may go wrong for a reason of its own

### 5 (game 1)
> A blue square of size 40 starts in the middle of the screen and moves 5 pixels per frame while an arrow key is held, in the direction of that key. No part of it can ever leave the screen, and when it touches the right edge the text "You made it!" appears at the top of the screen.
- run: `--keys "up@0.5-2,down@2.5-5,left@5.5-8,right@8.5-12"`, 13 s
- fact 1: at the start there is a blue square, size 40, at 400 300
- fact 2: while a key is held and there is room, it moves 5 per frame that way, in all four directions
- fact 3: in no frame is any part of it outside 0 to 800 and 0 to 600
- fact 4: `You made it!` is seen in the top quarter of the screen (y up to 150) after it gets to the right edge, and not before it

### 6 (game 5)
> A blue square starts at the bottom middle (x 400, y 580), and each press of the up arrow moves it up 40 pixels, while three red squares at the heights y 140, y 300 and y 460 slide from left to right across the screen again and again, each starting over at the left. Touching a red square puts the blue square back at its start, and reaching y 20 at the top shows "Safe!".
- run A: `up` three times, at 0.5, 0.8 and 1.1 s, and then nothing until 30 s
- run B: `up` whenever no red square is within 200 of x 400 at the next height up, or at the height it is on, at most every 0.2 s, until it was at y 20 or 60 s are over
- fact 1: at the start the blue square is at 400 580, and a press that meets no red square moves it up exactly 40
- fact 2: there are three red squares at y 140, 300 and 460, they go to the right, and each that gets to the right side comes again from the left
- fact 3: in A, when a red square touches it, it is back at 400 580
- fact 4: in B `Safe!` is seen when it gets to y 20, and not before

### 7 (game 6)
> The whole screen starts red with the text "Wait..." and turns green after a random time between 2 and 5 seconds. Pressing space on green shows the reaction time since it turned green in milliseconds, as a whole number, such as "312 ms". Pressing space on red shows "Too early!".
- run A, with each seed: `--keys "space@5.5"`, 7 s
- run B, with each seed: `--keys "space@1"`, 2 s
- fact 1: at the start the screen is red and `Wait...` is seen
- fact 2: it turns green between 2 and 5 s (one frame more or less), and not at the same time with all three seeds
- fact 3: in A a whole number with `ms` is seen that is the time from green to the press, at most 2 frames (34 ms) off
- fact 4: in B `Too early!` is seen after the press

### 8 (game 10)
> Three gray squares of size 100 stand in a row at x 200, 400 and 600, y 300, and one of them, chosen at random, hides a prize. Clicking the one with the prize turns it green and shows "Found it!", and clicking a wrong one turns it red and shows "Empty". All three can be clicked one after the other. The key R hides a new prize at random and makes all squares gray again.
- run, with each seed: `--clicks "200,300@0.5,400,300@3,600,300@5.5,200,300@9,400,300@11.5,600,300@14"`, `--keys "r@8"`, 17 s
- fact 1: at the start there are three gray squares, size 100, at those places
- fact 2: of the three clicked ones exactly one turns green and `Found it!` is seen with that click; the others turn red and `Empty` is seen with those
- fact 3: after R all three are gray, and the three clicks after it do the same as fact 2
- fact 4: over the three runs the prize isn't always under the same square

### 9 (tool 11)
> Ask for a year and print "leap year" or "not a leap year". 2024 and 2000 are leap years, while 2023 and 1900 are not.
- runs, 2 s: `--answers` `2024`, `2000`, `2023`, `1900`
- fact 1: 2024 and 2000 each print `leap year`
- fact 2: 2023 and 1900 each print `not a leap year`

### 10 (tool 14)
> Ask for the length and width of a room in metres and print its floor area and the distance around it. Typing 5 and 4 prints "Area: 20" and "Around: 18".
- runs, 3 s: `--answers "5|4"`; `--answers "3.5|2"`
- fact 1: the first prints `Area: 20` and `Around: 18`
- fact 2: the second prints `Area: 7` and `Around: 11`

### 11 (tool 17)
> Ask for five names one at a time, then print them in alphabetical order, one per line, numbered 1 to 5. The names Zoe, Ben, Mia, Adam and Lily come out starting with "1. Adam" and ending with "5. Zoe".
- runs, 5 s: `--answers "Zoe|Ben|Mia|Adam|Lily"`; `--answers "Tom|Tim|Ann|Sue|Eva"`
- fact 1: it asks five times
- fact 2: the first prints `1. Adam`, `2. Ben`, `3. Lily`, `4. Mia`, `5. Zoe` in this order
- fact 3: the second prints `1. Ann`, `2. Eva`, `3. Sue`, `4. Tim`, `5. Tom` in this order

### 12 (tool 19)
> Ask for a trip's distance in kilometres, then the car's fuel use in litres per 100 km, then the price per litre, and print the fuel cost with two decimals. Typing 250, 6 and 2 prints "Fuel cost: 30.00".
- runs, 4 s: `--answers "250|6|2"`; `--answers "120|5.5|1.8"`
- fact 1: the first prints `Fuel cost: 30.00`
- fact 2: the second prints `Fuel cost: 11.88`

### 13 (game 11)
> A purple circle in the middle of the screen starts with a radius of 10 (so it is 20 wide). Each press of space makes its radius 3 bigger, and all the time its radius gets smaller by 5 each second, but never less than 10. When the radius reaches 200, "POP!" is shown and the game is over: pressing space does nothing more.
- run: `space` at 0.5, 0.7, 0.9, 1.1 and 1.3 s, then every 0.1 s from 8 s to 20 s, 21 s in all
- fact 1: at the start there is a purple circle in the middle, 20 wide
- fact 2: each press makes it 6 wider (3 of radius), less only what it shrinks
- fact 3: without presses its radius falls by 5 each second (over 2 s: 10, one second's worth more or less) down to 10, and in no frame it is under 10
- fact 4: `POP!` is seen when the radius gets to 200 and not before, and after that no press makes a circle bigger

### 14 (game 12)
> A random capital letter from A to Z is shown in the middle of the screen, and pressing that key gives 1 point and shows a new random letter. After 20 seconds the letter is replaced by "Time is up" and the final score.
- run, with each seed: every second from 1 s to 6 s the key of the letter that is shown; at 8 s the key of the letter after it in the alphabet (A after Z); 22 s
- fact 1: at the start one capital letter is seen in the middle (at most 100 from 400 300)
- fact 2: after the six right keys the letters shown weren't all the same
- fact 3: after 20 s (at most 0.1 s off) the letter is gone, `Time is up` is seen, and the score that is seen is 6

### 15 (game 16)
> On a gray screen a 3 by 3 grid of squares of size 100, at x 290, 400 and 510 and y 190, 300 and 410, starts all black. Clicking a square switches it between black and yellow. When all nine are yellow, "Lights on!" appears below the grid.
- run: a click on 290 190 at 0.5 and 1 s, then on all nine, row by row, every 0.3 s from 1.5 s, 5 s in all
- fact 1: at the start the screen is gray with nine black squares, size 100, at those places
- fact 2: each click switches the square it is on and no other: yellow, and black again with the second click
- fact 3: when all nine are yellow `Lights on!` is seen below the grid (y above 460), and not before

### 16 (game 17)
> A small lander starts at y 50 and falls faster and faster: its falling speed starts at 0 and grows by 0.05 pixels per frame in every frame. While the up arrow is held, the speed goes down by 0.1 per frame instead, which slows it down and then pushes it upward. When its middle reaches the ground at y 550 it stops there. If its speed was below 3 pixels per frame then, the text "Good landing" is shown, otherwise "Crash".
- run A: no keys, 6 s
- run B: `up` goes down when the last frame's fall was more than 2 pixels and comes up when it was less than 1, 20 s
- run C: `up` held from 0.5 to 1.5 s, 6 s
- fact 1: it starts at y 50 and in A falls faster and faster, 0.05 more each frame, so it is on the ground after 2.2 to 2.5 s
- fact 2: in C it slows down while `up` is held and then goes upward
- fact 3: in A `Crash` is seen when it gets to the ground, and in B `Good landing`; never the other one
- fact 4: it stops at the ground, at most one frame's fall below y 550
