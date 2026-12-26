// What stands in tune.h. Locks, and none of them is ever taken by an audio thread:
//   Watcher::lock   the list of copies and the news. Held for a moment only
//   Inside::asks    one copy's Live, whose functions want to be asked by one thread at a time (live.h). While a sound is
//                   loaded the watcher has it, so the window only tries it
//   Inside::words   what the window and the project know of a copy
// Whoever has `asks` may take `words`, and never the other way round. `lock` is always taken alone.
#include "tune.h"

#include "../apps/sound/mac/rules.h"

#include <atomic>
#include <cerrno>
#include <chrono>
#include <cmath>
#include <condition_variable>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <deque>
#include <fcntl.h>
#include <limits>
#include <lua.hpp>
#include <map>
#include <mutex>
#include <pthread.h>
#include <spawn.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

extern char **environ;

namespace tell_plugin {
namespace tune {
namespace {
constexpr int EVERY = 100;                       // ms between two looks at the file: far below the second within which a save has to be heard. Chosen 2026-12-24
constexpr std::size_t STACK = 8 * 1024 * 1024;   // bytes, as the main thread of a Mac has. Another one has 512 KB there, and the compiler calls itself
constexpr int LONGEST = 100;                     // ms for the words that fit: what takes longer isn't felt as at once (Nielsen 1993, "Response times"), and the DAW waits meanwhile
constexpr int STEPS = 10000;                     // of Lua between two looks at the clock: some 0.1 ms (measured 2026-12-25)
constexpr double NOBODY = std::numeric_limits<double>::infinity();  // no number of a knob
const Made &made() { return tell_made_tune; }
using Texts = std::vector<std::pair<std::string, std::string>>;

// ---------------------------------------------------------------- files
struct Stamp {                                   // another one: somebody wrote it
  long long seconds = 0, nanos = 0, size = 0;
  unsigned long long id = 0;
  int error = 0;
  bool operator==(const Stamp &o) const {
    return seconds == o.seconds && nanos == o.nanos && size == o.size && id == o.id && error == o.error;
  }
};
Stamp stamp(const std::string &path) {
  struct stat s;
  Stamp r;
  if (::stat(path.c_str(), &s) != 0) { r.error = errno; return r; }
#if defined(__APPLE__)
  r.seconds = s.st_mtimespec.tv_sec; r.nanos = s.st_mtimespec.tv_nsec;
#else
  r.seconds = s.st_mtim.tv_sec; r.nanos = s.st_mtim.tv_nsec;
#endif
  r.size = s.st_size; r.id = s.st_ino;
  return r;
}
std::string last_of(const std::string &path) { return path.substr(path.find_last_of('/') + 1); }
std::string folder_of(const std::string &path) {
  const std::size_t at = path.find_last_of('/');
  return at == std::string::npos ? "." : at == 0 ? "/" : path.substr(0, at);
}
bool written(int file, const std::string &text) {
  for (std::size_t at = 0; at < text.size();) {
    const ssize_t n = ::write(file, text.data() + at, text.size() - at);
    if (n < 0 && errno == EINTR) continue;
    if (n <= 0) return false;
    at += static_cast<std::size_t>(n);
  }
  return true;
}

// ---------------------------------------------------------------- Lua, with take.lua
struct Used { std::string path; bool there; std::string text; };
struct Result { std::shared_ptr<Taken> sound; std::string wrong; int line = 0, from = 0, to = 0; std::vector<Remark> remarks; std::vector<Used> used; };
std::string field(lua_State *L, const char *name) {  // of the table on top
  std::size_t size = 0;
  lua_getfield(L, -1, name);
  const char *s = lua_tolstring(L, -1, &size);
  std::string r(s ? s : "", size);
  lua_pop(L, 1);
  return r;
}
double number(lua_State *L, const char *name) {
  lua_getfield(L, -1, name);
  const double r = lua_tonumber(L, -1);
  lua_pop(L, 1);
  return r;
}
template <class each>
void list(lua_State *L, const char *name, each fn) {
  lua_getfield(L, -1, name);
  if (lua_istable(L, -1))
    for (int i = 1; lua_rawgeti(L, -1, i) == LUA_TTABLE; ++i) { fn(); lua_pop(L, 1); }
    else lua_pushnil(L);
  lua_pop(L, 2);
}
class Compiler {                                 // a Lua for one time, so a compiler that was changed counts too
public:
  Compiler() : L(luaL_newstate()) {
    if (!L) return;
    luaL_openlibs(L);
    const std::string at = std::string(made().tell) + "/plugin/take.lua";
    if (luaL_loadfile(L, at.c_str()) || lua_pcall(L, 0, 1, 0)) return;
    lua_pushstring(L, made().tell);
    lua_newtable(L);
    for (int i = 0; i < made().folder_count; ++i) { lua_pushstring(L, made().folders[i]); lua_rawseti(L, -2, i + 1); }
    if (lua_pcall(L, 2, 1, 0)) return;
    ready = true;                                // [1]: what take.lua gives
  }
  ~Compiler() { if (L) lua_close(L); }
  Compiler(const Compiler &) = delete;
  Compiler &operator=(const Compiler &) = delete;
  std::string why() const { const char *s = L && lua_gettop(L) ? lua_tostring(L, -1) : nullptr; return s ? s : "There is no memory left."; }
  Result sound(const std::string &path, const std::string &text) {
    Result r;
    if (!ready) { r.wrong = why(); return r; }
    lua_getfield(L, 1, "tuned");
    lua_pushlstring(L, path.data(), path.size());
    lua_pushlstring(L, text.data(), text.size());
    if (lua_pcall(L, 2, 1, 0)) { r.wrong = why(); return r; }
    list(L, "used", [&] {
      lua_getfield(L, -1, "text");
      const bool there = !lua_isnil(L, -1);
      lua_pop(L, 1);
      r.used.push_back({field(L, "path"), there, field(L, "text")});
    });
    r.wrong = field(L, "text");
    r.line = static_cast<int>(number(L, "line"));
    r.from = static_cast<int>(number(L, "from"));    // no such field: 0
    r.to = static_cast<int>(number(L, "to"));
    if (!r.wrong.empty()) return r;
    r.sound = std::make_shared<Taken>();
    r.sound->lua = field(L, "lua");
    r.sound->whole = field(L, "whole");
    list(L, "knobs", [&] {
      r.sound->knobs.push_back({field(L, "name"), field(L, "low"), field(L, "kind"), number(L, "start"), static_cast<int>(number(L, "line"))});
    });
    list(L, "remarks", [&] {
      r.remarks.push_back({static_cast<int>(number(L, "line")), field(L, "text"), static_cast<int>(number(L, "from")), static_cast<int>(number(L, "to"))});
    });
    return r;
  }
  std::string colors() {
    if (!ready) return "";
    lua_getfield(L, 1, "colors");
    if (lua_pcall(L, 0, 1, 0)) return "";
    const char *s = lua_tostring(L, -1);
    return s ? s : "";
  }
  // why: what went wrong, if something did. limited: no longer than LONGEST
  Rows look(const std::string &path, const std::string &text, int at, bool limited, std::string &wrong) {
    Rows r;
    if (!ready) { r.state = Rows::FAILED; wrong = why(); return r; }
    using clock = std::chrono::steady_clock;
    static clock::time_point until;              // only the main thread is ever here
    static bool over;
    over = false;
    until = clock::now() + std::chrono::milliseconds(LONGEST);
    if (limited) lua_sethook(L, [](lua_State *l, lua_Debug *) { if (clock::now() > until) { over = true; luaL_error(l, "It takes too long."); } }, LUA_MASKCOUNT, STEPS);
    lua_pushcfunction(L, [](lua_State *l) {      // where it was, for whoever looks for it
      luaL_traceback(l, l, luaL_tolstring(l, 1, nullptr), 1);
      return 1;
    });
    lua_getfield(L, 1, "look");
    lua_pushlstring(L, path.data(), path.size());
    lua_pushlstring(L, text.data(), text.size());
    lua_pushinteger(L, at);
    const bool fine = !lua_pcall(L, 3, 1, 2);     // [2]: the function above
    lua_sethook(L, nullptr, 0, 0);
    if (over) r.state = Rows::RESTING;           // also if somebody in Lua caught that: then the answer isn't whole
    else if (!fine) { r.state = Rows::FAILED; wrong = why(); }
    else {
      r.from = static_cast<int>(number(L, "from"));
      lua_getfield(L, -1, "comes");
      r.comes = lua_toboolean(L, -1) != 0;
      lua_pop(L, 1);
      list(L, "list", [&] { r.list.push_back({field(L, "kind"), field(L, "name"), field(L, "help"), field(L, "example")}); });
    }
    lua_settop(L, 1);
    return r;
  }

private:
  lua_State *L;
  bool ready = false;
};
}  // namespace

// ---------------------------------------------------------------- a copy
struct Copy::Inside {
  std::string folder;
  // ------------------------------ the host's side, behind `asks`
  mutable std::mutex asks;
  Live *live = nullptr;                          // the audio thread has it too, and it only changes while nobody plays
  std::shared_ptr<const Taken> has;              // what is in it
  int most = 0;
  bool gone = false;
  // ------------------------------ behind `words`
  mutable std::mutex words;
  std::vector<Trouble> told;
  std::string refused;                           // why the last sound can't be played here
  Typed typing;
  bool new_one = true;                           // see is_new
  std::map<std::string, double> seen;            // by the name in small letters
  // ------------------------------ between them
  std::atomic<double> cost{0};
  // ------------------------------ the audio thread's
  std::vector<double> values, side[2];           // values: one for each knob of the build

