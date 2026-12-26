// The Tell code of a sound beside the plugin's own face, while it is tuned:
//   std::unique_ptr<gsdf::gfx::AudioProcessorEditor> createEditor(const gsdf::gfx::EditorHost &host) {
//     return tell_plugin::with_code(std::make_unique<MyFace>(host, ...), sound, host);
//   }
//   #define GSDF_UI_WIDTH tell_plugin::width_with_code(MY_WIDTH, MY_HEIGHT)       and GSDF_UI_HEIGHT, height_with_code
//   d.editorLimits = tell_plugin::limits_with_code(limits, MY_WIDTH, MY_HEIGHT);
// In a release each of them gives back what it got, and nothing else of this is compiled. It comes after tell/sound.h.
// The code stands at the right of the face, or below one that is wide. The file on the disk is the master.
#pragma once
#include "sound.h"

#include <gsdf/gfx/plugin_editor.h>
#include <gsdf/plugin.h>

#include <memory>
#include <utility>

#ifndef TELL_TUNES
namespace tell_plugin {
inline std::unique_ptr<gsdf::gfx::AudioProcessorEditor> with_code(std::unique_ptr<gsdf::gfx::AudioProcessorEditor> face, Sound &,
                                                                  const gsdf::gfx::EditorHost &) { return face; }
constexpr int width_with_code(int width, int) { return width; }
constexpr int height_with_code(int, int height) { return height; }
inline gsdf::EditorConstraints limits_with_code(const gsdf::EditorConstraints &limits, int, int) { return limits; }
}  // namespace tell_plugin
#else

#include <gsdf/gfx/clipboard.h>
#include <gsdf/gfx/code_editor.h>
#include <gsdf/gfx/splitter.h>
#include <gsdf/gfx/system_font.h>
#include <gsdf/gfx/text_input.h>

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <functional>
#include <map>
#include <set>
#include <string>
#include <vector>

namespace tell_plugin {
namespace window {
namespace gfx = gsdf::gfx;

// Sizes in points. All of them chosen 2026-12-24, and looked at in the pictures of tests/window.sh
constexpr int WIDE = 500;                        // a face wider than that has the code below it
constexpr int CODE_WIDTH = 580, CODE_HEIGHT = 440, LEAST_WIDTH = 400, LEAST_HEIGHT = 260;
constexpr float BAR = 7.0f, PAD = 10.0f, ROW = 24.0f, FOOT = 22.0f, AROUND = 5.0f, BUTTON = 60.0f, LETTERS = 12.0f, CODE = 13.0f;
// The list of words has the sizes of Tell's own window: apps/window/mac/Suggest.swift. LONG: the lines of the longest help beside its first one
constexpr float LIST_WIDTH = 380.0f, HELP_FROM = 80.0f, LIST_PAD = 12.0f, UNDER_ROW = 4.0f, MARK = 3.0f;
constexpr int SEEN = 5, LONG = 3;
constexpr float UNDER_LETTER = 2.0f;             // the line under a wrong letter: twice that under letters that are composed. Set by eye, 2026-12-25
constexpr float UNDER_REMARK = 1.0f;             // the one under letters that a remark is about: half as thick, for nothing is wrong. Set by eye, 2026-12-26

// The colors are those of Tell's own window: apps/window/mac/Style.swift. tests/window.sh compares them
struct Look : gfx::LookAndFeel {
  static gfx::Colour bg() { return gfx::Colour::fromRGB(0x000000); }
  static gfx::Colour bone() { return gfx::Colour::fromRGB(0xE8E4DA); }
  static gfx::Colour product() { return gfx::Colour::fromRGB(0x5BC8FF); }
  static gfx::Colour written() { return gfx::Colour::fromRGB(0xA6D977); }
  static gfx::Colour number() { return gfx::Colour::fromRGB(0xF7B45C); }
  static gfx::Colour does() { return gfx::Colour::fromRGB(0xC7A4FF); }
  static gfx::Colour rec() { return gfx::Colour::fromRGB(0xFF453A); }
  static gfx::Colour dim() { return gfx::Colour::fromRGB(0x8B8983); }
  static gfx::Colour line() { return gfx::Colour::fromRGB(0x383734); }
  gfx::Colour background() const override { return bg(); }
  gfx::Colour panel() const override { return bg(); }
  gfx::Colour outline() const override { return line(); }
  gfx::Colour text() const override { return bone(); }
  gfx::Colour dimText() const override { return dim(); }
  gfx::Colour accent() const override { return product(); }
  void drawButton(gfx::Graphics &g, const gfx::Rect &r, const std::string &label, const gfx::Font &font, const gfx::WidgetState &is) override {
    const gfx::Colour ink = !is.enabled ? line() : is.hovered || is.pressed ? product() : bone();
    g.setColour(ink);
    g.drawRect(r, 1.0f);
    font.drawIn(g, label, r, gfx::Justify::Centred);
  }
};

// ---------------------------------------------------------------- the colors of a line, as in apps/window/mac/Tint.swift
class Tint : public gfx::CodeTokeniser {
public:
  enum Kind { WORD, DOES, TEXT, NUMBER, NOTE };
  explicit Tint(const std::string &names) {      // lines like `tell when`, `app knob`, `value red`: kit/list.lua
    for (std::size_t at = 0; at < names.size();) {
      std::size_t end = names.find('\n', at);
      if (end == std::string::npos) end = names.size();
      const std::string one = names.substr(at, end - at);
      const std::size_t space = one.find(' ');
      if (space != std::string::npos) {
        const std::string what = one.substr(0, space);
        if (what == "tell") words.insert(one.substr(space + 1)); else if (what != "unit") theirs.insert(one.substr(space + 1));
      }
      at = end + 1;
    }
  }
  // state: 0, or how far in the line stands that is turned off with a `-`, and 1. What is under it is off too
  uint32_t tokeniseLine(const char32_t *s, int n, uint32_t state, std::vector<Token> *out) const override {
    int i = 0;
    while (i < n && (s[i] == ' ' || s[i] == '\t')) ++i;
    if (i == n) return state;
    const bool note = s[i] == '-' && i + 1 < n && s[i + 1] == '-';
    if (!note && state > 0 && static_cast<uint32_t>(i) < state) state = 0;
    if (!note && state == 0 && s[i] == '-') state = static_cast<uint32_t>(i) + 1;
    if (note || state > 0) { emit(out, i, n, NOTE); return state; }
    while (i < n) {
      const int from = i;
      if (s[i] == '-' && i + 1 < n && s[i + 1] == '-') { emit(out, i, n, NOTE); break; }
      if (s[i] == '"') {
        for (++i; i < n && s[i] != '"';) ++i;
        i = i < n ? i + 1 : n;
        emit(out, from, i, TEXT);
      } else if (digit(s[i])) {                  // with its unit: 300ms, 40%
        while (i < n && (digit(s[i]) || (s[i] == '.' && i + 1 < n && digit(s[i + 1])))) ++i;
        while (i < n && (letter(s[i]) || s[i] == '%')) ++i;
        emit(out, from, i, NUMBER);
      } else if (letter(s[i])) {
        std::string name;
        for (; i < n && (letter(s[i]) || digit(s[i])); ++i) gfx::detail::code::appendUtf8(name, s[i] >= 'A' && s[i] <= 'Z' ? s[i] + 32 : s[i]);
        if (words.count(name)) emit(out, from, i, WORD); else if (theirs.count(name)) emit(out, from, i, DOES);
      } else ++i;
    }
    return state;
  }
  ColourScheme getDefaultColourScheme() const override {
    return {{{"word", Look::product()}, {"does", Look::does()}, {"text", Look::written()}, {"number", Look::number()}, {"note", Look::dim()}}};
  }

private:
  static bool digit(char32_t c) { return c >= '0' && c <= '9'; }
  static bool letter(char32_t c) { return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '_' || c >= 128; }
  std::set<std::string> words, theirs;
};

// ---------------------------------------------------------------- words, with what stands in backticks in a color of its own
struct Said {
  struct Piece { std::string text; float x; int row; bool code; };
  std::vector<Piece> pieces;
  int rows = 0;
  Said() = default;
  // mono: a font for what stands in backticks. Without one it is that of the words
  Said(const gfx::Font &font, const std::string &text, float width, const gfx::Font *mono = nullptr) {
    const auto font_of = [&](bool code) -> const gfx::Font & { return code && mono ? *mono : font; };
    const float space = font.stringWidth("a a") - font.stringWidth("aa");
    std::vector<std::pair<std::string, bool>> word;  // what has to stay together, like `gap`.
    float x = 0.0f;
    const auto put = [&] {
      if (word.empty()) return;
      float wide = 0.0f;
      for (const auto &w : word) wide += font_of(w.second).stringWidth(w.first);
      if (x > 0.0f && x + wide > width) { x = 0.0f; ++rows; }
      for (const auto &w : word) {
        bool first = true;                       // one that is wider than all is cut
        for (const std::string &part : font_of(w.second).wrapText(w.first, std::max(width, 1.0f))) {
          if (!first) { x = 0.0f; ++rows; }
          first = false;
          pieces.push_back({part, x, rows, w.second});
          x += font_of(w.second).stringWidth(part);
        }
      }
      x += space;
      word.clear();
    };
    bool code = false;
    std::string now;
    const auto end = [&] { if (!now.empty()) word.emplace_back(now, code); now.clear(); };
    for (char c : text) {
      if (c == '`') { end(); code = !code; }
      else if (c == ' ' || c == '\n') { end(); put(); if (c == '\n') { x = 0.0f; ++rows; } }
      else now += c;
    }
    end(); put();
    if (!pieces.empty()) ++rows;
  }
  static float row(const gfx::Font &font) { return std::ceil(font.lineHeight()) + 2.0f; }
  float height(const gfx::Font &font) const { return static_cast<float>(rows) * row(font); }
  // The first row alone, and `…` if there is more
  static void draw_short(gfx::Graphics &g, const gfx::Font &font, const std::string &text, float width, float left, float top, gfx::Colour ink, const gfx::Font &mono) {
    Said all(font, text, width, &mono);
    if (all.rows > 1) {
      all = Said(font, text, width - mono.stringWidth("…"), &mono);
      all.pieces.erase(std::remove_if(all.pieces.begin(), all.pieces.end(), [](const Piece &p) { return p.row > 0; }), all.pieces.end());
      if (!all.pieces.empty()) all.pieces.back().text += "…";
    }
    all.draw(g, font, left, top, ink, ink, &mono);
  }
  void draw(gfx::Graphics &g, const gfx::Font &font, float left, float top, gfx::Colour ink, gfx::Colour code, const gfx::Font *mono = nullptr) const {
    for (const Piece &p : pieces) {
      g.setColour(p.code ? code : ink);
      (p.code && mono ? *mono : font).draw(g, p.text, left + p.x, top + static_cast<float>(p.row) * row(font) + font.ascent() + 1.0f);
    }
  }
};

inline std::string cut(const gfx::Font &font, std::string text, float width) {
  if (font.stringWidth(text) <= width) return text;
  while (!text.empty() && font.stringWidth(text + "…") > width) {
    while (text.size() > 1 && (static_cast<unsigned char>(text.back()) & 0xC0) == 0x80) text.pop_back();  // a letter of several bytes
    text.pop_back();
  }
  return text + "…";
}

// ---------------------------------------------------------------- the words that fit, over the code
// It only draws rows, and says which one is taken. It never has the keys: `Code` hands on those that are for it
class List : public gfx::Widget {
public:
  std::function<void()> onTake;
  List() {
    if (const auto face = gfx::monospacedTypeface()) mono = gfx::Font(face, LETTERS);
    setVisible(false);
    setCursor(gfx::MouseCursor::Pointing);
    setAccessibleName("words that fit here");
  }
  void show(std::vector<tune::Row> list, int at) {
    all = std::move(list);
    chosen = std::min(std::max(at, 0), static_cast<int>(all.size()) - 1);
    first = 0;
    setVisible(true);
  }
  // line: the whole line somebody types in. x: where its word begins. room: where the list may stand
  void stand(const gfx::Rect &line, float x, const gfx::Rect &room) {
    line_at = line; from_x = x; inside = room;
    const float below = room.bottom() - line.bottom(), above = line.y - room.y;
    under = below >= static_cast<float>(SEEN) * least() + static_cast<float>(LONG) * row() + 2.0f || below >= above;  // by its greatest height, so it stays on its side
    place();
  }
  void close() { setVisible(false); }
  void choose(int by) { chosen = std::min(std::max(chosen + by, 0), static_cast<int>(all.size()) - 1); place(); }
  const std::vector<tune::Row> &rows() const { return all; }
  int at() const { return chosen; }
  int seen() const { return many; }              // so many rows, from `top` on
  int top() const { return first; }

