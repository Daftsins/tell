// A sound written in Tell, as the DSP of a plugin holds it:
//   tell_plugin::Sound sound;     sound.prepare(spec), sound.process(io, p), sound.reset(), tailSamples(), outputLimit()
// It takes the DAW's sound as an AudioBlock, or better the whole ProcessContext: that says too when it is a bounce.
// While it is tuned (GSDF_TUNING_CONTROLS) its file is read again after each save: tune.h. A release has nothing of that.
// It also brings GSDF_NUM_PARAMS and, in tell_made::params, the table for the descriptor. So it comes before gsdf/dsp.h.
#pragma once
#ifndef TELL_ADD_SOUND
#error "Only tell_add_sound (plugin/tell.cmake) can build this: it makes the headers, and brings the licence notice along."
#endif
#include "tell_made/settings.h"
#if defined(GSDF_TUNING_CONTROLS) && GSDF_TUNING_CONTROLS
#define TELL_TUNES
#include "tune.h"
#else
#include "tell_made/sound.h"
#endif
#include <climits>
#include <cstddef>
#include <gsdf/audio.h>
#include <gsdf/state_bag.h>

// Not `tell`: that is a function of io.h on Windows
namespace tell_plugin {

// What a DAW says about a place, as the sound wants it: a % and a ms are parts of 1 there. An untouched knob has the very
// number that stands in the file, which a float hasn't
inline double told(int place, float v) noexcept {
  if (v == tell_made::params[place].defaultValue) return tell_made::first_of[place];
  switch (tell_made::kind_of[place]) {
  case 1: return static_cast<double>(v) / 100.0;
  case 2: return static_cast<double>(v) / 1000.0;
  default: return static_cast<double>(v);
  }
}

// Which of the two sounds is inside is the only thing in which a tuning build and a release differ. Both are turned, begun
// and reset at the same samples, by the same lines below
#ifdef TELL_TUNES
struct Inside : tune::Copy {
  Inside() : Copy(GSDF_TUNING_DIR) {}
  bool ready(const gsdf::ProcessSpec &spec) noexcept { patient(spec.offline); return fits(static_cast<int>(spec.maximumBlockSize)); }
  void begin(const gsdf::ProcessSpec &spec) { prepare(static_cast<double>(spec.sampleRate), static_cast<int>(spec.maximumBlockSize), spec.offline); }
};
#else
struct Inside : tell_made::Sound {
  bool ready(const gsdf::ProcessSpec &) noexcept { return true; }
  void begin(const gsdf::ProcessSpec &spec) { prepare(static_cast<double>(spec.sampleRate)); }
  void patient(bool) noexcept {}
};
#endif

class Sound {
public:
  // It may be called where the sound plays, and then the rate is the same as before: that takes no memory
  void prepare(const gsdf::ProcessSpec &spec) {
    const double now = static_cast<double>(spec.sampleRate);
    if (now == rate && inside.ready(spec)) return reset();
    inside.begin(spec);
    rate = now;
    fresh = true;
  }
  void reset() noexcept {
    inside.reset();
    fresh = true;
  }
  void process(gsdf::AudioBlock<float> &io, const float *p) noexcept { play(io, p); }
  void process(gsdf::AudioBlock<double> &io, const float *p) noexcept { play(io, p); }
  template <class some>
  void process(gsdf::ProcessContextT<some> &ctx, const float *p) noexcept {
    inside.patient(ctx.offline);  // all formats say it here, for each block. In `prepare` a CLAP says it too late
    play(ctx.main, p);
  }

  // INT_MAX is the SDK's word for a tail without an end (kMaxOfflineTailSeconds in its standalone.h)
  int tailSamples() const noexcept { return tell_made::has_memory ? INT_MAX : 0; }
  // 24 dB over full scale, 10 to the power of 24 / 20. The SDK plays nothing in a block that goes beyond, so a feedback
  // that runs away hurts nobody. Chosen 2026-12-24
  float outputLimit() const noexcept { return 15.85f; }

#ifdef TELL_TUNES
  Inside &tuned() { return inside; }  // for window.h
  // What isn't saved yet, and which first numbers the window has told, goes with the project: TELL_KEEPS below
  void saveState(gsdf::StateBag &bag) const { for (const auto &one : inside.kept()) bag.setString(one.first.c_str(), one.second); }
  void loadState(const gsdf::StateBag &bag) { inside.bring([&](const char *name) { return bag.getString(name); }); }
#endif

private:
  static constexpr int PIECE = 64;  // samples of the side that nobody hears, for a plugin with one channel: any number does

  // Knobs are turned at the beginning of a block. The first time all of them, and they are there at once
  void turn(const float *p) noexcept {
    for (int i = 0; i < tell_made::places; ++i) {
      if (tell_made::knob_of[i] < 0 || (!fresh && p[i] == last[i])) continue;
      inside.turn(tell_made::knob_of[i], told(i, p[i]));
      last[i] = p[i];
    }
    if (fresh) inside.snap();
    fresh = false;
  }
  template <class some>
  void play(gsdf::AudioBlock<some> &io, const float *p) noexcept {
    const std::size_t channels = io.getNumChannels(), frames = io.getNumSamples();
    if (channels == 0 || frames == 0) return;
    turn(p);
    if (channels > 1) {
      some *both[] = {io.getChannelPointer(0), io.getChannelPointer(1)};
      inside.play(both, both, static_cast<int>(frames));
      return;
    }
#ifdef TELL_TUNES
    some *one[] = {io.getChannelPointer(0), nullptr};  // as a whole: it looks at how long each block takes
    inside.play(one, one, static_cast<int>(frames));
#else
    some other[PIECE];
    for (std::size_t from = 0; from < frames; from += PIECE) {  // one channel goes into both sides, and the left one comes out
      const int many = static_cast<int>(frames - from < PIECE ? frames - from : PIECE);
      some *both[] = {io.getChannelPointer(0) + from, other};
      for (int i = 0; i < many; ++i) other[i] = both[0][i];
      inside.play(both, both, many);
    }
#endif
  }

  Inside inside;
  double rate = 0.0;
  bool fresh = true;
  float last[tell_made::places > 0 ? tell_made::places : 1] = {};
};

}  // namespace tell_plugin

// A line in the plugin's DSP: TELL_KEEPS(sound), with the name of its Sound. While tuning, what belongs to a project goes
// with it: a text that isn't saved yet, and what the window has told. In a release it is nothing
#ifdef TELL_TUNES
#define TELL_KEEPS(sound)                                              \
  void saveState(gsdf::StateBag &bag) const { sound.saveState(bag); } \
  void loadState(const gsdf::StateBag &bag) { sound.loadState(bag); }
#else
#define TELL_KEEPS(sound)
#endif
