#!/bin/bash
# The example on Windows: built with Visual Studio 2022, and does it play the bits that a Mac wrote down? In the bash of Git for Windows, from anywhere:
#   bash plugin/tests/windows.sh get   gets REAPER, clap-validator and pluginval into .build/plugin/windows-tools. Nothing is installed
#   bash plugin/tests/windows.sh       all of it. Ends with 1 if anything is wrong. .build/plugin/for-windows then has the two plugins with their licences
# What it looks at: play.cpp with each sound against bits.txt; the C++ of the example, its CLAP and its VST3 against sums.txt; clap-validator and pluginval; closing it
# while a licence is checked; the licence notice; whether anything of the program can be read; and REAPER, with a project that is bounced, saved, opened in a new REAPER and bounced again.
# On another computer with mingw-w64 the same command only builds all of that, so a mistake is seen before it gets to Windows. It says so, and proves no more.
# .github/workflows/plugin.yml runs it on a computer of GitHub's.
cd "$(dirname "$0")/../.." || exit 1
case $(uname -s) in MINGW*|MSYS*) WINDOWS=1;; *) WINDOWS=;; esac
VISUAL=(-G "Visual Studio 17 2022" -A x64)
if [ -n "$WINDOWS" ] && [ ! -x .luas/bin/lua5.4 ]; then              # build.sh wants one, and get-luas.sh is for a Mac: the one that plugin/lua.cmake builds
  export GSDF_CORE_FILE=/nonexistent/core.json; to=.build/plugin/windows-lua; mkdir -p "$to" .luas/bin
  { cmake -S plugin/tests/windows -B "$to" "${VISUAL[@]}" -DTELL_PLUGIN="$(cygpath -m "$PWD/plugin")" -DTELL_LUA_AT="$(cygpath -m "$PWD/.build/plugin/tell-lua")" &&
    cmake --build "$to" --config Release --target tell_lua && cp "$to/bin/tell_lua.exe" .luas/bin/lua5.4.exe; } > "$to.txt" 2>&1 || { echo "Lua can't be built:"; tail -30 "$to.txt"; exit 1; }
fi
. plugin/tests/build.sh
TOOLS="$OUT/windows-tools"; W="$OUT/windows-run"; D="$W/look"; SHIP="$OUT/for-windows"

# ---------------------------------------------------------------- what is fetched: a name, where it is, and its SHA-256
get() {
  local to="$TOOLS/$1"; [ ! -f "$to/ready" ] || [ "$(cat "$to/ready")" != "$3" ] || { ok "$1 is here"; return; }
  rm -rf "$to"; mkdir -p "$to/in" || return 1
  curl -sSfL --retry 3 --connect-timeout 20 --speed-limit 1 --speed-time 20 -o "$to/file" "$2" || { fail "$2 can't be fetched"; return 1; }
  [ "$(sum_of "$to/file")" = "$3" ] || { fail "$2 is not the file we expected, so it wasn't opened. Its sum is $(sum_of "$to/file")"; return 1; }
  "$(command -v 7z || command -v 7zz)" x -y "-o$to/in" "$to/file" > "$to/said" 2>&1 || { fail "$1 can't be opened"; tail -5 "$to/said"; return 1; }
  echo "$3" > "$to/ready"; ok "$1 has the right sum"
}
tools() {
  # the digest that GitHub gives for this file (gh api repos/free-audio/clap-validator/releases/tags/0.4.1), and that of the file, looked at 2026-12-25
  get clap-validator https://github.com/free-audio/clap-validator/releases/download/0.4.1/clap-validator-0.4.1-127-g152b982-windows.zip d935c3af0a45c3911ea2e900f4aa5d6709dac82bb485f0c4ce28648ab2cd0c10 || return
  # GitHub gives none for a file as old as this one. So it is that of the file as it came on 2026-12-25; projects of other people have the same one written down
  get pluginval https://github.com/Tracktion/pluginval/releases/download/v1.0.4/pluginval_Windows.zip c08e61ce3b96db41636f8ec7e76f4c7e2c13ebdac7fa1b5a1f52b4f32ec715ab || return
  # the one that winget has for REAPER 7.68 (microsoft/winget-pkgs, manifests/c/Cockos/REAPER/7.68), and that of the file, 2026-12-25. The installer is only unpacked
  get reaper https://www.reaper.fm/files/7.x/reaper768_x64-install.exe 2c64c7d332f8a686d4c40fa4bbff273bea56024ee5bd61bed38e0be0e57e5e78 || return
  # what REAPER copies into the folder of its settings when that is new. The installer calls it InstallData, unpacked it has the name of a register
  [ ! -d "$TOOLS/reaper/in/\$INSTDIR\$_8_" ] || mv "$TOOLS/reaper/in/\$INSTDIR\$_8_" "$TOOLS/reaper/in/InstallData"
}
if [ "$1" = get ]; then tools; exit $bad; fi

