// Puts parts together, and changes that while it plays. Two threads:
//   the host's  describes, takes and frees all memory, and works out each change as a Plan
//   the audio   does what the Plan in its hands says, sample by sample, and nothing else (all with ON_AUDIO)
// A Plan is one fade: which parts, in which order, and what each connection goes from and to in that time. The parts are
// not in it, it only points to them, so nothing is copied and an echo knows nothing of all this. One Plan is under way at a
// time; what is asked for meanwhile waits on the host's side, where only the newest counts. While the core rests nobody
// renders, so the host itself does what the audio thread would, at once.
#include "parts.h"
#include <algorithm>
#include <cmath>
#include <cstring>
#include <map>
#include <set>
#include <string>
#include <vector>

namespace echoes {
namespace {
/// For one that writes and one that reads
template <class T, size_t N> class Queue {
public:
    bool push(T x) ON_AUDIO {
        const size_t i = in.load(std::memory_order_relaxed);
        if (i - out.load(std::memory_order_acquire) == N) return false;
        all[i % N] = x; in.store(i + 1, std::memory_order_release);
        return true;
    }
    bool pop(T &x) ON_AUDIO {
        const size_t i = out.load(std::memory_order_relaxed);
        if (i == in.load(std::memory_order_acquire)) return false;
        x = all[i % N]; out.store(i + 1, std::memory_order_release);
        return true;
    }
private:
    std::array<T, N> all{};
    std::atomic<size_t> in{0}, out{0};
};

/// A connection during one Plan. Where the old and the new ways together go round in a circle, one of the new ones can only
/// have what its part gave a sample ago (`behind`). The next Plan has the new order, and there it comes up that one sample.
struct Way { Part *from; double loud, loud_to, late, late_to; bool behind; };
struct Seat { Part *part; bool rests; std::vector<Way> in; };       // the ear is one without a part
struct Plan { std::vector<Seat> seats; std::vector<Way> ear; };

/// A part of the host's: it is there as long as a Plan points to it, or the sound has it
struct Held { int id; std::string name; const Kind *kind; std::unique_ptr<Part> part; bool asked; };
using Link = std::pair<int, int>;                                   // from, to: the numbers of parts
using Links = std::set<Link>;
constexpr int EAR = -1;
bool leads(const Links &links, int from, int to) {                  // is there a way?
    std::set<int> seen{from};
    std::vector<int> next{from};
    while (!next.empty()) {
        const int x = next.back(); next.pop_back();
        if (x == to) return true;
        for (auto l = links.lower_bound({x, EAR}); l != links.end() && l->first == x; ++l)
            if (l->second != EAR && seen.insert(l->second).second) next.push_back(l->second);
    }
    return false;
}
struct Asked {                                                      // a description while it is said
    struct One { std::string name; const Kind *kind; std::map<int, double> values; };
    std::vector<One> parts;
    Links links;                                                    // by the places in `parts`
    double volume = VOLUME.start;
    std::string wrong;                                              // the first thing
    int find(const std::string &name) const {
        for (size_t i = 0; i < parts.size(); i++) if (parts[i].name == name) return int(i);
        return -1;
    }
};
const char *refuse(const Fact &f, double v) { return v >= f.least && v <= f.most ? nullptr : "a value is out of its range"; }      // also what is no number
}
}
using namespace echoes;

struct Core {
    Core(double r, std::span<const Kind> k, Times t) : rate(r), kinds(k), cross(samples(t.cross, r)), ear(r, t.gate, t.volume) {
        send(std::make_unique<Plan>());
    }

    // ------------------------------------------------------------ the host's side
    const double rate;
    const std::span<const Kind> kinds;
    std::unique_ptr<Asked> saying;
    std::vector<std::unique_ptr<Held>> held;                        // in the order in which they came
    Links asked, now;                                               // the ways of the sound that is wanted, and those that are there after the last Plan
    Links late;                                                     // which of `now` are one sample late
    std::vector<std::unique_ptr<Plan>> plans;                       // those the audio thread may still hold, the last one is the newest
    int sent = 0, last_id = 0;

    Held *find(const char *name) const {                            // of the sound that is wanted
        for (auto &h : held) if (h->asked && h->name == name) return h.get();
        return nullptr;
    }
    std::string commit();
    void tidy();
    void send(std::unique_ptr<Plan> plan) {
        coming.push(plan.get()); sent++;                            // there is always room: only one is under way
        plans.push_back(std::move(plan));
        if (rests()) { take(); settle(); }
    }
    bool settled() const { return finished.load(std::memory_order_acquire) == sent; }
    bool rests() const { return state.load(std::memory_order_acquire) == RESTS; }
    std::unique_ptr<Plan> next_plan();
    std::vector<Held *> seated() const;
    std::unique_ptr<Plan> crossing(std::vector<Held *> there, const Links &goal);
    std::unique_ptr<Plan> write(const std::vector<Held *> &there, const Links &links, const Links &order, const Links &goal) const;
    void free_unused();
    bool in_a_plan(const Held &h) const;
    static const Seat *seat_of(const Plan &p, const Held &h) {
        for (auto &s : p.seats) if (s.part == h.part.get()) return &s;
        return nullptr;
    }

