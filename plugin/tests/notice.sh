#!/bin/bash
# Is Tell's licence notice in all that is built, and does nothing get finished without it? A minute, and less when all is built already. Ends with 1 if not.
cd "$(dirname "$0")/../.." || exit 1
. plugin/tests/build.sh
D=$(mktemp -d) || exit 1; trap 'rm -rf "$D"' EXIT
release || exit 1
there() {                                                            # what is built, where its licences are, and for how many kinds of processor
  local text="$2/TELL-LICENSE.txt" f
  cmake "-DBINARY=$(inside "$1")" "-DFILE=$text" "-DTIMES=$3" -P plugin/notice.cmake > "$D/said" 2>&1 && ok "$(basename "$1")" || { fail "$(basename "$1")"; cat "$D/said"; }
  for f in LICENSE NOTICE THIRD_PARTY_NOTICES.md; do cmp -s "$2/$f" "$SDK/../$f" || fail "$(basename "$1"): the $f of the SDK isn't with it"; done
}
for f in "${FORMATS[@]}"; do
  there "$OUT/release/$f" "$OUT/release/$f/Contents/Resources/licences" 2
  codesign --verify --strict --deep "$OUT/release/$f" 2> "$D/said" && ok "$f is signed with it" || { fail "$f isn't signed"; cat "$D/said"; }
done
there "$OUT/release/SmallEchoApp" "$OUT/release/licences" 2
# by another look than that of the build itself
for f in "${FORMATS[@]}" SmallEchoApp; do is "the words in $f" "$(strings -a - "$(inside "$OUT/release/$f")" | grep -c -e '^Permission is hereby granted, free of charge' -e '^Copyright (C) 2004 by Sun Microsystems')" 4; done
if command -v x86_64-w64-mingw32-g++ > /dev/null; then
  built windows plugin/example "SmallEcho SmallEchoVST3" -DCMAKE_TOOLCHAIN_FILE="$PWD/$HERE/windows.cmake" || exit 1
  v="$OUT/windows/vst3/SmallEchoVST3.vst3/Contents"
  there "$OUT/windows/SmallEcho.clap" "$OUT/windows/licences" 1; there "$v/x86_64-win/SmallEchoVST3.vst3" "$v/Resources/licences" 1
  v="$OUT/windows/SmallEchoVST3.vst3.bundle/Contents"; there "$v/x86_64-win/SmallEchoVST3.vst3" "$v/Resources/licences" 1
else echo "not built for Windows: brew install mingw-w64"; fi

# and without it? Each of these is a copy of Tell in which somebody took it out
planted() {                                                          # what it is, what sed does to tell.cmake, what is missing then
  local to="$OUT/planted/$1"; mkdir -p "$to"
  rsync -a --delete --exclude '/.*' --exclude /shell --exclude /skill ./ "$to/" || return
  sed -i '' -E "$2" "$to/plugin/tell.cmake"; cmp -s "$to/plugin/tell.cmake" plugin/tell.cmake && { echo "FAIL nothing to plant in tell.cmake: $1"; return; }
  if built "planted $1" "$to/plugin/example" SmallEcho -DTELL_PLUGIN="$to/plugin" -DCMAKE_BUILD_TYPE=Debug -DCMAKE_OSX_ARCHITECTURES="$(uname -m)" > /dev/null; then echo "FAIL it is built all the same: $1"
  elif tr -s ' \n' ' ' < "$OUT/planted $1.txt" | grep -q "Tell's licence notice is missing from [^ ].*$3\. It has to stay in everything with Tell in it\."; then echo "ok   planted, and it stops the build: $1"
  else echo "FAIL it stops for another reason: $1"; tail -5 "$OUT/planted $1.txt"; fi
}
planted "notice.cpp left out" '/target_sources\(.*notice\.cpp/d' 'MacOS\/SmallEcho' > "$D/1" & planted "a line changed" 's/^  _tell_write\("\$\{FOLDER\}\/notice\.cpp"/  string(REPLACE "0x4d,0x49,0x54," "0x4d,0x49,0x55," bytes "${bytes}")\n&/' 'MacOS\/SmallEcho' > "$D/2" &
planted "the file taken out" '/target_sources\(.*files\}\)/d' 'TELL-LICENSE\.txt' > "$D/3" & wait
cat "$D/1" "$D/2" "$D/3"; ! grep -q '^FAIL' "$D/1" "$D/2" "$D/3" || bad=1
xcrun clang++ -std=c++17 -fsyntax-only -I"$OUT/release/SmallEcho-tell" -I"$SDK/include" -Iplugin/example/parts -x c++ plugin/sound.h > "$D/said" 2>&1
is "sound.h without tell_add_sound" "$(grep -c 'error: "Only tell_add_sound' "$D/said")" 1
[ $bad = 0 ] && echo "plugin notice: all ok in $SECONDS s" || echo "plugin notice: FAILED"; exit $bad
