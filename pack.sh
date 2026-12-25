#!/bin/bash
# puts Tell into a new folder, with an app, those it uses, the words of a sound (for `tell sound`), and the names an editor draws in color. For whoever ships it inside something.
#   bash pack.sh FOLDER APP       APP is the folder of the app, like apps/window
here="$(cd "$(dirname "$0")" && pwd)"; to=$1; lua="$here/.luas/bin/lua5.4"
[ -f "$2/words.lua" ] && [ ! -e "$to" ] || { echo "Pack what where? bash pack.sh FOLDER apps/NAME, and the folder must be new."; exit 1; }
mkdir -p "$to/apps" && cp "$here"/*.lua "$here"/{tell,LICENSE,CARD.md,RULES.md} "$to/" && cp -R "$here/compiler" "$here/kit" "$to/" || exit 1
add() {                                                              # an app, and then those it uses
  [ -e "$to/apps/$(basename "$1")" ] && return
  rsync -a --exclude tests --exclude tests.lua --exclude examples --exclude programs --exclude mac "$1" "$to/apps/" || return 1
  local used; used=$(echo 'for _, u in ipairs(dofile(arg[1]).uses or {}) do print(u) end' | "$lua" - "$1/words.lua") || return 1
  local u; for u in $used; do add "$here/apps/$u" || return 1; done
}
add "${2%/}" && add "$here/apps/sound" && cd "$to" && "$lua" vocabulary.lua colors "$(basename "$2")" > names.txt
