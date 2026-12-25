#include "core.h"
#include "swap.h"
#include <vector>

namespace {
constexpr int BLOCK = 4096;                                         // samples at once: no Mac asks for more. So the program gets blocks as the Mac has them, and can tell when it is too slow for them
constexpr double FADE = 0.020;                                      // seconds, from one to the other and at the two ends of one's own: as everywhere here
constexpr double TAU = 6.283185307179586;

struct Loop { std::vector<float> side[2]; size_t at = 0; };         // empty: silence
/// Park and Miller 1988, from -1 to 1
struct Noise { double seed = 1; double next() { seed = std::fmod(seed * 16807, 2147483647); return seed / 1073741823.5 - 1; } };

std::unique_ptr<Loop> silent(double seconds, double rate) {
    auto r = std::make_unique<Loop>();
    for (auto &s : r->side) s.assign(size_t(samples_in(seconds, rate)), 0);
    return r;
}
// Adds a sound at a time. What is longer than the loop goes on at its beginning, so nothing is cut where it goes round
template <class F> void put(Loop &to, double seconds, double lasts, double rate, double left, double right, F next) {
    const size_t all = to.side[0].size(), from = size_t(samples_in(seconds, rate));
    for (long i = 0; i < samples_in(lasts, rate); i++) {
        const double x = next(double(i) / rate);
        const size_t at = (from + size_t(i)) % all;
        to.side[0][at] += float(x * left); to.side[1][at] += float(x * right);
    }
}
// All that follows is made up, the pitches, times and how fast it fades too: chosen 2026-12-24, and not yet by ear.
// A string as Karplus and Strong 1983 have it: noise goes round in a ring as long as one wave, and each time through the mean of two neighbours
std::unique_ptr<Loop> notes(double rate) {
    constexpr double EACH = 0.3, LASTS = 1.8, LOUD = 0.4;
    const int steps[] = {-12, -5, 0, 3, 7, 3, 10, 7};               // half tones from the A of 220 Hz
    auto r = silent(EACH * 8, rate);
    for (int n = 0; n < 8; n++) {
        const double length = rate / (220 * std::pow(2, steps[n] / 12.0)) - 0.5;      // the mean of two is half a sample late
        std::vector<double> ring(size_t(length) + 2);
        Noise noise{double(n + 1)}; for (double &x : ring) x = noise.next();
        size_t at = 0; double before = 0;
        const double rest = length - std::floor(length), pan = 0.5 + 0.3 * (n % 2 ? 1 : -1);
        put(*r, EACH * n, LASTS, rate, LOUD * std::sqrt(1 - pan), LOUD * std::sqrt(pan), [&](double t) {
            const size_t many = ring.size(), whole = size_t(length);
            const double a = ring[(at + many - whole) % many], b = ring[(at + many - whole - 1) % many];      // between two samples: on a straight line
            const double now = a + (b - a) * rest, x = 0.998 * 0.5 * (now + before);
            before = now; ring[at] = x; at = (at + 1) % many;
            return x * std::min({1.0, t / 0.001, (LASTS - t) / 0.05});
        });
    }
    return r;
}
std::unique_ptr<Loop> drum(double rate) {
    constexpr double BEAT = 0.25;                                   // 120 beats a minute, in halves
    auto r = silent(BEAT * 8, rate);
    for (int n : {0, 3, 4}) {                                       // the deep one: a sine that falls from 160 to 50 Hz
        double turned = 0;
        put(*r, BEAT * n, 0.4, rate, 0.7, 0.7, [&](double t) {
            turned += (50 + 110 * std::exp(-t / 0.03)) / rate;
            return std::sin(TAU * turned) * std::exp(-t / 0.1) * std::min({1.0, t / 0.001, (0.4 - t) / 0.05}); });
    }
    for (int n : {2, 6}) {                                          // the snare
        Noise noise{double(n)};
        put(*r, BEAT * n, 0.3, rate, 0.35, 0.35, [&](double t) {
            return (noise.next() * std::exp(-t / 0.05) + 0.5 * std::sin(TAU * 190 * t) * std::exp(-t / 0.04)) * std::min({1.0, t / 0.001, (0.3 - t) / 0.05}); });
    }
    for (int n = 0; n < 8; n++) {                                   // and the hat, more to one side
        Noise noise{double(n + 20)}; double before = 0;
        put(*r, BEAT * n, 0.1, rate, 0.08, 0.14, [&](double t) {
            const double x = noise.next(), y = x - before; before = x;
            return y * std::exp(-t / 0.015) * std::min(1.0, (0.1 - t) / 0.05); });
    }
    return r;
}
}

