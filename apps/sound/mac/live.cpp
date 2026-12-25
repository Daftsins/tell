// What stands in live.h. Two threads:
//   the host's  makes a Sound with a Lua of its own, tries it, and frees it when nobody hears it any more
//   the audio   plays the one in its hands, and the one before it for as long as both cross (swap.h)
// While it rests nobody renders, so the host itself puts the next sound in place. In a plugin the audio thread may ask for something then too: that is
// kept, and done when it plays (live_values, live_reset).
#include "rules.h"
#include "swap.h"
#include <cfenv>
#include <chrono>
#include <deque>
#include <lua.hpp>
#include <string>
#include <vector>

namespace {
constexpr int BLOCK = 512;                                          // samples that Lua gets at once: as many as a Mac's output usually wants. A longer block is cut
constexpr double TRIED = 1;                                         // seconds that a sound plays before anybody hears it
constexpr int DEEP = 16;                                            // calls inside each other that Lua has room for. The made text has 4: play, one side, `near`, math.abs. A part is the third
constexpr int PLACED = 255;                                         // values at most in one function of Lua 5.4 (MAXREGS in its lcode.c)
constexpr double FALLS = 20;                                        // dB a second, the bar that shows the level: as in apps/echoes, chosen 2026-12-24
constexpr double SEEN = 0.3;                                        // seconds until the shown cost is two thirds of the way to a new one: a number one can read. Chosen 2026-12-24
enum Trouble { NONE, SLOW, BROKEN };
const char *const TROUBLE[] = {"", "This sound takes longer to work out than it lasts, so it is silent now. Take something away, and save.",
                               "Something went wrong in the sound itself. It isn't your mistake. It is silent now."};
// where things lie in the Lua of a sound, once it is made
enum Place { PLAY = 1, TURN, SNAP, RESET, TOLD, IN_LEFT, IN_RIGHT, OUT_LEFT, OUT_RIGHT, PLACES = OUT_RIGHT };

constexpr int GETS = 4;                                             // values at most that a part gets: kit/describe.lua
struct Part { LivePart is; void *it; };                             // one that was made for a sound
struct Sound {
    struct Knob {
        std::string name, kind;
        LiveKnob is;                                                // the host's
        std::atomic<double> wanted{0};
        std::atomic<bool> turned{false};
        int place = -1;                                             // which of a plugin's inputs turns it. -1: none
        double last = 0;                                            // the audio thread's: what that input was the last time
    };
    struct Line { int line; std::atomic<int> why{0}; bool known = false; };      // why: a number of `whys`, from the audio thread. known: the host has asked
    Sound() = default;                                              // no sound at all
    ~Sound() { if (lua) lua_close(lua); for (auto &p : parts) p.is.free(p.it); }
    Sound(const Sound &) = delete;
    Sound &operator=(const Sound &) = delete;

    lua_State *lua = nullptr;
    std::deque<Part> parts;                                         // a deque: the Lua holds where each one is
    std::deque<Knob> knobs;
    std::deque<Line> lines;
    std::vector<std::string> whys;
    int before = 0;                                                 // lines from other files, see to_lua.lua
    std::atomic<int> trouble{NONE};
    bool trouble_known = false;

