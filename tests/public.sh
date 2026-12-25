#!/bin/bash
# tries public.sh on a small made-up repo in a temporary folder, with made-up names: both good ways, and each refusal. Some 40 s. Ends with 1 if anything is wrong.
cd "$(dirname "$0")/.." || exit 1
N="$PWD"; D=$(mktemp -d) || exit 1; D=$(cd "$D" && pwd -P); trap 'rm -rf "$D"' EXIT; bad=0; n=0
is() { n=$((n + 1)); [ "$2" = "$3" ] || { bad=1; echo "FAIL public: $1 gives \`$2\` and should give \`$3\`"; }; }
has() { n=$((n + 1)); case $2 in *"$3"*) ;; *) bad=1; echo "FAIL public: $1 says \`$2\` and should say \`$3\`";; esac; }
mine() { git -C "$N" status --porcelain; git -C "$N" log --all --format=%H; git -C "$N" remote -v; } 2> /dev/null
before=$(mine); P='.plan''ning'; REAL=$(command -v git)

# nothing of this computer's git or home comes in, and every call of git and gh by the script is written down
export HOME="$D/home" GIT_CONFIG_GLOBAL="$D/home/gitconfig" GIT_CONFIG_NOSYSTEM=1; mkdir -p "$HOME" "$D/bin"
git config --global user.name "Ann Example"; git config --global user.email "ann@example.org"; git config --global init.defaultBranch main
printf '#!/bin/bash\necho "git $*" >> "%s/calls"\nexec "%s" "$@"\n' "$D" "$REAL" > "$D/bin/git"; printf '#!/bin/bash\necho "gh $*" >> "%s/calls"\n' "$D" > "$D/bin/gh"; chmod +x "$D/bin/"*

R="$D/tell"; LIST="$D/names"; NEW="$D/new"; CLONE="$D/clone"; mkdir -p "$R/$P" "$R/pictures"; git init -q "$R"
save() { git -C "$R" add -A && git -C "$R" commit -qm "$1"; }
public() { ( cd "$R" && PATH="$D/bin:$PATH" bash public.sh "$@" 2>&1; echo "exit $?" ); }
state() { ( cd "$1" 2> /dev/null && find . -path ./.git/index -prune -o -type f -print0 | LC_ALL=C sort -z | xargs -0 shasum ) | shasum; }
printf '# a list\nSecretgarden\n  Köttbullar  \r\n' > "$LIST"
cp public.sh names.pl version.lua "$R/"; echo 'print "hi"' > "$R/first.tell"; echo "old" > "$R/gone.txt"; echo "what comes next" > "$R/$P/NEXT.md"; printf '/.luas/\n' > "$R/.gitignore"
printf '\211PNG\r\n\0\1\2 nothing \377' > "$R/pictures/a.png"; ln -s first.tell "$R/link.tell"; save one
VERSION=$(sed -nE 's/^local version = \{ major = ([0-9]+), minor = ([0-9]+).*/\1.\2/p' version.lua)

# a new folder
said=$(public "$NEW" "$LIST")
has "a new folder" "$said" "Tell $VERSION is in $NEW: 8 files, and none of the 2 private names"; has "a new folder" "$said" "Nothing is published."; has "a new folder" "$said" "exit 0"
is "what is in it" "$(ls -A "$NEW" | tr '\n' ' ')" ".gitignore first.tell gone.txt link.tell names.pl pictures public.sh version.lua "
is "each file as it was committed" "$(diff -r -x .git -x "$P" "$R" "$NEW")" ""
is "an empty folder is as good" "$(mkdir "$D/empty"; public "$D/empty" "$LIST" | tail -1; diff -r "$NEW" "$D/empty")" "exit 0"
is "a folder beside it, said from here" "$(public ../beside "$LIST" | tail -1; diff -r "$NEW" "$D/beside")" "exit 0"
is "the list in its usual place" "$(mkdir -p "$HOME/.config/tell"; cp "$LIST" "$HOME/.config/tell/private-names"; public "$D/usual" | tail -1; rm -r "$HOME/.config")" "exit 0"

