// A small DAW for the tests: it loads what was built, plays through it and turns its knobs. For release.sh and settings.sh.
//   host places PLUGIN                                              each place: its name, least, most and first value, tab between
//   host tail PLUGIN                                                how long it says that it sounds on, in samples
//   host play PLUGIN RATE BLOCK CHANNELS INPUT TURNS OUT [STATE]    BLOCK is a number, or `any`: another length each time, as in render.lua
//   host save PLUGIN TURNS STATE                                    turns, plays one block, and writes the state a DAW would keep
//   host values PLUGIN STATE                                        the values of a new one that got that state
//   host again PLUGIN STATE STATE                                   opens the first one, and writes what a DAW would save then
// PLUGIN is a .clap, .vst3 or .component. Or `alone`: the C++ that Tell made of the sound with nothing around it, turned as SOUND.md says it.
// INPUT is what input.lua writes, doubles. OUT gets floats, side by side. TURNS: `none`, or NAME@SAMPLE=VALUE with commas between, a value as the DAW
// shows it. It counts from the first block on that begins there or later. `reset@SAMPLE` begins the sound again.
// `save@SAMPLE` puts the file TELL_NEXT in the place of TELL_FILE and gives a tuning build the time to see it.
#include "open.h"

#include "tell_made/settings.h"
#include "tell_made/sound.h"

#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <memory>
#include <string>
#include <thread>
#include <vector>

static std::vector<std::uint8_t> read(const char *path) {
  std::vector<std::uint8_t> r;
  std::FILE *f = std::fopen(path, "rb");
  if (!f) stop(std::string("no file ") + path);
  for (int c; (c = std::fgetc(f)) != EOF;) r.push_back(static_cast<std::uint8_t>(c));
  std::fclose(f);
  return r;
}
static void write(const char *path, const void *data, std::size_t size) {
  std::FILE *f = std::fopen(path, "wb");
  if (!f || std::fwrite(data, 1, size, f) != size || std::fclose(f) != 0) stop(std::string("can't write ") + path);
}

struct Player {
  virtual ~Player() = default;
  virtual void prepare(double rate, int most, int channels) = 0;
  virtual void turn(const std::string &name, float shown) = 0;
  virtual void reset() = 0;
  virtual void play(float *const *io, int frames) = 0;
};
struct Alone : Player {
  tell_made::Sound x;
  int channels = 2;
  double at[tell_made::places];
  bool fresh = true;
  Alone() { for (int i = 0; i < tell_made::places; ++i) at[i] = tell_made::first_of[i]; }
  void prepare(double rate, int, int many) override { x.prepare(rate); channels = many; }
  void turn(const std::string &name, float shown) override {
    for (int i = 0; i < tell_made::places; ++i) if (name == tell_made::params[i].label) {
      const int kind = tell_made::kind_of[i];
      at[i] = kind == 1 ? shown / 100.0 : kind == 2 ? shown / 1000.0 : shown;
      if (!fresh) x.turn(tell_made::knob_of[i], at[i]);
      return;
    }
    stop("no knob " + name);
  }
  void reset() override { x.reset(); fresh = true; }
  void play(float *const *io, int frames) override {
    if (fresh) { for (int i = 0; i < tell_made::places; ++i) x.turn(tell_made::knob_of[i], at[i]); x.snap(); }
    fresh = false;
    std::vector<float> other(io[0], io[0] + frames);
    float *both[] = {io[0], channels > 1 ? io[1] : other.data()};
    x.play(both, both, frames);
  }
};

struct Hosted : Player {
  std::unique_ptr<gsdf::host::HostedPlugin> x;
  explicit Hosted(const std::string &path) {
    x = opened(path);
  }
  void prepare(double rate, int most, int channels) override {
    if (!x->prepare(rate, static_cast<std::uint32_t>(most), static_cast<std::uint32_t>(channels))) stop("it takes no " + std::to_string(channels) + " channels");
    if (x->latencySamples() != 0) stop("it says that it is late");
    many = static_cast<std::size_t>(channels);
  }
  void turn(const std::string &name, float shown) override {
    for (int i = 0; i < x->numParameters(); ++i) if (x->parameter(i).name == name) {
      if (!x->setParameterValue(i, shown)) stop("it can't turn " + name);
      return;
    }
    stop("no knob " + name);
  }
  void reset() override { x->reset(); }                              // for a VST3 the SDK's host turns the processing off and on, as a DAW does
  void play(float *const *io, int frames) override {
    gsdf::AudioBlock<float> block(io, many, static_cast<std::size_t>(frames));
    x->process(block);
  }
  void load(const char *path) {
    const auto state = read(path);
    if (!x->loadState(state.data(), state.size())) stop(std::string("it doesn't take ") + path);
  }
  std::size_t many = 2;
};

