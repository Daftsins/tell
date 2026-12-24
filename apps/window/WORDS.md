# The window's words
The screen is 800 wide and 600 high. `x` goes to the right and `y` goes down: 0 is at the top left. `screen.width` and `screen.height` give its size: `x = random 50 (screen.width - 50)`. How lines work is on the card, and words for lists, texts, dates and files are in the library.
## Say something
- `print "hello" 5` writes a line below the screen, and it stays. `say "hello"` stands by the thing and goes away after 2 seconds.
- `show "score {score}"` stands at the top left and stays up to date. Write it once.
## Ask
- `answer = ask "2 + 2?"` waits for what is typed. A number comes as a number, so `if answer is 4`, no quotes. Anything else is a text: `if answer is "yes"`.
## Numbers
- `random 1 6` a whole number from 1 to 6, `random bag` one of a list, `rounded 2.7` is 3, `rounded 2.7 down` is 2, `rounded 2.718 2` is 2.72, `root 9` is 3, `remainder 7 3` is 1.
## Things and how they look
- Every thing has `x` `y` `size` `color` `shape` `text` (written on it) and `hidden = yes`. It starts in the middle, 40 big, white and square, and `x` and `y` are its top left corner, or of a circle its middle. `width = 20` and `height = 200` make it long or flat.
- Colors: `red` `orange` `yellow` `green` `blue` `purple` `pink` `white` `gray` `black` `brown`. Shapes: `square` `circle` `triangle`.
- `background = blue` at the left edge colors the whole screen.
## Moving
- `move right 5` (also `left` `up` `down`) moves by 5 at once, `move right 200 2s` takes 2 seconds. `move cat 3` goes 3 towards the cat, `move mouse 3` towards the mouse. `jump` or `jump 200`: up and down again.
- Lines under `while yes` go round 60 times a second. `x += 120 * deltatime` in them moves 120 a second: `deltatime` is how long one step takes.
- A thing in a thing moves along with it, `x` and `y` still count on the screen, and touching the part is touching the whole. A thing that only holds others isn't drawn.
## Keys, mouse, touching
- `when key space` once for each press, `while key left` as long as it is held. Other keys: `right` `up` `down` `enter` `escape` `tab` `shift` `backspace`, letters and digits: `key a`.
- `when clicked` in a thing: on that thing. At the left edge: anywhere. `mouse.x` and `mouse.y` are where the mouse is, `while mouse.down` as long as its button is held.
- `when touches coin`, also `if` and `while`, and `it` is that coin. `touches edge`: the edge of the screen. `while sees cat`: it is within 200, and `sees cat 90` within 90.
- `distance cat` how far, `nearest coin` the one closest by.
## Making and taking away
- `make coin` makes a coin where the thing is, or where the coin's own lines put it. `make coin anywhere` makes it somewhere. A thing that some line makes isn't there before. `remove` takes the thing itself away, `remove it` the one just met. `restart` begins again.
## Two whole programs
    bill = ask "How much is the bill?"
    part = ask "How many percent tip?"
    tip = rounded (bill * part / 100)
    print "tip {tip}, together {bill + tip}"

    score = 0
    show "score {score}"
    star
      color = yellow
      while yes
        move mouse 5
      when touches moon
        score += 1
    moon
      x = 600
      every 2s
        x = random 50 750
