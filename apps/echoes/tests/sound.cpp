// Hears the core without speakers: it renders into memory, with each edit at a known sample.   sound RATE BLOCK
//   sound facts      the table of the parts, one setting a line, for test.sh to compare with words.lua
//   sound threads    two threads at once, for the build that looks for races
// Each check has a twin that has to fail, marked `notices`: a check that can't fail proves nothing.
#include "../mac/parts.h"
#include <cmath>
#include <complex>
#include <cstdio>
#include <cstdlib>
#include <functional>
#include <map>
#include <new>
#include <sstream>
#include <string>
#include <thread>
#include <vector>
using namespace echoes;

// ---------------------------------------------------------------- memory is counted
static std::atomic<long> living{0};
static thread_local bool on_audio = false;
void *operator new(size_t n) {
    if (on_audio) { std::puts("FAIL memory was taken while it renders"); std::abort(); }
    size_t *p = static_cast<size_t *>(std::malloc(n + 16)); if (!p) std::abort();
    *p = n; living += long(n); return p + 2;
}
void operator delete(void *p) noexcept {
    if (!p) return;
    if (on_audio) { std::puts("FAIL memory was freed while it renders"); std::abort(); }
    size_t *q = static_cast<size_t *>(p) - 2; living -= long(*q); std::free(q);
}
void operator delete(void *p, size_t) noexcept { operator delete(p); }

// ---------------------------------------------------------------- sources only for tests
constexpr double TAU = 2 * M_PI;
class Test : public Part {
public:
    Test(const Kind &k, double r) : Part(k, r), rate(r) {}
protected:
    double rate; long n = 0;
};
template <int HZ, int LOUD> class Sine final : public Test {        // LOUD: in hundredths
    using Test::Test;
    double next(double) ON_AUDIO override { return LOUD / 100.0 * std::sin(TAU * HZ * double(n++) / rate); }
};
class Burst final : public Test {                                   // 50 ms of noise, and then nothing
    using Test::Test;
    uint32_t seed = 1;
    double next(double) ON_AUDIO override {
        if (double(n++) >= 0.05 * rate) return 0;
        seed = uint32_t(uint64_t(seed) * 16807 % 2147483647); return 0.3 * (seed / 1073741823.5 - 1);
    }
};
class Click final : public Test {                                   // one sample, 100 ms after the start
    using Test::Test;
    double next(double) ON_AUDIO override { return n++ == long(0.1 * rate) ? 0.5 : 0; }
};
template <class P> std::unique_ptr<Part> one(const Kind &k, double r) { return std::make_unique<P>(k, r); }

struct Table {                                                      // the real parts and these. moving = false: every glide and fade takes no time
    std::vector<std::vector<Fact>> facts;
    std::vector<Kind> all;
    Times times;
    explicit Table(bool moving) {
        if (!moving) times = {0, 0, 0};
        for (auto &k : kinds()) {
            facts.emplace_back(k.facts.begin(), k.facts.end());
            if (!moving) for (auto &f : facts.back()) f.glide = 0;
        }
        for (size_t i = 0; i < facts.size(); i++) { all.push_back(kinds()[i]); all.back().facts = facts[i]; }
        all.push_back({"tone", true, 0, {}, one<Sine<440, 25>>});
        all.push_back({"quiet", true, 0, {}, one<Sine<440, 4>>});
        all.push_back({"held", true, 0, {}, one<Sine<400, 25>>});
        all.push_back({"low", true, 0, {}, one<Sine<100, 25>>});
        all.push_back({"middle", true, 0, {}, one<Sine<1000, 25>>});
        all.push_back({"high", true, 0, {}, one<Sine<8000, 25>>});
        all.push_back({"burst", true, 0, {}, one<Burst>});
        all.push_back({"click", true, 0, {}, one<Click>});
    }
};
static const Table &real() { static const Table t(true); return t; }
static const Table &jumpy() { static const Table t(false); return t; }

