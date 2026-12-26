// The sound of a tuning build: its Tell file is read again after each save, and all copies of the plugin in this process
// play it at once. For whoever makes the plugin only: it has Lua and paths of this computer in it. A release has none of it.
//   the watcher's thread   one for all copies. Looks at the file, compiles it once, and gives each copy a Lua of its own
//   the main thread        the DAW's: makes copies, prepares them, takes them away, and has the window (window.h)
//   the audio threads      only what has ON_AUDIO, which never waits for the other two
#pragma once
#include "../apps/sound/mac/live.h"

#include <functional>
#include <memory>
#include <string>
#include <utility>
#include <vector>

namespace tell_plugin {
namespace tune {

// name: as it was typed. low: in small letters, how it is compared. kind: `number`, `time` or `yes or no`. start: its
// first number, as the sound has it. line: in the file, or 0
struct Knob { std::string name, low, kind; double start; int line; };

// What make.lua knows when the plugin is built (parts.cpp)
struct Made {
  const char *file, *tell;       // the sound, and the folder of Tell
  const char *const *folders;    // with words made of C++
  int folder_count;
  const char *lua;               // the sound as it was built
  const Knob *knobs;             // and its knobs: what a DAW can turn, in the order of tell_made::knob_of
  int knob_count;
  const LivePart *parts;
  int part_count;
};

enum class Plays { FILE, GOOD, BUILT };  // what is in the file, the last text that was good, or the sound as it was built
struct Taken {                           // a text that became a sound
  std::string lua, whole;
  std::vector<Knob> knobs;
  Plays plays = Plays::FILE;
};
struct Remark { int line = 0; std::string text; int from = 0, to = 0; };  // a line that can be done, but maybe wasn't meant so. from, to: as in News
struct News {                            // what the watcher found. A new one each time something is another
  unsigned long number = 0;
  std::string text;                      // the file, byte for byte. The last one that could be read
  std::string wrong;                     // why it is no sound, or can't be read. Empty: all is well
  int line = 0;                          // of that mistake. 0: it isn't about one
  int from = 0, to = 0;                  // its first and last wrong letter: bytes from 1 in that line of `text`. 0: nobody knows
  std::vector<Remark> remarks;           // about the lines of `text`, from top to bottom. None beside a mistake
  std::shared_ptr<const Taken> sound;    // what is played
};

// ---------------------------------------------------------------- one copy of the plugin
// It takes the place of tell_made::Sound, and is turned, begun and reset at the same samples (sound.h)
class Copy {
public:
  explicit Copy(const char *folder);     // of the plugin's tuning files: GSDF_TUNING_DIR
  ~Copy();                               // nobody plays it any more. The last one ends the watcher
  Copy(const Copy &) = delete;
  Copy &operator=(const Copy &) = delete;

  // ------------------------------ as tell_made::Sound has it
  void prepare(double rate, int most, bool offline);  // while nobody plays it. When it is done the sound is there. most: the longest block
  bool fits(int most) const ON_AUDIO;    // it needn't be prepared again for blocks of that length
  void reset() ON_AUDIO;
  void turn(int knob, double value) ON_AUDIO;
  void snap() ON_AUDIO {}                // live.h does that by itself after `prepare` and `reset`
  void play(const float *const *in, float *const *out, int frames) ON_AUDIO;  // no second side (nullptr): the first goes into both
  void play(const double *const *in, double *const *out, int frames) ON_AUDIO;
  void patient(bool on) ON_AUDIO;        // a bounce may take its time

  // ------------------------------ for the window, on the main thread. None of them waits for a sound that is loaded
  std::shared_ptr<const News> news() const;
  double cost() const;                   // how much of the time there is it takes
  struct Trouble { int line; std::string text; };
  std::vector<Trouble> troubles();       // what went wrong while it plays, since the last save. Line 0: all of it
  // A knob plays what the DAW has for it, and nothing else: that is what a project saves. If the file has another first
  // number than the plugin was built with, the window turns the knob, and until then a new copy plays the old one
  bool is_new() const;                   // no project brought it, and it had no window yet
  void begun();                          // now it had one
  double seen(int knob) const;           // the first number in the file that this copy has settled with
  void settle(int knob, double start);
  struct Typed { std::string text, from; bool there = false; };  // from: the file, when the typing began
  Typed typed() const;                   // what isn't saved yet
  void keep(const Typed &typed);

  // ------------------------------ with the project. bring: gives the text of a name, or an empty one
  std::vector<std::pair<std::string, std::string>> kept() const;
  void bring(const std::function<std::string(const char *)> &of);

  struct Inside;
private:
  std::shared_ptr<Inside> x;
};

// ---------------------------------------------------------------- the file, for the window
const char *file();                              // where it is
const std::string &colors();                     // the names in it that have a color: kit/list.lua
void hurry();                                    // it was saved, all of it: no need to look twice
bool read(const std::string &path, std::string &text);
// In one piece, and with the rights the old one has. Through a link into the file it leads to. Gives what went wrong, or nothing
std::string save(const std::string &path, const std::string &text);
// Next to it under a name that nobody has, like `sound 2.tell`. Gives the name, or nothing
std::string beside(const std::string &path, const std::string &text);
void open_elsewhere(const std::string &path);    // with the program the person has for it

// ---------------------------------------------------------------- the words that fit while somebody types, for the window
// What stands in a row, which rows, in which order, and whether they come by themselves is Tell's answer (tell.look)
struct Row { std::string kind, name, help, example; };  // kind: `tell`, `app`, `own` or `typed`, see typing.lua
struct Rows {
  // FITS: this is Tell's answer, also if `list` is empty. FAILED: something is wrong in Tell or in a words.lua, and what it is
  // stands in FAILURE. RESTING: it took too long, now or since the last save
  enum State { FITS, FAILED, RESTING } state = FITS;
  int from = 0;                          // so many bytes stand before the word that is typed. A row takes its place
  bool comes = false;                    // by itself, or only when somebody asks
  std::vector<Row> list;
};
// Asked on the main thread only, while a copy is there. It has a Lua of its own, runs nothing of the person's program, and none
// of the watcher's locks is held meanwhile. Whatever goes wrong in it, or takes too long: no rows, and `state` says which
constexpr const char *FAILURE = "list failed.txt";  // the last one: why, where in Lua, and in which text. In the plugin's tuning folder
class Words {
public:
  Words();
  ~Words();
  void prepare();                        // loads what `look` needs, so no key waits for that. Quick if it is there already
  void anew();                           // somebody saved: load it again, also if the text is the same
  Rows look(const std::string &text, int at);  // at: the bytes before the caret. In `text` a line ends with \n alone
private:
  struct Inside;
  std::unique_ptr<Inside> x;
};

}  // namespace tune
}  // namespace tell_plugin
extern const tell_plugin::tune::Made tell_made_tune;