  void paint(gfx::Graphics &g) override {
    const float w = localBounds().w;
    g.fillAll(Look::bg());
    float y = 1.0f;
    for (int i = first; i < first + many; ++i) {
      const tune::Row &r = all[static_cast<std::size_t>(i)];
      const float x = help_from(r), wide = w - x - LIST_PAD, base = font().ascent() + 1.0f, h = height(i);
      if (i == chosen) { g.setColour(Look::line()); g.fillRect({0.0f, y, w, h}); }
      const std::string name = cut(mono, r.name, x - 2.0f * LIST_PAD);
      g.setColour(color(r));
      mono.draw(g, name, LIST_PAD, y + base);
      // no word but a value, to type another one in its place: like a gap to fill in
      if (r.kind == "typed") g.fillRect({LIST_PAD, y + row(), mono.stringWidth(name), 1.0f});
      if (i == chosen) Said(font(), r.help, wide, &mono).draw(g, font(), x, y, Look::bone(), Look::bone(), &mono);
      else Said::draw_short(g, font(), r.help, wide, x, y, Look::bone(), mono);
      g.setColour(i == chosen ? Look::bone() : Look::dim());  // dim on `line` is hard to read
      mono.draw(g, cut(mono, r.example, wide), x, y + h - UNDER_ROW - row() + base);
      y += h;
    }
    if (many < static_cast<int>(all.size())) {   // where these are among all of them
      const float high = localBounds().h - 2.0f - 2.0f * MARK, one = high / static_cast<float>(all.size());
      g.setColour(Look::dim());
      g.fillRect({w - 1.0f - 2.0f * MARK, 1.0f + MARK + one * static_cast<float>(first), MARK, one * static_cast<float>(many)});
    }
    g.setColour(Look::bone());
    g.drawRect(localBounds(), 1.0f);
  }
  void mouseDown(const gfx::MouseEvent &e) override {
    float y = 1.0f;
    for (int i = first; i < first + many; ++i) {
      y += height(i);
      if (e.position.y < y) { chosen = i; if (onTake) onTake(); return; }
    }
  }
  bool mouseWheel(const gfx::MouseEvent &, float delta) override {
    const int last = static_cast<int>(all.size()) - many;
    first = std::min(std::max(first + (delta > 0.0f ? -1 : 1), 0), std::max(last, 0));
    chosen = std::min(std::max(chosen, first), first + many - 1);  // always one that is seen
    place();
    return true;                                 // the code under it stays
  }
  gfx::AccessibleInfo accessibleInfo() const override {
    gfx::AccessibleInfo r = baseInfo(gfx::AccessibleRole::List);
    if (!all.empty()) { const tune::Row &c = all[static_cast<std::size_t>(chosen)]; r.value = c.name + ". " + c.help + " " + c.example; }
    return r;
  }
  static gfx::Colour color(const tune::Row &r) {   // the one it has in the code
    if (r.kind == "tell") return Look::product();
    if (r.kind == "app") return Look::does();
    if (r.kind == "typed") return r.name[0] == '"' ? Look::written() : Look::number();
    return Look::bone();
  }

private:
  float row() const { return Said::row(font()); }
  float least() const { return 2.0f * row() + UNDER_ROW; }
  float wide() const { return std::min(LIST_WIDTH, inside.w); }
  float help_from(const tune::Row &r) const {    // a very long name leaves the help half of the row
    return std::min(std::max(HELP_FROM, mono.stringWidth(r.name) + 2.0f * LIST_PAD), std::round(wide() / 2.0f));
  }
  float height(int i) const {
    if (i != chosen) return least();
    const tune::Row &r = all[static_cast<std::size_t>(i)];
    return static_cast<float>(std::max(1, Said(font(), r.help, wide() - help_from(r) - LIST_PAD, &mono).rows) + 1) * row() + UNDER_ROW;
  }
  // As many whole rows as there is room for, the chosen one among them
  void place() {
    const float most = under ? inside.bottom() - line_at.bottom() : line_at.y - inside.y;
    float high = 0.0f;
    for (many = std::min(SEEN, static_cast<int>(all.size()));; --many) {
      first = std::min(std::max(first, chosen - many + 1), std::min(chosen, static_cast<int>(all.size()) - many));
      high = 2.0f;
      for (int i = first; i < first + many; ++i) high += height(i);
      if (high <= most || many == 1) break;
    }
    high = std::min(high, std::max(most, 0.0f));
    setBounds({std::round(std::max(inside.x, std::min(from_x, inside.right() - wide()))), under ? line_at.bottom() : line_at.y - high, wide(), high});
    repaint();
  }