// ---------------------------------------------------------------- playing
/// the lines that the app tells, see words.lua. Gives why a description was refused
static std::string say(Core *core, const std::string &text) {
    std::istringstream lines(text); std::string line, why;
    while (std::getline(lines, line, '\n')) {
        std::istringstream in(line); std::string what, a, b; double v = 0;
        in >> what;
        if (what == "sound") core_begin(core);
        else if (what == "part") { in >> a >> b; core_part(core, a.c_str(), b.c_str()); }
        else if (what == "value") { in >> a >> b >> v; if (const char *bad = core_setting(core, a.c_str(), b.c_str(), v)) why = bad; }
        else if (what == "volume") { in >> v; if (const char *bad = core_volume(core, v)) why = bad; }
        else if (what == "connect") {
            std::vector<std::string> names; std::vector<const char *> list;
            while (in >> a) names.push_back(a);
            for (auto &n : names) list.push_back(n.c_str());
            core_connect(core, list.data(), int(list.size()));
        } else if (what == "done") { const char *bad = core_commit(core); why = bad ? bad : ""; }
    }
    return why;
}
using Sound = std::vector<float>;
struct Edit { double at; std::string text; };                       // at: in seconds
struct Player {
    Core *core; double rate; int block; long now = 0;
    Sound out;
    Player(const Table &t, double r, int b, const std::string &first) : core(make(r, t.all, t.times)), rate(r), block(b) { must(first); core_play(core, true); }
    ~Player() { core_free(core); }
    void must(const std::string &text) { const auto why = say(core, text); if (!why.empty()) { std::printf("FAIL a test's own description: %s\n%s\n", why.c_str(), text.c_str()); std::exit(1); } }
    void render(long frames) {
        out.resize(out.size() + size_t(frames));
        on_audio = true; core_render(core, out.data() + now, int(frames)); on_audio = false;
        now += frames;
    }
    /// up to that sample. It is tidied every 10 ms, whatever the blocks are
    void go(long to) {
        const long tidies = samples(0.01, rate);
        while (now < to) {
            const long next = std::min({to, now + block, (now / tidies + 1) * tidies});
            render(next - now);
            if (now % tidies == 0) core_tidy(core);
        }
    }
};
static Sound play(const Table &t, double rate, int block, const std::string &first, const std::vector<Edit> &edits, double seconds) {
    Player p(t, rate, block, first);
    for (auto &e : edits) { p.go(samples(e.at, rate)); p.must(e.text); }
    p.go(samples(seconds, rate));
    return p.out;
}

// ---------------------------------------------------------------- saying how it went
static int bad = 0, count = 0;
static std::string at_what;
static void check(const std::string &name, bool ok, const std::string &why = "") {
    count++;
    if (!ok) { bad++; std::printf("FAIL %s, %s: %s\n", at_what.c_str(), name.c_str(), why.c_str()); }
}
static void notices(const std::string &name, bool ok) { check(name + " (notices)", !ok, "its broken version passes"); }
static std::string say_numbers(double a, double b) { char s[99]; std::snprintf(s, sizeof s, "%.9g, and it may be %.9g", a, b); return s; }
static bool same_from(const Sound &a, const Sound &b, long from) {
    if (a.size() != b.size() || from >= long(a.size())) return false;
    for (size_t i = size_t(from); i < a.size(); i++) if (a[i] != b[i]) return false;
    return true;
}
static double loudest(const Sound &s, long from, long to) { double r = 0; for (long i = from; i < to; i++) r = std::max(r, std::abs(double(s[size_t(i)]))); return r; }

// ---------------------------------------------------------------- the same
static const std::string CHAIN = "sound\npart s strings\npart wah filter\npart tail echo\nconnect s wah tail\ndone";
static const std::vector<Edit> MANY = {{0.30001, "value wah cutoff 3000\nvalue tail gap 0.21"}, {0.5123, "sound\npart s strings\npart d drive\npart tail echo\npart wah filter\nconnect s tail wah\nconnect s d wah\ndone"},
    {0.52, "volume 0.9"}, {0.7, "value tail slide 0\nvalue tail gap 0.35"}, {0.9, CHAIN}, {0.905, "sound\npart s strings\nconnect s\ndone"}, {1.2, CHAIN}};
static void the_same(double rate, int block) {
    const Sound a = play(real(), rate, block, CHAIN, MANY, 1.6);
    check("two renders are the same", same_from(a, play(real(), rate, block, CHAIN, MANY, 1.6), 0));
    check("the size of the pieces doesn't matter", same_from(a, play(real(), rate, 333, CHAIN, MANY, 1.6), 0));
    auto later = MANY; later[0].at += 1 / rate;
    notices("the same", same_from(a, play(real(), rate, block, CHAIN, later, 1.6), 0));
}

