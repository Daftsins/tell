#!/bin/bash
# Is what was heard while tuning what is shipped, to the last bit? The tuning build and the release of one file, both played by host.cpp: the example and each of
# apps/sound/programs, in CLAP, VST3 and AU, at three rates, in blocks of 64, 511 and any length, with turns and a reset. Then a file that is changed while it plays,
# projects that go from one build to the other, what can be read in the release, and three releases with a mistake in them that have to be noticed.
# Four minutes, and one when all is built already. Ends with 1 if anything is wrong. The sound is worked out in Lua, which counts as too slow if three blocks in a row
# take longer than they last. So only three play at once, whoever else is busy, and it runs alone: with 14 at once on 14 processors the dearest one fell silent
# (tried 2026-12-24). A bounce in a DAW has no such limit; window.sh tries that.
cd "$(dirname "$0")/../.." || exit 1
. plugin/tests/build.sh
D=$(mktemp -d) || exit 1; trap 'rm -rf "$D"' EXIT; ONE=(-DCMAKE_OSX_ARCHITECTURES="$(uname -m)"); ALL="SmallEcho SmallEchoVST3 SmallEchoAU"
some() { local most=$1; shift; while [ "$(jobs -rp | wc -l)" -ge "$most" ]; do sleep 0.02; done; "$@" & }
release && host || exit 1

# ---------------------------------------------------------------- the builds
folder() {                                                           # a copy of the example with this sound in it
  local to="$OUT/same/$1"; mkdir -p "$to"; rsync -a --delete --exclude /src/sound.tell --exclude /src/settings.txt plugin/example/ "$to/"
  cmp -s "$2" "$to/src/sound.tell" || { cp "$2" "$to/src/sound.tell"; rm -f "$to/src/settings.txt"; }
  [ -f "$to/src/settings.txt" ] || [ "$1" != "small echo" ] || cp plugin/example/src/settings.txt "$to/src/"
}
both() {                                                             # first the tuning build, which gives new knobs their places
  built "same $1 tuning" "$OUT/same/$1" "$ALL" -DGSDF_TUNING_CONTROLS=ON "${ONE[@]}" && built "same $1 release" "$OUT/same/$1" "$ALL" -DGSDF_TUNING_CONTROLS=OFF "${ONE[@]}"
}
NAMES=("small echo"); folder "small echo" plugin/example/src/sound.tell
for f in apps/sound/programs/*.tell; do n=$(basename "$f" .tell); NAMES+=("$n"); folder "$n" "$f"; done
for n in "${NAMES[@]}"; do some 4 both "$n" > "$D/built $n" 2>&1; done; wait; cat "$D"/built*; ! grep -q . "$D"/built* || exit 1

# ---------------------------------------------------------------- the same bits
for r in 44100 48000 96000; do "$LUA" "$HERE/input.lua" $r "$D/in $r" || exit 1; done
turns() {                                                            # each knob is turned at a sample of its own, all begins again, and then some once more
  "$HOST" places "$1" | awk -F '\t' '$1 != "Bypass" && $2 != $3 { n++; printf "%s%s@%d=%.6g,%s@%d=%.6g", (n > 1 ? "," : ""), $1, 500 + 777 * n, $2 + ($3 - $2) * 0.8, $1, 9000 + 777 * n, $2 + ($3 - $2) * (n % 2 ? 0.1 : 0.4) }
    END { printf "%sreset@15000", (n ? "," : "") }'
}
play() { "$HOST" play "$OUT/same $1/$2" "$3" "$4" "$5" "$D/in $3" "$6" "$7" ${8+"$8"} 2> "$7.txt" || { cat "$7.txt"; rm -f "$7"; }; }
for n in "${NAMES[@]}"; do
  t=$(turns "$OUT/same $n release/SmallEcho.clap"); echo "$t" > "$D/turns $n"
  for r in 44100 48000 96000; do for b in 64 511 any; do for f in "${FORMATS[@]}"; do for w in tuning release; do some 3 play "$n $w" "$f" $r $b 2 "$t" "$D/$n $r $b $f $w"; done; done; done; done
  for w in tuning release; do some 3 play "$n $w" SmallEcho.clap 48000 any 1 "$t" "$D/$n one $w"; some 3 play "$n $w" SmallEcho.clap 48000 any 2 none "$D/$n none $w"; done
done; wait
silent() { [ "$(LC_ALL=C tr -d '\0' < "$1" | wc -c)" -eq 0 ]; }
for n in "${NAMES[@]}"; do
  same=0; other=0
  for f in "$D/$n "*" release"; do
    if [ -s "$f" ] && cmp -s "$f" "${f% release} tuning"; then same=$((same + 1)); else other=$((other + 1)); echo "     not the same: $(basename "${f% release}")"; fi
    silent "$f" && fail "$(basename "$f") is silent, so nothing is proven"
  done
  is "$n: the tuning build and the release, $same times, with $(tr ',' '\n' < "$D/turns $n" | wc -l | tr -d ' ') turns" "$other $same" "0 29"
done
cmp -s "$D/small echo none release" "$D/small echo 48000 any SmallEcho.clap release" && fail "the turns change nothing" || ok "the turns are heard"

# ---------------------------------------------------------------- tuned while it plays, and then shipped
S="$OUT/same/small echo/src"; NEXT="$D/next.tell"; TURNS="gap@0=50,again@4000=85,bright@7001=900,amount@9000=80,reset@15000,again@17000=0"
sed -E 's/^gap = knob 300ms/gap = knob 250ms/; s/^(tapeloop = .*)$/depth = knob 0.8 0 1\
\1/; s/^  sound \+= .*/  sound += darker * amount * depth/' plugin/example/src/sound.tell > "$NEXT"
is "another first number, another line and a new knob" "$(diff plugin/example/src/sound.tell "$NEXT" | grep -c '^>')" 3
cp "$S/settings.txt" "$D/settings"
play "small echo tuning" SmallEcho.clap 48000 64 2 "$TURNS" "$D/as it was"
TELL_NEXT="$NEXT" TELL_FILE="$S/sound.tell" play "small echo tuning" SmallEcho.clap 48000 64 2 "save@12000,$TURNS" "$D/saved"
# 12000 is in the middle of a block of 64, so it counts from 12032 on: two sides, four bytes each
at=$(cmp "$D/as it was" "$D/saved" | sed 's/.*[a-z] \([0-9]*\), line.*/\1/'); [ -n "$at" ] && [ "$at" -gt $((12032 * 8)) ] && [ "$at" -lt $((12032 * 8 + 9600)) ] && ok "a save while it plays is heard from there on, and not before" || fail "a save while it plays: the first other byte is \`$at\`"
# the old build, with the new file. The DAW still has the old first number, and the window turns it to the new one: here a hand does
for f in "${FORMATS[@]}"; do play "small echo tuning" "$f" 48000 any 2 "gap@0=250" "$D/opened $f none"; play "small echo tuning" "$f" 48000 any 2 "$TURNS" "$D/opened $f ${TURNS:0:4}"
  # and a project of a copy that never had a window: it is saved as it is heard
  "$HOST" save "$OUT/same small echo tuning/$f" "again@0=77" "$D/heard $f" && play "small echo tuning" "$f" 48000 any 2 "again@0=77" "$D/heard $f before"; done