  gfx::Font mono;
  std::vector<tune::Row> all;
  int chosen = 0, first = 0, many = 0;
  gfx::Rect line_at, inside;
  float from_x = 0.0f;
  bool under = true;
};

// The letters that a mistake or a remark is about: bytes from 1 in a line, as Tell counts them. of: that line as Tell has read it. Where it
// reads otherwise now, nobody knows which letters they are
struct Letters { std::string of; int from = 0, to = 0; };

// What is told about a line, in room made for it below that line. It is no part of the text
class Message : public gfx::Widget {
public:
  Message(int l, std::string t, bool m, std::function<void()> takes, Letters w = {}) : line(l), text(std::move(t)), mistake(m), wrong(std::move(w)), take("take it") {
    setAccessibleName(text);
    if (!takes) return;
    addChild(&take);
    take.onClick = std::move(takes);
    has_button = true;
  }
  float height_for(float width) {
    said = Said(font(), text, room(width));
    return std::max(said.height(font()), has_button ? 20.0f : 0.0f) + 2.0f * AROUND;
  }
  void resized() override { if (has_button) take.setBounds({localBounds().w - BUTTON - AROUND, AROUND, BUTTON, 20.0f}); }
  void paint(gfx::Graphics &g) override {
    g.fillAll(Look::bg());
    g.setColour(mistake ? Look::rec() : Look::dim());
    g.drawRect(localBounds(), 1.0f);
    said.draw(g, font(), 8.0f, AROUND, Look::bone(), Look::product());
  }
  gfx::AccessibleInfo accessibleInfo() const override { return baseInfo(gfx::AccessibleRole::Label); }
  void press() { if (has_button) take.onClick(); }  // for a test

  int line;                                      // in the text as it is now, from 0 on
  const std::string text;
  const bool mistake;
  const Letters wrong;
  bool has_button = false;

private:
  float room(float width) const { return width - 16.0f - (has_button ? BUTTON + AROUND : 0.0f); }
  gfx::Button take;
  Said said;
};

// ---------------------------------------------------------------- the code
// The SDK's editor has no room between two lines. So this one draws it in pieces, each further down by the messages above it,
// and moves what a click means by as much. `up`: so much of that room is scrolled away, once the text itself is at its end
// It is a field one can type into for the Mac too (TextInputTarget): only then cmd-S and cmd-V come here before the DAW's menu,
// and letters that need two keys can be typed
class Code : public gfx::CodeEditorComponent, public gfx::TextInputTarget {
public:
  Code(gfx::CodeDocument &d, gfx::CodeTokeniser *t) : CodeEditorComponent(d, t), doc(d) {
    if (const auto face = gfx::monospacedTypeface()) setFont(gfx::Font(face, CODE));
    setTabSize(2, true);
    Colours c;
    c.background = Look::bg(); c.defaultText = Look::bone(); c.highlight = Look::line();
    c.lineNumberBackground = Look::bg(); c.lineNumberText = Look::dim(); c.caret = Look::product();
    setColours(c);
    setAccessibleName("the sound's code");
    onCaretMoved = [this] { show(getCaretPos().getLineNumber(), 0.0f); };
    list.onTake = [this] { take(); };
  }
  std::function<tune::Rows(const std::string &, int)> looks;  // which words fit: text, and the bytes before the caret
  List list;                                     // of them. The pane has it, on top of everything
  const std::vector<std::unique_ptr<Message>> &messages() const { return all; }
  void say(std::vector<std::unique_ptr<Message>> list) {
    for (auto &m : all) removeChild(m.get());
    all = std::move(list);
    std::stable_sort(all.begin(), all.end(), [](const auto &a, const auto &b) { return a->line < b->line; });
    for (auto &m : all) addChild(m.get());
    arrange();
    repaint();
  }
  // Where the messages are, after whatever may have moved the text
  void arrange() {
    follow_line();
    const float left = gutter(), width = std::max(60.0f, localBounds().w - left - gfx::ScrollBar::kThickness - 4.0f);
    room = 0.0f;
    bool other = up != drawn_up;
    for (auto &m : all) {
      const float h = m->height_for(width);
      const gfx::Rect is = m->bounds(), now{left + 2.0f, bottom_of(m->line) + room - up + AROUND, width - 2.0f, h};
      other = other || is.x != now.x || is.y != now.y || is.w != now.w || is.h != now.h;
      m->setBounds(now);
      room += h + 2.0f * AROUND;
    }
    const float most = most_up();
    if (up > most) { up = most; arrange(); return; }
    drawn_up = up;
    if (other) repaint();                        // it is asked 30 times a second
  }
  // ------------------------------ the words that fit. Nothing is ever old: the answer is there before the next key
  // Shows them, as somebody asked for them
  void words() {
    show(getCaretPos().getLineNumber(), 0.0f);
    ask(true, Before());
  }
  void close_list() { list.close(); nothing = false; }
  bool no_words() const { return nothing; }      // somebody asked, and there is no list. Why: `state`
  tune::Rows::State state() const { return came; }
  void take_keys() {
    for (gfx::MouseRouter *r : gfx::liveRouters()) if (r->rootComponent() == root()) { r->setFocus(this); return; }
  }