// ---------------------------------------------------------------- no click
// The bend of a sound is its second difference, x[n+1] - 2 x[n] + x[n-1]. A sine of the size A that turns by w each sample has
// at most w² A. What a change may add is worked out from how it moves, with N its length in samples:
//   straight   g(n) x(n), g going D in N samples, so by m = D / N each: at its two corners g bends by m, and in between it
//              tilts the sine. m A + 2 m w A
//   ratio      the cutoff goes by q = ln(1000) / N each sample, from end to end. A Butterworth low-pass changes by at most 1.25 of itself for each
//              e-fold (the greatest |s H'(s)| for s = jx is 1.245, at x = 0.92), so it is a straight one with m = 1.25 q
//   bend       the place goes D samples by the curve 3x² - 2x³, at most v = 1.5 D / N a sample, and that speed changes by at most 6 D / N².
//              The sine turns (1 + v) times as fast: ((1 + v)² - 1) w² A, and (6 D / N²) w A
//   fade       two places, that same curve between them: the difference of both is at most 2 A. (6 / N²) 2 A + 2 (1.5 / N) w 2 A
//   crossing   connections go straight from 0 to 1 and from 1 to 0, so a straight one for each side. If a part is moved, one of them
//              then comes up one sample: v = 1 / N, straight: ((1 + v)² - 1) w² A + 2 v w A, which is under a tenth of its crossing
struct Change { std::string name, first, edit; double heard, size, adds; };      // heard: when it is, after the edit. size: A. adds: see above, without `w² A`
static double sharpest(const Sound &s, long from, long to) {
    double r = 0;
    for (long i = from; i < to; i++) r = std::max(r, std::abs(double(s[size_t(i + 1)]) - 2 * double(s[size_t(i)]) + double(s[size_t(i - 1)])));
    return r;
}
static std::vector<Change> changes(double rate) {
    const double w = TAU * 440 / rate, V = 0.5, A = 0.25, Q = 0.04, N = double(samples(0.02, rate));      // V: the volume it begins with
    auto straight = [&](double size, double by) { return by / N * size * (1 + 2 * w); };
    auto bend = [&](double size, double seconds) { const double n = 0.2 * rate, d = seconds * rate, v = 1.5 * d / n; return ((1 + v) * (1 + v) - 1) * w * w * size + 6 * d / n / n * w * size; };
    auto fade = [&](double size) { const double n = 0.05 * rate; return 12 / n / n * size + 6 / n * w * size; };
    auto chain = [](const std::string &source, const std::string &rest) { return "sound\npart s " + source + "\n" + rest + "\ndone"; };
    const std::string tone = chain("tone", "connect s"), F = "part f filter\nvalue f cutoff 600\n", D = "part d drive\nvalue d amount 0.7\n",
        E = "part e echo\nvalue e gap 0.1\nvalue e again 0.5\n", filter = chain("tone", F + "connect s f"), echo = chain("quiet", E + "connect s e");
    auto set = [&](const std::string &what, double v) { return "value " + what + " " + std::to_string(v); };
    const double ln = std::log(1000.0) * 1.25;
    // the drive at its most lets the peak of 0.25 be 0.25 / sqrt(2) and flat, and at 0 it is the sine: between them no sample goes further than 0.25. Its `amount` goes in squared,
    // so at most twice as fast as straight
    // from end to end `again` is 0: else what was read 16 times as fast would be read once more
    const std::string O = "part e echo\nvalue e again 0\n";
    const double once = 0.5 * Q, wet = 0.5 * Q / 0.5, most = Q / 0.1;               // the echoes of `quiet` with again = 50% and amount 50%, and with 90%
    return {
        {"volume up", chain("tone", "volume 0\nconnect s"), "volume 1", 0, A, straight(A, 1)},
        {"volume down", chain("tone", "volume 1\nconnect s"), "volume 0", 0, A, straight(A, 1)},
        {"cutoff up", chain("tone", "part f filter\nvalue f cutoff 20\nconnect s f"), set("f cutoff", 20000), 0, V * A, straight(V * A, ln)},
        {"cutoff down", chain("tone", "part f filter\nvalue f cutoff 20000\nconnect s f"), set("f cutoff", 20), 0, V * A, straight(V * A, ln)},
        {"drive up", chain("tone", "part d drive\nvalue d amount 0\nconnect s d"), set("d amount", 1), 0, V * A, straight(V * A, 2)},
        {"drive down", chain("tone", "part d drive\nvalue d amount 1\nconnect s d"), set("d amount", 0), 0, V * A, straight(V * A, 2)},
        {"echo's amount up", chain("quiet", E + "value e amount 0\nconnect s e"), set("e amount", 1), 0, V * 3 * Q, straight(V * 2 * Q, 1)},
        {"echo's amount down", chain("quiet", E + "value e amount 1\nconnect s e"), set("e amount", 0), 0, V * 3 * Q, straight(V * 2 * Q, 1)},
        {"again up", chain("quiet", E + "value e again 0\nconnect s e"), set("e again", 0.9), 0.1, V * (Q + 0.5 * most), straight(V * 0.5 * most, 0.9)},
        {"again down", chain("quiet", E + "value e again 0.9\nconnect s e"), set("e again", 0), 0.1, V * (Q + 0.5 * most), straight(V * 0.5 * most, 0.9)},
        {"gap longer, sliding", echo, set("e gap", 0.113), 0, V * (Q + wet), bend(V * wet, 0.013)},
        {"gap from end to end, sliding", chain("quiet", O + "value e gap 0.001\nconnect s e"), set("e gap", 2), 0, V * (Q + once), bend(V * once, 1.999)},
        {"gap back from end to end, sliding", chain("quiet", O + "value e gap 2\nconnect s e"), set("e gap", 0.001), 0, V * (Q + once), bend(V * once, 1.999)},
        {"gap longer, not sliding", chain("quiet", E + "value e slide 0\nconnect s e"), set("e gap", 0.113), 0, V * (Q + wet), fade(V * wet)},
        {"gap from end to end, not sliding", chain("quiet", O + "value e slide 0\nvalue e gap 0.001\nconnect s e"), set("e gap", 2), 0, V * (Q + once), fade(V * once)},
        {"gap back from end to end, not sliding", chain("quiet", O + "value e slide 0\nvalue e gap 2\nconnect s e"), set("e gap", 0.001), 0, V * (Q + once), fade(V * once)},
        {"a filter put in", tone, filter, 0, V * A, straight(V * A, 2)},
        {"a filter taken out", filter, tone, 0, V * A, straight(V * A, 2)},
        {"an echo put in", chain("quiet", "connect s"), echo, 0.1, V * (Q + wet), straight(V * (Q + wet), 2)},
        {"an echo taken out", echo, chain("quiet", "connect s"), 0.1, V * (Q + wet), straight(V * (Q + wet), 2)},
        {"a part moved to the other side", chain("tone", F + D + "connect s f d"), chain("tone", F + D + "connect s d f"), 0, V * A, straight(V * A, 2.2)},
        {"a second way beside the first", filter, chain("tone", F + D + "connect s f\nconnect s d"), 0, 2 * V * A, straight(V * A, 2)},
        {"silence", tone, "sound\ndone", 0, V * A, straight(V * A, 1)},
    };
}
static void no_click(double rate, int block) {
    for (auto &c : changes(rate)) {
        // at the top of the sine, where a jump of its size is the greatest, and where it goes through 0, where one of its speed is
        auto look = [&](const Table &t, double turn) {
            const double at = 2.5 + turn / 440;                     // after more than 2 s even the longest echo sounds
            const Sound s = play(t, rate, block, c.first, {{at, c.edit}}, 6);
            // the steady sound before and after: what the parts themselves make of the sine, like the edges of a drive
            const long edit = samples(at, rate), ms = samples(0.001, rate);
            const double steady = std::max(sharpest(s, edit - 100 * ms, edit - ms), sharpest(s, samples(5.8, rate), samples(5.99, rate)));
            return std::pair(sharpest(s, edit - ms, edit + samples(c.heard, rate) + 300 * ms), std::max(steady, std::pow(TAU * 440 / rate, 2) * c.size) + c.adds);
        };
        bool jumps = false;
        for (double turn : {0.0, 0.25}) {
            const auto [is, may] = look(real(), turn);
            check("no click: " + c.name, is <= may, "it bends by " + say_numbers(is, may));
            const auto [is2, may2] = look(jumpy(), turn);
            jumps = jumps || is2 > may2;
        }
        notices("no click: " + c.name, !jumps);
    }
}

