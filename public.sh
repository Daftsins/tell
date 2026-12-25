#!/bin/bash
# puts the public version of Tell into a folder: all files of the last commit but the planning, without the history of this repo. Publishes nothing and commits nothing.
#   bash public.sh FOLDER [NAMES]
# FOLDER is new or empty, or a clone of the public repo. In a clone everything but its .git is replaced, so what is gone here goes there too.
# NAMES is a file outside of Tell with what nobody may read in it, one on each line: ~/.config/tell/private-names if nothing is said. A line that begins with # is a remark.
# It looks for those names (also with other spaces, dashes and capitals, and broken over a line), the planning, paths of somebody's computer and your e-mail address: in each file, in its name, and in pictures and fonts byte by byte.
# It can't see what is drawn or packed in a picture. If it finds anything, it says where, ends with 1, and FOLDER stays as it was. tests/public.sh tries all of that.
stop() { echo "Nothing was made: $1"; exit 1; }
[ $# = 1 ] || [ $# = 2 ] && [ -n "$1" ] || { echo "Into which folder? For example: bash public.sh ../tell-public"; exit 1; }
full() { case $1 in /*) echo "$1";; *) echo "$PWD/$1";; esac; }
TO=$(full "$1"); NAMES=$(full "${2:-$HOME/.config/tell/private-names}")
cd "$(dirname "$0")" && HERE=$(pwd -P) || exit 1
P='.plan''ning'                                                      # in two parts, or it would find itself
D=$(mktemp -d) || exit 1; trap 'rm -rf "$D"' EXIT; OUT="$D/out"; mkdir "$OUT" || exit 1
set -o pipefail

# what it looks for
[ -f "$NAMES" ] || stop "there is no list of private names. Make the file $NAMES, and write into it, one on each line, what nobody may read: names of your other projects, of people, of customers."
perl names.pl --list < "$NAMES" > "$D/names" || stop "$NAMES isn't plain text. Save it as plain text (UTF-8)."
[ -s "$D/names" ] || stop "there is no name in $NAMES. Write into it, one on each line, what nobody may read: names of your other projects, of people, of customers."
git config --get-all user.email > "$D/mail" && grep -q . "$D/mail" || stop "git doesn't know your e-mail address, so nobody could look for it. Say it with: git config user.email ADDRESS"

# what goes out: the last commit, and nothing that only lies around
[ "$(git rev-parse --show-toplevel 2> /dev/null)" = "$HERE" ] || stop "$HERE isn't a repo of its own."
open=$(git status --porcelain --untracked-files=all -- . ":(exclude)$P") || stop "git can't say what has changed here."
[ -z "$open" ] || { echo "$open"; stop "these files have changes that aren't committed, and only the last commit goes out."; }

# where it goes
clone=
if [ -L "$TO" ] && [ ! -e "$TO" ]; then stop "$TO leads nowhere."
elif [ -e "$TO" ]; then
  [ -d "$TO" ] && TO=$(cd "$TO" && pwd -P) || stop "$TO isn't a folder."
  if [ -e "$TO/.git" ]; then
    clone=yes; there() { git -C "$TO" "$@"; }
    [ "$(there rev-parse --show-toplevel 2> /dev/null)" = "$TO" ] || stop "git can't read the repo in $TO."
    [ "$(there rev-parse --is-shallow-repository)" = false ] || stop "$TO is a clone without its whole history, so nobody can say what is in that. Clone it without --depth."
    was=$(there log --all --full-history --format=%h -- "$P") || stop "git can't read the history of $TO."
    [ -z "$was" ] || stop "$TO had planning in it once, so it is a private repo: $(echo $was | cut -c1-60)"
    changed=$(there status --porcelain --untracked-files=all) || stop "git can't say what has changed in $TO."
    [ -z "$changed" ] || { echo "$changed"; stop "there are changes in $TO that aren't committed."; }
    if there rev-parse -q --verify HEAD > /dev/null; then            # nobody's other repo is emptied by a slip
      there cat-file -e HEAD:public.sh 2> /dev/null && there cat-file -e HEAD:version.lua 2> /dev/null || stop "the repo in $TO isn't Tell."
    fi
  elif [ -n "$(ls -A "$TO")" ]; then stop "$TO has other files in it. Take a new folder, or a clone of the public repo."; fi
else
  UP=$(cd "$(dirname "$TO")" 2> /dev/null && pwd -P) || stop "there is no folder $(dirname "$TO") to make it in."
  TO="${UP%/}/$(basename "$TO")"
fi
case $TO/ in "$HERE"/*) stop "$TO is inside of Tell itself. Take a folder beside it.";; esac

git archive HEAD -- . ":(exclude)$P" | tar -xf - -C "$OUT" || stop "the last commit couldn't be read."
[ -f "$OUT/version.lua" ] || stop "there is no version.lua in the last commit."
for lua in .luas/bin/lua5.4 lua luajit; do lua=$(command -v "$lua") && break; done
[ -n "$lua" ] || stop "there is no Lua here to say which version it is. Run: bash tests/get-luas.sh"
VERSION=$(echo 'print(dofile(arg[1]).text)' | "$lua" - "$OUT/version.lua") || stop "version.lua doesn't say which version it is."

# the look through all of it
perl names.pl "$OUT" "$D/names" "$D/mail" "$HOME" "$P"; how=$?
[ $how != 3 ] || stop "what stands above may not go out. Take it out here, commit that, and try again."
[ $how = 0 ] || stop "not everything could be looked through."

# only now something changes in FOLDER
mkdir -p "$TO" && TO=$(cd "$TO" && pwd -P) || stop "$TO can't be made."
unfinished() { echo "It isn't whole: $TO couldn't be written. Don't use it."; exit 1; }
[ -z "$clone" ] || find "$TO" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} + || unfinished
cp -R "$OUT/." "$TO/" || unfinished
echo "Tell $VERSION is in $TO: $(find "$OUT" ! -type d | wc -l | tr -d ' ') files, and none of the $(wc -l < "$D/names" | tr -d ' ') private names in them."
echo "Nothing is published."
[ -z "$clone" ] || { echo "What changed there:"; there status --short; }
