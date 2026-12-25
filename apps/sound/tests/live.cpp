// Hears mac/live.cpp without speakers: it renders into memory, with each edit at a known sample. live.sh makes the folder it needs.
//   live FOLDER RATE BLOCK     BLOCK is a number of samples, or `any`: a different length each time
//   live FOLDER slow           one that takes too long, and one that breaks while it plays
//   live FOLDER threads        two threads at once, for the build that looks for races
// Each check has a twin that has to fail, marked `notices`: a check that can't fail proves nothing.
#include "../mac/rules.h"
#include "made.h"                                                   // the C++ of a sound with a C++ part: `Warmed`
#include "warm.h"
#include <atomic>
#include <cfenv>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <functional>
#include <malloc/malloc.h>
#include <memory>
#include <mutex>
#include <sstream>
#include <string>
#include <thread>
#include <vector>

// ---------------------------------------------------------------- memory is counted: the Mac's own malloc says each time somebody asks it, Lua or C++
extern "C" { extern void (*malloc_logger)(uint32_t, uintptr_t, uintptr_t, uintptr_t, uintptr_t, uint32_t); }
static thread_local bool on_audio = false;
static thread_local long asked = 0;
static void count_it(uint32_t, uintptr_t, uintptr_t, uintptr_t, uintptr_t, uint32_t) { if (on_audio) asked++; }
#if __has_feature(address_sanitizer) || __has_feature(thread_sanitizer)
constexpr bool COUNTS = false;                                      // these bring a malloc of their own, which says nothing
#else
constexpr bool COUNTS = true;
#endif

// ---------------------------------------------------------------- saying how it went
static int bad = 0, count = 0;
static std::string at_what;
static void check(const std::string &name, bool ok, const std::string &why = "") {
    count++;
    if (!ok) { bad++; std::printf("FAIL %s, %s: %s\n", at_what.c_str(), name.c_str(), why.c_str()); }
}
static void notices(const std::string &name, bool ok) { check(name + " (notices)", !ok, "its broken version passes"); }
static std::string say(const char *form, double a, double b = 0, double c = 0) { char s[200]; std::snprintf(s, sizeof s, form, a, b, c); return s; }

// ---------------------------------------------------------------- what live.sh has made
static std::string folder;
static std::string text_of(const std::string &name) {
    std::ifstream f(folder + "/" + name, std::ios::binary); std::stringstream s; s << f.rdbuf();
    if (!f) { std::printf("FAIL there is no %s\n", name.c_str()); std::exit(1); }
    return s.str();
}
static std::vector<std::string> lines_of(const std::string &name) { std::istringstream f(text_of(name)); std::vector<std::string> r; for (std::string l; std::getline(f, l);) r.push_back(l); return r; }
struct Sides { std::vector<double> side[2]; long size() const { return long(side[0].size()); } };
static Sides sides_of(const std::string &name) {
    const std::string s = text_of(name); Sides r;
    std::vector<double> all(s.size() / 8); std::memcpy(all.data(), s.data(), all.size() * 8);
    for (size_t i = 0; i < all.size(); i++) r.side[i % 2].push_back(all[i]);
    return r;
}
struct Program { std::string name, lua; std::vector<std::string> names; };
static Program program(const std::string &name) { return {name, text_of(name + ".lua"), lines_of(name + ".names")}; }
static std::string with(std::string text, const std::string &what, const std::string &instead) {      // every one of them
    size_t at = text.find(what);
    if (at == std::string::npos) { std::printf("FAIL the made Lua has no `%s` any more\n", what.c_str()); std::exit(1); }
    for (; at != std::string::npos; at = text.find(what, at + instead.size())) text.replace(at, what.size(), instead);
    return text;
}

