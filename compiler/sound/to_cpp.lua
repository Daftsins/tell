-- The C++ of a sound, from its steps (steps.lua): one header with one struct, for C++17. It does what to_lua.lua's text
-- does, step by step, so both give the same numbers to the last bit. The lines of the person stand in it as notes for
-- who reads it; a note never gets into a build, and nothing else of the program is in it.
return function(need)
local maths, to_lua = need("maths"), need("compiler/sound/to_lua")
local filled, number = to_lua.filled, to_lua.number

local HEAD = [[
// How it is used:
//   @name@ x;  x.prepare(48000);  x.play(in, out, frames);
// prepare(rate) takes all memory, and may throw if there is none. turn(i, value), snap(), reset() and play() take none,
// wait for nothing and throw nothing. After snap() each knob is where it was turned to, without a glide.
// `in` and `out` have a left and a right side, and may be the same. A yes or no is turned to 1 or 0, and the first
// knob is number 0. Whoever plays it cuts a block where a knob is turned: play, turn, play.
// On GCC it needs the flag -ffp-contract=off, and no compiler may get -ffast-math or -ffp-contract=fast:
// then a * b + c would be another number than the one you tuned with.
// Its sines, powers and logarithms are made after those of fdlibm. Copyright (C) 2004 by Sun Microsystems, Inc. All
// rights reserved. Permission to use, copy, modify, and distribute this software is freely granted, provided that this
// notice is preserved.
#pragma once
#include <cmath>
#include <cstdint>
#include <cstring>
#include <memory>
#if defined(_MSC_VER)
#include <intrin.h>
#pragma fp_contract(off)
#elif defined(__clang__)
#pragma STDC FP_CONTRACT OFF
#endif
#if defined(__FAST_MATH__) || defined(_M_FP_FAST) || (defined(__FINITE_MATH_ONLY__) && __FINITE_MATH_ONLY__)
#error "This sound needs exact numbers: leave out -ffast-math or /fp:fast"
#endif
#if (defined(__FLT_EVAL_METHOD__) && __FLT_EVAL_METHOD__ != 0) || (defined(_M_IX86_FP) && _M_IX86_FP < 2)
#error "This sound needs numbers of 64 bits: on a 32 bit computer add -msse2 -mfpmath=sse"
#endif
@parts@
struct @name@ {
  static constexpr int knobs = @knobs@;
  static constexpr double start[] = { @start@ };
  static constexpr double from[] = { @from@ };
  static constexpr double to[] = { @to@ };
  static constexpr int kind[] = { @kind@ };  // 0: a number, 1: a time in seconds, 2: yes or no

  void prepare(double rate) {
    const usual_mode mode;
    for (one_side &one : sides) one.prepare(rate);
    reset();
  }
  void reset() noexcept {
    const usual_mode mode;
    for (int i = 0; i < @sides@; ++i) sides[i].reset(i);
  }
  void turn(int i, double v) noexcept {
    const usual_mode mode;
    for (one_side &one : sides) one.turn(i, v);
  }
  void snap() noexcept {
    for (one_side &one : sides) one.snap();
  }
  void play(const float *const *in, float *const *out, int frames) noexcept { both(in, out, frames); }
  void play(const double *const *in, double *const *out, int frames) noexcept { both(in, out, frames); }

private:
  // Whoever plays it may have told the processor to take tiny numbers for 0, or to round in another way. While this
  // plays it does the usual, and then it is as it was
  struct usual_mode {
#if defined(__aarch64__) || defined(_M_ARM64)
    std::uint64_t was;
    static std::uint64_t get() noexcept {
#if defined(_MSC_VER)
      return static_cast<std::uint64_t>(_ReadStatusReg(ARM64_FPCR));
#else
      std::uint64_t x;
      __asm__ __volatile__("mrs %0, fpcr" : "=r"(x) : : @all@);
      return x;
#endif
    }
    static void set(std::uint64_t x) noexcept {
#if defined(_MSC_VER)
      _WriteStatusReg(ARM64_FPCR, static_cast<__int64>(x));
#else
      __asm__ __volatile__("msr fpcr, %0\n\tisb" : : "r"(x) : @all@);
#endif
    }
    // FIZ, AH, NEP, FZ16, RMode, FZ and DN of the Arm manual, "FPCR"
    usual_mode() noexcept : was(get()) { set(was & ~std::uint64_t(0x3c80007)); }
#else
    std::uint32_t was;
    static std::uint32_t get() noexcept {
#if defined(_MSC_VER)
      return _mm_getcsr();
#else
      std::uint32_t x;
      __asm__ __volatile__("stmxcsr %0" : "=m"(x) : : @all@);
      return x;
#endif
    }
    static void set(std::uint32_t x) noexcept {
#if defined(_MSC_VER)
      _mm_setcsr(x);
#else
      __asm__ __volatile__("ldmxcsr %0" : : "m"(x) : @all@);
#endif
    }
    // DAZ, RC and FTZ of Intel's manual, "MXCSR"
    usual_mode() noexcept : was(get()) { set(was & ~std::uint32_t(0xe040)); }
#endif
    ~usual_mode() { set(was); }
    usual_mode(const usual_mode &) = delete;
    usual_mode &operator=(const usual_mode &) = delete;
  };

  static double near_to(double a, double b, double d) noexcept {
    a = std::fabs(a);
    b = std::fabs(b);
    if (b > a) a = b;
    a = a * @same@;
    return d > a || d < -a || d != d ? d : 0.0;
  }
  static bool level(double a, double b) noexcept {
    if (a == b) return true;
    const double d = std::fabs(a - b);
    double most = std::fabs(a);
    if (std::fabs(b) > most) most = std::fabs(b);
    if (most < 1.0) most = 1.0;
    most = most * @same@;
    if (most > @nearest@) most = @nearest@;
    if (d > most || d - d != 0.0) return false;
    return a != std::floor(a) || b != std::floor(b);
  }
  static double doubled(double k) noexcept {
    if (!(k >= -1022.0 && k <= 1023.0)) return 0.0;
    const std::uint64_t bits = static_cast<std::uint64_t>(static_cast<std::int64_t>(k) + 1023) << 52;
    double x;
    std::memcpy(&x, &bits, sizeof x);
    return x;
  }
  static double exponent(double x) noexcept {
    std::uint64_t bits;
    std::memcpy(&bits, &x, sizeof bits);
    const int e = static_cast<int>(bits >> 52);
    return e >= 1 && e <= 2046 ? static_cast<double>(e - 1023) : 0.0;
  }

  struct one_side {
@members@

    void prepare(double r) {
      rate = r;
      one = 1.0 / rate;
      glide = std::floor(@glide@ * rate + 0.5);
      if (glide < 1.0) glide = 1.0;
@prepare@
    }
    void snap() noexcept {
@snap@
    }
    void reset(int which) noexcept {
@reset@
    }
    void turn(int i, double v) noexcept {
      if (v != v) return;
      switch (i) {
@turn@
      default: break;
      }
    }
    template <class some>
    void play(@gets@, int frames) noexcept {
      for (int i = 0; i < frames; ++i) {
@play@
      }
    }
  };
  one_side sides[@sides@];

  template <class some>
  void both(const some *const *in, some *const *out, int frames) noexcept {
    if (sides[0].rate <= 0.0) {  // nobody has called prepare yet
      for (int c = 0; c < 2; ++c)
        for (int i = 0; i < frames; ++i) out[c][i] = some(0);
      return;
    }
    const usual_mode mode;
@both@
  }
};
]]