    // the audio thread's
    std::vector<double> out[2] = {std::vector<double>(BLOCK), std::vector<double>(BLOCK)};
    Ramp loud{0};
    int late = 0;                                                   // so many blocks in a row took too long
    double took = 0;                                                // seconds, in this block
    bool fresh = true;                                              // it hasn't been played yet
};

// -------------------------------------------------------------------------------------------------------------------------------------
// The one place where the compiler can't see whether something waits: it doesn't know Lua, the clock and the processor's mode. What stands for it:
//   Lua          the made text only does sums and writes into lists that are there. The collector is off, and the sound has played for a second (try_out). All
//                programs are rendered with malloc counted in ../tests/live.cpp, and it is 0. lua_pcall uses _setjmp (tests/get-luas.sh)
//   the clock    on a Mac it reads a page of memory and doesn't ask the system
//   the mode     two registers
//   a part       C++ of the host's, which Lua calls (part_next, part_reset). LivePart has both as ON_AUDIO, so the compiler has looked into them where the host
//                hands them over, and refuses there what could wait
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wfunction-effects"
/// The host may have told the processor to take tiny numbers for 0. Then the sums would be others
class UsualMode {
public:
    UsualMode() ON_AUDIO { std::fegetenv(&was); std::fesetenv(FE_DFL_ENV); }
    ~UsualMode() ON_AUDIO { std::fesetenv(&was); }
    UsualMode(const UsualMode &) = delete;
    UsualMode &operator=(const UsualMode &) = delete;
private:
    std::fenv_t was;
};
double clock_now() ON_AUDIO { return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
/// up to BLOCK samples. false: Lua says that something is wrong
bool lua_play(lua_State *L, const double *const *in, double *const *out, int frames) ON_AUDIO {
    for (int side = 0; side < 2; side++)
        for (int i = 0; i < frames; i++) { lua_pushnumber(L, in[side][i]); lua_rawseti(L, IN_LEFT + side, i + 1); }
    for (int x : {PLAY, IN_LEFT, IN_RIGHT, OUT_LEFT, OUT_RIGHT}) lua_pushvalue(L, x);
    lua_pushinteger(L, 1); lua_pushinteger(L, frames);
    if (lua_pcall(L, 6, 0, 0) != LUA_OK) { lua_settop(L, PLACES); return false; }
    for (int side = 0; side < 2; side++)
        for (int i = 0; i < frames; i++) { lua_rawgeti(L, OUT_LEFT + side, i + 1); out[side][i] = lua_tonumber(L, -1); lua_settop(L, PLACES); }
    return true;
}
int part_next(lua_State *L) {
    const Part &p = *static_cast<const Part *>(lua_touserdata(L, lua_upvalueindex(1)));
    double values[GETS] = {};
    for (int i = 0; i < std::min(GETS, lua_gettop(L)); i++) values[i] = lua_tonumber(L, i + 1);
    lua_pushnumber(L, p.is.next(p.it, values));
    return 1;
}
int part_reset(lua_State *L) {
    const Part &p = *static_cast<const Part *>(lua_touserdata(L, lua_upvalueindex(1)));
    p.is.reset(p.it);
    return 0;
}
/// SNAP or RESET
bool lua_do(lua_State *L, Place what) ON_AUDIO {
    lua_pushvalue(L, what);
    const bool ok = lua_pcall(L, 0, 0, 0) == LUA_OK;
    lua_settop(L, PLACES);
    return ok;
}
bool lua_turn(lua_State *L, int knob, double value) ON_AUDIO {
    lua_pushvalue(L, TURN); lua_pushinteger(L, knob); lua_pushnumber(L, value);
    const bool ok = lua_pcall(L, 2, 0, 0) == LUA_OK;
    lua_settop(L, PLACES);
    return ok;
}
int lua_told(lua_State *L, int line) ON_AUDIO {
    lua_rawgeti(L, TOLD, line);
    const int why = int(lua_tointeger(L, -1));
    lua_settop(L, PLACES);
    return why;
}
#pragma clang diagnostic pop

// ------------------------------------------------------------------------------------------------------------------- a text becomes a Sound
double field(lua_State *L, const char *name) { lua_getfield(L, -1, name); const double x = lua_tonumber(L, -1); lua_pop(L, 1); return x; }
std::string text_of(lua_State *L) { const char *s = lua_tostring(L, -1); return s ? s : "it doesn't say why"; }
using Brought = std::vector<std::pair<std::string, LivePart>>;       // made_of, and what the host has for it
/// `parts` of a made text: makes one, and gives what does a step and what resets it. Nothing, if there is none of that name
int make_part(lua_State *L) {
    Sound &s = *static_cast<Sound *>(lua_touserdata(L, lua_upvalueindex(1)));
    const auto &brought = *static_cast<const Brought *>(lua_touserdata(L, lua_upvalueindex(2)));
    const char *made_of = lua_tostring(L, 1);
    const double rate = lua_tonumber(L, 2);
    Part *p = nullptr;
    try {                                                           // Lua is C, and nothing may be thrown through it
        for (auto &[name, is] : brought) if (made_of && !p && name == made_of) {
            s.parts.push_back({is, nullptr});
            if ((s.parts.back().it = is.make(rate))) p = &s.parts.back(); else s.parts.pop_back();
        }
    } catch (...) { p = nullptr; if (!s.parts.empty() && !s.parts.back().it) s.parts.pop_back(); }
    if (!p) return 0;
    for (auto fn : {part_next, part_reset}) { lua_pushlightuserdata(L, p); lua_pushcclosure(L, fn, 1); }
    return 2;
}
int throw_it(lua_State *L) { lua_settop(L, 1); return lua_error(L); }
/// A Lua with nothing in it but the four sums that a made text needs, and `error`, with which it says that a part is missing
lua_State *bare_lua() {
    lua_State *L = luaL_newstate();
    if (!L) return nullptr;
    luaL_requiref(L, "math", luaopen_math, 0);
    lua_newtable(L);
    for (const char *name : {"floor", "fmod", "sqrt", "abs"}) { lua_getfield(L, -2, name); lua_setfield(L, -2, name); }
    lua_setglobal(L, "math");
    lua_pushcfunction(L, throw_it); lua_setglobal(L, "error");
    lua_settop(L, 0);
    return L;
}
/// What stands in the text besides the sound, and then all of PLACES. Gives what is wrong, or nothing
std::string open(Sound &s, const char *text, double rate, const Brought &brought) {
    lua_State *L = s.lua;
    if (luaL_loadbufferx(L, text, std::char_traits<char>::length(text), "=sound", "t") != LUA_OK || lua_pcall(L, 0, 1, 0) != LUA_OK) return text_of(L);
    if (!lua_istable(L, -1)) return "the text isn't a sound";
    s.before = int(field(L, "before"));
    if (lua_getfield(L, -1, "why") == LUA_TTABLE)
        for (int i = 1; lua_rawgeti(L, -1, i) == LUA_TSTRING; i++) { s.whys.push_back(text_of(L)); lua_pop(L, 1); }
    lua_settop(L, 1);
    if (lua_getfield(L, -1, "knobs") == LUA_TTABLE)
        for (int i = 1; lua_rawgeti(L, -1, i) == LUA_TTABLE; i++) {
            Sound::Knob &k = s.knobs.emplace_back();
            k.is = {field(L, "start"), field(L, "from"), field(L, "to"), 0};
            k.is.value = k.is.start;
            lua_getfield(L, -1, "kind"); k.kind = text_of(L);
            lua_settop(L, 2);
        }
    lua_settop(L, 1);
    if (lua_getfield(L, 1, "new") != LUA_TFUNCTION) return "the text isn't a sound";
    lua_pushnumber(L, rate); lua_newtable(L);
    lua_pushvalue(L, -1); lua_insert(L, 2);                          // `told` stays below: [1] the text's table, [2] told
    lua_pushlightuserdata(L, &s); lua_pushlightuserdata(L, const_cast<Brought *>(&brought)); lua_pushcclosure(L, make_part, 2);
    if (lua_pcall(L, 3, 1, 0) != LUA_OK) return text_of(L);
    if (!lua_istable(L, 3)) return "the text isn't a sound";
    for (const char *name : {"play", "turn", "snap", "reset"}) if (lua_getfield(L, 3, name) != LUA_TFUNCTION) return "the text isn't a sound";      // [4] to [7]
    lua_pushvalue(L, 2);                                             // [8] told
    for (int side = 0; side < 4; side++) {
        lua_createtable(L, BLOCK, 0);
        for (int i = 1; i <= BLOCK; i++) { lua_pushnumber(L, 0); lua_rawseti(L, -2, i); }
    }
    for (int i = 0; i < 3; i++) lua_remove(L, 1);
    std::vector<int> lines;
    for (lua_pushnil(L); lua_next(L, TOLD); lua_settop(L, PLACES + 1)) lines.push_back(int(lua_tointeger(L, -2)));
    std::sort(lines.begin(), lines.end());
    for (int l : lines) s.lines.emplace_back().line = l;
    return "";
}
/// It plays for a while, so whatever it takes it has taken, and is then as if it never had. `open` has filled PLACES
std::string try_out(Sound &s, double rate) {
    lua_State *L = s.lua;
    lua_gc(L, LUA_GCSTOP);
    // Lua keeps a note for each call inside another and takes its memory at the first one that is so deep. The trial below may never get to the deepest
    if (luaL_loadstring(L, "local function deep(n) if n > 0 then deep(n - 1) end end deep(...)") != LUA_OK) return text_of(L);
    lua_pushinteger(L, DEEP);
    if (lua_pcall(L, 1, 0, 0) != LUA_OK || !lua_checkstack(L, DEEP * PLACED)) return "there is no memory left";
    std::vector<double> noise(BLOCK), silence(BLOCK);
    double seed = 1;
    for (double &x : noise) { seed = std::fmod(seed * 16807, 2147483647); x = seed / 2147483647 - 0.5; }      // Park and Miller 1988, as in to_lua.lua
    double *const out[] = {s.out[0].data(), s.out[1].data()};
    const long all = samples_in(TRIED, rate);
    for (long i = 0; i < all; i += BLOCK) {                          // one half with something in it, one without
        const double *x = i < all / 2 ? noise.data() : silence.data(), *const in[] = {x, x};
        if (!lua_play(L, in, out, int(std::min<long>(BLOCK, all - i)))) return "it stops while it plays";
    }
    for (size_t i = 0; i < s.knobs.size(); i++) if (!lua_turn(L, int(i) + 1, s.knobs[i].is.value)) return "a knob can't be turned";
    for (auto &l : s.lines) { lua_pushinteger(L, 0); lua_rawseti(L, TOLD, l.line); }      // what the first values have to say comes again with `reset`
    return lua_do(L, RESET) ? "" : "it can't begin again";
}
}

struct Live {
    Live(double r, LiveRules own) : rate(r), rules(own), fade(samples_in(own.fade, r)), fall(std::pow(10, -FALLS / 20 / r)),
        sounds(fade, std::make_unique<Sound>()), newest(&sounds.playing()) { newest->loud = {fade, fade}; }