// ---------------------------------------------------------------- tails
static void tails(double rate, int block) {
    const std::string first = "sound\npart b burst\npart wah filter\npart tail echo\nvalue tail again 0.7\nconnect b wah tail\ndone";
    const std::string direct = "sound\npart b burst\npart tail echo\nvalue tail again 0.7\nconnect b tail\ndone";
    const double at = 0.6, end = 3;
    const long over = samples(at + 0.021, rate);                    // the fades take 20 ms
    const Sound with = play(real(), rate, block, first, {}, end), without = play(real(), rate, block, direct, {}, end);
    auto after = [&](const Sound &plain, const std::string &begin, const std::string &edit) { return same_from(plain, play(real(), rate, block, begin, {{at, edit}}, end), over); };
    check("the tail is heard at all", loudest(with, over, long(with.size())) > 0.01);
    check("a filter put in before the echo keeps its tail", after(without, direct, first));
    check("a filter taken out before it, too", after(with, first, direct));
    check("another setting keeps the tail", after(with, first, "value wah cutoff 3000"));
    check("another order in the file keeps it", after(with, first, "sound\npart tail echo\nvalue tail again 0.7\npart wah filter\npart b burst\nconnect b wah tail\ndone"));
    check("a second way that shares the echo keeps it", after(with, first, "sound\npart b burst\npart d drive\npart wah filter\npart tail echo\nvalue tail again 0.7\nconnect b wah tail\nconnect b d tail\ndone"));
    check("an echo that is taken out rings out", after(without, direct, "sound\npart b burst\nconnect b\ndone"));
    check("and goes on when it is put back", same_from(without, play(real(), rate, block, direct, {{at, "sound\npart b burst\nconnect b\ndone"}, {at + 0.5, direct}}, end), over));
    std::string other = first; for (size_t i; (i = other.find("tail")) != std::string::npos;) other.replace(i, 4, "echo2");
    // an echo of another name is another echo. The old one rings out, so what was there is heard on, but nothing comes to the new one
    notices("tails", same_from(play(real(), rate, block, direct, {{at, "value tail again 0.69"}}, end), without, over));

    Player p(real(), rate, block, "sound\npart b burst\nconnect b\ndone");
    p.go(samples(0.3, rate));
    const long before = living - long(p.out.capacity() * sizeof(float));
    p.must("sound\npart b burst\npart tail echo\nvalue tail gap 1.9\nvalue tail again 0.9\nconnect b tail\ndone"); p.go(samples(0.4, rate));
    const long there = living - long(p.out.capacity() * sizeof(float));
    p.must("sound\npart b burst\nconnect b\ndone"); p.go(samples(0.4 + 10.1, rate));      // 10 s are the most, and then its fade
    const long after_all = living - long(p.out.capacity() * sizeof(float));
    check("the memory of a part that rang out is freed", there - before > long(2 * rate) * 8 && std::abs(after_all - before) < 2000, say_numbers(double(after_all), double(before)));
    notices("the memory of a part that rang out is freed", std::abs(there - before) < 2000);
}

