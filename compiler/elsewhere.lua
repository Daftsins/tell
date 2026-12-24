-- What people bring from other languages, and what it is in Tell: signs and words. Asked for one, it gives nothing, or
--   says: what to say. Without it there is only "isn't Tell"
--   write: what stands there in Tell
--   compares: a sign that compares two values
--   value: a word that stands for a value elsewhere, so it isn't meant as a text
--   rest: "as it is", or "in brackets" if it holds an `and`: what came after it can stay behind `write`.
--     under: only if the line has lines under it. alone: also if nothing came after it. lead: said before that line
return function(need)
local language = need("language")

local IS, IS_NOT = "To compare, write `is`.", "To compare, write `is not`."
local TEACH = { says = "Teach your own word: teach explode", write = "teach", rest = "as it is",
  lead = "To teach a word of your own: " }
local function sign(says, write, compares) return { says = says, write = write, compares = compares } end
local function just(write, more)                                     -- `return 5` is `give 5`
  local r = { says = ("Write `%s`."):format(write), write = write, rest = "as it is" }
  for k, v in pairs(more or {}) do r[k] = v end
  return r
end
local LOOP = just("repeat", { under = true })
local SCORE, NO_ME = { says = "Just write `score = 0`." },
  { says = "Leave it out: a thing's lines are already about that thing.", value = true }
local TRY_ELSE = { says = "Write `else`, right under the lines of the `try`." }

local SIGNS = {
  ["== ==="] = sign(IS, "is", true), ["!= !== ~= <> ≠"] = sign(IS_NOT, "is not", true),
  ["=>"] = sign("Write `>=`.", ">=", true), ["=<"] = sign("Write `<=`.", "<=", true),
  ["&&"] = sign("Write `and`.", "and"), ["||"] = sign("Write `or`.", "or"), ["!"] = sign(nil, "not"),
  ["×"] = sign("Write `*`.", "*"), ["÷"] = sign("Write `/`.", "/"),
  ["++"] = sign("Write `+= 1`."), ["**"] = sign("For a power, write `^`: `2 ^ 3`"),
  [";"] = sign("One line does one thing. No `;` needed."),
  ["{"] = sign("Curly brackets only go inside text: \"score {score}\"."),
  ["["] = sign("A list is just commas: 3, 5, 8"),
  [".."] = sign("To put a value in a text: \"score {score}\"."),
  [":"] = sign("No `:` needed. Put the lines that belong to this one under it, moved in."),
}
local WORDS = {
  ["for"] = { says = "Write `repeat 10`, or `each coin`." }, ["foreach"] = { says = "Write `each`." },
  ["function def define func to"] = TEACH,
  ["end"] = { says = "No `end` needed. Moving the lines in is enough." }, ["then"] = { says = "No `then` needed." },
  ["return"] = just("give"), ["elseif elif"] = just("else if"), ["otherwise"] = { says = "Write `else`." },
  ["loop always"] = LOOP, ["forever"] = just("repeat", { under = true, alone = true }),
  ["do"] = { write = "repeat", rest = "as it is", under = true, lead = "Write `repeat`: " },
  ["break"] = { says = "Write `stop`." },
  ["catch except"] = TRY_ELSE,
  ["unless"] = just("if not", { rest = "in brackets" }),
  ["until"] = just("while not", { rest = "in brackets", under = true }), ["on whenever"] = just("when"),
  ["after"] = { says = "First `wait 2s`. What comes after goes on the next line, not moved in." },
  ["var let local"] = SCORE,
  ["true"] = { says = "Write `yes`.", value = true }, ["false"] = { says = "Write `no`.", value = true },
  ["nil"] = { says = "Write `nothing`.", value = true }, ["self this"] = NO_ME,
}
local function each_by_itself(list)
  local r = {}
  for names, x in pairs(list) do for name in names:gmatch("%S+") do r[name] = x end end
  return r
end
local signs, words = each_by_itself(SIGNS), each_by_itself(WORDS)

local function word(v) return not language[v] and words[v] or nil end      -- one that Tell has itself is none of these
local function told(v)
  local x = word(v)
  return x and x.says and ("`%s` isn't Tell. %s"):format(v, x.says) or nil
end

return { sign = function(v) return signs[v] end, word = word, told = told }
end
