// The look of plumtree: plum on cream, and wider bars. `Look` is the plugin's own, with the colors and sizes it has.
#pragma once
#include <gsdf/gfx/plugin_editor.h>

namespace plugin_core {
template <class Look>
void look(Look &l) {
  using gsdf::gfx::Colour;
  l.ground = Colour::fromRGB(0xF4EBDD);
  l.ink = Colour::fromRGB(0x4A1D3F);
  l.dim = Colour::fromRGB(0x8A6B80);
  l.line = Colour::fromRGB(0xD5C3CC);
  l.live = Colour::fromRGB(0x9C2F6E);
  l.track = 220.0f;
}
}  // namespace plugin_core
