# What `music` brings

This page is made by `lua vocabulary.lua page music`, from what the app says about its words. To change it, change that.

It also has the words of `library` and `keys`. They stand on a page of their own.

# Words

A word that gives something is a value, and a value can't stand alone on a line. Write `x = ...`, `if ...` or `when ...`, or put it behind another word, in brackets.

Where a word wants a text, a number will do too: it counts as its text.

## bar
Which bar the song is in, counted from 1. It gives a number. That changes by itself, so a `when` can wait for it.

    if bar > 8

## chance
Yes so often, by chance: 30% is about 3 times out of 10. It wants a number, and gives yes or no. The next time it may give another one.

    if chance 50%

## chords
The names in the pattern are chords, like `Cm7` or `F`. It goes under a `loop` or `play` line, moved in.

    chords

## copy
Plays it a second time beside itself. Lines under it change only the copy. Moved in under it may stand `chords`, `copy`, `fast`, `higher`, `late`, `reverse`, `rhythm`, `scale`, `slices` and `slow`. It goes under a `loop` or `play` line, moved in.

    copy

## fast
Plays it so many times as fast. It wants a number above 0. It goes under a `loop` or `play` line, moved in.

    fast 2

## higher
So many half steps higher, or in a scale so many of its notes. It wants a whole number. It goes under a `loop` or `play` line, moved in.

    higher 7

## late
Plays it so much later. It wants a time or a number. It goes under a `loop` or `play` line, moved in.

    late 0.25bars

## loop
Plays a pattern again and again, one bar each time. It wants a text. You may add a time above 0s (without it: 1bars). Their order doesn't matter. The next line waits until it is done. Moved in under it may stand `chords`, `copy`, `fast`, `higher`, `late`, `reverse`, `rhythm`, `scale`, `slices` and `slow`.

    loop "bd sd"

## play
Plays a pattern once, and then the next line comes. It wants a text. You may add a time above 0s (without it: 1bars). Their order doesn't matter. The next line waits until it is done. Moved in under it may stand `chords`, `copy`, `fast`, `higher`, `late`, `reverse`, `rhythm`, `scale`, `slices` and `slow`.

    play "bd sd"

## reverse
Plays each bar backwards. It goes under a `loop` or `play` line, moved in.

    reverse

## rhythm
Plays what is there in another rhythm: `x` is a hit. It wants a text. It goes under a `loop` or `play` line, moved in.

    rhythm "x ~ x x"

## scale
The numbers in the pattern are the notes of a scale, counted from 0. It wants a text. It goes under a `loop` or `play` line, moved in.

    scale "c4 minor"

## slices
Cuts a sample into so many pieces. The numbers in the pattern say which, from 0. It wants a text and then a number. It goes under a `loop` or `play` line, moved in.

    slices "break" 8

## slow
Plays it so many times as slowly. It wants a number above 0. It goes under a `loop` or `play` line, moved in.

    slow 2

## sound
One hit, right now. It wants a text.

    sound "crash"

## wave
A number that goes from the first to the second and back, over and over. It wants a number, another number and then a time above 0s, and gives a wave.

    filter = wave 300 2000 8bars

# Values

- `pulse`, `saw` and `sine` are voices.
- `wave` gives you a wave.

# What every thing has

- `filter` is a number or a wave, and at first it is 20000. How bright it sounds: nothing above so many Hz is heard.
- `pan` is a number or a wave, and at first it is 0.5. Where it plays: 0 is left, 1 is right.
- `room` is a number or a wave, and at first it is 0. How much of the room is heard, from 0 to 1.
- `speed` is a number or a wave, and at first it is 1. How fast a sample plays: 2 is twice as fast.
- `tempo` is a number above 0, and at first it is 120. How fast the song is, in beats a minute. One song has one tempo. There is only one, for the whole program.
- `voice` is a voice, and at first it is saw. What it sounds like.
- `volume` is a number or a wave, and at first it is 1. How loud it is: 50% is half as loud.

# Times

- `1beat` and `4beats` are times.
- `1bar` and `4bars` are times.