    // ------------------------------------------------------------ between them
    enum State { RESTS, PLAYS, ENDS };                              // the host says PLAYS and ENDS, and the audio thread that it RESTS: then it touches nothing any more
    std::atomic<State> state{RESTS};
    std::atomic<int> finished{0};                                   // so many Plans are taken, and their fades are over
    Queue<Plan *, 4> coming, done;                                  // one under way and one that is done are two at most

    // ------------------------------------------------------------ the audio thread's side
    Plan *plan = nullptr;
    int taken = 0;
    long at = 0;                                                    // since when the Plan runs, in samples
    const long cross;                                               // how long its fade is
    Ear ear;
    void take() ON_AUDIO;
    void settle() ON_AUDIO;
    float next() ON_AUDIO;
    void show() ON_AUDIO;
    void render(float *out, int frames) ON_AUDIO;
};

// ---------------------------------------------------------------- a description becomes the sound
std::string Core::commit() {
    if (!saying) return "there is no description";
    const auto a = std::move(saying);
    if (!a->wrong.empty()) return a->wrong;
    std::vector<Held *> own;
    for (auto &h : held) h->asked = false;
    for (auto &one : a->parts) {
        auto h = std::find_if(held.begin(), held.end(), [&](auto &x) { return x->name == one.name && x->kind == one.kind; });
        if (h == held.end()) h = held.insert(h, std::make_unique<Held>(Held{last_id++, one.name, one.kind, one.kind->make(*one.kind, rate), true}));
        (*h)->asked = true; own.push_back(h->get());
    }
    for (size_t i = 0; i < own.size(); i++) {
        const auto &facts = own[i]->kind->facts;
        for (size_t v = 0; v < facts.size(); v++) {
            const auto said = a->parts[i].values.find(int(v));
            own[i]->part->values[v].want(said == a->parts[i].values.end() ? facts[v].start : said->second);
        }
        if (!in_a_plan(*own[i])) own[i]->part->settle();                       // nobody has heard it, so it begins there
    }
    ear.volume.want(a->volume);
    asked.clear();
    for (auto &[from, to] : a->links) asked.insert({own[size_t(from)]->id, to == EAR ? EAR : own[size_t(to)]->id});
    tidy();
    return "";
}

