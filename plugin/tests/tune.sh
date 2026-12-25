#!/bin/bash
# The tuning build of the example: is a save heard in every copy, in less than a second, and a mistake in none? Does nothing wait on an audio thread, and nobody
# touch what another one has in its hands? Two minutes, and less when all is built already. Ends with 1 if anything is wrong.
# It writes only copies of the example, in .build/plugin/tuning. The part that looks at the clock runs alone.
cd "$(dirname "$0")/../.." || exit 1
. plugin/tests/build.sh
D=$(mktemp -d) || exit 1; trap 'rm -rf "$D"' EXIT
copies() {                                                           # name of the build, and what else clang gets
  local to="$OUT/copies $1" name=$1; shift
  xcrun clang++ -std=c++17 -O2 -ffp-contract=off "$@" -I"$SDK/include" -I"$SDK/third_party/clap/include" -I"$SDK/third_party/vst3" -I"$OUT/tuning $name/reference" -Iplugin/example/parts \
    "$HERE/copies.cpp" -framework AudioToolbox -framework AudioUnit -framework CoreAudio -framework CoreMIDI -framework Cocoa -o "$to" > "$D/copies $name" 2>&1 || { echo "copies.cpp can't be built:"; grep -A4 error "$D/copies $name" | head -20; return 1; }
}
made() {                                                             # a tuning build, the C++ of the same file to compare with, and copies.cpp. The first word: its name
  local name=$1; shift; local flags=("$@") more=()
  [ $# = 0 ] || more=(-DCMAKE_CXX_FLAGS="$*" -DCMAKE_C_FLAGS="$*" -DCMAKE_BUILD_TYPE=RelWithDebInfo)
  [ "$name" != unlocked ] || more+=(-DTELL_PLUGIN="$U/plugin")
  tuning "$name" "${more[@]}" || return
  mkdir -p "$OUT/tuning $name/reference/tell_made"
  "$LUA" plugin/make.lua plugin/example/src/sound.tell plugin/example/src/settings.txt "$OUT/tuning $name/reference/tell_made" --parts plugin/example/parts && copies "$name" "${flags[@]}"
}
TARGETS="SmallEcho SmallEchoVST3 SmallEchoAU SmallEchoApp SmallEchoRt" made plain > "$D/1" 2>&1 & a=$!; TARGETS=SmallEcho made threads -fsanitize=thread -g > "$D/2" 2>&1 & b=$!; TARGETS=SmallEcho made memory -fsanitize=address,undefined -fno-sanitize-recover=undefined -g > "$D/3" 2>&1 & c=$!
# planted: a watcher that loads a sound without asking for the copy
U="$OUT/planted/unlocked"; mkdir -p "$U"; rsync -a --delete --exclude '/.*' --exclude /shell --exclude /skill ./ "$U/"
sed -i '' '/hold(copy->asks);/d' "$U/plugin/tune.cpp"; cmp -s "$U/plugin/tune.cpp" plugin/tune.cpp && { echo "FAIL nothing to plant in tune.cpp"; exit 1; }
TARGETS=SmallEcho made unlocked -fsanitize=thread -g > "$D/4" 2>&1 & d=$!
wait $a && wait $b && wait $c && wait $d || { cat "$D"/[1234]; exit 1; }
sound() { echo "$OUT/tuning/$1/src/sound.tell"; }
P="$OUT/tuning plain"
# alone: they look at the clock
for f in "${FORMATS[@]}"; do
  echo "-- $f"; perl -e 'alarm 60; exec @ARGV' "$OUT/copies plain" "$P/$f" "$(sound plain)" hears > "$D/hears" 2>&1; code=$?; cat "$D/hears"; [ $code = 0 ] || fail "$f: it ended with $code"
done
"$P/SmallEchoRt" > "$D/rt" 2>&1; is "and by the SDK's look nothing takes memory, a lock or a file there" "$?" 0
tool() { gsdf kit status 2> /dev/null | sed -n "s/^$1  *\(\/.*\)/\1/p"; }; cv=$(tool clap-validator); pv=$(tool pluginval)
if [ -x "$cv" ] && [ -x "$pv" ]; then
  "$cv" validate "$P/SmallEcho.clap" > "$D/said" 2>&1; is "clap-validator" "$?" 0; [ $bad = 0 ] || grep -B12 FAILED "$D/said"
  "$pv" --strictness-level 10 --validate-in-process --validate "$P/SmallEchoVST3.vst3" > "$D/said" 2>&1; is "pluginval, strictness 10" "$?" 0
else fail "clap-validator or pluginval isn't here: gsdf kit tools"; fi
# a project that is opened while the file has a mistake, in a program of its own
one() { "$OUT/copies plain" "$P/SmallEcho.clap" "$(sound plain)" "$@" > "$D/one" 2>&1 || bad=1; cat "$D/one"; }
gives() { sed '/^every sample/,$d' plugin/example/src/sound.tell; printf 'every sample\n  tapeloop += (gap / 1s + again + bright + amount) * 0\n  darker = ago tapeloop 1ms\n  sound = %s + darker\n' "$1"; }      # as in copies.cpp
good=$(sound plain); good="${good%/*}/tuning/good.tell"
gives 0.75 > "$(sound plain)"; one first 0.75
is "its text is kept" "$(cmp "$good" "$(sound plain)" && echo same)" same
echo "every sample" > "$(sound plain)"; one first 0.75
rm "$good"; one built
rm "$(sound plain)"; one built
cp plugin/example/src/sound.tell "$(sound plain)"
# a sound of two files: a save of the other one counts too, and the kept text needs none of them
F=$(dirname "$(sound plain)"); printf 'teach half x\n  give x * 0.5\n' > "$F/tools.tell"; { echo 'use "tools"'; gives '(half 0.5)'; } > "$F/sound.tell"
one first 0.25
printf 'teach half x\n  give x *\n' > "$F/tools.tell"; one first 0.25
rm "$F/tools.tell"; one first 0.25; cp plugin/example/src/sound.tell "$F/sound.tell"

# (odr: a plugin that was unloaded and is loaded again at the same address counts as two of the same name, whatever is in it)
# with a look at the threads and at the memory: these two may run side by side, no clock is asked
TSAN_OPTIONS=halt_on_error=1 perl -e 'alarm 280; exec @ARGV' "$OUT/copies threads" "$OUT/tuning threads/SmallEcho.clap" "$(sound threads)" many > "$D/threads" 2>&1 & a=$!
ASAN_OPTIONS=detect_odr_violation=0 perl -e 'alarm 280; exec @ARGV' "$OUT/copies memory" "$OUT/tuning memory/SmallEcho.clap" "$(sound memory)" many > "$D/memory" 2>&1 & b=$!
TSAN_OPTIONS=halt_on_error=1 perl -e 'alarm 280; exec @ARGV' "$OUT/copies unlocked" "$OUT/tuning unlocked/SmallEcho.clap" "$(sound unlocked)" many > "$D/unlocked" 2>&1 & c=$!
wait $a; x=$?; wait $b; y=$?; wait $c 2> /dev/null
grep -E '^(ok|FAIL)' "$D/threads" "$D/memory" -h; cp "$D/threads" "$OUT/copies threads.txt"; cp "$D/memory" "$OUT/copies memory.txt"
[ $x = 0 ] && ok "no two threads touch the same" || { fail "threads: it ended with $x"; head -30 "$D/threads"; }
[ $y = 0 ] && ok "every byte and every sum is right" || { fail "memory: it ended with $y"; head -30 "$D/memory"; }

grep -q 'data race' "$D/unlocked" && ok "planted, and noticed: a sound that is loaded without asking for the copy" || { fail "planted, and not noticed: a race"; tail -5 "$D/unlocked"; }

# what could wait on an audio thread is refused by the compiler
grep -q -- '-Wfunction-effects' "$OUT/tuning plain/build.ninja" 2> /dev/null && ok "the compiler looks at what an audio thread does" || echo "     not looked at: this clang doesn't know -Wfunction-effects, or there is no ninja"
is "and finds nothing" "$(grep -c 'Wfunction-effects\]' "$OUT/tuning plain.txt")" 0
sed 's/^  live_values(x\.live, x\.values\.data());/  std::free(std::malloc(8));\
&/' plugin/tune.cpp > "$D/waits.cpp"; cmp -s "$D/waits.cpp" plugin/tune.cpp && fail "nothing to plant in tune.cpp"
xcrun clang++ -std=c++20 -Wfunction-effects -fsyntax-only -I"$PWD/plugin" -I"$OUT/tell-lua/lua-5.4.9/src" -include "$PWD/plugin/tune.h" -x c++ - < <(sed "s|\"\.\./apps|\"$PWD/apps|" "$D/waits.cpp") > "$D/refused" 2>&1
grep -q "must not call.*malloc.*Wfunction-effects" "$D/refused" && ok "planted, and noticed by the compiler: memory in a block" || { fail "planted, and not noticed: memory in a block"; head -5 "$D/refused"; }
[ $bad = 0 ] && echo "plugin tune: all ok in $SECONDS s" || echo "plugin tune: FAILED"; exit $bad
