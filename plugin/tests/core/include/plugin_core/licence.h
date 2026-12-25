// The licence of plumtree. It always says "demo", and then one second in 30 is silent. A real one would look at a file or
// ask a server in check(), which may take its time: it runs on a thread of its own.
#pragma once
#include <gsdf/license_slot.h>

#include <atomic>
#include <cstddef>

namespace plugin_core {
class Licence final : public gsdf::LicenseSlot {
public:
  gsdf::LicenseAnswer check() override { return {gsdf::LicenseStatus::Demo, "This is a demo of plumtree."}; }
  bool hasAudioHook() const override { return true; }
  void audioHook(gsdf::AudioBlock<float> &io, gsdf::LicenseStatus status) noexcept override {
    if (status != gsdf::LicenseStatus::Demo) return;
    // Counted over all copies in the process, since there is one slot for them. The slot isn't told the rate, so a second
    // is one at 48,000, the rate of core.sh
    constexpr unsigned long long SECOND = 48000;
    const std::size_t frames = io.getNumSamples();
    const unsigned long long from = count.fetch_add(frames, std::memory_order_relaxed);
    for (std::size_t i = 0; i < frames; ++i) {
      if ((from + i) % (30 * SECOND) < 29 * SECOND) continue;
      for (std::size_t c = 0; c < io.getNumChannels(); ++c) io.getChannelPointer(c)[i] = 0.0f;
    }
  }

private:
  std::atomic<unsigned long long> count{0};
};
inline Licence licence;
inline const bool registered = gsdf::registerLicenseSlot(licence);
}  // namespace plugin_core
