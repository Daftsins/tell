// What `warm` does in a sound: a gentle saturation, and then the DC that it makes is taken away.
#pragma once
#include <cmath>

struct Warm {
  // The curve is x / sqrt(1 + x * x), moved by LEAN, so one side is rounded off more than the other. That makes even
  // harmonics too, 2, 4, 6 ... times the pitch. It goes through 0, and there it is as steep as x itself:
  // the derivative of x / sqrt(1 + x * x) is (1 + x * x) to the power of -3/2.
  static constexpr double LEAN = 0.25;  // chosen 2026-12-24
  // y = x - last x + keep * last y, with keep = 1 - 2 pi f / rate for a small f: J. O. Smith, "Introduction to Digital
  // Filters with Audio Applications", DC Blocker, https://ccrma.stanford.edu/~jos/filters/DC_Blocker.html
  static constexpr double LOWEST = 10.0;  // f in Hz, below what anybody hears as a pitch (20 Hz): chosen 2026-12-24

  void prepare(double rate) {
    keep = 1.0 - 2.0 * 3.14159265358979323846 * LOWEST / rate;
    reset();
  }
  void reset() noexcept { last_in = last_out = 0.0; }
  double next(double x) noexcept {
    const double lean = 1.0 + LEAN * LEAN, moved = x + LEAN;
    const double curved = (moved / std::sqrt(1.0 + moved * moved) - LEAN / std::sqrt(lean)) * (lean * std::sqrt(lean));
    last_out = curved - last_in + keep * last_out;
    if (std::fabs(last_out) < 1e-20) last_out = 0.0;  // Tell's own `nothing` (to_cpp.lua): smaller ones are slow to count with
    last_in = curved;
    return last_out;
  }

private:
  double keep = 0.0, last_in = 0.0, last_out = 0.0;
};