  // Scrolls no more than it must, so the line and `more` below it are seen
  void show(int line, float more) {
    const float top = place(line) + below(line), end = top + getLineHeight() + more, high = high_of_text();
    if (end > high) {
      const float by = end - high, with_room = std::min(by, std::max(0.0f, most_up() - up));
      up += with_room;
      if (by > with_room) scrollBy(static_cast<int>(std::ceil((by - with_room) / getLineHeight())));
    } else if (top < 0.0f) {
      const float with_room = std::min(-top, up);
      up -= with_room;
      if (-top > with_room) scrollBy(-static_cast<int>(std::ceil((-top - with_room) / getLineHeight())));
    }
    arrange();
  }
  float messages_below(int line) const {
    float r = 0.0f;
    for (std::size_t i = 0; i < all.size(); ++i) if (all[i]->line == line) r += taken(i);
    return r;
  }
  // Where the wrong letters of a message stand, whole ones in their columns. false: there are none, or their line is another one now
  bool wrong_letters(const Message &m, gfx::Rect *out) const {
    const Letters &w = m.wrong;
    if (w.from < 1 || w.to < w.from || w.to > static_cast<int>(w.of.size()) || m.line < 0 || m.line >= doc.getNumLines()) return false;
    const std::u32string &now = doc.getLineCodePoints(m.line);
    std::string bytes;
    int first = 0, end = 0, i = 0;               // letters: the first one, and the one behind the last
    for (char32_t c : now) {
      if (static_cast<int>(bytes.size()) < w.from) first = i;
      if (static_cast<int>(bytes.size()) < w.to) end = i + 1;
      gfx::detail::code::appendUtf8(bytes, c);
      ++i;
    }
    if (bytes != w.of) return false;
    while (!gfx::detail::code::isStop(now, static_cast<std::size_t>(first))) --first;  // an accent of its own belongs to the letter before it
    while (!gfx::detail::code::isStop(now, static_cast<std::size_t>(end))) ++end;
    const gfx::Rect a = getCharacterBounds(gfx::CodeDocument::Position(doc, m.line, first)), b = getCharacterBounds(gfx::CodeDocument::Position(doc, m.line, end));
    *out = {a.x, a.y + below(m.line), b.x - a.x, a.h};
    return true;
  }
  bool caretBounds(gfx::Rect *out) const override {
    if (!CodeEditorComponent::caretBounds(out)) return false;
    out->y += below(getCaretPos().getLineNumber());
    return true;
  }
  void paint(gfx::Graphics &g) override {
    g.setColour(Look::bg());
    g.fillRect(localBounds());
    float shift = -up, from = 0.0f;
    const auto until = [&](float to) {
      if (to <= from) return;
      gfx::Graphics::ScopedState keep(g);
      g.clipTo(gfx::Rect{0.0f, from, localBounds().w, to - from});
      g.translate(0.0f, shift);
      CodeEditorComponent::paint(g);
    };
    for (std::size_t i = 0; i < all.size(); ++i) {
      const float to = bottom_of(all[i]->line) + shift;
      until(to);
      shift += taken(i);
      from = std::max(0.0f, to + taken(i));
    }
    until(localBounds().h);
    for (const auto &m : all) {
      g.setColour(m->mistake ? Look::rec() : Look::dim());
      if (m->mistake) g.fillRect({0.0f, place(m->line) + below(m->line), 3.0f, getLineHeight()});  // the line itself is marked
      gfx::Rect r;
      if (!wrong_letters(*m, &r)) continue;
      gfx::Graphics::ScopedState keep(g);
      g.clipTo(gfx::Rect{gutter(), 0.0f, localBounds().w - gutter(), high_of_text()});
      const float thick = m->mistake ? UNDER_LETTER : UNDER_REMARK;
      g.fillRect({r.x, r.y + r.h - thick, r.w, thick});
    }
    if (composition().isActive()) {              // over what is there, and underlined, until it is a letter
      const gfx::Rect r = inputCharacterBounds(inputSelectionStart());
      std::string text;
      for (uint32_t c : composition().text) gfx::detail::code::appendUtf8(text, static_cast<char32_t>(c));
      const float w = std::max(font().stringWidth(text), static_cast<float>(composition().text.size()) * getCharWidth());
      g.setColour(Look::line());
      g.fillRect({r.x, r.y, w, r.h});
      g.setColour(Look::bone());
      font().draw(g, text, r.x, r.y + font().ascent());
      g.fillRect({r.x, r.y + r.h - 1.0f, w, 1.0f});
    }
  }
  // ------------------------------ TextInputTarget. Places count letters, a line's end as one
  gfx::TextInputTarget *textInputTarget() override { return this; }
  const std::vector<uint32_t> &inputText() const override {
    if (letters_of == doc.getVersion() && !letters.empty()) return letters;
    letters_of = doc.getVersion();
    letters.clear();
    for (int i = 0; i < doc.getNumLines(); ++i) {
      if (i > 0) letters.push_back('\n');
      for (char32_t c : doc.getLineCodePoints(i)) letters.push_back(static_cast<uint32_t>(c));
    }
    return letters;
  }
  std::size_t inputSelectionStart() const override { return static_cast<std::size_t>(getSelectionStart().getPosition()); }
  std::size_t inputSelectionEnd() const override { return static_cast<std::size_t>(getSelectionEnd().getPosition()); }
  void setInputSelection(std::size_t from, std::size_t to) override { selectRegion(at(from), at(to)); }
  bool replaceInputRange(std::size_t from, std::size_t to, const std::vector<uint32_t> &with) override {
    if (isInputReadOnly()) return false;
    const Before was = before();
    if (from != inputSelectionStart() || to != inputSelectionEnd()) selectRegion(at(from), at(to));  // or each letter would be a step to undo
    if (with.empty()) { if (hasSelection()) deleteBackwards(false); changed(was, false); return true; }
    for (uint32_t c : with) { if (c == '\n' || c == '\r') insertNewLine(); else if (c >= ' ' && c != 127) insertTypedCharacter(static_cast<char32_t>(c)); }
    changed(was, with.back() >= ' ' && with.back() != 127);
    return true;
  }
  bool isInputReadOnly() const override { return isReadOnly() || !isEnabled(); }
  gfx::Rect inputCharacterBounds(std::size_t index) const override {
    const std::size_t caret = inputSelectionStart(), many = composition().text.size();
    const std::size_t in = std::min(std::max(index, caret), caret + many) - caret;  // so many of those that are composed come before it
    const auto place_of = at(index > caret + many ? index - many : std::min(index, caret));
    gfx::Rect r = getCharacterBounds(place_of);
    r.x += static_cast<float>(in) * getCharWidth();
    r.y += below(place_of.getLineNumber());
    return r;
  }
  std::size_t inputIndexAt(gfx::Point local) const override {
    gfx::MouseEvent e;
    e.position = local;
    e = moved(e);
    const auto i = static_cast<std::size_t>(getPositionAt(e.position.x, e.position.y).getPosition());
    return i > inputSelectionStart() ? i + composition().text.size() : i;
  }

