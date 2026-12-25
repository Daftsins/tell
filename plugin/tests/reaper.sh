#!/bin/bash
# The example in REAPER, a real DAW: three copies with other settings are bounced, saved, opened again in a new REAPER, in the next version of the plugin and in
# the release, and the sound is saved while they are there. In CLAP, VST3 and AU. Four minutes, and three when all is built already. Ends with 1 if anything is wrong.
# It ends with 2, and did nothing, if REAPER isn't here, if you have it open, or if a Small Echo is among your AUs.
# This REAPER isn't yours: its settings and its list of plugins are in .build/plugin/reaper, it uses no sound card, and is ended at the end. It stays hidden, so nobody clicks into it by accident. Should the project
# be changed from outside all the same, reaper.lua notices and it counts as a failure.
# Only the AU has to go into your Components folder, since a Mac looks nowhere else. It is taken out again.
cd "$(dirname "$0")/../.." || exit 1
. plugin/tests/build.sh
APP=/Applications/REAPER.app; W="$OUT/reaper"; AU="$HOME/Library/Audio/Plug-Ins/Components/SmallEchoAU.component"; mine=
not() { echo "Not tried: $1"; exit 2; }
[ -d "$APP" ] || not "REAPER isn't in /Applications."
pgrep -x REAPER > /dev/null && not "REAPER is open. Close it and run this again."
[ ! -e "$AU" ] && [ ! -L "$AU" ] || not "there is a $AU already, and it stays as it is."
ours() { pgrep -f "^$APP/Contents/MacOS/REAPER -cfgfile $W/"; }
away() { rm -rf "$AU"; killall -9 AudioComponentRegistrar 2> /dev/null; mine=; }
trap '[ -z "$(ours)" ] || kill -9 $(ours); [ -z "$mine" ] || away' EXIT
real() { find "$HOME/Library/Application Support/REAPER" -type f -exec stat -f '%N %m %z' {} + 2> /dev/null | LC_ALL=C sort | shasum; }; before=$(real)      # its settings: only when they were written, and how long they are
rm -rf "$W"; mkdir -p "$W"

# ---------------------------------------------------------------- the builds: one to tune, the next version, and the release
release && host && tuning reaper || exit 1
FILE="$OUT/tuning/reaper/src/sound.tell"; MORE="$OUT/more"; mkdir -p "$MORE"; rsync -a --delete plugin/example/ "$MORE/"
sed -i '' -E $'/^bright = /i\\\nextra = knob 5 0 10\n\ns/^  sound \\+= .*/&\\\n  sound += extra * 0/' "$MORE/src/sound.tell"
built "more" "$MORE" "SmallEcho SmallEchoVST3 SmallEchoAU" -DGSDF_TUNING_CONTROLS=ON -DCMAKE_OSX_ARCHITECTURES="$(uname -m)" &&      # gives the new knob its place
  built "more" "$MORE" "SmallEcho SmallEchoVST3 SmallEchoAU" -DGSDF_TUNING_CONTROLS=OFF -DCMAKE_OSX_ARCHITECTURES="$(uname -m)" || exit 1
is "the next version has one more knob" "$(grep -c '^extra number = 5$' "$MORE/src/settings.txt") $(grep -cE '^extra = knob|extra \* 0$' "$MORE/src/sound.tell")" "1 2"

