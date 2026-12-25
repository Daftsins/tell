-- What reaper.sh does in REAPER, which runs this file when it opens. TELL_SESSION names a Lua file that gives
--   { to = FOLDER, media = WAV, seconds = N, steps = { { "bounce", "first" }, ... } }
-- The steps are below, in `does`. Each may wait: a DAW hands a turned knob to a plugin a little later, and draws
-- windows only between two calls of a script. What went wrong goes into FOLDER/said, and at the end `done`.
local SEP = package.config:sub(1, 1)                                  -- between folders: a backslash on Windows
local session = dofile(assert(os.getenv("TELL_SESSION")))
local said = assert(io.open(session.to .. SEP .. "said", "w"))
local function say(...) said:write(table.concat({ ... }, " "), "\n") said:flush() end
local function wait(seconds)
  local from = reaper.time_precise()
  while reaper.time_precise() - from < seconds do coroutine.yield() end
end

-- The three copies, each with other settings, as a DAW shows them
local COPIES = { { gap = 50, again = 80 }, { gap = 123, again = 77, bright = 5000, amount = 61 },
  { gap = 700, bright = 900, amount = 100 } }
-- A track of its own without any plugin. What comes out of it has to be what is on it, or REAPER didn't bounce right
local CONTROL = "control"
local NAME = { clap = "CLAP: Small Echo", vst3 = "VST3: Small Echo", au = "AU: Small Echo" }

local function each_copy(fn)
  for i = 0, reaper.CountTracks(0) - 1 do
    local track = reaper.GetTrack(0, i)
    local _, name = reaper.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
    fn(track, name)
  end
end
local function knobs(track, fn)                                      -- number and name of each place of the plugin
  for p = 0, reaper.TrackFX_GetNumParams(track, 0) - 1 do
    local _, name = reaper.TrackFX_GetParamName(track, 0, p, "")
    fn(p, name)
  end
end
local function save(path) reaper.Main_SaveProjectEx(0, path, 8) end  -- 8: it counts as saved