  Inside() {
    for (int i = 0; i < made().knob_count; ++i) values.push_back(made().knobs[i].start);
  }
  ~Inside() { live_free(live); }
  static bool same_names(const Taken &a, const Taken &b) {
    if (a.knobs.size() != b.knobs.size()) return false;
    for (std::size_t i = 0; i < a.knobs.size(); ++i) if (a.knobs[i].low != b.knobs[i].low) return false;
    return true;
  }
  // With `asks`
  void load(const std::shared_ptr<const Taken> &sound) {
    if (!live || gone || has == sound) return;
    // Only a note or the like is another one, or a mistake was put right again: then what sounds goes on
    if (has && has->lua == sound->lua && same_names(*has, *sound)) { has = sound; return; }
    std::vector<const char *> names;
    for (const Knob &k : sound->knobs) names.push_back(k.low.c_str());
    const char *wrong = live_load(live, sound->lua.c_str(), names.data(), static_cast<int>(names.size()));
    has = sound;                                 // also if it was refused: it would be again
    const std::lock_guard<std::mutex> hold(words);
    told.clear();
    refused = wrong ? wrong : "";
  }
  void look_after() {                            // with `asks`
    if (!live || gone) return;
    live_tidy(live);
    cost.store(live_cost(live), std::memory_order_relaxed);
    int line = 0;
    const char *why = nullptr;
    while (live_told(live, &line, &why)) {
      const std::lock_guard<std::mutex> hold(words);
      told.push_back({line, why});
    }
  }
};

// ---------------------------------------------------------------- the watcher
namespace {
class Watcher {
public:
  static std::mutex &door() { static std::mutex *m = new std::mutex; return *m; }  // never freed: a DAW may end without taking its copies away
  static Watcher *&it() { static Watcher *w = nullptr; return w; }

