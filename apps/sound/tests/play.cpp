// Plays the headers that `tell sound` made, all of them in one program: what goes in and where knobs are turned is as in render.lua, which says so on
// top. test.sh builds it, with a list `programs.h` of the headers: PROGRAMS(X) has X(Struct, "name") for each, EXTRA(X) those only for `mode`.
//   play all LIVE MADE [paced]    every check, and the raw doubles into MADE under the names they have in LIVE (compare.lua wrote those, and the turns)
//   play bits LIST                the numbers of bits.txt instead: for a computer that has no Lua, like the .exe on Windows
//   play phrase IN MADE           what goes in is the file IN, at 48,000, with no knob turned: for the recordings
// Says one line for each thing it looked at: CHECK NAME ok, or CHECK NAME FAIL and why. Ends with 1 if one of them failed.
#include "programs.h"
#if defined(_MSC_VER)
#include <intrin.h>
#endif
#include <algorithm>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <thread>
#include <vector>

#if defined(__has_cpp_attribute)
#if __has_cpp_attribute(clang::nonblocking)
#define NONBLOCKING [[clang::nonblocking]]
#endif
#endif
#ifndef NONBLOCKING
#define NONBLOCKING
#endif

namespace {
using List = std::vector<double>;
struct Sound { List left, right; };
struct Turn { int knob, at; double value; };
constexpr int ANY = 0;                                               // a different length each time
constexpr int RATES[] = { 44100, 48000, 96000 };
int bad = 0;

void said(const char *check, const std::string &name, const std::string &wrong) {
  if (!wrong.empty()) ++bad;
  std::printf("%s %s %s%s\n", check, name.c_str(), wrong.empty() ? "ok" : "FAIL ", wrong.c_str());
}
[[noreturn]] void stop(const std::string &why) { std::fprintf(stderr, "%s\n", why.c_str()); std::exit(2); }

// ---------------------------------------------------------------- memory: all that asks for some, or gives some back, while `counts` is on
long asked = 0;
#if defined(__APPLE__)
extern "C" void (*malloc_logger)(std::uint32_t, std::uintptr_t, std::uintptr_t, std::uintptr_t, std::uintptr_t, std::uint32_t);
void one_more(std::uint32_t, std::uintptr_t, std::uintptr_t, std::uintptr_t, std::uintptr_t, std::uint32_t) { ++asked; }
struct Counting {
  Counting() { malloc_logger = one_more; }
  ~Counting() { malloc_logger = nullptr; }
};
#else
struct Counting { ~Counting() {} };
#endif

// ---------------------------------------------------------------- those that may not wait: the compiler looks into them from here (-Wfunction-effects)
template <class P> void go_play(P &x, const double *const *in, double *const *out, int n) noexcept NONBLOCKING { x.play(in, out, n); }
template <class P> void go_play(P &x, const float *const *in, float *const *out, int n) noexcept NONBLOCKING { x.play(in, out, n); }
template <class P> void go_turn(P &x, int i, double v) noexcept NONBLOCKING { x.turn(i, v); }
template <class P> void go_snap(P &x) noexcept NONBLOCKING { x.snap(); }
template <class P> void go_reset(P &x) noexcept NONBLOCKING { x.reset(); }

// ---------------------------------------------------------------- what goes in
// Every product by itself, whatever the compiler was told: this is the input, and only the header is on trial
double times(double a, double b) { volatile double r = a * b; return r; }
double over(double a, double b) { volatile double r = a / b; return r; }

Sound input(int rate) {
  const int n = rate / 2, every = rate / 50, later = rate / 200;
  const int one = static_cast<int>(times(n, 0.2)), two = static_cast<int>(times(n, 0.5)), three = static_cast<int>(times(n, 0.7));
  Sound s{ List(static_cast<std::size_t>(n)), List(static_cast<std::size_t>(n)) };
  double turned = 0.0;
  std::int64_t seed = 1;
  const auto noise = [&seed] { seed = seed * 16807 % 2147483647; return times(over(static_cast<double>(seed), 2147483647.0), 0.4) - 0.2; };
  for (int i = 0; i < n; ++i) {
    double l = 0.0, r = 0.0;
    if (i < one) {
      if (i % every == 0) l = 1.0;
      if (i % every == later) r = -0.5;
    } else if (i < two) {
      turned += over(440.0 - times(600.0, over(i, rate)), rate);
      if (turned >= 1.0) turned -= 1.0;
      l = times(times(turned, 2.0) - 1.0, 0.6);
      r = 0.3 - times(l, 0.5);
    } else if (i < three) {
      l = noise();
      r = noise();
    }
    s.left[static_cast<std::size_t>(i)] = l;
    s.right[static_cast<std::size_t>(i)] = r;
  }
  return s;
}
template <class P> std::vector<Turn> usual(int n) {
  std::vector<Turn> r;
  for (int i = 0; i < P::knobs; ++i) {
    const bool yes = P::kind[i] == 2;
    r.push_back({ i, static_cast<int>(times(n, 0.3)) + 7 * (i + 1), yes ? 0.0 : P::to[i] });
    r.push_back({ i, static_cast<int>(times(n, 0.6)) + 11 * (i + 1), yes ? 1.0 : P::from[i] + times(P::to[i] - P::from[i], 0.25) });
  }
  return r;
}

// ---------------------------------------------------------------- playing it as a host does
template <class P, class Between> Sound played(P &x, const Sound &in, std::vector<Turn> turns, int block, Between between) {
  std::stable_sort(turns.begin(), turns.end(), [](const Turn &a, const Turn &b) { return a.at < b.at; });
  const int n = static_cast<int>(in.left.size());
  Sound out{ List(in.left.size()), List(in.left.size()) };
  std::size_t k = 0;
  std::int64_t seed = 7;
  for (int from = 0; from < n;) {
    int length = block;
    if (block == ANY) { seed = seed * 16807 % 2147483647; length = static_cast<int>(1 + seed % 700); }
    const int to = std::min(n, from + length);
    while (from < to) {                                              // a turn cuts the block, so it counts from its own sample on
      for (; k < turns.size() && turns[k].at <= from; ++k) go_turn(x, turns[k].knob, turns[k].value);
      const int till = k < turns.size() ? std::min(to, turns[k].at) : to;
      const double *const i[] = { in.left.data() + from, in.right.data() + from };
      double *const o[] = { out.left.data() + from, out.right.data() + from };
      go_play(x, i, o, till - from);
      from = till;
    }
    between(to);
  }
  return out;
}
template <class P> Sound fresh(int rate, const Sound &in, const std::vector<Turn> &turns, int block) {
  P x;
  x.prepare(rate);
  return played(x, in, turns, block, [](int) {});
}

template <class P> Sound snapped(int rate, const Sound &in, const std::vector<Turn> &turns) {      // each knob begins somewhere else: `begins` in render.lua
  P x;
  x.prepare(rate);
  for (int i = 0; i < P::knobs; ++i) go_turn(x, i, P::kind[i] == 2 ? 0.0 : P::from[i] + times(P::to[i] - P::from[i], 0.75));
  go_snap(x);
  return played(x, in, turns, 64, [](int) {});
}

// "" if all is the same to the last bit, or the first sample that isn't
std::string differs(const Sound &a, const Sound &b, std::size_t from = 0, std::size_t to = ~std::size_t(0)) {
  for (std::size_t i = from; i < std::min(to, a.left.size()); ++i)
    for (int side = 0; side < 2; ++side) {
      const double v = (side ? a.right : a.left)[i], w = (side ? b.right : b.left)[i];
      if (std::memcmp(&v, &w, sizeof v) == 0) continue;
      char s[160];
      std::snprintf(s, sizeof s, "sample %zu on the %s: %.17g and %.17g, %.3g apart", i, side ? "right" : "left", v, w, std::fabs(v - w));
      return s;
    }
  return "";
}
void write(const std::string &path, const Sound &s) {                // all these computers have the little end first, as the file has
  List both;
  for (std::size_t i = 0; i < s.left.size(); ++i) { both.push_back(s.left[i]); both.push_back(s.right[i]); }
  std::FILE *f = std::fopen(path.c_str(), "wb");
  if (!f || std::fwrite(both.data(), sizeof(double), both.size(), f) != both.size() || std::fclose(f) != 0) stop(path + " can't be written");
}
Sound read(const std::string &path) {
  std::FILE *f = std::fopen(path.c_str(), "rb");
  if (!f) stop(path + " can't be read");
  Sound s;
  double both[2];
  while (std::fread(both, sizeof(double), 2, f) == 2) { s.left.push_back(both[0]); s.right.push_back(both[1]); }
  std::fclose(f);
  return s;
}

// ---------------------------------------------------------------- the checks
template <class P> void cut(const std::string &name) {               // however it is cut into blocks. And after a reset it begins anew
  std::string wrong;
  for (const int rate : RATES) {
    const Sound in = input(rate);
    const auto turns = usual<P>(static_cast<int>(in.left.size()));
    const Sound want = fresh<P>(rate, in, turns, 64);
    for (const int block : { 1, 511, 512, ANY }) {
      const std::string d = differs(want, fresh<P>(rate, in, turns, block));
      if (wrong.empty() && !d.empty()) wrong = "at " + std::to_string(rate) + " in blocks of 64 and of " + (block ? std::to_string(block) : "any length: ") + ": " + d;
    }
    P x;
    x.prepare(rate);
    const Sound first = played(x, in, {}, 512, [](int) {});
    go_reset(x);
    const std::string d = differs(first, played(x, in, {}, 512, [](int) {}));
    if (wrong.empty() && !d.empty()) wrong = "after a reset, at " + std::to_string(rate) + ": " + d;
  }
  said("cut", name, wrong);
}

// Up to the sample where a knob is turned all is as without that, and in the rest of its block it isn't. `turns` has lines `RATE KNOB SAMPLE VALUE BLOCK
// OTHER STANDS HEARD` that compare.lua picked. OTHER is a knob that stands there from the beginning, or -1. HEARD is 0 if live isn't heard at once either
template <class P> void turn(const std::string &name, const std::string &live, const std::string &made) {
  std::FILE *f = std::fopen((live + "/" + name + ".turns").c_str(), "r");
  if (!f) stop("there is no " + name + ".turns");
  int rate, knob, at, block, other, heard, many = 0;
  double value, stands;
  std::string wrong;
  while (std::fscanf(f, "%d %d %d %lf %d %d %lf %d", &rate, &knob, &at, &value, &block, &other, &stands, &heard) == 8) {
    ++many;
    const Sound in = input(rate);
    std::vector<Turn> turns;
    if (other >= 0) turns.push_back({ other, 0, stands });
    const Sound without = fresh<P>(rate, in, turns, block);
    turns.push_back({ knob, at, value });
    const Sound with = fresh<P>(rate, in, turns, block);
    const std::size_t here = static_cast<std::size_t>(at), end = static_cast<std::size_t>((at / block + 1) * block);
    const std::string before = differs(without, with, 0, here), what = "knob " + std::to_string(knob + 1) + " at " + std::to_string(rate);
    if (wrong.empty() && !before.empty()) wrong = what + " is heard before it is turned, " + before;
    if (wrong.empty() && heard && differs(without, with, here, end).empty()) wrong = what + " isn't heard in the block in which it is turned";
    write(made + "/" + name + "-" + std::to_string(rate) + "-knob" + std::to_string(knob + 1) + ".raw", with);
  }
  std::fclose(f);
  if (wrong.empty() && many != P::knobs * 3) wrong = "there are " + std::to_string(P::knobs) + " knobs at 3 rates, and " + std::to_string(many) + " turns";
  said("turn", name, wrong);
}

template <class P> void memory(const std::string &name) {
  const Sound in = input(48000);
  const std::vector<float> l(in.left.begin(), in.left.end()), r(in.right.begin(), in.right.end());
  std::vector<float> ol(l.size()), other(l.size());
  List dl(l.size()), dr(l.size());
  P x;
  x.prepare(48000);
  asked = 0;
  {
    const Counting counting;
    const float *const i[] = { l.data(), r.data() };
    float *const o[] = { ol.data(), other.data() };
    const double *const di[] = { in.left.data(), in.right.data() };
    double *const d[] = { dl.data(), dr.data() };
    for (int round = 0; round < 3; ++round) {
      go_play(x, i, o, static_cast<int>(l.size()));
      for (int k = 0; k < P::knobs; ++k) go_turn(x, k, round ? P::from[k] : P::to[k]);
      go_snap(x);
      go_play(x, di, d, static_cast<int>(l.size()));
      go_reset(x);
    }
  }
  said("memory", name, asked ? "asked for memory or gave it back " + std::to_string(asked) + " times" : "");
}

// Somebody told the processor that tiny numbers are 0. FZ of the Arm manual, "FPCR"; DAZ and FTZ of Intel's, "MXCSR"
#if defined(__aarch64__)
std::uint64_t processor() { std::uint64_t x; __asm__ __volatile__("mrs %0, fpcr" : "=r"(x) : : "memory"); return x; }
void processor(std::uint64_t x) { __asm__ __volatile__("msr fpcr, %0\n\tisb" : : "r"(x) : "memory"); }
constexpr std::uint64_t TINY_IS_0 = 1u << 24;
#elif defined(_MSC_VER)
std::uint64_t processor() { return _mm_getcsr(); }
void processor(std::uint64_t x) { _mm_setcsr(static_cast<unsigned>(x)); }
constexpr std::uint64_t TINY_IS_0 = 0x8040;
#else
std::uint64_t processor() { std::uint32_t x; __asm__ __volatile__("stmxcsr %0" : "=m"(x) : : "memory"); return x; }
void processor(std::uint64_t x) { const std::uint32_t y = static_cast<std::uint32_t>(x); __asm__ __volatile__("ldmxcsr %0" : : "m"(y) : "memory"); }
constexpr std::uint64_t TINY_IS_0 = 0x8040;
#endif
template <class P> void mode(const std::string &name) {
  std::string wrong;
  const std::uint64_t was = processor(), other = was | TINY_IS_0;
  for (const double loud : { 1.0, 1e-310 }) {                        // the second one is made of numbers that mode takes for 0
    Sound in = input(48000);
    for (double &v : in.left) v = times(v, loud);
    for (double &v : in.right) v = times(v, loud);
    const auto turns = usual<P>(static_cast<int>(in.left.size()));
    const Sound want = fresh<P>(48000, in, turns, 512);
    P x;
    x.prepare(48000);
    bool kept = true;
    processor(other);
    const Sound got = played(x, in, turns, 512, [&](int) { kept = kept && processor() == other; });
    go_reset(x);
    kept = kept && processor() == other;
    processor(was);
    const std::string d = differs(want, got);
    if (wrong.empty() && !d.empty()) wrong = d;
    if (wrong.empty() && !kept) wrong = "the processor's mode isn't as it was before";
  }
  said("mode", name, wrong);
}

// One second at its pace, a thread for each that waits until the next block is due, against one that goes as fast as it can
Sound second() {
  Sound s = input(48000);
  const Sound again = s;
  s.left.insert(s.left.end(), again.left.begin(), again.left.end());
  s.right.insert(s.right.end(), again.right.begin(), again.right.end());
  return s;
}
template <class P> void paced(Sound &out) {
  using Clock = std::chrono::steady_clock;
  const Sound in = second();
  P x;
  x.prepare(48000);
  const auto begin = Clock::now();
  out = played(x, in, usual<P>(static_cast<int>(in.left.size())), 512, [&](int at) {
    std::this_thread::sleep_until(begin + std::chrono::microseconds(static_cast<std::int64_t>(at) * 1000000 / 48000)); });
}
template <class P> void bounced(const std::string &name, const Sound &at_its_pace) {
  const Sound in = second();
  said("pace", name, differs(at_its_pace, fresh<P>(48000, in, usual<P>(static_cast<int>(in.left.size())), 4096)));
}

double bits(const Sound &s) {                                        // see render.lua
  std::uint64_t h = 1;
  const auto add = [&h](double v) { h = (h * 16807 + static_cast<std::uint64_t>(v)) % 2147483647; };
  for (std::size_t i = 0; i < s.left.size(); ++i)
    for (const double v : { s.left[i], s.right[i] }) {
      double high = 0.0, low = 0.0, power = 0.0;
      if (v != 0.0) {
        int e;
        const double upper = (std::frexp(std::fabs(v), &e) * 2.0 - 1.0) * 67108864.0;
        high = std::floor(upper);
        low = (upper - high) * 67108864.0;
        power = e - 1 + 1100 + (v < 0.0 ? 4000 : 0);
      }
      add(high); add(low); add(power);
    }
  return static_cast<double>(h);
}
template <class P> void listed(const std::string &name, const std::string &list) {
  std::string wrong;
  for (const int rate : RATES) {
    const Sound in = input(rate);
    const double got = bits(fresh<P>(rate, in, usual<P>(static_cast<int>(in.left.size())), 64));
    char line[200];
    std::snprintf(line, sizeof line, "\n%s %d %.0f\n", name.c_str(), rate, got);
    if (wrong.empty() && list.find(line) == std::string::npos) wrong = "the number at " + std::to_string(rate) + " isn't the one in the list";
  }
  said("bits", name, wrong);
}
}  // namespace