# ---------------------------------------------------------------- the builds
rm -rf "$W" "$SHIP"; mkdir -p "$D/made" "$D/frame" "$SHIP"
if [ -n "$WINDOWS" ]; then WITH=("${VISUAL[@]}"); more=(-DTELL_LUA=)      # no Lua is said, as for whoever follows the page: it builds its own
else
  command -v x86_64-w64-mingw32-g++ > /dev/null || { echo "Not tried: this isn't Windows, and mingw-w64 isn't here (brew install mingw-w64)."; exit 2; }
  more=(-DCMAKE_TOOLCHAIN_FILE="$TOP/$HERE/windows.cmake")
fi
at() { if [ -d "$OUT/$1/Release" ]; then echo "$OUT/$1/Release"; else echo "$OUT/$1"; fi; }      # Visual Studio has a folder for each configuration
built windows plugin/example "SmallEcho SmallEchoVST3" "${more[@]}" || exit 1
frame && built "frame windows" "$FRAME" "SmallEcho SmallEchoVST3" "${more[@]}" || exit 1
( . apps/sound/tests/build.sh; programs "$W/programs" apps/sound/programs/*.tell ) || exit 1
built "windows tests" plugin/tests/windows "host play unload unload_plugin" "${more[@]}" -DMADE="$OUT/windows/SmallEcho-tell" -DPROGRAMS="$W/programs" || exit 1
HOST="$OUT/windows tests/bin/host.exe"; PLAY="$OUT/windows tests/bin/play.exe"
CLAP="$(at windows)/SmallEcho.clap"; VST3="$(at windows)/vst3/SmallEchoVST3.vst3"; INSIDE="$VST3/Contents/x86_64-win/SmallEchoVST3.vst3"
ok "the example, host.cpp and play.cpp are built with $(sed -nE 's/^set\(CMAKE_CXX_COMPILER_(ID|VERSION) "(.*)"\).*/\2/p' "$OUT/windows tests"/CMakeFiles/*/CMakeCXXCompiler.cmake | tr -d '\r' | paste -sd ' ' -)"

# ---------------------------------------------------------------- what can be seen without running it
notice() { cmake "-DBINARY=$2" "-DFILE=$3/TELL-LICENSE.txt" -DTIMES=1 -P plugin/notice.cmake > "$D/said" 2>&1 && ok "$1: the licence notice" || { fail "$1: the licence notice"; cat "$D/said"; }; }
notice CLAP "$CLAP" "$(at windows)/licences"; notice VST3 "$INSIDE" "$VST3/Contents/Resources/licences"
for x in windows-clap windows-vst3; do
  case $x in *clap) f=$CLAP; g="$(at "frame windows")/SmallEcho.clap";; *) f=$INSIDE; g="$(at "frame windows")/SmallEchoVST3.vst3";; esac
  cp "$f" "$D/made/echo-$x" && cp "$g" "$D/frame/frame-$x" || exit 1
  : > "$D/made/echo-$x.nm"; : > "$D/frame/frame-$x.nm"               # a list of names stands in no file for Windows. release.sh looks with nm at those of mingw
  is "$x: no path of this computer" "$(LC_ALL=C tr '\\' / < "$f" | LC_ALL=C grep -caiF "$TOP")" 0
  is "$x: it needs no library that is only on some computers" "$(LC_ALL=C grep -aoiE '(vcruntime|msvcp|concrt|libstdc|libgcc|libwinpthread)[a-z0-9_+-]*\.dll' "$f" | sort -u | paste -sd ' ' -)" ""
