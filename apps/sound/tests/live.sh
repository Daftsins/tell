#!/bin/bash
# what plays a sound in the window and in a plugin, without speakers: builds mac/live.cpp alone, hears each program at three rates and in blocks of four sizes,
# compares it with what render.lua gives, a sound with a C++ part (parts/warm.h) with the C++ of the same sound, and tries what the compiler must refuse. Ends with 1 if anything is wrong. Takes some 60 s.   bash apps/sound/tests/live.sh
cd "$(dirname "$0")/../../.." || exit 1
LUA=.luas/bin/lua5.4; LIB=.luas/lua5.4; [ -x "$LUA" ] && [ -f $LIB/liblua.a ] || bash tests/get-luas.sh || exit 1
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; bad=0
MAC=apps/sound/mac; HERE=apps/sound/tests; PARTS=(-I$HERE/parts); HOW=(-std=c++20 -target arm64-apple-macosx13.0 -Wall -Wextra -Wfunction-effects -Werror -ffp-contract=off -isystem "$LIB" "-I$D")
said() { if [ "$2" = 0 ]; then echo "ok   $1"; else bad=1; echo "FAIL $1"; [ -z "$3" ] || head -${4:-12} "$3"; fi; }
build() { local to=$1; shift; xcrun clang++ "${HOW[@]}" "${PARTS[@]}" "$@" $MAC/live.cpp $HERE/live.cpp $LIB/liblua.a -o "$D/$to" > "$D/$to.txt" 2>&1; }

# for each program its Lua, the names of its knobs, and for each rate the usual turns, what comes out and what it says. All as render.lua does it
cat > "$D/write.lua" << 'END'
local to, rate = arg[1], tonumber(arg[2])
local H = dofile("tests/host.lua")
H.out = print
dofile("tests/harness.lua")(H)
local R = dofile("apps/sound/tests/render.lua")
local function put(name, text) local f = assert(io.open(to .. "/" .. name, "wb")); f:write(text); f:close() end
local function raw(left, right)
  local r = {}
  for i = 1, #left do r[i] = string.pack("<dd", left[i], right[i]) end
  return table.concat(r)
end
local function made(name, source, vocabulary)
  local ok, line, text = H.compiler.compile(source, vocabulary or H.vocabulary("sound"))
  local sound = assert(ok and line.sound, name .. ": " .. tostring(text))
  local names = {}
  for i, k in ipairs(sound.knobs) do names[i] = k.name .. "\n" end
  return sound.lua, table.concat(names), sound
end
-- what a plugin does with its knobs: where each begins, as a line `NUMBER 0 VALUE`, and when it is turned
local function turned(name, knobs, n)
  local first, turns, lines = R.begins(knobs), R.usual(knobs, n), {}
  for i, value in ipairs(first) do first[i] = ("%d 0 %a\n"):format(i, value) end
  for i, t in ipairs(turns) do lines[i] = ("%d %d %a\n"):format(t.knob, t.at, t.value) end
  put(name .. "-" .. rate .. ".first", table.concat(first))
  put(name .. "-" .. rate .. ".turns", table.concat(lines))
  return turns
