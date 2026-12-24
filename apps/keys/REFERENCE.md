# What `keys` brings

This page is made by `lua vocabulary.lua page keys`, from what the app says about its words. To change it, change that.

# Words

A word that gives something is a value, and a value can't stand alone on a line. Write `x = ...`, `if ...` or `when ...`, or put it behind another word, in brackets.

## key
Is this key held down? With `when` it counts once for each press. It wants `left`, `right`, `up`, `down`, `space`, `enter`, `escape`, `tab`, `shift`, `backspace` or any letter, digit or sign, and gives yes or no. That changes by itself, so a `when` can wait for it.

    when key space
