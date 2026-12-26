# What `quiz` brings

This page is made by `lua vocabulary.lua page quiz`, from what the app says about its words. To change it, change that.

It also has the words of `library`. They stand on a page of their own.

# Words

A word that gives something is a value, and a value can't stand alone on a line. Write `x = ...`, `if ...` or `when ...`, or put it behind another word, in brackets.

Where a word wants a text, a number will do too: it counts as its text.

## results
Prints how many of the answers so far were right, like `3 of 5`.

    results

## right
Looks at an answer and prints `Right!`, or `No, it's 7.` with what was wanted. Adds a point if it was right. Capitals and spaces around it don't matter. It wants two texts, and gives yes or no.

    right "a" "A"

# What every thing has

- `points` is a number, and at first it is 0. How many answers were right. There is only one, for the whole program.

# Times

- `1pause` and `4pauses` are times.
