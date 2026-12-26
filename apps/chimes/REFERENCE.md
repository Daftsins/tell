# What `chimes` brings

This page is made by `lua vocabulary.lua page chimes`, from what the app says about its words. To change it, change that.

It also has the words of `library`. They stand on a page of their own.

# Words

Where a word wants a text, a number will do too: it counts as its text.

## chime
Rings small bells, one after another. They are `c d e f g a b`, and `.` is a rest. Put a space between two. It wants a text. The next line waits until it is done.

    chime "c e . g"

## reverb
How much all bells echo. It wants a number from 0 to 1.

    reverb 60%

## send
Sends some of the sound to a thing of yours, or to `reverb`. It wants a thing or `reverb` and then a number from 0 to 1.

    send reverb 20%
    send hall 20%

# What every thing has

- `tone` is a number or a text, and at first it is "soft". How the bells sound: a word for it, or how high they are as a number. There is only one, for the whole program.