  void resized() override { CodeEditorComponent::resized(); arrange(); }
  void mouseDown(const gfx::MouseEvent &e) override { close_list(); CodeEditorComponent::mouseDown(moved(e)); arrange(); }
  void mouseDrag(const gfx::MouseEvent &e) override { CodeEditorComponent::mouseDrag(moved(e)); arrange(); }
  bool mouseWheel(const gfx::MouseEvent &e, float delta) override {
    const float by = -delta * 3.0f * getLineHeight(), was = up;  // as far as the SDK's
    bool did = false;
    if (e.shiftDown || (by < 0.0f && up <= 0.0f)) did = CodeEditorComponent::mouseWheel(e, delta);
    else if (by < 0.0f) up = std::max(0.0f, up + by);
    else if (!(did = CodeEditorComponent::mouseWheel(e, delta))) up = std::min(std::max(up, most_up()), up + by);
    if (did || up != was) close_list();
    arrange();
    return did || up != was;
  }
  bool keyPressed(const gfx::KeyPress &key) override {
    // A KeyPress has the same `ctrlDown` for control and command. Cmd-space is the Mac's own, so it never gets here
    if ((key.ctrlDown && !key.altDown && key.character == ' ') || (key.is(gfx::KeyPress::Escape) && key.altDown)) {
      if (isInputReadOnly()) return false;
      words();
      return true;
    }
    if (list.isVisible() && !key.ctrlDown && !key.altDown && !key.shiftDown) {
      if (key.is(gfx::KeyPress::Tab)) { take(); return true; }
      if (key.is(gfx::KeyPress::Up) || key.is(gfx::KeyPress::Down)) { list.choose(key.is(gfx::KeyPress::Up) ? -1 : 1); chose = true; return true; }
      if (key.is(gfx::KeyPress::Escape)) { away = begins; close_list(); return true; }
    }
    if (key.ctrlDown && !key.altDown && (key.character == 'v' || key.character == 'V') && !isReadOnly()) {
      std::string text, spaced;                  // Tell has no tabs
      if (!gfx::Clipboard::getText(&text)) return true;
      for (char c : text) if (c == '\t') spaced += "  "; else if (static_cast<unsigned char>(c) >= ' ' || c == '\n' || c == '\r') spaced += c;
      if (!spaced.empty()) insertTextAtCaret(spaced);
      return true;
    }
    const Before was = before();
    const bool used = CodeEditorComponent::keyPressed(key), plain = !key.ctrlDown && !key.altDown;
    if (used && plain && key.isCharacter()) changed(was, true);
    else if (used && (key.is(gfx::KeyPress::Backspace) || key.is(gfx::KeyPress::Delete))) changed(was, false);
    return used;
  }

  void focusLost() override { commitComposition(); CodeEditorComponent::focusLost(); }

private:
  void compositionChanged() override { if (composition().isActive()) close_list(); repaint(); }
  // ------------------------------ the words that fit
  struct Here {                                  // where the list belongs
    uint64_t version = 0;
    int caret = 0;
    gfx::Rect at;
  };
  Here here() const {
    Here r{doc.getVersion(), getCaretPos().getPosition(), {}};
    caretBounds(&r.at);
    return r;
  }
  // With another text or caret the list closes. If only its line has moved, for a message came or went, it goes along
  void follow_line() {
    if (!list.isVisible() && !nothing) return;
    const Here now = here();
    if (now.version != asked_at.version || now.caret != asked_at.caret) { close_list(); return; }
    if (now.at.x == asked_at.at.x && now.at.y == asked_at.at.y) return;
    asked_at = now;
    if (now.at.y < 0.0f || now.at.y + now.at.h > high_of_text()) close_list(); else if (list.isVisible()) stand();
  }
  void stand() {
    const gfx::Rect line = localAreaToParent(asked_at.at), word = localAreaToParent(inputCharacterBounds(static_cast<std::size_t>(begins)));
    list.stand({bounds().x, line.y, bounds().w, line.h}, word.x, bounds());
  }
  struct Before { bool open = false, by_hand = false; int begins = 0; std::string chosen; uint64_t version = 0; };
  Before before() const {
    Before r{list.isVisible(), by_hand, begins, "", doc.getVersion()};
    if (r.open && chose) r.chosen = list.rows()[static_cast<std::size_t>(list.at())].name;
    return r;
  }
  // By a key, and not by a paste, undo or the disk. letter: it was typed, else deleted
  void changed(const Before &was, bool letter) {
    if (doc.getVersion() == was.version) return;
    if (getCaretPos().getPosition() <= away) away = -1;
    if (letter || was.open) ask(false, was);
  }
  void ask(bool hand, const Before &was) {
    close_list();
    if (!looks || isInputReadOnly() || composition().isActive() || !hasKeyboardFocus()) return;
    if (hasSelection()) { if (!hand) return; deselectAll(); }
    const auto caret = getCaretPos();
    const gfx::CodeDocument::Position start(doc, 0), end(doc, doc.getNumLines() - 1, doc.getLineLength(doc.getNumLines() - 1));
    const std::string front = doc.getTextBetween(start, caret);
    tune::Rows r = looks(front + doc.getTextBetween(caret, end), static_cast<int>(front.size()));
    came = r.state;
    int typed = 0;                               // letters, of the word that is there already
    for (std::size_t i = static_cast<std::size_t>(std::max(r.from, 0)); i < front.size(); ++i) if ((static_cast<unsigned char>(front[i]) & 0xC0) != 0x80) ++typed;
    begins = caret.getPosition() - typed;
    if (hand || begins != away) away = -1;
    by_hand = hand || (was.open && was.by_hand && was.begins == begins);  // who asked for them and types on in that word keeps them
    chose = false;
    asked_at = here();
    if (r.list.empty()) { nothing = hand; return; }
    if (!by_hand && (!r.comes || away >= 0)) return;
    int row = 0;
    if (was.begins == begins && !was.chosen.empty())
      for (std::size_t i = 0; i < r.list.size(); ++i) if (r.list[i].name == was.chosen) { row = static_cast<int>(i); chose = true; }
    list.show(std::move(r.list), row);
    stand();
  }
  void take() {                                  // one step for undo
    const std::string name = list.rows()[static_cast<std::size_t>(list.at())].name;
    const auto caret = getCaretPos();
    close_list();
    selectRegion(at(static_cast<std::size_t>(begins)), caret);
    insertTextAtCaret(name);
    take_keys();                                 // a click took them away
  }

  gfx::CodeDocument::Position at(std::size_t letter) const { return gfx::CodeDocument::Position(doc, static_cast<int>(letter)); }
  float place(int line) const { return getCharacterBounds(gfx::CodeDocument::Position(doc, line, 0)).y; }  // as if there were no messages
  float bottom_of(int line) const { return place(line) + getLineHeight(); }
  float gutter() const { return getCharacterBounds(gfx::CodeDocument::Position(doc, 0, 0)).x + getScrollX() - kTextPadding; }
  float taken(std::size_t i) const { return all[i]->bounds().h + 2.0f * AROUND; }
  float below(int line) const {                  // how much further down a line stands
    float r = -up;
    for (std::size_t i = 0; i < all.size() && all[i]->line < line; ++i) r += taken(i);
    return r;
  }
  // The bars are its first two children, and the one below takes room only when it is there
  float high_of_text() const { return localBounds().h - (children()[1]->isVisible() ? gfx::ScrollBar::kThickness : 0.0f); }
  float most_up() const {
    const float rest = static_cast<float>(doc.getNumLines()) * getLineHeight() - getScrollY() + room - high_of_text();
    return std::max(0.0f, std::min(rest, room));
  }
  gfx::MouseEvent moved(gfx::MouseEvent e) const {
    float shift = -up;
    for (std::size_t i = 0; i < all.size(); ++i) {
      const float end = bottom_of(all[i]->line);
      if (e.position.y < end + shift) break;
      shift += taken(i);
      if (e.position.y < end + shift) { e.position.y = end - 1.0f; return e; }  // in the room itself: the line above it
    }
    e.position.y -= shift;
    return e;
  }