  static void add(const std::shared_ptr<Copy::Inside> &copy) {
    const std::lock_guard<std::mutex> hold(door());
    if (!it()) it() = new Watcher(copy->folder);
    const std::lock_guard<std::mutex> list(it()->lock);
    it()->copies.push_back(copy);
  }
  static void forget(const std::shared_ptr<Copy::Inside> &copy) {
    const std::lock_guard<std::mutex> hold(door());
    bool last = false;
    {
      const std::lock_guard<std::mutex> list(it()->lock);
      auto &all = it()->copies;
      for (std::size_t i = 0; i < all.size(); ++i) if (all[i] == copy) { all.erase(all.begin() + static_cast<long>(i)); break; }
      last = all.empty();
    }
    {
      const std::lock_guard<std::mutex> mine(copy->asks);  // it may just be loading it
      copy->gone = true;
      live_free(copy->live);
      copy->live = nullptr;
    }
    if (last) { delete it(); it() = nullptr; }
  }
  // Only while a copy is there
  std::shared_ptr<const News> news() const { const std::lock_guard<std::mutex> hold(lock); return now; }
  std::shared_ptr<const News> first() const {    // waits until there is something to play
    std::unique_lock<std::mutex> hold(lock);
    wake.wait(hold, [&] { return now->sound != nullptr; });
    return now;
  }
  // Only the main thread writes it
  void failed(const std::string &why) const { ::mkdir(folder.c_str(), 0755); save(folder + "/" + FAILURE, why); }
  void hurry() { { const std::lock_guard<std::mutex> hold(lock); at_once = true; } wake.notify_all(); }

private:
  explicit Watcher(const std::string &to) : folder(to), now(std::make_shared<News>()) {
    pthread_attr_t how;
    pthread_attr_init(&how);
    pthread_attr_setstacksize(&how, STACK);
    const int failed = pthread_create(&thread, &how, [](void *w) -> void * { static_cast<Watcher *>(w)->run(); return nullptr; }, this);
    pthread_attr_destroy(&how);
    if (failed) { runs = false; publish(as_built(), "This Mac gives no thread for the file, so nobody looks at it.", 0, ""); }
  }
  ~Watcher() {
    { const std::lock_guard<std::mutex> hold(lock); ends = true; }
    wake.notify_all();
    if (runs) pthread_join(thread, nullptr);
  }

