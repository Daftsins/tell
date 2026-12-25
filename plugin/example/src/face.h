// The window: a line for each knob of the sound, with its name, a bar to drag and its value. Double click the bar for its
// first value, or the number to type one. How many knobs there are comes from the sound, so this file never changes with it.
#pragma once
#include <gsdf/gfx/plugin_editor.h>
#include <gsdf/gfx/system_font.h>

#include <memory>
#include <string>
#include <utility>
#include <vector>

#if __has_include(<plugin_core/look.h>)
#include <plugin_core/look.h>  // a look of one's own, from a private core: README.md in the folder `plugin`
#endif

namespace face {
namespace gfx = gsdf::gfx;

// All colors and sizes. They are those of the gsdf-style guide: bone lines on black, one color for what is held or on
struct Look {
  gfx::Colour ground = gfx::Colour::fromRGB(0x000000), ink = gfx::Colour::fromRGB(0xE8E4DA);
  gfx::Colour dim = gfx::Colour::fromRGB(0x8B8983), line = gfx::Colour::fromRGB(0x383734);
  gfx::Colour live = gfx::Colour::fromRGB(0x7FB4C8);  // of this plugin
  float text = 13.0f, title = 15.0f;
  float edge = 14.0f, head = 38.0f, foot = 32.0f;     // around the knobs, and the lines above and below them
  float row = 30.0f, bar = 14.0f, gap = 10.0f;
  float name = 96.0f, track = 180.0f, value = 76.0f;  // the three parts of a line
  int most = 16;                                      // lines below each other. With more knobs there is a next column

  int columns(int knobs) const { return knobs > 0 ? (knobs + most - 1) / most : 1; }
  float line_width() const { return name + track + value + 2.0f * gap; }
  int width(int knobs) const {
    return static_cast<int>(static_cast<float>(columns(knobs)) * (line_width() + 2.0f * edge));
  }
  int height(int knobs) const {
    return static_cast<int>(head + foot + row * static_cast<float>(knobs < 1 ? 1 : knobs < most ? knobs : most));
  }
};

// The look that is used: the one above, and what a core changes in it
inline Look chosen() {
  Look l;
#if __has_include(<plugin_core/look.h>)
  plugin_core::look(l);
#endif
  return l;
}

class Paint : public gfx::LookAndFeel {
public:
  explicit Paint(const Look &l) : look(l) {}
  gfx::Colour background() const override { return look.ground; }
  gfx::Colour panel() const override { return look.ground; }
  gfx::Colour outline() const override { return look.ink; }
  gfx::Colour text() const override { return look.ink; }
  gfx::Colour dimText() const override { return look.dim; }
  gfx::Colour accent() const override { return look.live; }
  void drawFocusRing(gfx::Graphics &g, const gfx::Rect &r) const override {
    g.setColour(look.live);
    g.drawRect(r, 1.0f);
  }
  void drawLinearBar(gfx::Graphics &g, const gfx::Rect &r, float part, bool, const gfx::WidgetState &is) override {
    box(g, r, part, is.hovered || is.pressed ? look.live : look.ink);
  }
  void drawButton(gfx::Graphics &g, const gfx::Rect &r, const std::string &label, const gfx::Font &font,
                  const gfx::WidgetState &is) override {
    const gfx::Colour ink = is.hovered || is.toggled ? look.live : look.ink;
    box(g, r, is.toggled ? 1.0f : 0.0f, ink);
    g.setColour(is.toggled ? look.ground : ink);
    font.drawIn(g, label, r, gfx::Justify::Centred);
  }

private:
  static void box(gfx::Graphics &g, const gfx::Rect &r, float part, gfx::Colour ink) {
    g.setColour(ink);
    g.drawRect(r, 1.0f);
    g.fillRect({r.x, r.y, r.w * part, r.h});
  }
  Look look;
};

class Face : public gfx::AudioProcessorEditor {
public:
  Face(const gfx::EditorHost &host, const char *name, const gsdf::ParamInfo *params, int count, const Look &l = chosen())
      : look(l), paint_with(l), title(name) {
    setLookAndFeel(&paint_with);
    const auto typeface = gfx::systemTypeface();
    if (typeface) setFont(gfx::Font(typeface, look.text));
    if (typeface) title.setFont(gfx::Font(typeface, look.title));
    addChild(&title);
    addChild(&hint);
    hint.setEnabled(false);  // so it is drawn in the quieter color
    for (int i = 0; i < count; ++i)
      if (!params[i].hidden) lines.push_back(std::make_unique<Line>(*this, host, params[i], i));
    setSize(static_cast<float>(look.width(knobs())), static_cast<float>(look.height(knobs())));
  }
  void editorTick(double) override {
    for (auto &one : lines) one->sync();
  }
  void paint(gfx::Graphics &g) override {
    g.fillAll(look.ground);
    g.setColour(look.line);
    g.fillRect({0.0f, look.head - 6.0f, localBounds().w, 1.0f});
    g.fillRect({0.0f, localBounds().h - look.foot + 6.0f, localBounds().w, 1.0f});
  }
  void resized() override {
    const float w = localBounds().w, h = localBounds().h;
    title.setBounds({look.edge, 0.0f, w - 2.0f * look.edge, look.head - 6.0f});
    hint.setBounds({look.edge, h - look.foot + 7.0f, w - 2.0f * look.edge, look.foot - 7.0f});
    for (int i = 0; i < knobs(); ++i) {
      const float column = static_cast<float>(i / look.most) * (look.line_width() + 2.0f * look.edge);
      lines[static_cast<std::size_t>(i)]->place(look.edge + column, look.head + look.row * static_cast<float>(i % look.most),
                                                look);
    }
  }

private:
  struct Line {  // one knob
    gfx::Label name;
    gfx::Slider bar{gfx::Slider::Style::LinearBar};
    gfx::Button yes;
    gfx::ValueBox value;
    std::unique_ptr<gfx::SliderAttachment> turns;
    std::unique_ptr<gfx::ButtonAttachment> switches;

