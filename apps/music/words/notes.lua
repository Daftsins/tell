-- Notes, scales and chords. A note has a name, `c#4`, and a number, as MIDI counts them: 60 is c4.
local STEP = { c = 0, d = 2, e = 4, f = 5, g = 7, a = 9, b = 11 }
local NAMES = { "c", "c#", "d", "eb", "e", "f", "f#", "g", "ab", "a", "bb", "b" }
local SCALES = { major = { 0, 2, 4, 5, 7, 9, 11 }, minor = { 0, 2, 3, 5, 7, 8, 10 }, pentatonic = { 0, 2, 4, 7, 9 },
  blues = { 0, 3, 5, 6, 7, 10 } }
local CHORDS = { [""] = { 0, 4, 7 }, m = { 0, 3, 7 }, ["7"] = { 0, 4, 7, 10 }, m7 = { 0, 3, 7, 10 },
  maj7 = { 0, 4, 7, 11 } }
local UP = { ["#"] = 1, s = 1, b = -1 }
local function number_of(name)                                       -- nothing if it isn't the name of a note
  local letter, sign, octave = name:lower():match("^([a-g])([#bs]?)(%d)$")
  return letter and STEP[letter] + (UP[sign] or 0) + (tonumber(octave) + 1) * 12
end
local function name_of(n) return NAMES[n % 12 + 1] .. (math.floor(n / 12) - 1) end

-- "c4 minor", or "c minor" for the same: { root, steps }. Nothing if there is none like it
local function scale(text)
  local root, kind = text:match("^(%S+) (%S+)$")
  local first = root and number_of(root:match("%d") and root or root .. "4")
  return first and SCALES[kind] and { root = first, steps = SCALES[kind] }
end
local function in_scale(s, k)                                        -- its k-th note, from 0
  return name_of(s.root + s.steps[k % #s.steps + 1] + 12 * math.floor(k / #s.steps))
end
local function chord(name, up)                                       -- "Cm7": its notes. Nothing if there is none
  local root, kind = name:match("^([A-G][#b]?)(.*)$")
  if not root or not CHORDS[kind] then return nil end
  local r = {}
  for i, k in ipairs(CHORDS[kind]) do r[i] = name_of(number_of(root:lower() .. "3") + k + up) end
  return r
end
local function higher(name, up)                                      -- what is no note, like `bd`, stays as it is
  local n = number_of(name)
  return n and name_of(n + up) or name
end
return { scale = scale, in_scale = in_scale, chord = chord, higher = higher }
