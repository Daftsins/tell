// What each part does with a sample. parts.h says what a part is, core.cpp puts them together.
#include "parts.h"
#include <algorithm>
#include <cmath>
#include <cstring>
#include <vector>

namespace echoes {
namespace {
// How the echo comes to a new `gap`. Both are set by ear: these are the only places
constexpr double BEND = 0.200;                                      // seconds, with `slide = yes`: set by ear, 2026-12-24
constexpr double FADE = 0.050;                                      // seconds, with `slide = no`: set by ear, 2026-12-24
constexpr double SMOOTH = 0.020;                                    // seconds: the default of Elementary's el.sm (https://www.elementary.audio/docs/reference/sm)

constexpr double LONGEST = 2;                                       // seconds an echo can wait: chosen, 2026-12-24
constexpr Fact FILTER[] = {{"cutoff", 800, 20, 20000, "Hz", Curve::ratio, SMOOTH}};
constexpr Fact DRIVE[] = {{"amount", 0.3, 0, 1, "%", Curve::straight, SMOOTH}};
constexpr Fact ECHO[] = {{"gap", 0.3, 0.001, LONGEST, "s", Curve::own, BEND}, {"again", 0.4, 0, 0.9, "%", Curve::straight, SMOOTH},
                         {"amount", 0.5, 0, 1, "%", Curve::straight, SMOOTH}, {"slide", 1, 0, 1, "yes", Curve::own, FADE}};
static_assert(std::size(ECHO) <= SETTINGS);
}
constexpr Fact VOLUME = {"volume", 0.5, 0, 1, "%", Curve::straight, SMOOTH};
long samples(double seconds, double rate) { return std::lround(seconds * rate); }

// ---------------------------------------------------------------- a value on its way
void Value::begin(const Fact &fact, double rate) {
    curve = fact.curve; length = samples(fact.glide, rate);
    goal = now = fact.start; wanted = shown = fact.start;
}
void Value::follow() ON_AUDIO {
    const double to = wanted.load(std::memory_order_relaxed);
    if (to == goal) return;
    goal = to; left = curve == Curve::own ? 0 : length;
    if (left > 0) step = curve == Curve::ratio ? std::pow(goal / now, 1.0 / double(left)) : (goal - now) / double(left);
    else if (curve != Curve::own) now = goal;
}
void Value::settle() ON_AUDIO { goal = now = wanted.load(std::memory_order_relaxed); left = 0; show(); }
double Value::next() ON_AUDIO {
    if (left > 0) now = --left == 0 ? goal : curve == Curve::ratio ? now * step : now + step;
    return now;
}

// ---------------------------------------------------------------- what all parts do
namespace {
constexpr double SILENT = 3.1622776601683795e-5;                    // -90 dB, 10^(-90/20): chosen, 2026-12-24
constexpr double RINGS = 10;                                        // seconds at most: chosen there
double smooth(double x) ON_AUDIO { return x * x * (3 - 2 * x); }    // from 0 to 1, and it begins and ends without a jolt
}
Part::Part(const Kind &k, double rate) : kind(k), count(k.facts.size()), memory(samples(k.memory, rate)), most(samples(RINGS, rate)) {
    for (size_t i = 0; i < count; i++) values[i].begin(k.facts[i], rate);
}
void Part::step(double in) ON_AUDIO {
    before = out; out = next(in);
    if (!resting) return;
    quiet = std::abs(out) < SILENT ? quiet + 1 : 0;
    if (quiet > memory || ++rested > most) over.store(true, std::memory_order_release);
}
void Part::rest(bool yes) ON_AUDIO {
    if (yes == resting) return;
    resting = yes; quiet = rested = 0; over.store(false, std::memory_order_release);
}
void Part::settle() ON_AUDIO { for (Value &v : used()) v.settle(); }

namespace {
// ---------------------------------------------------------------- strings
// A plucked string is a short noise that goes round and round, a little softer and darker each time: K. Karplus and
// A. Strong, "Digital Synthesis of Plucked-String and Drum Timbres", 1983. What makes it darker is a one-pole low-pass
// here and not their mean of two samples, so a string sounds the same at every rate. An allpass makes the way round as long
// as the note needs, with the coefficient that is exact at its pitch: D. Jaffe and J. Smith, "Extensions of the
// Karplus-Strong Plucked-String Algorithm", 1983.
constexpr int ROUND[] = {52, 59, 64, 67, 71, 67, 64, 59};           // notes as MIDI counts them, 69 is the a of 440 Hz: first guess, 2026-12-24
constexpr double PACE = 0.4;                                        // seconds from note to note: first guess, 2026-12-24
constexpr double HOLDS = 3;                                         // seconds until a note is 60 dB down: first guess, 2026-12-24
constexpr double DARK = 6000;                                       // Hz, the low-pass in the string: first guess, 2026-12-24
constexpr double SOFT = 2500;                                       // Hz, how soft it is plucked: first guess, 2026-12-24
constexpr double LOUD = 0.12;                                       // the noise, as a mean of its squares: first guess, 2026-12-24
constexpr double TURN = 2 * M_PI;

class String {
public:
    String(double pitch, double rate, uint32_t seed) {
        const double w = TURN * pitch / rate, pole = std::exp(-TURN * DARK / rate);
        keep = 1 - pole;
        const double x = 1 - pole * std::cos(w), y = pole * std::sin(w);
        loss = std::pow(10, -3 / (HOLDS * pitch)) * std::hypot(x, y) / keep;            // so all of a round is what HOLDS wants, at the pitch
        const double rest = rate / pitch - std::atan2(y, x) / w;                        // of a round, without the low-pass
        const double whole = std::floor(rest - 0.1), part = rest - whole;               // the allpass is good for 0.1 to 1.1 samples (Jaffe and Smith)
        pass = std::sin((1 - part) * w / 2) / std::sin((1 + part) * w / 2);
        line.assign(size_t(whole), 0); noise.assign(size_t(whole), 0);
        pluck_like(seed, 1 - std::exp(-TURN * SOFT / rate));
        plucked = noise.size();
    }
    void pluck() ON_AUDIO { plucked = 0; }
    double next() ON_AUDIO {
        dark += keep * (line[at] * loss - dark);
        const double turned = pass * (dark - held_out) + held_in;
        held_in = dark; held_out = turned;
        const double y = turned + (plucked < noise.size() ? noise[plucked++] : 0);
        line[at] = y;
        if (++at == line.size()) at = 0;
        return y;
    }
private:
    void pluck_like(uint32_t seed, double soft) {
        double a = 0, b = 0, mean = 0, power = 0;
        for (double &n : noise) {                                   // Park and Miller 1988: the same everywhere
            seed = uint32_t(uint64_t(seed) * 16807 % 2147483647);
            a += soft * (seed / 1073741823.5 - 1 - a); b += soft * (a - b); n = b; mean += b;
        }
        mean /= double(noise.size());                               // without it the string would hang to one side
        for (double &n : noise) { n -= mean; power += n * n; }
        const double up = LOUD / std::sqrt(power / double(noise.size()));
        for (double &n : noise) n *= up;
    }
    std::vector<double> line, noise;
    size_t at = 0, plucked = 0;
    double keep, loss, pass, dark = 0, held_in = 0, held_out = 0;
};
class Strings final : public Part {
public:
    Strings(const Kind &k, double r) : Part(k, r), rate(r) {
        uint32_t seed = 1;
        for (int note : ROUND) all.emplace_back(440 * std::exp2((note - 69) / 12.0), rate, seed++);
    }
protected:
    double next(double) ON_AUDIO override {
        if (!resting && now == due) { all[size_t(note++) % all.size()].pluck(); due = samples_on(note); }
        if (!resting) now++;
        double sum = 0;
        for (String &s : all) sum += s.next();
        return sum;
    }
private:
    long samples_on(long n) const ON_AUDIO { return std::lround(double(n) * PACE * rate); }      // from the count, so nothing adds up
    std::vector<String> all;
    double rate;
    long now = 0, due = 0, note = 0;
};

// ---------------------------------------------------------------- filter
// A low-pass that stays itself while its cutoff moves: A. Simper, "Linear Trapezoidal Integrated SVF", Cytomic 2013.
class Filter final : public Part {
public:
    Filter(const Kind &k, double rate) : Part(k, rate), turn(M_PI / rate), highest(NEARLY_HALF * rate) {}
protected:
    double next(double in) ON_AUDIO override {
        constexpr double k = M_SQRT2;                               // 1/Q of a Butterworth: 3 dB down at the cutoff, and no hump
        const double g = std::tan(turn * std::min(values[0].next(), highest)), a1 = 1 / (1 + g * (g + k)), a2 = g * a1, a3 = g * a2;
        const double v3 = in - two, v1 = a1 * one + a2 * v3, v2 = two + a2 * one + a3 * v3;
        one = 2 * v1 - one; two = 2 * v2 - two;
        return v2;
    }
private:
    // Half the rate is the highest a sound can hold, and there tan has no end; above it the filter would blow up. A headset in a
    // call may have 16000. Chosen 2026-12-24: a hundredth of the rate below it, over 20000 Hz at 44100 and more
    static constexpr double NEARLY_HALF = 0.49;
    double turn, highest, one = 0, two = 0;
};

// ---------------------------------------------------------------- drive
class Drive final : public Part {
public:
    using Part::Part;
protected:
    double next(double in) ON_AUDIO override {
        const double amount = values[0].next();
        if (amount != last) { last = amount; push = MOST * amount * amount; level = push > SMALL ? even(push) : 0; }
        return push > SMALL ? std::tanh(push * in) * level : in;
    }
private:
    static constexpr double MOST = 40;                              // how far it is pushed at 100%: first guess, 2026-12-24
    static constexpr double SMALL = 1e-3;                           // tanh(x) is x here, but for x³/3: under -120 dB
    static constexpr double USUAL = 0.25;                           // the peak that comes out as loud as it goes in. A note of the strings has 0.32, and 0.20 through a filter at 800 Hz (measured 2026-12-24)
    // A sine of that peak keeps the mean of its squares. Eight places in a quarter of it are enough for 0.1 dB (tests/sound.cpp looks)
    static double even(double push) ON_AUDIO {
        constexpr double SINE[] = {0.0980171403295606, 0.29028467725446233, 0.47139673682599764, 0.6343932841636455,          // sin(5.625°), then 11.25° on
                                   0.773010453362737, 0.8819212643483549, 0.9569403357322089, 0.9951847266721968};
        double sum = 0;
        for (double s : SINE) { const double y = std::tanh(push * USUAL * s); sum += y * y; }
        return USUAL * M_SQRT1_2 / std::sqrt(sum / double(std::size(SINE)));
    }
    double last = 0, push = 0, level = 0;
};

// ---------------------------------------------------------------- echo
class Echo final : public Part {
public:
    Echo(const Kind &k, double r) : Part(k, r), rate(r), ring(size_t(samples(LONGEST, r)) + 4, 0) { from = to = place(); }      // 4: what `read` looks at around it
    void settle() ON_AUDIO override { Part::settle(); from = to = place(); left = 0; }
protected:
    double next(double in) ON_AUDIO override {
        if (left == 0 && place() != to) set_out();
        double wet;
        if (left > 0) {
            const double on = smooth(double(length - --left) / double(length)), now = double(from) + double(to - from) * on;
            wet = bends ? read(now) : read(double(from)) * (1 - on) + read(double(to)) * on;
            gap.now = now / rate;
        } else { wet = read(double(to)); gap.now = double(to) / rate; }
        slide.now = slide.goal;
        ring[at] = in + again.next() * wet;
        if (++at == ring.size()) at = 0;
        return in + amount.next() * wet;
    }
private:
    // The next change waits until the last one has ended in its own way
    void set_out() ON_AUDIO {
        from = to; to = place(); bends = slide.goal > 0.5; length = left = bends ? gap.length : slide.length;
    }
    long place() const ON_AUDIO { return std::lround(gap.goal * rate); }      // a whole sample: standing still, nothing is lost between two
    double back(size_t n) const ON_AUDIO { return ring[at >= n ? at - n : at + ring.size() - n]; }
    double read(double far) const ON_AUDIO {                        // so many samples ago. Between them: a cubic through the four around it (Catmull and Rom 1974)
        const size_t n = size_t(far); const double x = far - double(n);
        if (x == 0) return back(n);
        const double a = back(n - 1), b = back(n), c = back(n + 1), d = back(n + 2);
        return b + 0.5 * x * (c - a + x * (2 * a - 5 * b + 4 * c - d + x * (3 * (b - c) + d - a)));
    }
    Value &gap = values[0], &again = values[1], &amount = values[2], &slide = values[3];
    double rate;
    std::vector<double> ring;
    size_t at = 0;
    long from, to, length = 0, left = 0;                            // the reading places, in samples back
    bool bends = true;
};

template <class P> std::unique_ptr<Part> make_one(const Kind &k, double rate) { return std::make_unique<P>(k, rate); }
constexpr double SLOWEST = 0.05;                                    // seconds: one turn of the lowest that can be heard, 20 Hz
constexpr Kind KINDS[] = {{"strings", true, SLOWEST, {}, make_one<Strings>}, {"filter", false, SLOWEST, FILTER, make_one<Filter>},
                          {"drive", false, 0, DRIVE, make_one<Drive>}, {"echo", false, LONGEST, ECHO, make_one<Echo>}};
}
std::span<const Kind> kinds() { return KINDS; }
int Kind::find(const char *setting) const {
    for (size_t i = 0; i < facts.size(); i++) if (!std::strcmp(facts[i].name, setting)) return int(i);
    return -1;
}

// ---------------------------------------------------------------- the ear
// The limiter sees a little ahead: it knows how much each sample has to be turned down, takes the least of the last few and
// then their mean. So the gain is already low enough when the loud one comes out, and it never jumps.
namespace {
constexpr double CEILING = 0.8912509381337456;                      // -1 dB, 10^(-1/20): chosen, 2026-12-24
constexpr double AHEAD = 0.002;                                     // seconds: a whole wave of 500 Hz, so the gain doesn't follow single waves. First guess, 2026-12-24
constexpr double RELEASE = 0.2;                                     // seconds from nothing to all: first guess, 2026-12-24
constexpr double FALLS = 20;                                        // dB a second, the bar that shows the level: chosen 2026-12-24
}
Ear::Ear(double rate, double gate_time, double volume_time) : fade(samples(gate_time, rate)), look(samples(AHEAD, rate)), waiting(new double[size_t(look)]()), gains(new int64_t[size_t(look)]), low(new Least[size_t(look)]),
                        sum(ONE * look), back(std::llround(double(ONE) / (RELEASE * rate))), fall(std::pow(10, -FALLS / 20 / rate)) {
    Fact own = VOLUME; own.glide = volume_time;
    volume.begin(own, rate);
    std::fill_n(gains.get(), look, ONE);
}
int64_t Ear::least_of_last(int64_t need) ON_AUDIO {
    while (last > first && low[(last - 1) % look].value >= need) last--;
    if (last > first && low[first % look].at <= at - look) first++;
    low[last++ % look] = {need, at};
    return low[first % look].value;
}
float Ear::next(double in, bool open) ON_AUDIO {
    const double x = in * volume.next(), size = std::abs(x);
    gain = std::min(least_of_last(size > CEILING ? int64_t(CEILING / size * double(ONE)) : ONE), gain + back);
    int64_t &oldest = gains[at % look];
    sum += gain - oldest; oldest = gain;
    waiting[at % look] = x;
    at++;
    const double held = waiting[at % look] * (double(sum) / (double(ONE) * double(look)));
    if (fade > 0) gate = std::clamp(gate + (open ? 1.0 : -1.0) / double(fade), 0.0, 1.0); else gate = open;
    const double y = held * gate;
    peak = std::max(std::abs(y), peak * fall);
    level.store(peak, std::memory_order_relaxed);
    return float(y);
}
}
