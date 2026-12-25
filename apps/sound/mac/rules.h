// What a Live keeps to. The window has these. A plugin has a `most` without an end, and ../tests/live.cpp hears a sound without each, and has to notice.
#pragma once
#include "live.h"
struct LiveRules {
    double fade = 0.020;                                            // seconds, between two sounds and for on and off: as long as a knob glides (NOTES.md) and as in apps/echoes
    double most = 1;                                                // nothing beyond it comes out. INFINITY: nothing is cut, as in the C++. What isn't a number is 0 anyway
    int late = 3;                                                   // so many blocks in a row that take longer than they last, and it is silent: chosen 2026-12-24. 0: never
};
Live *live_make_with(double rate, LiveRules rules);
