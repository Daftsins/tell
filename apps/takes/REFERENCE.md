# What `takes` brings

This page is made by `lua vocabulary.lua page takes`, from what the app says about its words. To change it, change that.

It also has the words of `library`, but not `print` and `ask`. They stand on a page of their own.

# Words

A word that gives something is a value, and a value can't stand alone on a line. Write `x = ...`, `if ...` or `when ...`, or put it behind another word, in brackets.

## pressed
Was this button pressed? At the left edge: was any? It gives yes or no. That changes by itself, so a `when` can wait for it. `when pressed` stands with the lines of the button.

    when pressed

## show
Writes a line above the buttons, and stays up to date. It wants a text.

    show "take {take}"

# What every thing has

- `label` is a text, and at first it is "". What stands on the button. Without one it is its name.
- `off` is yes or no, and at first it is no. With `yes` it is gray, and pressing it does nothing.