# a clone, in which a file is gone in the next version
git -C "$NEW" init -q; git -C "$NEW" add -A; git -C "$NEW" commit -qm "Tell $VERSION"; git clone -q "$NEW" "$CLONE"; first=$(git -C "$CLONE" log --format=%H)
git -C "$R" rm -q gone.txt; echo 'print "ho"' > "$R/second.tell"; save two
said=$(public "$CLONE" "$LIST"); has "a clone" "$said" "exit 0"
is "what changed in the clone" "$(git -C "$CLONE" status --porcelain | tr '\n' ' ')" " D gone.txt ?? second.tell "
is "the clone's own history stays, and nothing is committed" "$(git -C "$CLONE" log --all --format=%H)" "$first"
is "the clone is the last commit" "$(diff -r -x .git -x "$P" "$R" "$CLONE")" ""
git -C "$CLONE" add -A; git -C "$CLONE" commit -qm "next"

# each of these is refused, and leaves a new folder and a clone as they were
refused() {                                                          # what it is, what has to be said, the list if it is another
  local list=${3-$LIST} was; was=$(state "$CLONE")
  said=$(public "$D/never" "$list"); has "$1" "$said" "$2"; has "$1" "$said" "exit 1"; is "$1: the new folder" "$(ls -d "$D/never" 2> /dev/null)" ""
  said=$(public "$CLONE" "$list"); has "$1, a clone" "$said" "$2"; has "$1, a clone" "$said" "exit 1"; is "$1: the clone" "$(state "$CLONE")" "$was"
}
found() { save "$1"; refused "$1" "$2"; git -C "$R" reset -q --hard HEAD~1; }     # it stands in the last commit, and then it is taken out again
printf 'one\ntwo\nfor SECRETgarden too\n' > "$R/a.txt"; found "a name in a text" "a.txt, line 3: the private name \`Secretgarden\`"
printf 'one\nKO\314\210TTBULLAR\n' > "$R/a.txt"; found "a name with an accent that is kept in another way" "a.txt, line 2: the private name \`Köttbullar\`"
names() { printf 'Zebrafinch\nBlue Harbour\nPlum\nOakLane\n' > "$D/more"; save "$1"; refused "$1" "$2" "$D/more"; git -C "$R" reset -q --hard HEAD~1; }
for as in "zebra-\nfinch" "Zebra Finch" "zebra_finch" "-- zebra\n-- finch" "blue-harbour" "BlueHarbour" "blue\nharbour" "blue\n  // harbour" "oak lane" "OAK_LANE" "my plum"; do
  printf '%b\n' "$as" > "$R/a.txt"; names "a name written as $as" "a.txt, line 1: the private name"
done
echo 1 > "$R/Blue-Harbour.md"; names "a file's name with a dash" "Blue-Harbour.md, in its name: the private name"
printf 'a gap lumber, soap lumps\n' > "$R/a.txt"; save "words that only look like it"; is "words that only look like it" "$(printf 'Plum\n' > "$D/one"; public "$D/fine" "$D/one" | tail -1)" "exit 0"; git -C "$R" reset -q --hard HEAD~1
printf '~/Tell and ~/Applications/Tell.app\n' > "$R/a.txt"; save "folders Tell uses"; is "folders Tell uses" "$(public "$D/fine2" "$LIST" | tail -1)" "exit 0"; git -C "$R" reset -q --hard HEAD~1
echo 1 > "$R/my secretGarden.txt"; found "a name in a file's name" "my secretGarden.txt, in its name: the private name"
mkdir "$R/secretgarden"; echo 1 > "$R/secretgarden/x.txt"; found "a name in a folder's name" "secretgarden/x.txt, in its name: the private name"
printf '\211PNG\r\n\0\1\377 by Secretgarden \0' > "$R/pictures/b.png"; found "a name in a picture's bytes" "pictures/b.png, byte 14: the private name"
printf '\377\0S\0e\0c\0r\0e\0t\0g\0a\0r\0d\0e\0n\0' > "$R/pictures/b.ttf"; found "a name with two bytes for a letter" "pictures/b.ttf, byte 2: the private name"
ln -s ../Secretgarden/x "$R/to"; found "a name in what a link leads to" "to, where it leads: the private name"
for path in "/User""s/ann/x" "/hom""e/ann/x" "/privat""e/tmp/x" "/var/folder""s/ab/x" "/Volume""s/Work/x" "~""/Developer/x" "$HOME/x"; do
  printf 'one\nin "%s"\n' "$path" > "$R/a.txt"; found "the path $path" "a.txt, line 2: a path of somebody's computer"