// ---------------------------------------------------------------- playing
static const LiveRules RAW{0, INFINITY, 0};                         // no fade, no limit, and never too late: what the Lua itself gives
static const LiveRules PATIENT{0.020, 1, 0};                        // as usual, but these tests run beside others, so it may take its time
static LiveRules crossing() { return {0.020, INFINITY, 0}; }
static std::string load(Live *live, const Program &p) {
    std::vector<const char *> n; for (auto &x : p.names) n.push_back(x.c_str());
    const char *wrong = live_load(live, p.lua.c_str(), n.data(), int(n.size()));
    return wrong ? wrong : "";
}
static LiveRules plugin() { return {0.020, INFINITY, 3}; }           // as a plugin has it. Its tests are patient, by live_patient
struct Player {
    std::vector<double> values;                                     // one for each input of a plugin. None: there are no inputs
    bool behind = false;                                            // planted: the values come a block late
    Live *live; const Sides &in; int block; long now = 0, seed = 7, asks = 0;
    Sides out;
    Player(double rate, const LiveRules &rules, const Sides &i, int b) : live(live_make_with(rate, rules)), in(i), block(b) { for (auto &s : out.side) s.reserve(size_t(i.size())); }
    ~Player() { live_free(live); }
    Player(const Player &) = delete;
    void must(const Program &p) { const std::string w = load(live, p); if (!w.empty()) { std::printf("FAIL a test's own program, %s: %s\n", p.name.c_str(), w.c_str()); std::exit(1); } }
    void render(long frames) {
        if (now + frames > in.size()) { std::puts("FAIL a test wants more than goes in"); std::exit(1); }
        for (auto &s : out.side) s.resize(size_t(now + frames));
        const double *const from[] = {in.side[0].data() + now, in.side[1].data() + now};
        double *const to[] = {out.side[0].data() + now, out.side[1].data() + now};
        asked = 0; on_audio = true;
        if (!values.empty() && !behind) live_values(live, values.data());
        live_render(live, from, to, int(frames));
        if (!values.empty() && behind) live_values(live, values.data());
        on_audio = false; asks += asked;
        now += frames;
    }
    long next() { if (block > 0) return block; seed = seed * 16807 % 2147483647; return 1 + seed % 1300; }      // some longer than what Lua gets at once
    void go(long to) { while (now < to) { render(std::min(to - now, next())); live_tidy(live); } }
};
static long first_other(const std::function<double(int, long)> &a, const std::function<double(int, long)> &b, long from, long to) {      // compared as bits
    for (long i = from; i < to; i++) for (int s = 0; s < 2; s++) { const double x = a(s, i), y = b(s, i); if (std::memcmp(&x, &y, 8)) return i; }
    return -1;
}
static std::function<double(int, long)> at(const Sides &x) { return [&x](int s, long i) { return x.side[s][size_t(i)]; }; }
static double loudest(const Sides &x, long from, long to) { double r = 0; for (auto &s : x.side) for (long i = from; i < to; i++) r = std::max(r, std::abs(s[size_t(i)])); return r; }

// ---------------------------------------------------------------- the same bits as render.lua
struct Turn { int knob; long at; double value; };
static std::vector<Turn> turns_of(const std::string &name) {
    std::vector<Turn> r;
    for (auto &l : lines_of(name)) { Turn t{}; if (std::sscanf(l.c_str(), "%d %ld %la", &t.knob, &t.at, &t.value) == 3) r.push_back(t); }
    std::stable_sort(r.begin(), r.end(), [](auto &a, auto &b) { return a.at < b.at; });
    return r;
}
static void play_turned(Player &p, const Program &x, const std::vector<Turn> &turns) {
    p.must(x); live_play(p.live, true);
    for (auto &t : turns) { p.go(t.at); live_turn(p.live, t.knob, t.value); }
    p.go(p.in.size());
}
static void same_bits(const std::string &rate, int block, const Sides &in, const std::vector<Program> &all) {
    const double hz = std::atof(rate.c_str());
    for (auto &x : all) {
        const Sides want = sides_of(x.name + "-" + rate + ".out");
        auto turns = turns_of(x.name + "-" + rate + ".turns");
        Player p(hz, RAW, in, block);
        play_turned(p, x, turns);
        const long other = first_other(at(p.out), at(want), 0, in.size());
        check(x.name + " is what render.lua gives", other < 0, "sample " + std::to_string(other) + " is another one");
        if (COUNTS) check(x.name + " takes no memory while it plays", p.asks == 0, std::to_string(p.asks) + " times");
        std::string said; int line; const char *why;
        while (live_told(p.live, &line, &why)) said += std::to_string(line) + " " + why + "\n";
        const std::string must = text_of(x.name + "-" + rate + ".said");
        check(x.name + " says the same", said == must, "it says\n" + said + "and not\n" + must);
        live_tidy(p.live); check(x.name + " says it once", !live_told(p.live, &line, &why), "twice");

        Player usual(hz, PATIENT, in, block);
        play_turned(usual, x, turns);
        const long n = std::lround(0.02 * hz);
        const auto limited = [&](int s, long i) { return std::clamp(want.side[s][size_t(i)] * (i < n ? double(i + 1) / double(n) : 1.0), -1.0, 1.0); };
        const long wrong = first_other(at(usual.out), limited, 0, in.size());
        check(x.name + " with the fade and the limit", wrong < 0, "sample " + std::to_string(wrong) + " is another one");
        if (turns.empty() || x.name != "quieter") continue;
        turns.back().value *= 1.0000001;
        Player off(hz, RAW, in, block);
        play_turned(off, x, turns);
        notices("the same bits", first_other(at(off.out), at(want), 0, in.size()) < 0);
    }
}

