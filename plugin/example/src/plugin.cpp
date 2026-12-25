// Small Echo: a plugin whose sound is src/sound.tell. Nothing in here knows a knob of it: they come from tell/sound.h.
#include <tell/sound.h>

#include <gsdf/dsp.h>
#include <gsdf/license_slot.h>
#include <tell/window.h>

#include "face.h"

#if __has_include(<plugin_core/licence.h>)
#include <plugin_core/licence.h>  // a licence of one's own, which puts itself into the slot
#endif

struct GsdfDsp {
  tell_plugin::Sound sound;

  // Whoever has a licence to look after puts it into this slot. Without one it says yes and does nothing
  GsdfDsp() { gsdf::LicenseCache::get().startOnce(gsdf::licenseSlot()); }

  void prepare(const gsdf::ProcessSpec &spec) { sound.prepare(spec); }
  void reset() { sound.reset(); }
  void process(gsdf::ProcessContext &ctx, const float *p) {
    sound.process(ctx, p);
    gsdf::LicenseCache::get().applyAudioHook(ctx.main);
  }
  int tailSamples() const { return sound.tailSamples(); }
  float outputLimit() const { return sound.outputLimit(); }

  // In a release this is the face alone. While tuning, the code of the sound stands beside it
  std::unique_ptr<gsdf::gfx::AudioProcessorEditor> createEditor(const gsdf::gfx::EditorHost &host) {
    return tell_plugin::with_code(
        std::make_unique<face::Face>(host, "small echo", tell_made::params, tell_made::places), sound, host);
  }
  TELL_KEEPS(sound)
};

#include <gsdf/plugin.h>

#define FACE_WIDTH face::chosen().width(tell_made::shown)
#define FACE_HEIGHT face::chosen().height(tell_made::shown)

static const gsdf::PluginDescriptor kDesc = [] {
  gsdf::PluginDescriptor d;
  d.id = "dev.tell.example.smallecho";  // for ever: a DAW finds the plugin by it, also the next version
  d.name = "Small Echo";
  d.vendor = "Tell Examples";
  d.version = "1.0.0";  // as in CMakeLists.txt
  d.description = "Each sound comes again and again, darker and quieter each time.";
  d.params = tell_made::params;
  d.numParams = tell_made::places;
  d.category = "delay";
  d.minChannels = 1;
  d.editorLimits.minWidth = d.editorLimits.minHeight = gsdf::kEditorSizeFloor;
  d.editorLimits.resizableHorizontally = d.editorLimits.resizableVertically = false;
  d.editorLimits = tell_plugin::limits_with_code(d.editorLimits, FACE_WIDTH, FACE_HEIGHT);
  return d;
}();

#define GSDF_UI_WIDTH tell_plugin::width_with_code(FACE_WIDTH, FACE_HEIGHT)
#define GSDF_UI_HEIGHT tell_plugin::height_with_code(FACE_WIDTH, FACE_HEIGHT)

#include <tell/formats.h>  // CLAP, and every format this target is built as