// ---------------------------------------------------------------- the next Plan
void Core::tidy() {
    for (;;) {
        for (Plan *old; done.pop(old);) std::erase_if(plans, [&](auto &p) { return p.get() == old; });
        if (rests()) { take(); settle(); }
        if (!settled()) return;
        free_unused();
        auto plan = next_plan();
        if (!plan) return;
        send(std::move(plan));
    }
}
void Core::free_unused() {
    std::erase_if(held, [&](auto &h) { return !h->asked && !in_a_plan(*h); });
}
bool Core::in_a_plan(const Held &h) const {
    for (auto &p : plans) if (seat_of(*p, h)) return true;
    return false;
}
// What comes after the last one, whose fade is over. Nothing: all is as it is wanted
std::unique_ptr<Plan> Core::next_plan() {
    if (!late.empty()) { late.clear(); return write(seated(), now, now, now); }
    auto rings = [&](auto &h) { return !h->asked && !rests() && !h->part->over.load(std::memory_order_acquire); };
    long over = std::count_if(held.begin(), held.end(), rings) - ROOM;                    // no more of them than a sound has parts: the oldest end
    std::vector<Held *> there;
    Links goal = asked;
    for (auto &h : held) {
        if (h->asked) { there.push_back(h.get()); continue; }
        if (!rings(h) || over-- > 0) continue;
        there.push_back(h.get());
        for (auto &l : now) if (l.first == h->id) goal.insert(l);    // it goes on to where it went
    }
    std::erase_if(goal, [&](auto &l) { return l.second != EAR && std::none_of(there.begin(), there.end(), [&](Held *h) { return h->id == l.second; }); });
    if (goal != now) return crossing(there, goal);
    const Plan &last = *plans.back();
    const bool same = last.seats.size() == there.size() && std::all_of(there.begin(), there.end(), [&](Held *h) {
        const Seat *s = seat_of(last, *h); return s && s->rests == !h->asked; });
    return same ? nullptr : write(there, now, now, now);
}
std::vector<Held *> Core::seated() const {                          // the parts in the last Plan
    std::vector<Held *> r;
    for (auto &h : held) if (seat_of(*plans.back(), *h)) r.push_back(h.get());
    return r;
}
// From the ways of `now` to those of `goal`. The old ways keep their order. A new one that would close a circle with them comes late
std::unique_ptr<Plan> Core::crossing(std::vector<Held *> there, const Links &goal) {
    for (Held *h : seated()) if (std::find(there.begin(), there.end(), h) == there.end()) there.push_back(h);      // they go away in this fade
    Links order = now, both = now;
    both.insert(goal.begin(), goal.end());
    for (auto &l : goal) (l.second != EAR && leads(order, l.second, l.first) ? late : order).insert(l);
    auto plan = write(there, both, order, goal);
    now = goal;
    return plan;
}
// links: all in it. order: those whose part has to come first. goal: those that are there at its end
std::unique_ptr<Plan> Core::write(const std::vector<Held *> &there, const Links &links, const Links &order, const Links &goal) const {
    auto plan = std::make_unique<Plan>();
    auto ways = [&](int to, const std::vector<Way> *before) {       // before: how the last Plan left those that lead there
        std::vector<Way> r;
        for (Held *from : there) {
            const Link l{from->id, to};
            if (!links.count(l)) continue;
            const bool behind = !order.count(l);
            Way w{from->part.get(), 0, goal.count(l) ? 1.0 : 0.0, 0, behind ? 1.0 : 0.0, behind};
            if (before) for (auto &b : *before) if (b.from == w.from) { w.loud = b.loud_to; w.late = b.late_to; }
            r.push_back(w);
        }
        return r;
    };
    std::vector<Held *> left = there;
    while (!left.empty()) {                                         // each after all that lead to it. `order` has no circle, so there is always one
        const auto h = std::find_if(left.begin(), left.end(), [&](Held *x) {
            return std::none_of(left.begin(), left.end(), [&](Held *y) { return order.count({y->id, x->id}); }); });
        const Seat *before = seat_of(*plans.back(), **h);
        plan->seats.push_back({(*h)->part.get(), !(*h)->asked, ways((*h)->id, before ? &before->in : nullptr)});
        left.erase(h);
    }
    plan->ear = ways(EAR, &plans.back()->ear);
    return plan;
}

// ---------------------------------------------------------------- the audio thread
void Core::take() ON_AUDIO {
    Plan *next;
    if (!coming.pop(next)) return;
    if (plan) done.push(plan);
    plan = next; at = 0; taken++;
    for (Seat &s : plan->seats) s.part->rest(s.rests);
}
// Nobody hears it: all that is under way is there at once
void Core::settle() ON_AUDIO {
    for (Seat &s : plan->seats) s.part->settle();
    ear.volume.settle();
    at = cross; finished.store(taken, std::memory_order_release);
}
float Core::next() ON_AUDIO {
    if (at < cross) at++;
    const double on = cross > 0 ? double(at) / double(cross) : 1;
    auto sum = [on](const std::vector<Way> &ways) noexcept [[clang::nonblocking]] {
        double r = 0;
        for (const Way &w : ways) {
            const double late = w.behind ? 0 : w.late + (w.late_to - w.late) * on;      // `behind`: its `out` is a sample old by itself
            r += (w.from->out + (w.from->before - w.from->out) * late) * (w.loud + (w.loud_to - w.loud) * on);
        }
        return r;
    };
    for (Seat &s : plan->seats) s.part->step(sum(s.in));
    return ear.next(sum(plan->ear), state.load(std::memory_order_relaxed) == PLAYS);
}
void Core::show() ON_AUDIO {
    for (Seat &s : plan->seats) for (Value &v : s.part->used()) v.show();
    ear.volume.show();
    if (at >= cross) finished.store(taken, std::memory_order_release);
}
void Core::render(float *out, int frames) ON_AUDIO {
    int i = 0;
    if (state.load(std::memory_order_acquire) != RESTS) {           // else all of it is the host's
        if (at >= cross) take();
        for (Seat &s : plan->seats) for (Value &v : s.part->used()) v.follow();
        ear.volume.follow();
        bool ended = false;
        while (i < frames && !ended) {
            out[i++] = next();
            ended = ear.shut() && state.load(std::memory_order_relaxed) == ENDS;
        }
        show();
        State ends = ENDS;                                          // the last it does: from here on it is the host's. Unless that wants to play again
        if (ended) state.compare_exchange_strong(ends, RESTS, std::memory_order_release, std::memory_order_relaxed);
    }
    while (i < frames) out[i++] = 0;
}

