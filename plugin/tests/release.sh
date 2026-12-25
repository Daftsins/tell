#!/bin/bash
# Is the example, as a DAW gets it, the sound that Tell made, and does nobody read the program in it? Some 3 minutes, and less when all is built already.
#   bash plugin/tests/release.sh           CLAP, VST3 and AU give the bits of the C++ alone, at three rates, in blocks of 64, 511 and any length, on both
#                                          kinds of Mac (Intel through Rosetta); clap-validator, pluginval and auval; the SDK's look at the audio thread; what
#                                          can be read in each file; and CLAP and VST3 for Windows are built and read, not run. Ends with 1 if anything is wrong
#   bash plugin/tests/release.sh --quick   only this Mac, 48,000, and none of the validators
#   bash plugin/tests/release.sh --write   writes sums.txt anew, and nothing else. Only right when the example is meant to sound otherwise
# For auval the AU goes into your Components folder and is taken out again. If one of that name is there already, nothing is done and it says so.
cd "$(dirname "$0")/../.." || exit 1
. plugin/tests/build.sh
QUICK=; [ "$1" = --quick ] && QUICK=1
D=$(mktemp -d) || exit 1; AU="$HOME/Library/Audio/Plug-Ins/Components/SmallEchoAU.component"; mine=
trap 'rm -rf "$D"; [ -n "$mine" ] && rm -rf "$AU" && killall -9 AudioComponentRegistrar 2> /dev/null' EXIT
at_once() { while [ "$(jobs -rp | wc -l)" -ge "$CPUS" ]; do sleep 0.02; done; "$@" & }
release && host || exit 1
KINDS=("$(uname -m)"); [ -n "$QUICK" ] || { [ "$(uname -m)" = arm64 ] && arch -x86_64 /usr/bin/true 2> /dev/null && KINDS+=(x86_64); }
if [ "$1" = --write ]; then
  for k in "${KINDS[@]}"; do sums alone "$D" arch "-$k" > "$D/sums $k"; cmp -s "$D/sums $k" "$D/sums ${KINDS[0]}" && ! grep -q "doesn't play" "$D/sums $k" || { echo "Nothing was written: ${KINDS[0]} and $k don't give the same."; diff "$D/sums ${KINDS[0]}" "$D/sums $k"; exit 1; }; done
  { echo "# What the example plays: see \`sums\` in build.sh. Written by release.sh --write, on ${KINDS[*]}. If a test says it differs and nobody wanted another sound, the code is wrong and not this list"
    cat "$D/sums ${KINDS[0]}"; } > "$SUMS"
  echo "wrote $SUMS"; exit
fi
for k in "${KINDS[@]}"; do gives_sums "the C++ alone, $k" alone "$D" arch "-$k"; done