// ---------------------------------------------------------------- a swap
// While both cross it is the old one going down and the new one going up in a straight line, sample for sample. So nothing is missing and nothing jumps
static bool swaps(double rate, int block, const Sides &in, const Program &a, const Program &b, const LiveRules &rules, std::string &why) {
    const long n = std::lround(0.02 * rate);
    Player both(rate, rules, in, block), old(rate, RAW, in, block);
    both.must(a); old.must(a); live_play(both.live, true); live_play(old.live, true);
    both.go(in.size() / 3);
    const long from = both.now;
    both.must(b); both.go(in.size()); old.go(in.size());
    Sides rest; for (int s = 0; s < 2; s++) rest.side[s].assign(in.side[s].begin() + from, in.side[s].end());
    Player fresh(rate, RAW, rest, block);
    fresh.must(b); live_play(fresh.live, true); fresh.go(rest.size());
    const auto want = [&](int s, long i) {
        const double x = old.out.side[s][size_t(i)] * (i < n ? double(i + 1) / double(n) : 1.0);
        if (i < from) return x;
        const double y = fresh.out.side[s][size_t(i - from)], g = std::min(1.0, double(i - from + 1) / double(n));
        return i - from < n ? y * g + x * (1 - g) : y;
    };
    long other = first_other(at(both.out), want, 0, from);
    if (other < 0) other = first_other(at(both.out), want, from + n, in.size());
    for (long i = from; i < from + n && other < 0; i++)              // here the two sums may be rounded in another order
        for (int s = 0; s < 2; s++) if (!(std::abs(both.out.side[s][size_t(i)] - want(s, i)) <= 1e-12 * (1 + std::abs(want(s, i))))) other = i;
    why = both.asks ? "it took memory while it plays" : "sample " + std::to_string(other) + " is another one, and the swap was at " + std::to_string(from);
    return other < 0 && both.asks == 0;
}
static void swap_it(double rate, int block, const Sides &in, const std::vector<Program> &all) {
    std::string why;
    for (size_t i = 0; i < all.size(); i++) { const auto &a = all[i], &b = all[(i + 1) % all.size()]; const bool ok = swaps(rate, block, in, a, b, crossing(), why); check("from " + a.name + " to " + b.name, ok, why); }
    notices("a swap without the fade", swaps(rate, block, in, program("half"), program("quarter"), RAW, why));
}

// ---------------------------------------------------------------- knobs
static double last(const Player &p) { return p.out.side[1].back(); }
static void knobs(double rate, int block, const Sides &in) {
    const long part = std::lround(0.05 * rate);
    const auto after = [&](const char *second, double turned) {      // `amount` turned to that in the first program, then the second
        Player p(rate, PATIENT, in, block);
        p.must(program("amount")); live_play(p.live, true); p.go(part);
        live_turn(p.live, 1, turned); p.go(2 * part);
        p.must(program(second)); p.go(3 * part);
        LiveKnob k; live_knob(p.live, 1, &k);
        check(std::string("live_knob says what is heard, ") + second, std::abs(last(p) - k.value) < 1e-12, say("%g and %g", last(p), k.value));
        return last(p);
    };
    const auto is = [&](const std::string &name, double a, double b) { check(name, std::abs(a - b) < 1e-12, say("%.17g and not %g", a, b)); };
    is("a knob stays where it was turned", after("amount-other-start", 0.9), 0.9);
    is("one that nobody turned has its new start", after("amount-other-start", 0.5), 0.25);
    is("turned back to its start, too", after("amount-other-start", 0.5), 0.25);
    is("no further than the new one goes", after("amount-smaller", 0.9), 0.6);
    is("another name is another knob", after("other-name", 0.9), 0.5);
    is("another kind, too", after("amount-as-time", 0.9), 0.3);

    Player p(rate, PATIENT, in, block);
    p.must(program("amount")); live_play(p.live, true); p.go(part);
    live_turn(p.live, 1, 1);
    p.render(p.next());
    const double glide = std::lround(0.02 * rate), first = p.out.side[0][size_t(part)];
    is("a turn is heard in the block it comes in", first, 0.5 + 0.5 / glide);
    live_turn(p.live, 1, 1000); live_turn(p.live, 0, 7); live_turn(p.live, 2, 7); live_turn(p.live, 1, NAN); p.go(3 * part);
    is("never further than its most, and only knobs that are there", last(p), 1);
    LiveKnob k; check("a knob that isn't there", !live_knob(p.live, 2, &k) && !live_knob(p.live, 0, &k), "it says there is one");
}