both "small echo" || exit 1
is "the new knob has its place at the end" "$(tail -1 "$S/settings.txt")" "depth number = 0.8"
for f in "${FORMATS[@]}"; do for x in none "$TURNS"; do for w in release tuning; do play "small echo $w" "$f" 48000 any 2 "$x" "$D/$w $f ${x:0:4}"; done
  if cmp -s "$D/release $f ${x:0:4}" "$D/opened $f ${x:0:4}" && cmp -s "$D/release $f ${x:0:4}" "$D/tuning $f ${x:0:4}" && ! cmp -s "$D/release $f ${x:0:4}" "$D/as it was"; then ok "$f, ${x:0:4}: the release is what the tuning build plays, before and after it is built again"; else fail "$f, ${x:0:4}: the release of the changed file is another sound"; fi; done; done

for f in "${FORMATS[@]}"; do n=0; for w in release tuning; do play "small echo $w" "$f" 48000 any 2 none "$D/heard $f $w" "$D/heard $f"; cmp -s "$D/heard $f $w" "$D/heard $f before" && n=$((n + 1)); done
  is "$f: saved before it was built again, without a window, both play what was heard" "$n" 2; done

# ---------------------------------------------------------------- a project goes from one to the other
KNOBS="gap@0=123,again@0=77,bright@0=5000,depth@0=0.5"
for f in "${FORMATS[@]}"; do for w in tuning release; do
  o=release; [ $w = tuning ] || o=tuning
  "$HOST" save "$OUT/same small echo $w/$f" "$KNOBS" "$D/state" || bad=1
  for x in $w $o; do "$HOST" values "$OUT/same small echo $x/$f" "$D/state" > "$D/values $x"; play "small echo $x" "$f" 48000 any 2 none "$D/state $x" "$D/state"; done
  is "$f, saved by the $w and opened in the $o" "$(grep -vE '^Bypass=' "$D/values $o" | paste -sd ' ' -) $(cmp "$D/values $w" "$D/values $o" && cmp "$D/state $w" "$D/state $o" && echo same)" "gap=123 again=77 bright=5000 amount=35 depth=0.5 same"
done; done

