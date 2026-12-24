import * as core from '@strudel/core'; import { mini } from '@strudel/mini'; import '@strudel/tonal';
core.setStringParser?.(mini);
const { note, n, s, sine, rev, stack } = core; const m = mini;
const songs = {
 1: s(m("bd sd [~ bd] sd")).lastOf(4, x => x.fast(2)),
 2: note(m("c2 eb2 g2 bb1")).s("sawtooth").lpf(sine.range(300, 2000).slow(8)),
 3: n(m("0 2 4 <7 6>")).off(1/8, x => x.add(n(7)).gain(.5)).scale("C4:minor"),
 4: s(m("bd(3,8), hh*8")).jux(rev),
 5: n(m("0 1 <2 2*2> 3")).s("break").rev().firstOf(3, x => x.slow(2)),
};
for (const [k, p] of Object.entries(songs)) {
  const out = p.queryArc(0, 8).filter(h => h.hasOnset()).map(h => { const v = h.value; return [h.whole.begin.valueOf().toFixed(4), String(v.note ?? v.s ?? v.n) , k == 5 ? v.n : '', v.gain ?? 1, v.pan ?? 0.5, v.cutoff ? Math.round(v.cutoff) : ''].join(' ') }).sort();
  console.log(`== ${k} ${out.length}`); console.log(out.join('\n'));
}
