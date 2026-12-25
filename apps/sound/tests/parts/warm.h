// A C++ part for the tests, as KIT.md wants one ("A word made of C++"): what is loud gets rounded off, a little of what came 10 ms before comes along, and
// what stands still goes away. Made up, and nobody has to like how it sounds. It has some of all that can go wrong: memory, values that are kept, and
// sums like a * b + c, which come out otherwise if a compiler rounds them only once.
#pragma once
#include <cmath>
#include <cstddef>
#include <memory>

struct Warm {
  void prepare(double rate) {
    many = static_cast<std::size_t>(rate * 0.01) + 1;
    list = std::make_unique<double[]>(many);
    part = 1.0 / (rate * 0.005);
    reset();
  }
  void reset() noexcept {
    for (std::size_t i = 0; i < many; ++i) list[i] = 0.0;
    at = 0;
    still = 0.0;
  }
  double next(double x, double strength) noexcept {
    const double loud = x * strength + list[at] * 0.3;
    const double round = loud / (1.0 + std::fabs(loud));
    list[at] = round;
    if (++at == many) at = 0;
    still = still + (round - still) * part;
    return round - still;
  }

private:
  std::unique_ptr<double[]> list;
  std::size_t many = 0, at = 0;
  double part = 0.0, still = 0.0;
};