// ---------------------------------------------------------------- all or nothing
static void all_or_nothing(double rate, int block) {
    const std::vector<std::string> wrong = {
        "sound\npart b strings\npart x reverb\nconnect b x\ndone", "sound\npart b strings\npart b filter\nconnect b\ndone", "sound\npart b strings\nconnect b nobody\ndone",
        "sound\npart s strings\npart wah filter\nvalue wah cutoff 19\nconnect s wah\ndone", "sound\npart s strings\npart wah filter\nvalue wah cutoff nan\nconnect s wah\ndone",
        "sound\npart s strings\npart wah filter\nvalue wah gap 1\nconnect s wah\ndone", "sound\nvolume 1.1\npart s strings\nconnect s\ndone",
        "sound\npart s strings\npart wah filter\npart tail echo\nconnect s wah tail\nconnect tail wah\ndone", "sound\npart s strings\npart wah filter\nconnect wah s\ndone",
        "value wah cutoff 5", "value nobody cutoff 500", "value wah gap 1", "volume -1", "done",
        [] { std::string r = "sound\n"; for (int i = 0; i <= ROOM; i++) r += "part p" + std::to_string(i) + " drive\n"; return r + "done"; }()};
    const Sound plain = play(real(), rate, block, CHAIN, {}, 1);
    for (auto &w : wrong) {
        Player p(real(), rate, block, CHAIN);
        p.go(samples(0.45, rate));
        std::string text = w; if (const size_t n = text.find("cutoff nan"); n != std::string::npos) text = "";
        bool told;
        if (text.empty()) { core_begin(p.core); core_part(p.core, "wah", "filter"); told = core_setting(p.core, "wah", "cutoff", std::nan("")) && core_commit(p.core); }
        else told = !say(p.core, text).empty();
        p.go(samples(1, rate));
        check("a wrong description is told and changes nothing", told && same_from(plain, p.out, 0), (told ? "" : "it wasn't told: ") + w);
    }
    notices("a wrong description changes nothing", same_from(plain, play(real(), rate, block, CHAIN, {{0.45, "sound\npart s strings\npart wah filter\nvalue wah cutoff 20\nconnect s wah\ndone"}}, 1), 0));
}

