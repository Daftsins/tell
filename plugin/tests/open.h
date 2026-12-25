// Opens a plugin that was built, for host.cpp and copies.cpp: a .clap, .vst3 or .component, wherever it lies
#pragma once
#include <gsdf/host.h>

#include <cstdio>
#include <cstdlib>
#include <memory>
#include <string>

static void stop(const std::string &why) { std::fprintf(stderr, "host: %s\n", why.c_str()); std::exit(1); }
#if defined(__APPLE__)
// An AU is found in a list that the Mac has of all that are installed. This puts one that isn't into it, for this program only
static void known(const gsdf::host::PluginDescription &d) {
  unsigned t = 0, s = 0, m = 0;
  if (!gsdf::host::detail::auParseId(d.id, &t, &s, &m)) stop("what is " + d.id);
  const std::string name = d.path.substr(d.path.find_last_of('/') + 1), inside = d.path + "/Contents/MacOS/" + name.substr(0, name.rfind('.'));
  void *lib = dlopen(inside.c_str(), RTLD_LOCAL | RTLD_NOW);
  const auto make = lib ? reinterpret_cast<AudioComponentFactoryFunction>(dlsym(lib, "GsdfAUFactory")) : nullptr;
  if (!make) stop("no AU in " + inside);
  const AudioComponentDescription what{t, s, m, 0, 0};
  if (!AudioComponentRegister(&what, CFSTR("Tell Examples: Small Echo"), 0x10000, make)) stop("the Mac doesn't take the AU");
}
#else
static void known(const gsdf::host::PluginDescription &) {}
#endif
static std::unique_ptr<gsdf::host::HostedPlugin> opened(const std::string &path) {
  const auto found = gsdf::host::describeFile(path);
  if (found.size() != 1) stop(path + " is no plugin");
  static const bool once = (found[0].format == "AU" ? known(found[0]) : void(), true);
  (void)once;
  auto x = gsdf::host::loadPlugin(found[0]);
  if (!x || !x->isValid()) stop(path + " doesn't load");
  return x;
}
