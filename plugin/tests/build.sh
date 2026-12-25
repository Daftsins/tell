# What the tests of the plugin need, from the top folder: . plugin/tests/build.sh
# All that is built stays in .build/plugin, so the next run and the next test only do what has changed.
native() { if command -v cygpath > /dev/null; then cygpath -m "$1"; else echo "$1"; fi; }      # on Windows D:/x and not the /d/x of its bash, which no other program knows
TOP=$(native "$PWD"); LUA=.luas/bin/lua5.4; HERE=plugin/tests; OUT="$TOP/.build/plugin"; CPUS=$(sysctl -n hw.ncpu 2> /dev/null || nproc 2> /dev/null || echo 4)
SDK=$(cd ../gsdf-sdk/framework/sdk 2> /dev/null && native "$PWD") || { echo "The GSDF SDK is missing. It belongs beside Tell: ../gsdf-sdk"; exit 1; }
[ -x "$LUA" ] || { echo "Lua 5.4 is missing. Run: bash tests/get-luas.sh"; exit 1; }
command -v cmake > /dev/null || { echo "cmake is missing. Run: brew install cmake"; exit 1; }
# A private core that is registered on this computer stays out of whatever is built here
export GSDF_CORE_FILE=/nonexistent/core.json; unset GSDF_CORE_DIR
mkdir -p "$OUT"; HOST="$OUT/host"; bad=0
ok() { echo "ok   $1"; }; fail() { bad=1; echo "FAIL $1"; }
is() { if [ "$2" = "$3" ]; then ok "$1"; else fail "$1: \`$2\`, and it should be \`$3\`"; fi; }
WITH=(); command -v ninja > /dev/null && WITH=(-G Ninja)                # what makes it. windows.sh takes Visual Studio
built() {                                                            # name of the build, folder of the plugin, targets with spaces between, and what else cmake gets
  local to="$OUT/$1" from=$2 what=$3; shift 3
  { cmake -S "$from" -B "$to" "${WITH[@]}" -DTELL_PLUGIN="$TOP/plugin" -DGSDF_SDK_SOURCE="$SDK" -DTELL_LUA="$TOP/$LUA" -DTELL_LUA_AT="$OUT/tell-lua" "$@" &&
    cmake --build "$to" --config Release -j "$CPUS" --target $what; } > "$to.txt" 2>&1 || { echo "$(basename "$to") can't be built:"; grep -E -A4 'rror|sound\.tell:|settings\.txt' "$to.txt" | head -20; return 1; }
}
FORMATS=(SmallEcho.clap SmallEchoVST3.vst3 SmallEchoAU.component)
inside() { [ -d "$1" ] || { echo "$1"; return; }; case $1 in *.clap|*.vst3|*.component) local n; n=$(basename "$1"); echo "$1/Contents/MacOS/${n%.*}";; *) echo "$1";; esac; }
# A copy of the example to tune, so nobody's file is written: its name, and what else cmake gets. It is made anew, and keeps what is built
tuning() {
  local to="$OUT/tuning/$1" name=$1; shift; mkdir -p "$to"; rsync -a --delete --exclude /src/tuning plugin/example/ "$to/"; rm -rf "$to/src/tuning"
  built "tuning $name" "$to" "${TARGETS:-SmallEcho SmallEchoVST3 SmallEchoAU}" -DGSDF_TUNING_CONTROLS=ON -DCMAKE_OSX_ARCHITECTURES="$(uname -m)" "$@"
}
release() { built release plugin/example "SmallEcho SmallEchoVST3 SmallEchoAU SmallEchoApp SmallEchoRt"; }
host() {                                                             # makes $HOST from host.cpp, for both kinds of Mac
  local h="$OUT/release/SmallEcho-tell"
  [ "$HOST" -nt "$HERE/host.cpp" ] && [ "$HOST" -nt "$HERE/open.h" ] && [ "$HOST" -nt "$h/tell_made/sound.h" ] && [ "$HOST" -nt "$h/tell_made/settings.h" ] && [ "$HOST" -nt "$SDK/include/gsdf/host.h" ] && return
  xcrun clang++ -std=c++17 -O2 -ffp-contract=off -arch arm64 -arch x86_64 -mmacosx-version-min=13.0 -I"$SDK/include" -I"$SDK/third_party/clap/include" -I"$SDK/third_party/vst3" -I"$h" -Iplugin/example/parts \
    "$HERE/host.cpp" -framework AudioToolbox -framework AudioUnit -framework CoreAudio -framework CoreMIDI -framework Cocoa -o "$HOST" > "$OUT/host.txt" 2>&1 || { echo "host.cpp can't be built:"; grep -A4 error "$OUT/host.txt" | head -20; return 1; }
}