// ---------------------------------------------------------------- each part does what it says
static std::complex<double> tone_in(const Sound &s, double hz, double rate, long from, long length) {      // with a Hann window: neighbours don't get in
    std::complex<double> r = 0;
    for (long i = 0; i < length; i++) r += double(s[size_t(from + i)]) * (1 - std::cos(TAU * double(i) / double(length))) * std::polar(1.0, -TAU * hz * double(i) / rate);
    return r;
}
static double cents(double a, double b) { return 1200 * std::log2(a / b); }
static std::vector<double> turns(const Sound &s, long from, long to) {        // the length of each turn of a sine, between two ways up through 0
    std::vector<double> r; double last = -1;
    for (long i = from; i < to; i++) {
        const double a = s[size_t(i - 1)], b = s[size_t(i)];
        if (a < 0 && b >= 0) { const double at = double(i) - b / (b - a); if (last >= 0) r.push_back(at - last); last = at; }
    }
    return r;
}
static void parts(double rate, int block) {
    for (auto &[name, hz] : std::map<std::string, double>{{"low", 100}, {"middle", 1000}, {"high", 8000}}) {
        auto down = [&](double cutoff) {
            const std::string s = "sound\npart s " + name + "\n";
            const Sound a = play(real(), rate, block, s + "connect s\ndone", {}, 1), b = play(real(), rate, block, s + "part f filter\nvalue f cutoff " + std::to_string(cutoff) + "\nconnect s f\ndone", {}, 1);
            const long from = samples(0.5, rate), length = samples(0.4, rate);
            return 20 * std::log10(std::abs(tone_in(b, hz, rate, from, length)) / std::abs(tone_in(a, hz, rate, from, length)));
        };
        const double db = down(hz);                                 // 1 / sqrt(2) is -3.0103 dB
        check("a filter is 3 dB down at its cutoff, " + name, std::abs(db + 3.0103) < 0.1, say_numbers(db, -3.0103));
        notices("a filter is 3 dB down at its cutoff, " + name, std::abs(down(hz * 1.05) + 3.0103) < 0.1);
    }
    for (double gap : {0.001, 0.1234, 0.3, 2.0}) {
        const Sound s = play(real(), rate, block, "sound\npart c click\npart e echo\nvalue e again 0.4\nvalue e amount 1\nvalue e gap " + std::to_string(gap) + "\nconnect c e\ndone", {}, 4.5);
        std::vector<long> at; for (size_t i = 0; i < s.size() && at.size() < 3; i++) if (s[i] != 0) at.push_back(long(i));
        const long g = std::lround(gap * rate);
        auto comes = [&](long after) { return at.size() == 3 && at[1] - at[0] == after && at[2] - at[1] == after && std::abs(double(s[size_t(at[2])]) / double(s[size_t(at[1])]) - 0.4) < 1e-6; };
        check("the echo comes after `gap` to the sample", comes(g), std::to_string(at.size() > 1 ? at[1] - at[0] : -1) + " and not " + std::to_string(g));
        notices("the echo comes after `gap` to the sample", comes(g + 1));
    }

    // 300 to 310 ms with a tone of 400 Hz: 4 whole turns, so both places are at the same point of it. Then a fade can't be heard at all, and what bends is the pitch itself.
    // Sliding: the place moves by 1.5 * 10 ms / 200 ms = 0.075 at most, so the pitch goes down to 0.925 of it. That is -135.0 cents
    auto wet = [&](int slide) {                                     // the echo alone: with it, minus without it
        const std::string s = "sound\npart h held\npart e echo\nvalue e again 0\nvalue e slide " + std::to_string(slide) + "\nvalue e amount ", go = "\nconnect h e\ndone";
        Sound a = play(real(), rate, block, s + "1" + go, {{1, "value e gap 0.31"}}, 2), b = play(real(), rate, block, s + "0" + go, {{1, "value e gap 0.31"}}, 2);
        for (size_t i = 0; i < a.size(); i++) a[i] -= b[i];
        double low = 0, high = 0;
        for (double t : turns(a, samples(0.9, rate), samples(1.9, rate))) { const double c = cents(rate / t, 400); low = std::min(low, c); high = std::max(high, c); }
        return std::pair(low, high);
    };
    const auto [low, high] = wet(1); const auto [low2, high2] = wet(0);
    check("`slide = yes` bends the pitch as far as worked out", std::abs(low + 135.0) < 3 && high < 3, say_numbers(low, -135));
    check("`slide = no` leaves it", low2 > -3 && high2 < 3, say_numbers(low2, high2));
    notices("`slide = no` leaves it", low > -3 && high < 3);

    // the notes of the round, by hand from 440 * 2^((n - 69) / 12): e3 b3 e4 g4 b4 g4 e4 b3
    const double NOTES[] = {164.8138, 246.9417, 329.6276, 391.9954, 493.8833, 391.9954, 329.6276, 246.9417};
    const Sound s = play(real(), rate, block, "sound\npart s strings\nconnect s\ndone", {}, 3.3);
    for (int i = 0; i < 8; i++) {
        const long from = samples(0.4 * i + 0.05, rate), length = samples(0.25, rate), on = samples(0.05, rate);
        const double turned = std::arg(tone_in(s, NOTES[i], rate, from + on, length) * std::conj(tone_in(s, NOTES[i], rate, from, length)) * std::polar(1.0, -TAU * NOTES[i] * double(on) / rate));
        const double is = NOTES[i] + turned / TAU / (double(on) / rate), off = cents(is, NOTES[i]);
        check("note " + std::to_string(i + 1) + " is in tune", std::abs(off) < 3, say_numbers(is, NOTES[i]) + " Hz");
        notices("a note is in tune", std::abs(cents(is, NOTES[i] * 1.0035)) < 3);      // 6 cents off
    }
    // evened out: a sine of the usual peak comes out as loud as it goes in, at any amount
    const Sound plain = play(real(), rate, block, "sound\npart s tone\nconnect s\ndone", {}, 1);
    auto power = [&](const Sound &x) { double r = 0; for (long i = samples(0.5, rate); i < samples(0.9, rate); i++) r += double(x[size_t(i)]) * double(x[size_t(i)]); return r; };
    for (const char *amount : {"0", "0.1", "0.3", "0.6", "1"}) {
        const double db = 10 * std::log10(power(play(real(), rate, block, std::string("sound\npart s tone\npart d drive\nvalue d amount ") + amount + "\nconnect s d\ndone", {}, 1)) / power(plain));
        check(std::string("a drive of ") + amount + " is as loud as without", std::abs(db) < 0.1, say_numbers(db, 0.1) + " dB");
    }
}