# ---------------------------------------------------------------- the same bits
[ -z "$QUICK" ] || RATES=(48000)
play() {                                                             # what, kind of Mac, rate, block, channels, turns, where to
  local plugin=$1; [ "$1" = alone ] || plugin="$OUT/release/$1"
  arch "-$2" "$HOST" play "$plugin" "$3" "$4" "$5" "$D/in $3" "$6" "$7" 2> "$7.txt" || { cat "$7.txt"; rm -f "$7"; }
}
for r in "${RATES[@]}"; do "$LUA" "$HERE/input.lua" "$r" "$D/in $r" || exit 1; done
for r in "${RATES[@]}"; do for k in "${KINDS[@]}"; do for b in 64 511 any; do for p in alone "${FORMATS[@]}"; do at_once play "$p" "$k" "$r" "$b" 2 "$TURNS" "$D/$r $b $p $k"; done; done; done; done
for p in alone "${FORMATS[@]}"; do at_once play "$p" "${KINDS[0]}" 48000 any 1 "$TURNS" "$D/one $p"; at_once play "$p" "${KINDS[0]}" 48000 any 2 none "$D/none $p"; done; wait
same=0; other=0
alike() { if [ -s "$1" ] && cmp -s "$1" "$2"; then same=$((same + 1)); else other=$((other + 1)); echo "     not the same: $(basename "$2")"; fi; }
for r in "${RATES[@]}"; do for b in 64 511 any; do for k in "${KINDS[@]}"; do for p in alone "${FORMATS[@]}"; do alike "$D/$r $b alone ${KINDS[0]}" "$D/$r $b $p $k"; done; done; done; done
for p in "${FORMATS[@]}"; do alike "$D/one alone" "$D/one $p"; alike "$D/none alone" "$D/none $p"; done
is "${FORMATS[*]}: the bits of the C++ alone, at ${RATES[*]}, on ${KINDS[*]}, and with one channel ($same files)" "$other" 0
# would another sound be noticed? One knob a little later, and one a little further
play alone "${KINDS[0]}" 48000 64 2 "${TURNS/@18000/@18200}" "$D/later"; play alone "${KINDS[0]}" 48000 64 2 "${TURNS/=50/=51}" "$D/further"
for x in later further none\ alone; do if [ -s "$D/$x" ] && ! cmp -s "$D/$x" "$D/48000 64 alone ${KINDS[0]}"; then ok "planted, and noticed: $x"; else fail "planted, and not noticed: $x"; fi; done
is "without a turn it is the first values of the file" "$("$HOST" places "$OUT/release/SmallEcho.clap" | grep -v Bypass | cut -f1,4 | tr '\t\n' '= ')" "gap=300 again=40 bright=4000 amount=35 "
# far too loud: 16 goes beyond the 15.85 of sound.h, so the plugin plays nothing, and 15 may pass
for p in "${FORMATS[@]}"; do for x in 15 16; do "$LUA" "$HERE/input.lua" 48000 "$D/in 48000" $x; for q in alone "$p"; do play "$q" "${KINDS[0]}" 48000 64 2 none "$D/$x $q"; done; done
  cmp -s "$D/15 alone" "$D/15 $p" && [ "$(LC_ALL=C tr -d '\0' < "$D/16 alone" | wc -c)" -gt 0 ] && [ "$(wc -c < "$D/16 $p")" -eq 8000 ] && [ "$(LC_ALL=C tr -d '\0' < "$D/16 $p" | wc -c)" -eq 0 ] && ok "$p: what is far too loud isn't played" || fail "$p: what is far too loud"
done
is "the echo has no end, and a DAW is told" "$("$HOST" tail "$OUT/release/SmallEcho.clap") $("$HOST" tail "$OUT/release/SmallEchoVST3.vst3")" "2147483647 2147483647"

# ---------------------------------------------------------------- what others say of it
"$OUT/release/SmallEchoRt" > "$D/rt" 2>&1; is "nothing takes memory or waits where the sound plays (the SDK's look)" "$? $(grep -c . "$D/rt" | sed 's/^0$/silent/;s/^[0-9]*$/said/')" "0 said" || tail -5 "$D/rt"
"$OUT/release/SmallEchoApp" --verify > "$D/app" 2>&1; is "the app looks at itself" "$?" 0
if [ -z "$QUICK" ]; then
  tool() { gsdf kit status 2> /dev/null | sed -n "s/^$1  *\(\/.*\)/\1/p"; }
  says() { local what=$1; shift; if "$@" > "$D/said" 2>&1; then ok "$what"; else fail "$what"; tail -30 "$D/said"; fi; }
  cv=$(tool clap-validator); pv=$(tool pluginval)
  if [ -x "$cv" ]; then says "clap-validator" "$cv" validate "$OUT/release/SmallEcho.clap"; else fail "clap-validator isn't here: gsdf kit tools"; fi
  if [ -x "$pv" ]; then says "pluginval, strictness 10" "$pv" --strictness-level 10 --validate-in-process --validate "$OUT/release/SmallEchoVST3.vst3"; else fail "pluginval isn't here: gsdf kit tools"; fi
  if [ -e "$AU" ] || [ -L "$AU" ]; then fail "auval: there is a $AU already, so it stays as it is and nothing was tried"
  else
    mkdir -p "$(dirname "$AU")"; mine=1; cp -R "$OUT/release/SmallEchoAU.component" "$AU"; killall -9 AudioComponentRegistrar 2> /dev/null
    says "auval" auval -v aufx Smec Tell
    rm -rf "$AU"; mine=; killall -9 AudioComponentRegistrar 2> /dev/null
  fi
fi

