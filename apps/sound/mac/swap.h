// One thing that plays, exchanged for another while it plays. One thread has it made and frees it (the host's own), and one plays it (all with
// ON_AUDIO). None waits for the other: what comes next lies in one place, what is done with in another, and each place is emptied by whom it is for.
#pragma once
#include "live.h"
#include <algorithm>
#include <atomic>
#include <cmath>
#include <memory>

inline long samples_in(double seconds, double rate) { return std::lround(seconds * rate); }

/// From 0 to 1 and back in so many samples, in a straight line
struct Ramp {
    long length, at = 0;
    double next(bool up) ON_AUDIO {
        at = up ? std::min(at + 1, length) : std::max(at - 1, 0L);
        return length > 0 ? double(at) / double(length) : up ? 1.0 : 0.0;
    }
};

template <class T> class Swap {
public:
    Swap(long length, std::unique_ptr<T> first) : cross{length, length}, now(first.release()) {}
    ~Swap() { delete now; delete old; delete coming.load(); delete done.load(); }
    Swap(const Swap &) = delete;
    Swap &operator=(const Swap &) = delete;

    // ------------------------------------------------------------ the host's side
    void offer(std::unique_ptr<T> x) { delete coming.exchange(x.release(), std::memory_order_acq_rel); }      // of two that come one after the other only the second is taken
    void tidy() { delete done.exchange(nullptr, std::memory_order_acquire); }
    void settle() {                                                 // only while nobody plays it: it is there at once
        tidy(); delete old; old = nullptr; cross.at = cross.length;
        if (T *x = coming.exchange(nullptr, std::memory_order_acquire)) { delete now; now = x; }
    }

    // ------------------------------------------------------------ the audio thread's side
    /// at the beginning of a block. The next one is only taken when the last fade is over and what it left behind has a place
    void take() ON_AUDIO {
        if (crosses()) return;
        if (old) {
            T *empty = nullptr;
            if (!done.compare_exchange_strong(empty, old, std::memory_order_release, std::memory_order_relaxed)) return;
            old = nullptr;
        }
        if (T *x = coming.exchange(nullptr, std::memory_order_acquire)) { old = now; now = x; cross.at = 0; }
    }
    /// what waits is there at once, without a fade: for a moment at which nothing sounds on anyway
    void take_now() ON_AUDIO { cross.at = cross.length; take(); cross.at = cross.length; }
    bool crosses() const ON_AUDIO { return cross.at < cross.length; }
    double share() ON_AUDIO { return cross.next(true); }            // how much of the new one there is, for each sample. The rest is the old one's
    T &playing() const ON_AUDIO { return *now; }
    T *leaving() const ON_AUDIO { return crosses() ? old : nullptr; }
private:
    Ramp cross;
    T *now, *old = nullptr;
    std::atomic<T *> coming{nullptr}, done{nullptr};
    static_assert(std::atomic<T *>::is_always_lock_free);
};
