// Several copies of a tuning build in one program, as a DAW has them: each plays on a thread of its own, at the speed of the sound. For tune.sh.
//   copies PLUGIN SOUND.tell hears          a save is heard in all, a mistake in none, and copies come and go. SOUND.tell is the file the plugin was built from
//   copies PLUGIN SOUND.tell many           200 saves while three play and a fourth is opened and closed. For the builds that look for races and at the memory
//   copies PLUGIN SOUND.tell first NUMBER   a new copy gives nothing but that number, from its first sample on
//   copies PLUGIN SOUND.tell built          a new copy gives the bits of the sound as it was built
// What it is compared with is the C++ that Tell made of the same file (tell_made).
#include "open.h"

#include "tell_made/settings.h"
#include "tell_made/sound.h"

#include <atomic>
#include <chrono>
#include <cmath>
#include <cstring>
#include <fstream>
#include <malloc/malloc.h>
#include <pthread.h>
#include <sstream>
#include <thread>
#include <vector>

// Memory is counted as in apps/sound/tests/live.cpp: the Mac's own malloc says each time somebody asks it. Which threads play now stands in a list: a
// `thread_local` takes memory itself when a thread has it the first time, and the threads of the plugin aren't ours
extern "C" { extern void (*malloc_logger)(uint32_t, uintptr_t, uintptr_t, uintptr_t, uintptr_t, uint32_t); }
static std::atomic<pthread_t> playing[8];
static std::atomic<long> asked{0};
static void count_it(uint32_t, uintptr_t, uintptr_t, uintptr_t, uintptr_t, uint32_t) { for (auto &p : playing) if (p.load(std::memory_order_relaxed) == pthread_self()) asked++; }
struct OnAudio {
  std::atomic<pthread_t> *place = nullptr;
  OnAudio() { for (auto &p : playing) { pthread_t nobody = nullptr; if (p.compare_exchange_strong(nobody, pthread_self())) { place = &p; return; } } stop("too many threads play"); }
  ~OnAudio() { place->store(nullptr); }
};
#if __has_feature(address_sanitizer) || __has_feature(thread_sanitizer)
constexpr bool COUNTS = false;                                       // these bring a malloc of their own, which says nothing
#else
constexpr bool COUNTS = true;
#endif

using Clock = std::chrono::steady_clock;
static double since(Clock::time_point t) { return std::chrono::duration<double>(Clock::now() - t).count(); }
static void rest(double seconds) { std::this_thread::sleep_for(std::chrono::duration<double>(seconds)); }
static int bad = 0;
static void check(const std::string &name, bool ok, const std::string &why = "") {
  std::printf("%s %s%s\n", ok ? "ok  " : "FAIL", name.c_str(), ok || why.empty() ? "" : (": " + why).c_str());
  std::fflush(stdout);
  if (!ok) bad++;
}
static std::string path_of_sound;
static std::string text_now() { std::ifstream f(path_of_sound, std::ios::binary); std::stringstream s; s << f.rdbuf(); return s.str(); }
static void save(const std::string &text) { std::ofstream f(path_of_sound, std::ios::binary | std::ios::trunc); f << text; }  // as many editors do it, not in one piece
static std::string knobs_of(const std::string &text) { return text.substr(0, text.find("every sample")); }
// The same first values, all of them used, and what comes out is what this says
static std::string gives(const std::string &knobs, const std::string &what) {
  return knobs + "every sample\n  tapeloop += (gap / 1s + again + bright + amount) * 0\n  darker = ago tapeloop 1ms\n  sound = " + what + " + darker\n";
}

constexpr double RATE = 48000;
constexpr int BLOCK = 256;
struct Copy {
  std::unique_ptr<gsdf::host::HostedPlugin> x;
  tell_made::Sound same;                                             // the C++ of the file as it was built, with the same knobs
  long long seed;
  std::thread thread;
  std::atomic<bool> ends{false}, compares{true};
  std::atomic<long> others{0}, blocks{0}, first_other{-1};           // samples that aren't those of `same`, or not `wanted`
  std::atomic<float> wanted{NAN};                                    // a number: each sample has to be that one
  std::atomic<float> heard{0};                                       // the last sample
  float side[2][BLOCK];