# ---------------------------------------------------------------- Windows
files=(clap vst3 au app); windows=
if [ -z "$QUICK" ]; then
  if command -v x86_64-w64-mingw32-g++ > /dev/null; then
    built windows plugin/example "SmallEcho SmallEchoVST3" -DCMAKE_TOOLCHAIN_FILE="$PWD/$HERE/windows.cmake" || exit 1
    windows=1; files+=(windows-clap windows-vst3)
    has() {                                                          # file, what it gives out
      x86_64-w64-mingw32-objdump -p "$1" > "$D/dump"; local dlls
      is "$(basename "$1") for Windows gives out $2" "$(sed -n '/\[Ordinal\/Name Pointer\] Table/,/^$/p' "$D/dump" | grep -cw "$2")" 1
      # parts of Windows itself, as in tests/windows_build.sh of the SDK. Anything else is on no user's computer
      dlls=$(sed -n 's/^[[:space:]]*DLL Name: *//p' "$D/dump" | tr -d '\r' | tr '[:upper:]' '[:lower:]' | sort -u)
      is "it needs only what Windows has" "$(echo "$dlls" | grep -c '^kernel32.dll$') $(echo "$dlls" | grep -vE '^(api-ms-win-crt-.*|kernel32|user32|gdi32|advapi32|shell32|ole32|oleaut32|imm32|uiautomationcore|comdlg32|dwmapi|winmm|ws2_32|msvcrt|ucrtbase)\.dll$')" "1 "
    }
    has "$OUT/windows/SmallEcho.clap" clap_entry; has "$OUT/windows/vst3/SmallEchoVST3.vst3/Contents/x86_64-win/SmallEchoVST3.vst3" GetPluginFactory
  else echo "not built for Windows: brew install mingw-w64"; fi
fi

# ---------------------------------------------------------------- what can be read in it
frame || exit 1
built frame "$FRAME" "SmallEcho SmallEchoVST3 SmallEchoAU SmallEchoApp" || exit 1
[ -z "$windows" ] || built "frame windows" "$FRAME" "SmallEcho SmallEchoVST3" -DCMAKE_TOOLCHAIN_FILE="$PWD/$HERE/windows.cmake" || exit 1
file_of() { case $2 in clap) inside "$OUT/$1/SmallEcho.clap";; vst3) inside "$OUT/$1/SmallEchoVST3.vst3";; au) inside "$OUT/$1/SmallEchoAU.component";; app) echo "$OUT/$1/SmallEchoApp";;
  windows-clap) echo "$OUT/${1/release/windows}/SmallEcho.clap";; windows-vst3) echo "$OUT/${1/release/windows}/SmallEchoVST3.vst3";; esac; }
mkdir "$D/made" "$D/frame" "$D/planted"
for x in "${files[@]}"; do
  f=$(file_of release "$x"); g=$(file_of frame "$x"); case $x in windows*) g=${g/\/frame\//\/frame windows\/}; nm=x86_64-w64-mingw32-nm;; *) nm=nm;; esac
  cp "$f" "$D/made/echo-$x" && cp "$g" "$D/frame/frame-$x" || exit 1
  $nm -a "$f" > "$D/made/echo-$x.nm" 2> /dev/null; $nm -a "$g" > "$D/frame/frame-$x.nm" 2> /dev/null
  LC_ALL=C grep -qaF "$HOME" "$f" && fail "a path of this computer is in $x"
done
if look "$D/made" "${files[@]}"; then ok "nothing of the program can be read in ${files[*]}"; sed 's/^/     /' "$D/look" | grep -v '     release'; else fail "something of the program can be read"; cat "$D/look"; fi
cp "$D/made/echo-clap" "$D/made/echo-clap.nm" "$D/planted/"; grep -m1 'tapeloop +=' plugin/example/src/sound.tell | tr -d '\n' >> "$D/planted/echo-clap"
look "$D/planted" clap; is "planted, and found: a line of it" "$(grep -c 'FAIL.*the line `tapeloop +=' "$D/look")" 1
signs; for s in "${SIGNS[@]}"; do
  cp "$D/made/echo-clap" "$D/planted/"; printf '%s' "$s" >> "$D/planted/echo-clap"
  look "$D/planted" clap; is "planted, and found: \`$s\`" "$(grep -c "FAIL clap: the list of words, \`$s\`" "$D/look")" 1
done
[ $bad = 0 ] || { echo "plugin release: FAILED"; exit 1; }
echo "plugin release: all ok in $SECONDS s"
[ -z "$windows" ] || echo "The files for Windows were built and read here, and NOT RUN: that needs a Windows."
