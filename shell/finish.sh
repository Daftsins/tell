#!/bin/bash
# the last steps for an app that has all its files: which Tell is in it, its icon, the signature of this Mac, a look whether another Mac could run it, and into its place.
#   bash shell/finish.sh NEW.app PLACE.app
NEW=$1; APP=$2; IN="$NEW/Contents"; R="$IN/Resources"; TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT; NAME=$(basename "$APP" .app)
stop() { echo "$NAME wasn't built: $1"; exit 1; }
VERSION=$(echo 'print(dofile(arg[1]).text)' | "$R/lua" - "$R/tell/version.lua") && plutil -replace CFBundleShortVersionString -string "$VERSION" "$IN/Info.plist" || stop "it couldn't be told which Tell it is."
{ "$IN/MacOS/$NAME" --icon "$TMP/Tell.iconset" && iconutil -c icns -o "$R/Tell.icns" "$TMP/Tell.iconset"; } || stop "the icon couldn't be drawn."
{ codesign -f -s - "$R/lua" && codesign -f -s - "$NEW"; } 2> "$TMP/sign.txt" && codesign -v "$NEW" || { cat "$TMP/sign.txt"; stop "it couldn't be signed."; }
if otool -L "$R/lua" "$IN/MacOS/$NAME" | grep '^	' | grep -vE '^	(/usr/lib/|/System/Library/)'; then stop "it needs the file above, which another Mac hasn't got."; fi
rm -rf "$APP" && mv "$NEW" "$APP" || stop "the new one couldn't take the place of the old one."