    // ------------------------------------------------------------ the host's side
    const double rate;
    const LiveRules rules;
    const long fade;                                                // in samples
    const double fall;                                              // of the level, for each sample
    Swap<Sound> sounds;
    Sound *newest;                                                  // the last one that was loaded. It is there until another one is
    std::string wrong;
    const char *load(const char *text, const char *const *names, int count);
    Brought brought;
    std::vector<std::pair<std::string, std::string>> inputs;        // name and kind of each place a plugin has
    void begin();
    bool rests() const ON_AUDIO { return state.load(std::memory_order_acquire) == RESTS; }

    // ------------------------------------------------------------ between them
    enum State { RESTS, PLAYS, ENDS };                              // the host says PLAYS and ENDS, and the audio thread that it RESTS: then it touches nothing any more
    std::atomic<State> state{RESTS};
    std::atomic<bool> without{false};
    std::atomic<double> level{0}, cost{0};
    std::deque<std::atomic<double>> values;                         // of each input, from the last live_values. NAN: nobody has said yet
    std::atomic<bool> patient{false};

    // ------------------------------------------------------------ the audio thread's side
    Ramp open{fade}, dry{fade};
    double peak = 0, costs = 0;
    bool at_once = false;                                           // the next values don't glide
    bool again = false;                                             // live_reset was asked for while it rests
    void follow(Sound &s) ON_AUDIO;
    void stand(Sound &s) ON_AUDIO;
    void is(Sound &s, bool fine) ON_AUDIO { if (!fine) s.trouble.store(BROKEN, std::memory_order_release); }
    void begin_anew() ON_AUDIO;
    void take(const double *all) ON_AUDIO;
    void play(Sound &s, const double *const *in, int frames) ON_AUDIO;
    void look_after(Sound &s, int frames) ON_AUDIO;
    int piece(const double *const *in, double *const *out, int frames) ON_AUDIO;
    void render(const double *const *in, double *const *out, int frames) ON_AUDIO;
};

const char *Live::load(const char *text, const char *const *names, int count) {
    auto s = std::make_unique<Sound>();
    s->loud = {fade, fade};
    if (text) {
        const UsualMode mode;
        s->lua = bare_lua();
        wrong = s->lua ? ::open(*s, text, rate, brought) : "there is no memory left";
        if (!wrong.empty()) return wrong.c_str();
        for (size_t i = 0; i < s->knobs.size() && int(i) < count; i++) {
            auto &k = s->knobs[i];
            k.name = names[i];
            for (size_t p = 0; p < inputs.size(); p++) if (inputs[p].first == k.name && inputs[p].second == k.kind) {
                k.place = int(p);
                if (const double v = values[p].load(std::memory_order_relaxed); !std::isnan(v)) k.is.value = std::clamp(v, k.is.from, k.is.to);
                k.last = k.is.value;
            }
            if (inputs.empty()) for (auto &b : newest->knobs) if (b.name == k.name && b.kind == k.kind && b.is.value != b.is.start) k.is.value = std::clamp(b.is.value, k.is.from, k.is.to);
        }
        wrong = try_out(*s, rate);
        if (!wrong.empty()) return wrong.c_str();
    }
    newest = s.get();
    sounds.offer(std::move(s));
    if (rests()) sounds.settle();
    return nullptr;
}

// ---------------------------------------------------------------- the audio thread
void Live::follow(Sound &s) ON_AUDIO {
    int i = 0;
    for (auto &k : s.knobs) {
        i++;
        if (k.turned.exchange(false, std::memory_order_acquire)) is(s, lua_turn(s.lua, i, k.wanted.load(std::memory_order_relaxed)));
        if (k.place < 0) continue;
        const double v = values[size_t(k.place)].load(std::memory_order_relaxed);
        if (std::isnan(v) || v == k.last) continue;
        k.last = v;
        is(s, lua_turn(s.lua, i, v));
    }
}
// Its knobs are where the inputs are, without a glide
void Live::stand(Sound &s) ON_AUDIO { follow(s); if (s.lua) is(s, lua_do(s.lua, SNAP)); s.fresh = false; }
void Live::begin_anew() ON_AUDIO {
    again = false;
    for (Sound *s : {&sounds.playing(), sounds.leaving()}) if (s && s->lua) is(*s, lua_do(s->lua, RESET));
}
// While it rests the sounds are the host's: then this is only written down, and `render` or `begin` does it
void Live::take(const double *all) ON_AUDIO {
    for (size_t i = 0; i < values.size(); i++) values[i].store(all[i], std::memory_order_relaxed);
    if (rests()) return;
    const UsualMode mode;
    if (again) begin_anew();
    for (Sound *s : {&sounds.playing(), sounds.leaving()}) if (s) { if (at_once) stand(*s); else follow(*s); }
    at_once = false;
}
// Into its `out`. One that is silent for good isn't asked any more
void Live::play(Sound &s, const double *const *in, int frames) ON_AUDIO {
    double *const out[] = {s.out[0].data(), s.out[1].data()};
    const bool ends = s.trouble.load(std::memory_order_relaxed) != NONE;
    const double from = clock_now();
    bool fine = s.lua && (!ends || s.loud.at > 0);
    if (fine && !lua_play(s.lua, in, out, frames)) { fine = false; s.loud.at = 0; s.trouble.store(BROKEN, std::memory_order_release); }
    s.took += clock_now() - from;
    for (int i = 0; i < frames; i++) {
        const double loud = fine ? s.loud.next(!ends) : 0;
        for (double *side : out) side[i] = fine ? side[i] * loud : 0;
    }
}
// After a block: did it take too long, and what did it say?
void Live::look_after(Sound &s, int frames) ON_AUDIO {
    const double lasts = double(frames) / rate;
    s.late = s.took > lasts ? s.late + 1 : 0;
    if (patient.load(std::memory_order_relaxed)) s.late = 0;
    if (rules.late > 0 && s.late >= rules.late && s.trouble.load(std::memory_order_relaxed) == NONE) s.trouble.store(SLOW, std::memory_order_release);
    costs += (s.took / lasts - costs) * std::min(1.0, lasts / SEEN);
    cost.store(costs, std::memory_order_relaxed);
    s.took = 0;
    for (auto &l : s.lines) if (l.why.load(std::memory_order_relaxed) == 0) if (const int why = lua_told(s.lua, l.line)) l.why.store(why, std::memory_order_release);
}
// Up to BLOCK samples. Gives how many it did: fewer if it ended there
int Live::piece(const double *const *in, double *const *out, int frames) ON_AUDIO {
    Sound &now = sounds.playing(), *old = sounds.leaving();
    play(now, in, frames);
    if (old) play(*old, in, frames);
    const bool plays = state.load(std::memory_order_acquire) == PLAYS, bare = without.load(std::memory_order_relaxed);
    for (int i = 0; i < frames; i++) {
        const double on = open.next(plays), through = dry.next(bare), share = old ? sounds.share() : 1;
        for (int side = 0; side < 2; side++) {
            const double input = in[side][i];
            double x = now.out[side][size_t(i)] * share;
            if (old) x += old->out[side][size_t(i)] * (1 - share);
            if (through > 0) x = through < 1 ? x * (1 - through) + input * through : input;
            x *= on;
            x = std::isfinite(x) ? std::clamp(x, -rules.most, rules.most) : 0;
            out[side][i] = x;
            peak = std::max(std::abs(x), peak * (side ? 1 : fall));
        }
        if (!plays && open.at == 0) return i + 1;
    }
    return frames;
}
void Live::render(const double *const *in, double *const *out, int frames) ON_AUDIO {
    int i = 0;
    if (frames > 0 && state.load(std::memory_order_acquire) != RESTS) {      // else all of it is the host's
        const UsualMode mode;
        sounds.take();
        Sound &now = sounds.playing(), *old = sounds.leaving();
        if (again) begin_anew();
        if (now.fresh && !inputs.empty()) stand(now); else follow(now);
        bool ended = false;
        while (i < frames && !ended) {
            const double *const from[] = {in[0] + i, in[1] + i};
            double *const to[] = {out[0] + i, out[1] + i};
            const int asked = std::min(BLOCK, frames - i), did = piece(from, to, asked);
            i += did;
            ended = did < asked || (open.at == 0 && state.load(std::memory_order_relaxed) == ENDS);
        }
        look_after(now, frames);
        if (old) old->took = 0;
        level.store(peak, std::memory_order_relaxed);
        State ends = ENDS;                                          // the last it does: from here on it is the host's. Unless that wants to play again
        if (ended) state.compare_exchange_strong(ends, RESTS, std::memory_order_release, std::memory_order_relaxed);
    }
    for (; i < frames; i++) out[0][i] = out[1][i] = 0;
}

// ---------------------------------------------------------------- the host's side again: nobody renders
/// one that was too slow may try again
static void ready(Sound &s) { s.trouble = NONE; s.trouble_known = false; s.late = 0; s.took = 0; s.loud.at = s.loud.length; }
void Live::begin() {
    const UsualMode mode;
    state.store(RESTS, std::memory_order_release);
    sounds.settle();
    ready(sounds.playing());
    if (again) begin_anew();
    stand(sounds.playing());
    at_once = true;
    open.at = open.length;
    dry.at = without.load(std::memory_order_relaxed) ? dry.length : 0;
    state.store(PLAYS, std::memory_order_release);
}

// ---------------------------------------------------------------- live.h
Live *live_make_with(double rate, LiveRules rules) { return new Live(rate, rules); }
Live *live_make(double rate) { return live_make_with(rate, {}); }
void live_free(Live *live) { delete live; }
const char *live_load(Live *live, const char *text, const char *const *names, int count) { return live->load(text, names, count); }
bool live_knob(const Live *live, int knob, LiveKnob *to) {
    if (knob < 1 || size_t(knob) > live->newest->knobs.size()) return false;
    const auto &k = live->newest->knobs[size_t(knob) - 1];
    *to = k.is;
    if (k.place < 0) return true;
    if (const double v = live->values[size_t(k.place)].load(std::memory_order_relaxed); !std::isnan(v)) to->value = std::clamp(v, k.is.from, k.is.to);
    return true;
}
static const Sound::Knob *knob_of(const Live *live, int knob) { return knob < 1 || size_t(knob) > live->newest->knobs.size() ? nullptr : &live->newest->knobs[size_t(knob) - 1]; }
const char *live_knob_name(const Live *live, int knob) { const auto *k = knob_of(live, knob); return k ? k->name.c_str() : nullptr; }
const char *live_knob_kind(const Live *live, int knob) { const auto *k = knob_of(live, knob); return k ? k->kind.c_str() : nullptr; }
void live_turn(Live *live, int knob, double value) {
    if (knob < 1 || size_t(knob) > live->newest->knobs.size() || std::isnan(value)) return;
    auto &k = live->newest->knobs[size_t(knob) - 1];
    k.is.value = std::clamp(value, k.is.from, k.is.to);
    k.wanted.store(k.is.value, std::memory_order_relaxed);
    k.turned.store(true, std::memory_order_release);
}
void live_without(Live *live, bool on) { live->without.store(on, std::memory_order_relaxed); }
void live_play(Live *live, bool on) {
    Live::State plays = Live::PLAYS;
    if (!on) { live->state.compare_exchange_strong(plays, Live::ENDS, std::memory_order_acq_rel); return; }
    if (live->rests()) ready(*live->newest);
    live->state.store(Live::PLAYS, std::memory_order_release);
}
bool live_rests(const Live *live) ON_AUDIO { return live->rests(); }
void live_halt(Live *live) { live->open.at = 0; live->state.store(Live::RESTS, std::memory_order_release); live->sounds.settle(); }
void live_tidy(Live *live) { if (live->rests()) live->sounds.settle(); else live->sounds.tidy(); }
bool live_told(Live *live, int *line, const char **why) {
    Sound &s = *live->newest;
    if (const int t = s.trouble.load(std::memory_order_acquire); t != NONE && !s.trouble_known) { s.trouble_known = true; *line = 0; *why = TROUBLE[t]; return true; }
    for (auto &l : s.lines) {
        const int i = l.why.load(std::memory_order_acquire);
        if (l.known || i < 1 || size_t(i) > s.whys.size()) continue;
        l.known = true; *line = std::max(0, l.line - s.before); *why = s.whys[size_t(i) - 1].c_str();
        return true;
    }
    return false;
}
double live_level(const Live *live) { return live->rests() ? 0 : live->level.load(std::memory_order_relaxed); }
double live_cost(const Live *live) { return live->rests() ? 0 : live->cost.load(std::memory_order_relaxed); }
void live_render(Live *live, const double *const *in, double *const *out, int frames) ON_AUDIO { live->render(in, out, frames); }
void live_parts(Live *live, const LivePart *parts, int count) { for (int i = 0; i < count; i++) live->brought.push_back({parts[i].made_of, parts[i]}); }
void live_inputs(Live *live, const char *const *names, const char *const *kinds, int count) {
    live->inputs.clear(); live->values.clear();
    for (int i = 0; i < count; i++) { live->inputs.push_back({names[i], kinds[i]}); live->values.emplace_back(NAN); }
}
void live_values(Live *live, const double *values) ON_AUDIO { live->take(values); }
void live_begin(Live *live) { live->begin(); }
void live_reset(Live *live) ON_AUDIO {
    live->at_once = true;
    if (live->rests()) { live->again = true; return; }
    const UsualMode mode;
    live->sounds.take_now();                                         // one that was loaded meanwhile begins here too, and nothing of the last one is left to cross with
    live->begin_anew();
}
void live_patient(Live *live, bool on) ON_AUDIO { live->patient.store(on, std::memory_order_relaxed); }