-- All that a hand could have moved: faders, switches, and each knob. Somebody may click into this REAPER by
-- accident, and then a bounce says nothing about the plugin. So it is looked at around each bounce
local function stands()
  local r = {}
  local function look(track)
    for _, key in ipairs { "D_VOL", "D_PAN", "D_WIDTH", "B_MUTE", "I_SOLO", "I_FXEN" } do
      r[#r + 1] = key .. " " .. reaper.GetMediaTrackInfo_Value(track, key) end
  end
  look(reaper.GetMasterTrack(0))
  each_copy(function(track, name)
    r[#r + 1] = "track " .. name
    look(track)
    knobs(track, function(p, knob) r[#r + 1] = knob .. " " .. reaper.TrackFX_GetParam(track, 0, p) end)
  end)
  return table.concat(r, "\n")
end
local stood
local function untouched()
  if stands() ~= stood then error("somebody changed the project. Run it again", 0) end
end

local does = {}
function does.make(format, path)
  reaper.Main_openProject("noprompt:" .. session.empty)
  reaper.GetSetProjectInfo(0, "PROJECT_SRATE", 48000, true)
  reaper.GetSetProjectInfo(0, "PROJECT_SRATE_USE", 1, true)
  for i = 1, #COPIES + 1 do
    local settings = COPIES[i]
    reaper.InsertTrackAtIndex(i - 1, false)
    local track = reaper.GetTrack(0, i - 1)
    reaper.GetSetMediaTrackInfo_String(track, "P_NAME", settings and tostring(i) or CONTROL, true)
    reaper.SetOnlyTrackSelected(track)
    reaper.SetEditCurPos(0, false, false)
    reaper.InsertMedia(session.media, 0)
    local item = assert(reaper.GetTrackMediaItem(track, 0), "nothing to play is on the track")
    for _, fade in ipairs { "D_FADEINLEN", "D_FADEOUTLEN" } do reaper.SetMediaItemInfo_Value(item, fade, 0) end
    if not settings then break end
    if reaper.TrackFX_AddByName(track, NAME[format], false, -1) ~= 0 then error(NAME[format] .. " doesn't load") end
    local turned = 0
    knobs(track, function(p, name)
      if not settings[name] then return end
      -- the number as a person types it, looked for between the least and the most: a VST3 has 0 to 1, the others
      -- the value
      local _, from, to = reaper.TrackFX_GetParam(track, 0, p)
      local ends = session.ends[name]
      reaper.TrackFX_SetParam(track, 0, p, from + (settings[name] - ends[1]) / (ends[2] - ends[1]) * (to - from))
      turned = turned + 1
    end)
    local want = 0
    for _ in pairs(settings) do want = want + 1 end
    if turned ~= want then error(("%d of %d knobs are there"):format(turned, want)) end
  end
  wait(0.5)
  save(path)
  stood = stands()
end
function does.open(path) reaper.Main_openProject("noprompt:" .. path) wait(0.5) stood = stands() end
function does.values(name)
  local f = assert(io.open(session.to .. SEP .. name, "w"))
  each_copy(function(track, copy)
    knobs(track, function(p, knob)
      local v = reaper.TrackFX_GetParam(track, 0, p)
      local _, shown = reaper.TrackFX_GetFormattedParamValue(track, 0, p, "")
      f:write(("%s %s = %.9g (%s)\n"):format(copy, knob, v, shown))
    end)
  end)
  f:close()
end
local function bounce(name)                                          -- a file for each track, NAME-TRACK.wav
  untouched()
  each_copy(function(track) reaper.SetTrackSelected(track, true) end)
  local function text(key, v) reaper.GetSetProjectInfo_String(0, key, v, true) end
  text("RENDER_FILE", session.to)
  text("RENDER_PATTERN", name .. "-$track")
  text("RENDER_FORMAT", "ZXZhdyAAAQ==")                              -- WAV with floats (the SDK's reaper-host-test.lua)
  for key, v in pairs { SETTINGS = 3, BOUNDSFLAG = 0, STARTPOS = 0, ENDPOS = session.seconds, SRATE = 48000,
    CHANNELS = 2, DITHER = 0, TAILFLAG = 0, ADDTOPROJ = 0 } do
    reaper.GetSetProjectInfo(0, "RENDER_" .. key, v, true)
  end
  -- REAPER takes what is on the tracks offline while it isn't in front, and this one is hidden. Then every track of a
  -- bounce is silent, with a plugin or without (tried on purpose, 2026-12-25). 40101: "Set all media online"
  reaper.Main_OnCommand(40101, 0)
  reaper.Main_OnCommand(42230, 0)                                    -- render with these settings, and close its window
  untouched()
end
local function bytes(path)
  local f = io.open(path, "rb")
  local all = f and f:read("a") or ""
  if f then f:close() end
  return all
end
-- The track without a plugin has to come out as what is on it, or this says nothing about the plugin
function does.bounce(name)
  local want = bytes(session.media):sub(45)                          -- behind the head that reaper.sh writes
  bounce(name)
  if not bytes(session.to .. SEP .. name .. "-" .. CONTROL .. ".wav"):find(want, 1, true) then
    error("the track without a plugin is wrong too, so this bounce says nothing about the plugin", 0)
  end
end
function does.without(copy)
  local gone
  each_copy(function(track, name) if name == copy then gone = track end end)
  untouched()
  reaper.DeleteTrack(assert(gone))
  stood = stands()
end
function does.put(from, to)                                          -- as an editor saves. It takes a second at most
  local f = assert(io.open(from, "rb"))
  local text = f:read("a")
  f:close()
  f = assert(io.open(to, "wb"))
  f:write(text)
  f:close()
  wait(2)
end
function does.windows(times)
  local track = reaper.GetTrack(0, 0)
  for i = 1, times do
    reaper.TrackFX_Show(track, 0, 3)                                 -- in a window of its own
    wait(0.3)
    local there = reaper.TrackFX_GetFloatingWindow(track, 0)
    reaper.TrackFX_Show(track, 0, 2)
    wait(0.2)
    if not there or reaper.TrackFX_GetFloatingWindow(track, 0) then error("the window, time " .. i) end
  end
end
function does.save(path) save(path) end

local work = coroutine.create(function()
  for i, step in ipairs(session.steps) do
    local ok, why = xpcall(does[step[1]], debug.traceback, step[2], step[3])
    if not ok then
      say("FAIL in REAPER, step", tostring(i), tostring(step[1]), tostring(step[2]) .. ":", tostring(why))
    end
  end
  save(session.to .. SEP .. "last.rpp")                                    -- or it asks when it ends
  say("done")
  reaper.Main_OnCommand(40004, 0)                                    -- quit
end)
local function on()
  local ok, why = coroutine.resume(work)
  if not ok then say("FAIL in REAPER:", tostring(why)) elseif coroutine.status(work) ~= "dead" then reaper.defer(on) end
end
on()
