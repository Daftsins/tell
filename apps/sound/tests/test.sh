#!/bin/bash
# Is the C++ of a sound the sound that was tuned? Each program of programs/ live (its Lua, on Lua 5.4) against the C++ of `tell sound`, bit for bit, on what
# there is of computers here, and what may not happen while it plays. Then each check gets a mistake it has to notice. Ends with a table, and with 1 if
# anything is wrong. Some 45 s on an M4 Pro.
#   bash apps/sound/tests/test.sh
#   bash apps/sound/tests/test.sh --only FOLDER PROGRAM.tell...   for listen.sh: only these programs, nothing planted and no build with a look at its memory.
#                                                                 FOLDER has phrase.raw, and gets table.txt and what live and C++ make of that phrase
# play.cpp and compare.lua say what each check is, release.sh is the last column.
cd "$(dirname "$0")/../../.." || exit 1
. apps/sound/tests/build.sh
ONLY=; [ "$1" = --only ] && { ONLY=$2; shift 2; }
[ $# -gt 0 ] || set -- apps/sound/programs/*.tell
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; bad=0
NAMES=(); for f in "$@"; do NAMES+=("$(name_of "$f")"); done
said() { if [ "$2" = 0 ]; then echo "ok   $1"; else bad=1; echo "FAIL $1"; [ -z "$3" ] || grep -v ' ok$' "$3" | head -12; fi; }

# ---------------------------------------------------------------- the headers, live, and all builds at once
mkdir "$D/live" "$D/out"; programs "$D" "$@" || exit 1
release() { if [ -n "$ONLY" ]; then bash "$HERE/release.sh" --only "$@"; else bash "$HERE/release.sh"; fi > "$D/release" 2>&1; echo $? > "$D/release.code"; }
release "$@" & slow=$!

APPLE=(xcrun clang++ -std=c++17 -Wall -Wextra -Werror -Wfunction-effects)
compile() {                                                          # its name, the compiler with its flags; where the headers are if not in $D
  local to=$1; shift
  "$@" "-I${FROM:-$D}" "$HERE/play.cpp" -o "$D/$to" > "$D/$to.txt" 2>&1; echo $? > "$D/$to.code"
}
BUILDS=()
for o in 0 2 3; do for how in arm64 x86_64 x86_64-fma; do
  BUILDS+=("$how-O$o"); fma=; [ "$how" = x86_64-fma ] && fma=-mfma
  at_once compile "$how-O$o" "${APPLE[@]}" -target "${how%-fma}-apple-macosx13.0" "-O$o" $fma
done; done
if [ -z "$ONLY" ]; then
  at_once compile careful "${APPLE[@]}" -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined
  LLVM="$(brew --prefix llvm 2> /dev/null)/bin/clang++"; [ -x "$LLVM" ] || LLVM=$(ls -d /opt/homebrew/opt/llvm*/bin/clang++ /usr/local/opt/llvm*/bin/clang++ 2> /dev/null | tail -1)
  REAL=("$LLVM" -isysroot "$(xcrun --show-sdk-path)" -std=c++17 -O1 -g -fsanitize=realtime)
  [ -n "$LLVM" ] && at_once compile realtime "${REAL[@]}"
  windows=$(windows_compiler)
  [ -n "$windows" ] && at_once compile play.exe $windows -std=c++17 -O2 -Wall -Wextra -Werror -ffp-contract=off -static
fi
i=0; for f in "$@"; do for rate in 44100 48000 96000; do
  at_once eval "\"\$LUA\" $HERE/compare.lua live \"\$D/live\" $rate ${NAMES[$i]} \"\$f\" > \"\$D/live/$rate-${NAMES[$i]}.said\" 2>&1 || true"
done; i=$((i + 1)); done
if [ -n "$ONLY" ]; then i=0; for f in "$@"; do at_once "$LUA" $HERE/compare.lua phrase "$ONLY" "${NAMES[$i]}" "$f"; i=$((i + 1)); done; fi

# ---------------------------------------------------------------- a mistake for each check, made in a copy of the headers
PLANTS=()
plant() {                                                            # its name, the program it is in, what is there, what comes in its place (perl)
  local to="$D/$1"; mkdir "$to" && cp -R "$D/sound" "$D/programs.h" "$to/" || exit 1
  WAS="$3" IS="$4" perl -0pi -e 's/\Q$ENV{WAS}\E/$ENV{IS}/ or exit 1' "$to/sound/$2.h"
  if cmp -s "$D/sound/$2.h" "$to/sound/$2.h"; then bad=1; echo "FAIL $1: the header of $2 has no \`$3\` any more"; return 1; fi
}
wrong() {                                                            # one that is built and has to fail. The check and the program that notice it come before
  PLANTS+=("$1:$2"); shift
  plant "$@" && FROM="$D/$1" at_once compile "$1.built" xcrun clang++ -std=c++17 -O2
}
LOOP='for (int i = 0; i < frames; ++i) {'
if [ -z "$ONLY" ]; then
  last=${NAMES[${#NAMES[@]} - 1]}
  wrong same "a last digit" "$last" '0.10000000000000001' '0.10000000000000002'
  wrong same "a knob that glides after snap" echo 'k1 = end1;' ''
  wrong memory "a malloc" echo "$LOOP" "$LOOP { void *volatile p = std::malloc(8); std::free(p); }"
  wrong turn "a turn that waits for the next block" echo 'void turn(int i, double v) noexcept {' 'int late = -1; double then = 0.0;
  void turn(int i, double v) noexcept { late = i; then = v; }
  void now(int i, double v) noexcept {'
  perl -0pi -e 's/(  void both\(.*?)\n  \}\n\};/$1\n    if (late >= 0) { now(late, then); late = -1; }\n  }\n};/s or exit 1' "$D/a turn that waits for the next block/sound/echo.h" || said "there is no both() any more" 1
  wrong cut "a glide that counts blocks" echo 'left1 = left1 - 1.0;' 'left1 = left1 - (i == 0 ? 1.0 : 0.0);'
  wrong pace "a value that begins anew in each block" filter "$LOOP" "v1 = 0.0; $LOOP"
  wrong mode "a mode that isn't put back" warm '~usual_mode() { set(was); }' '~usual_mode() { set(0); }'
  wrong mode "tiny numbers that are 0" tiny 'usual_mode() noexcept : was(get()) { set(was &' 'usual_mode() noexcept : was(get()) { set(was | 0 &'
  at_once compile "contract.built" "${APPLE[@]}" -O2 -ffp-contract=fast
  plant "a memory read outside of it" echo 'if (p < 0) p += many1;' '' && FROM="$D/a memory read outside of it" at_once compile outside.built xcrun clang++ -std=c++17 -O1 -g -fsanitize=address,undefined
  refused() {                                                        # what may not be compiled at all: -Wfunction-effects has to say so
    plant "$1" echo "$LOOP" "$2 $LOOP" && FROM="$D/$1" at_once compile "$1.refused" "${APPLE[@]}" -include cstdio -include mutex -include thread -fsyntax-only
  }
  refused "a malloc in play" '{ void *volatile p = std::malloc(8); std::free(p); }'
  refused "a lock" '{ static std::mutex m; m.lock(); m.unlock(); }'
  refused "a wait for a file" '{ if (std::FILE *f = std::fopen("x", "r")) std::fclose(f); }'
  refused "a pause" 'std::this_thread::sleep_for(std::chrono::milliseconds(1));'
  [ -n "$LLVM" ] && FROM="$D/a malloc" at_once compile realtime.built "${REAL[@]}"
fi

# ---------------------------------------------------------------- playing
while jobs -rp | grep -qv "^$slow$"; do sleep 0.05; done
for n in "${NAMES[@]}"; do cat "$D/live/$n"-*.turns > "$D/live/$n.turns" 2> /dev/null; done
run() {                                                              # a build, a name for what it says, and how it is called
  local built=$1 to=$2; shift 2; mkdir "$D/out/$to"
  { perl -e 'alarm 100; exec @ARGV' "$D/$built" all "$D/live" "$D/out/$to" "$@"; echo $? > "$D/out/$to.code"; } > "$D/out/$to.said" 2>&1
  "$LUA" $HERE/compare.lua same "$D/live" "$D/out/$to" "${NAMES[@]}" >> "$D/out/$to.said" 2>&1 || echo 1 > "$D/out/$to.code"
  rm -rf "${D:?}/out/$to"
}
code() { cat "$D/$1.code" 2> /dev/null || echo 1; }
here=$(uname -m); rosetta=; [ "$here" != arm64 ] || ! arch -x86_64 /usr/bin/true 2> /dev/null || rosetta=1
can() { case $1 in arm64*) [ "$here" = arm64 ];; *) [ "$here" = x86_64 ] || [ -n "$rosetta" ];; esac; }
for b in "${BUILDS[@]}"; do [ "$(code "$b")" = 0 ] && can "$b" && at_once run "$b" "$b" paced; done
if [ -n "$ONLY" ]; then "$D/$here-O2" phrase "$ONLY/phrase.raw" "$ONLY/made" || bad=1
else
  [ "$(code careful)" = 0 ] && at_once run careful careful
  [ -n "$LLVM" ] && [ "$(code realtime)" = 0 ] && at_once run realtime realtime
  for p in "${PLANTS[@]}"; do at_once run "${p#*:}.built" "${p#*:}" paced; done
  at_once run contract.built contract; at_once run outside.built outside
  [ -n "$LLVM" ] && at_once run realtime.built "realtime planted"
  at_once eval '"$D/$here-O2" bits $HERE/bits.txt > "$D/bits" 2>&1; echo $? > "$D/bits.code"'
fi 2> /dev/null
wait 2> /dev/null

# ---------------------------------------------------------------- what came of it
cat "$D"/live/*.said > "$D/results"
! grep -qvE ' ok$|^[a-z]+ [^ ]+ NOTE ' "$D/results"; said "live, at 44100, 48000 and 96000: the same in blocks of 1, 64, 511, 512 and any length, and each turn is heard in its block" $? "$D/results"
for b in "${BUILDS[@]}"; do
  if [ "$(code "$b")" != 0 ]; then said "$b: it builds without a warning, and may not wait anywhere" 1 "$D/$b.txt"; echo "same $b it can't be built" >> "$D/results"
  elif ! can "$b"; then echo "     $b: built, not run on this computer"
  else cat "$D/out/$b.said" >> "$D/results"; said "$b: live and C++ are the same to the last bit, and all the other checks" "$(code "out/$b")" "$D/out/$b.said"; fi
done
if [ -z "$ONLY" ]; then
  [ "$(code careful)" != 0 ] && cp "$D/careful.txt" "$D/out/careful.said"
  said "with a look at each address and each sum" "$(code out/careful)" "$D/out/careful.said"
  if [ -z "$LLVM" ]; then echo "     RealtimeSanitizer: not built, there is no clang++ of Homebrew's llvm here"
  else [ "$(code realtime)" != 0 ] && cp "$D/realtime.txt" "$D/out/realtime.said"; said "RealtimeSanitizer finds nothing that waits" "$(code out/realtime)" "$D/out/realtime.said"; fi
  said "the C++ gets the numbers of bits.txt by itself" "$(code bits)" "$D/bits"
  if [ -z "$windows" ]; then echo "     Windows: not built, neither mingw nor zig is here"
  elif [ "$(code play.exe)" != 0 ]; then said "Windows: it builds" 1 "$D/play.exe.txt"
  else rm -rf ".build/sound for windows"; mkdir -p ".build/sound for windows" && cp "$D/play.exe" $HERE/bits.txt ".build/sound for windows/"
    said "Windows: built, NOT run. There: play.exe bits bits.txt, both are in \".build/sound for windows\"" $?; fi

  for p in "${PLANTS[@]}"; do
    check=${p%%:*}; what=${p#*:}; [ "$(code "$what.built")" = 0 ] || { said "planted: $what can't be built" 1 "$D/$what.built.txt"; continue; }
    # the program with the mistake and no other
    in=$(cd "$D" && for h in "$what"/sound/*.h; do cmp -s "$h" "sound/${h##*/}" || basename "$h" .h; done)
    grep -q "^$check $in FAIL" "$D/out/$what.said" && [ -z "$(grep ' FAIL ' "$D/out/$what.said" | cut -d' ' -f2 | grep -vx "$in")" ]
    said "planted, and noticed by \`$check\` in $in and no other: $what" $? "$D/out/$what.said"
  done
  grep -q '^same .* FAIL' "$D/out/contract.said"; said "planted, and noticed by \`same\`: -ffp-contract=fast" $? "$D/contract.built.txt"
  grep -q 'AddressSanitizer: .*overflow' "$D/out/outside.said"; said "planted, and noticed by the look at each address: a memory read outside of it" $? "$D/out/outside.said"
  for what in "a malloc in play" "a lock" "a wait for a file" "a pause"; do
    [ "$(code "$what.refused")" != 0 ] && grep -q 'Wfunction-effects' "$D/$what.refused.txt"; said "planted, and refused by the compiler: $what" $? "$D/$what.refused.txt"; done
  [ -z "$LLVM" ] || { grep -q 'RealtimeSanitizer: unsafe-library-call' "$D/out/realtime planted.said"; said "planted, and noticed by RealtimeSanitizer: a malloc" $? "$D/out/realtime planted.said"; }
fi
cat "$D/release" >> "$D/results"
[ -n "$ONLY" ] && [ "$(code release)" = 0 ] || { echo; grep -v '^release .* ok$' "$D/release"; }; [ "$(code release)" = 0 ] || bad=1
echo; "$LUA" $HERE/compare.lua table "$D/results" "${NAMES[@]}" > "$D/table" || bad=1; cat "$D/table"
[ -z "$ONLY" ] || cp "$D/table" "$ONLY/table.txt"
[ $bad = 0 ] || { echo FAILED; exit 1; }
echo "sound: all ok in $SECONDS s"