  Copy(const std::string &plugin, int which) : x(opened(plugin)), seed(which + 1) {
    if (!x->prepare(RATE, BLOCK, 2)) stop("it can't be prepared");
    same.prepare(RATE);
    for (int i = 0; i < tell_made::places; ++i) {                    // other values in each, whole numbers as a DAW shows them
      const auto &p = tell_made::params[i];
      if (which == 0) { same.turn(tell_made::knob_of[i], tell_made::first_of[i]); continue; }
      const float v = std::floor(p.minValue + (p.maxValue - p.minValue) * static_cast<float>(which) / 5.0f);
      for (int k = 0; k < x->numParameters(); ++k) if (x->parameter(k).name == p.label) x->setParameterValue(k, v);
      const int kind = tell_made::kind_of[i];
      same.turn(tell_made::knob_of[i], kind == 1 ? v / 100.0 : kind == 2 ? v / 1000.0 : static_cast<double>(v));
    }
    same.snap();
  }
  void block() {
    float want[2][BLOCK];
    for (auto &s : side) for (float &v : s) { seed = seed * 16807 % 2147483647; v = static_cast<float>(static_cast<double>(seed) / 2147483647.0 - 0.5); }
    std::memcpy(want, side, sizeof want);
    float *io[] = {side[0], side[1]}, *w[] = {want[0], want[1]};
    gsdf::AudioBlock<float> all(io, 2, BLOCK);
    { const OnAudio here; x->process(all); }
    same.play(w, w, BLOCK);
    const float number = wanted.load();
    for (int i = 0; i < BLOCK; ++i) for (int s = 0; s < 2; ++s) {
      const bool other = !std::isnan(number) ? side[s][i] != number : compares && std::memcmp(&side[s][i], &want[s][i], 4) != 0;
      if (other && others++ == 0) first_other = blocks * BLOCK + i;
    }
    heard = side[1][BLOCK - 1];
    blocks++;
  }
  void plays() {
    thread = std::thread([this] {
      auto next = Clock::now();
      while (!ends) {
        block();
        next += std::chrono::duration_cast<Clock::duration>(std::chrono::duration<double>(BLOCK / RATE));
        std::this_thread::sleep_until(next);
      }
    });
  }
  ~Copy() { ends = true; if (thread.joinable()) thread.join(); }
};
template <class fn>
static double until(double most, fn ok) { const auto from = Clock::now(); while (!ok() && since(from) < most) rest(0.001); return since(from); }
static std::string others(std::vector<std::unique_ptr<Copy>> &all) {
  std::string r;
  for (auto &c : all) r += std::to_string(c->others.load()) + (c->others ? " (first " + std::to_string(c->first_other.load()) + ") " : " ");
  return r;
}
static bool none(std::vector<std::unique_ptr<Copy>> &all) { for (auto &c : all) if (c->others || !c->blocks) return false; return true; }
static bool give(std::vector<std::unique_ptr<Copy>> &all, float v) { for (auto &c : all) if (c->heard != v) return false; return true; }