// ---------------------------------------------------------------- on and off
static void on_and_off(double rate, int block) {
    Player p(real(), rate, block, "sound\npart s tone\nconnect s\ndone");
    const double w = TAU * 440 / rate, may = 0.125 * (w * w + (1 + 2 * w) / double(samples(0.02, rate)));      // straight, see `no click`
    p.go(samples(0.5, rate)); core_play(p.core, false); p.go(samples(0.55, rate));
    check("off is silence, and nobody has to render", core_rests(p.core) && loudest(p.out, samples(0.5215, rate), p.now) == 0 && core_level(p.core) == 0);
    core_play(p.core, true); p.go(samples(0.7, rate));
    const double bent = sharpest(p.out, samples(0.1, rate), p.now - 1);      // from 0.1 s: a tone that only begins is a bend of its own
    check("off and on are fades", bent <= may, say_numbers(bent, may));
    core_play(p.core, false); p.go(samples(0.75, rate));
    p.must("sound\npart s tone\npart f filter\nvalue f cutoff 300\nconnect s f\ndone");
    check("what is said meanwhile is there at once", core_number(p.core, "f", "cutoff") == 300);
    core_play(p.core, true); p.go(samples(1, rate));
    Player hard(jumpy(), rate, block, "sound\npart s tone\nconnect s\ndone");
    hard.go(samples(0.5 + 0.25 / 440, rate)); core_play(hard.core, false); hard.go(samples(0.55, rate));
    notices("off and on are fades", sharpest(hard.out, samples(0.1, rate), hard.now - 1) <= may);
    const Sound there = play(real(), rate, block, "sound\npart s tone\npart f filter\nvalue f cutoff 300\nconnect s f\ndone", {}, 1);
    check("and on again it is all of the new sound", std::abs(loudest(p.out, samples(0.9, rate), p.now) / loudest(there, samples(0.9, rate), long(there.size())) - 1) < 0.01);
    core_play(p.core, false); p.render(1); core_play(p.core, true); p.go(samples(1.1, rate));
    check("off and on at once goes on", !core_rests(p.core) && loudest(p.out, samples(1.05, rate), p.now) > 0.01);
    core_halt(p.core);
    check("when nobody renders any more, it rests", core_rests(p.core));
}

// ---------------------------------------------------------------- limits
static void limits(double rate, int block) {
    std::string all = "sound\nvolume 1\npart s strings\npart t tone\n", way;
    for (const char *d : {"a", "b"}) { all += std::string("part d") + d + " drive\nvalue d" + d + " amount 1\n"; way += std::string(" d") + d; }
    for (const char *e : {"x", "y", "z"}) { all += std::string("part ") + e + " echo\nvalue " + e + " again 0.9\nvalue " + e + " amount 1\n"; way += std::string(" ") + e; }
    all += "part f filter\nvalue f cutoff 20000\nconnect s" + way + " f\nconnect t" + way + " f\ndone";
    const Sound s = play(real(), rate, block, all, {}, 60);
    const float ceiling = float(std::pow(10, -1 / 20.0));
    bool numbers = true; for (float x : s) numbers = numbers && std::isfinite(x);
    const double top = loudest(s, 0, long(s.size()));
    check("nothing is over -1 dB, and all are numbers, in 60 s at the highest", numbers && top <= double(ceiling), say_numbers(top, double(ceiling)));
    check("and it was loud enough to need the limiter", top > 0.89);
    notices("nothing is over -1 dB", top <= double(ceiling) * 0.99);
}
// An output may have a low rate, like a headset in a call. Then the highest cutoff is above all that rate can hold
static int low_rates() {
    for (double rate : {8000.0, 16000.0, 24000.0, 32000.0}) {
        at_what = std::to_string(int(rate)) + " Hz";
        const std::string first = "sound\nvolume 1\npart s strings\npart f filter\nvalue f cutoff 20000\nconnect s f\ndone";
        const Sound s = play(real(), rate, 64, first, {{2, "value f cutoff 500"}}, 4);
        bool numbers = true; for (float x : s) numbers = numbers && std::isfinite(x);
        check("the highest cutoff gives numbers", numbers);
        check("and sounds, also when it comes down again", loudest(s, 0, samples(2, rate)) > 0.01 && loudest(s, samples(3, rate), long(s.size())) > 0.001);
    }
    std::printf("low rates: %d checks, %d failed\n", count, bad);
    return bad ? 1 : 0;
}
struct Chance {                                                     // Park and Miller 1988
    uint32_t seed;
    int below(int n) { seed = uint32_t(uint64_t(seed) * 16807 % 2147483647); return int(seed % uint32_t(n)); }
    double part() { return below(10001) / 10000.0; }
};
static std::string any_sound(Chance &c) {                           // of any parts in any order. What isn't connected is there too
    static const char *WHAT[] = {"filter", "drive", "echo"};
    std::string r = "sound\nvolume " + std::to_string(c.part()) + "\npart s strings\n", ways;
    std::vector<int> all; for (int i = 0; i < 8; i++) if (c.below(2)) all.insert(all.begin() + c.below(int(all.size()) + 1), i);
    for (int i : all) r += "part p" + std::to_string(i) + " " + WHAT[(i + (c.below(9) == 0)) % 3] + "\n";
    for (int k = c.below(3) + 1; k > 0; k--) { ways += "connect s"; for (int i : all) if (c.below(3)) ways += " p" + std::to_string(i); ways += "\n"; }
    return r + ways + "done";
}
static std::string any_value(Chance &c) {
    static const char *SET[] = {"cutoff", "gap", "again", "amount", "slide"};
    const int k = c.below(5); const double x = c.part();
    return "value p" + std::to_string(c.below(8)) + " " + SET[k] + " " + std::to_string(k == 0 ? 20 + x * 19980 : k == 1 ? 0.001 + x * 1.999 : k == 2 ? x * 0.9 : k == 4 ? std::round(x) : x);
}
static void any_edits(double rate, int block) {
    Chance c{uint32_t(rate) + uint32_t(block)};
    const std::string quiet = "sound\npart s strings\nconnect s\ndone";
    Player p(real(), rate, block, quiet);
    p.go(samples(0.1, rate));
    auto held = [&] { return living - long(p.out.capacity() * sizeof(float)); };
    const long before = held();
    double top = 0; bool numbers = true; long most = 0, taken = 0;
    while (taken < 10000) {
        taken += say(p.core, c.below(3) ? any_value(c) : any_sound(c)).empty();
        p.go(p.now + 1 + c.below(int(samples(0.02, rate))));
        for (float x : p.out) { numbers = numbers && std::isfinite(x); top = std::max(top, std::abs(double(x))); }
        p.out.clear(); p.now = 0; most = std::max(most, held());
    }
    p.must(quiet); p.go(samples(10.5, rate));
    const long after = held();
    check("10000 edits by chance: all are numbers under -1 dB", numbers && top <= double(float(std::pow(10, -1 / 20.0))), say_numbers(top, 0.891250908));
    // at most 32 parts that ring and 8 + 1 that sound, for a moment one sound more: each at most an echo of 2 s, and one more echo for the rest
    check("their memory stays within the room there is", most - before < long(50 * (2 * rate + 4) * 8), say_numbers(double(most - before), 50 * (2 * rate + 4) * 8));
    check("and after them it is what it was", std::abs(after - before) < 2000, say_numbers(double(after), double(before)));
    std::vector<char> leak(3000);
    notices("the memory is what it was", std::abs(held() - before) < 2000);
}