done
printf '\0\377/User''s/ann/x' > "$R/pictures/b.png"; found "a path in a picture's bytes" "pictures/b.png, byte 3: a path of somebody's computer"
echo "ask Ann@Example.org" > "$R/a.txt"; found "the address" "a.txt, line 1: your address \`ann@example.org\`"
echo "see $P/NEXT.md" > "$R/a.txt"; found "the word for the planning" "a.txt, line 1: the planning"
mkdir -p "$R/sub/$P"; echo 1 > "$R/sub/$P/x"; found "planning in another folder" "sub/$P/x, in its name: the planning"
refused "no list" "there is no list of private names" "$D/none"
: > "$D/list"; refused "an empty list" "there is no name in" "$D/list"
printf '\n  \n# only a remark\n' > "$D/list"; refused "a list with no name in it" "there is no name in" "$D/list"
printf '{\\rtf1 Secretgarden}' > "$D/list"; refused "a list that isn't plain text" "isn't plain text" "$D/list"
echo more >> "$R/first.tell"; refused "a file that has changed" " M first.tell"; git -C "$R" checkout -q first.tell
echo new > "$R/new.txt"; refused "a file that isn't committed" "?? new.txt"; rm "$R/new.txt"
git config --global --unset user.email; refused "no address to look for" "git doesn't know your e-mail address"; git config --global user.email "ann@example.org"
echo "a thought" > "$R/$P/more.md"; is "planning may lie around" "$(public "$D/around" "$LIST" | tail -1)" "exit 0"; rm "$R/$P/more.md"

aimed() { local was; was=$(state "$2"); said=$(public "$2" "$LIST"); has "$1" "$said" "$3"; has "$1" "$said" "exit 1"; is "$1: it" "$(state "$2")" "$was"; }
mkdir "$D/full"; echo mine > "$D/full/x"; aimed "a folder with other files" "$D/full" "has other files in it"
git clone -q "$R" "$D/private"; aimed "a clone with planning" "$D/private" "had planning in it once"
git -C "$D/private" rm -qr "$P"; git -C "$D/private" commit -qm "gone"; aimed "a clone that had planning once" "$D/private" "had planning in it once"
git clone -q "$CLONE" "$D/side"; ( cd "$D/side"; git switch -qc side; mkdir "$P"; echo 1 > "$P/x"; git add -A; git commit -qm a; git rm -qr "$P"; git commit -qm b; git switch -q main; git merge -q --no-ff side -m c; git branch -qD side )
aimed "a clone that had it on a branch once" "$D/side" "had planning in it once"
git clone -q --depth 1 "file://$CLONE" "$D/short"; aimed "a clone without its history" "$D/short" "without its whole history"
echo mine > "$CLONE/x"; aimed "a clone with a new file" "$CLONE" "?? x"; rm "$CLONE/x"
git init -q "$D/other"; echo 1 > "$D/other/x"; git -C "$D/other" add -A; git -C "$D/other" commit -qm x; aimed "a repo of something else" "$D/other" "isn't Tell"
aimed "Tell itself" "$R" "had planning in it once"; is "a folder in Tell itself" "$(public "$R/public" "$LIST" | grep -c 'is inside of Tell itself'; ls -d "$R/public" 2> /dev/null)" "1"
is "no folder said" "$(public | tail -1)" "exit 1"

is "it never pushes, commits or asks GitHub" "$(grep -E '^gh|^git (-C [^ ]+ )?(push|commit|tag|remote|fetch|add)' "$D/calls")" ""; has "and its calls were written down" "$(cat "$D/calls")" "git archive"
is "this repo is as it was" "$(mine)" "$before"
echo "public: $n checks"; exit $bad