  gfx::CodeDocument &doc;
  std::vector<std::unique_ptr<Message>> all;
  float room = 0.0f, up = 0.0f, drawn_up = 0.0f;
  mutable std::vector<uint32_t> letters;         // of version `letters_of`
  mutable uint64_t letters_of = 0;
  Here asked_at;                                 // of the list, or of the answer that there is none
  tune::Rows::State came = tune::Rows::FITS;     // of the last answer
  int begins = 0, away = -1;                     // where the word begins that the list is about, and the one where escape has closed it
  bool by_hand = false, chose = false, nothing = false;  // by_hand: somebody asked for the list. chose: another row than the first
};

// ---------------------------------------------------------------- how a value is typed and shown
inline double parts_of(int place) {              // how many of what a DAW shows are 1 in Tell: `told` in sound.h
  const int kind = tell_made::kind_of[place];
  return kind == 1 ? 100.0 : kind == 2 ? 1000.0 : 1.0;
}
inline float as_shown(int place, double v) { return static_cast<float>(v * parts_of(place)); }
inline std::string as_typed(int place, double v) {
  const int kind = tell_made::kind_of[place];
  if (kind == 4) return v >= 0.5 ? "yes" : "no";
  char s[40];
  std::snprintf(s, sizeof s, "%.6g", static_cast<double>(as_shown(place, v)));
  return s + std::string(kind == 1 ? "%" : kind == 2 ? "ms" : kind == 3 ? "s" : "");
}
inline int place_of(int knob) {                  // of a knob of the build
  for (int i = 0; i < tell_made::places; ++i) if (tell_made::knob_of[i] == knob) return i;
  return -1;
}

// ---------------------------------------------------------------- the file, its strip, what is told, and the line at the bottom
class Pane : public gfx::Widget {
public:
  Pane(Inside &s, const gfx::EditorHost &h) : sound(s), host(h), tint(tune::colors()), code(doc, &tint) {
    setLookAndFeel(&look);
    if (const auto face = gfx::systemTypeface()) setFont(gfx::Font(face, LETTERS));
    addChild(&code);
    addChild(&save_button);
    addChild(&words_button);
    addChild(&open_button);
    addChild(&code.list);
    code.looks = [this](const std::string &text, int at) { return words.look(text, at); };
    words_button.onClick = [this] { code.take_keys(); code.words(); };
    save_button.onClick = [this] { save(); };
    open_button.onClick = [this] { opens(tune::file()); };
    begin();
  }
  ~Pane() override { keep(); }

  void tick() {
    follow();
    if (doc.getVersion() != version) { version = doc.getVersion(); edited(); keep(); }
    tell_lines();
    std::string line = status(), state = unsaved() ? "not saved" : "saved";
    if (line != foot || state != saved_text) { foot = std::move(line); saved_text = std::move(state); repaint(); }
    if (code.hasKeyboardFocus()) words.prepare(); else code.close_list();
    if (code.hasKeyboardFocus() != focused) { focused = !focused; repaint(); }
    code.arrange();
  }
  // cmd-S. false: somebody else had saved it, or it can't be written
  bool save() {
    code.close_list();
    note.clear();
    std::string there;
    if (tune::read(tune::file(), there) && !take_disk(there)) return false;
    if (locked) { tell(only_read()); return false; }  // what is here isn't the file, only what could be read of it
    const std::string text = doc.getEncodedContent();
    const std::string wrong = tune::save(tune::file(), text);
    if (!wrong.empty()) { tell(wrong + " Your text is kept here."); return false; }
    if (text == disk) words.anew();              // the watcher has no news then
    disk = text;
    doc.setSavePoint();
    here = changed = true;
    keep();
    tune::hurry();
    return true;
  }
  bool unsaved() const { return !locked && doc.getEncodedContent() != disk; }

  bool keyPressed(const gfx::KeyPress &key) override {
    if (!key.ctrlDown || key.altDown || (key.character != 's' && key.character != 'S')) return false;
    save();
    return true;
  }
  void resized() override {
    const float w = localBounds().w, h = localBounds().h;
    code.close_list();
    said = note.empty() ? Said() : Said(font(), note, w - 2.0f * PAD);
    const float top = 2.0f * ROW + (note.empty() ? 0.0f : said.height(font()) + AROUND);
    open_button.setBounds({w - PAD - 100.0f, 3.0f, 100.0f, ROW - 4.0f});
    save_button.setBounds({w - PAD - 100.0f - 6.0f - BUTTON, 3.0f, BUTTON, ROW - 4.0f});
    words_button.setBounds({w - PAD - 100.0f - 2.0f * (6.0f + BUTTON), 3.0f, BUTTON, ROW - 4.0f});
    code.setBounds({1.0f, top + 1.0f, std::max(0.0f, w - 2.0f), std::max(0.0f, h - top - FOOT - 2.0f)});  // 1: the frame
  }
  void paint(gfx::Graphics &g) override {
    const float w = localBounds().w, h = localBounds().h, right = words_button.bounds().x - PAD;
    g.fillAll(Look::bg());
    const gfx::Font &f = font();
    g.setColour(Look::bone());
    // the name is cut, and never a button or whether it is saved
    const float state = f.stringWidth(saved_text), most = std::max(0.0f, right - PAD - state - 10.0f);
    const std::string file = cut(f, name(), most);
    f.drawIn(g, file, {PAD, 0.0f, most, ROW + 2.0f}, gfx::Justify::Left);
    const float after = PAD + f.stringWidth(file) + 10.0f;
    g.setColour(unsaved() ? Look::number() : Look::dim());
    f.drawIn(g, saved_text, {after, 0.0f, std::max(0.0f, right - after), ROW + 2.0f}, gfx::Justify::Left);
    g.setColour(Look::dim());
    f.drawIn(g, "tuning build, not for giving away", {PAD, ROW, w - 2.0f * PAD, ROW - 2.0f}, gfx::Justify::Left);
    said.draw(g, f, PAD, 2.0f * ROW, Look::number(), Look::product());
    if (code.hasKeyboardFocus()) {               // so one sees where the keys go
      const gfx::Rect r = code.bounds();
      g.setColour(Look::product());
      g.drawRect({r.x - 1.0f, r.y - 1.0f, r.w + 2.0f, r.h + 2.0f}, 1.0f);
    }
    g.setColour(Look::dim());
    f.drawIn(g, foot, {PAD, h - FOOT, w - 2.0f * PAD, FOOT}, gfx::Justify::Left);
  }

  // for who drives it in a test
  Code &editor() { return code; }
  gfx::CodeDocument &document() { return doc; }
  const std::string &told() const { return note; }
  const std::string &below() const { return foot; }
  std::function<void(const std::string &)> opens = tune::open_elsewhere;

private:
  using News = tune::News;
  static std::string name() { const std::string f = tune::file(); return f.substr(f.find_last_of('/') + 1); }
  void tell(const std::string &text) { if (note == text) return; note = text; resized(); repaint(); }