// ---------------------------------------------------------------- inside a plugin
static std::atomic<int> alive{0};                                   // parts that were made and not yet freed
static Warm &warm(void *p) ON_AUDIO { return *static_cast<Warm *>(p); }
static void *make_warm(double rate) { auto p = std::make_unique<Warm>(); p->prepare(rate); alive++; return p.release(); }
static void free_warm(void *p) { alive--; delete static_cast<Warm *>(p); }
static void reset_warm(void *p) ON_AUDIO { warm(p).reset(); }
static double next_warm(void *p, const double *v) ON_AUDIO { return warm(p).next(v[0], v[1]); }
static const LivePart WARM{"warm.h Warm", make_warm, free_warm, reset_warm, next_warm};
static std::unique_ptr<Warm> one_for_all;                           // planted: every place gets the same one
static const LivePart SHARED{"warm.h Warm", [](double rate) -> void * { if (!one_for_all) { one_for_all = std::make_unique<Warm>(); one_for_all->prepare(rate); } return one_for_all.get(); },
                             [](void *) {}, reset_warm, next_warm};

// A plugin that has a place for each knob of the program. They stand in another order, and one is for a knob that isn't there
struct Plugin {
    Player p;
    std::vector<int> place;                                         // of each knob
    Plugin(double rate, const Sides &in, int block, const Program &x, const LivePart &part = WARM) : p(rate, plugin(), in, block) {
        live_patient(p.live, true);
        live_parts(p.live, &part, 1);
        Live *look = live_make(rate);                               // only for the kinds of its knobs
        live_parts(look, &part, 1);
        load(look, x);
        std::vector<const char *> names{"nobody"}, kinds{"number"};
        const int many = int(x.names.size());
        for (int i = many; i > 0; i--) {
            check(x.name + ": live_knob_name", live_knob_name(look, i) == x.names[size_t(i) - 1]);
            names.push_back(live_knob_name(look, i)); kinds.push_back(live_knob_kind(look, i));
        }
        for (int i = 0; i < many; i++) place.push_back(many - i);
        live_inputs(p.live, names.data(), kinds.data(), int(names.size()));
        live_free(look);
        p.values.assign(names.size(), 0.123);
        p.must(x);
    }
    void turn(const Turn &t) { p.values[size_t(place[size_t(t.knob) - 1])] = t.value; }
    void play(const std::vector<Turn> &first, const std::vector<Turn> &turns, long all) {      // from now on, `all` samples. The caller has said how it begins
        const long from = p.now;
        for (auto &t : first) turn(t);
        for (auto &t : turns) { p.go(from + t.at); turn(t); }
        p.go(from + all);
    }
};
static Sides released(double rate, const Sides &in, const std::vector<Turn> &first, const std::vector<Turn> &turns) {      // what the C++ of the same sound gives
    Warmed x; x.prepare(rate);
    for (auto &t : first) x.turn(t.knob - 1, t.value);
    x.snap();
    Sides r; for (auto &s : r.side) s.resize(size_t(in.size()));
    long now = 0;
    const auto to = [&](long end) {
        const double *const from[] = {in.side[0].data() + now, in.side[1].data() + now}; double *const out[] = {r.side[0].data() + now, r.side[1].data() + now};
        x.play(from, out, int(end - now)); now = end; };
    for (auto &t : turns) { to(t.at); x.turn(t.knob - 1, t.value); }
    to(in.size());
    return r;
}
static void driven(const std::string &rate, int block, const Sides &in, const std::vector<Program> &all) {
    const double hz = std::atof(rate.c_str()); const long n = in.size();
    std::vector<Program> list = all; list.push_back(program("warmed"));
    Sides three; for (int s = 0; s < 2; s++) for (int i = 0; i < 3; i++) three.side[s].insert(three.side[s].end(), in.side[s].begin(), in.side[s].end());
    for (auto &x : list) {
        const auto first = turns_of(x.name + "-" + rate + ".first"), turns = turns_of(x.name + "-" + rate + ".turns");
        const bool parted = x.name == "warmed";
        const Sides want = parted ? released(hz, in, first, turns) : sides_of(x.name + "-" + rate + ".begun");
        const std::string who = parted ? "a sound with a C++ part is its C++" : x.name + " in a plugin is what render.lua gives";
        const auto same = [&](const Sides &got, long from) { return first_other([&](int s, long i) { return got.side[s][size_t(from + i)]; }, at(want), 0, n); };
        Plugin a(hz, in, block, x);
        live_begin(a.p.live); a.play(first, turns, n);
        long other = same(a.p.out, 0);
        check(who + ", from the first sample on", other < 0, "sample " + std::to_string(other) + " is another one");
        if (COUNTS) check(x.name + " takes no memory in a plugin", a.p.asks == 0, std::to_string(a.p.asks) + " times");
        LiveKnob k; if (!turns.empty()) check(x.name + ": live_knob says where the plugin has it", live_knob(a.p.live, turns.back().knob, &k) && k.value == turns.back().value, say("%g", k.value));
        if (!parted && x.name != "echo") continue;

        Plugin b(hz, three, block, x);                              // and once more, after a reset while it plays, and after it stood still
        live_begin(b.p.live); b.play(first, turns, n);
        asked = 0; on_audio = true; live_reset(b.p.live); on_audio = false; b.p.asks += asked;
        b.play(first, turns, n);
        live_halt(b.p.live); live_reset(b.p.live); live_begin(b.p.live); b.play(first, turns, n);
        for (long i = 0; i < 3; i++) { other = same(b.p.out, i * n); check(who + ", time " + std::to_string(i + 1), other < 0, "sample " + std::to_string(other) + " is another one"); }
        if (COUNTS) check(x.name + ": a reset takes no memory", b.p.asks == 0, std::to_string(b.p.asks) + " times");
        Plugin late(hz, in, block, x);
        late.p.behind = true; live_begin(late.p.live); late.play(first, turns, n);
        notices(x.name + ": a turn that comes a block late", same(late.p.out, 0) < 0);
        if (!parted) continue;
        one_for_all.reset();
        Plugin shared(hz, in, block, x, SHARED);
        live_begin(shared.p.live); shared.play(first, turns, n);
        notices("a part that both sides share", same(shared.p.out, 0) < 0);
        Player usual(hz, PATIENT, in, block);
        const std::string none = load(usual.live, x);
        check("a part that nobody brings", none == "The C++ part `warm.h Warm` is missing.", none);
        for (auto make : {+[](double) -> void * { return nullptr; }, +[](double) -> void * { throw 1; }}) {
            Player cant(hz, PATIENT, in, block);
            const LivePart no{"warm.h Warm", make, free_warm, reset_warm, next_warm};
            live_parts(cant.live, &no, 1);
            const std::string why = load(cant.live, x);
            check("a part that can't be made", why == none, why);
        }
    }
    check("each part is freed", alive == 0, std::to_string(alive) + " are left");
}
// Two sounds with other knobs, and both cross: the old one goes on being turned, and the new one stands where its knob is from its first sample on
static void driven_swap(double rate, int block, const Sides &in) {
    const char *const names[] = {"loudness", "amount", "amount"}, *const kinds[] = {"number", "time", "number"};
    const Program a = program("amount"), b = program("other-name");
    const long n = std::lround(0.02 * rate), at_swap = 4 * n, later = at_swap + n / 2, end = 8 * n;
    const std::vector<double> v0{0.3, 0.9, 0.8}, v1{0.7, 0.9, 0.2}, v2{0.1, 0.9, 1.0};
    const auto run = [&](const Program *x, const Program *next, long begins) {      // x from `begins` on, and `next` from the swap on
        auto p = std::make_unique<Player>(rate, plugin(), in, block);
        live_patient(p->live, true);
        live_inputs(p->live, names, kinds, 3);
        p->values = v0; p->must(*x);
        p->go(begins);                                              // at rest: silence, and the values are only written down
        live_begin(p->live); p->go(at_swap);
        if (next) p->must(*next);
        p->values = v1; p->go(later); p->values = v2; p->go(end);
        return p;
    };
    const auto both = run(&a, &b, 0), old = run(&a, nullptr, 0), fresh = run(&b, nullptr, at_swap);
    double worst = 0;
    for (long i = 0; i < end; i++) for (int s = 0; s < 2; s++) {
        const double g = i < at_swap ? 0 : std::min(1.0, double(i - at_swap + 1) / double(n)), x = old->out.side[s][size_t(i)], y = fresh->out.side[s][size_t(i)];
        worst = std::max(worst, std::abs(both->out.side[s][size_t(i)] - (y * g + x * (1 - g))));
    }
    check("a swap in a plugin between sounds with other knobs", worst < 1e-12 && both->asks == 0, say("%g apart, memory asked for %g times", worst, double(both->asks)));
    check("they stand where the places are", old->out.side[0][0] == 0.8 && fresh->out.side[0][size_t(at_swap)] == 0.7 && last(*both) == 0.1, say("%g %g %g", old->out.side[0][0], fresh->out.side[0][size_t(at_swap)], last(*both)));

    Player none(rate, plugin(), in, block);                         // the only place of that name is for a time
    live_patient(none.live, true);
    live_inputs(none.live, names, kinds, 2);
    none.values = {0.1, 0.9}; none.must(a); live_begin(none.live); none.go(2 * n);
    check("a knob without a place stays at its first value", last(none) == 0.5, say("%g", last(none)));
    check("live_knob_name of none", !live_knob_name(none.live, 2) && !live_knob_kind(none.live, 0));

    for (const char *more : {"300000 + ", "0 / 0 + "}) {            // nothing is cut, and what is no number is 0
        Program x = program("half"); x.lua = with(x.lua, "out1[i] = ", std::string("out1[i] = ") + more);
        Player p(rate, plugin(), in, block);
        live_patient(p.live, true);
        p.must(x); live_begin(p.live); p.go(n);
        const double want = more[0] == '3' ? 300000.5 : 0;
        check(std::string("what comes out of ") + more, p.out.side[0][0] == want && last(p) == want, say("%g", last(p)));
    }
}

