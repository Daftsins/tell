# What `games` brings

This page is made by `lua vocabulary.lua page games`, from what the app says about its words. To change it, change that.

It also has the words of `library` and `keys`. They stand on a page of their own.

# Words

A word that gives something is a value, and a value can't stand alone on a line. Write `x = ...`, `if ...` or `when ...`, or put it behind another word, in brackets.

Where a word wants a text, a number will do too: it counts as its text.

## anywhere
A place on the screen by chance. It gives a spot.

    make coin anywhere

## clicked
Was this thing clicked? At the left edge: was anything? It gives yes or no. That changes by itself, so a `when` can wait for it. `when clicked` stands with the lines of the thing that is clicked.

    when clicked

## distance
How far it is to the nearest of these, from middle to middle. It wants a thing, a spot or a list of things or spots, and gives a number. That changes by itself, so a `when` can wait for it.

    if distance player < 50

## jump
Goes up and comes down again. You may give it a number (without it: 120) and a time (without it: 0.6s). Their order doesn't matter. The next line waits until it is done.

    jump 100
    jump 100 1s

## make
Makes one more of a thing, where the thing that makes it is, or somewhere else. It wants the name of a thing. You may add a spot. Their order doesn't matter. It may stand alone, or give you the new one to keep: `mine = make coin`. Lines moved in under it are about the new one. To say where, put lines under it, moved in: `x = 100` and `y = 200`

    make coin

## mouse
Where the mouse is, and whether its button is held. Say which part of it you want: `mouse.down` is yes or no, `mouse.x` and `mouse.y` are numbers. That changes by itself, so a `when` can wait for it.

    move mouse 3

## move
Moves in a direction, or towards a thing. With a time after it, it takes that long. It wants a direction, a thing or a spot. You may add a number and a time. Their order doesn't matter. The next line waits until it is done.

    move left 5
    move player

## nearest
The nearest of these, or nothing if there is none. It wants a thing, a spot or a list of things or spots, and gives a thing, a spot or nothing. That changes by itself, so a `when` can wait for it.

    move (nearest coin)

## remove
Takes a thing away: the one whose line it is, or the one that is named. You may give it a thing or a list of things.

    remove
    remove it

## restart
Begins the whole program again. The lines it stands in end there.

    restart

## say
A text beside the thing. With a time, the next line waits that long. It wants a text or a number. You may add a time. Their order doesn't matter. The next line waits until it is done. To put a value in it: say "score {score}"

    say "hello"

## screen
How big the screen is. Say which part of it you want: `screen.height` and `screen.width` are numbers.

    x = screen.width / 2

## sees
Is such a thing near, within 200 or as far as the line says? `it` is the nearest one. It wants a thing. You may add a number (without it: 200). Their order doesn't matter. It gives yes or no, and `it` is the one it found. That changes by itself, so a `when` can wait for it.

    while sees player

## show
Writes at the top left of the screen, and stays up to date. It wants a text.

    show "score {score}"

## sound
Plays a sound, right now. It wants a text.

    sound "coin"

## touches
Does it touch such a thing, or the edge of the screen? `it` is the one it touches. It wants a thing, a list of things or `edge`. It gives yes or no, and `it` is the one it found. That changes by itself, so a `when` can wait for it.

    when touches player

# Values

- `black`, `blue`, `brown`, `gray`, `green`, `orange`, `pink`, `purple`, `red`, `white` and `yellow` are colors.
- `circle`, `square` and `triangle` are shapes.
- `down`, `left`, `right` and `up` are directions.
- `edge` is a name that a word knows.
- `anywhere`, `mouse` and `nearest` give you a spot.

# What every thing has

- `background` is a color, and at first it is black. The color of the whole screen. There is only one, for the whole program.
- `color` is a color, and at first it is white. The color it has.
- `height` is a number. How high it is, if that is another number than its size. Until you give it, Tell works it out from `size`.
- `hidden` is yes or no, and at first it is no. Nobody sees it, and it touches nothing. Its parts are hidden with it.
- `shape` is a shape, and at first it is square. The shape it has.
- `size` is a number, and at first it is 40. How big it is, both ways.
- `text` is a text, and at first it is "". What is written on it.
- `width` is a number. How wide it is, if that is another number than its size. Until you give it, Tell works it out from `size`.
- `x` is a number. How far to the right: its left edge, and of a circle its middle. Until you give it, Tell works it out from `size`, `width` and `shape`.
- `y` is a number. How far down: its top edge, and of a circle its middle. Until you give it, Tell works it out from `size`, `height` and `shape`.
