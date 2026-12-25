#!/bin/bash
# The pages of the skill are copies, so that skill/tell/ works wherever somebody puts it. Never change a copy: change the page it is from.
#   bash skill/make.sh          makes them anew: skill/tell/pages/ and skill/tell/LICENSE
#   bash skill/make.sh check    is each of them fresh, and is SKILL.md right? Writes nothing here. Ends with 1 if anything is wrong
cd "$(dirname "$0")/.." || exit 1
SKILL=skill/tell
# https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices  read on 2026-12-24
MOST_LETTERS=1024                                                    # in the description
MOST_LINES=500                                                       # the text of SKILL.md stays under that
D=$(mktemp -d) || exit 1; trap 'rm -rf "$D"' EXIT; bad=0
fail() { echo "FAIL skill: $*"; bad=1; }

fill() {                                                             # all copies, into that folder
  local to=$1 f name
  mkdir -p "$to/pages/apps" || return 1
  cp LICENSE "$to/LICENSE" && cp CARD.md RULES.md SOUND.md KIT.md "$to/pages/" || return 1
  cp apps/library/EXAMPLES.md "$to/pages/EXAMPLES.md" && cp apps/window/WORDS.md "$to/pages/WINDOW.md" &&
    cp apps/music/PATTERNS.md "$to/pages/PATTERNS.md" || return 1
  for f in apps/*/REFERENCE.md apps/*/program.tell; do
    name=$(basename "$(dirname "$f")")
    cp "$f" "$to/pages/apps/$name.${f##*.}" || return 1
  done
}
files() { ( cd "$1" 2>/dev/null && find LICENSE pages -type f ! -name .DS_Store 2>/dev/null ); }

pages() {                                                            # is each copy there, fresh, and from somewhere?
  local f was=$bad
  while IFS= read -r f; do
    if [ ! -f "$D/new/$f" ]; then fail "$SKILL/$f comes from no page of Tell"
    elif [ ! -f "$SKILL/$f" ]; then fail "$SKILL/$f is missing"
    elif ! cmp -s "$D/new/$f" "$SKILL/$f"; then fail "$SKILL/$f is not what its page says now"; fi
  done < <({ files "$D/new"; files "$SKILL"; } | LC_ALL=C sort -u)
  [ $bad = "$was" ] || echo "Run: bash skill/make.sh"
}

head_of() {                                                          # what stands on top of SKILL.md, and how long it is
  local f=$1 about letters
  [ "$(sed -n 1p "$f")" = "---" ] && [ "$(sed -n 2p "$f")" = "name: tell" ] || fail "$f has to begin with --- and name: tell"
  about=$(awk 'NR > 1 && /^---$/ { exit } sub(/^description: */, "")' "$f")
  letters=$(printf %s "$about" | LC_ALL=C tr -d '\200-\277' | LC_ALL=C wc -c | tr -d ' ')
  case $about in ''|'>'*|'|'*) fail "$f needs its description on one line, behind description:";; esac
  case $about in *': '*|*' #'*|*'<'*) fail "the description in $f can't have \`: \`, \` #\` or \`<\` in it";; esac
  [ "$letters" -le $MOST_LETTERS ] || fail "the description in $f has $letters letters, and $MOST_LETTERS are allowed"
  [ "$(wc -l < "$f")" -lt $MOST_LINES ] || fail "$f has $MOST_LINES lines or more"
}
links() {                                                            # NAME stands for any app
  local page
  while IFS= read -r page; do
    compgen -G "$SKILL/${page//NAME/*}" > /dev/null || fail "$1 names $page, and there is none"
  done < <(grep -oE 'pages/[A-Za-z0-9_./-]*' "$1" | sed 's/\.$//' | sort -u)
}
programs() {                                                         # each one that stands between ```tell NAME and ```
  local f app lua= c
  for c in .luas/bin/lua5.4 lua luajit; do lua=$(command -v "$c") && break; done
  [ -n "$lua" ] || { fail "there is no Lua here to try its programs"; return; }
  mkdir "$D/programs"
  awk -v to="$D/programs/" '/^ *```/ { if (out) { close(out); out = ""; next } if ($1 == "```tell") { out = to NR "." ($2 ? $2 : "none"); printf "" > out }; next }
    out { print > out }' "$1"
  for f in "$D/programs"/*; do
    [ -f "$f" ] || continue
    app=${f##*.}
    [ "$app" != none ] || { fail "$1, line $(basename "$f" .none): which app is this program for? Write \`\`\`tell NAME"; continue; }
    "$lua" run.lua "$f" 1 --app "$app" > "$D/said" 2>&1 || fail "$1, the program from line $(basename "$f" ".$app") on: $(grep -m 1 -e '^!' -e '^line' "$D/said" || head -1 "$D/said")"
  done
}

fill "$D/new" || { echo "FAIL skill: not every page could be copied"; exit 1; }
if [ "$1" = check ]; then
  pages
  if [ -f $SKILL/SKILL.md ]; then head_of $SKILL/SKILL.md; links $SKILL/SKILL.md; programs $SKILL/SKILL.md
  else fail "there is no $SKILL/SKILL.md"; fi
  home=$(grep -rnI "/User[s]/" skill) && fail "a path of somebody's computer: $home"
  exit $bad
fi
[ -z "$1" ] || { echo "bash skill/make.sh, or: bash skill/make.sh check"; exit 1; }
mkdir -p $SKILL && rm -rf "${SKILL:?}/pages" && cp -R "$D/new/pages" "$D/new/LICENSE" $SKILL/ && echo "made $SKILL/pages"
