#!/bin/bash
# Are the settings of a project still there when the next version has other knobs? Saves a state with the example, and opens it in versions with a new knob in
# the middle, with all knobs in another order, with a longer gap, without one, and with that one back. In CLAP, VST3 and AU. A minute, and less when all is built already.
# Then once without settings.txt, where the order of the file is the order in the DAW: that has to go wrong, or nothing is proven. Ends with 1 if anything is wrong.
cd "$(dirname "$0")/../.." || exit 1
. plugin/tests/build.sh
D=$(mktemp -d) || exit 1; trap 'rm -rf "$D"' EXIT
release && host || exit 1
version() {                                                          # name, and what sed does to the sound. Its settings.txt grows as in a tuning build
  local to="$OUT/version/$1"; mkdir -p "$to" "$D/made $1"; rsync -a --delete plugin/example/ "$to/"
  sed -E "${@:2}" plugin/example/src/sound.tell > "$to/src/sound.tell"; [ "$1" != "by file" ] || rm "$to/src/settings.txt"
  "$LUA" plugin/make.lua "$to/src/sound.tell" "$to/src/settings.txt" "$D/made $1" --parts "$to/parts" --add || return
  built "version $1" "$to" "SmallEcho SmallEchoVST3 SmallEchoAU" -DCMAKE_OSX_ARCHITECTURES="$(uname -m)"
}
# the four lines of the knobs, the other way round
order=(-e "/^gap = /{N;N;N;s/^(.*)\n(.*)\n(.*)\n(.*)\$/\4\n\3\n\2\n\1/;}")
version middle -e $'/^bright = /i\\\nextra = knob 5 0 10\n' -e 's/^  sound \+= .*/&\n  sound += extra * 0/' > "$D/1" 2>&1 & version order "${order[@]}" > "$D/2" 2>&1 &
version longer -e 's/^(gap = .* )1s /\12s /;s/^(tapeloop = memory )1s/\12s/' > "$D/5" 2>&1 &
version without -e '/^again = /d' -e 's/\* again/* 0.77/' > "$D/3" 2>&1 & version "by file" "${order[@]}" > "$D/4" 2>&1 & wait
cat "$D"/[1-5]; ! grep -q . "$D"/[1-5] || exit 1
is "the gap of the longer one" "$(grep -cE '^(gap = knob 300ms 20ms 2s|tapeloop = memory 2s)' "$OUT/version/longer/src/sound.tell")" 2
knobs() { sed -nE 's/^([a-z]+) = knob .*/\1/p' "$1/src/sound.tell" | paste -sd ' ' -; }
is "the knobs of these versions" "$(knobs plugin/example) | $(knobs "$OUT/version/middle") | $(knobs "$OUT/version/order") | $(knobs "$OUT/version/without")" \
  "gap again bright amount | gap again extra bright amount | amount bright again gap | gap bright amount"
is "a new knob goes to the end of settings.txt" "$(tail -2 "$OUT/version/middle/src/settings.txt" | paste -sd ' ' -)" "amount number % = 35 extra number = 5"

"$LUA" "$HERE/input.lua" 48000 "$D/in" || exit 1
in_() { echo "$OUT/version $1/$2"; }
values() { "$HOST" values "$1" "$2" | grep -vE '^(Bypass|extra)=' | sort | paste -sd ' ' -; }
plays() { "$HOST" play "$1" 48000 any 2 "$D/in" none "$D/$3" "$2" && [ -s "$D/$3" ]; }
ALL="again=77 amount=61 bright=5000 gap=123"; WITHOUT="amount=61 bright=5000 gap=123"
for f in "${FORMATS[@]}"; do
  s="$D/state"; "$HOST" save "$OUT/release/$f" "gap@0=123,again@0=77,bright@0=5000,amount@0=61" "$s" || exit 1
  is "$f opens its own" "$(values "$OUT/release/$f" "$s")" "$ALL"; plays "$OUT/release/$f" "$s" example || bad=1
  for v in middle order longer; do
    is "$f, $v" "$(values "$(in_ $v "$f")" "$s")" "$ALL"
    plays "$(in_ $v "$f")" "$s" "$v" && cmp -s "$D/example" "$D/$v" && ok "$f, $v: the same bits" || fail "$f, $v: it sounds otherwise"
  done
  is "$f, without" "$(values "$(in_ without "$f")" "$s" | sed 's/again=[^ ]* //')" "$WITHOUT"
  plays "$(in_ without "$f")" "$s" without && cmp -s "$D/example" "$D/without" && ok "$f, without, and its number in the file: the same bits" || fail "$f, without: it sounds otherwise"
  # saved again by the one without it, and then the knob is back
  "$HOST" again "$(in_ without "$f")" "$s" "$D/state 2" || bad=1
  is "$f, and back" "$(values "$OUT/release/$f" "$D/state 2")" "$ALL"
  # a copy that is new in the one without it, and then the knob is back: at its first value, not at its least
  "$HOST" save "$(in_ without "$f")" "gap@0=123" "$s 3" || bad=1
  is "$f, made without it, and back" "$(values "$OUT/release/$f" "$s 3")" "again=40 amount=35 bright=4000 gap=123"
  now=$(values "$(in_ "by file" "$f")" "$s"); [ -n "$now" ] && [ "$now" != "$ALL" ] && ok "planted, and noticed: $f without settings.txt gives $now" || fail "planted, and not noticed: $f without settings.txt"
done

# the build itself: a mistake stops it at its line, a release stops at a knob without a place, and a tuning build gives it one
to="$OUT/version/build"; mkdir -p "$to"; rsync -a --delete plugin/example/ "$to/"
step() { built "version build" "$to" SmallEcho_tell "$@" > "$D/said"; }
step; is "nothing wrong" "$?" 0
sed -i '' 's/^  sound += .*/  sound += darkre * amount/' "$to/src/sound.tell"; line=$(grep -n darkre "$to/src/sound.tell" | cut -d: -f1)
step; is "a mistake stops the build at its line" "$? $(grep -c "^sound\.tell:$line: There is no \`darkre\` here\. Did you mean \`darker\`?" "$D/said")" "1 1"
sed 's/^  sound += .*/  sound += darker * amount * more/;s/^amount = .*/more = knob 1 0 2/' plugin/example/src/sound.tell | sed 's/^more = /amount = knob 35% 0% 100%\
&/' > "$to/src/sound.tell"
step; is "a release stops at a knob without a place" "$? $(grep -c "^\`more\` isn't in settings\.txt yet\." "$D/said")" "1 1"
step -DGSDF_TUNING_CONTROLS=ON; is "a tuning build gives it one" "$? $(tail -1 "$to/src/settings.txt")" "0 more number = 1"
step -DGSDF_TUNING_CONTROLS=OFF; is "and then a release has it too" "$?" 0
[ $bad = 0 ] && echo "plugin settings: all ok in $SECONDS s" || echo "plugin settings: FAILED"; exit $bad