  // ------------------------------ the text and the disk
  void show_disk(const std::string &text) {
    const auto caret = code.getCaretPos();
    const int line = caret.getLineNumber(), index = caret.getIndexInLine(), first = code.getFirstLineOnScreen();
    disk = text;
    too_long = !code.loadContent(text);
    // A file that isn't UTF-8, or too long for the editor, would come back as another one
    locked = too_long || doc.getEncodedContent() != text;
    code.setReadOnly(locked);
    save_button.setEnabled(!locked);
    if (locked) tell(only_read());
    code.scrollToLine(first);
    code.moveCaretTo(gfx::CodeDocument::Position(doc, line, index), false);
  }
  std::string only_read() const {
    if (too_long) return "`" + name() + "` is too long for this window, so it can't be changed here.";
    return "`" + name() + "` isn't saved as UTF-8, so it can only be read here. Save it as UTF-8 elsewhere.";
  }
  // What the disk has now. false: both changed it, and what was here lies beside it, or can't be put there and stays here
  bool take_disk(const std::string &text) {
    if (text == disk) return true;
    const std::string mine = doc.getEncodedContent();
    if (mine == disk || mine == text || locked) { show_disk(text); return true; }
    const std::string to = tune::beside(tune::file(), mine);
    if (to.empty()) { tell("`" + name() + "` was saved somewhere else too, and what you have here can't be put beside it. It isn't saved."); return false; }
    show_disk(text);
    tell("`" + name() + "` was saved somewhere else too. What you had here is now `" + to + "`.");
    sound.keep({});                              // it isn't lost any more
    return false;
  }
  void begin() {
    news = sound.news();
    std::string text;
    if (!tune::read(tune::file(), text)) text = news->text;
    show_disk(text);
    bring();
    version = doc.getVersion();
    for (const auto &k : news->sound->knobs) starts[key(k)] = k.start;
    changed = true;
    if (!sound.is_new()) return;
    sound.begun();
    // The file has another first number than the plugin was built with, and nobody has turned that knob yet
    for (const auto &k : news->sound->knobs) {
      const int i = built(k);
      if (i >= 0 && k.start != tell_made_tune.knobs[i].start && at_first(i) && turn(i, k.start)) sound.settle(i, k.start);
    }
  }
  // What was typed in this copy before, or came with the project, and was never saved
  void bring() {
    const auto was = sound.typed();
    if (!was.there || locked) return;
    if (was.text == disk) { keep(); return; }
    const std::string now = disk;
    disk = was.from;                             // as it was when that was typed
    doc.replaceAllContent(was.text);
    take_disk(now);
  }
  void keep() {
    if (locked) return;                          // nothing can be typed here, and what came with the project stays with it
    const std::string text = doc.getEncodedContent();
    const bool open = text != disk;
    sound.keep({open ? text : "", open ? disk : "", open});
  }

  // ------------------------------ what the watcher says
  void follow() {
    const auto now = sound.news();
    if (now->number == news->number) return;
    news = now;
    std::string text;                            // not that of the news: it may have been saved again since that was read
    if (tune::read(tune::file(), text)) take_disk(text);
    if (!news->wrong.empty()) { changed = true; return; }
    for (const auto &k : news->sound->knobs) {   // its first number is another one, and this window is open
      const int i = built(k);
      const auto was = starts.find(key(k));
      if (i >= 0 && was != starts.end() && was->second != k.start && same(i, stands(i), was->second) && turn(i, k.start)) sound.settle(i, k.start);
    }
    starts.clear();
    for (const auto &k : news->sound->knobs) starts[key(k)] = k.start;
    changed = true;
  }
  static std::string key(const tune::Knob &k) { return k.low + " " + k.kind; }
  static int built(const tune::Knob &k) {
    for (int i = 0; i < tell_made_tune.knob_count; ++i)
      if (tell_made_tune.knobs[i].low == k.low && tell_made_tune.knobs[i].kind == k.kind) return i;
    return -1;
  }
  static bool same(int knob, double a, double b) { const int p = place_of(knob); return as_shown(p, a) == as_shown(p, b); }
  bool at_first(int knob) const {
    const int p = place_of(knob);
    return host.getParameter && host.getParameter(p) == tell_made::params[p].defaultValue;
  }
  double stands(int knob) const {
    const int p = place_of(knob);
    return host.getParameter ? static_cast<double>(host.getParameter(p)) / parts_of(p) : 0.0;
  }
  static bool reaches(int knob, double v) {      // can the DAW turn it that far?
    const gsdf::ParamInfo &p = tell_made::params[place_of(knob)];
    const float shown = as_shown(place_of(knob), v);
    return shown >= p.minValue && shown <= p.maxValue;
  }
  bool turn(int knob, double v) {                // as a hand does it, so the DAW knows and can undo it
    const int p = place_of(knob);
    if (!reaches(knob, v) || !host.setParameter) return false;
    if (host.beginGesture) host.beginGesture(p);
    host.setParameter(p, as_shown(p, v));
    if (host.endGesture) host.endGesture(p);
    return true;
  }

