// A small finished library around one sound, as a plugin has it: release.sh builds it and looks what can be read in it. HEADER is what `tell sound` made and
// SOUND its struct. Without them it is the same library with no sound in it, to see what is in every one:
// so the names in here aren't words that a message or a program may have.
#if defined(HEADER)
#include HEADER
#else
#include <cmath>
#include <cstdint>
#include <cstring>
#include <memory>
struct Frame {
  static constexpr int knobs = 1;
  static constexpr double start[] = { 0.5 }, from[] = { 0.0 }, to[] = { 1.0 };
  void prepare(double rate) { list = std::make_unique<double[]>(static_cast<std::size_t>(many = static_cast<int>(std::floor(rate)))); }
  void reset() noexcept { std::memset(list.get(), 0, sizeof(double) * static_cast<std::size_t>(many)); }
  void turn(int, double v) noexcept { much = v; }
  void play(const float *const *in, float *const *out, int frames) noexcept {
    for (int c = 0; c < 2; ++c) for (int i = 0; i < frames; ++i) out[c][i] = static_cast<float>(std::sqrt(std::fabs(in[c][i] * much)));
  }
  std::unique_ptr<double[]> list;
  double much = 0.5;
  int many = 0;
};
#define SOUND Frame
#endif
#if defined(_WIN32)
#define API extern "C" __declspec(dllexport)
#else
#define API extern "C" __attribute__((visibility("default")))
#endif
#if defined(WITH_LUA)                                                // planted: this may never be in one
extern "C" { void *luaL_newstate(); void LUA_OPEN; }
API void api_open() { void *L = luaL_newstate(); LUA_CALL; }
#endif

static SOUND x;
API void api_prepare(double rate) { x.prepare(rate); }
API void api_play(const float *const *in, float *const *out, int frames) { x.play(in, out, frames); }
API void api_turn(int i, double v) { x.turn(i, v); }
API void api_reset() { x.reset(); }
API double api_value(int i, int what) { return what == 0 ? SOUND::start[i] : what == 1 ? SOUND::from[i] : what == 2 ? SOUND::to[i] : SOUND::knobs; }