static void hears(const std::string &plugin) {
  const std::string built = text_now(), knobs = knobs_of(built), QUARTER = gives(knobs, "0.25");
  std::vector<std::unique_ptr<Copy>> all;
  for (int i = 0; i < 3; ++i) all.push_back(std::make_unique<Copy>(plugin, i));
  for (auto &c : all) c->plays();
  rest(0.5);
  check("three copies with other values, each as if alone", none(all), others(all));
  for (int i = 0; i < 4; ++i) { Copy fourth(plugin, 1); for (int k = 0; k < 20; ++k) fourth.block(); if (fourth.others) check("the fourth is as it should be", false); }
  check("one comes and goes four times, and no sample of the others is another one", none(all), others(all));
  save(knobs + "every sample\n  sound = darkre\n");
  rest(0.6);
  save("");                                                          // no program at all
  rest(0.3);
  std::remove(path_of_sound.c_str());
  rest(0.3);
  check("a mistake, an empty file and none at all change no sample", none(all), others(all));
  save(built.substr(0, built.size() - 1) + "  -- another note\n");
  rest(0.6);
  save(built);
  rest(0.4);
  check("nor does what only puts it right again, or is a note", none(all), others(all));

  for (auto &c : all) c->compares = false;
  save(QUARTER);
  double took = until(3, [&] { return give(all, 0.25f); });
  check("a save is heard in all three after " + std::to_string(took).substr(0, 5) + " s, fade and all", took < 1);
  for (auto &c : all) c->wanted = 0.25f;
  save(knobs + "every sample\n  sound = 0.5 +\n");
  rest(0.5);
  { Copy fourth(plugin, 1); fourth.wanted = 0.25f; for (int k = 0; k < 20; ++k) fourth.block(); check("one that is opened while there is a mistake plays the last good sound from its first sample on", fourth.others == 0); }
  check("and the mistake changed no sample", none(all), others(all));
  for (auto &c : all) c->wanted = NAN;
  save(gives(knobs, "0.5"));
  took = until(3, [&] { return give(all, 0.5f); });
  check("put right, it is heard after " + std::to_string(took).substr(0, 5) + " s", took < 1);

  // all but one taken away, and that one goes on; then none, and one again
  all.resize(1);
  all[0]->wanted = 0.5f;
  rest(0.3);
  check("the last one goes on when the others are gone", all[0]->others == 0 && all[0]->blocks > 0);
  all.clear();
  { Copy again(plugin, 0); again.wanted = 0.5f; for (int k = 0; k < 20; ++k) again.block(); check("all gone, and one comes again", again.others == 0); }

  // a sound that waits when the DAW begins anew is there at once, without a fade
  {
    Copy one(plugin, 0);
    one.block();
    save(QUARTER);
    rest(0.6);
    one.x->reset();
    one.wanted = 0.25f; one.others = 0;
    one.block();
    check("saved while nothing plays, and begun anew: from the first sample on", one.others == 0, std::to_string(one.others.load()) + " others");
  }
  save(built);
  if (COUNTS) {
    check("memory asked for on an audio thread: 0", asked == 0, std::to_string(asked.load()) + " times");
    { const OnAudio here; void *volatile p = std::malloc(8); std::free(p); }
    check("and it would have been noticed", asked > 0);
  }
}
static void many(const std::string &plugin) {
  const std::string built = text_now(), knobs = knobs_of(built);
  std::vector<std::unique_ptr<Copy>> all;
  for (int i = 0; i < 3; ++i) all.push_back(std::make_unique<Copy>(plugin, i));
  for (auto &c : all) { c->compares = false; c->plays(); }
  std::atomic<bool> done{false};
  std::atomic<int> came{0};
  std::thread fourth([&] { while (!done) { Copy c(plugin, 1); c.compares = false; for (int k = 0; k < 5; ++k) c.block(); came++; } });
  long long seed = 11;
  int saved = 0;
  for (; saved < 200; ++saved) {
    seed = seed * 16807 % 2147483647;
    const int what = static_cast<int>(seed % 4);
    save(what == 0 ? built : what == 1 ? knobs + "every sample\n  sound = " : gives(knobs, "sound * 0." + std::to_string(1 + seed % 9)));
    rest(0.02 + static_cast<double>(seed % 1000) / 1000.0 * 0.25);   // some within the time of one look, some not
  }
  save(gives(knobs, "0.125"));
  const double took = until(20, [&] { return give(all, 0.125f); });
  done = true;
  fourth.join();
  check(std::to_string(saved) + " saves, and " + std::to_string(came.load()) + " copies came and went. The last save is heard in all", took < 20 && came > 5);
  all.clear();
  save(built);
}
int main(int count, char **arg) {
  if (count < 4) stop("see the top of copies.cpp");
  const std::string plugin = arg[1], what = arg[3];
  path_of_sound = arg[2];
  if (COUNTS) malloc_logger = count_it;
  if (what == "hears") hears(plugin);
  else if (what == "many") many(plugin);
  else {
    Copy one(plugin, 0);
    if (what == "first") one.wanted = std::strtof(arg[4], nullptr);
    for (int k = 0; k < 100; ++k) one.block();
    check(what == "first" ? std::string("a new copy gives ") + arg[4] : "a new copy gives the sound as it was built", one.others == 0, std::to_string(one.others.load()) + " samples are others");
  }
  return bad ? 1 : 0;
}
