# What `echoes` brings

This page is made by `lua vocabulary.lua page echoes`, from what the app says about its words. To change it, change that.

It also has the words of `library`. They stand on a page of their own.

# Words

## connect
Leads the sound through these parts, in this order, and then to your ear. Several of these lines sound together. Said again later, it counts from then on. It wants as many sources or things as you like.

    connect strings wah tail

# Values

- `drive`, `echo` and `filter` are parts.
- `strings` is a source.

# What every thing has

- `again` is a number from 0 to 0.9, and at first it is 0.4. How much of an echo comes back once more: with 40% each one is 40% as loud as the last.
- `amount` is a number from 0 to 1. How strong it is: of a drive how rough, and of an echo how loud the echoes are. Until you give it, Tell works it out from `part`.
- `cutoff` is a number from 20 to 20000, and at first it is 800. How bright a filter lets the sound be: nearly nothing above so many Hz is heard.
- `gap` is a time from 0.001s to 2s, and at first it is 0.3s. How long after a sound its echo comes.
- `part` is a part, or nothing, as at first. What this thing does to the sound: `filter`, `drive` or `echo`.
- `slide` is yes or no, and at first it is yes. Does the pitch bend when `gap` changes, as on a tape? With `no` the echo fades over to its new place.
- `volume` is a number from 0 to 1, and at first it is 0.5. How loud everything is. There is only one, for the whole program.
