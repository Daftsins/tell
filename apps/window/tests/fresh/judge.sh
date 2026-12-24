#!/bin/bash
# bash judge.sh <round>     from anywhere. Plays each program of the round, looks for the facts (check.lua), and asks a new Claude the same:
# it gets the task, the facts and what came out, not the program and not our verdict. Both verdicts, side by side.
cd "$(dirname "$0")" || exit 1
HERE=$PWD; R=$HERE/round$1; D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
judge() {
  local n=$1 two; two=$(printf %02d "$n")
  (cd ../../../.. && perl -e 'alarm 120; exec @ARGV' .luas/bin/lua5.4 "$HERE/check.lua" "$n" "$R/$two.tell" "$D/$n.came") > "$D/$n.ours" 2>&1
  { echo "Somebody wrote a program for the task below. Say for each fact whether it is so in what came out. Only the facts count."
    echo; echo "# The task"; awk -v r="$ROUND" -v n="$n" '/^## Round /{at=$3} /^### /{k=$2} at==r && k==n && /^> /{print substr($0,3)}' tasks.md
    echo; echo "# How it was played, and the facts"; echo "A frame is 1/60 s. A place is x to the right and y down, the middle of a thing; the screen is 800 by 600. A text is seen if it is on the screen or printed below it, unless the fact names a place."
    awk -v r="$ROUND" -v n="$n" 'NR==FNR{k=$1; $1=""; fix[k]=substr($0,2); next} /^## Round /{at=$3} /^### /{k=$2} at==r && k==n && /^- (runs?[ ,]|runs?:|fact)/{split($0,w,":"); split(fix[n],v,":"); print (n in fix && w[1]==v[1]) ? fix[n] : $0}' facts-put-right.txt tasks.md
    echo; echo "# What came out"; echo "Times are in seconds, on the left. A line comes when something changed besides a place or a size, and every so often in between."; cat "$D/$n.came"
    echo; echo 'Answer with one line for each fact, `fact 1: yes` or `fact 1: no`, with a short reason behind a no. If nothing in what came out can decide it, say `fact 1: unclear`. Nothing else.'; } > "$D/$n.asked"
  bash ask.sh "$D/$n.new" "You check carefully whether facts are so. You decide only by what is in front of you." < "$D/$n.asked" > "$D/$n.theirs"
}
ROUND=$1
for n in $(seq 1 16); do judge "$n" & done; wait
for n in $(seq 1 16); do cat "$D/$n.ours"; sed 's/^/      second judge  /' "$D/$n.theirs"; done > "$R/judged.txt"
wc -c "$D"/*.asked | tail -1; cat "$R/judged.txt"