// ---------------------------------------------------------------- core.h
namespace echoes { Core *make(double rate, std::span<const Kind> kinds, Times times) { return new Core(rate, kinds, times); } }
namespace {
void wrong(Asked &a, const std::string &what) { if (a.wrong.empty()) a.wrong = what; }
}
Core *core_make(double rate) { return make(rate, kinds(), {}); }
void core_free(Core *core) { delete core; }
void core_begin(Core *core) { core->saying = std::make_unique<Asked>(); }
void core_part(Core *core, const char *name, const char *what) {
    if (!core->saying) return;
    Asked &a = *core->saying;
    const auto kind = std::find_if(core->kinds.begin(), core->kinds.end(), [&](auto &k) { return !std::strcmp(k.name, what); });
    if (kind == core->kinds.end()) return wrong(a, std::string("there is no part of the kind ") + what);
    if (a.find(name) >= 0) return wrong(a, std::string("two parts are called ") + name);
    if (a.parts.size() == ROOM) return wrong(a, "there are too many parts");
    a.parts.push_back({name, &*kind, {}});
}
void core_connect(Core *core, const char *const *names, int count) {
    if (!core->saying) return;
    Asked &a = *core->saying;
    if (count < 1) return wrong(a, "a connection has no parts");
    for (int i = 0, before = EAR; i < count; i++) {
        const int one = a.find(names[i]);
        if (one < 0) return wrong(a, std::string("there is no part called ") + names[i]);
        if (i > 0) {
            if (a.parts[size_t(one)].kind->source) return wrong(a, std::string("nothing goes into ") + names[i]);
            if (leads(a.links, one, before)) return wrong(a, std::string("it goes round in a circle at ") + names[i]);
            a.links.insert({before, one});
        }
        before = one;
        if (i == count - 1) a.links.insert({one, EAR});
    }
}
const char *core_setting(Core *core, const char *name, const char *setting, double value) {
    Asked *a = core->saying.get();
    const int one = a ? a->find(name) : -1;
    Held *held = a ? nullptr : core->find(name);
    const Kind *kind = one >= 0 ? a->parts[size_t(one)].kind : held ? held->kind : nullptr;
    const int i = kind ? kind->find(setting) : -1;
    const char *bad = !kind ? "there is no part of that name" : i < 0 ? "the part has no such setting" : refuse(kind->facts[size_t(i)], value);
    if (bad) { if (a) wrong(*a, bad); return bad; }
    if (a) { a->parts[size_t(one)].values[i] = value; return nullptr; }
    held->part->values[size_t(i)].want(value);
    if (core->rests()) core->settle();
    return nullptr;
}
const char *core_volume(Core *core, double value) {
    if (const char *bad = refuse(VOLUME, value)) { if (core->saying) wrong(*core->saying, bad); return bad; }
    if (core->saying) { core->saying->volume = value; return nullptr; }
    core->ear.volume.want(value);
    if (core->rests()) core->settle();
    return nullptr;
}
// Gives the reason a text that stays until the next commit
const char *core_commit(Core *core) {
    static thread_local std::string why;
    why = core->commit();
    return why.empty() ? nullptr : why.c_str();
}
void core_play(Core *core, bool on) {
    Core::State plays = Core::PLAYS;
    if (on) core->state.store(Core::PLAYS, std::memory_order_release);
    else core->state.compare_exchange_strong(plays, Core::ENDS, std::memory_order_acq_rel);
}
bool core_rests(const Core *core) { return core->rests(); }
void core_halt(Core *core) { core->ear.close(); core->state.store(Core::RESTS, std::memory_order_release); core->tidy(); }
void core_tidy(Core *core) { core->tidy(); }
double core_number(const Core *core, const char *name, const char *setting) {
    const Held *held = core->find(name);
    const int i = held ? held->kind->find(setting) : -1;
    return i < 0 ? 0 : held->part->values[size_t(i)].seen();
}
const char *core_unit(const char *what, const char *setting) {
    for (auto &k : kinds()) if (!std::strcmp(k.name, what)) if (const int i = k.find(setting); i >= 0) return k.facts[size_t(i)].unit;
    return "";
}
double core_level(const Core *core) { return core->rests() ? 0 : core->ear.level.load(std::memory_order_relaxed); }
void core_render(Core *core, float *out, int frames) ON_AUDIO { core->render(out, frames); }
void core_fill(Core *core, float *left, float *right, int frames) ON_AUDIO { core->render(left, frames); std::memcpy(right, left, size_t(frames) * sizeof(float)); }
