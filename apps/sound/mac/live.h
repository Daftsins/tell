// Plays the Lua that Tell makes of a sound (compiler/sound/to_lua.lua), in plain C, so every host can use it. It knows nothing of Tell and nothing of
// this Mac. For tuning only: what is shipped is the C++ of the same sound.
// One thread asks for things at a time (the host's), and one renders. It needn't always be the same one that asks: whoever has several puts a lock around
// it, one that the thread that renders never takes. Only what has ON_AUDIO may be called from the thread that renders.
//   Each load has a Lua of its own, which has taken all its memory and played for a second before anybody hears it. The new sound and the old one cross
//   for 20 ms. What a memory holds isn't handed over: the new one begins empty.
#pragma once
#include <stdbool.h>

#ifndef ON_AUDIO
#ifdef __cplusplus
#define ON_AUDIO noexcept [[clang::nonblocking]]                    // the compiler refuses what could wait in there: locks, malloc, free
#else
#define ON_AUDIO
#endif
#endif
#ifdef __cplusplus
extern "C" {
#endif
typedef struct Live Live;
// The first knob is number 1. A time is in seconds, 1 is 100 %, and a yes or no is 1 or 0. value: where it was turned to
typedef struct { double start, from, to, value; } LiveKnob;

// It begins without a sound: silence. rate: samples a second
Live *live_make(double rate);
void live_free(Live *live);                                         // when nobody renders any more

// Another sound. names: of its knobs, in their order. One that was turned stays there if the new sound has it too, with the same name and kind.
// Gives what is wrong with the text, until the next load, and then the old sound goes on. Or NULL. A text that is NULL is no sound
const char *live_load(Live *live, const char *text, const char *const *names, int count);
bool live_knob(const Live *live, int knob, LiveKnob *to);           // false: there is no such knob
const char *live_knob_name(const Live *live, int knob);             // until the next load. NULL: there is no such knob
const char *live_knob_kind(const Live *live, int knob);             // "number", "time" or "yes or no"
void live_turn(Live *live, int knob, double value);                 // counts from the next block on. Not together with live_inputs
void live_without(Live *live, bool on);                             // on: what goes in comes out, to compare. With a fade. The sound itself goes on

void live_play(Live *live, bool on);                                // with a fade. Off: all stands still, and goes on from there
bool live_rests(const Live *live) ON_AUDIO;                         // off, and the fade is over: nobody has to render now. Both threads may ask
void live_halt(Live *live);                                         // nobody renders any more, so it rests at once
void live_tidy(Live *live);                                         // now and then, some 30 times a second: frees what nobody hears any more

// For who shows it
bool live_told(Live *live, int *line, const char **why);            // what went wrong while it plays, each line once for each load. false: nothing new. Line 0: all of it
double live_level(const Live *live);                                // how loud it is, from 0 to 1, falling slowly
double live_cost(const Live *live);                                 // how much of the time there is the sound takes. 1: all of it

// Any number of samples, two sides in and two out, which may be the same. What comes out is never beyond 1, if nobody says so (rules.h)
void live_render(Live *live, const double *const *in, double *const *out, int frames) ON_AUDIO;

// ---------------------------------------------------------------- inside a plugin
// Driven like this it gives the bits of the C++ from the first sample on: live_make_with (rules.h) with a `most` that is infinite, live_parts, live_inputs,
// live_load, live_begin, and then live_values before each live_render. A block is cut where a value changes, as for the C++.

// A word that a C++ struct works out (KIT.md, "A word made of C++"). made_of: as the app says it, "warm.h Warm". next gets as many values as the word takes
typedef struct {
    const char *made_of;
    void *(*make)(double rate);                                     // a new one, after its `prepare`. NULL: it can't
    void (*free)(void *part);
    void (*reset)(void *part) ON_AUDIO;
    double (*next)(void *part, const double *values) ON_AUDIO;
} LivePart;
void live_parts(Live *live, const LivePart *parts, int count);      // all that a sound may ask for. Before the first load

// The places a plugin has for its knobs, by name and kind. Before the first load, while nobody renders. A knob whose name and kind have no place stays at its
// first value
void live_inputs(Live *live, const char *const *names, const char *const *kinds, int count);
// One value for each place. The knobs whose value is another than last time are turned at this very sample, and glide. The first time after live_begin or
// live_reset they are there at once, and so are those of a sound that was loaded meanwhile
void live_values(Live *live, const double *values) ON_AUDIO;

void live_begin(Live *live);                                        // only while nobody renders: it plays from the next sample on, without a fade
void live_reset(Live *live) ON_AUDIO;                               // all is as at the beginning of the sound, and nothing of it sounds on. One that was loaded meanwhile is there at once
void live_patient(Live *live, bool on) ON_AUDIO;                    // on: no block counts as late, for a bounce that may take its time
#ifdef __cplusplus
}
#endif
