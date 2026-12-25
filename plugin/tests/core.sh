#!/bin/bash
# Does a private core give the example a look, a licence and a sound of its own, and is nothing missing without one? The core is made up: `plumtree`, in core/.
# A minute. Names two pictures at the end. Ends with 1 if anything is wrong.
cd "$(dirname "$0")/../.." || exit 1
. plugin/tests/build.sh
D=$(mktemp -d) || exit 1; C="$(cd "${TMPDIR:-/tmp}" && pwd -P)/tell core of the tests"; trap 'rm -rf "$D" "$C"' EXIT      # outside of this repo, and always there, so nothing is built twice
mkdir -p "$C"; rsync -a --delete "$HERE/core/" "$C/"; printf '{"path": "%s"}\n' "$C" > "$D/core.json"
with() { GSDF_CORE_FILE="$D/core.json" "$@"; }
ONE=(-DCMAKE_OSX_ARCHITECTURES="$(uname -m)"); ALL="SmallEcho SmallEchoVST3 SmallEchoAU"
release && host || exit 1

# ---------------------------------------------------------------- the builds
copy() { mkdir -p "$OUT/core/$1"; rsync -a --delete plugin/example/ "$OUT/core/$1/"; }
copy example; copy plum; copy unasked
sed -i '' -E 's/^  sound \+= .*/  sound = plum ((sound + darker * amount) * 2)/' "$OUT/core/plum/src/sound.tell"
is "a line with \`plum\`" "$(grep -c '= plum ' "$OUT/core/plum/src/sound.tell")" 1
for f in "$OUT/core/unasked/src/"{plugin.cpp,face.h}; do sed -i '' '/^#if __has_include(<plugin_core/,/^#endif/d' "$f"; done
is "an example that never asks for a core" "$(cat "$OUT/core/unasked/src/"* | grep -c 'plugin_core') $(cat plugin/example/src/* | grep -c '__has_include(<plugin_core/')" "0 3"
both() { with built "core $1 tuning" "$OUT/core/$1" "$ALL" -DGSDF_TUNING_CONTROLS=ON "${ONE[@]}" && with built "core $1 release" "$OUT/core/$1" "$ALL" -DGSDF_TUNING_CONTROLS=OFF "${ONE[@]}"; }
both example > "$D/1" 2>&1 & a=$!; both plum > "$D/2" 2>&1 & b=$!; built "core unasked" "$OUT/core/unasked" "$ALL" > "$D/3" 2>&1 & c=$!
wait $a && wait $b && wait $c || { cat "$D"/[123]; exit 1; }

# ---------------------------------------------------------------- without it
for f in "${FORMATS[@]}"; do is "$f without a core: byte for byte as if nobody had asked for one" "$(cmp "$(inside "$OUT/release/$f")" "$(inside "$OUT/core unasked/$f")" && echo same)" same; done
built "core missing" "$OUT/core/plum" SmallEcho_tell > "$D/said"
is "without a core there is no \`plum\`" "$? $(grep -c "^sound\.tell:$(grep -n '= plum ' "$OUT/core/plum/src/sound.tell" | cut -d: -f1): .*\`plum\`" "$D/said")" "1 1"; grep '^sound\.tell' "$D/said" | sed 's/^/     /'
is "no name of it in the example or in plugin/" "$(grep -rilE 'plum' plugin/example plugin/*.h plugin/*.cpp plugin/*.lua plugin/*.cmake)" ""

# ---------------------------------------------------------------- the sound
TURNS="gap@1000=50,again@4000=85,bright@7001=900,amount@9000=80,reset@15000,gap@16000=20,again@17000=0"
"$LUA" "$HERE/input.lua" 48000 "$D/in" || exit 1
play() { "$HOST" play "$OUT/$1" 48000 "$2" 2 "$D/${4-in}" "$5" "$D/$3" || bad=1; }
for f in "${FORMATS[@]}"; do for b in 64 any; do
  for n in example plum; do
    for w in tuning release; do play "core $n $w/$f" $b "$n $w" in "$TURNS"; done
    cmp -s "$D/$n tuning" "$D/$n release" && ok "$f, $n, blocks of $b: tuning build and release give the same bits" || fail "$f, $n, blocks of $b: the release is another sound"
  done
  play "release/$f" $b without in "$TURNS"
  ! cmp -s "$D/example release" "$D/without" && ! cmp -s "$D/plum release" "$D/example release" && [ -s "$D/without" ] && ok "$f, blocks of $b: with the core it is another sound, and with \`plum\` one more" || fail "$f, blocks of $b: the core isn't heard"
done; done

# ---------------------------------------------------------------- the licence: 31 seconds of a steady level, and one of them has to be silent
echo 'local f = io.open(arg[1], "wb"); f:write((string.pack("<dd", 0.25, 0.25):rep(31 * 48000))); f:close()' | "$LUA" - "$D/long"
silence() {                                                          # how many samples are 0 on both sides, how many of these lie in one row, and is it from 29 s on
  echo 'local s = io.open(arg[1], "rb"):read("a"); local n, first, last = 0
    for i = 0, #s // 8 - 1 do if s:sub(i * 8 + 1, i * 8 + 8) == ("\0"):rep(8) then n = n + 1; first = first or i; last = i end end
    print(n, first and last - first + 1 or 0, first and first >= 29 * 48000 and first < 30 * 48000 and "from 29 s on" or "never")' | "$LUA" - "$1" | tr '\t' ' '
}
for f in "${FORMATS[@]}"; do for w in "core example tuning" "core example release" release; do
  play "$w/$f" 512 out long none
  want="48000 48000 from 29 s on"; [ "$w" != release ] || want="0 0 never"
  is "$f, $w: how much is silent" "$(silence "$D/out")" "$want"
done; done

# ---------------------------------------------------------------- the look
face() {                                                             # name of the picture, and the core's include folder if there is one
  xcrun clang++ -std=c++17 -O1 -DTELL_ADD_SOUND=1 -I"$OUT/release/SmallEcho-tell" -Iplugin/example -Iplugin/example/parts -I"$SDK/include" -I"$SDK/third_party/clap/include" "${@:2}" "$HERE/face.cpp" \
    -framework Cocoa -framework AudioToolbox -framework CoreAudio -framework CoreMIDI -framework QuartzCore -o "$D/face $1" > "$D/said" 2>&1 && "$D/face $1" "$OUT/core/$1.png" || { fail "no picture: $1"; grep -A4 -E 'error|ndefined' "$D/said" | head -20; }
}
face "without a core"; face "with a core" -I"$C/include"
size() { sips -g pixelWidth -g pixelHeight "$1" | sed -n 's/.*pixel[A-Za-z]*: //p' | paste -sd ' ' -; }
is "the pictures: with the core it is 40 points wider" "$(size "$OUT/core/without a core.png") $(size "$OUT/core/with a core.png")" "800 380 880 380"
echo "Look at these: with a core, without a core in $OUT/core"
[ $bad = 0 ] && echo "plugin core: all ok in $SECONDS s" || echo "plugin core: FAILED"; exit $bad
