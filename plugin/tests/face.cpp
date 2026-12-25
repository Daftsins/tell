// Draws the plugin's face into a picture, as its window shows it when it opens. For core.sh.
//   face PICTURE.png     the plugin is the example's own source, compiled in here
#include "src/plugin.cpp"

#include <gsdf/gfx/png_write.h>

int main(int count, char **arg) {
  if (count != 2) return 1;
  GsdfDsp dsp;
  float values[GSDF_NUM_PARAMS];
  for (int i = 0; i < GSDF_NUM_PARAMS; ++i) values[i] = tell_made::params[i].defaultValue;
  gsdf::gfx::EditorHost host;
  host.getParameter = [&](int i) { return values[i]; };
  auto editor = dsp.createEditor(host);
  editor->setBounds({0.0f, 0.0f, static_cast<float>(GSDF_UI_WIDTH), static_cast<float>(GSDF_UI_HEIGHT)});
  editor->editorTick(0.0);
  gsdf::gfx::Bitmap all(GSDF_UI_WIDTH * 2, GSDF_UI_HEIGHT * 2);  // two dots for each point
  gsdf::gfx::Graphics g(all);
  g.addTransform(gsdf::gfx::Transform::scaling(2.0f, 2.0f));
  editor->paintTree(g);
  return gsdf::gfx::writePng(all, arg[1]) ? 0 : 1;
}
