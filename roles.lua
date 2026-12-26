-- What a word or a setting of an app can be in a sound: its role, the field `sound` of its description. As plain data:
-- the kit asks it whether there is such a role, and the sound part of the compiler goes by the role of a word, never by
-- its name. So no role is called like a word of an app (tests/language.lua sees to that). { a role, what it is }
-- only: a word with it is nothing outside of a sound, and is told there. That goes for all settings with a role too
return {
  word = {
    { "turn", "the time from one sample to the next", only = true },
    { "control", "a value that somebody turns while it plays", only = true },
    { "store", "keeps what was put in, for as long as it says", only = true },
    { "past", "what was put into a store some time ago", only = true },
    { "hiss", "chance, another number for each sample", only = true },
    { "share", "how much of the way to go in one sample, so that all above a pitch gets quieter", only = true },
    { "sine", "the sine of an angle in degrees" },
    { "cosine", "the cosine of an angle in degrees" },
    { "square root", "the number that gives this one when multiplied by itself" },
    { "without minus", "the number without its minus" },
    { "logarithm", "of the first number, to the base of the second" },
    { "left over", "what is left over when one number is divided by another" },
    { "softened", "what is loud gets rounded off", only = true },
    { "least", "the smallest of a list" },
    { "most", "the biggest of a list" },
    { "whole", "the nearest whole number" },
    { "own part", "worked out by a C++ part of whoever made the app: `made_of` says which" },
  },
  setting = {
    { "each side", "what comes in and goes out, for each side by itself" },
    { "left side", "what comes in and goes out on the left" },
    { "right side", "what comes in and goes out on the right" },
  },
}
