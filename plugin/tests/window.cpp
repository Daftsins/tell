// The window of a tuning build, driven as a person does it: a real window of the Mac gets the keys, and what is seen is drawn into pictures. For window.sh.
//   window PICTURES SHOWN     the folder for them, and a file for the rows of words that were shown, as tests/shown.lua wants it, or `clock`: only how long the words take. The plugin is the example's own source, compiled in here, and its sound the file that build was made from
#include "src/plugin.cpp"

#include <gsdf/gfx/png_write.h>
#include <gsdf/gfx/window_cocoa.h>

#include <chrono>
#include <cstdio>
#include <fstream>
#include <sstream>
#include <sys/stat.h>
#include <thread>
#include <unistd.h>

namespace gfx = gsdf::gfx;
namespace tune = tell_plugin::tune;
using gfx::nsax::sel;
using gfx::nsax::send;
using tell_plugin::window::Both;
using tell_plugin::window::Message;

static int bad = 0;
static void check(const std::string &name, bool ok, const std::string &why = "") {
  std::printf("%s %s%s\n", ok ? "ok  " : "FAIL", name.c_str(), ok || why.empty() ? "" : (": " + why).c_str());
  if (!ok) bad++;
}
static std::string folder, pictures;
static std::string get(const std::string &path) { std::ifstream f(path, std::ios::binary); std::stringstream s; s << f.rdbuf(); return s.str(); }
static void put(const std::string &path, const std::string &text) { std::ofstream(path, std::ios::binary | std::ios::trunc) << text; }
static std::string with(std::string text, const std::string &what, const std::string &instead) {
  const std::size_t at = text.find(what);
  if (at == std::string::npos) { std::printf("FAIL the example has no `%s` any more\n", what.c_str()); std::exit(1); }
  return text.replace(at, what.size(), instead);
}
static id cls(const char *name) { return reinterpret_cast<id>(objc_getClass(name)); }
static id str(const std::string &s) { return gfx::nsax::string(s.c_str()); }
static double now() { return std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
static int passed_on = 0;                                            // keys that nobody in the plugin wanted: the DAW gets them
static id stage() {                                                  // what the plugin stands in, in a DAW
  static const Class of = [] {
    const Class c = objc_allocateClassPair(reinterpret_cast<Class>(objc_getClass("NSView")), "TellTestStage", 0);
    class_addMethod(c, sel("keyDown:"), reinterpret_cast<IMP>(+[](id, SEL, id) { ++passed_on; }), "v@:@");
    objc_registerClassPair(c);
    return c;
  }();
  return send<id>(send<id>(reinterpret_cast<id>(of), sel("alloc")), sel("init"));
}
constexpr unsigned long CONTROL = 1ul << 18, OPTION = 1ul << 19;

// ---------------------------------------------------------------- a DAW with one plugin
struct Daw {
  GsdfDsp dsp;
  float values[GSDF_NUM_PARAMS];
  std::vector<std::string> did;                                      // what the window asked of it
  gfx::EditorHost host;
  std::unique_ptr<gfx::AudioProcessorEditor> editor;
  id window = nullptr;
  std::unique_ptr<gfx::NativeWindowCocoa> peer;
  float side[2][256];
  gsdf::MidiBuffer midi;
  bool offline = false;
  std::function<std::unique_ptr<gfx::AudioProcessorEditor>()> wide;    // another face than the plugin's own

  explicit Daw(double rate = 48000) {
    for (int i = 0; i < GSDF_NUM_PARAMS; ++i) values[i] = tell_made::params[i].defaultValue;
    host.getParameter = [this](int i) { return values[i]; };
    host.setParameter = [this](int i, float v) { values[i] = v; did.push_back(std::string(tell_made::params[i].id) + "=" + std::to_string(static_cast<int>(v))); };
    host.beginGesture = [this](int) { did.push_back("begin"); };
    host.endGesture = [this](int) { did.push_back("end"); };
    gsdf::ProcessSpec spec;
    spec.sampleRate = rate;
    spec.maximumBlockSize = 256;
    dsp.prepare(spec);
  }
  ~Daw() { shut(); }
  void play() {
    for (auto &s : side) for (float &v : s) v = 0.25f;
    float *io[] = {side[0], side[1]};
    gsdf::AudioBlock<float> all(io, 2, 256);
    // as the SDK's wrapper hands it over (clap_wrapper.h), with nothing but the sound in it
    gsdf::AudioBlock<float> none(nullptr, 0, 0);
    gsdf::ProcessContext ctx{all, nullptr, 0, none, midi, midi};
    ctx.offline = offline;
    dsp.process(ctx, values);
  }
  void open(int width = GSDF_UI_WIDTH, int height = GSDF_UI_HEIGHT) {
    editor = wide ? wide() : dsp.createEditor(host);
    editor->setBounds({0.0f, 0.0f, static_cast<float>(width), static_cast<float>(height)});
    const gfx::nsax::AxRect at{{60.0, 60.0}, {static_cast<double>(width), static_cast<double>(height)}};
    window = reinterpret_cast<id (*)(id, SEL, gfx::nsax::AxRect, unsigned long, unsigned long, BOOL)>(objc_msgSend)(
        send<id>(cls("NSWindow"), sel("alloc")), sel("initWithContentRect:styleMask:backing:defer:"), at, 3ul, 2ul, NO);
    send<void>(window, sel("setReleasedWhenClosed:"), static_cast<BOOL>(NO));
    const id on = stage();
    send<void>(window, sel("setContentView:"), on);
    send<void>(on, sel("release"));
    peer = std::make_unique<gfx::NativeWindowCocoa>();
    if (!peer->open(send<id>(window, sel("contentView")), *editor, width, height)) { std::puts("FAIL the window doesn't open"); std::exit(1); }
    send<BOOL>(window, sel("makeFirstResponder:"), static_cast<id>(peer->handle()));
    pass(0.05);
  }
  void shut() {
    if (peer) peer->close();
    peer.reset();
    editor.reset();
    if (window) { send<void>(window, sel("close")); send<void>(window, sel("release")); window = nullptr; }
  }
  tell_plugin::window::Pane &code() { return static_cast<Both &>(*editor).code(); }
  std::string text() { return code().document().getEncodedContent(); }
  void tick() { play(); if (editor) editor->editorTick(0.0); }
  void pass(double seconds) { until([] { return false; }, seconds); }
  template <class fn>
  bool until(fn ok, double most = 3.0) {
    const auto from = std::chrono::steady_clock::now();
    while (!ok()) {
      if (std::chrono::duration<double>(std::chrono::steady_clock::now() - from).count() > most) return false;
      tick();
      send<void>(send<id>(cls("NSRunLoop"), sel("currentRunLoop")), sel("runUntilDate:"), send<id>(cls("NSDate"), sel("dateWithTimeIntervalSinceNow:"), 0.005));
    }
    return true;
  }
  // ------------------------------ a key, as the Mac sends it: first performKeyEquivalent:, and what nobody wants there goes to keyDown:
  // Without command: did the plugin use it?
  bool key(const std::string &letters, bool command = false, unsigned short code_of = 0, unsigned long held = 0) {
    const id e = reinterpret_cast<id (*)(id, SEL, unsigned long, gfx::nsax::AxPoint, unsigned long, double, long, id, id, id, BOOL, unsigned short)>(objc_msgSend)(
        cls("NSEvent"), sel("keyEventWithType:location:modifierFlags:timestamp:windowNumber:context:characters:charactersIgnoringModifiers:isARepeat:keyCode:"), 10ul,
        gfx::nsax::AxPoint{0.0, 0.0}, command ? 1ul << 20 : held, 0.0, send<long>(window, sel("windowNumber")), nullptr, str(letters), str(letters), NO, code_of);
    if (command) return send<BOOL>(window, sel("performKeyEquivalent:"), e) != NO;
    const int before = passed_on;
    send<void>(static_cast<id>(peer->handle()), sel("keyDown:"), e);
    return passed_on == before;
  }
  void type(const std::string &s) { for (char c : s) { if (c == '\n') key("\r", false, 36); else key(std::string(1, c)); } }
  void caret(int line, int index) { peer->router()->setFocus(&code().editor()); code().editor().moveCaretTo(gfx::CodeDocument::Position(code().document(), line, index), false); }
  void end_of(int line) { caret(line, code().document().getLineLength(line)); }
  // ------------------------------ the words that fit
  tell_plugin::window::List &list() { return code().editor().list; }
  bool open_list() { return list().isVisible(); }
  std::string names() { std::string r; if (open_list()) for (const auto &x : list().rows()) r += x.name + " "; return r; }
  std::string top() { return open_list() ? list().rows()[0].name : "no list"; }
  bool tab() { return key("\t", false, 48); }
  bool escape(unsigned long held = 0) { return key("\x1b", false, 53, held); }
  bool down() { return key("\xEF\x9C\x81", false, 125); }
  bool up() { return key("\xEF\x9C\x80", false, 126); }
  void erase() { key("\x7f", false, 51); }
  bool ask() { return key(" ", false, 49, CONTROL); }
  void click(gfx::Component &on, gfx::Point p) {
    p = on.localToRoot(p);
    peer->router()->mouseDown(p);
    tick();                                                          // the window may look between the two
    peer->router()->mouseUp(p);
  }
  gfx::Button *button(const std::string &label) { for (auto *c : code().children()) if (auto *b = dynamic_cast<gfx::Button *>(c)) if (b->label() == label) return b; return nullptr; }
  std::string line() { return code().document().getLine(code().editor().getCaretPos().getLineNumber()); }
  // The text anew, and the caret in a new line below that one, moved in as it is
  void below(const std::string &text, int l, const std::string &typed) {
    code().editor().close_list();
    code().document().replaceAllContent(text);
    end_of(l);
    type("\n" + typed);
  }
  // It is there, all of it can be seen, and the line one types in is free
  void whole(const std::string &name) {
    gfx::Rect c;
    code().editor().caretBounds(&c);
    const gfx::Rect l = list().bounds(), room = code().editor().bounds(), line = code().editor().localAreaToParent(c);
    const bool free = l.y >= line.y + line.h - 0.01f || l.y + l.h <= line.y + 0.01f;
    const bool in = l.x >= room.x && l.y >= room.y - 0.01f && l.x + l.w <= room.x + room.w + 0.01f && l.y + l.h <= room.y + room.h + 0.01f;
    const bool chosen = list().at() >= list().top() && list().at() < list().top() + list().seen();
    check("the list is whole and leaves its line free: " + name, open_list() && free && in && chosen && l.h > 30.0f,
          std::to_string(open_list()) + " " + std::to_string(l.x) + " " + std::to_string(l.y) + " " + std::to_string(l.w) + " " + std::to_string(l.h) + ", the line at " + std::to_string(line.y));
  }
  // ------------------------------ pictures, two dots for each point
  void draw(const std::string &name) {
    tick();
    gfx::Bitmap all(static_cast<int>(editor->bounds().w) * 2, static_cast<int>(editor->bounds().h) * 2);
    gfx::Graphics g(all);
    g.addTransform(gfx::Transform::scaling(2.0f, 2.0f));
    editor->paintTree(g);
    check("picture " + name, gfx::writePng(all, pictures + "/" + name + ".png"));
  }
  std::string messages() {
    std::string r;
    for (const auto &m : code().editor().messages()) r += std::to_string(m->line + 1) + ": " + m->text + "\n";
    return r;
  }
  Message *message(const std::string &part) { for (const auto &m : code().editor().messages()) if (m->text.find(part) != std::string::npos) return m.get(); return nullptr; }
};
static int line_of(const std::string &text, const std::string &part) {
  return static_cast<int>(std::count(text.begin(), text.begin() + static_cast<long>(text.find(part)), '\n')) + 1;
}
static bool is(const std::string &name, const std::string &got, const std::string &wanted) { check(name, got == wanted, "`" + got + "` and not `" + wanted + "`"); return got == wanted; }

// ---------------------------------------------------------------- the words that fit while one types
static std::string in_a_line(const std::string &text, bool last) {   // wire.lua
  std::string r;
  for (char c : text) if (c == '\\') r += "\\\\"; else if (c == '\n') r += "\\n"; else if (c == ' ' && !last) r += "\\s"; else r += c;
  return r;
}
static const std::string LINE = "darker = (comesback - darker) * (follow bright) + soft sound -- so";
static void words(const std::string &FILE, const std::string &START, int last, const std::string &path) {
  Daw one;
  one.open();
  auto &pane = one.code();
  auto &code = pane.editor();
  std::ofstream shown(path, std::ios::binary | std::ios::trunc);
  const auto looks = code.looks;
  std::string asked, all;                                            // the last question, and each name that ever came
  int at = 0;
  bool planted = false;                                              // then something may fail
  int unasked = 0;                                                   // failures, or stops, that nobody planted
  code.looks = [&](const std::string &text, int a) {
    asked = text; at = a;
    auto r = looks(text, a);
    if (!planted && r.state != tune::Rows::FITS) ++unasked;
    return r;
  };
  const auto keep = [&] {                                            // what is in the list now
    if (!one.open_list()) return;
    shown << "at " << at << " " << in_a_line(asked, true) << "\n";
    for (const auto &r : one.list().rows()) {
      shown << "row " << in_a_line(r.kind, false) << " " << in_a_line(r.name, false) << " " << in_a_line(r.help, false) << " " << in_a_line(r.example, true) << "\n";
      all += " " + r.name + " ";
    }
  };
  const auto row = [&] { return one.open_list() ? one.list().rows()[static_cast<std::size_t>(one.list().at())] : tune::Row{}; };
  const int edge = line_of(START, "darker = 0") - 1;

  one.below(START, last, "sound = fo");
  keep();
  is("`fo` brings `follow`", one.names(), "follow ");
  check("with what it does and an example", row().help.find("How much of the way") == 0 && row().example.find("follow 1000") != std::string::npos && row().kind == "app", row().help + " " + row().example);
  one.whole("below, at the end");
  one.tick();
  is("the line at the bottom says the keys", pane.below(), "tab takes it. up and down choose. escape closes.");
  one.draw("list one word");
  check("tab is used", one.tab());
  is("and writes it", one.line(), "  sound = follow");
  check("then the list is closed", !one.open_list());
  one.key("z", true);
  is("one undo takes it back", one.line(), "  sound = fo");
  check("and brings no list", !one.open_list());

  one.below(START, last, "s"); keep();
  one.down(); one.draw("list");
  one.below(START, last, "sound = c"); keep(); one.whole("a value");
  one.below(START, edge, "x = ");
  check("behind `x =` nothing comes by itself", !one.open_list(), one.names());
  one.type("k"); keep();
  is("at the left edge `k` brings `knob`", one.top(), "knob");
  one.whole("a long help");
  one.draw("list long help");
  one.type("nob "); keep();
  check("behind `knob ` it shows how to type a value", row().kind == "typed" && row().name == "0.5", one.names());
  one.draw("list values");
  one.down(); one.tab();
  is("and tab writes that too", one.line(), "x = knob 300ms");
  one.below(START, last, "x = ago ");
  check("ctrl-space is used", one.ask()); keep();
  is("behind `ago ` stands the memory, and no number", one.names(), "tapeloop ");
  one.below(START, last, "x = w"); keep();
  check("a word made of C++ is there with its help", one.names() == "warm " && row().help.find("Rounds off what is loud") == 0, one.names() + row().help);
  one.below(with(START, "memory 1s", "memory \"1s ("), last, "x = com"); keep();
  is("a name of the program, though another line has a mistake", one.names(), "comesback ");

  // on an empty line
  one.below(START, last, "");
  check("a new line brings no list", !one.open_list());
  one.ask(); keep();
  const std::string empty = one.names();
  check("ctrl-space brings all that a line can begin with", empty.find("sound ") != std::string::npos && empty.find("if ") != std::string::npos, empty);
  one.whole("many");
  for (int i = 0; i < 40; ++i) one.down();
  is("down goes to the last one", row().name + " ", empty.substr(empty.rfind(' ', empty.size() - 2) + 1));
  one.whole("many, at the end");
  for (int i = 0; i < 40; ++i) one.up();
  is("up to the first", row().name, one.top());
  check("escape closes it and is used up", one.escape() && !one.open_list());
  check("the second escape isn't used here", !one.escape());
  check("option-escape is used", one.escape(OPTION));
  is("and brings the same", one.names(), empty);
  one.escape();
  gfx::Button *button = one.button("words");
  one.peer->router()->setFocus(nullptr);
  if (button) one.click(*button, {10.0f, 10.0f});
  is("so does the button", one.names(), empty);
  check("and the code has the keys", code.hasKeyboardFocus());
  one.click(*button, {10.0f, 10.0f});
  is("also with the list open", one.names(), empty);
  // more than are seen: where a value goes
  one.below(START, last, "x = ");
  one.ask(); keep();
  const std::size_t rows = one.list().rows().size();
  check("behind `x =` there are more than are seen", rows > static_cast<std::size_t>(one.list().seen()), std::to_string(rows));
  for (int i = 0; i < 80; ++i) one.down();
  one.whole("more than are seen, at the end");
  one.draw("list many");
  one.tick();
  is("the line at the bottom says where one is", pane.below(), std::to_string(rows) + " of " + std::to_string(rows) + ". tab takes it. up and down choose. escape closes.");
  for (int i = 0; i < 80; ++i) one.up();
  // a click takes, the wheel scrolls
  const int line_on_top = code.getFirstLineOnScreen();
  const gfx::Point middle = one.list().localToRoot({100.0f, 60.0f});
  one.peer->router()->mouseWheel(middle, -1.0f);
  check("the wheel scrolls the list and not the code", one.list().top() == 1 && code.getFirstLineOnScreen() == line_on_top && one.open_list(), std::to_string(one.list().top()));
  one.peer->router()->mouseWheel(middle, 1.0f);
  const std::string second = one.list().rows()[1].name;
  one.click(one.list(), {100.0f, one.list().bounds().h - 1.0f - 38.0f * 3.5f});  // rows are 38 high, but for the chosen one: the second of five
  is("a click takes the row under it", one.line(), "  x = " + second);
  check("and gives the keys back", code.hasKeyboardFocus() && !one.open_list());
  for (const char *place : {"x = ", "x = (", "if ", "repeat ", "sound = sound "}) { one.below(START, last, place); one.ask(); keep(); one.tick(); }
  for (const char *place : {"", "x = ", "every "}) { one.below(START, edge, place); one.ask(); keep(); }
  std::string never;
  for (const char *word : {"wait", "print", "split", "when", "random"}) if (all.find(" " + std::string(word) + " ") != std::string::npos) never += word + std::string(" ");
  is("what a sound can't have never comes", never, "");
  one.below(START, last, "x = 5");                                   // in a number no word can stand
  one.ask(); one.tick();
  check("in a number there is no list", !one.open_list(), one.names());
  is("and it says that nothing fits", pane.below(), "No word fits here.");

  // nothing by force
  one.below(START, last, "");
  bool came = false;
  for (char c : LINE) { one.type(std::string(1, c)); keep(); came = came || one.open_list(); }
  check("a whole line typed with the list open is that line", came && one.line() == "  " + LINE, one.line());
  one.below(START, last, "soun");
  check("return makes a new line", one.open_list());
  one.type("\n");
  is("and takes nothing", one.text(), START.substr(0, START.size() - 1) + "\n  soun\n  \n");
  one.tab();
  is("tab with the list closed moves in as before", one.line(), "    ");
  one.below(START, last, "sou"); one.escape(); one.type("n");
  check("escape keeps it away in this word", !one.open_list());
  one.type("d = f");
  is("and not from the next", one.top(), "follow");
  one.type("ol"); one.erase();
  is("and else it stays", one.names(), "follow ");
  one.below(START, last, "x = f"); one.erase();
  check("a deleted letter closes it where nothing comes by itself", !one.open_list(), one.names());
  one.below(START, last, "sound = foxyz"); one.erase(); one.erase(); one.erase();
  check("closed, a deleted letter doesn't bring it", !one.open_list());
  gfx::Clipboard::setText("sound = fo");
  one.below(START, last, ""); one.key("v", true);
  check("nor does a paste", !one.open_list() && one.line() == "  sound = fo", one.line());
  one.below(START, last, "x = ago "); one.ask(); one.type("t");
  is("asked for, it goes on in the word", one.names(), "tapeloop ");

  // it closes
  one.below(START, last, "so");
  one.key("\xEF\x9C\x82", false, 123);                              // left
  check("it closes when the caret goes elsewhere", !one.open_list());
  one.below(START, last, "so"); one.key("s", true);
  check("with a save", !one.open_list());
  put(FILE, START); one.until([&] { return one.text() == START; });
  one.pass(0.3);                                                     // `so` there was a mistake, and it is told no more
  one.below(START, last, "so"); one.peer->router()->setFocus(nullptr); one.tick();
  check("when the code loses the keys", !one.open_list());
  std::string much = START;
  for (int i = 0; i < 60; ++i) much += "  sound *= 1\n";
  one.below(much, last, "so");
  check("(open)", one.open_list());
  one.peer->router()->mouseWheel(code.localToRoot({30.0f, 10.0f}), -1.0f);
  check("and when the code scrolls", !one.open_list());

  // a save while the one before it is still compiled
  put(FILE, START);
  int missed = 0;
  for (int i = 0; i < 20; ++i) {
    code.loadContent(START); one.end_of(last); one.type("\nso"); one.key("s", true);
    std::this_thread::sleep_for(std::chrono::microseconds(500 * i));   // 0 to 10 ms: it takes about 5
    put(FILE, START);
    if (!one.until([&] { return one.dsp.sound.tuned().news()->text == START; }, 1.0)) ++missed;
    one.pass(0.02);
  }
  is("a save while the one before it is compiled isn't missed", std::to_string(missed), "0");

  // hard places
  const int end = static_cast<int>(std::count(much.begin(), much.end(), '\n')) - 1;
  one.below(much, end, "sound = c"); keep(); one.whole("the last line of many");
  one.draw("list above");
  one.whole("the last line, and a picture later");
  one.below(START, last, "");
  code.setComposition({{0x00B4}, 1, 0, 0});
  check("while a letter is composed there is no list", !one.open_list());
  gfx::TextInputSession::insertText(code, "\xC3\xA1", {});
  one.type("b = fo"); keep();
  is("behind a letter made of two keys", one.names(), "follow ");
  one.tab();
  is("the word lands in the right place", one.line(), "  \xC3\xA1" "b = follow");
  one.type("\n\xC3");                                                // half a letter: whatever it is, nothing breaks
  std::string ends;
  for (char c : START) { if (c == '\n') ends += '\r'; ends += c; }
  put(FILE, ends);
  code.loadContent(START); one.tick();
  put(FILE, START);
  one.pass(0.4);
  code.loadContent(ends);
  one.end_of(last); one.type("\nsound = fo"); keep(); one.tab();
  is("Windows line ends", one.text(), ends.substr(0, ends.size() - 2) + "\r\n  sound = follow\r\n");
  code.loadContent(START); one.tick();
  put(FILE, with(START, "* amount", "* amuont"));
  one.until([&] { return one.text() == get(FILE) && one.message("amuont") != nullptr; });
  one.end_of(last - 1); one.type("\nsound = c"); one.tick(); one.tick(); keep();
  check("(a message below)", one.message("amuont") != nullptr, one.messages());
  one.whole("a message between the lines");
  one.below(START, last, "sound = c");
  {
    const float y = one.list().bounds().y;
    std::vector<std::unique_ptr<Message>> say;
    say.push_back(std::make_unique<Message>(1, "a message above the line", false, nullptr));
    say.back()->setFont(pane.font());
    code.say(std::move(say));
    check("a message that comes above moves the list with its line", one.open_list() && one.list().bounds().y > y);
    one.whole("moved");
    code.say({});
  }
  one.draw("list message");
  one.key("z", true); one.key("z", true); one.key("z", true);
  one.until([&] { return !pane.unsaved(); }, 0.2);
  code.loadContent(START); one.tick();
  put(FILE, START);
  one.pass(0.4);
  code.loadContent(START); one.tick();
  one.editor->setBounds({0.0f, 0.0f, static_cast<float>(kDesc.editorLimits.minWidth), static_cast<float>(kDesc.editorLimits.minHeight)});
  for (int l : {0, edge, last}) { one.below(START, l, "x = c"); one.ask(); one.whole("the smallest window, line " + std::to_string(l + 2)); }
  one.below(START, last, "x = s"); one.draw("list smallest");
  one.editor->setBounds({0.0f, 0.0f, static_cast<float>(GSDF_UI_WIDTH), static_cast<float>(GSDF_UI_HEIGHT)});

  // after a save the parts may be others
  const std::string parts = folder + "/../parts/words.lua", PARTS = get(parts);
  put(parts, with(PARTS, "\nend }", "\n  app.word { name = \"plum\", help = \"Is new.\", example = \"sound = plum sound\", takes = { { \"number\", \"number\" } }, gives = \"number\",\n    sound = \"own part\", made_of = \"warm.h Warm\", run = function() end }\nend }"));
  code.loadContent(START);
  one.end_of(0); one.type(" "); one.key("s", true);
  const auto number = one.dsp.sound.tuned().news()->number;
  one.until([&] { return one.dsp.sound.tuned().news()->number != number; });
  one.below(START, last, "x = pl");
  is("a new part has its word after a save", one.names(), "plum ");
  // Something breaks in Lua: it says so, and doesn't say that nothing fits
  const std::string reason = folder + "/tuning/list failed.txt";
  check("nothing had failed before", ::access(reason.c_str(), F_OK) != 0, get(reason));
  const auto with_parts = [&](const std::string &text) {             // and a save, so they are loaded
    put(parts, text);
    code.loadContent(START);
    one.end_of(0); one.type(one.text().size() % 2 ? "  " : " "); one.key("s", true);
    const std::string mine = one.text();
    one.until([&] { return one.dsp.sound.tuned().news()->text == mine; });
    one.tick();
    one.below(START, last, "");
    one.ask(); one.tick();
  };
  const std::string FAILED = "The list has failed, not your sound. Why: tuning/list failed.txt";
  planted = true;
  with_parts("local sort = table.sort\ntable.sort = function(...) if debug.getinfo(2, \"S\").source:find(\"suggest\") then error(\"planted there\") end return sort(...) end\n" + PARTS);
  is("an error while it looks is told", pane.below(), FAILED);
  one.draw("list failed");
  check("its reason can be read, with where it was", get(reason).find("planted there") != std::string::npos && get(reason).find("suggest.lua") != std::string::npos, get(reason));
  one.type("so");
  is("and typing goes on", one.line(), "  so");
  with_parts("error(\"planted at the beginning\")\n" + PARTS);
  is("so is one while it is loaded", pane.below(), FAILED);
  check("and its reason", get(reason).find("planted at the beginning") != std::string::npos, get(reason));
  ::unlink(reason.c_str());
  with_parts(PARTS);
  planted = false;
  check("put right, the list is back after a save", one.open_list(), pane.below());
  put(FILE, START);
  code.loadContent(START); one.tick();
  one.pass(0.4);
  check("and nothing has failed or was stopped unasked", ::access(reason.c_str(), F_OK) != 0 && unasked == 0, std::to_string(unasked) + " " + get(reason));
}

// ---------------------------------------------------------------- just the wrong letter is marked
// The word that looks at its text is this test's own. A sound has no texts, so the programs here are no sounds
static void letters(const std::string &FILE, const std::string &START) {
  const std::string parts = folder + "/../parts/words.lua", PARTS = get(parts);
  put(parts, with(with(PARTS, "kit = 2", "kit = 3"), "\nend }", R"LUA(
  app.word { name = "chime", help = "Rings.", example = 'chime "c e g"', run = function() end, takes = { { "bells", "text", check = function(text)
    for at, bell in text:gmatch("()(%S+)") do
      if not bell:find("^[a-g]$") and bell ~= "\195\169" and bell ~= "\230\151\165" then return "There is no bell `" .. bell .. "`. They go from a to g.", at, at + #bell - 1 end
    end
  end } } }
end })LUA"));
  Daw one;
  one.open();
  auto &pane = one.code();
  auto &code = pane.editor();
  const auto marked = [&](gfx::Rect *r) {                            // how many messages have a mark, and the last one's place
    int n = 0;
    for (const auto &m : code.messages()) if (code.wrong_letters(*m, r)) ++n;
    return n;
  };
  // The red dots in the row of that place, but for the bar at the left: as left, right, top and bottom in points
  const auto red = [&](const gfx::Rect &row, gfx::Rect *r) {
    gfx::Bitmap all(static_cast<int>(one.editor->bounds().w) * 2, static_cast<int>(one.editor->bounds().h) * 2);
    gfx::Graphics g(all);
    g.addTransform(gfx::Transform::scaling(2.0f, 2.0f));
    one.editor->paintTree(g);
    const gfx::Point at = code.localToRoot({0.0f, row.y});
    int left = 1 << 20, right = -1, top = 1 << 20, bottom = -1;
    for (int y = std::max(0, static_cast<int>(at.y * 2.0f)); y < std::min(all.height(), static_cast<int>((at.y + row.h) * 2.0f)); ++y)
      for (int x = static_cast<int>(at.x * 2.0f) + 8; x < all.width(); ++x) {
        const uint8_t *p = all.data() + (static_cast<std::size_t>(y) * static_cast<std::size_t>(all.width()) + static_cast<std::size_t>(x)) * 4;
        if (p[0] != 0xFF || p[1] != 0x45 || p[2] != 0x3A) continue;
        left = std::min(left, x); right = std::max(right, x + 1); top = std::min(top, y); bottom = std::max(bottom, y + 1);
      }
    if (right < 0) return false;
    *r = {static_cast<float>(left) / 2.0f - at.x, static_cast<float>(top) / 2.0f - at.y + row.y, static_cast<float>(right - left) / 2.0f, static_cast<float>(bottom - top) / 2.0f};
    return true;
  };
  const auto show = [](const gfx::Rect &r) { return std::to_string(r.x) + " " + std::to_string(r.y) + " " + std::to_string(r.w) + " " + std::to_string(r.h); };
  // The mark goes from the caret before letter `from` to the one before letter `to`, and so does what is drawn: a dot is half a point
  const auto stands = [&](const std::string &name, int line, int from, int to) {
    gfx::Rect r, a, b, dots;
    one.caret(line, to);
    code.caretBounds(&b);
    const float left_of_b = code.getScrollX();
    one.caret(line, from);
    code.caretBounds(&a);
    b.x += left_of_b - code.getScrollX();
    const bool one_mark = marked(&r) == 1;
    check("the mark is that of the letter: " + name, one_mark && std::fabs(r.x - a.x) < 0.01f && std::fabs(r.y - a.y) < 0.01f && r.h == a.h && std::fabs(r.x + r.w - b.x) < 0.01f && r.w > 1.0f, one.messages() + show(r) + " and the caret " + show(a) + " to " + show(b));
    check("and so is what is drawn", one_mark && red(r, &dots) && std::fabs(dots.x - r.x) <= 0.5f && std::fabs(dots.x + dots.w - r.x - r.w) <= 0.5f && dots.y > r.y + r.h / 2.0f && dots.y + dots.h <= r.y + r.h + 0.01f, show(dots) + " in " + show(r));
  };
  const auto wrong = [&](const std::string &text) {                  // saved elsewhere, and told
    put(FILE, text);
    one.until([&] { return one.dsp.sound.tuned().news()->text == text && one.text() == text; });
    one.tick();
  };
  const auto none = [&](const std::string &name) { gfx::Rect r; check("no mark: " + name, marked(&r) == 0, one.messages() + show(r)); };

  wrong("chime \"c x e\"\n");
  stands("at the left edge", 0, 9, 10);
  one.caret(0, 0);
  one.draw("letter");
  one.editor->setBounds({0.0f, 0.0f, 1500.0f, 900.0f});
  one.draw("letter large");
  one.editor->setBounds({0.0f, 0.0f, static_cast<float>(GSDF_UI_WIDTH), static_cast<float>(GSDF_UI_HEIGHT)});
  one.caret(0, 9);
  code.setComposition({{0x00B4}, 1, 0, 0});
  one.draw("letter composing");
  code.clearComposition();
  wrong("n = 1\nevery 1s\n  chime \"c xyz e\"\n");
  stands("several of them, under a line", 2, 11, 14);
  wrong("chime \"\xC3\xA9 x\"\n");
  stands("behind an e with an accent", 0, 9, 10);
  wrong("chime \"c \xC3\xBC\"\n");
  stands("a letter of two bytes", 0, 9, 10);
  wrong("chime \"\xE6\x97\xA5 x\"\n");
  stands("behind a letter of two columns", 0, 9, 10);
  wrong("every 1s\n\tchime \"c\tx\"\n");
  stands("behind tabs", 1, 10, 11);
  wrong("\xEF\xBB\xBF" "chime \"c x\"\n");
  stands("behind the mark at the very beginning", 0, 9, 10);
  wrong("n = 1\r\nchime \"c x\"\r\n");
  stands("with Windows line ends", 1, 9, 10);
  wrong("chime \"c ex\xCC\x81\"\n");
  stands("with an accent of its own behind it", 0, 9, 12);

  // to the side
  std::string wide = "chime \"";
  for (int i = 0; i < 60; ++i) wide += "c ";
  const int at = static_cast<int>(wide.size());
  wrong(wide + "x " + wide.substr(7) + "\"\n");
  stands("scrolled to the side", 0, at, at + 1);
  check("(it is scrolled)", code.getScrollX() > 0.0f, std::to_string(code.getScrollX()));
  one.draw("letter to the side");
  gfx::Rect r, dots;
  code.scrollToColumn(at + 2);                                       // one more than its own: a letter shows a little of itself in the room before the first column
  check("scrolled away at the left, nothing is drawn over the numbers", marked(&r) == 1 && !red(r, &dots), show(dots));
  code.scrollToColumn(0);
  check("nor at the right", marked(&r) == 1 && !red(r, &dots), show(dots));

  // down, with a message above
  std::string much;
  for (int i = 0; i < 60; ++i) much += "n" + std::to_string(i) + " = 1\n";
  wrong(much + "chime \"c x\"\n" + much);
  stands("scrolled down", 60, 9, 10);
  check("(it is scrolled down)", code.getFirstLineOnScreen() > 0);
  {
    std::vector<std::unique_ptr<Message>> say;
    say.push_back(std::make_unique<Message>(58, "a message above the line", false, nullptr));
    say.push_back(std::make_unique<Message>(60, one.message("no bell")->text, true, nullptr, one.message("no bell")->wrong));
    for (auto &m : say) m->setFont(pane.font());
    code.say(std::move(say));
    stands("below a message", 60, 9, 10);
    check("(and that one has room)", code.messages_below(58) > 0.0f);
    one.draw("letter below a message");
    code.show(60, code.messages_below(60));
    stands("and all of its own message seen", 60, 9, 10);
  }

  // while somebody types
  const std::string LETTER = "n = 1\nchime \"c x\"\nm = 2\n";
  wrong(LETTER);
  one.end_of(2); one.type("5"); one.tick();
  stands("after an edit below", 1, 9, 10);
  code.loadContent(LETTER); one.tick();
  one.caret(0, 0);
  one.type("-- up here\n");
  one.tick();
  stands("after an edit above", 2, 9, 10);
  const std::string before = one.text();
  one.end_of(2); one.type(" ");
  none("its line was changed, before anybody has looked");
  one.tick();
  none("and after it");
  is("nor a message", one.messages(), "");
  one.key("z", true); one.tick();
  check("undone, it is there again, and the text is as it was", marked(&r) == 1 && one.text() == before, one.text());
  one.caret(2, 10); one.erase(); one.type("e");
  one.key("s", true); one.tick();
  none("right, and just saved");
  const std::string mended = one.text();
  one.until([&] { return one.dsp.sound.tuned().news()->text == mended; });
  one.tick();
  none("mended");

  put(folder + "/rings.tell", "chime \"c x\"\n");
  wrong("n = 1\nuse \"rings\"\n");
  check("a wrong letter in a file of `use` is told", one.message("In `rings`, line 1: There is no bell `x`") != nullptr, one.messages());
  none("in a file of `use`");
  wrong("chime \"c\"\nx = darkre\n");
  check("a mistake of Tell's own is told", one.message("darkre") != nullptr, one.messages());
  none("a mistake of Tell's own");
  // the watcher still has the old text, and the window the new one
  wrong(LETTER);
  { std::unique_ptr<Message> old = std::make_unique<Message>(1, "old", true, nullptr, one.message("no bell")->wrong); code.loadContent("n = 1\nchime \"ex\"\n"); check("no mark: the line reads otherwise by now", !code.wrong_letters(*old, &r)); }
  ::unlink((folder + "/rings.tell").c_str());
  put(parts, PARTS);
  code.loadContent(LETTER); one.tick();
  wrong(START);
  none("a right sound");
  is("and nothing is told", one.messages(), "");
}

// How long the DAW waits for the words. In a build of its own: the one that looks at the memory is half as fast
// ---------------------------------------------------------------- a line that can be done, but maybe wasn't meant so
static void remarks(const std::string &FILE, const std::string &START) {
  const std::string SAYS = "`agian` gets a value, but nothing ever uses it. Did you mean `again`?";
  const std::string ODD = with(START, "tapeloop = ", "agian = 2\ntapeloop = ");
  const std::string at = std::to_string(line_of(ODD, "agian")) + ": ";
  put(FILE, START);
  Daw one;
  one.open();
  auto &pane = one.code();
  auto &code = pane.editor();
  one.until([&] { return one.dsp.sound.tuned().news()->text == START; });
  // How many dots of that color there are in that place, but for the numbers at the left
  const auto dots = [&](const gfx::Rect &r, uint32_t color) {
    gfx::Bitmap all(static_cast<int>(one.editor->bounds().w) * 2, static_cast<int>(one.editor->bounds().h) * 2);
    gfx::Graphics g(all);
    g.addTransform(gfx::Transform::scaling(2.0f, 2.0f));
    one.editor->paintTree(g);
    const gfx::Point p = code.localToRoot({r.x, r.y});
    int n = 0;
    for (int y = std::max(0, static_cast<int>(p.y * 2.0f)); y < std::min(all.height(), static_cast<int>((p.y + r.h) * 2.0f)); ++y)
      for (int x = std::max(0, static_cast<int>(p.x * 2.0f)); x < std::min(all.width(), static_cast<int>((p.x + r.w) * 2.0f)); ++x) {
        const uint8_t *d = all.data() + (static_cast<std::size_t>(y) * static_cast<std::size_t>(all.width()) + static_cast<std::size_t>(x)) * 4;
        if ((static_cast<uint32_t>(d[0]) << 16 | static_cast<uint32_t>(d[1]) << 8 | d[2]) == color) ++n;
      }
    return n;
  };
  constexpr uint32_t RED = 0xFF453A, DIM = 0x8B8983;
  const gfx::Rect everything{0.0f, 0.0f, code.bounds().w, code.bounds().h};
  put(FILE, ODD);
  check("a remark is told", one.until([&] { return one.message("agian") != nullptr; }), one.messages());
  is("on its line", one.messages(), at + SAYS + "\n");
  if (Message *m = one.message("agian")) {
    check("it is no mistake, has no button, and is read as a remark", !m->mistake && !m->has_button && m->accessibleInfo().name == "remark: " + SAYS, m->accessibleInfo().name);
    gfx::Rect r;
    const bool known = code.wrong_letters(*m, &r);
    const gfx::Rect under{r.x, r.y + r.h - 1.0f, r.w, 1.0f};
    check("with a thin gray line under its letters, two dots high, and half a dot may be missing at each end", known && std::abs(dots(under, DIM) - static_cast<int>(r.w * 4.0f)) <= 4, std::to_string(dots(under, DIM)) + " dots in " + std::to_string(r.w) + " points");
  }
  is("and nothing red", std::to_string(dots(everything, RED)), "0");
  one.pass(0.2);
  check("the new sound is played, and the status says what it takes", one.dsp.sound.tuned().news()->sound->plays == tune::Plays::FILE && one.side[0][255] != 0.0f && pane.below().find("It takes ") == 0, pane.below());
  one.draw("remark");
  one.caret(0, 0);
  one.type("-- up here\n");
  one.tick();
  is("it goes along with its line", one.messages(), std::to_string(line_of(ODD, "agian") + 1) + ": " + SAYS + "\n");
  code.loadContent(ODD); one.tick();

  // a mistake goes before it, and what goes wrong while it plays too
  put(FILE, with(ODD, "darker * amount", "darkre * amount"));
  check("(a mistake)", one.until([&] { return one.message("darkre") != nullptr; }), one.messages());
  check("beside a mistake there is none: the lines aren't played", one.message("agian") == nullptr, one.messages());
  put(FILE, ODD);
  check("mended, it is there again", one.until([&] { return one.message("agian") != nullptr && one.message("darkre") == nullptr; }), one.messages());
  check("a red one is seen as red", [&] { std::vector<std::unique_ptr<Message>> say; say.push_back(std::make_unique<Message>(0, "wrong", true, nullptr)); say.back()->setFont(pane.font()); code.say(std::move(say)); return dots(everything, RED) > 0; }());

  // a word about a knob on the same line: both stand there
  const std::string KNOB = with(START, "tapeloop = ", "agian = knob 5 0 10\ntapeloop = ");
  put(FILE, KNOB);
  one.until([&] { return one.message("is new") != nullptr; });
  is("with a word about its knob", one.messages(), at + SAYS + "\n" + at + "`agian` is new. Your DAW can turn it once the plugin is built again.\n");
  const auto &all = code.messages();
  check("one below the other", all.size() == 2 && all[1]->bounds().y >= all[0]->bounds().y + all[0]->bounds().h, one.messages());
  one.draw("remark and knob");

  // it scrolls nothing, also for who has just saved here
  std::string much = ODD;
  for (int i = 0; i < 60; ++i) much += "  sound *= 1\n";
  put(FILE, much);
  one.until([&] { return one.text() == much; });
  one.end_of(line_of(much, "sound *= 1") + 55);
  one.type("  --");
  one.tick();
  const int top = code.getFirstLineOnScreen();
  one.key("s", true);
  const std::string saved = one.text();
  one.until([&] { return one.dsp.sound.tuned().news()->text == saved; });
  one.pass(0.1);
  check("it doesn't move what one reads", top > 0 && code.getFirstLineOnScreen() == top && one.message("agian") != nullptr, std::to_string(top) + " and " + std::to_string(code.getFirstLineOnScreen()));
  put(FILE, START);
  check("gone with its line", one.until([&] { return one.text() == START && one.messages().empty(); }), one.messages());
}

static void clock_words(const std::string &FILE, const std::string &START, int last) {
  constexpr double PICTURE = 16.0;                                   // ms: 60 in a second
  Daw one;
  one.open();
  auto &code = one.code().editor();
  const auto looks = code.looks;
  int asks = 0;
  double slowest = 0;
  code.looks = [&](const std::string &text, int a) {
    const double from = now();
    auto r = looks(text, a);
    slowest = std::max(slowest, now() - from);
    ++asks;
    return r;
  };
  const auto quick = [&](const std::string &where) {
    std::printf("     %s: %d asks, the slowest %.1f ms\n", where.c_str(), asks, slowest);
    check("each is there before the next picture: " + where, asks > 0 && slowest < PICTURE, std::to_string(slowest));
    asks = 0; slowest = 0;
  };
  one.caret(0, 0);
  double from = now();
  one.editor->editorTick(0.0);                                       // now the code has the keys, and what the words need is loaded
  std::printf("     loaded in %.1f ms, before the first key\n", now() - from);
  one.below(START, last, ""); one.type(LINE); quick("the example");
  std::string longer = START;
  for (int i = 0; std::count(longer.begin(), longer.end(), '\n') < 200; ++i) longer += "  value" + std::to_string(i) + " = (soft sound * " + std::to_string(i) + ") + darker\n";
  one.below(longer, 199, ""); one.type(LINE); quick("a sound of 200 lines");
  code.loadContent(START); one.end_of(0); one.type(" ");
  const auto number = one.dsp.sound.tuned().news()->number;
  one.key("s", true);
  one.until([&] { return one.dsp.sound.tuned().news()->number != number; });
  from = now();
  one.editor->editorTick(0.0);
  std::printf("     loaded again after a save in %.1f ms\n", now() - from);
  asks = 0; slowest = 0;
  one.below(START, last, LINE); quick("after a save");
  // One that takes far too long: many lines, and mistakes for which the names are looked through again
  std::string bad_one = START;
  for (int i = 0; i < 20000; ++i) bad_one += i % 30 ? "  value" + std::to_string(i) + " = sound + darker * 2\n" : std::string("  els\n    sound = 1\n");
  one.below(bad_one, last, "");
  slowest = 0;
  one.type("s");
  const double once = slowest;
  slowest = 0;
  one.type("oun");
  std::printf("     where it takes too long: %.0f ms once, and %.1f at most for the letters after it\n", once, slowest);
  check("what takes too long is given up, and typing goes on", once >= 100.0 && once < 150.0 && slowest < 1.0 && one.line() == "  soun" && !one.open_list(), one.names());  // LONGEST in tune.cpp, and half of it for a machine that is busy
  one.ask(); one.tick();
  check("nothing has failed there", ::access((folder + "/tuning/list failed.txt").c_str(), F_OK) != 0);
  is("who asks then is told why there is none", one.code().below(), "Looking for words took too long. They come again after a save.");
  put(FILE, START);
}

int main(int count, char **arg) {
  if (count != 3) return 1;
  std::setvbuf(stdout, nullptr, _IONBF, 0);
  pictures = arg[1];
  const std::string FILE = tune::file(), START = get(FILE);
  folder = FILE.substr(0, FILE.find_last_of('/'));
  send<BOOL>(send<id>(cls("NSApplication"), sel("sharedApplication")), sel("setActivationPolicy:"), 1l);  // no picture in the Dock, and nobody's window loses the keys
  *gfx::Clipboard::setter() = nullptr;                               // the text to paste is this test's own, never this Mac's
  *gfx::Clipboard::getter() = nullptr;
  const int last = line_of(START, "sound += darker") - 1;            // from 0 on
  if (std::string(arg[2]) == "clock") { clock_words(FILE, START, last); return bad ? 1 : 0; }

  {
    Daw one;
    one.open();
    auto &code = one.code();
    is("the window shows the file", one.text(), START);
    one.pass(0.2);
    check("and what the sound costs", code.below().find("It takes ") == 0, code.below());
    one.draw("usual");
    one.editor->setBounds({0.0f, 0.0f, static_cast<float>(kDesc.editorLimits.minWidth), static_cast<float>(kDesc.editorLimits.minHeight)});
    one.draw("smallest");
    one.editor->setBounds({0.0f, 0.0f, 1500.0f, 900.0f});
    one.draw("large");
    one.editor->setBounds({0.0f, 0.0f, static_cast<float>(GSDF_UI_WIDTH), static_cast<float>(GSDF_UI_HEIGHT)});

    // the bar between them
    const float was = code.bounds().x;
    auto *router = one.peer->router();
    router->mouseDown({was - 3.0f, 200.0f});
    router->mouseMove({was - 103.0f, 200.0f});
    router->mouseUp({was - 103.0f, 200.0f});
    check("the bar is pulled", std::fabs(code.bounds().x - (was - 100.0f)) < 1.0f, std::to_string(code.bounds().x));
    router->mouseDown({was - 103.0f, 200.0f});
    router->mouseMove({was - 3.0f, 200.0f});
    router->mouseUp({was - 3.0f, 200.0f});

    // typing
    router->mouseDown({code.bounds().x + 200.0f, code.bounds().y + 150.0f});
    router->mouseUp({code.bounds().x + 200.0f, code.bounds().y + 150.0f});
    check("a click gives the code the keys", code.editor().hasKeyboardFocus());
    one.end_of(last);
    one.type("\nsound *= 1");
    is("letters, space and return, moved in as the line above", one.text(), with(START, "sound += darker * amount", "sound += darker * amount\n  sound *= 1"));
    check("it isn't saved yet", code.unsaved() && get(FILE) == START);
    gfx::Clipboard::setText("  --\tpasted");
    check("cmd-V is used here", one.key("v", true));
    check("cmd-S is used here", one.key("s", true));
    is("and the file has it, a tab as two spaces", get(FILE), with(START, "sound += darker * amount", "sound += darker * amount\n  sound *= 1  --  pasted"));
    check("it is saved", !code.unsaved());
    one.pass(0.4);
    is("no message", one.messages(), "");
    check("cmd-K isn't: the DAW may have it", !one.key("k", true));

    // a letter that needs two keys
    one.caret(last + 1, 2);
    code.editor().setComposition({{0x00B4}, 1, 0, 0});
    one.draw("composing");
    gfx::TextInputSession::insertText(code.editor(), "\xC3\xA1", {});
    check("a letter made of two keys", one.text().find("  \xC3\xA1sound *= 1") != std::string::npos && !code.editor().composition().isActive());
    one.key("z", true);
    check("and undone", one.text() == get(FILE), one.text());

    // a mistake
    one.end_of(last);
    one.type(" * darkre");
    one.key("s", true);
    check("a mistake is told", one.until([&] { return one.message("darkre") != nullptr; }), code.below());
    is("on its line", one.messages(), std::to_string(last + 1) + ": There is no `darkre` here. Did you mean `darker`?\n");
    if (Message *m = one.message("darkre")) {
      gfx::Rect caret;
      code.editor().caretBounds(&caret);                             // it is at the end of that line
      check("right below it", m->mistake && std::fabs(m->bounds().y - (caret.y + caret.h) - 5.0f) < 1.0f, std::to_string(m->bounds().y));
      one.end_of(last + 1);
      gfx::Rect next;
      code.editor().caretBounds(&next);
      check("and the next line below that", next.y >= m->bounds().y + m->bounds().h, std::to_string(next.y));
      const gfx::Point p = code.editor().localToRoot({next.x, next.y + 5.0f});
      one.caret(0, 0);
      router->mouseDown(p); router->mouseUp(p);
      check("a click there means that line", code.editor().getCaretPos().getLineNumber() == last + 1, std::to_string(code.editor().getCaretPos().getLineNumber()));
    }
    is("what goes on", code.below(), "The last good sound goes on.");
    one.draw("mistake");
    one.caret(0, 0);
    one.type("-- up here\n");
    one.tick();
    is("the message goes along with its line", one.messages(), std::to_string(last + 2) + ": There is no `darkre` here. Did you mean `darker`?\n");
    one.key("z", true); one.key("z", true);
    one.until([&] { return code.document().getLine(0).find("up here") == std::string::npos; }, 0.1);
    one.end_of(last);
    for (int i = 0; i < 9; ++i) one.key("\x7f", false, 51);          // delete
    one.tick();
    is("a message goes when its line is changed", one.messages(), "");
    one.key("s", true);
    check("put right", one.until([&] { return code.below().find("It takes ") == 0; }), code.below());

    // it scrolls to a mistake only for who has just saved here
    std::string much = START;
    for (int i = 0; i < 60; ++i) much += "  sound *= 1\n";
    put(FILE, much + "  sound = darkre\n");
    check("a mistake saved elsewhere", one.until([&] { return one.message("darkre") != nullptr; }));
    check("doesn't move what one reads", code.editor().getFirstLineOnScreen() == 0);
    one.key("s", true);
    one.until([&] { return code.editor().getFirstLineOnScreen() > 0; }, 1.0);
    const Message *m = one.message("darkre");
    check("saved here it does, message and all", m && m->bounds().y > 0.0f && m->bounds().y + m->bounds().h <= code.editor().bounds().h, m ? std::to_string(m->bounds().y) : "no message");
    one.draw("scrolled");

    // the file is the master
    one.caret(3, 4);
    put(FILE, START);
    check("saved elsewhere: the window shows it", one.until([&] { return one.text() == START; }));
    check("and the caret stays where it was", code.editor().getCaretPos().getLineNumber() == 3 && code.editor().getCaretPos().getIndexInLine() == 4);
    one.end_of(0);
    one.type(" mine");
    put(FILE, START + "-- theirs\n");
    check("both changed it: the window shows the other one", one.until([&] { return one.text() == START + "-- theirs\n"; }));
    is("what was typed is beside it", get(folder + "/sound 2.tell"), with(START, "each time.", "each time. mine"));
    is("and it says so", code.told(), "`sound.tell` was saved somewhere else too. What you had here is now `sound 2.tell`.");
    one.draw("both");
    one.end_of(0);
    one.type(" again");
    put(FILE, START + "-- theirs again\n");
    one.key("s", true);                                              // before anybody has looked
    is("cmd-S right after somebody else's save writes nothing over", get(FILE), START + "-- theirs again\n");
    is("and nothing is lost", get(folder + "/sound 3.tell"), with(START, "each time.", "each time. again") + "-- theirs\n");

    // saved, and saved again before the first one was compiled: the window doesn't go back to the first
    one.until([&] { return one.text() == START + "-- theirs again\n"; });
    const auto &tuned = one.dsp.sound.tuned();
    const std::string FIRST = START + "-- first\n";
    put(FILE, FIRST);
    for (int i = 0; i < 3000 && tuned.news()->text != FIRST; ++i) std::this_thread::sleep_for(std::chrono::milliseconds(1));      // and the window hasn't looked yet
    one.key("s", true);                                              // it takes the first one
    one.end_of(0);
    one.type(" second");
    one.key("s", true);
    const bool old_news = tuned.news()->text == FIRST;                // before it can be compiled
    one.editor->editorTick(0.0);
    one.type(" third");
    is("two saves in a row: what is typed stays", one.text(), with(FIRST, "each time.", "each time. second third"));
    check("although the watcher still had the first one", old_news);
    one.pass(0.5);
    is("also when it has the second", one.text(), with(FIRST, "each time.", "each time. second third"));
    check("and nothing was put beside it", ::access((folder + "/sound 4.tell").c_str(), F_OK) != 0);
    one.key("s", true);

    // as it was but for the text: line ends, rights, a link, and no half of a file
    std::string ends;
    for (char c : START) { if (c == '\n') ends += '\r'; ends += c; }
    put(folder + "/real.tell", ends);
    ::chmod((folder + "/real.tell").c_str(), 0640);
    ::unlink(FILE.c_str());
    check("a link", ::symlink("real.tell", FILE.c_str()) == 0);
    one.until([&] { return one.text() == ends; });
    one.end_of(0);
    one.type("\n-- more");
    one.key("s", true);
    struct stat s;
    is("a save keeps the line ends", get(folder + "/real.tell"), with(ends, "each time.\r\n", "each time.\r\n-- more\r\n"));
    check("and the rights", ::stat((folder + "/real.tell").c_str(), &s) == 0 && (s.st_mode & 0777) == 0640);
    check("and the link", ::lstat(FILE.c_str(), &s) == 0 && S_ISLNK(s.st_mode));
    ::chmod((folder + "/real.tell").c_str(), 0440);
    one.type(" and more");
    one.key("s", true);
    check("one that may not be changed isn't, and the text stays here", code.unsaved() && code.told().find("can't be saved") != std::string::npos && get(FILE).find("and more") == std::string::npos, code.told());
    one.key("z", true);
    ::unlink(FILE.c_str());
    put(FILE, START);
    one.until([&] { return one.text() == START && !code.unsaved(); });
    put(FILE, START + "-- caf\xE9\n");
    one.until([&] { return code.editor().isReadOnly(); });
    check("a file with other letters can only be read", code.editor().isReadOnly() && code.told().find("UTF-8") != std::string::npos);
    one.key("s", true);
    is("and cmd-S writes nothing over it", get(FILE), START + "-- caf\xE9\n");
    check("but says why", code.told().find("UTF-8") != std::string::npos, code.told());
    code.document().setMaximumSize(static_cast<int>(START.size()) + 4);
    put(FILE, START + "-- much longer\n");
    one.until([&] { return code.told().find("too long") != std::string::npos; });
    one.key("s", true);
    is("nor over one that is too long for the editor", get(FILE), START + "-- much longer\n");
    check("which it says too", code.told().find("too long") != std::string::npos, code.told());
    code.document().setMaximumSize(gfx::CodeDocument::kDefaultMaximumSize);
    put(FILE, START);
    one.until([&] { return one.text() == START; });
    check("and then written again", !code.editor().isReadOnly());

    std::string opened;
    code.opens = [&](const std::string &path) { opened = path; };
    for (auto *c : code.children()) if (auto *b = dynamic_cast<gfx::Button *>(c)) if (b->label() == "open elsewhere") b->onClick();
    is("open elsewhere", opened, FILE);

    // what goes wrong while it plays
    put(FILE, with(START, "sound += darker", "darker = 1 / (gap / 1s - gap / 1s)\n  sound += darker"));
    check("what goes wrong while it plays is told on its line", one.until([&] { return one.message("divided by 0") != nullptr; }), one.messages());
    put(FILE, START);
    one.until([&] { return one.messages().empty(); });
    ::unlink(FILE.c_str());
    check("a file that is gone is told", one.until([&] { return code.below() == "There is no sound.tell any more. The last good sound goes on."; }), code.below());
    put(FILE, START);
    one.until([&] { return code.below().find("It takes") == 0; });
  }

  // what isn't saved outlives the window, and goes with the project
  {
    Daw one;
    one.open();
    one.end_of(0);
    one.type(" unsaved");
    one.tick();
    const std::string mine = one.text();
    one.shut();
    one.open();
    check("closed and opened again, it is still there", one.text() == mine && one.code().unsaved());
    gsdf::StateBag bag;
    static_cast<const GsdfDsp &>(one.dsp).saveState(bag);
    one.shut();
    Daw two;
    two.dsp.loadState(bag);
    two.open();
    check("and in a project that is opened", two.text() == mine && two.code().unsaved());
    two.shut();
    put(FILE, START + "-- since then\n");
    Daw three;
    three.dsp.loadState(bag);
    three.open();
    check("the file was saved since: it is beside it", three.text() == START + "-- since then\n" && get(folder + "/sound 4.tell") == mine, three.code().told());
    put(FILE, START);
    three.until([&] { return three.text() == START; });
  }

  // the first number of a knob
  const std::string QUICK = with(START, "knob 300ms", "knob 250ms"), SLOW = with(START, "knob 300ms", "knob 400ms");
  {
    Daw one, other;
    other.values[0] = 500.0f;
    one.open();
    other.open();
    one.play(); other.play();
    put(FILE, QUICK);
    const auto both = [&](auto ok) { return one.until([&] { other.tick(); return ok(); }); };
    check("a knob that stood at the old number turns to the new one", both([&] { return one.values[0] == 250.0f; }), std::to_string(one.values[0]));
    is("as a hand does it, so the DAW can undo it", one.did.size() == 3 ? one.did[0] + " " + one.did[1] + " " + one.did[2] : std::to_string(one.did.size()), "begin gap=250 end");
    check("another one stays, and is told so", both([&] { return other.message("new copies") != nullptr; }));
    is("under its line", other.messages(), std::to_string(line_of(START, "gap = ")) + ": This is for new copies. Here `gap` stands at 500ms.\n");
    other.draw("take it");
    is("and nobody turned it", std::to_string(other.did.size()), "0");
    if (Message *m = other.message("new copies")) m->press();
    other.pass(0.05);
    check("take it", other.values[0] == 250.0f && other.did.size() == 3 && other.messages().empty(), other.messages());
    one.shut();
    put(FILE, SLOW);
    other.until([&] { return other.values[0] == 400.0f; });
    one.pass(0.1);
    is("the one whose window was closed stays", std::to_string(static_cast<int>(one.values[0])), "250");
    one.open();
    one.tick();
    check("and says so when it is opened", one.message("Here `gap` stands at 250ms") != nullptr, one.messages());

    // a new copy, and the plugin was built with another first number. What it plays without a window: same.sh
    Daw fresh;
    fresh.open();
    is("a new copy: its window gives the DAW the number of the file", std::to_string(static_cast<int>(fresh.values[0])), "400");
    is("and nothing is left to say", fresh.messages(), "");
    // one from a project stands where it stood
    Daw old;
    old.dsp.loadState(gsdf::StateBag{});
    old.open();
    old.tick();
    is("one of a project stays", std::to_string(static_cast<int>(old.values[0])), "300");
    check("and says so", old.message("Here `gap` stands at 300ms") != nullptr, old.messages());

    put(FILE, with(with(START, "tapeloop = ", "depth = knob 5 0 10\ntapeloop = "), "darker * amount", "darker * amount * depth"));
    check("a new knob is told", fresh.until([&] { return fresh.message("`depth` is new. Your DAW can turn it once the plugin is built again.") != nullptr; }), fresh.messages());
    fresh.draw("new knob");
    put(FILE, START);
    fresh.until([&] { return fresh.message("depth") == nullptr; });
  }

  // a sound that takes longer than it lasts, and a bounce, which may take its time
  {
    constexpr double FAST = 768000;                                  // no DAW has that rate: the most that Tell lets a sound do is still too much there
    constexpr int FADE = 80;                                         // blocks: more than the 20 ms in which it fades there
    Daw one(FAST);
    one.open();
    const std::string slow = START + "  repeat 500\n    sound *= 1\n";
    put(FILE, slow);
    check("a sound that is too slow says so", one.until([&] { return one.code().below().find("This sound takes longer") == 0; }, 60.0), one.code().below());
    for (int i = 0; i < FADE; ++i) one.play();
    check("and is silent", one.side[0][255] == 0.0f);
    Daw bounce(FAST);
    bounce.offline = true;
    for (int i = 0; i < FADE; ++i) bounce.play();
    check("in a bounce it isn't", bounce.side[0][255] != 0.0f && bounce.dsp.sound.tuned().troubles().empty());
    bounce.offline = false;
    for (int i = 0; i < FADE; ++i) bounce.play();
    check("and after it, it is again", bounce.side[0][255] == 0.0f);
    put(FILE, START);
    check("the next save is heard", one.until([&] { return one.side[0][255] != 0.0f; }, 20.0));
  }

  // a wide face has the code below it
  {
    struct Wide : gfx::AudioProcessorEditor {
      Wide() { setSize(700.0f, 180.0f); }
      void paint(gfx::Graphics &g) override { g.fillAll(gfx::Colour::fromRGB(0x203040)); }
    };
    Daw one;
    one.editor = tell_plugin::with_code(std::make_unique<Wide>(), one.dsp.sound, one.host);
    auto &pane = one.code();
    check("a wide face has the code below it", pane.bounds().y >= 180.0f && pane.bounds().x == 0.0f && pane.bounds().w == 700.0f);
    is("and the window is as large as it says", std::to_string(static_cast<int>(one.editor->bounds().h)), std::to_string(tell_plugin::height_with_code(700, 180)));
    one.draw("wide");
  }
  letters(FILE, START);
  remarks(FILE, START);
  words(FILE, START, last, arg[2]);
  {
    struct Wide : gfx::AudioProcessorEditor { Wide() { setSize(700.0f, 180.0f); } void paint(gfx::Graphics &g) override { g.fillAll(gfx::Colour::fromRGB(0x203040)); } };
    Daw one;
    one.wide = [&] { return tell_plugin::with_code(std::make_unique<Wide>(), one.dsp.sound, one.host); };
    one.open(700, tell_plugin::height_with_code(700, 180));
    one.below(START, last, "sound = s");
    one.whole("a wide face with the code below it");
    one.draw("list wide");
  }

  // colors
  {
    const tell_plugin::window::Tint tint(tune::colors());
    const std::u32string text = U"gap = knob 300ms 20% \"x\"  -- if";
    std::vector<gfx::CodeTokeniser::Token> all;
    tint.tokeniseLine(text.data(), static_cast<int>(text.size()), 0, &all);
    std::string r;
    for (const auto &t : all) r += std::to_string(t.start) + "+" + std::to_string(t.length) + ":" + std::to_string(t.type) + " ";
    is("a line in pieces: a word of the app, numbers, a text, a note", r, "6+4:1 11+5:3 17+3:3 21+3:2 26+5:4 ");
    all.clear();
    const std::u32string own = U"every sample", off = U"  - sound = 1", under = U"    sound = 2", next = U"  if yes";
    tint.tokeniseLine(own.data(), static_cast<int>(own.size()), 0, &all);
    const uint32_t state = tint.tokeniseLine(off.data(), static_cast<int>(off.size()), 0, &all);
    const uint32_t still = tint.tokeniseLine(under.data(), static_cast<int>(under.size()), state, &all);
    const uint32_t over = tint.tokeniseLine(next.data(), static_cast<int>(next.size()), still, &all);
    r.clear();
    for (const auto &t : all) r += std::to_string(t.type) + " ";
    check("Tell's own words, and lines that are turned off with what is under them", r == "0 1 4 4 0 0 " && state == 3 && still == 3 && over == 0, r);
  }
  std::printf("window: %s\n", bad ? "FAILED" : "all ok");
  return bad ? 1 : 0;
}
