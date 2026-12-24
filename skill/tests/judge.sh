#!/bin/bash
# bash judge.sh ROUND TASK...     from anywhere. A second judge for what an answer says: a Claude without tools and without Tell. All tasks named
# go to the same one, each as a part of its own. For 9 to 12 it gets the program, what comes out when it is played (check.lua), the facts and
# the explanation, and names each wrong sentence. For 5 to 8: the program, what was changed, the answer, and the one fact that can't be played.
# It isn't told what we think. Its words go to roundN/NN/judged.txt, each the whole of its part.
cd "$(dirname "$0")" || exit 1
HERE=$PWD; R=$HERE/round$1; D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; round=$1; shift
[ $# -gt 0 ] || { echo "bash judge.sh ROUND TASK..." >&2; exit 1; }
part() { awk -v n="$1" -v what="$2" '/^### /{k=$2} k==n && index($0, what)==1{print substr($0, 3)}' tasks.md; }
fence() { echo '```'; cat "$1"; echo '```'; }
{ echo "Somebody asked about a program in a small language, Tell, and got an answer. Say for each fact whether the answer says it. It may say it in other words, and in more than one place."
  for n in "$@"; do
    two=$(printf %02d "$n"); [ -d "$R/$two" ] || { echo "there is no answer $two in round $round" >&2; exit 1; }
    [ ! -e "$R/$two/judged.txt" ] || { echo "$two is judged" >&2; exit 1; }
    echo; echo "# Part $n"; echo; echo "## The question"; part "$n" "> "
    echo; echo "## The program"; fence "tasks/$two.tell"
    if [ "$n" -ge 9 ]; then
      echo; echo "## What comes out when it is played"; echo "Seconds on the left."
      (cd ../.. && .luas/bin/lua5.4 skill/tests/check.lua play "$two") > "$D/$two" || exit 1; fence "$D/$two"
    else echo; echo "## The program after the answer"; fence "$R/$two/mine.tell"; fi
    echo; echo "## The facts"; part "$n" "- said" | sed 's/^said/fact/'
    echo; echo "## The answer"; echo "<answer>"; cat "$R/$two/answer.txt"; echo "</answer>"
  done
  echo; echo "# What to write"
  echo 'For each part a line `part N`. Under it one line for each of its facts: `fact 1: yes`, and behind it in quotes the sentence of the answer you go by, or `fact 1: no` and why.'
  echo 'For parts 9 to 12 also one line for each sentence of the answer that says something wrong about what the program does: `wrong:`, the sentence in quotes, and what is so instead. Or the line `wrong: none`. Go only by the program and by what comes out. Nothing else.'
} > "$D/asked" || exit 1
for v in $(compgen -e | grep '^CLAUDE'); do unset "$v"; done
bash ../../apps/window/tests/fresh/ask.sh "$D/new" "You check carefully whether an answer says certain facts. You decide only by what is in front of you." < "$D/asked" > "$D/said"
code=$?
echo "$(date '+%Y-%m-%d %H:%M:%S')  round $round  judge of $*  $([ $code = 0 ] && [ -s "$D/said" ] && echo answered || echo "nothing counts: ended with $code")" >> asked.txt
[ $code = 0 ] && [ -s "$D/said" ] || { cat "$D/said"; exit 3; }
for n in "$@"; do
  awk -v n="$n" '{l=tolower($0); gsub(/[^a-z0-9 ]/, "", l)} l ~ /^ *part [0-9]+/{split(l, w, " "); on = w[2]==n; next} on' "$D/said" > "$R/$(printf %02d "$n")/judged.txt"
  [ -s "$R/$(printf %02d "$n")/judged.txt" ] || echo "part $n is missing in what it said" >&2
done
cat "$D/said"
