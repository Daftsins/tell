// The `warm` of plumtree, in the place of the one that a plugin has: harder, and the same on both sides, so there is no DC.
#pragma once
#include <cmath>

struct Warm {
  void prepare(double) {}
  void reset() noexcept {}
  double next(double x) noexcept { return x / (1.0 + std::fabs(x)); }  // as steep as x at 0, and never beyond 1
};