done
if look "$D/made" windows-clap windows-vst3; then ok "nothing of the program can be read in it"; else fail "something of the program can be read"; cat "$D/look"; fi
mkdir "$D/planted"; cp "$D/made/echo-windows-clap" "$D/made/echo-windows-clap.nm" "$D/planted/"; grep -m1 'tapeloop +=' plugin/example/src/sound.tell | tr -d '\r\n' >> "$D/planted/echo-windows-clap"
look "$D/planted" windows-clap; is "planted, and found: a line of it" "$(grep -c 'FAIL.*the line `tapeloop +=' "$D/look")" 1
cp "$CLAP" "$SHIP/" && cp -R "$VST3" "$SHIP/" && cp -R "$(at windows)/licences" "$SHIP/" || exit 1
if [ -z "$WINDOWS" ]; then
  [ $bad = 0 ] && echo "plugin windows: built and read in $SECONDS s, and NOTHING WAS RUN: that needs a Windows." || echo "plugin windows: FAILED"; exit $bad
fi

# ---------------------------------------------------------------- the same bits
"$PLAY" bits apps/sound/tests/bits.txt > "$D/bits" 2>&1; is "each sound: the numbers of bits.txt, cut in any way, in another mode of the processor" "$? $(grep -c ' ok' "$D/bits")" "0 $(($(ls apps/sound/programs/*.tell | wc -l) * 3))"
grep -v ' ok' "$D/bits"
gives_sums "the C++ alone" alone "$W"; gives_sums "CLAP" "$CLAP" "$W"; gives_sums "VST3" "$VST3" "$W"

# ---------------------------------------------------------------- what others say of it
tools
# clap-validator takes no path for presets that doesn't begin with a / (the SDK's sdk.yml), and bash has to leave it as it is
mkdir -p "$W/presets"; export GSDF_PRESET_ROOT="//?/$W/presets" MSYS2_ENV_CONV_EXCL=GSDF_PRESET_ROOT
w() { cygpath -w "$1"; }                                             # as Windows itself writes a path
says() { local what=$1; shift; if timeout 600 "$@" > "$D/said" 2>&1; then ok "$what"; else fail "$what"; tail -40 "$D/said"; fi; }
says "a plugin that is closed while its licence is still being checked" "$OUT/windows tests/bin/unload.exe" "$(w "$OUT/windows tests/bin/unload_plugin.dll")"
says "clap-validator" "$TOOLS/clap-validator/in/clap-validator.exe" validate "$(w "$CLAP")"
says "pluginval, strictness 10" "$TOOLS/pluginval/in/pluginval.exe" --strictness-level 10 --validate-in-process --validate "$(w "$VST3")"