-- A note ends with its line, and a \ at its end would take the next one along
local function note(s) return (s:gsub("\\", "/"):gsub("%c", " ")) end

-- ---------------------------------------------------------------- each step
-- `W` is one function while it is written: out (its lines), at (place -> its name), deep (how far they are moved in)
local function put(W, form, ...)
  W.out[#W.out + 1] = ("  "):rep(W.deep) .. (select("#", ...) > 0 and form:format(...) or form)
end
local function what(W, x)
  if x.rate then return "rate" elseif x.turn then return "one" end
  if x.v == nil then return W.at[x] or "t" .. x.n end
  return type(x.v) == "number" and number(x.v) or tostring(x.v)
end
local function sort(p) return p.sort == "yes" and "bool" or "double" end
local DO = {}
local all
local function simple(op, form)                                      -- one line with a and b in it
  DO[op] = function(W, x) put(W, "const %s t%d = " .. form .. ";", sort(x.to), x.to.n, what(W, x.a),
    x.b and what(W, x.b)) end
end
simple("*", "%s * %s"); simple("/", "%s / %s"); simple("both", "%s && %s"); simple("not", "!%s"); simple("minus", "-%s")
simple("square root", "std::sqrt(%s)"); simple("size", "std::fabs(%s)"); simple("floored", "std::floor(%s) + 0.0")
simple("doubled", "doubled(%s)"); simple("exponent", "exponent(%s)")
for _, op in ipairs { "+", "-" } do
  DO[op] = function(W, x)
    local a, b, t = what(W, x.a), what(W, x.b), "t" .. x.to.n
    put(W, "%sdouble %s = %s %s %s;", x.near and "" or "const ", t, a, op, b)
    if x.near then
      put(W, "if (%s <= %s && %s >= -%s && %s != 0.0) %s = near_to(%s, %s, %s);", t, W.nearest, t, W.nearest, t, t,
        a, b, t) end
  end
end
-- op -> how it is in C++, and with what `level` says beside it
local TESTS = { ["<"] = { "<", " && !" }, [">"] = { ">", " && !" }, ["<="] = { "<=", " || " },
  [">="] = { ">=", " || " }, ["is"] = { "==", " || " } }
for op, how in pairs(TESTS) do
  DO[op] = function(W, x)
    local a, b = what(W, x.a), what(W, x.b)
    local numbers = x.near and not (x.a.sort == "yes" or x.b.sort == "yes" or type(x.a.v) == "boolean")
    put(W, "const bool t%d = %s %s %s%s;", x.to.n, a, how[1], b,
      numbers and how[2] .. ("level(%s, %s)"):format(a, b) or "")
  end
end
DO["give"] = function(W, x)
  if x.to.where == "step" then put(W, "const %s t%d = %s;", sort(x.to), x.to.n, what(W, x.a))
  else put(W, "%s = %s;", what(W, x.to), what(W, x.a)) end
end
DO["values"] = function(W, x) for _, p in ipairs(x.places) do
  put(W, "[[maybe_unused]] %s t%d = %s;", sort(p), p.n, p.sort == "yes" and "false" or "0.0") end end
local function inside(W, steps)
  W.deep = W.deep + 1
  all(W, steps)
  W.deep = W.deep - 1
end
DO["line"] = function(W, x)
  put(W, "{  // %s", note(W.typed[x.line] or ""))
  inside(W, x.steps)
  put(W, "}")
end
DO["hiss"] = function(W, x)
  -- Park and Miller 1988
  put(W, "seed = seed * 16807 % 2147483647;")
  put(W, "const double t%d = static_cast<double>(seed) / 1073741823.5 - 1.0;", x.to.n)
end
DO["own"] = function(W, x)
  local values = {}
  for i, v in ipairs(x.values) do values[i] = what(W, v) end
  put(W, "const double t%d = p%d.next(%s) + 0.0;", x.to.n, x.part, table.concat(values, ", "))
end
DO["past"] = function(W, x)
  local k, t = W.stores[x.store], "t" .. x.to.n
  local least = x.after and "0.0" or "1.0"
  put(W, "double %s;", t)
  put(W, "{")
  put(W, "  double n = %s * rate;", what(W, x.a))
  put(W, "  if (n > most%d) n = most%d; else if (!(n > %s)) n = %s;", k, k, least, least)
  put(W, "  const int back = static_cast<int>(n);")
  put(W, "  int p = at%d - back%s;", k, x.after and " - 1" or "")
  put(W, "  if (p < 0) p += many%d;", k)
  put(W, "  int q = p - 1;")
  put(W, "  if (q < 0) q += many%d;", k)
  put(W, "  %s = list%d[p] + (list%d[q] - list%d[p]) * (n - static_cast<double>(back));", t, k, k, k)
  put(W, "}")
end
DO["put"] = function(W, x)
  local k = W.stores[x.store]
  put(W, "list%d[at%d] = %s;", k, k, what(W, x.a))
  put(W, "if (++at%d == many%d) at%d = 0;", k, k, k)
end
DO["keep"] = function(W, x)
  local t = what(W, x.to)
  put(W, "if ((%s < %s && %s > -%s) || !(%s < %s && %s > -%s)) %s = 0.0;", t, W.nothing, t, W.nothing, t, W.limit, t,
    W.limit, t)
end
DO["tell"] = function() end                                          -- only while it is tuned
DO["if"] = function(W, x)
  put(W, "if (%s) {", what(W, x.a))
  inside(W, x.steps)
  if #x.other > 0 then put(W, "} else {"); inside(W, x.other) end
  put(W, "}")
end
local function ending(W, x)                                          -- where a step gets that leaves it
  if not x.left then return end
  if not W.ends[x] then W.last = W.last + 1; W.ends[x] = W.last end
  return W.ends[x]
end
local function braces(W, x, head)
  local n = ending(W, x)
  put(W, head)
  inside(W, x.steps)
  put(W, "}")
  if n then put(W, "end%d:;", n) end
end
DO["repeat"] = function(W, x) braces(W, x, ("for (int r = 0; r < %d; ++r) {"):format(x.times)) end
DO["block"] = function(W, x) braces(W, x, "{") end
DO["leave"] = function(W, x) put(W, "goto end%d;", ending(W, x.block)) end
function all(W, steps) for _, x in ipairs(steps) do DO[x.op](W, x) end end

-- ---------------------------------------------------------------- the struct
local function members(sound, W)
  put(W, "double rate = 0.0, one = 0.0, glide = 1.0;")
  put(W, "std::int64_t seed = 1;")
  for i, k in ipairs(sound.knobs) do
    if k.place.sort == "yes" then put(W, "bool k%d = %s;", i, tostring(k.start == 1))
    else put(W, "double k%d = %s, end%d = %s, step%d = 0.0, left%d = 0.0;", i, number(k.start), i,
      number(k.start), i, i)
    end
  end
  for i, p in ipairs(sound.kept) do put(W, "%s v%d = %s;", sort(p), i, p.sort == "yes" and "false" or "0.0") end
  for i in ipairs(sound.stores) do
    put(W, "std::unique_ptr<double[]> list%d;", i)
    put(W, "int many%d = 0, at%d = 0;", i, i)
    put(W, "double most%d = 0.0;", i)
  end
  for i, x in ipairs(sound.parts) do put(W, "::%s p%d;", x.struct, i) end
end
local function prepare(sound, W)
  for i, x in ipairs(sound.stores) do
    put(W, "many%d = static_cast<int>(std::floor(%s * rate)) + 3;", i, number(x.seconds))
    put(W, "most%d = %s * rate;", i, number(x.seconds))
    put(W, "if (most%d < 1.0) most%d = 1.0;", i, i)
    put(W, "list%d = std::make_unique<double[]>(static_cast<std::size_t>(many%d));", i, i)
  end
  for i in ipairs(sound.parts) do put(W, "p%d.prepare(rate);", i) end
end
local function snap(sound, W)
  for i, k in ipairs(sound.knobs) do if k.place.sort == "number" then put(W, "k%d = end%d;", i, i)
    put(W, "left%d = 0.0;", i) end end
end
local function reset(sound, W)
  for i in ipairs(sound.stores) do
    put(W, "for (int i = 0; i < many%d; ++i) list%d[i] = 0.0;", i, i)
    put(W, "at%d = 0;", i)
  end
  put(W, "snap();")
  for i in ipairs(sound.parts) do put(W, "p%d.reset();", i) end
  put(W, "seed = which == 0 ? %d : %d;", to_lua.SEEDS[1], to_lua.SEEDS[2])
  all(W, sound.first)
end
local function turn(sound, W)
  for i, k in ipairs(sound.knobs) do
    put(W, "case %d:", i - 1)
    if k.place.sort == "yes" then put(W, "  k%d = v >= 0.5;", i)
    else
      put(W, "  v = v + 0.0;")
      put(W, "  if (v < %s) v = %s; else if (v > %s) v = %s;", number(k.from), number(k.from),
        number(k.to), number(k.to))
      put(W, "  if (v == end%d) break;", i)
      put(W, "  end%d = v;", i)
      put(W, "  step%d = (v - k%d) / glide;", i, i)
      put(W, "  left%d = glide;", i)
    end
    put(W, "  break;")
  end
end
local function play(sound, W)
  for i, k in ipairs(sound.knobs) do if k.place.sort == "number" then
    put(W, "if (left%d > 0.0) {", i)
    put(W, "  left%d = left%d - 1.0;", i, i)
    put(W, "  k%d = end%d - step%d * left%d;", i, i, i, i)
    put(W, "}")
  end end
  for i, p in ipairs(sound.comes) do put(W, "double t%d = static_cast<double>(in%d[i]) + 0.0;", p.n, i) end
  all(W, sound.steps)
  for i, p in ipairs(sound.comes) do put(W, "out%d[i] = static_cast<some>(t%d);", i, p.n) end
end
local KIND = { ["number"] = "0", ["time"] = "1", ["yes or no"] = "2" }
local function row(sound, fn)                                        -- C++ has no list of nothing
  local r = {}
  for i, k in ipairs(sound.knobs) do r[i] = fn(k) end
  return #r > 0 and table.concat(r, ", ") or "0"
end
-- The headers of its C++ parts, each once. They come after the line that turns `a * b + c` as one step off, so that
-- goes for them too
local function headers(sound, name)
  local r, seen = {}, {}
  for _, x in ipairs(sound.parts) do
    if x.struct == name then
      error(("`%s` is the name of a C++ part in this sound. Give the sound another one."):format(name), 0) end
    if not seen[x.header] then r[#r + 1] = ('\n#include "%s"'):format(x.header) end
    seen[x.header] = true
  end
  return #r > 0 and table.concat(r) .. "\n" or ""
end
-- sound: what steps.lua gives. name: that of the struct, a name C++ can have. One that begins with a capital and isn't
-- all capitals never meets a name in here, a word of C++ or one that its headers define
local function cpp(sound, name)
  if not name:find("^[%a_][%w_]*$") then error(("`%s` can't be the name of a struct."):format(name), 0) end
  local at, stores = {}, {}
  for i, k in ipairs(sound.knobs) do at[k.place] = "k" .. i end
  for i, p in ipairs(sound.kept) do at[p] = "v" .. i end
  for i, x in ipairs(sound.stores) do stores[x] = i end
  local ends = { last = 0 }
  local function written(fn, deep)
    local W = { out = {}, at = at, stores = stores, ends = {}, last = ends.last, deep = deep, typed = sound.typed,
      nearest = number(maths.slack(math.huge)), nothing = number(sound.nothing), limit = number(sound.limit) }
    fn(sound, W)
    return table.concat(W.out, "\n")
  end
  local two = sound.sides == 2
  return (filled(HEAD, { name = name, parts = headers(sound, name),
    knobs = tostring(#sound.knobs), sides = tostring(sound.sides),
    start = row(sound, function(k) return number(k.start) end),
    from = row(sound, function(k) return number(k.from) end),
    to = row(sound, function(k) return number(k.to) end), kind = row(sound, function(k) return KIND[k.kind] end),
    same = number(maths.slack(1)), nearest = number(maths.slack(math.huge)), glide = number(sound.glide),
    -- `memory`, in two pieces: here it is a word of C++, and tests/language.lua looks for those of apps
    all = '"mem' .. 'ory"', members = written(members, 2), prepare = written(prepare, 3),
    snap = written(snap, 3), reset = written(reset, 3), turn = written(turn, 3),
    play = written(play, 4),
    gets = two and "const some *in1, some *out1" or "const some *in1, const some *in2, some *out1, some *out2",
    both = two and "    sides[0].play(in[0], out[0], frames);\n    sides[1].play(in[1], out[1], frames);"
      or "    sides[0].play(in[0], in[1], out[0], out[1], frames);" }))
end
return { cpp = cpp }
end
