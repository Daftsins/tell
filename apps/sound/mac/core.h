// What the window plays: something that goes round and round, and through the program (live.h). In plain C. As in live.h, one thread asks for things,
// and only core_fill is for the one that renders. What the first six do stands on top of shell/Output.mm.
#pragma once
#include "live.h"
#ifdef __cplusplus
extern "C" {
#endif
typedef struct Core Core;
Core *core_make(double rate);
void core_free(Core *core);
void core_play(Core *core, bool on);
bool core_rests(const Core *core);
void core_halt(Core *core);
void core_tidy(Core *core);
void core_fill(Core *core, float *left, float *right, int frames) ON_AUDIO;

Live *core_live(Core *core);                                        // the program. It belongs to the core
// What goes through. Another one crosses with it, and begins at its start
void core_notes(Core *core);                                        // plucked notes, made here
void core_drum(Core *core);
void core_loop(Core *core, const float *left, const float *right, long frames);      // one's own, of the core's rate. It is copied
#ifdef __cplusplus
}
#endif