# ---------------------------------------------------------------- the bits that are written down
# sums.txt has the SHA-256 of what goes in at each rate, and of what the C++ alone makes of it. `release.sh --write` writes it, release.sh compares both kinds
# of Mac with it, and windows.sh Windows
SUMS="$HERE/sums.txt"; RATES=(44100 48000 96000)
TURNS="gap@1000=50,again@4000=85,bright@7001=900,amount@9000=80,reset@15000,gap@16000=20,again@17000=0,bright@18000=18000,amount@19000=100"
sum_of() { if command -v sha256sum > /dev/null; then sha256sum; else shasum -a 256; fi < "$1" | cut -d' ' -f1; }
sums() {                                                             # the lines of sums.txt: a plugin or `alone`, a folder to work in, and what comes before $HOST
  local plugin=$1 to=$2 r b c t turns; shift 2
  for r in "${RATES[@]}"; do "$LUA" "$HERE/input.lua" "$r" "$to/sums in $r" && echo "input $r $(sum_of "$to/sums in $r")"; done
  { for r in "${RATES[@]}"; do for b in 64 511 any; do echo "$r $b 2 turns"; done; done; echo "48000 any 1 turns"; echo "48000 any 2 none"; } | while read -r r b c t; do
    turns=$TURNS; [ "$t" = turns ] || turns=none; rm -f "$to/sums out"
    "$@" "$HOST" play "$plugin" "$r" "$b" "$c" "$to/sums in $r" "$turns" "$to/sums out" < /dev/null 2> "$to/sums said" && echo "$r $b $c $t $(sum_of "$to/sums out")" || echo "$r $b $c $t doesn't play: $(head -1 "$to/sums said")"
  done
}
written() { grep -v '^#' "$SUMS" | tr -d '\r'; }
gives_sums() { is "$1: the sums of sums.txt" "$(sums "${@:2}" | diff <(written) - | grep '^[<>]')" ""; }      # what it is, and then as for `sums`

# ---------------------------------------------------------------- what can be read in it
# The same plugin with knobs of the same names, and nothing else of the sound in it: what is in that one too is the SDK's, or what a DAW has to know
FRAME="$OUT/frame source"
frame() {
  rm -rf "$FRAME"; cp -Rp plugin/example "$FRAME" || return
  { sed -nE 's/^([a-z]+ = knob [^-]*[^- ]) *(--.*)?$/\1/p' plugin/example/src/sound.tell; printf 'every sample\n  sound *= %s\n' "$(sed -nE 's/^([a-z]+) = knob [0-9]+m?s .*/\1 \/ 1s/p; s/^([a-z]+) = knob [0-9]+%? .*/\1/p' plugin/example/src/sound.tell | paste -sd '*' - | sed 's/\*/ * /g')"; } > "$FRAME/src/sound.tell"
}
look() {                                                             # folder of builds, and their kinds. $D/frame has the frames
  local fine=0 k s; "$LUA" apps/sound/tests/read.lua --parts plugin/example/parts echo plugin/example/src/sound.tell "$1" "$D/frame" "${@:2}" > "$D/look" 2>&1 || fine=1
  # nor anything of the list of words that a tuning build has. What is in the frame too says nothing, and is told
  signs || { echo "FAIL language.lua gives no help for \`every\`" >> "$D/look"; return 1; }
  for k in "${@:2}"; do for s in "${SIGNS[@]}"; do
    holds "$1/echo-$k" "$s" || continue
    if holds "$D/frame/frame-$k" "$s"; then echo "$k: \`$s\` is in the frame too"; else fine=1; echo "FAIL $k: the list of words, \`$s\`"; fi
  done; done >> "$D/look"
  grep -q '^FAIL .*the list of words' "$D/look" && fine=1; return $fine
}
signs() { local help; help=$("$LUA" -e 'io.write(dofile("language.lua").every.help:sub(1, 20))') && [ "${#help}" = 20 ] && SIGNS=(typing suggest "$help"); }
holds() { LC_ALL=C grep -qaiF -- "$2" "$1" || LC_ALL=C grep -qaiF -- "$2" "$1.nm"; }                                  # a build, with its names in FILE.nm, and a text

# ---------------------------------------------------------------- for a REAPER, see reaper.sh and windows.sh
ends() { "$HOST" places "$1" | tr -d '\r' | awk -F '\t' '{ printf "[\"%s\"] = { %s, %s }, ", $1, $2, $3 }'; }      # least and most of each knob, for reaper.lua
turned_as() { sed -nE "s/^$2 (gap|again|bright|amount) = ([^ ]*) .*/\1@0=\2/p" "$1" | paste -sd ',' -; }       # the values that a copy has in REAPER, as turns for $HOST