// ---------------------------------------------------------------- the rest of live.h
static void limits(double rate, int block, const Sides &in) {
    for (bool raw : {false, true}) {
        Player p(rate, raw ? RAW : PATIENT, in, block);
        p.must(program("runaway")); live_play(p.live, true); p.go(in.size());
        const double most = loudest(p.out, 0, in.size());
        if (raw) notices("nothing beyond 1", most <= 1); else check("nothing beyond 1", most <= 1 && most > 0.99, say("the loudest is %g", most));
    }
    if (!COUNTS) return;
    Program planted = program("half"); planted.lua = with(planted.lua, "for i = from, to do", "for i = from, to do local planted = {}");
    Player p(rate, PATIENT, in, block);
    p.must(planted); live_play(p.live, true); p.go(2000);
    notices("no memory while it plays", p.asks == 0);
}
static void wrong_texts(double rate, int block, const Sides &in) {
    const Program echo = program("echo"), half = program("half");
    Player p(rate, PATIENT, in, block), twin(rate, PATIENT, in, block);
    p.must(echo); twin.must(echo); live_play(p.live, true); live_play(twin.live, true);
    p.go(in.size() / 4);
    const std::pair<const char *, std::string> texts[] = {
        {"no Lua", "this isn't Lua"}, {"no text", ""}, {"another thing", "return 5"}, {"a table of something else", "return {}"},
        {"an error at once", "error('x')"}, {"an error in new", with(half.lua, "local a = side(", "error('x') local a = side(")},
        {"an error while it is tried", with(half.lua, "for i = from, to do", "error('x') for i = from, to do")},
        {"what else Lua can do", "os.exit(1)"}, {"files", "return io.open('x')"}, {"compiled Lua", "\x1bLua"}};
    for (auto &[name, text] : texts) check(std::string("refused: ") + name, !load(p.live, {name, text, {}}).empty(), "it was taken");
    p.go(in.size()); twin.go(in.size());
    const long other = first_other(at(p.out), at(twin.out), 0, in.size());
    check("a wrong text changes nothing", other < 0, "sample " + std::to_string(other) + " is another one");
}
static void on_and_off(double rate, int block, const Sides &in) {
    const long n = std::lround(0.02 * rate), part = 4 * n;      // of 20 ms: six parts are 480 ms, and there is half a second
    Player p(rate, PATIENT, in, block);
    check("it begins at rest", live_rests(p.live));
    p.must(program("half")); p.go(n);
    check("and is silent until play", loudest(p.out, 0, n) == 0);
    live_play(p.live, true); p.go(part);
    check("play", last(p) == 0.5 && std::abs(live_level(p.live) - 0.5) < 1e-3, say("%g, level %g", last(p), live_level(p.live)));
    check("what it costs", live_cost(p.live) > 0 && live_cost(p.live) < 1, say("%g", live_cost(p.live)));
    live_without(p.live, true); long from = p.now; p.go(2 * part);
    check("without it one hears what goes in", first_other(at(p.out), at(in), from + n, p.now) < 0 && loudest(in, from + n, p.now) > 0);
    live_without(p.live, false); from = p.now; p.go(3 * part);
    check("and with it again", p.out.side[0][size_t(from + n)] == 0.5 && last(p) == 0.5, say("%g", last(p)));
    live_play(p.live, false); from = p.now; p.go(4 * part);
    double jump = 0; for (long i = from; i < p.now; i++) jump = std::max(jump, std::abs(p.out.side[0][size_t(i)] - p.out.side[0][size_t(i - 1)]));
    check("stop fades", jump < 0.5 / double(n) * 1.001 && last(p) == 0 && live_rests(p.live) && live_level(p.live) == 0, say("the greatest step is %g, at the end %g", jump, last(p)));
    p.must(program("quarter")); live_play(p.live, true); p.go(5 * part);
    check("a load at rest, and play", last(p) == 0.25, say("%g", last(p)));
    live_load(p.live, nullptr, nullptr, 0); p.go(6 * part);
    check("no sound is silence", last(p) == 0, say("%g", last(p)));
    live_halt(p.live); check("halt", live_rests(p.live));
}
static void tiny_numbers(double rate, int block) {
    Sides in; for (auto &s : in.side) for (int i = 0; i < 4000; i++) s.push_back(1e-310 * (1 + i % 7));
    // nothing in the made Lua makes a tiny number 0 as long as it isn't kept, and this one isn't
    Program p = program("third");
    Player usual(rate, RAW, in, block), other(rate, RAW, in, block);
    usual.must(p); live_play(usual.live, true); usual.go(in.size());
    std::fenv_t before; std::fegetenv(&before);
    std::fesetenv(FE_DFL_DISABLE_DENORMS_ENV);
    volatile double tiny = 1e-310, half = tiny * 0.5;               // written down, or the compiler does it when the mode is another one again
    const bool off = half == 0;
    other.must(p); live_play(other.live, true); other.go(in.size());
    half = tiny * 0.5;
    const bool still = half == 0;
    std::fesetenv(&before);
    check("tiny numbers were off, and still are", off && still);
    check("and the sound is the same", first_other(at(usual.out), at(other.out), 0, in.size()) < 0 && usual.out.side[0][5] == other.out.side[0][5]);
}
static size_t in_use() { malloc_statistics_t s; malloc_zone_statistics(nullptr, &s); return s.size_in_use; }
static void frees(double rate, int block, const Sides &in) {
    Player p(rate, PATIENT, in, block);
    const Program a = program("echo"), b = program("pingpong");
    live_play(p.live, true);
    size_t then = 0;
    for (int i = 0; i < 24; i++) { p.must(i % 2 ? a : b); if (i % 4) p.go(p.now + std::lround(0.015 * rate)); if (i == 11) then = in_use(); }
    const size_t now = in_use();
    check("old sounds are freed", !COUNTS || now < then + 2000000, say("%g KB more after 12 swaps", (double(now) - double(then)) / 1000));      // one of them has 600 KB and more
}

