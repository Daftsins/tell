-- What every word that takes two numbers says about `random 1, 6` and `random 1-6`: it stands beside its `takes`. No
-- word is brought here.
return {
  { typed = "VALUE , NUMBER END", says = "No commas needed: ", write = "1 3" },
  { typed = "1 - NUMBER", says = "Write both numbers with a space: ", write = "1 3" },
}
