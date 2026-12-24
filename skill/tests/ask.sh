#!/bin/bash
# bash ask.sh FOLDER OUT     asks a new Claude that has the skill and nothing else. The question comes in. FOLDER is where it works: what it
# is to find there is in it already. It can read and write there, and run nothing. OUT is new, and gets:
#   answer.txt    all it said, FOLDER cut out of it
#   did.txt       `skill yes|no`, and a line for each page it read, for what it searched and for each file it wrote
# Ends with 1, and nothing counts, if it had another skill for Tell or read anything outside FOLDER and the skill; with 3 if no answer came,
# for reasons that aren't its own. 600 s is far more than it takes; only a hang gets there. Nothing of the stream is kept.
SKILL=$(cd "$(dirname "$0")/../tell" && pwd) || exit 1
[ -d "$1" ] && [ -n "$2" ] && [ ! -e "$2" ] || { echo "bash ask.sh FOLDER OUT: FOLDER is there, OUT isn't yet" >&2; exit 1; }
FOLDER=$(cd "$1" && pwd -P); mkdir -p "$2" && OUT=$(cd "$2" && pwd -P) || exit 1
D=$(cd "$(mktemp -d)" && pwd -P); trap 'rm -rf "$D"' EXIT
P=$D/plugin; mkdir -p "$P/.claude-plugin" "$P/skills" && cp -R "$SKILL" "$P/skills/tell" || exit 1
echo '{ "name": "small", "version": "1.0.0", "description": "One skill." }' > "$P/.claude-plugin/plugin.json"
question=$(cat)
for v in $(compgen -e | grep '^CLAUDE'); do unset "$v"; done         # nothing of the Claude that may have started this
( cd "$FOLDER" && printf '%s\n' "$question" | perl -e 'alarm 600; exec @ARGV' claude -p --restricted --strict-mcp-config --setting-sources "" \
  --plugin-dir "$P" --add-dir "$P" --tools "Skill,Read,Glob,Grep,Write,Edit" --allowedTools "Skill,Read,Glob,Grep,Write,Edit" --permission-prompts none \
  --no-session-persistence --model opus --output-format stream-json --verbose ) > "$D/stream" 2> "$D/errors"
code=$?
no() { echo "$1" >&2; rm -rf "$OUT"; exit "$2"; }
jq -e -s 'any(.[]; .type == "result" and (.is_error | not))' "$D/stream" > /dev/null 2>&1 ||
  no "no answer (it ended with $code): $(tail -c 300 "$D/errors") $(jq -r 'select(.type == "result") | .result // .subtype' "$D/stream" 2>/dev/null | head -c 300)" 3

skills=$(head -1 "$D/stream" | jq -r '.skills[]?')
[ -n "$skills" ] || no "the first line of the stream names no skills, so nobody knows which it had" 1
others=$(grep -E 'tell$' <<< "$skills" | grep -vx 'small:tell')
[ -z "$others" ] || no "it had another skill for Tell: $others" 1
grep -qx 'small:tell' <<< "$skills" || no "it didn't have our skill" 1

# what it did with its tools, but for what was refused: NAME<tab>PATH
jq -r -s '[.[] | select(.type == "user") | .message.content | arrays | .[] | select(.type == "tool_result" and .is_error == true) | .tool_use_id] as $bad
  | .[] | select(.type == "assistant") | .message.content[] | select(.type == "tool_use") | select(.id as $i | $bad | index($i) | not)
  | if .name == "Skill" then [.name, (.input.skill // .input.command // "")] elif .name == "Glob" and ((.input.pattern // "") | test("^[/~]")) then [.name, .input.pattern]
    else [.name, (.input.file_path // .input.path // ".")] end | @tsv' "$D/stream" > "$D/uses"
opened=no; : > "$D/did"
while IFS=$'\t' read -r tool path; do
  if [ "$tool" = Skill ]; then case $path in tell|small:tell) opened=yes;; esac; continue; fi
  case $path in *..*) no "it went out of its folder: $path" 1;; /*) ;; *) path=$FOLDER/$path;; esac
  case $path in /tmp/*|/var/*) path=/private$path;; esac
  case $path in
    "$P/skills/tell"*) path=${path#"$P/skills/tell"}; path=${path#/}; where=skill;;
    "$FOLDER"*) path=${path#"$FOLDER"}; path=${path#/}; where=folder;;
    "$P"*) path=plugin; where=skill;;
    *) no "it read outside its folder and the skill: $path" 1;;
  esac
  [ "$where $path" != "skill SKILL.md" ] || opened=yes
  echo "$tool $where ${path:-.}" >> "$D/did"
done < "$D/uses"
{ echo "skill $opened"; awk '!seen[$0]++' "$D/did"; } > "$OUT/did.txt"
jq -r 'select(.type == "assistant") | .message.content[] | select(.type == "text") | .text + "\n"' "$D/stream" |
  F="$FOLDER/" G="${FOLDER#/private}/" S="$P/skills/tell/" perl -pe 's/\Q$ENV{S}\E//g; s/\Q$ENV{F}\E//g; s/\Q$ENV{G}\E//g' > "$OUT/answer.txt"
