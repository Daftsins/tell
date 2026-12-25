// The sound of `echoes`, in plain C, so Swift and every other host can use it. It knows nothing of Tell and nothing of this Mac.
// One thread asks for things (the host's own), and one renders. Only core_render and core_fill may be called from the thread that renders.
//   A sound is described from core_begin to core_commit, all of it each time. Commit does all or nothing. What differs from
//   the sound that plays is changed while it goes on: a part of the same name and kind keeps its state (parts.h), new and
//   old connections cross, and a part that is taken away gets no new sound and rings out.
#pragma once
#include <stdbool.h>

enum { ROOM = 32 };                                                 // parts in one sound (chosen): MOST in ../words.lua

#ifdef __cplusplus
#define ON_AUDIO noexcept [[clang::nonblocking]]                    // the compiler refuses what could wait in there: locks, malloc, free
extern "C" {
#else
#define ON_AUDIO
#endif
typedef struct Core Core;

// It begins without a part and without a sound. rate: samples a second
Core *core_make(double rate);
void core_free(Core *core);                                         // when nobody renders any more

// The description. What is wrong with it is given by core_commit: a sentence, or NULL if the sound is taken
void core_begin(Core *core);
void core_part(Core *core, const char *name, const char *what);     // what: "strings", "filter", "drive", "echo"
void core_connect(Core *core, const char *const *names, int count); // from the first to the ear. May share parts with others
const char *core_commit(Core *core);
// In a description, one value of it; what isn't said there is as it starts (parts.cpp). Outside, that value of the sound
// that plays: it goes there by itself. Gives what is wrong, or NULL
const char *core_setting(Core *core, const char *name, const char *setting, double value);
const char *core_volume(Core *core, double value);

void core_play(Core *core, bool on);                                // with a fade. Off: all stands still, and goes on from there
bool core_rests(const Core *core);                                  // off, and the fade is over: nobody has to render now
void core_halt(Core *core);                                         // nobody renders any more, so it rests at once
void core_tidy(Core *core);                                         // now and then, some 30 times a second: goes on with what waits for a fade, and frees

// For who shows it
double core_number(const Core *core, const char *name, const char *setting);      // where the value is right now
const char *core_unit(const char *what, const char *setting);       // "Hz", "s", "%" (1 is 100%) or "yes" (1 is yes)
double core_level(const Core *core);                                // how loud it is, from 0 to 1, falling slowly

// Any number of frames, one channel
void core_render(Core *core, float *out, int frames) ON_AUDIO;
void core_fill(Core *core, float *left, float *right, int frames) ON_AUDIO;      // the same on both sides, for shell/Output.mm
#ifdef __cplusplus
}
#endif
