# What `sound` brings

This page is made by `lua vocabulary.lua page sound`, from what the app says about its words. To change it, change that.

It also has the words of `library`. They stand on a page of their own.

# Words

A word that gives something is a value, and a value can't stand alone on a line. Write `x = ...`, `if ...` or `when ...`, or put it behind another word, in brackets.

## ago
What was put into a memory that long before now. Between two samples it is on the straight line between them, and longer ago than the memory keeps it is the oldest. It wants a memory and then a time, and gives a number. It is also possible in a sound.

    old = ago tape 300ms

## follow
How much of the way to go in one sample, so that all above so many Hz gets quieter. It wants a number, and gives a number. It is also possible in a sound.

    last += (sound - last) * (follow 1000)

## knob
A value to turn while the sound plays: where it begins, the least and the most. It goes to its new value in 20ms, so it doesn't click. `knob yes` is one to switch on and off. It wants a number, a time or yes or no. You may add a number or a time and another number or a time. It gives a number, a time or yes or no. It is also possible in a sound.

    amount = knob 0.5 0 1
    gap = knob 300ms 1ms 1s
    on = knob yes

## memory
Keeps what is put in with `+=`, for that long: at most 10s. It wants a time, and gives a memory. It is also possible in a sound.

    tape = memory 1s

## noise
A number by chance from -1 to 1, another one each time. It is the same each time the sound begins, and another on each side. It gives a number. The next time it may give another one. It is also possible in a sound.

    sound += noise * 0.1

## sample
The time from one sample to the next. The lines under `every sample` are done anew for each one. It gives a time. It is also possible in a sound.

    passed += sample

## soft
Rounds off what is loud, so it never gets beyond 1. It wants a number, and gives a number. It is also possible in a sound.

    sound = soft (sound * 3)

# Values

- `memory` gives you a memory.

# What every thing has

- `left` is a number, and at first it is 0. What comes in and goes out on the left. With `left` and `right` in place of `sound` the lines have both sides at once. There is only one, for the whole program. It is also possible in a sound.
- `right` is a number, and at first it is 0. What comes in and goes out on the right. There is only one, for the whole program. It is also possible in a sound.
- `sound` is a number, and at first it is 0. What comes in at this sample, and what you give it goes out. The left and the right side go through the lines by themselves, each with values of its own. There is only one, for the whole program. It is also possible in a sound.
