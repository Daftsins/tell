#!/bin/bash
# bash play.sh FOLDER SESSION     one session of this folder with the player.lua of that Tell (play.pl says how). Who made the .out files: this, with Tell 1.1
HERE=$(cd "$(dirname "$0")" && pwd); TELL=$(cd "$1" && pwd) || exit 1
LUA="$HERE/../../../.luas/bin/lua5.4"; D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; mkdir -p "$D/apps/names"
for x in "$TELL"/*; do [ "$(basename "$x")" = apps ] || ln -s "$x" "$D/"; done
for x in "$TELL"/apps/*; do ln -s "$x" "$D/apps/"; done
cp "$HERE/words.lua" "$D/apps/names/"
perl "$HERE/play.pl" "$LUA" "$D" "$2" | sed "s|$D|TELL|g"