# ---------------------------------------------------------------- REAPER
"$LUA" "$HERE/input.lua" 48000 "$W/in" && head -c $((48000 * 2 * 16)) /dev/zero >> "$W/in" || exit 1      # two seconds more, or nobody hears the longest gap
SECONDS_LONG=$("$LUA" "$HERE/wav.lua" make "$W/in" "$W/in.wav") || exit 1
printf '<REAPER_PROJECT 0.1 "7.0" 0\n>\n' > "$W/empty.rpp"
ENDS=$(ends "$OUT/release/SmallEcho.clap")
stage() {                                                            # the plugins of that build are the ones REAPER finds
  rm -rf "$W/plugins"; mkdir -p "$W/plugins/clap" "$W/plugins/vst3" "$(dirname "$AU")"
  cp -R "$OUT/$1/SmallEcho.clap" "$W/plugins/clap/" && cp -R "$OUT/$1/SmallEchoVST3.vst3" "$W/plugins/vst3/" || exit 1
  [ -z "$mine" ] || away; [ ! -e "$AU" ] || exit 1; mine=1; cp -R "$OUT/$1/SmallEchoAU.component" "$AU"; killall -9 AudioComponentRegistrar 2> /dev/null
}
daw() {                                                              # name, and the steps for reaper.lua. Always a new one, which knows nothing of the last
  local to="$W/$1" n=0; rm -rf "$W/settings"; mkdir -p "$W/settings" "$to"
  # no sound card: `<none>` for both. Without `vstfullstate` it is the first time for it, and it adds the usual folders (the SDK's reaper-host-test.mjs)
  printf '%s\n' '[REAPER]' "vstpath_arm64=$W/plugins/vst3" "vstpath64=$W/plugins/vst3" "clap_path_macos-aarch64=$W/plugins/clap" "clap_path_macos-x86_64=$W/plugins/clap" "lv2path_mac=$W/plugins/none" \
    vstfullstate=49989 verchk=0 coreaudiobs=512 coreaudiobsuse=1 coreaudiosrate=48000 coreaudiosrateuse=1 'coreaudioindevnew=<none>' 'coreaudiooutdevnew=<none>' > "$W/settings/reaper.ini"
  echo "return { to = [[$to]], media = [[$W/in.wav]], empty = [[$W/empty.rpp]], seconds = $SECONDS_LONG, ends = { $ENDS }, steps = { $2 } }" > "$to/session.lua"
  open -n -g -j -a "$APP" --env "TELL_SESSION=$to/session.lua" --env "GSDF_PRESET_ROOT=$W/presets" --args -cfgfile "$W/settings/reaper.ini" -newinst -nosplash -new "$PWD/$HERE/reaper.lua" || { fail "REAPER doesn't open"; return; }
  until [ "$(tail -1 "$to/said" 2> /dev/null)" = done ] && [ -z "$(ours)" ]; do
    n=$((n + 1)); [ $n -lt 1500 ] || { fail "$1: REAPER didn't come to its end"; [ -z "$(ours)" ] || kill -9 $(ours); break; }; sleep 0.1
  done
  grep -v '^done$' "$to/said" && bad=1
}
steps() { local f; S=; for f in clap vst3 au; do S+="${1//FORMAT/$f} "; done; }      # for each format, into S: the bash of a Mac takes "$(steps "{ a, b }")" apart at its commas
P="[[$W/FORMAT.rpp]]"
cp "$FILE" "$W/first.tell"; sed 's/^  sound += .*/  sound += darker * amount * 0.5/' "$FILE" > "$W/next.tell"; sed 's/^  sound += .*/  sound += darkre * amount/' "$FILE" > "$W/wrong.tell"
put() { echo "{ 'put', [[$W/$1.tell]], [[$FILE]] },"; }
stage "tuning reaper"
steps "{ 'make', 'FORMAT', $P }, { 'values', 'FORMAT values' }, { 'bounce', 'FORMAT' }, { 'without', '2' }, { 'bounce', 'FORMAT less' },"; daw first "$S"
steps "{ 'open', $P }, { 'values', 'FORMAT values' }, { 'bounce', 'FORMAT' },"; AGAIN=$S; daw again "$S"
first=$(put first); next=$(put next); wrong=$(put wrong)
steps "$first { 'open', $P }, { 'bounce', 'FORMAT' }, $next { 'bounce', 'FORMAT next' }, $wrong { 'bounce', 'FORMAT wrong' }, { 'open', $P }, { 'bounce', 'FORMAT opened' },"; daw saves "$S"
steps "{ 'open', $P }, { 'bounce', 'FORMAT' },"; daw "with a mistake" "$S"
steps "{ 'open', $P }, { 'windows', 10 }, { 'bounce', 'FORMAT' },"; daw windows "$S"
stage more; daw more "$AGAIN"
steps "{ 'open', $P }, { 'windows', 10 }, { 'bounce', 'FORMAT later' },"; stage release; daw release "$AGAIN $S"
away

