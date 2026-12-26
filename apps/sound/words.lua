-- The words of a sound: what comes in, what somebody turns, and what was a while ago. None of them does anything here.
-- Whoever has a line `every sample` gets a sound of its own from the compiler (compiler/sound/), which goes by the role
-- of each word (`sound`), and outside of one Tell tells them. What was made goes out when the program begins:
--   sound TEXT                            the Lua that plays it. compiler/sound/to_lua.lua says on top what is in it
--   knob NUMBER NAME KIND START FROM TO   one for each, in order. KIND: number, percent, time (seconds), yes (1 or 0)
local HINTS = {
  ["tanh saturate clip distortion overdrive"] = "Write `soft`, like: `sound = soft (sound * 3)`",
  ["lowpass lpf cutoff"] = "Write `last += (sound - last) * (follow 1000)`, with `last = 0` at the left edge.",
  ["delay buffer"] = "Write `memory`, like: `tape = memory 1s`, and `ago tape 300ms` for what was in it.",
  ["feedback"] = "Put a part of what comes out in again, like: `tape += sound + old * 40%`",
  ["output out input in1 in2 out1 out2 signal"] = "What comes in is `sound`, and what you give to `sound` goes out.",
  ["parameter param slider"] = "Write `knob`, like: `amount = knob 0.5 0 1`",
}
-- what no program ever gets to: there is no sound whose words are done one by one
local function nobody() end

return { name = "sound", kit = 3, goes_on = true, uses = { "library" }, setup = function(app)
  for names, says in pairs(HINTS) do app.hint { names = names, says = says } end
  app.sort { name = "memory" }
  app.setting { name = "sound", kind = "number", start = 0, whole = true, sound = "each side",
    help = "What comes in at this sample, and what you give it goes out. The left and the right side go through the "
      .. "lines by themselves, each with values of its own." }
  app.setting { name = "left", kind = "number", start = 0, whole = true, sound = "left side",
    help = "What comes in and goes out on the left. With `left` and `right` in place of `sound` the lines have both "
      .. "sides at once." }
  app.setting { name = "right", kind = "number", start = 0, whole = true, sound = "right side",
    help = "What comes in and goes out on the right." }

  app.word { name = "sample", help = "The time from one sample to the next. The lines under `every sample` are done "
      .. "anew for each one.", example = "passed += sample", gives = "time", sound = "turn", run = nobody }
  app.word { name = "knob", help = "A value to turn while the sound plays: where it begins, the least and the most. "
      .. "It goes to its new value in 20ms, so it doesn't click. `knob yes` is one to switch on and off.",
    example = { "amount = knob 0.5 0 1", "gap = knob 300ms 1ms 1s", "on = knob yes" },
    takes = { { "start", "number time yes or no" }, { "from", "number time", maybe = true },
      { "to", "number time", maybe = true } },
    gives = "number time yes or no", sound = "control", run = nobody }
  app.word { name = "memory", help = "Keeps what is put in with `+=`, for that long: at most 10s.",
    example = "tape = memory 1s", takes = { { "length", "time" } }, gives = "memory", sound = "store", run = nobody }
  app.word { name = "ago", help = "What was put into a memory that long before now. Between two samples it is on the "
      .. "straight line between them, and longer ago than the memory keeps it is the oldest.",
    example = "old = ago tape 300ms", takes = { { "memory", "memory" }, { "time", "time" } }, gives = "number",
    sound = "past", run = nobody }
  app.word { name = "follow", help = "How much of the way to go in one sample, so that all above so many Hz gets "
      .. "quieter.", example = "last += (sound - last) * (follow 1000)", takes = { { "pitch", "number" } },
    gives = "number", sound = "share", run = nobody }
  app.word { name = "soft", help = "Rounds off what is loud, so it never gets beyond 1.",
    example = "sound = soft (sound * 3)", takes = { { "number", "number" } }, gives = "number", sound = "softened",
    run = nobody }
  app.word { name = "noise", help = "A number by chance from -1 to 1, another one each time. It is the same each time "
      .. "the sound begins, and another on each side.", example = "sound += noise * 0.1", gives = "number",
    changes = "between", sound = "hiss", run = nobody }

  app.tells { name = "sound", takes = { { "text", "text" } } }
  app.tells { name = "knob", takes = { { "number", "number" }, { "name", "text" }, { "kind", "text" },
    { "start", "number" }, { "from", "number" }, { "to", "number" } } }
  local KIND = { ["number"] = "number", ["time"] = "time", ["yes or no"] = "yes" }
  app.on("start", function()
    local sound = app.sound()
    if not sound then return end
    app.tell("sound", sound.lua)
    for i, k in ipairs(sound.knobs) do
      app.tell("knob", i, k.name, k.percent and "percent" or KIND[k.kind], k.start, k.from, k.to) end
  end)
end }