  void run() {
#if defined(__APPLE__)
    pthread_setname_np("Tell: looks at the file");
#endif
    bool now_too = true;                         // the first time, and after `hurry`
    for (;;) {
      look(now_too);
      hand_out();
      std::unique_lock<std::mutex> hold(lock);
      wake.wait_for(hold, std::chrono::milliseconds(EVERY), [&] { return ends || at_once; });
      if (ends) return;
      now_too = at_once;
      at_once = false;
    }
  }
  std::vector<Stamp> stamps() const {
    std::vector<Stamp> r{stamp(made().file)};
    for (const Used &u : used) r.push_back(stamp(u.path));
    return r;
  }
  bool others_changed() const {
    for (const Used &u : used) {
      std::string text;
      if (read(u.path, text) != u.there || text != u.text) return true;
    }
    return false;
  }
  // The same time and size two times in a row, or somebody may still be writing it
  void look(bool now_too) {
    const std::vector<Stamp> are = stamps();
    if (are == done) return;
    const bool still = are == before;
    before = are;
    if (!still && !now_too) return;
    std::string text;
    const bool there = read(made().file, text);
    const int why = errno;
    if (there && stamps() != are) return;        // changed while it was read: the next look
    if (!there) {
      done = are;
      known = false;
      const std::string name = last_of(made().file);
      publish(nullptr, are[0].error == ENOENT ? "There is no `" + name + "` any more." : "`" + name + "` can't be read: " + std::strerror(why) + ".", 0, news()->text);
      return;
    }
    if (known && text == last && !others_changed()) { done = are; return; }  // only its time is another
    Result r = Compiler().sound(made().file, text);
    known = true;
    last = text;
    used = std::move(r.used);
    done = stamps();                             // with those it uses now
    // The file as it was read, and none that was written since: or a save while this was compiled would never be looked at
    done[0] = are[0];
    if (others_changed()) done.clear();
    before = done;
    if (r.sound) keep_good(r.sound->whole);
    publish(std::move(r.sound), r.wrong, r.line, text, r.from, r.to, std::move(r.remarks));
  }
  void publish(std::shared_ptr<const Taken> sound, const std::string &wrong, int line, const std::string &text, int from = 0, int to = 0, std::vector<Remark> remarks = {}) {
    if (!sound) sound = news()->sound;           // a mistake changes nothing
    if (!sound) sound = last_good();
    if (!sound) sound = as_built();
    auto next = std::make_shared<News>();
    next->text = text; next->wrong = wrong; next->line = line; next->from = from; next->to = to; next->remarks = std::move(remarks); next->sound = std::move(sound);
    {
      const std::lock_guard<std::mutex> hold(lock);
      next->number = now->number + 1;
      now = std::move(next);
    }
    wake.notify_all();
  }
  std::string good() const { return folder + "/good.tell"; }
  void keep_good(const std::string &whole) const {
    std::string was;
    if (read(good(), was) && was == whole) return;
    ::mkdir(folder.c_str(), 0755);
    save(good(), whole);                         // if it can't be written, a project with a mistake plays the sound as it was built
  }
  std::shared_ptr<const Taken> last_good() const {
    std::string text;
    if (!read(good(), text)) return nullptr;
    Result r = Compiler().sound(made().file, text);
    if (r.sound) r.sound->plays = Plays::GOOD;
    return r.sound;
  }
  static std::shared_ptr<const Taken> as_built() {
    auto r = std::make_shared<Taken>();
    r->lua = made().lua;
    r->knobs.assign(made().knobs, made().knobs + made().knob_count);
    r->plays = Plays::BUILT;
    return r;
  }
  void hand_out() {
    std::vector<std::shared_ptr<Copy::Inside>> all;
    std::shared_ptr<const Taken> sound;
    { const std::lock_guard<std::mutex> hold(lock); all = copies; sound = now->sound; }
    for (auto &copy : all) {
      const std::lock_guard<std::mutex> hold(copy->asks);
      copy->load(sound);
      copy->look_after();
    }
  }

