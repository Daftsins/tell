#!/bin/bash
# The code of the sound in the plugin's window: types, saves, saves a mistake and mends it, while somebody else saves too, and draws what is seen into pictures.
# A minute. Names the pictures at the end: somebody has to look at them. Ends with 1 if anything is wrong.
# It opens windows of its own behind yours, and none of them takes your keys. The clipboard stays as it is.
cd "$(dirname "$0")/../.." || exit 1
. plugin/tests/build.sh
D=$(mktemp -d) || exit 1; trap 'rm -rf "$D"' EXIT; PICTURES="$OUT/pictures"; rm -rf "$PICTURES"; mkdir -p "$PICTURES"
TARGETS=SmallEcho_tune tuning window || exit 1
at="$OUT/tuning window"; from="$OUT/tuning/window"
made() {                                                             # name, and how clang makes it
  local to="$OUT/$1" said="$D/built $1"; shift
  xcrun clang++ -std=c++17 "$@" -DTELL_ADD_SOUND=1 -DGSDF_TUNING_CONTROLS=1 "-DGSDF_TUNING_DIR=\"$from/src/tuning\"" \
    -I"$at/SmallEcho-tell" -I"$from" -I"$from/parts" -I"$SDK/include" -I"$SDK/third_party/clap/include" "$HERE/window.cpp" "$at/libSmallEcho_tune.a" "$at/libtell_lua_inside.a" \
    -framework Cocoa -framework AudioToolbox -framework CoreAudio -framework CoreMIDI -framework QuartzCore -o "$to" > "$said" 2>&1 || { echo "window.cpp can't be built:"; grep -A5 -E 'error|ndefined' "$said" | head -30; return 1; }
}
made "window clock" -O2 & a=$!; made "window test" -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined || exit 1; wait $a || exit 1
perl -e 'alarm 120; exec @ARGV' "$OUT/window test" "$PICTURES" "$D/shown" > "$D/said" 2>&1; code=$?
grep -vE '^window: ' "$D/said"; [ $code = 0 ] || { bad=1; echo "it ended with $code"; }
perl -e 'alarm 60; exec @ARGV' "$OUT/window clock" "$PICTURES" clock > "$D/said" 2>&1; code=$?      # alone: it looks at the clock
cat "$D/said"; [ $code = 0 ] || { bad=1; echo "the clock ended with $code"; }

"$LUA" tests/shown.lua "small echo" "$D/shown" plugin/example/parts || bad=1      # the rows in the window are Tell's own

# the colors are those of Tell's own window
swift() { sed -nE "s/.*[ ,]$1 = hex\(0x([0-9A-F]{6})\).*/\1/p" apps/window/mac/Style.swift | head -1; }
for c in bg:bg bone:bone product:product written:text number:number does:does rec:rec dim:dim line:line; do
  here=$(sed -nE "s/.* ${c%:*}\(\) \{ return gfx::Colour::fromRGB\(0x([0-9A-F]{6})\).*/\1/p" plugin/window.h)
  [ -n "$here" ] && [ "$here" = "$(swift "${c#*:}")" ] || fail "the color ${c%:*} is $here, and in Style.swift $(swift "${c#*:}")"
done
[ $bad = 0 ] && ok "the colors of Tell's own window"
echo "Look at these: $(cd "$PICTURES" && ls *.png | sed 's/\.png$//' | paste -sd ',' - | sed 's/,/, /g') in $PICTURES"
[ $bad = 0 ] && echo "plugin window: all ok in $SECONDS s" || echo "plugin window: FAILED"; exit $bad