// ---------------------------------------------------------------- too slow, and broken
static int slow() {
    at_what = "slow";
    Sides in; for (auto &s : in.side) s.assign(48000, 0.5);
    const Program half = program("half");
    const auto told = [](Live *l) { int line = -1; const char *why = ""; return live_told(l, &line, &why) ? std::to_string(line) + " " + why : std::string(); };
    Program heavy = half; heavy.lua = with(half.lua, "for i = from, to do", "for i = from, to do for _ = 1, 60000 do end");
    for (int late : {3, 0}) {
        LiveRules r; r.late = late;
        Player p(48000, r, in, 512);
        p.must(heavy); live_play(p.live, true); p.go(8 * 512);
        const double after = loudest(p.out, 3 * 512 + 960, 8 * 512);
        if (late == 0) {                                            // it goes on, so what it costs is there to be read
            notices("silent when it is too slow", after == 0);
            p.go(60 * 512);                                         // two times the 0.3 s in which the shown cost gets there (SEEN in live.cpp)
            check("what it costs is more than there is", live_cost(p.live) > 1, say("%g", live_cost(p.live)));
            continue;
        }
        check("silent when it is too slow", after == 0 && loudest(p.out, 0, 3 * 512) > 0.4, say("%g", after));
        double jump = 0; for (size_t i = 1; i < p.out.side[0].size(); i++) jump = std::max(jump, std::abs(p.out.side[0][i] - p.out.side[0][i - 1]));
        check("with a fade", jump < 0.5 / 960 * 2.001, say("the greatest step is %g", jump));
        const std::string t = told(p.live);
        check("and it says so once", t.find("0 This sound takes longer") == 0 && told(p.live).empty(), t);
        p.must(half); p.go(24000);
        check("the next one is heard", last(p) == 0.5 && told(p.live).empty(), say("%g", last(p)));
    }
    Player patient(48000, plugin(), in, 512);                       // a bounce: it may take its time. And then no more
    live_patient(patient.live, true);
    patient.must(heavy); live_begin(patient.live); patient.go(8 * 512);
    check("a bounce is never too slow", loudest(patient.out, 7 * 512, 8 * 512) == 0.5 && told(patient.live).empty(), told(patient.live));
    live_patient(patient.live, false); patient.go(16 * 512);
    check("and then it is again", last(patient) == 0 && !told(patient.live).empty(), say("%g", last(patient)));
    Program breaks = half; breaks.lua = with(half.lua, "for i = from, to do", "for i = from, to do if in1[i] > 0.9 then error('x') end");
    in.side[0][20000] = 1;
    Player p(48000, PATIENT, in, 512);
    p.must(breaks); live_play(p.live, true); p.go(19000);
    check("fine until it breaks", last(p) == 0.5 && told(p.live).empty());
    p.go(30000);
    const std::string t = told(p.live);
    check("one that breaks is silent, and says so", last(p) == 0 && t.find("0 Something went wrong") == 0, t);
    std::printf("slow: %d checks, %d failed\n", count, bad);
    return bad ? 1 : 0;
}

