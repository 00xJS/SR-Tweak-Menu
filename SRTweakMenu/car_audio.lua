-- SR Tweak Menu - Locked Cars: GTA V's car sounds, by the kind of car (build_gta_sfx.py makes the
-- gta_sfx folder). The game can't play a file of ours, so music_player.dll does, from a mailbox:
-- 64 bytes for each channel at 0x00F03500: +0 seq (bumped for each command), +4 command (1 play,
-- 2 play looping, 3 stop, 4 volume), +8 f32 volume 0 to 1, +12 the file's name, +60 f32 pan (-1 all
-- left, 1 all right). +0x4FC says it's there.
-- The Inner Circle phone has a slot of its own after them (0x00F03680, ready at +0x4F8): A.phone.
-- Every call says whether it played, so the caller can use Saints Row's own sound instead.

local r32, w8, w32, wf = wml.read_u32, wml.write_u8, wml.write_u32, wml.write_f32

local A = { ALARM = 0, ONE_SHOT = 1, WIRES = 2, GLASS = 3, random = math.random }
local BOX = 0x00F03000
local READY, SFX, SLOT, SAYS_READY = BOX + 0x4FC, BOX + 0x500, 64, 0x53465831
local seq = {}
local known = {}

-- How long the starter turns over (build_gta_sfx.py has the same).
local CRANK = { small = 0.9, muscle = 1.0, sports = 0.7, luxury = 0.8, suv = 1.1, van = 1.2, truck = 1.4 }
local TRUNK = { small = "small", muscle = "muscle", sports = "sports", luxury = "sports", suv = "van", van = "van", truck = "truck" }
local ALARMS, GLASSES, SPUTTERS, WIRE_SPARKS = 6, 6, 5, 6

function A.exists(name)
  if known[name] == nil then
    local f = io.open(tostring(wml.mod_folder) .. "/gta_sfx/" .. name, "rb")
    known[name] = f ~= nil
    if f then f:close() end
  end
  return known[name]
end

function A.ready() return r32(READY) == SAYS_READY end

local function send(channel, command, name, volume, pan)
  local at = SFX + channel * SLOT
  if name then
    for i = 1, 47 do w8(at + 11 + i, name:byte(i) or 0) end
    w8(at + 59, 0)
  end
  wf(at + 8, volume or 1)
  wf(at + 60, pan or 0)
  w32(at + 4, command)
  seq[channel] = (seq[channel] or 0) + 1
  w32(at, seq[channel])
end

function A.play(channel, name, volume, loop, pan)
  if not A.ready() or not A.exists(name) then return false end
  send(channel, loop and 2 or 1, name, volume, pan)
  return true
end
function A.stop(channel) if A.ready() then send(channel, 3) end end
-- The phone's one small speaker: a new sound cuts off the last.
local PHONE, PHONE_READY, SAYS_PHONE = 6, BOX + 0x4F8, 0x50484E31
function A.phone(name, volume)
  if r32(PHONE_READY) ~= SAYS_PHONE or not A.exists(name) then return false end
  send(PHONE, 1, name, volume)
  return true
end
function A.volume(channel, volume, pan) if A.ready() then send(channel, 4, nil, volume, pan) end end

-- Which ear a sound at (x, z) is in, from the camera at (cx, cz) with its right along (rx, rz):
-- -1 all left, 1 all right. Close by it's all round you, so it eases to the middle.
function A.pan(cx, cz, rx, rz, x, z)
  local dx, dz = x - cx, z - cz
  local d, r = math.sqrt(dx * dx + dz * dz), math.sqrt(rx * rx + rz * rz)
  if d < 0.5 or r < 0.01 or d ~= d or r ~= r then return 0 end
  local side = (dx * rx + dz * rz) / (d * r)
  return math.max(-1, math.min(1, side)) * math.min(1, d / 4)
end

-- What kind of car a model is.
function A.class(model)
  local m = (model or ""):lower()
  if m:find("^truck") or m:find("bulldozer") or m:find("backhoe") or m:find("forklift") or m:find("dlvry") or m:find("garbage") then return "truck" end
  if m:find("^suv") or m:find("^wagon") then return "suv" end
  if m:find("^van") or m:find("^minivan") or m:find("bus") or m:find("ambulance") or m:find("hearse") then return "van" end
  if m:find("exo") or m:find("sport") then return "sports" end
  if m:find("muscle") or m:find("lowrider") or m:find("classic") then return "muscle" end
  if m:find("luxury") or m:find("limo") then return "luxury" end
  return "small"
end

-- The starter turning over till it catches. Returns how long that takes, or nil if it didn't play.
function A.start(model)
  local kind = A.class(model)
  if A.play(A.ONE_SHOT, "start_" .. kind .. ".wav", 1, false) then return CRANK[kind] end
  return nil
end
-- One spark of the wires (the caller keeps them apart).
function A.wire(model)
  return A.play(A.WIRES, "wire_" .. A.class(model) .. "_" .. A.random(WIRE_SPARKS) .. ".wav", 0.85, false)
end
function A.sputter() return A.play(A.ONE_SHOT, "sputter_" .. A.random(SPUTTERS) .. ".wav", 1, false) end
function A.glass() return A.play(A.GLASS, "glass_" .. A.random(GLASSES) .. ".wav", 1, false) end
-- which: "open" or "close".
function A.trunk(model, which) return A.play(A.ONE_SHOT, "trunk_" .. which .. "_" .. TRUNK[A.class(model)] .. ".wav", 0.9, false) end
function A.alarm_file() return "alarm_" .. A.random(ALARMS) .. ".wav" end
-- The Slim Jim: a jiggle of the bar now and then (on the wires' channel: there are no wires while you jimmy), a catch
-- giving, and the lock popping up.
local JIGGLES = 8
function A.jim(volume) return A.play(A.WIRES, "jim_" .. A.random(JIGGLES) .. ".wav", volume or 0.8, false) end
function A.jim_catch() return A.play(A.ONE_SHOT, "jim_catch.wav", 0.95, false) end
function A.jim_open() return A.play(A.ONE_SHOT, "jim_open.wav", 1, false) end

-- Both aim modes use one loop and a separate channel for transitions.
function A.bullet(state, active)
  local channel, cue = 4, 5
  if active and state.audio_active and not state.audio_low and (state.meter or 1) < .25 then
    state.audio_low = true
    A.play(cue, "srt_bt_low.wav", .8, false)
  end
  if active == state.audio_active then return end
  if active then
    if A.play(channel, "srt_bullet_time.wav", .62, true) then
      state.audio_active, state.audio_low = true, false
      A.play(cue, "srt_bt_in.wav", .85, false)
    end
  elseif state.audio_active then
    A.stop(channel)
    A.play(cue, "srt_bt_out.wav", .85, false)
    state.audio_active = false
  end
end

return A