# ---------------------------------------------------------------- REAPER. Its settings are in windows-run, it uses no sound card, and nothing of yours is read or written
"$LUA" "$HERE/input.lua" 48000 "$W/in" && head -c $((48000 * 2 * 16)) /dev/zero >> "$W/in" || exit 1      # two seconds more, as in reaper.sh
SECONDS_LONG=$("$LUA" "$HERE/wav.lua" make "$W/in" "$W/in.wav" | tr -d '\r'); printf '<REAPER_PROJECT 0.1 "7.0" 0\n>\n' > "$W/empty.rpp"; ENDS=$(ends "$CLAP")
mkdir -p "$W/plugins/clap" "$W/plugins/vst3"; cp "$CLAP" "$W/plugins/clap/" && cp -R "$VST3" "$W/plugins/vst3/" || exit 1
daw() {                                                              # name, and the steps for reaper.lua. Always a new one, which knows nothing of the last
  local to="$W/$1" ini="$W/settings/reaper.ini" n=0 daw eyes; rm -rf "$W/settings"; mkdir -p "$W/settings" "$to"
  # what each line is for: reaper-host-test.mjs of the SDK. mode=4 is Dummy Audio
  printf '%s\r\n' '[REAPER]' "vstpath64=$(w "$W/plugins/vst3")" "vstpath=$(w "$W/plugins/vst3")" "clap_path_win64=$(w "$W/plugins/clap")" "lv2path_win64=$(w "$W/plugins/none")" vstfullstate=49989 verchk=0 \
    '[audioconfig]' mode=4 dummy_srate=48000 dummy_blocksize=512 > "$ini"
  echo "return { to = [[$(w "$to")]], media = [[$(w "$W/in.wav")]], empty = [[$(w "$W/empty.rpp")]], seconds = $SECONDS_LONG, ends = { $ENDS }, steps = { $2 } }" > "$to/session.lua"
  # the SDK's watcher writes down each window that opens, and answers the two questions that would keep REAPER waiting. It is ready when its file is there
  powershell -NoProfile -ExecutionPolicy Bypass -File "$(w "$SDK/../scripts/reaper-host-dialogs.ps1")" 400 "$(w "$ini")" "$(w "$to/windows.log")" > "$to/watcher" 2>&1 & eyes=$!
  until [ -f "$to/windows.log" ] || [ $n = 600 ]; do n=$((n + 1)); sleep 0.1; done; n=0
  TELL_SESSION="$(w "$to/session.lua")" "$TOOLS/reaper/in/reaper.exe" -cfgfile "$(w "$ini")" -newinst -nosplash -new "$(w "$TOP/$HERE/reaper.lua")" > "$to/reaper" 2>&1 & daw=$!
  while kill -0 $daw 2> /dev/null; do n=$((n + 1)); [ $n -lt 300 ] || { fail "$1: REAPER didn't come to its end"; kill -9 $daw; break; }; sleep 1; done
  kill -9 $eyes 2> /dev/null; wait $daw $eyes 2> /dev/null
  [ "$(tail -1 "$to/said" 2> /dev/null | tr -d '\r')" = done ] && ! grep -v '^done' "$to/said" && return
  fail "$1: see above, and the windows that REAPER had:"; cat "$to/windows.log" "$to/watcher"
}
steps() { local f; S=; for f in clap vst3; do S+="${1//FORMAT/$f} "; done; }
P="[[$(w "$W")\\FORMAT.rpp]]"
steps "{ 'make', 'FORMAT', $P }, { 'values', 'FORMAT values' }, { 'bounce', 'FORMAT' },"; daw first "$S"
steps "{ 'open', $P }, { 'values', 'FORMAT values' }, { 'bounce', 'FORMAT' },"; daw again "$S"
for f in clap vst3; do for x in first again; do for c in 1 2 3; do "$LUA" "$HERE/wav.lua" samples "$W/$x/$f-$c.wav" "$W/$x/$f-$c.raw" || fail "no samples in $x/$f-$c.wav"; done; done; done
heard() { [ "$(LC_ALL=C tr -d '\0' < "$1" 2> /dev/null | wc -c)" -gt 1000 ]; }
for f in clap vst3; do
  is "$f: three copies, and each sounds otherwise" "$(for c in 1 2 3; do sum_of "$W/first/$f-$c.raw"; done | sort -u | wc -l | tr -d ' ')" 3
  is "$f: a new REAPER has the values of the project" "$(cat "$W/again/$f values")" "$(cat "$W/first/$f values")"
  for c in 1 2 3; do heard "$W/first/$f-$c.raw" && cmp -s "$W/first/$f-$c.raw" "$W/again/$f-$c.raw" && ok "$f, copy $c: opened again, the same samples" || fail "$f, copy $c: opened again, not the same samples"; done
done
for c in 1 2 3; do                                                   # not for the VST3: REAPER only knows its knobs as 0 to 1
  "$HOST" play alone 48000 512 2 "$W/in" "$(turned_as "$W/first/clap values" "$c")" "$W/alone" && cmp -s "$W/alone" "$W/first/clap-$c.raw" && ok "clap, copy $c: the bits of the C++ alone" || fail "clap, copy $c: not the bits of the C++ alone"
done
[ $bad = 0 ] && echo "plugin windows: all ok in $SECONDS s" || echo "plugin windows: FAILED"; exit $bad
