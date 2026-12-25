// The last line of a plugin, in place of <gsdf/formats.h>: all formats of the SDK, and on a Mac an app with the plugin's
// own window in it. The SDK's app shows a web page there, and never asks the plugin for its window (standalone.h, on top).
// All else of the app is the SDK's, with its options (--help). --test-signal gives it something to play.
#pragma once
#if defined(GSDF_BUILD_STANDALONE) && defined(__APPLE__)
#define TELL_APP
// The SDK's main() calls runInteractive(app, options), and its own one takes `const Options &`. This one fits better, so
// it is the one that is called
namespace gsdf {
namespace standalone {
struct App;
struct Options;
int runInteractive(App &app, Options &options);
}  // namespace standalone
}  // namespace gsdf
#endif

#include <gsdf/formats.h>

#ifdef TELL_APP
namespace gsdf {
namespace standalone {
inline gfx::NativeEditor *&shownEditor() { static gfx::NativeEditor *e = nullptr; return e; }
inline void windowCloses(id, SEL, id) {
  cocoa::msg<void>(cocoa::msg<id>(cocoa::cls("NSApplication"), sel_registerName("sharedApplication")),
                   sel_registerName("stop:"), static_cast<id>(nullptr));
}
// Somebody pulled at the window: only one with the sound's code in it can be made larger (window.h)
inline void windowChanges(id, SEL, id note) {
  const id window = cocoa::msg<id>(note, sel_registerName("object")), inside = cocoa::msg<id>(window, sel_registerName("contentView"));
  const cocoa::CGRectStruct is = gfx::nsax::sendRect<cocoa::CGRectStruct>(inside, sel_registerName("frame"));
  if (gfx::NativeEditor *editor = shownEditor()) editor->setSize(static_cast<int>(is.size.width), static_cast<int>(is.size.height));
}
inline int runInteractive(App &app, Options &options) {
  if (options.playOnly) return runInteractive(app, static_cast<const Options &>(options));
  using cocoa::cls;
  using cocoa::msg;
  PlatformAudio audio;
  const bool plays = startLiveAudio(app, audio, options.deviceIndex);
  if (plays && options.inputDeviceIndex >= 0) startLiveInput(app, options.inputDeviceIndex, audio.sampleRate());

  const id program = msg<id>(cls("NSApplication"), sel_registerName("sharedApplication"));
  msg<void>(program, sel_registerName("setActivationPolicy:"), 0L);  // with a picture in the Dock
  Instance &inside = app.instance;
  const cocoa::CGRectStruct frame{{0.0, 0.0},
                                  {static_cast<double>(inside.guiWidth), static_cast<double>(inside.guiHeight)}};
  const bool grows = clapwrap::guiCanResize(nullptr);
  const unsigned long style = 1 | 2 | 4 | (grows ? 8 : 0);  // a title, buttons to close it and to put it away, and edges to pull
  const id window = reinterpret_cast<id (*)(id, SEL, cocoa::CGRectStruct, unsigned long, long, BOOL)>(objc_msgSend)(
      msg<id>(cls("NSWindow"), sel_registerName("alloc")), sel_registerName("initWithContentRect:styleMask:backing:defer:"),
      frame, style, 2L, NO);
  msg<void>(window, sel_registerName("setReleasedWhenClosed:"), static_cast<BOOL>(NO));
  msg<void>(window, sel_registerName("setTitle:"), cocoa::nsString(kDesc.name));
  const Class watcher = objc_allocateClassPair(objc_getClass("NSObject"), "TellAppWindow", 0);
  class_addMethod(watcher, sel_registerName("windowWillClose:"), reinterpret_cast<IMP>(windowCloses), "v@:@");
  if (grows) class_addMethod(watcher, sel_registerName("windowDidResize:"), reinterpret_cast<IMP>(windowChanges), "v@:@");
  objc_registerClassPair(watcher);
  msg<void>(window, sel_registerName("setDelegate:"),
            msg<id>(msg<id>(reinterpret_cast<id>(watcher), sel_registerName("alloc")), sel_registerName("init")));

  clapwrap::prepareNativeEditor(&inside);
  const bool shown = inside.nativeEditor.open(msg<id>(window, sel_registerName("contentView")), kDesc.params,
                                              kDesc.numParams, clapwrap::makeEditorHost(&inside),
                                              static_cast<int>(inside.guiWidth), static_cast<int>(inside.guiHeight));
  if (shown) {
    shownEditor() = &inside.nativeEditor;
    if (grows) msg<void>(window, sel_registerName("setContentMinSize:"), cocoa::CGSizeStruct{static_cast<double>(kDesc.editorLimits.minWidth), static_cast<double>(kDesc.editorLimits.minHeight)});
    msg<void>(window, sel_registerName("center"));
    msg<void>(window, sel_registerName("makeKeyAndOrderFront:"), static_cast<id>(nullptr));
    msg<void>(program, sel_registerName("activateIgnoringOtherApps:"), static_cast<BOOL>(YES));
    msg<void>(program, sel_registerName("run"));
    shownEditor() = nullptr;
    inside.nativeEditor.close();
  }
  audio.stop();
  return shown ? 0 : 1;
}
}  // namespace standalone
}  // namespace gsdf
#endif