  // ------------------------------ what stands below the lines
  struct Told { int line; std::string text; bool mistake; int knob; double start; Letters wrong = {}; bool remark = false; };
  std::vector<Told> what_to_say() {
    std::vector<Told> r;
    if (!news->wrong.empty()) { if (news->line > 0) r.push_back({news->line, news->wrong, true, -1, 0.0, letters_of(news->line, news->from, news->to)}); return r; }
    if (news->sound->plays != tune::Plays::FILE) return r;
    for (const auto &t : sound.troubles()) if (t.line > 0) r.push_back({t.line, t.text, true, -1, 0.0});
    for (const auto &m : news->remarks)          // one for each line, and none where something is wrong
      if (std::none_of(r.begin(), r.end(), [&](const Told &t) { return t.line == m.line; })) r.push_back({m.line, m.text, false, -1, 0.0, letters_of(m.line, m.from, m.to), true});
    for (const auto &k : news->sound->knobs) {
      const int i = built(k);
      if (i < 0) { r.push_back({k.line, "`" + k.name + "` is new. Your DAW can turn it once the plugin is built again.", false, -1, 0.0}); continue; }
      if (sound.seen(i) == k.start) continue;
      if (same(i, stands(i), k.start)) { sound.settle(i, k.start); continue; }
      std::string text = "This is for new copies. Here `" + k.name + "` stands at " + as_typed(place_of(i), stands(i)) + ".";
      if (!reaches(i, k.start)) text += " Your DAW can turn it that far once the plugin is built again.";
      r.push_back({k.line, text, false, reaches(i, k.start) ? i : -1, k.start});
    }
    return r;
  }
  // With their line out of the text that the news are about: what is here may be newer
  Letters letters_of(int line, int from, int to) const {
    if (from < 1) return {};
    const std::string &text = news->text;
    std::size_t at = 0;
    for (int i = 1; i < line; ++i) {
      at = text.find('\n', at);
      if (at == std::string::npos) return {};
      ++at;
    }
    Letters r{text.substr(at, text.find('\n', at) - at), from, to};
    if (!r.of.empty() && r.of.back() == '\r') r.of.pop_back();
    if (line == 1 && r.of.compare(0, 3, "\xEF\xBB\xBF") == 0) {  // some editors put that at the very beginning, and the document keeps it apart
      r.of.erase(0, 3);
      r.from -= 3; r.to -= 3;
    }
    return r;
  }
  // Which line of the text here is line `line` of the file, from 0 on, or -1 if it was changed since. Lines above an edit
  // stay where they are, and those below it move
  int now_at(int line) const {
    if (!unsaved()) return line <= doc.getNumLines() ? line - 1 : -1;
    gfx::CodeDocument saved;
    saved.loadFromText(disk);
    const int old = saved.getNumLines(), now = doc.getNumLines(), both = std::min(old, now);
    int top = 0, end = 0;
    while (top < both && saved.getLineCodePoints(top) == doc.getLineCodePoints(top)) ++top;
    while (end < both - top && saved.getLineCodePoints(old - 1 - end) == doc.getLineCodePoints(now - 1 - end)) ++end;
    return line <= top ? line - 1 : line > old - end ? line - 1 + now - old : -1;
  }
  void edited() { changed = true; }
  void tell_lines() {
    std::vector<Told> list = what_to_say();
    bool other = changed || list.size() != shown.size();
    for (std::size_t i = 0; !other && i < list.size(); ++i) other = list[i].line != shown[i].line || list[i].text != shown[i].text;
    if (!other) return;
    changed = false;
    shown = list;
    std::vector<std::unique_ptr<Message>> all;
    int first = -1;
    for (const Told &t : list) {
      const int line = now_at(t.line);
      if (line < 0) continue;
      std::function<void()> takes;
      if (t.knob >= 0) takes = [this, t] { wanted = t; };  // done in the next tick: the button goes with its message
      all.push_back(std::make_unique<Message>(line, t.text, t.mistake, std::move(takes), t.wrong));
      all.back()->setFont(font());
      if (t.remark) all.back()->setAccessibleName("remark: " + t.text);
      if (t.mistake && first < 0) first = line;
    }
    code.say(std::move(all));
    if (!here || news->text != disk) return;     // the answer to what was saved here
    here = false;
    if (first >= 0) code.show(first, code.messages_below(first));
  }
  std::string status() {
    if (wanted.knob >= 0) { if (turn(wanted.knob, wanted.start)) sound.settle(wanted.knob, wanted.start); wanted.knob = -1; }
    if (code.list.isVisible()) {
      const std::string keys = "tab takes it. up and down choose. escape closes.", many = std::to_string(code.list.rows().size());
      return code.list.seen() < static_cast<int>(code.list.rows().size()) ? std::to_string(code.list.at() + 1) + " of " + many + ". " + keys : keys;
    }
    if (code.no_words()) switch (code.state()) {
      case tune::Rows::FITS: return "No word fits here.";
      case tune::Rows::FAILED: return "The list has failed, not your sound. Why: tuning/" + std::string(tune::FAILURE);
      case tune::Rows::RESTING: return "Looking for words took too long. They come again after a save.";
    }
    std::string r;
    const auto plays = news->sound->plays;
    if (!news->wrong.empty()) {
      if (news->line == 0) r = news->wrong + " ";
      r += plays == tune::Plays::FILE ? "The last good sound goes on." : plays == tune::Plays::GOOD ? "The last good sound is played." : "The sound is played as it was built.";
      return plain(r);
    }
    for (const auto &t : sound.troubles()) if (t.line == 0) return plain(t.text);
    char s[60];
    std::snprintf(s, sizeof s, "It takes %.1f %% of the time there is.", sound.cost() * 100.0);
    return s;
  }
  static std::string plain(std::string s) { s.erase(std::remove(s.begin(), s.end(), '`'), s.end()); return s; }

  Inside &sound;
  gfx::EditorHost host;
  Look look;
  Tint tint;
  gfx::CodeDocument doc;
  Code code;
  tune::Words words;
  gfx::Button words_button{"words"}, save_button{"save"}, open_button{"open elsewhere"};
  std::shared_ptr<const News> news;
  std::string disk, note, foot, saved_text;      // disk: the file as this window knows it
  Said said;                                     // `note`, in lines
  std::map<std::string, double> starts;          // the first numbers in the file, as this window knows them
  std::vector<Told> shown;
  Told wanted{0, "", false, -1, 0.0};
  uint64_t version = 0;
  bool locked = false, too_long = false, here = false, changed = false, focused = false;  // here: it was just saved in this window
};

// ---------------------------------------------------------------- both, with a bar to pull
class Both : public gfx::AudioProcessorEditor {
public:
  Both(std::unique_ptr<gfx::AudioProcessorEditor> f, Inside &sound, const gfx::EditorHost &host)
      : face(std::move(f)), wide(face->bounds().w), high(face->bounds().h), below(wide > static_cast<float>(WIDE)), pane(sound, host),
        bar(&sizes, 1, !below) {
    setLookAndFeel(&look);
    left.addChild(face.get());
    addChild(&left);
    addChild(&bar);
    addChild(&pane);
    face->onOpenComboMenu = [this](gfx::ComboBox &box) { openComboMenu(box); };
    const double natural = below ? high : wide, least = below ? LEAST_HEIGHT : LEAST_WIDTH;
    sizes.setItemLayout(0, 40.0, natural, natural);  // the face may be pushed away for more code, and has no use for more room
    sizes.setItemLayout(1, BAR, BAR, BAR);
    sizes.setItemLayout(2, least, -1.0, least);    // and all that is left
    bar.onMoved = [this] { resized(); };
    setSize(static_cast<float>(width_of(static_cast<int>(wide), below)), static_cast<float>(height_of(static_cast<int>(high), below)));
  }
  static int width_of(int face, bool below) { return below ? std::max(face, CODE_WIDTH) : face + static_cast<int>(BAR) + CODE_WIDTH; }
  static int height_of(int face, bool below) { return below ? face + static_cast<int>(BAR) + CODE_HEIGHT : std::max(face, CODE_HEIGHT); }
  void editorTick(double now) override { face->editorTick(now); pane.tick(); }
  void paint(gfx::Graphics &g) override { g.fillAll(face->lookAndFeel().background()); }
  void resized() override {
    gfx::Component *const all[] = {&left, &bar, &pane};
    sizes.layOutComponents(all, 3, 0.0f, 0.0f, localBounds().w, localBounds().h, below, true);
    face->setBounds({0.0f, 0.0f, wide, high});
  }
  bool keyPressed(const gfx::KeyPress &key) override { return pane.keyPressed(key); }  // cmd-S from a field of the face
  Pane &code() { return pane; }
  gfx::AudioProcessorEditor &own() { return *face; }

private:
  Look look;
  std::unique_ptr<gfx::AudioProcessorEditor> face;
  const float wide, high;
  const bool below;
  gfx::Component left;
  gfx::StretchableLayoutManager sizes;
  Pane pane;
  gfx::StretchableLayoutResizerBar bar;
};
}  // namespace window

inline std::unique_ptr<gsdf::gfx::AudioProcessorEditor> with_code(std::unique_ptr<gsdf::gfx::AudioProcessorEditor> face, Sound &sound,
                                                                  const gsdf::gfx::EditorHost &host) {
  return std::make_unique<window::Both>(std::move(face), sound.tuned(), host);
}
inline int width_with_code(int width, int) { return window::Both::width_of(width, width > window::WIDE); }
inline int height_with_code(int width, int height) { return window::Both::height_of(height, width > window::WIDE); }
inline gsdf::EditorConstraints limits_with_code(gsdf::EditorConstraints limits, int width, int height) {
  const bool below = width > window::WIDE;
  const int bar = static_cast<int>(window::BAR);
  limits.minWidth = static_cast<uint32_t>(below ? std::max(width, window::LEAST_WIDTH) : width + bar + window::LEAST_WIDTH);
  limits.minHeight = static_cast<uint32_t>(below ? height + bar + window::LEAST_HEIGHT : std::max(height, window::LEAST_HEIGHT));
  limits.maxWidth = limits.maxHeight = gsdf::kEditorSizeCeiling;
  limits.resizableHorizontally = limits.resizableVertically = true;
  limits.aspectRatio = 0.0f;
  return limits;
}
}  // namespace tell_plugin
#endif