struct Turn { std::string name; long at; float value; };
static std::vector<Turn> turns_of(const std::string &text) {
  std::vector<Turn> r;
  if (text == "none") return r;
  for (std::size_t from = 0; from < text.size();) {
    std::size_t to = text.find(',', from);
    if (to == std::string::npos) to = text.size();
    const std::string one = text.substr(from, to - from);
    const std::size_t a = one.find('@'), e = one.find('=');
    if (a == std::string::npos) stop("a turn is NAME@SAMPLE=VALUE and not " + one);
    r.push_back({one.substr(0, a), std::atol(one.c_str() + a + 1), e == std::string::npos ? 0.0f : std::strtof(one.c_str() + e + 1, nullptr)});
    from = to + 1;
  }
  return r;
}
static void save_now() {
  const char *from = std::getenv("TELL_NEXT"), *to = std::getenv("TELL_FILE");
  if (!from || !to) stop("save wants TELL_NEXT and TELL_FILE");
  const auto text = read(from);
  write(to, text.data(), text.size());
  std::this_thread::sleep_for(std::chrono::milliseconds(800));       // tune.sh has the time it takes: less than a second, and about 200 ms
}
static constexpr int MOST = 700;                                     // the longest that `any` gives, and more than any BLOCK in the tests
static void play(Player &p, double rate, const std::string &block, int channels, const char *input, const std::string &text, const char *out) {
  const auto raw = read(input);
  const double *in = reinterpret_cast<const double *>(raw.data());
  const long n = static_cast<long>(raw.size() / sizeof(double) / 2);
  std::vector<float> side[2], all;
  for (int c = 0; c < 2; ++c) for (long i = 0; i < n; ++i) side[c].push_back(static_cast<float>(in[i * 2 + c]));
  auto turns = turns_of(text);
  const int fixed = std::atoi(block.c_str());
  if (block != "any" && (fixed < 1 || fixed > MOST)) stop("a block of " + block);
  long long seed = 7;                                                // Park and Miller, as in render.lua
  for (long from = 0; from < n;) {
    long length = fixed;
    if (block == "any") { seed = seed * 16807 % 2147483647; length = 1 + seed % MOST; }
    if (length > n - from) length = n - from;
    for (Turn &t : turns) if (t.at >= 0 && t.at <= from) { if (t.name == "reset") p.reset(); else if (t.name == "save") save_now(); else p.turn(t.name, t.value); t.at = -1; }
    float *io[] = {side[0].data() + from, side[1].data() + from};
    p.play(io, static_cast<int>(length));
    from += length;
  }
  for (long i = 0; i < n; ++i) for (int c = 0; c < channels; ++c) all.push_back(side[c][static_cast<std::size_t>(i)]);
  write(out, all.data(), all.size() * sizeof(float));
}

int main(int count, char **arg) {
  const std::string what = count > 2 ? arg[1] : "";
  const std::string plugin = count > 2 ? arg[2] : "";
  if (what == "play" && (count == 9 || count == 10)) {
    std::unique_ptr<Player> p;
    if (plugin == "alone") p = std::make_unique<Alone>();
    else {
      auto hosted = std::make_unique<Hosted>(plugin);
      if (count == 10) hosted->load(arg[9]);
      p = std::move(hosted);
    }
    const int channels = std::atoi(arg[5]);
    p->prepare(std::atof(arg[3]), MOST, channels);
    play(*p, std::atof(arg[3]), arg[4], channels, arg[6], arg[7], arg[8]);
    return 0;
  }
  if (what != "places" && what != "tail" && !(what == "save" && count == 5) && !(what == "values" && count == 4) && !(what == "again" && count == 5)) stop("see the top of host.cpp");
  Hosted p(plugin);
  if (what == "values" || what == "again") p.load(arg[3]);
  p.prepare(48000, MOST, 2);
  if (what == "tail") { std::printf("%u\n", static_cast<unsigned>(p.x->tailSamples())); return 0; }
  if (what == "save") for (const Turn &t : turns_of(arg[3])) p.turn(t.name, t.value);
  std::vector<float> quiet(MOST * 2);
  float *io[] = {quiet.data(), quiet.data() + MOST};
  p.play(io, MOST);
  if (what == "save" || what == "again") {
    std::vector<std::uint8_t> state;
    if (!p.x->saveState(state)) stop("it saves nothing");
    write(arg[4], state.data(), state.size());
    return 0;
  }
  for (int i = 0; i < p.x->numParameters(); ++i) {
    const auto &q = p.x->parameter(i);
    if (what == "places") std::printf("%s\t%.9g\t%.9g\t%.9g\n", q.name.c_str(), q.minValue, q.maxValue, q.defaultValue);
    else std::printf("%s=%.9g\n", q.name.c_str(), static_cast<double>(static_cast<float>(p.x->parameterValue(i))));
  }
  return 0;
}
