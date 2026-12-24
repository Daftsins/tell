#!/bin/bash
# by hand: how many notes each written song plays in each bar:  bash apps/music/tests/notes.sh g [seconds]
cd "$(dirname "$0")/../../.." || exit 1
D=$(mktemp -d)
for f in apps/music/tests/written/$1/*.tell; do ( echo "== ${f##*/}"; perl -e 'alarm 30; exec @ARGV' lua run.lua $f ${2:-70} --app music > $D/out.$$.${f##*/} 2>&1; grep -E '^!|^line|^lua:' $D/out.$$.${f##*/} | sort | uniq -c | head -2
 awk '/plays/{b=int($1/2+0.0005)+1; k[$2]=1; c[$2,b]++; if(b>m)m=b} END{for(w in k){s="  " w ":"; for(i=1;i<=33;i++)s=s " " c[w,i]+0; print s}}' $D/out.$$.${f##*/} ) > $D/r.${f##*/} & done; wait; cat $D/r.*; rm -r "$D"
