#!/bin/bash
# tries the two hooks in a small made-up repo in a temporary folder, with a made-up name on a list of its own. Some 5 s. Ends with 1 if anything is wrong.
cd "$(dirname "$0")/.." || exit 1
N="$PWD"; D=$(mktemp -d) || exit 1; D=$(cd "$D" && pwd -P); trap 'rm -rf "$D"' EXIT; bad=0; n=0
is() { n=$((n + 1)); [ "$2" = "$3" ] || { bad=1; echo "FAIL hooks: $1 gives \`$2\` and should give \`$3\`"; }; }
has() { n=$((n + 1)); case $2 in *"$3"*) ;; *) bad=1; echo "FAIL hooks: $1 says \`$2\` and should say \`$3\`";; esac; }
mine() { git -C "$N" status --porcelain; git -C "$N" log --all --format=%H; ls -l "$N/.git/hooks"; } 2> /dev/null; before=$(mine)
export HOME="$D/home" GIT_CONFIG_GLOBAL="$D/home/gitconfig" GIT_CONFIG_NOSYSTEM=1; mkdir -p "$HOME/.config/tell"      # nothing of this computer comes in
git config --global user.name "Ann Example"; git config --global user.email "ann@example.org"; git config --global init.defaultBranch main
LIST="$HOME/.config/tell/private-names"; printf '# a list\nzebrafinch\n plumtree \r\n' > "$LIST"
R="$D/tell"; git init -q "$R"; cp -R names.pl hooks "$R/"; cd "$R" || exit 1; P='.plan''ning'

has "linking them" "$(bash hooks/install.sh; echo "exit $?")" "is stopped here now.
exit 0"
is "twice is as good" "$(bash hooks/install.sh > /dev/null; echo $?)" 0
commit() { git add -A && git commit -qm "${1:-a change}" 2>&1; echo "exit $?"; }
last() { git rev-parse -q --verify HEAD; }
goes() { said=$(commit "$2"); is "$1" "$said" "exit 0"; }
stopped() {                                                          # what it is, what has to be said, the message if it is another. Then all is as it was
  local was; was=$(last); [ -n "$STAGED" ] || git add -A
  said=$(git commit -qm "${3:-a change}" 2>&1; echo "exit $?"); has "$1" "$said" "$2"; has "$1" "$said" "Not committed: see above."; has "$1" "$said" "exit 1"
  is "$1: the last commit" "$(last)" "$was"; is "$1: the name isn't printed" "$(echo "$said" | grep -ciE 'plum.?tree|p.l.u.m.t')" 0
  git reset -q --hard; git clean -qfd
}
mkdir -p "$P"; echo "what comes next, in /User""s/ann/x, ann@example.org" > "$P/NEXT.md"; printf '\211PNG\r\n\0\1\2 nothing \377' > a.png; ln -s a.png link; echo hi > "ein Bäumchen.txt"
goes "without a name, with a path and an address in the planning"
echo ho > b.txt; goes "one more" "a plum and a tree"
IN="a private name, number 2 in $LIST"
printf 'one\ntwo\nfor PlumTree too\n' > a.txt; stopped "in a text" "a.txt, line 3: $IN"
echo "a plumtree" > "$P/NEXT.md"; stopped "in the planning" "$P/NEXT.md, line 1: $IN"
echo 1 > "my plumTree.txt"; stopped "in a file's name" "my ***.txt, in its name: $IN"
mkdir plum_tree; echo "a plum tree" > plum_tree/x; stopped "in a folder's name, and in the file" "***/x, line 1: $IN"
printf 'one\n-- a plum\n-- tree\n' > a.txt; stopped "over two lines" "a.txt, line 2: $IN"
printf '\211PNG\r\n\0\1\377 by Plumtree \0' > b.png; stopped "in a picture's bytes" "b.png, byte 14: $IN"
ln -s ../plumtree/x to; stopped "where a link leads" "to, where it leads: $IN"
echo 1 > c.txt; stopped "in the message" "the message, line 1: $IN" "a plumtree, painted"
echo 1 > c.txt; stopped "further down in the message" "the message, line 3: $IN" "a change

of the plum-tree"
echo "a plumtree" > d.txt; git add d.txt; rm d.txt; STAGED=1 stopped "only in git's index, and gone from the folder" "d.txt, line 1: $IN"
echo "a plumtree" > d.txt; git add d.txt; echo fine > d.txt; STAGED=1 stopped "only in git's index, and mended in the folder" "d.txt, line 1: $IN"
echo "a plumtree" > d.txt; echo 1 > e.txt; git add e.txt; is "only in the folder, and not in the commit" "$(git commit -qm e 2>&1; echo $?)" 0; rm d.txt
mkdir -p "$HOME/.config/gsdf"; printf '# another\nquincebush\n' > "$HOME/.config/gsdf/denylist.txt"; echo "a quincebush" > a.txt; stopped "a name of the other list" "a.txt, line 1: a private name, number 1 in $HOME/.config/gsdf/denylist.txt"
echo "a plumtree" > a.txt; stopped "and one of the first" "a.txt, line 1: $IN"; rm -r "$HOME/.config/gsdf"

echo 1 > f.txt; mv "$LIST" "$D/list"; said=$(commit); has "no list" "$said" "It belongs in $LIST"; has "no list" "$said" "exit 1"
printf '# only a remark\n' > "$LIST"; said=$(commit); has "no name in it" "$said" "there is no name in"; has "no name in it" "$said" "exit 1"
printf '{\\rtf1 plumtree}' > "$LIST"; said=$(commit); has "no plain text" "$said" "isn't plain text"; has "no plain text" "$said" "exit 1"
mv "$D/list" "$LIST"; goes "and with the list again"

git clone -q "$R" "$D/other"; echo '#!/bin/sh' > "$D/other/.git/hooks/commit-msg"; said=$(cd "$D/other"; bash hooks/install.sh; echo "exit $?")
has "others are there" "$said" "there is another commit-msg already"; has "others are there" "$said" "exit 1"; is "they stay, and none is added" "$(cat "$D/other/.git/hooks/commit-msg"; ls "$D/other/.git/hooks" | grep -c '^pre-commit$')" "#!/bin/sh
0"
mkdir "$D/all"; git config --global core.hooksPath "$D/all"; rm "$D/other/.git/hooks/commit-msg"
has "a folder of hooks for all repos that doesn't go on to these" "$(cd "$D/other"; bash hooks/install.sh; echo "exit $?")" "git doesn't run pre-commit"
is "this repo is as it was" "$(cd "$N"; mine)" "$before"
echo "hooks: $n checks"; exit $bad