int main(int many, char **given) {
  const std::string what = many > 1 ? given[1] : "";
  if (what == "bits" && many == 3) {
    std::FILE *f = std::fopen(given[2], "rb");
    if (!f) stop("there is no list");
    std::string list = "\n";
    for (int c; (c = std::fgetc(f)) != EOF;) if (c != '\r') list += static_cast<char>(c);
    std::fclose(f);
#define X(P, name) listed<P>(name, list); cut<P>(name); mode<P>(name);
    PROGRAMS(X)
#undef X
  } else if (what == "phrase" && many == 4) {
    const Sound in = read(given[2]);
#define X(P, name) write(std::string(given[3]) + "/" + name + "-phrase.raw", fresh<P>(48000, in, {}, 512));
    PROGRAMS(X)
#undef X
  } else if (what == "all" && many >= 4) {
    const std::string live = given[2], made = given[3];
#define X(P, name) \
    for (const int rate : RATES) { \
      const Sound in = input(rate); \
      const auto turns = usual<P>(static_cast<int>(in.left.size())); \
      write(made + "/" + name + "-" + std::to_string(rate) + ".raw", fresh<P>(rate, in, turns, 64)); \
      write(made + "/" + name + "-" + std::to_string(rate) + "-snap.raw", snapped<P>(rate, in, turns)); \
    } \
    cut<P>(name); turn<P>(name, live, made); memory<P>(name); mode<P>(name);
    PROGRAMS(X)
#undef X
#define X(P, name) mode<P>(name);
    EXTRA(X)
#undef X
    if (many > 4) {
      std::vector<std::thread> all;
#define X(P, name) static Sound out_##P; all.emplace_back([] { paced<P>(out_##P); });
      PROGRAMS(X)
#undef X
      for (auto &t : all) t.join();
#define X(P, name) bounced<P>(name, out_##P);
      PROGRAMS(X)
#undef X
    }
  } else stop("play all LIVE MADE [paced], play bits LIST, or play phrase IN MADE");
  return bad ? 1 : 0;
}