// ---------------------------------------------------------------- two threads
static int threads() {                                              // the compiler's own tool looks on, see live.sh
    Live *live = live_make_with(48000, PATIENT);
    std::atomic<bool> stop{false}, fine{true};
    std::thread audio([&] {
        std::vector<double> l(64), r(64), a(64, 0.3), b(64, -0.3);
        const double *const in[] = {a.data(), b.data()}; double *const out[] = {l.data(), r.data()};
        while (!stop) { live_render(live, in, out, 64); for (double x : l) if (!(std::abs(x) <= 1)) fine = false; std::this_thread::sleep_for(std::chrono::microseconds(100)); }
    });
    const std::vector<Program> all = {program("echo"), program("wild"), program("hiss"), program("amount"), program("amount-smaller")};
    long seed = 7; const auto chance = [&](long n) { seed = seed * 16807 % 2147483647; return seed % n; };
    int line; const char *why; long loads = 0;
    for (int i = 0; i < 4000; i++) {
        if (chance(100) == 0) { load(live, all[size_t(chance(5))]); loads++; }
        if (chance(40) == 0) live_play(live, chance(4) > 0);
        if (chance(30) == 0) live_without(live, chance(2));
        live_turn(live, 1, double(chance(100)) / 100);
        live_tidy(live); live_told(live, &line, &why); live_level(live); live_cost(live);
        std::this_thread::sleep_for(std::chrono::microseconds(chance(400)));
    }
    stop = true; audio.join(); live_halt(live); live_free(live);
    std::printf(fine ? "threads: ok, %ld loads\n" : "FAIL threads: out of its range\n", loads);
    return fine ? 0 : 1;
}
// The same in a plugin: the values come from the audio thread, and those who ask are two, one at a time
static int plugin_threads() {
    Live *live = live_make_with(48000, plugin());
    live_patient(live, true);
    live_parts(live, &WARM, 1);
    const char *const names[] = {"strength", "loudness", "amount"}, *const kinds[] = {"number", "number", "number"};
    live_inputs(live, names, kinds, 3);
    std::atomic<bool> stop{false}, fine{true};
    std::thread audio([&] {
        std::vector<double> l(64), r(64), a(64, 0.3), b(64, -0.3);
        const double *const in[] = {a.data(), b.data()}; double *const out[] = {l.data(), r.data()};
        long seed = 11; const auto chance = [&](long n) { seed = seed * 16807 % 2147483647; return seed % n; };
        double values[] = {2, 0.5, 0.5};
        while (!stop) {
            for (double &v : values) if (chance(10) == 0) v = double(chance(100)) / 100;
            if (chance(50) == 0) live_reset(live);
            live_patient(live, chance(3) > 0);
            live_values(live, values); live_render(live, in, out, 64);
            for (double x : l) if (!std::isfinite(x)) fine = false;
            std::this_thread::sleep_for(std::chrono::microseconds(100));
        }
    });
    const std::vector<Program> all = {program("warmed"), program("wild"), program("amount"), program("other-name"), program("amount-smaller")};
    std::mutex one; std::atomic<long> loads{0};
    const auto asks = [&](long seed) {
        const auto chance = [&](long n) { seed = seed * 16807 % 2147483647; return seed % n; };
        int line; const char *why; LiveKnob k;
        for (int i = 0; i < 2000; i++) {
            {
                const std::lock_guard hold(one);
                if (chance(100) == 0) { load(live, all[size_t(chance(5))]); loads++; }
                if (chance(40) == 0) live_play(live, chance(4) > 0);
                live_tidy(live); live_told(live, &line, &why); live_knob(live, 1, &k); live_knob_name(live, 1); live_level(live);
            }
            std::this_thread::sleep_for(std::chrono::microseconds(chance(400)));
        }
    };
    std::thread a(asks, 7), b(asks, 77); a.join(); b.join();
    stop = true; audio.join(); live_halt(live); live_free(live);
    if (alive != 0) fine = false;
    std::printf(fine ? "threads of a plugin: ok, %ld loads\n" : "FAIL threads of a plugin: no number, or a part that is left\n", loads.load());
    return fine ? 0 : 1;
}
int main(int n, char **v) {
    if (n < 3) { std::puts("live FOLDER RATE BLOCK, or: live FOLDER slow|threads"); return 1; }
    folder = v[1];
    const std::string what = v[2];
    if (what == "threads") return threads() + plugin_threads();
    if (what == "slow") return slow();
    if (n < 4) return 1;
    asked = 0; on_audio = false;                                    // the first touch asks malloc for their place, so it has to come before the counting
    if (COUNTS) malloc_logger = count_it;
    const double rate = std::atof(what.c_str()); const int block = std::atoi(v[3]);
    at_what = what + " Hz in blocks of " + v[3];
    const Sides in = sides_of(what + ".in");
    std::vector<Program> all; for (auto &name : lines_of("list")) all.push_back(program(name));
    check("programs", all.size() >= 11, std::to_string(all.size()));
    same_bits(what, block, in, all); swap_it(rate, block, in, all); knobs(rate, block, in); driven(what, block, in, all); driven_swap(rate, block, in); limits(rate, block, in);
    wrong_texts(rate, block, in); on_and_off(rate, block, in); tiny_numbers(rate, block); frees(rate, block, in);
    std::printf("%s: %d checks, %d failed\n", at_what.c_str(), count, bad);
    return bad ? 1 : 0;
}