// ---------------------------------------------------------------- the rest
static void facts() {
    auto row = [](const char *what, const Fact &f) { std::printf("%s %s %.14g %.14g %.14g\n", what, f.name, f.start, f.least, f.most); };
    std::printf("room %d\n", ROOM);
    for (auto &k : kinds()) { std::printf("%s %s\n", k.source ? "source" : "part", k.name); for (auto &f : k.facts) row(k.name, f); }
    row("all", VOLUME);
}
static int threads() {                                              // the compiler's own tool looks on, see test.sh
    Core *core = make(48000, real().all, real().times);
    std::atomic<bool> stop{false}; std::atomic<bool> fine{true};
    std::thread audio([&] {
        std::vector<float> out(64);
        while (!stop) { on_audio = true; core_render(core, out.data(), 64); on_audio = false; for (float x : out) if (!std::isfinite(x)) fine = false; }
    });
    Chance c{7};
    for (int i = 0; i < 6000; i++) {
        if (c.below(20) == 0) core_play(core, c.below(3) > 0);
        say(core, c.below(3) ? any_value(c) : any_sound(c)); core_tidy(core);
        core_number(core, "p1", "gap"); core_level(core);
        if (c.below(4) == 0) std::this_thread::sleep_for(std::chrono::microseconds(c.below(400)));
    }
    stop = true; audio.join(); core_halt(core); core_free(core);
    std::puts(fine ? "threads: ok" : "FAIL threads: not a number");
    return fine ? 0 : 1;
}
int main(int n, char **v) {
    const std::string what = n > 1 ? v[1] : "";
    if (what == "facts") { facts(); return 0; }
    if (what == "threads") return threads();
    if (what == "low") return low_rates();
    const double rate = std::atof(what.c_str()); const int block = n > 2 ? std::atoi(v[2]) : 0;
    if (rate <= 0 || block <= 0) { std::puts("sound RATE BLOCK, or: sound facts"); return 1; }
    at_what = what + " Hz in pieces of " + v[2];
    for (auto &t : {the_same, no_click, tails, all_or_nothing, parts, on_and_off, limits, any_edits}) t(rate, block);
    std::printf("%s: %d checks, %d failed\n", at_what.c_str(), count, bad);
    return bad ? 1 : 0;
}