# ---------------------------------------------------------------- what is in them
signs() {                                                            # how many signs of a tuning build are in it
  local n=0 x; for x in 'tuning build, not for giving away' 'take.lua' 'good.tell' 'Lua 5.4' 'attempt to' 'open elsewhere' "$HOME"; do LC_ALL=C grep -qaF -- "$x" "$1" && n=$((n + 1)); done; echo $n
}
for f in "${FORMATS[@]}"; do is "$f: signs of Lua, the window, or a path in the release, and in the tuning build" "$(signs "$(inside "$OUT/same small echo release/$f")") $(signs "$(inside "$OUT/same small echo tuning/$f")")" "0 7"; done
code() { local n=0 l; while IFS= read -r l; do l=$(echo "$l" | sed 's/ *--.*//;s/^ *//'); [ ${#l} -gt 8 ] && LC_ALL=C grep -qaF -- "$l" "$1" && n=$((n + 1)); done < "$NEXT"; echo $n; }      # lines of the sound. Shorter ones may stand anywhere by chance
for f in "${FORMATS[@]}"; do is "$f: lines of the code in the release" "$(code "$(inside "$OUT/same small echo release/$f")")" 0; done
cp "$(inside "$OUT/same small echo release/SmallEcho.clap")" "$D/planted"; printf 'sound += darker * amount * depth' >> "$D/planted"; is "planted, and found: a line" "$(code "$D/planted")" 1
cp "$(inside "$OUT/same small echo release/SmallEcho.clap")" "$D/planted"; printf 'tuning build, not for giving away' >> "$D/planted"; is "planted, and found: the window" "$(signs "$D/planted")" 1

# ---------------------------------------------------------------- releases with a mistake in them
# `quieter` has nothing but a knob for how loud it is, so each sample says where that stands. For the third one the echo, all the way up
planted() {                                                          # what it is, the sound, what sed does to sound.h, and the turns
  local to="$OUT/planted/$1" p="$OUT/planted $1/SmallEcho.clap"; mkdir -p "$to"; rsync -a --delete --exclude '/.*' --exclude /shell --exclude /skill ./ "$to/" || return
  sed -i '' -E "$3" "$to/plugin/sound.h"; cmp -s "$to/plugin/sound.h" plugin/sound.h && { echo "FAIL nothing to plant in sound.h: $1"; return; }
  grep -qF "HOME_DIRECTORY:INTERNAL=$PWD/.build/plugin/same/$2" "$OUT/planted $1/CMakeCache.txt" 2> /dev/null || rm -rf "$OUT/planted $1"      # one of another sound
  built "planted $1" "$OUT/same/$2" SmallEcho -DTELL_PLUGIN="$to/plugin" -DGSDF_TUNING_CONTROLS=OFF "${ONE[@]}" || return
  play "$2 tuning" SmallEcho.clap 48000 any 2 "$4" "$D/tuned $1"; play "$2 release" SmallEcho.clap 48000 any 2 "$4" "$D/shipped $1"
  "$HOST" play "$p" 48000 any 2 "$D/in 48000" "$4" "$D/out $1" && [ -s "$D/out $1" ] || { echo "FAIL it doesn't play: $1"; return; }
  cmp -s "$D/tuned $1" "$D/shipped $1" || { echo "FAIL without a mistake it isn't the same: $1"; return; }
  if cmp -s "$D/out $1" "$D/tuned $1"; then echo "FAIL planted, and not noticed: $1"; else echo "ok   planted, and noticed: $1"; fi
}
planted "without snap" quieter 's/^    if \(fresh\) inside\.snap\(\);$//' "thirdpart@0=90" > "$D/p1" 2>&1 &
planted "a block late" quieter 's/^    turn\(p\);$/    static float late[64]; static bool any = false; turn(any ? late : p); for (int i = 0; i < tell_made::places; ++i) late[i] = p[i]; any = true;/' "thirdpart@4000=90" > "$D/p2" 2>&1 &
planted "cut at 1" "small echo" 's/^      inside\.play\(both, both, static_cast<int>\(frames\)\);$/&  for (auto *s : both) for (std::size_t i = 0; i < frames; ++i) s[i] = s[i] > 1 ? 1 : s[i] < -1 ? -1 : s[i];/' "gap@0=50,again@0=80,amount@0=100,depth@0=1" > "$D/p3" 2>&1 & wait
cat "$D"/p[123]; [ "$(cat "$D"/p[123] | grep -c '^ok')" = 3 ] || bad=1
cp plugin/example/src/sound.tell "$S/sound.tell"; cp "$D/settings" "$S/settings.txt"
[ $bad = 0 ] && echo "plugin same: all ok in $SECONDS s" || echo "plugin same: FAILED"; exit $bad
