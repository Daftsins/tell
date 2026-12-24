#!/bin/bash
# makes .build/Tell.app. `build.sh install` also puts it in ~/Applications, and opens it again if it was open.
cd "$(dirname "$0")/../../.." || exit 1                              # the top folder
MAC=apps/window/mac; OUT="$PWD/.build"; APP="$OUT/Tell.app"; LUA=.luas/bin/lua5.4
stop() { echo "Tell wasn't built: $1"; exit 1; }
[ $# = 0 ] || [ "$*" = install ] || stop "\`$*\` isn't something build.sh knows. Only \`install\` is."
command -v swiftc > /dev/null || stop "Xcode's Swift is missing."
[ -x "$LUA" ] || bash tests/get-luas.sh || stop "Lua 5.4 couldn't be fetched."

NEW="$OUT/new/Tell.app"; IN="$NEW/Contents"; R="$IN/Resources"
rm -rf "$OUT/new"; mkdir -p "$IN/MacOS" "$R/fonts" "$R/licences" || stop "there is no room to write in $OUT."
swiftc -O -swift-version 5 -target arm64-apple-macosx13.0 -o "$IN/MacOS/Tell" "$MAC"/*.swift || stop "the Swift files have a mistake, see above."
{ cp "$MAC/Info.plist" "$IN/" && cp "$MAC"/fonts/*.ttf "$R/fonts/" && cp "$MAC"/fonts/OFL-*.txt "$MAC/LUA-LICENSE.txt" "$R/licences/" &&
  cp LICENSE "$R/licences/TELL-LICENSE.txt" && cp "$LUA" "$R/lua" && bash pack.sh "$R/tell" apps/window; } || stop "a file it needs is missing, see above."
echo 'print "hi"' > "$OUT/new/try.tell"                                # the `tell` in it has all its files
[ "$("$R/tell/tell" "$OUT/new/try.tell" 2>&1)" = hi ] || stop "its \`tell\` command doesn't work."
bash shell/finish.sh "$NEW" "$APP" || exit 1
rm -rf "$OUT/new"
[ "$1" = install ] || { echo "Tell is built: $APP"; exit 0; }
bash shell/put.sh "$APP" "$HOME/Applications"