end
-- an app with a word that a C++ part works out, and a sound that has it three times, once under an `if`
local PARTED = { ["parted/words"] = { name = "parted", kit = 2, uses = { "sound" }, setup = function(app)
  app.word { name = "warm", help = "Rounds it off.", example = "sound = warm sound 2", takes = { { "number", "number" }, { "strength", "number" } }, gives = "number",
    sound = "own part", made_of = "warm.h Warm", run = function() end }
end } }
local WARMED = [[
strength = knob 2 1 8
amount = knob 50% 0% 100%
last = 0
every sample
  last += (sound - last) * follow 3000
  dry = sound
  sound = (warm last strength) * amount + (warm dry 2) * (1 - amount)
  if dry > 0.1
    sound += (warm dry 1) * 0.5
]]
local parted = H.module("host").runtime({ apps = { "parted" } }, function(path) return PARTED[path] or H.file("apps/" .. path) end).vocabulary
local list = {}
for _, path in ipairs(H.files("apps/sound/programs", ".tell")) do
  local name = path:match("([^/]+)%.tell$")
  list[#list + 1] = name .. "\n"
  if not rate then
    local lua, names = made(name, H.source(path))
    put(name .. ".lua", lua); put(name .. ".names", names)
  else
    local sound = H.sound("sound", H.source(path))
    local left, right, n = R.input(rate)
    local turns = turned(name, sound.knobs, n)
    local out_left, out_right, said = R.render(sound, rate, 64, turns, left, right)
    put(rate .. ".in", raw(left, right))
    put(name .. "-" .. rate .. ".out", raw(out_left, out_right))
    put(name .. "-" .. rate .. ".begun", raw(R.render(sound, rate, 64, turns, left, right, R.begins(sound.knobs))))
    local order, told = {}, {}
    for l in pairs(said) do order[#order + 1] = l end
    table.sort(order)
    for i, l in ipairs(order) do told[i] = ("%d %s\n"):format(l - sound.before, said[l]) end
    put(name .. "-" .. rate .. ".said", table.concat(told))
  end
end
local lua, names, sound = made("warmed", WARMED, parted)
if rate then turned("warmed", sound.knobs, select(3, R.input(rate))) return end
put("warmed.lua", lua); put("warmed.names", names); put("made.h", H.compiler.cpp(sound, "Warmed"))
put("list", table.concat(list))
local SMALL = {
  ["half"] = { "", "sound = 0.5" }, ["quarter"] = { "", "sound = 0.25" }, ["third"] = { "", "sound *= 0.3" },
  ["runaway"] = { "tape = memory 1ms", "old = ago tape 1ms\n  tape += sound + old * 1.5\n  sound = old" },
  ["amount"] = { "amount = knob 0.5 0 1", "sound = amount" }, ["other-name"] = { "loudness = knob 0.5 0 1", "sound = loudness" },
  ["amount-other-start"] = { "amount = knob 0.25 0 1", "sound = amount" }, ["amount-smaller"] = { "amount = knob 0.5 0 0.6", "sound = amount" },
  ["amount-as-time"] = { "amount = knob 300ms 0s 1s", "sound = amount / 1s" },
}
for name, x in pairs(SMALL) do
  local lua, names = made(name, x[1] .. "\nevery sample\n  " .. x[2] .. "\n")
  put(name .. ".lua", lua); put(name .. ".names", names)
end
END
"$LUA" "$D/write.lua" "$D" > "$D/write.txt" 2>&1; said "the programs become Lua, and one C++" $? "$D/write.txt"; jobs=()      # first: the builds need made.h
for rate in 44100 48000 96000; do "$LUA" "$D/write.lua" "$D" $rate > "$D/write-$rate.txt" 2>&1 & jobs+=($!); done
build live -O2 & a=$!
build careful -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined & b=$!
build threads -O1 -g -fsanitize=thread & c=$!
fine=0; for j in "${jobs[@]}"; do wait "$j" || fine=1; done; cat "$D"/write*.txt > "$D/written"; said "render.lua has played all programs" $fine "$D/written"
wait $a; said "it builds without a warning" $? "$D/live.txt"; wait $b; said "and with a look at its memory" $? "$D/careful.txt"; wait $c; said "and with a look at its threads" $? "$D/threads.txt"
[ $bad = 0 ] || { echo FAILED; exit 1; }

jobs=(); runs=()
run() { local name=$1; shift; perl -e 'alarm 100; exec @ARGV; exit 127' "$@" > "$D/$name.run" 2>&1 & jobs+=($!); runs+=("$name"); }
for rate in 44100 48000 96000; do for block in 1 64 512 any; do run "$rate-$block" "$D/live" "$D" $rate $block; done; done
run "every byte and every sum is right" "$D/careful" "$D" 44100 any
run "two threads never touch the same" "$D/threads" "$D" threads
for i in "${!jobs[@]}"; do wait "${jobs[$i]}"; code=$?; f="$D/${runs[$i]}.run"; name=$(grep -E 'checks, [0-9]+ failed$' "$f"); said "${name:-${runs[$i]}}" $code "$f"; done
"$D/live" "$D" slow > "$D/slow.run" 2>&1; said "$(tail -1 "$D/slow.run")" $? "$D/slow.run"      # alone: it looks at the clock

# a copy of mac/ with one line changed
broken() {                                                           # folder, file, what sed does to it
  mkdir "$D/$1" "$D/$1/mac" "$D/$1/tests" && cp $MAC/{live,rules,swap}.h $MAC/live.cpp "$D/$1/mac/" && cp $HERE/live.cpp "$D/$1/tests/" && sed "$3" "$MAC/$2" > "$D/$1/mac/$2"
  ! cmp -s "$MAC/$2" "$D/$1/mac/$2" || { echo "$2 has no such line any more" > "$D/$1.txt"; return 1; }
}
build_broken() { local to=$1; shift; xcrun clang++ "${HOW[@]}" "${PARTS[@]}" "$@" "$D/$to/mac/live.cpp" "$D/$to/tests/live.cpp" $LIB/liblua.a -o "$D/$to/live" > "$D/$to.txt" 2>&1; }
notices() { grep -q "$2" "$D/$1.out"; said "noticed: $3" $? "$D/$1.out"; }
broken nofade swap.h 's/old = now; now = x; cross.at = 0;/old = now; now = x;/' && build_broken nofade -O2 && { "$D/nofade/live" "$D" 48000 64 > "$D/nofade.out" 2>&1; notices nofade "FAIL.*from echo to filter" "a swap without the fade"; } || said "a swap without the fade can be built" 1 "$D/nofade.txt"
broken racy live.cpp 's/if (rests()) sounds.settle();/sounds.settle();/' && build_broken racy -O1 -g -fsanitize=thread &&
  { (TSAN_OPTIONS=halt_on_error=1 perl -e 'alarm 30; exec @ARGV; exit 127' "$D/racy/live" "$D" threads > "$D/racy.out" 2>&1; true) 2> /dev/null; notices racy "data race" "a load that doesn't wait until nobody plays"; } || said "a race can be built" 1 "$D/racy.txt"
broken touches live.cpp 's/^    if (rests()) return;$//' && build_broken touches -O1 -g -fsanitize=thread &&
  { (TSAN_OPTIONS=halt_on_error=1 perl -e 'alarm 60; exec @ARGV; exit 127' "$D/touches/live" "$D" threads > "$D/touches.out" 2>&1; true) 2> /dev/null; notices touches "data race" "values of a plugin that touch a sound while it rests"; } || said "that can be built" 1 "$D/touches.txt"

# what may not stand on the audio thread is refused, wherever it stands but in the one place that has a reason
refused() {                                                          # what it is, a line of live.cpp, what goes before that line
  sed "s|^\( *\)$2|\1$3 &|" $MAC/live.cpp > "$D/broken.cpp"; cmp -s $MAC/live.cpp "$D/broken.cpp" && { said "$1: there is no line \`$2\` any more" 1; return; }
  xcrun clang++ "${HOW[@]}" -I$MAC -fsyntax-only "$D/broken.cpp" > "$D/refused" 2>&1; [ $? -ne 0 ] && grep -q "Wfunction-effects" "$D/refused"; said "the compiler refuses $1" $? "$D/refused"
}
refused "malloc in a block" 'sounds.take();' 'std::free(std::malloc(8));'
refused "a list that grows" 's.took = 0;$' 's.whys.push_back("x");'
refused "Lua outside of its place" 'bool ended = false;' 'lua_gc(now.lua, LUA_GCCOLLECT);'
mkdir "$D/waits" && sed 's|^    still = still|    delete new int(5);\n&|' $HERE/parts/warm.h > "$D/waits/warm.h"
xcrun clang++ "${HOW[@]}" "-I$D/waits" -fsyntax-only $HERE/live.cpp > "$D/refused" 2>&1; [ $? -ne 0 ] && grep -q "Wfunction-effects" "$D/refused"; said "the compiler refuses a C++ part that asks for memory in a sample" $? "$D/refused"
[ "$(grep -c 'diagnostic ignored' $MAC/live.cpp)" = 1 ]; said "and there is one such place" $?
grep -nE '#(include|import) *<(Foundation|AppKit|mach|os/|Core|AV|libkern)' $MAC/live.h $MAC/live.cpp $MAC/swap.h $MAC/rules.h > "$D/names"; [ ! -s "$D/names" ]; said "nothing of this Mac in it" $? "$D/names"
[ $bad = 0 ] || { echo FAILED; exit 1; }
echo "live: all ok in $SECONDS s"
