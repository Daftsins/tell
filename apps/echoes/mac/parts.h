// The parts of a sound. Each has a state of its own and works one sample at a time, so it doesn't matter in what pieces
// somebody asks for them. What a part has to be set is in one table (Kind, in parts.cpp): the check, the glide and the view
// all read it. What stands under `ON_AUDIO` runs on the audio thread, all else on the host's own.
#pragma once
#include "core.h"
#include <array>
#include <atomic>
#include <memory>
#include <span>

namespace echoes {
/// How a value goes to a new one: straight, by the same ratio each sample (for what the ear hears so, like a pitch), or
/// the part moves it itself
enum class Curve { straight, ratio, own };
struct Fact { const char *name; double start, least, most; const char *unit; Curve curve; double glide; };      // glide: in seconds

class Part;
struct Kind {
    const char *name;
    bool source;                                                    // it makes sound out of nothing, so nothing goes into it
    double memory;                                                  // so long it may be silent and still have something to say, in seconds
    std::span<const Fact> facts;
    std::unique_ptr<Part> (*make)(const Kind &, double rate);
    int find(const char *setting) const;                            // or -1
};
std::span<const Kind> kinds();                                      // all that a program may have
extern const Fact VOLUME;

/// One value of one part: wanted by the host, followed on the audio thread
class Value {
public:
    void begin(const Fact &fact, double rate);
    void want(double value) { wanted.store(value, std::memory_order_relaxed); }
    double seen() const { return shown.load(std::memory_order_relaxed); }
    void follow() ON_AUDIO;                                         // is something else wanted? Then it sets out
    void settle() ON_AUDIO;                                         // it is there at once: nobody hears it
    double next() ON_AUDIO;                                         // one sample on
    void show() ON_AUDIO { shown.store(now, std::memory_order_relaxed); }
    double goal = 0, now = 0;                                       // for the audio thread: where it goes, where it is
    long length = 0;                                                // of the glide, in samples
private:
    std::atomic<double> wanted{0}, shown{0};
    static_assert(std::atomic<double>::is_always_lock_free);
    Curve curve = Curve::straight;
    double step = 0;
    long left = 0;
};

constexpr int SETTINGS = 4;                                         // at most, in one part
class Part {
public:
    Part(const Kind &kind, double rate);
    virtual ~Part() = default;
    const Kind &kind;
    std::array<Value, SETTINGS> values;
    std::span<Value> used() ON_AUDIO { return {values.data(), count}; }
    void step(double in) ON_AUDIO;
    void rest(bool yes) ON_AUDIO;                                   // it was taken away: it rings out
    virtual void settle() ON_AUDIO;
    double out = 0, before = 0;                                     // this sample and the last one
    std::atomic<bool> over{false};                                  // it was taken away, and nothing of it is heard any more
protected:
    virtual double next(double in) ON_AUDIO = 0;
    bool resting = false;
private:
    size_t count;
    long memory, most, quiet = 0, rested = 0;                       // in samples
};
long samples(double seconds, double rate);

/// The way to the ear: how loud, never over the ceiling, and a gate for on and off
class Ear {
public:
    Ear(double rate, double gate_time, double volume_time);
    Value volume;
    float next(double in, bool open) ON_AUDIO;
    bool shut() const ON_AUDIO { return gate <= 0; }
    void close() { gate = 0; }                                      // at once, when nobody renders any more
    std::atomic<double> level{0};
private:
    const long fade;                                                // how long the gate takes, in samples
    // The gain stands in whole numbers, so a sum of many is exact however long it goes on
    static constexpr int64_t ONE = int64_t(1) << 30;
    struct Least { int64_t value, at; };
    int64_t least_of_last(int64_t need) ON_AUDIO;
    long look;                                                      // how far it sees ahead, in samples
    std::unique_ptr<double[]> waiting;                              // the last `look` samples
    std::unique_ptr<int64_t[]> gains;
    std::unique_ptr<Least[]> low;                                   // those that may still be the least, going up
    int64_t at = 0, first = 0, last = 0, sum, gain = ONE, back;
    double gate = 0, peak = 0, fall;
};

struct Times { double cross = 0.020, gate = 0.020, volume = VOLUME.glide; };      // seconds. New and old connections: as long as Elementary's roots fade (runtime/elem/builtins/Core.h in github.com/elemaudio/elementary). On and off: chosen, 2026-12-24
Core *make(double rate, std::span<const Kind> kinds, Times times);  // core_make with others in their place: for tests/sound.cpp
}