    Line(Face &on, const gfx::EditorHost &host, const gsdf::ParamInfo &p, int i) : name(p.label) {
      on.addChild(&name);
      gfx::Widget &control = p.stepCount > 0 ? static_cast<gfx::Widget &>(yes) : bar;
      on.addChild(&control);
      control.setAccessibleName(p.label);
      control.onContextMenu = [host, i](const gfx::MouseEvent &e) {  // the DAW's own menu
        if (host.showContextMenu) host.showContextMenu(i, static_cast<int>(e.rootPosition.x), static_cast<int>(e.rootPosition.y));
      };
      if (p.stepCount > 0) {
        switches = std::make_unique<gfx::ButtonAttachment>(yes, p, i, host);
        return;
      }
      on.addChild(&value);
      turns = std::make_unique<gfx::SliderAttachment>(bar, p, i, host);
      turns->onDisplayChanged = [this](const std::string &text) {
        value.setText(text);
        bar.setAccessibleValueText(text);
      };
      value.onTextEntered = [this](const std::string &typed) { return turns->setFromText(typed); };
      turns->sync();
    }
    void sync() {
      if (turns) turns->sync();
      if (switches) switches->sync();
    }
    void place(float x, float y, const Look &l) {
      const float middle = y + (l.row - l.bar) * 0.5f, right = x + l.name + l.gap;
      name.setBounds({x, y, l.name, l.row});
      bar.setBounds({right, middle, l.track, l.bar});
      yes.setBounds({right, y + 5.0f, 56.0f, l.row - 10.0f});
      value.setBounds({right + l.track + l.gap, y + 3.0f, l.value, l.row - 6.0f});
    }
  };
  int knobs() const { return static_cast<int>(lines.size()); }

  Look look;
  Paint paint_with;
  gfx::Label title, hint{"drag a bar, double click a number to type"};
  std::vector<std::unique_ptr<Line>> lines;
};

}  // namespace face
