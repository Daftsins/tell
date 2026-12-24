-- Letters beyond a to z, for the words about lists and texts: big and small, their order, and the letter of a number.

-- A letter with a mark counts as the plain one, and only č, ř, š and ž are letters of their own, right after it, as in
-- Czech, Slovak and Croatian dictionaries. The pairs of Latin-1 and Latin Extended-A, by their plain letter.
local PLAIN = {}
local MARKED = "a:àáâãäåāăą c:çćĉċč d:ďđ e:èéêëēĕėęě g:ĝğġģ h:ĥħ i:ìíîïĩīĭįı j:ĵ k:ķ l:ĺļľŀł n:ñńņňŋ "
  .. "o:òóôõöøōŏő r:ŕŗř s:śŝşšß t:ţťŧ u:ùúûüũūŭůűų w:ŵ y:ýÿŷ z:źżž"
for plain, marked in MARKED:gmatch("(%a):(%S+)") do
  for c in marked:gmatch("[\194-\244][\128-\191]*") do PLAIN[c] = plain end
end
-- after every plain letter
for c, plain in pairs { ["č"] = "c", ["ř"] = "r", ["š"] = "s", ["ž"] = "z" } do PLAIN[c] = plain .. "\127" end

-- the small and the big one of a letter by its number in Unicode
local function both(n)
  if n >= 0xC0 and n <= 0xFE and n ~= 0xD7 and n ~= 0xF7 and n ~= 0xDF then
    if n >= 0xE0 then return n, n - 32 end
    return n + 32, n
  end
  if n == 0xFF or n == 0x178 then return 0xFF, 0x178 end
  local odd = n % 2 == 1
  if n >= 0x139 and n <= 0x148 or n >= 0x179 and n <= 0x17E then
    if odd then return n + 1, n end
    return n, n - 1
  end
  if n >= 0x100 and n <= 0x177 and n ~= 0x130 and n ~= 0x131 and n ~= 0x138 and n ~= 0x149 then
    if odd then return n, n - 1 end
    return n + 1, n
  end
  return n, n
end
local function cased(s, up)                                          -- big or small letters, those with a mark too
  s = up and s:upper() or s:lower()
  return (s:gsub("([\195-\197])([\128-\191])", function(a, b)
    local small, big = both((a:byte() - 192) * 64 + b:byte() - 128)
    local r = up and big or small
    return string.char(192 + math.floor(r / 64), 128 + r % 64)
  end))
end
local function key(s)                                                -- what a text is put in order by, first and second
  s = cased(s)
  return (s:gsub("[\194-\244][\128-\191]*", PLAIN)), s
end
local function letter(n)                                             -- in UTF-8
  local function low(by) return 128 + math.floor(n / by) % 64 end
  if n < 0x80 then return string.char(n) elseif n < 0x800 then return string.char(192 + math.floor(n / 64), low(1)) end
  if n < 0x10000 then return string.char(224 + math.floor(n / 4096), low(64), low(1)) end
  return string.char(240 + math.floor(n / 262144), low(4096), low(64), low(1))
end
return { cased = cased, key = key, letter = letter }
