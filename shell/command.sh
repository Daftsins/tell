#!/bin/bash
# puts an example for the terminal into a folder: NAME.command, for a double-click, and beside it, hidden, the Lua and the Tell it runs with.
#   bash shell/command.sh NAME FOLDER
cd "$(dirname "$0")/.." || exit 1
NAME=$1; TO=$2; FROM="apps/$NAME"
stop() { echo "$NAME wasn't installed: $1"; exit 1; }
[ -n "$TO" ] && [ -f "$FROM/terminal" ] || stop "it is no example for the terminal, or there is no folder for it. bash shell/command.sh NAME FOLDER"
[ -x .luas/bin/lua5.4 ] || bash tests/get-luas.sh || stop "Lua 5.4 couldn't be fetched."
NEW="$TO/.$NAME-new"
{ rm -rf "$NEW" && mkdir -p "$NEW" && cp .luas/bin/lua5.4 "$NEW/lua" && cp "$FROM/program.tell" "$NEW/" && bash pack.sh "$NEW/tell" "$FROM"; } || stop "it couldn't be written to $TO."
sed "s/NAME/$NAME/g" shell/terminal.command > "$NEW.command" && chmod +x "$NEW.command" || stop "it couldn't be written to $TO."
rm -rf "$TO/.$NAME" && mv "$NEW" "$TO/.$NAME" && mv "$NEW.command" "$TO/$NAME.command" || stop "the new one couldn't take the place of the old one."
echo "$NAME is in $TO"