  const std::string folder;
  mutable std::mutex lock;
  mutable std::condition_variable wake;
  std::vector<std::shared_ptr<Copy::Inside>> copies;
  std::shared_ptr<const News> now;               // always one, and with a sound from the first look on
  bool ends = false, at_once = false, runs = true;
  pthread_t thread{};
  // the thread's own
  std::vector<Stamp> done, before;               // what was taken, and what the last look saw: the file, and those it uses
  std::string last;
  std::vector<Used> used;
  bool known = false;                            // `last` and `used` are what the news are about
};
}  // namespace

// ---------------------------------------------------------------- tune.h: a copy
Copy::Copy(const char *folder) : x(std::make_shared<Inside>()) {
  x->folder = folder;
  Watcher::add(x);
}
Copy::~Copy() { Watcher::forget(x); }
void Copy::prepare(double rate, int most, bool offline) {
  const auto sound = Watcher::it()->first()->sound;
  const std::lock_guard<std::mutex> hold(x->asks);
  live_free(x->live);
  LiveRules rules;
  rules.most = std::numeric_limits<double>::infinity();  // the C++ cuts nothing either
  x->live = live_make_with(rate, rules);
  x->has = nullptr;
  x->most = most > 1 ? most : 1;
  for (auto &side : x->side) side.assign(static_cast<std::size_t>(x->most), 0.0);
  live_patient(x->live, offline);
  live_parts(x->live, made().parts, made().part_count);
  std::vector<const char *> names, kinds;
  for (int i = 0; i < made().knob_count; ++i) { names.push_back(made().knobs[i].low.c_str()); kinds.push_back(made().knobs[i].kind.c_str()); }
  live_inputs(x->live, names.data(), kinds.data(), made().knob_count);
  x->load(sound);
  live_begin(x->live);
}
// Those for the audio thread. `x` and what it points to stay where they are as long as somebody plays
void Copy::reset() ON_AUDIO { if (Live *l = x->live) live_reset(l); }
void Copy::patient(bool on) ON_AUDIO { if (Live *l = x->live) live_patient(l, on); }
bool Copy::fits(int most) const ON_AUDIO { return x->live && most <= x->most; }
void Copy::turn(int knob, double value) ON_AUDIO { x->values[static_cast<std::size_t>(knob)] = value; }
namespace {
template <class some>
void play_it(Copy::Inside &x, const some *const *in, some *const *out, int frames) ON_AUDIO {
  if (!x.live || x.most < 1) return;
  live_values(x.live, x.values.data());
  double *const both[] = {x.side[0].data(), x.side[1].data()};
  for (int from = 0; from < frames; from += x.most) {
    const int many = frames - from < x.most ? frames - from : x.most;
    for (int s = 0; s < 2; ++s) {
      const some *side = in[s] ? in[s] : in[0];
      for (int i = 0; i < many; ++i) both[s][i] = static_cast<double>(side[from + i]);
    }
    live_render(x.live, both, both, many);
    for (int s = 0; s < 2; ++s)
      if (some *side = out[s]) for (int i = 0; i < many; ++i) side[from + i] = static_cast<some>(both[s][i]);
  }
}
}  // namespace
void Copy::play(const float *const *in, float *const *out, int frames) ON_AUDIO { play_it(*x, in, out, frames); }
void Copy::play(const double *const *in, double *const *out, int frames) ON_AUDIO { play_it(*x, in, out, frames); }

std::shared_ptr<const News> Copy::news() const { return Watcher::it()->news(); }
double Copy::cost() const { return x->cost.load(std::memory_order_relaxed); }
std::vector<Copy::Trouble> Copy::troubles() {
  const std::lock_guard<std::mutex> hold(x->words);
  std::vector<Trouble> r = x->told;
  if (!x->refused.empty()) r.push_back({0, x->refused});
  return r;
}
bool Copy::is_new() const { const std::lock_guard<std::mutex> hold(x->words); return x->new_one; }
void Copy::begun() { const std::lock_guard<std::mutex> hold(x->words); x->new_one = false; }
double Copy::seen(int knob) const {
  const std::lock_guard<std::mutex> hold(x->words);
  const auto at = x->seen.find(made().knobs[knob].low);
  return at == x->seen.end() ? made().knobs[knob].start : at->second;
}
void Copy::settle(int knob, double start) {
  const std::lock_guard<std::mutex> hold(x->words);
  x->seen[made().knobs[knob].low] = start;
}
Copy::Typed Copy::typed() const { const std::lock_guard<std::mutex> hold(x->words); return x->typing; }
void Copy::keep(const Typed &typed) { const std::lock_guard<std::mutex> hold(x->words); x->typing = typed; }

// ---------------------------------------------------------------- with the project
// `tell.seen`: a line for each knob whose number isn't that of the build, its name and the number in full, so a project that
// is opened and saved again is the same. It only says what the window has told already: no number in it is ever played. `tell.typed` and `tell.from`: texts
Texts Copy::kept() const {
  const std::lock_guard<std::mutex> hold(x->words);
  Texts r;
  std::string saw;
  for (int i = 0; i < made().knob_count; ++i) {
    const Knob &k = made().knobs[i];
    const auto at = x->seen.find(k.low);
    if (at == x->seen.end() || at->second == k.start) continue;
    char s[64];
    std::snprintf(s, sizeof s, " %.17g\n", at->second);
    saw += k.low + s;
  }
  if (!saw.empty()) r.push_back({"tell.seen", saw});
  if (x->typing.there) { r.push_back({"tell.typed", x->typing.text}); r.push_back({"tell.from", x->typing.from}); }
  return r;
}
static double number_in(const std::string &text, const std::string &name) {
  for (std::size_t at = 0; at < text.size();) {
    std::size_t end = text.find('\n', at);
    if (end == std::string::npos) end = text.size();
    if (text.compare(at, name.size() + 1, name + " ") == 0) return std::strtod(text.c_str() + at + name.size() + 1, nullptr);
    at = end + 1;
  }
  return NOBODY;
}
void Copy::bring(const std::function<std::string(const char *)> &of) {
  const std::string saw = of("tell.seen");
  Typed typed{of("tell.typed"), of("tell.from"), false};
  typed.there = !typed.from.empty() || !typed.text.empty();
  const std::lock_guard<std::mutex> hold(x->words);
  x->new_one = false;                            // it is a project's: its knobs stand where they stood
  x->seen.clear();
  for (int i = 0; i < made().knob_count; ++i) {
    const Knob &k = made().knobs[i];
    const double v = number_in(saw, k.low);
    x->seen[k.low] = v == NOBODY ? k.start : v;
  }
  if (typed.there && !x->typing.there) x->typing = typed;  // what somebody has typed since is never lost to a project
}

// ---------------------------------------------------------------- tune.h: the words that fit
struct Words::Inside {
  std::unique_ptr<Compiler> lua;                 // since the news of that number: with a save the parts may be others
  unsigned long number = 0;
  bool rests = false;                            // it took too long once. Then it rests until the next save, or each letter would
  std::string told;                              // the last failure that was written down
  Rows ask(const std::string &text, int at, bool limited) {
    std::string wrong;
    Rows r = lua->look(made().file, text, at, limited, wrong);
    if (r.state == Rows::RESTING) rests = true;
    if (r.state == Rows::FAILED && wrong != told) {
      told = wrong;
      Watcher::it()->failed(wrong + "\n\n" + std::to_string(at) + " bytes stood before the caret in this text:\n" + text + "\n");
    }
    return r;
  }
};
Words::Words() : x(new Inside) {}
Words::~Words() = default;
void Words::prepare() {
  const unsigned long now = Watcher::it()->news()->number;
  if (x->lua && x->number == now) return;
  x->lua.reset(new Compiler);
  x->number = now;
  x->rests = false;
  x->ask("", 0, false);                          // the first question loads the words, however long the disk takes
}
void Words::anew() { x->lua.reset(); x->told.clear(); }
Rows Words::look(const std::string &text, int at) {
  prepare();
  if (!x->rests) return x->ask(text, at, true);
  Rows r;
  r.state = Rows::RESTING;
  return r;
}

// ---------------------------------------------------------------- tune.h: the file
const char *file() { return made().file; }
const std::string &colors() { static const std::string *all = new std::string(Compiler().colors()); return *all; }
void hurry() { const std::lock_guard<std::mutex> hold(Watcher::door()); if (Watcher *w = Watcher::it()) w->hurry(); }
bool read(const std::string &path, std::string &text) {
  text.clear();
  const int f = ::open(path.c_str(), O_RDONLY | O_CLOEXEC);
  if (f < 0) return false;
  char piece[16384];
  ssize_t n = 0;
  while ((n = ::read(f, piece, sizeof piece)) != 0) {
    if (n < 0 && errno == EINTR) continue;
    if (n < 0) break;
    text.append(piece, static_cast<std::size_t>(n));
  }
  const int why = errno;
  ::close(f);
  errno = why;
  return n == 0;
}
std::string save(const std::string &path, const std::string &text) {
  const std::string name = last_of(path);
  const auto failed = [&](int why) { return "`" + name + "` can't be saved: " + std::strerror(why) + "."; };
  std::string real = path;
  if (char *to = ::realpath(path.c_str(), nullptr)) { real = to; std::free(to); }
  struct stat was;
  const bool there = ::stat(real.c_str(), &was) == 0;
  if (there && ::access(real.c_str(), W_OK) != 0) return failed(errno);  // a new one in its place would get around that
  std::string part = folder_of(real) + "/." + last_of(real) + ".XXXXXX";
  const int f = ::mkstemp(&part[0]);
  if (f < 0) return failed(errno);
  bool fine = written(f, text) && ::fchmod(f, there ? was.st_mode & 07777 : 0644) == 0;
  int why = errno;
  if (::close(f) != 0 && fine) { fine = false; why = errno; }
  if (fine && ::rename(part.c_str(), real.c_str()) != 0) { fine = false; why = errno; }
  if (fine) return "";
  ::unlink(part.c_str());
  return failed(why);
}
std::string beside(const std::string &path, const std::string &text) {
  std::string name = last_of(path), end;
  const std::size_t dot = name.find_last_of('.');
  if (dot != std::string::npos && dot > 0) { end = name.substr(dot); name.resize(dot); }
  for (int n = 2; n < 1000; ++n) {               // more than anyone has of one program (apps/window/mac/Files.swift)
    const std::string to = name + " " + std::to_string(n) + end, full = folder_of(path) + "/" + to;
    const int f = ::open(full.c_str(), O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0644);
    if (f < 0 && errno == EEXIST) continue;
    if (f < 0) return "";
    const bool fine = written(f, text);
    if (::close(f) == 0 && fine) return to;
    ::unlink(full.c_str());
    return "";
  }
  return "";
}
void open_elsewhere(const std::string &path) {
#if defined(__APPLE__)
  // -t: as a text, if there is no program for .tell. It goes on by itself, so nobody waits for it
  const char *const how = "(/usr/bin/open \"$1\" || /usr/bin/open -t \"$1\") > /dev/null 2>&1 &";
#else
  const char *const how = "xdg-open \"$1\" > /dev/null 2>&1 &";
#endif
  char *const arg[] = {const_cast<char *>("sh"), const_cast<char *>("-c"), const_cast<char *>(how), const_cast<char *>("sh"), const_cast<char *>(path.c_str()), nullptr};
  pid_t child = 0;
  if (::posix_spawn(&child, "/bin/sh", nullptr, nullptr, arg, environ) == 0) ::waitpid(child, nullptr, 0);
}
}  // namespace tune
}  // namespace tell_plugin
