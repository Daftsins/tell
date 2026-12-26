#!/bin/bash
# NAME, an example of an app for Tell. Its program is NAME.tell in the folder "Tell examples" of your home: change it and save it, also while this runs.
here="$(cd "$(dirname "$0")" && pwd)/.NAME"; mine="$HOME/Tell examples/NAME.tell"
[ -e "$mine" ] || { mkdir -p "$(dirname "$mine")" && cp "$here/program.tell" "$mine"; } || exit 1
[ ! -t 1 ] || clear
while true; do
  "$here/lua" "$here/tell/watch.lua" "$mine" NAME
  [ $? != 130 ] || { echo; exit; }                                   # after ctrl-C it asked already, and nobody pressed return
  printf '\nPress return to play again, or close this window. '; read -r _ || { echo; exit; }
done
