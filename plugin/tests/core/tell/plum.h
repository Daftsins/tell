// What `plum` does in a sound: beyond 1 it comes back down, and beyond -1 up. sin(x) is as steep as x at 0.
#pragma once
#include <cmath>

struct Plum {
  void prepare(double) {}
  void reset() noexcept {}
  double next(double x) noexcept { return std::sin(x); }
};