# ---------------------------------------------------------------- what came out
for f in "$W"/*/*.wav; do "$LUA" "$HERE/wav.lua" samples "$f" "${f%.wav}.raw" || fail "no samples in $f"; done
same() {                                                             # what it is, the first bounce, the other one, and the copies. They have to be there, and not silent
  local n=0 c; for c in $4; do [ "$(LC_ALL=C tr -d '\0' < "$W/$2-$c.raw" 2> /dev/null | wc -c)" -gt 1000 ] && cmp -s "$W/$2-$c.raw" "$W/$3-$c.raw" && n=$((n + 1)); done
  is "$1" "$n of $(echo $4 | wc -w | tr -d ' ') the same" "$(echo $4 | wc -w | tr -d ' ') of $(echo $4 | wc -w | tr -d ' ') the same"
}
other() {                                                            # the same, but each has to be another sound
  local n=0 c; for c in 1 2 3; do [ -s "$W/$2-$c.raw" ] && [ -s "$W/$3-$c.raw" ] && ! cmp -s "$W/$2-$c.raw" "$W/$3-$c.raw" && n=$((n + 1)); done; is "$1" "$n of 3" "3 of 3"
}
values() { grep -v ' extra = ' "$W/$1/$2 values"; }
for f in clap vst3 au; do
  is "$f: three copies, and each sounds otherwise" "$(cat "$W/first/$f-"[123].raw | wc -c | tr -d ' ') $(for c in 1 2 3; do shasum < "$W/first/$f-$c.raw"; done | sort -u | wc -l | tr -d ' ')" "$(($(wc -c < "$W/in") / 2 * 3)) 3"
  for w in again more release; do
    is "$f, $w: the values of the project" "$(values $w $f)" "$(values first $f)"
    same "$f, $w: the samples" "first/$f" "$w/$f" "1 2 3"
  done
  is "$f, more: the new knob is there, at its first number" "$(grep -c ' extra = .*(5' "$W/more/$f values")" 3
  same "$f: without the second copy" "first/$f" "first/$f less" "1 3"
  same "$f: before a save" "first/$f" "saves/$f" "1 2 3"
  other "$f: a save is heard in all three" "saves/$f" "saves/$f next"
  same "$f: a mistake changes nothing" "saves/$f next" "saves/$f wrong" "1 2 3"
  same "$f: nor for a project that is opened after it" "saves/$f next" "saves/$f opened" "1 2 3"
  same "$f: nor in a new REAPER" "saves/$f next" "with a mistake/$f" "1 2 3"
  same "$f: and after the window was opened and closed ten times" "saves/$f next" "windows/$f" "1 2 3"
  same "$f, release: the same with its window" "first/$f" "release/$f later" "1 2 3"
done
# what REAPER gives is what the C++ alone gives with these values. Not for the VST3: REAPER only knows its knobs as 0 to 1
for f in clap au; do for c in 1 2 3; do
  turns=$(turned_as "$W/first/$f values" "$c")
  "$HOST" play alone 48000 512 2 "$W/in" "$turns" "$W/alone" && cmp -s "$W/alone" "$W/first/$f-$c.raw" && ok "$f, copy $c: the bits of the C++ alone" || fail "$f, copy $c: not the bits of the C++ alone"
done; done
is "your own REAPER is as it was, and the AU is gone" "$(real) $(ls -d "$AU" 2> /dev/null)" "$before "
cp "$W/first.tell" "$FILE"
[ $bad = 0 ] && echo "plugin reaper: all ok in $SECONDS s, REAPER $(defaults read "$APP/Contents/Info" CFBundleShortVersionString)" || echo "plugin reaper: FAILED"; exit $bad
