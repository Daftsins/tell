#!/bin/bash
# makes .build/NAME.app out of an example: a folder with words.lua, program.tell and mac/, in apps/ or shell/tests/.   bash shell/build.sh NAME
# mac/ has *.swift with makePane (Pane.swift), and if it needs them C++ or Objective-C++ files and one bridge.h, which says what Swift sees of them.
# With `#import "../../../shell/Output.h"` in that one the example gets the Mac's sound output, and with an empty file mac/needs-lua the Lua of .luas/lua5.4 for its C++.
cd "$(dirname "$0")/.." || exit 1                                    # the top folder
NAME=$1; MAC=apps/window/mac; OUT="$PWD/.build"; APP="$OUT/$NAME.app"; LUA=.luas/bin/lua5.4; LIB=.luas/lua5.4; MADE="arm64-apple-macosx13.0"
stop() { echo "$NAME wasn't built: $1"; exit 1; }
[ -n "$NAME" ] || { echo "Which example? For example: bash shell/build.sh blank"; exit 1; }
FROM="apps/$NAME"; [ -d "$FROM" ] || FROM="shell/tests/$NAME"
[ -d "$FROM/mac" ] && [ "$NAME" != window ] || stop "there is no example of that name with a mac/ folder."
command -v swiftc > /dev/null || stop "Xcode's Swift is missing."
[ -x "$LUA" ] || bash tests/get-luas.sh || stop "Lua 5.4 couldn't be fetched."

TMP="$OUT/new-$NAME"; NEW="$TMP/$NAME.app"; IN="$NEW/Contents"; R="$IN/Resources"
rm -rf "$TMP"; mkdir -p "$IN/MacOS" "$R/fonts" "$R/licences" || stop "there is no room to write in $OUT."
shared=(); for f in Style Tint Editor Suggest Run Picture Stage Files Frame Start; do shared+=("$MAC/$f.swift"); done
more=(); [ ! -f "$FROM/mac/bridge.h" ] || more+=(-import-objc-header "$FROM/mac/bridge.h")
parts=("$FROM"/mac/*.cpp "$FROM"/mac/*.mm); ! grep -qs 'shell/Output.h' "$FROM/mac/bridge.h" || parts+=(shell/Output.mm)
lua=(); if [ -f "$FROM/mac/needs-lua" ]; then
  [ -f "$LIB/liblua.a" ] || bash tests/get-luas.sh || stop "Lua 5.4 couldn't be fetched."
  lua=(-isystem "$LIB"); more+=("$LIB/liblua.a")
fi
for f in "${parts[@]}"; do
  [ -f "$f" ] || continue
  how=(-std=c++20 -O2 -target "$MADE" -Wall -Wextra -Wfunction-effects -Werror "${lua[@]}"); [ "${f##*.}" = cpp ] || how+=(-fobjc-arc -fmodules -fcxx-modules)
  o="$TMP/$(basename "$f").o"; xcrun clang++ "${how[@]}" -c "$f" -o "$o" || stop "$f has a mistake, see above."
  more+=("$o"); lib=-lc++
done
swiftc -O -swift-version 5 -target "$MADE" -o "$IN/MacOS/$NAME" "${shared[@]}" shell/*.swift "$FROM"/mac/*.swift "${more[@]}" $lib || stop "the Swift files have a mistake, see above."
{ sed "s/NAME/$NAME/g" shell/Info.plist > "$IN/Info.plist" && cp "$MAC"/fonts/*.ttf "$R/fonts/" && cp "$MAC"/fonts/OFL-*.txt "$MAC/LUA-LICENSE.txt" "$R/licences/" &&
  cp LICENSE "$R/licences/TELL-LICENSE.txt" && cp "$LUA" "$R/lua" && cp "$FROM/program.tell" "$R/" && bash pack.sh "$R/tell" "$FROM"; } || stop "a file it needs is missing, see above."
bash shell/finish.sh "$NEW" "$APP" || exit 1
rm -rf "$TMP"; echo "$NAME is built: $APP"