struct Core {
    explicit Core(double r) : rate(r), live(live_make(r), live_free), loops(samples_in(FADE, r), std::make_unique<Loop>()) {}
    const double rate;
    const std::unique_ptr<Live, decltype(&live_free)> live;
    Swap<Loop> loops;
    std::vector<double> sides[2] = {std::vector<double>(BLOCK), std::vector<double>(BLOCK)};      // the audio thread's
    // While the program rests nobody renders, and all of this is the host's
    void offer(std::unique_ptr<Loop> x) { loops.offer(std::move(x)); tidy(); }
    void tidy() { if (live_rests(live.get())) loops.settle(); else loops.tidy(); live_tidy(live.get()); }
    static double sample(Loop &l, int side) ON_AUDIO { return l.side[side].empty() ? 0 : double(l.side[side][l.at]); }
    static void on(Loop &l) ON_AUDIO { if (++l.at >= l.side[0].size()) l.at = 0; }
    void fill(float *left, float *right, int frames) ON_AUDIO;
};
void Core::fill(float *left, float *right, int frames) ON_AUDIO {
    float *const out[] = {left, right};
    double *const all[] = {sides[0].data(), sides[1].data()};
    for (int from = 0; from < frames; from += BLOCK) {
        const int many = std::min(BLOCK, frames - from);
        if (!live_rests(live.get())) {
            loops.take();
            Loop &now = loops.playing(), *old = loops.leaving();
            for (int i = 0; i < many; i++) {
                const double share = old ? loops.share() : 1;
                for (int side = 0; side < 2; side++) all[side][i] = old ? sample(now, side) * share + sample(*old, side) * (1 - share) : sample(now, side);
                on(now); if (old) on(*old);
            }
        }
        live_render(live.get(), all, all, many);                    // silence while it rests
        for (int side = 0; side < 2; side++) for (int i = 0; i < many; i++) out[side][from + i] = float(all[side][i]);
    }
}

Core *core_make(double rate) { return new Core(rate); }
void core_free(Core *core) { delete core; }
void core_play(Core *core, bool on) { live_play(core->live.get(), on); }
bool core_rests(const Core *core) { return live_rests(core->live.get()); }
void core_halt(Core *core) { live_halt(core->live.get()); core->tidy(); }
void core_tidy(Core *core) { core->tidy(); }
void core_fill(Core *core, float *left, float *right, int frames) ON_AUDIO { core->fill(left, right, frames); }
Live *core_live(Core *core) { return core->live.get(); }
void core_notes(Core *core) { core->offer(notes(core->rate)); }
void core_drum(Core *core) { core->offer(drum(core->rate)); }
void core_loop(Core *core, const float *left, const float *right, long frames) {
    auto r = std::make_unique<Loop>();
    const long n = std::min(samples_in(FADE, core->rate), frames / 2);
    for (int side = 0; side < 2; side++) {
        r->side[side].assign(side ? right : left, (side ? right : left) + frames);
        for (long i = 0; i < n; i++) for (long at : {i, frames - 1 - i}) r->side[side][size_t(at)] *= float(double(i) / double(n));      // so its end and its beginning meet at 0
    }
    core->offer(std::move(r));
}
