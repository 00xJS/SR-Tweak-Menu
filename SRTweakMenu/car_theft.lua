-- SR Tweak Menu - Locked Cars: one switch on the Weapons tab, separate from Limited Weapons.
--
--  * Almost every parked car is locked. At the door: pick the lock (a lockpick and a minigame)
--    or smash the window. A smashed window or a broken pick sets off the alarm. Police within
--    30 m of you in that car then come after you, once: lose them and it's just a car again.
--  * A car you've got into still has to be started: hotwire it, or search it for the keys. Its
--    lights and engine stay off until then. A hotwire that goes wrong sets off the alarm.
--  * An alarm rings from where the car is until the car's started, and 12 s after that:
--    quieter the further off (and nothing at all a long way off, though it's still going), in the
--    ear on its side. One set off by a pick or a hotwire gone wrong builds notoriety while it
--    rings, until you're 20 m away.
--  * Started: the pad shakes with the starter, thumps as it catches, and settles.
--  * Its trunk stays shut until the lock is picked, or the car smashed into and started.
--  * Being seen at any of this is car_witness.lua's.
--  * Lockpicks stay out of sight on your character. They come from trunks, store robberies,
--    and now and then from taking or defending a neighborhood.
--
-- The game has no locks of its own to use, so this hides Y from the game at a locked car and
-- presses it for you once you're through. It fails open: in a mission, at a car it can't be
-- sure about (moving, someone in it, yours), or after any error, cars are simply open.
-- Each car's state is by handle and model, so a recycled handle can't inherit it, and a load
-- forgets them all.

local G = require("game")
local UI = require("gameui")
local B = require("loadout_ledger")
local Y = require("loadout_ui")
local PROBE = require("loadout_probe")
local FREECAM = require("freecam")
local GAME = require("car_theft_game")
local W = require("car_witness")
local SOUNDS = require("car_sounds")
local AUDIO = require("car_audio")
local r8, r32, rf, w32 = wml.read_u8, wml.read_u32, wml.read_f32, wml.write_u32
local S = wml.setting

local T = { random = math.random }
local F, MENU, L, PAD
local PLAY_SOUND = 0x82287FC0
-- Only the game's own one-shots. Some of its effects (sparks, the truck hotwire, the ambient alarms)
-- loop for ever once started, and this call has no way to stop them: those sounds are car_audio.lua's.
local GLASS_CUE, UNLOCK_CUE, FOUND_CUE = "GLASS_SHATTER", "SYS_UNLOCK_GENERAL", "SYS_KEYPAD_MOVE"
local LOCKED = 0.95                     -- of 1: below this it's locked, above it fully open
local KEYS_INSIDE = 0.4                 -- how often a search finds the keys
local SHORTS_ALLOWED = 2                -- hotwires gone wrong before the wires are past it
-- (a lockpick's spot is a little tighter than the Slim Jim's: picks are commoner, and quieter)
local TOLERANCE = { regular = 0.095, gang = 0.08, police = 0.065 }
local PINS = { regular = 3, gang = 4, police = 5 }
local NO_LOCK = { sp_forklift01 = true, sp_bagcart01 = true, sp_bagtrailer01 = true, sp_eltrain_01 = true,
  sp_trailer_box01 = true, sp_trailer_carri01 = true, sp_trailer_tank1 = true, heli_4dr_police01 = true }
local REWARD_CHANCE = 0.5
local CRIB_RADIUS = 25                  -- metres: what's parked at your crib is yours
local RUN_AWAY = 20                     -- metres from a ringing car before notoriety stops building
local HEAT_SECONDS = 28                 -- to build one level of it
-- What you're seen doing (emotes.lua's names): a lock is picked like dialling a safe; a broken
-- pick now and then makes you jump, rooted to the spot for a moment; a window's punched in, or
-- now and then kicked, and you stay put till it's landed.
local PICK_ANIM, STARTLE_ANIM, PUNCH_ANIM, KICK_ANIM = "dial safe combo", "react car wreck", "punch R 1", "kick door"
-- A Slim Jim down the window: the sitting dealer's hand-off, worked at the door (its prop, the
-- Slim Jim itself, is held only in this move: the SRT_SlimJim set, patch.lua). The lockpick's pop-up: rock the
-- stick over the hidden spot and jimmy it; each catch gives 10-15% at once (car_theft_game.lua slimjim), the pad
-- rumbling harder for a stiff one. Each is good for 8 cars, and any go can snap it partway (15%: loadout_ledger.lua).
-- On the keyboard: A / D find the spot, Q and E tapped in turn jimmy it, and the pop-up names how hard to go.
local JIM_ANIM = "sit Deal Drugs"
-- The Slim Jim's own move (assets/slim_jim, export_jim_anim.py), one take per body build, each in a set of the
-- mod's own (patch.lua JIM_TAKES) over an unused PML1 walk/run file. Times in the take's frames (30 a second):
-- the pry loop (JIM_LOOP frames) ends at JIM_END and is played again, the action's track time put back a loop,
-- until the meter is full; the lock catches at JIM_CAUGHT, the Slim Jim is in the back pocket and the hand on its
-- way back at JIM_FREE, and the take ends at JIM_FRAMES. At JIM_FREE the player is let go without stopping the take
-- (the game blends from it into the player's own stance, whichever they chose) and the game's own get-in starts
-- at once: no standing about, so no idle plays. Track time: 4800 a second (0x826F4438: +12 time, +8 the
-- time before, the action's handle at human+760 = index | id << 8, 0x826F46D0).
-- 2.6.134: one take per window height, each built for a middling build (Muscle .75, Fat .5), so it fits every
-- body: low cars (compacts, sports cars: a 0.74 m seal), cars (1.00) and tall ones (SUVs, vans, pickups: 1.24).
-- Before, the takes were per build (stock and Fat) for a 1.00 m seal, and 2.6.133 added the tall one.
local JIM_TAKES = {
  low = { "SRT_SlimJim_Low", "pml1_bs_run_e" },
  mid = { "SRT_SlimJim", "pml1_bs_walk_m" },
  tall = { "SRT_SlimJim_Tall", "pml1_bs_walk_e" },
}
local JIM_PROP = "skeleton_key"       -- patch.lua: the Slim Jim's mesh and texture are in this unused item's files
-- (2.6.117: the pry loop is in the file once plus 10 frames, so going back a loop at JIM_END lands past its ramp in)
local JIM_FPS, JIM_LOOP, JIM_END, JIM_CAUGHT, JIM_FREE, JIM_FRAMES = 30, 48, 102, 109, 190, 206
local JIM_UNITS = 4800 / JIM_FPS       -- track time a take frame (keys 60 a second, 80 each)
local JIM_STAND, JIM_TURN = 0.37, math.rad(4.4)   -- the take's door face is 0.37 m ahead, its body 4.4 deg right of straight
local STARTLE_CHANCE, STARTLE_TICKS, KICK_CHANCE = 0.15, 150, 0.4
-- Seen in a car whose alarm is still going: a BOLO on it, for this long after the last sighting.
-- While they see you in it, or are after you, notoriety climbs a level every BOLO_LEVEL_SECONDS,
-- no higher than BOLO_CAP from this (anything else you do counts as it always does).
local BOLO_SECONDS, BOLO_LEVEL_SECONDS, BOLO_CAP = 150, 12, 2
-- A convertible with its top down: no window to smash, you climb in over the side. The game's own
-- check, the one it picks how you get in by (vehicle): the model has hard-top variants
-- (vehicles.xtbl Hardtop_VIDs, its vehicle info +956 how many, +960 on) and none of them is on
-- this car (0x8253D9D8 lists the variants it has). Asked once, when the car's first seen.
local OPEN_TOP_CHECK = 0x82527FF0
-- Forgive and Forget's purchase (it says "You are forgiven.  Cost: %s").
local FORGIVE = 0x822F4C20
-- More parked cars (Locked Cars on): every parking spot's own chance (+92 of its 108 bytes, a
-- percentage; up to 512 of them at 0x83AD346C, how many at 0x8309A48C) half as much again, and the
-- parking spawner's limit (what 0x8241D128 counts, plus 6 of the game's own) PARKED_EXTRA higher.
local PARKING, PARKING_COUNT, PARKING_LIMIT = 0x83AD346C, 0x8309A48C, 0x8241D128
local PARKED_CHANCE, PARKED_EXTRA = 1.5, 6
-- The vehicle's light switches (the game's vehicle_lights_off and _on): off wins over the game's own say.
local LIGHTS, LIGHTS_OFF, LIGHTS_ON = 53980, 0x20000, 0x40000
-- Where every start ends up, the game's as you sit down included: (vehicle). It sets 0x08000000 at
-- vehicle+53976, and without that the car drives with no engine sound at all.
local ENGINE_RUN, ENGINE_FLAGS, ENGINE_RUNNING = 0x825411B0, 53976, 0x08000000
-- The alarm: rings until the car's started and this long after, heard from this far (quieter the
-- further off, still there at the edge of it, and down to nothing by ALARM_GONE, though still going),
-- then fades out rather than cutting off.
local ALARM_AFTER, ALARM_REACH, ALARM_FAR, ALARM_NEAR, ALARM_GONE, ALARM_FADE = 12, 70, 0.04, 0.85, 130, 2
-- The camera (+44 where it is, +80 its right), for which ear a sound is in.
local CAM = 0x827D9778
-- The wires spark now and then while you're on the bar, never closer together than this (3 s).
local WIRE_GAP = 150

local broken, witness_broken, tick, last_p = false, false, 0, nil
local cars, mine, hot = {}, {}, {}
local bolo = {}          -- handle -> { ends (os.clock), level }
local nearby, sweep_list, sweep_at, seen = {}, {}, 0, {}
-- Cars seen on the move or with someone at the wheel: someone was just driving them, so they're
-- never locked (2.6.110: a police car its officer had just got out of asked you to smash a window).
local driven = {}
local target, blocker, request = nil, false, false
local game, game_car, anim_next, armed, status, status_until = nil, nil, 0, false, nil, 0
local pad_now, y_prev, x_prev, key_x, replay_left, enter_due, rest_until = 0, false, false, 0, 0, nil, 0
local keys, keys_held, smash_key = { "F", "E" }, false, "R"
local alarm, police_next, crime_until = nil, 0, 0
local rumble_now, kick_until, wire_next, engine_due, engine_car = 0, 0, 0, nil, nil
local hold_until, glass_due, shake, startle_until = 0, nil, nil, nil
local hood_owner, hood_contested, hood_next, my_team = {}, {}, 0, nil
local cash_was, heat_was, cash_at, heat_at, robbed_at = nil, nil, -100, -200, -1000

local function log(fmt, ...) wml.log("locked cars: " .. string.format(fmt, ...)) end
local function on() return F and F.items.car_theft and F.on("car_theft") end
local function pos_of(o) return rf(o + 20), rf(o + 24), rf(o + 28) end

local function hold_keys(want,private)
  if keys_held == want then return end
  keys_held = want
  for _, k in ipairs(keys) do pcall(wml.take_key, k, want) end
  pcall(wml.take_key, smash_key, want and not private)
end

local function clear_prompt()
  target, blocker = nil, false
  UI.theft = nil
  hold_keys(false)
end

-- ------------------------------------------------------------------- sounds
local function cue(ctx, name)
  local ok, id = pcall(UI.sound_id, ctx, name)
  if ok and id then pcall(G.call, ctx, PLAY_SOUND, { id, 0, 0 }) return true end
  return false
end
-- This model's own: which is start, off, open, close or horn (car_sounds.lua).
local function car_cue(ctx, model, which)
  local s = SOUNDS[(model or ""):lower()]
  return s and s[which] and cue(ctx, s[which])
end

-- ------------------------------------------------------------ the pad in your hands
-- The game's own call for it (0x827166E0: which pad, then the two motors as big-endian u16s), sent
-- again now and then in case the game has set them back. heavy: the slow motor; light: the fast one.
local RUMBLE, RUMBLE_PAD = 0x827166E0, 0x827ADEC2
local function rumble(ctx, heavy, light)
  heavy, light = math.floor(math.max(0, math.min(65535, heavy))), math.floor(math.max(0, math.min(65535, light)))
  local want = heavy * 65536 + light
  if want == rumble_now and (want == 0 or tick % 8 ~= 0) then return end
  rumble_now = want
  local buf = G.buffer(ctx, 3) + 512
  wml.write_u16(buf, heavy)
  wml.write_u16(buf + 2, light)
  local pad = r8(RUMBLE_PAD)
  if pad >= 0x80 then pad = 0 end
  G.call(ctx, RUMBLE, { pad, buf })
end
-- Feeling for the spot: pulses, quicker and stronger as you get close, steady on it. The pick
-- flexing under strain is the slow motor. A pin setting or the pick going is a thump.
local function feel_rumble(ctx, g)
  if L.device() == "keys" then return end
  if tick < kick_until then rumble(ctx, 48000, 30000) return end
  local heavy, light = (g.strain or 0) * 30000, 0
  if g.feel >= 1 then
    heavy, light = heavy + 12000, 30000
  elseif g.feel > 0 then
    if tick % math.floor(22 - 16 * g.feel / 0.6) < 3 then light = 8000 + 24000 * g.feel end
  end
  rumble(ctx, heavy, light)
end

-- ------------------------------------------------------------ a car that isn't running
local function lights_off(o, off)
  local v = r32(o + LIGHTS)
  w32(o + LIGHTS, off and ((v | LIGHTS_OFF) & ~LIGHTS_ON) or (v & ~(LIGHTS_OFF | LIGHTS_ON)))
end
-- (the engine itself is held off by the hook in T.install)
local function hold_dead(o) lights_off(o, true) end

-- ------------------------------------------------------------------ notoriety
-- With the police (24 bytes each, they're the fifth). Only ever up: the level, plus how far on
-- it is (+12, out of that level's amount in 0x82B2BAB4).
local NOTORIETY_STEPS = 0x82B2BAB4
local function notoriety_now(p)
  local base = p + G.P.NOTORIETY + 4 * 24
  local level = r32(base)
  if level >= 0x80000000 or level > 5 then return 0 end
  local step = r32(NOTORIETY_STEPS + level * 4)
  local on_it = (step > 0 and step < 0x80000000) and rf(base + 12) / step or 0
  return level + on_it
end
local function raise(ctx, p, value)
  if value <= notoriety_now(p) then return end
  local base = p + G.P.NOTORIETY + 4 * 24
  local level = math.ceil(value)
  if r32(base + 8) < level then w32(base + 8, level) end
  G.call(ctx, G.NOTORIETY_SET, { p + G.P.NOTORIETY, 4 }, value)
end

-- ------------------------------------------------------------ the cars round you
local function occupied(handle)
  for i = 0, 4095 do
    local o = r32(G.OBJECTS + 12 + i * 16)
    if o ~= 0 and G.pointer_ok(o) and r32(o + 72) == 1 and r32(o + G.P.VEHICLE) == handle and r32(o + G.P.NOT_DRIVING) == 0 then return true end
  end
  return false
end

local function sweep(p)
  local px, _, pz = pos_of(p)
  for i = sweep_at, math.min(sweep_at + 255, 4095) do
    local o = r32(G.OBJECTS + 12 + i * 16)
    if o ~= 0 and G.pointer_ok(o) and r32(o + 72) == 5 then
      local x, _, z = pos_of(o)
      local dx, dz = x - px, z - pz
      if dx * dx + dz * dz < 100 then sweep_list[#sweep_list + 1] = { object = o, handle = r32(o + 68), x = x, z = z } end
    end
  end
  sweep_at = sweep_at + 256
  if sweep_at >= 4096 then
    local now = {}
    for _, c in ipairs(sweep_list) do
      local before = seen[c.handle]
      c.parked = before ~= nil and math.abs(before[1] - c.x) + math.abs(before[2] - c.z) < 0.1
      if before ~= nil and not c.parked then
        -- Moved since the last sweep. Only a car with someone at the wheel counts as driven: a bump
        -- (noclip, a push, a shove from traffic) leaves an empty car parked and keeps its lock.
        if occupied(c.handle) then driven[c.handle] = true else c.parked = true end
      end
      now[c.handle] = { c.x, c.z }
    end
    nearby, sweep_list, sweep_at, seen = sweep_list, {}, 0, now
  end
end

local function spawned(handle)
  for _, h in ipairs(F.spawned_vehicles or {}) do if h == handle then return true end end
  return false
end

-- What a car is, decided once: "locked", "open", and on the way from one to the other "picked"
-- (lock picked, not started) or "smashed" (window gone, not started).
local function entry_of(ctx, c)
  local name = L.car_name(c.object)
  local e = cars[c.handle]
  if e and e.model == name then return e end
  e = { model = name, kind = B.vehicle_kind(name) }
  local ok, open = pcall(G.call, ctx, OPEN_TOP_CHECK, { c.object })
  e.open_top = ok and (open & 0xFF) == 1
  if NO_LOCK[name] or mine[c.handle] or driven[c.handle] or spawned(c.handle) or occupied(c.handle) or L.near_crib(ctx, c.x, c.z, CRIB_RADIUS) then
    e.state = "open"
  else
    e.state = T.random() < LOCKED and "locked" or "open"
  end
  cars[c.handle] = e
  log("%s: %s", name, e.state)
  return e
end

-- One that is locked whatever the dice, the neighbourhood or the spawn list say: Inner Circle's car for Lin.
function T.lock(object)
  local handle, name = r32(object + 68), L.car_name(object)
  mine[handle], driven[handle] = nil, nil
  cars[handle] = { model = name, kind = B.vehicle_kind(name), state = "locked" }
  log("%s: locked for a job", name)
end

-- Where you are round it: along its length, to its side, and how big it is.
local function around(p, c)
  local px, py, pz = pos_of(p)
  local x, y, z = pos_of(c.object)
  local fx, fz = rf(c.object + 56), rf(c.object + 64)
  local length = math.sqrt(fx * fx + fz * fz)
  if length < 0.01 then return nil end
  fx, fz = fx / length, fz / length
  local dx, dz = px - x, pz - z
  local rear, half, _, skin = B.car_size(L.car_name(c.object))
  return { along = dx * fx + dz * fz, side = dx * fz - dz * fx, rear = rear, half = half, skin = skin, fx = fx, fz = fz, x = x, z = z, py = py, dy = math.abs(py - y) }
end

-- (a Slim Jim, if Limited Weapons can count them)
local function jims() return L.slim_jims and L.slim_jims() or 0 end

local function look(ctx, p)
  target, blocker = nil, false
  if not G.playing(p) or MENU.is_open() or L.screen() or G.in_front_end() or FREECAM.flying() or L.wheel_up() or PROBE.mission_flags() or UI.hushed() then
    clear_prompt()
    return
  end
  local best, best_d
  for _, c in ipairs(nearby) do
    if G.vehicle_alive(c.object, c.handle) then
      if c.parked and not (F and F.innerCar and F.innerCar.handle==c.handle) then
        local e = entry_of(ctx, c)
        if e.state == "locked" then
          local a = around(p, c)
          if a and a.dy <= 2.5 then
            local at_door = math.abs(a.along) <= a.rear - 0.2 and math.abs(a.side) <= a.half + 1.6
            if at_door then
              local d = math.abs(a.side)
              if not best_d or d < best_d then best, best_d = { car = c, entry = e, at = a }, d end
            elseif math.abs(a.along) <= a.rear + 2.5 and math.abs(a.side) <= a.half + 3 then
              blocker = true    -- (close enough for the game to walk you over and let you in)
            end
          end
        end
      elseif cars[c.handle] and cars[c.handle].state == "locked" then
        cars[c.handle].state = "open"   -- someone's moved it: not a parked car any more
      end
    end
  end
  target = best
  hold_keys(target ~= nil or blocker)
  if target and UI.ok and not F.on("hide_hud") then
    L.fonts(ctx)
    local other = target.entry.open_top and "Climb In" or "Smash Window"
    if jims() > 0 then
      UI.theft = Y.prompts({ { Y.drop_glyph(keys[1]), "Slim Jim" }, { Y.smash_glyph(smash_key), other } })
    elseif L.picks() > 0 then
      UI.theft = Y.prompts({ { Y.drop_glyph(keys[1]), "Pick Lock" }, { Y.smash_glyph(smash_key), other } })
    else
      UI.theft = Y.prompt(Y.drop_glyph(keys[1]), other)
    end
  else
    UI.theft = nil
  end
end

-- ----------------------------------------------------------------- the minigames
local function action(ctx, p, name)
  local n = F.action_number(ctx, name)
  if n then G.call(ctx, G.ACTION_PLAY, { p, n, 0, 1, 0, 0, 0, 0xFFFFFFFF }, { 0.0, 1.0, -1.0 }) end
end

-- A pose the way the menu plays one (features.lua): the safe dial and the startle are states of the
-- GML1 set (preloaded), not actions, so they're held through a borrowed set, or played from their
-- file. Held till let go (F.release_player): the game's own idles don't get a look in. False, and
-- logged, when it can't be played right now.
local function emote(ctx, p, name, kind, sets)
  local ok, said = pcall(F.emote, ctx, p, kind or "pose", name, "ok", sets)
  local playing = ok and type(said) == "string" and said:sub(1, 2) == "ok"
  if not playing then log("%s: %s", name, tostring(said)) end
  return playing
end

local function begin_screen(ctx)
  MENU.locked = true
  for _, k in ipairs(MENU.TAKEN) do wml.take_key(k, true) end
  armed, status, status_until, key_x = false, nil, 0, 0
  UI.theft = nil
  UI.sound(ctx, "scroll")
end

-- The Slim Jim set stays the one the move looks itself up in, the whole move through. The prop is looked up
-- again every frame (0x824367C0: owner+4 set, then its parents), and 2.6.117's clip lost it a moment in: the
-- borrowed set had been handed back (an emote's end, the movement styles), so the lookup fell through to GML1's
-- own "sit Deal Drugs" row (631, no prop) while our take played on.
local JIM = {}   -- (the Slim Jim's helpers in one table: this chunk is at Lua's 200-local limit)
-- The window smash take (window_smash.lua): tugs, a look round, the elbow, the reach in. JIM.smash while it plays.
JIM.ws = (function() local ok, m = pcall(require, "window_smash") return ok and m or nil end)()
-- 2.6.128: the game's own bone matrices written to wml.log at set take frames (bone_probe.lua), to compare with the files
JIM.probe = (function() local ok, m = pcall(require, "bone_probe") return ok and m or nil end)()
JIM.PROBE_JIM = { 20, 60, 120, 150, 170, 180, 200 }
JIM.PROBE_SMASH = { 20, 100, 132, 136, 141, 156, 178, 182, 203, 218 }
function JIM.probe_at(ctx, p, run, kind, list, f)
  if not JIM.probe or not f then return end
  for _, at in ipairs(list) do
    if f >= at and f < at + 6 then JIM.probe.at(ctx, p, run, kind .. at, f) end
  end
end
function JIM.keep_set(p)
  local set = game and game.jim_set
  if not set then return end
  local owner = r32(p + G.ANIM_OWNER)
  if not G.pointer_ok(owner) then return end
  if r32(owner + G.OWNER_SET) ~= set then
    if not game.set_lost then
      game.set_lost = true
      log("the Slim Jim set had been swapped out (now %08X): put back for the rest of the move", r32(owner + G.OWNER_SET))
    end
    w32(owner + G.OWNER_SET, set)
  end
end
-- One of the mod's own sets' "sit Deal Drugs" (patch.lua JIM_TAKES) played through that set, as the Slim Jim
-- is: listed as holding a prop for this one call, so the emote borrows the set even though the player's own set
-- has the action too (the set's own Prop rows say what is really held: none for the smash). Once, no repeat.
-- True and { set, was } (the set it borrowed and the one it replaced), or false.
function JIM.play_take(ctx, p, set, file)
  local props, key = F.EMOTES and F.EMOTES.props, JIM_ANIM:lower()
  local had = props and props[key]
  if props then props[key] = { { set, JIM_PROP, "Right Hand" } } end
  local ok = emote(ctx, p, JIM_ANIM, "action", set .. "=" .. file)
  if props then props[key] = had end
  if not ok then return false end
  local info = {}
  if F.emote_set then
    local owner = r32(p + G.ANIM_OWNER)
    if G.pointer_ok(owner) then info.set, info.was = r32(owner + G.OWNER_SET), F.emote_set.was end
  end
  if F.looping then F.looping.once = true end
  return true, info
end
-- How long you stand in your own stance after the Slim Jim take before the door-open (ticks, 50 a second).
JIM.STANCE_TICKS = 30
-- Lining up with the car (2.6.131), as a game puts you on your mark before a move: car_doors.lua has each vehicle's
-- belt line (the side window's bottom edge) and driver seat, in car-local metres. The Slim Jim take was built for a
-- window seal 1.00 m up (JIM.SEAL_H), its door face JIM_STAND out, and its bar leans JIM.LEAN m out for each metre
-- down, so standing a little nearer a high door (or further from a low one) puts the bar into the seal at that car's
-- height; along the car it goes in by the door handle, JIM.HANDLE_BACK behind the seat. Before this the stand was
-- measured from the car's box, not its door skin (a.skin, 7-12 cm further in), so the bar went in ~0.25 m low.
-- The smash stands at the window, over the seat. Returns metres out from the box's side, and the mark along the car.
JIM.SEAL_H, JIM.LEAN, JIM.HANDLE_BACK = 1.00, 0.35, 0.15
JIM.STAND_MIN, JIM.STAND_MAX = 0.30, 0.45
-- 2.6.133: on an SUV (1.14 m) or a pickup (1.34) the 1.00 m take's bar went into the door skin below the glass and
-- showed inside the cab, lit like the street. 2.6.134: three heights (JIM.SEALS, the takes' own seals); a seal
-- below JIM.LOW_BELOW gets the low take, JIM.TALL_AT or above the tall one, halfway between the takes' seals.
-- The window smash has the same three in one file (window_smash.lua, sills 0.75 / 1.00 / 1.25).
JIM.SEALS = { low = 0.74, mid = 1.00, tall = 1.24 }
JIM.LOW_BELOW, JIM.TALL_AT = 0.87, 1.12
function JIM.height(b)
  return b < JIM.LOW_BELOW and "low" or b >= JIM.TALL_AT and "tall" or "mid"
end
JIM.MENU_GRACE = 30   -- ticks (0.6 s) the buttons count for nothing after the menu or a flying free camera lets go
function JIM.line_up(t, what)
  local a = t.at
  local skin = a.skin or 0.12
  if JIM.doors == nil then
    local ok, D = pcall(require, "car_doors")
    JIM.doors = ok and type(D) == "table" and D or false
  end
  local d = JIM.doors and JIM.doors[t.entry.model]
  if not d then
    log("%s: no door data: the %s stands where it always did (the car-height take)", t.entry.model, what == "jim" and "Slim Jim" or "smash")
    return what == "jim" and JIM_STAND - skin or nil, nil, "mid", JIM.SEAL_H
  end
  local reach = math.max(0.4, (a.rear or 2.2) - 0.6)
  local mark = math.max(-reach, math.min(reach, d[2] - (what == "jim" and JIM.HANDLE_BACK or 0)))
  local _, cy = pos_of(t.car.object)
  local belt = cy + d[1] - a.py
  local trusted = belt >= 0.5 and belt <= 1.6
  local b = trusted and math.max(0.6, math.min(1.45, belt)) or JIM.SEAL_H
  local height = JIM.height(b)
  if what ~= "jim" then
    log("%s: lined up - window seal %.2f m above your feet%s, %.2f m along (the window): the %s take",
        t.entry.model, belt, trusted and "" or " (not believed: taken as 1.00)", mark, height)
    return nil, mark, height, b
  end
  local face = math.max(JIM.STAND_MIN, math.min(JIM.STAND_MAX, JIM_STAND - (b - JIM.SEALS[height]) * JIM.LEAN))
  log("%s: lined up - window seal %.2f m above your feet%s, %.2f m from the door, %.2f m along (the handle), the %s take",
      t.entry.model, belt, trusted and "" or " (not believed: taken as 1.00)", face, mark, height)
  return face - skin, mark, height, b
end
-- A Y this soon after sitting down at the ignition is your get-in press, not a get-out (ticks, 50 a second).
JIM.IGN_GRACE = 60
-- 2.6.135 (user: health and sprint came back to full over a Slim Jim when they weren't full before). Nothing in
-- the mod writes either here: standing still through a game lets the game's own refill run (the sprint meter
-- G.SPRINT_METER, health human+1912). From the moment a lock game, Slim Jim, smash or ignition starts until it's
-- over, neither may climb above what it was at the start; a loss (a hit) still counts and lowers the mark.
-- active false lets go. Infinite sprint (the menu's own) is left alone.
function JIM.keep_vitals(p, active)
  local v = JIM.vitals
  if not active or p == 0 then
    if v and v.refilled then log("health / sprint held where they were through the game (%s)", v.refilled) end
    JIM.vitals = nil
    return
  end
  local h, s = rf(p + G.P.HEALTH), rf(G.SPRINT_METER)
  if not v or v.p ~= p then
    JIM.vitals = { p = p, health = h, sprint = s }
    return
  end
  if h > v.health and v.health > 0 then
    wml.write_f32(p + G.P.HEALTH, v.health)
    v.refilled = v.refilled or "health"
  else
    v.health = h
  end
  if F.on("sprint") then
    v.sprint = s
  elseif s > v.sprint then
    wml.write_f32(G.SPRINT_METER, v.sprint)
    if not v.refilled then v.refilled = "sprint" elseif v.refilled == "health" then v.refilled = "health and sprint" end
  else
    v.sprint = s
  end
end

function JIM.drop_set(p)
  local set, was = game and game.jim_set, game and game.set_was
  if not set then return end
  game.jim_set = nil
  local owner = p ~= 0 and r32(p + G.ANIM_OWNER) or 0
  if G.pointer_ok(owner) and was and r32(owner + G.OWNER_SET) == set then
    w32(owner + G.OWNER_SET, was)
    if F.move then F.move.refresh = true end
  end
end

-- soft: the move isn't stopped, only the player let go (the game blends from it into their stance).
local function stop_game(ctx, soft)
  if not game then return end
  -- 2.6.132: a game that ends before its result (B, a hit, a cutscene, the car gone) said nothing, so the 2.6.131
  -- clips' Slim Jims that started over a second in couldn't be told apart; the caller's line says which it was.
  if not game.result then
    local dbg = rawget(_G, "debug")
    local at = dbg and dbg.getinfo and dbg.getinfo(2, "l")
    log("%s: the %s game stopped before it was done (car_theft.lua line %s)",
      game_car and game_car.entry and game_car.entry.model or "?", tostring(game.kind), at and tostring(at.currentline) or "?")
  end
  if ctx and not shake then pcall(rumble, ctx, 0, 0) end
  pcall(JIM.drop_set, G.player())
  if ctx and game.emote then pcall(F.release_player, ctx, G.player(), soft) end
  -- the weapon you had back in your hand (put away for the lock: it went through the pick's moves)
  local back = game.weapon
  if ctx and back then
    local pp = G.player()
    if pp ~= 0 and G.pointer_ok(back) and r32(pp + G.P.EQUIPPED) == 0 then pcall(G.call, ctx, G.PLAYER_EQUIP, { pp, back, 0 }) end
  end
  AUDIO.stop(AUDIO.WIRES)
  game, game_car = nil, nil
  UI.screen = nil
  MENU.locked = false
  for _, k in ipairs(MENU.TAKEN) do wml.take_key(k, false) end
end

-- At the door you came to, facing it: for the lock, and for the window.
-- stand: metres out from the car's side (0.55 for the lock); turn: the body turned this much the other way, for a
-- move whose own forward isn't straight ahead (the Slim Jim take), so the move faces the door.
local function to_door(ctx, p, a, stand, turn, mark)
  local sign = a.side >= 0 and 1 or -1
  -- mark: where along the car the move belongs (JIM.line_up: that car's door handle or window, 2.6.131); else where
  -- you are, kept to the doors
  local along = mark or math.max(-0.7, math.min(0.7, a.along))
  local nx, nz = a.fz * sign, -a.fx * sign      -- out from the car on your side
  stand = stand or 0.55
  local px, pz = a.x + a.fx * along + nx * (a.half + stand), a.z + a.fz * along + nz * (a.half + stand)
  local tx, tz = -nx, -nz                       -- you face the car
  local c, s = math.cos(turn or 0), math.sin(turn or 0)
  local wx, wz = c * tx - s * tz, c * tz + s * tx
  F.step_to(ctx, p, px, a.py, pz, { wz, 0, -wx, 0, 1, 0, wx, 0, wz })
end
-- Which Slim Jim take: the one for the car's window height (JIM.line_up). Your Fat slider is only logged now
-- (2.6.134: every take is built for a middling build, so one take per height fits every body).
local function jim_take(p, height)
  local fat = 15
  local ok, C = pcall(require, "custom")
  if ok and C and C.sliders and F.slider_value then
    for n, s in ipairs(C.sliders) do
      if s[1] == "Body" and s[2] == "fat" then fat = F.slider_value(p, n) or fat end
    end
  end
  height = JIM_TAKES[height] and height or "mid"
  return JIM_TAKES[height], height, fat
end

T.jim_take, T.line_up = jim_take, JIM.line_up   -- (for the tests)
T.vitals_reset = function() JIM.vitals = nil end   -- (for the tests: the next tick takes a new mark)

local function start_pick(ctx, p, t)
  to_door(ctx, p, t.at)
  game = GAME.lockpick(T.random, TOLERANCE[t.entry.kind] or TOLERANCE.regular, PINS[t.entry.kind] or PINS.regular)
  game.snap_at = L.pick_snap_at and L.pick_snap_at(T.random)
  game_car = t
  begin_screen(ctx)
  anim_next = 0
  -- empty hands for the lock: the weapon goes away until it's done (stop_game gives it back)
  local held = r32(p + G.P.EQUIPPED)
  if G.pointer_ok(held) then
    game.weapon = held
    G.call(ctx, G.PLAYER_EQUIP, { p, 0, 0 })
  end
  game.emote = emote(ctx, p, PICK_ANIM)
  clear_prompt()
end

-- What the set's Prop rows put in the hand. Every frame the game gathers a person's held props (0x824367C0)
-- into human+2420 (count, 2 at most) and +2424 (the set's 16-byte prop rows: +0 start, +4 end, +12 item), but
-- not while human+780 (ragdoll) is set or bit 0x1000 of human+212 is. The game sets that bit when a knock-down
-- drops what was in hand (0x8243CC20) and nothing found clears it, so after any fall no set prop showed again.
local PROPS_DROPPED = 0x1000
local function let_hold_props(p)
  local f = r32(p + 212)
  if f & PROPS_DROPPED == 0 then return false end
  w32(p + 212, f & (0xFFFFFFFF ~ PROPS_DROPPED))
  return true
end
-- Once a take, in the prop's window: what the game holds for the hand, to the log (proof of each link).
local function log_props(ctx, p)
  local ok, said = pcall(function()
    local n = r32(p + 2420)
    local parts = { string.format("held %d, ragdoll %s, dropped bit %s, action %d", n, r32(p + 780) ~= 0 and "yes" or "no",
      r32(p + 212) & PROPS_DROPPED ~= 0 and "set" or "clear", r32(p + 756)) }
    for i = 0, math.min(n, 2) - 1 do
      local row = r32(p + 2424 + i * 4)
      local item = G.pointer_ok(row) and r32(row + 12) or 0
      local mesh = G.pointer_ok(item) and r32(item + 16) or 0
      parts[#parts + 1] = string.format("prop %d frames %d-%d item %08X mesh %08X instance %08X", i,
        G.pointer_ok(row) and r32(row) or -1, G.pointer_ok(row) and r32(row + 4) or -1, item, mesh, G.pointer_ok(mesh) and r32(mesh + 72) or 0)
    end
    local owner = r32(p + G.ANIM_OWNER)
    local state = r32(p + 756)
    if G.pointer_ok(owner) and state ~= 0xFFFFFFFF then
      local idx = G.call(ctx, G.ANIM_LOOKUP, { r32(owner + G.OWNER_SET), r32(owner + G.OWNER_GROUP), 227 + state })
      if idx < 4096 then
        local entry = G.ANIM_ENTRIES + idx * 48
        parts[#parts + 1] = string.format("the move's set row %d has %d prop(s)", idx, r32(entry + 40))
      else
        parts[#parts + 1] = "the move isn't in the set it's playing through"
      end
    end
    return table.concat(parts, "; ")
  end)
  log("Slim Jim in hand: %s", ok and said or ("couldn't read: " .. tostring(said)))
end

local function start_jim(ctx, p, t)
  local stand, mark, height = JIM.line_up(t, "jim")
  to_door(ctx, p, t.at, stand, -JIM_TURN, mark)
  game = GAME.slimjim(T.random, L.jim_snap_at and L.jim_snap_at(T.random))
  game.began = tick
  game_car = t
  begin_screen(ctx)
  local held = r32(p + G.P.EQUIPPED)
  if G.pointer_ok(held) then
    game.weapon = held
    G.call(ctx, G.PLAYER_EQUIP, { p, 0, 0 })
  end
  -- through the mod's own SRT_SlimJim set (patch.lua): the move with the Slim Jim in hand
  -- (listed as holding a prop only for this one call, so the Emotes menu's own copy is untouched)
  if let_hold_props(p) then log("held props were marked dropped (from a fall): cleared so the Slim Jim shows") end
  local take, which, fat = jim_take(p, height)
  game.take = take[2]
  local props, key = F.EMOTES and F.EMOTES.props, JIM_ANIM:lower()
  local had = props and props[key]
  if props then props[key] = { { take[1], JIM_PROP, "Right Hand" } } end
  game.emote = emote(ctx, p, JIM_ANIM, "action", take[1] .. "=" .. take[2])
  game.handle = game.emote and r32(p + 760) or nil
  if props then props[key] = had end
  if game.emote and F.emote_set then
    local owner = r32(p + G.ANIM_OWNER)
    if G.pointer_ok(owner) then game.jim_set, game.set_was = r32(owner + G.OWNER_SET), F.emote_set.was end
  end
  -- played once, never again by the emote's repeat (car_theft ends it; F.loop_action lets go if it runs out first)
  if F.looping then F.looping.once = true end
  clear_prompt()
  -- How it played: through the set (the Slim Jim in hand) or only its file (the move, no Slim Jim).
  local how = not game.emote and " - the move didn't play"
    or (F.emote_set and F.looping) and string.format(" through %s (Slim Jim in hand)", take[1])
    or " from the file only (no set, so no Slim Jim in hand)"
  log("%s: a Slim Jim down the window (%s take, %s, fat %d)%s", t.entry.model, which, take[2], fat, how)
end
-- In the driver's seat of one that isn't started: what do you do?
local function start_ignition(ctx, object, handle, e)
  game = { kind = "ignition", t = 0, since = tick }
  game_car = { car = { object = object, handle = handle }, entry = e }
  begin_screen(ctx)
  clear_prompt()
  log("%s: at the ignition", e.model)
end

-- GTA's car alarm, from where this car is.
local function alarm_quiet() AUDIO.stop(AUDIO.ALARM) end
-- building: a broken pick or a shorted hotwire, where notoriety climbs while it rings until you're away from it.
local function start_alarm(ctx, c, building)
  if alarm and alarm.handle ~= c.handle then alarm_quiet() end
  local keep = alarm and alarm.handle == c.handle and alarm
  local started = cars[c.handle] and cars[c.handle].started
  alarm = { object = c.object, handle = c.handle, stop = started and os.clock() + ALARM_AFTER or math.huge, next = 0, file = keep and keep.file or AUDIO.alarm_file(), volume = keep and keep.volume or 0,
    building = building or (keep and keep.building), level = keep and keep.level or 0, playing = keep and keep.playing }
  hot[c.handle] = true
end

local function smash(ctx, p, t)
  -- The take, when it can play: placed where its door is (door_ahead_m out, turned facing_deg), the glass going at its
  -- elbow's frame and the alarm with it (JIM.smash_step), then let go into the game's own door-open.
  local WS = JIM.ws
  if WS and WS.T and t.car and t.car.object then
    -- door_ahead_m is to the door skin; the car's box is wider than its skin by t.at.skin (loadout_cars, 2.6.127)
    local _, mark, _, seal = JIM.line_up(t, "smash")
    to_door(ctx, p, t.at, WS.T.door_ahead_m - (t.at.skin or 0.12), -math.rad(WS.T.facing_deg), mark)
    if WS.choose then WS.choose(seal or JIM.SEAL_H) end
    local played, info = WS.play(ctx, p, F, function(set, file) return JIM.play_take(ctx, p, set, file) end)
    if played then
      t.entry.state = "smashed"
      info = info or {}
      JIM.smash = { car = t.car, model = t.entry.model, began = tick, broke = false, set = info.set, was = info.was }
      hold_until = math.huge
      crime_until = tick + 150
      log("%s: the window smash take (%d frames, built for a %.2f m sill)", t.entry.model, WS.T.frames, WS.sill or 1)
      return
    end
  end
  to_door(ctx, p, t.at)
  local kick = T.random() < KICK_CHANCE
  action(ctx, p, kick and KICK_ANIM or PUNCH_ANIM)
  glass_due = tick + (kick and 24 or 14)        -- (as it lands)
  crime_until = tick + 150
  t.entry.state = "smashed"
  lights_off(t.car.object, true)
  start_alarm(ctx, t.car)
  alarm.next = os.clock() + 0.3
  L.tell("The Alarm Is Going Off")
  enter_due = tick + (kick and 60 or 35)        -- (once it's landed)
  hold_until = enter_due - 1   -- (and you stay put for it)
  crime_until = tick + 150
  log("%s: window %s in", t.entry.model, kick and "kicked" or "smashed")
end

-- The take's beats, by its own track (or by the clock, 50 ticks a second, if the track's gone): the glass and the
-- alarm at its hit frame, and at its end you're let go (the game blends from it into your stance) and Y is
-- pressed for you, so the game's own door-open and get-in follow at once.
function JIM.smash_step(ctx, p)
  local s, WS = JIM.smash, JIM.ws
  local owner = r32(p + G.ANIM_OWNER)
  -- Keep the borrowed set through the baked return to the stock door pose.
  if s.set and G.pointer_ok(owner) and r32(owner + G.OWNER_SET) ~= s.set then w32(owner + G.OWNER_SET, s.set) end
  local f = WS.frame(ctx, p, F)
  JIM.probe_at(ctx, p, s.began, "smash", JIM.PROBE_SMASH, f)
  if f then s.lastFrame,s.lastTick=f,tick end
  if not f then
    if not s.lost then
      s.lost = true
      log("%s: the take's track is gone after %.1f s (state %08X, handle %08X): timed by the clock", s.model,
          (tick - s.began) / 50, r32(p + 756), r32(p + 760))
    end
    f = (s.lastFrame or 0)+(tick-(s.lastTick or s.began))*WS.T.fps/50
    if s.broke and s.lastFrame and s.lastFrame>=WS.T.frames-12 and tick-s.lastTick>=2 then f=WS.T.frames end
  end
  if not s.broke and f >= WS.T.hit then
    s.broke = true
    if not AUDIO.glass() then cue(ctx, GLASS_CUE) end
    lights_off(s.car.object, true)
    start_alarm(ctx, s.car)
    alarm.next = os.clock() + 0.3
    L.tell("The Alarm Is Going Off")
    crime_until = tick + 150
    log("%s: window smashed in (take frame %d)", s.model, math.floor(f))
  end
  local function own_set()
    if s.set and s.was and G.pointer_ok(owner) and r32(owner + G.OWNER_SET) == s.set then
      w32(owner + G.OWNER_SET, s.was)
      if F.move then F.move.refresh = true end
    end
    pcall(F.end_emote_set, p)
  end
  if f >= WS.T.frames - 1 or not G.playing(p) or G.vehicle_object(p) then
    JIM.smash = nil
    own_set()
    hold_until = 0
    pcall(F.release_player, ctx, p, true)
    -- The end of this take already blends to the door-open stance.
    if G.playing(p) and not G.vehicle_object(p) then enter_due = tick + 2; hold_until = enter_due - 1 end
  end
end

-- An open top: nothing to break, so over the side and in. No alarm, but it still has to be
-- started (hotwire or keys), and its trunk stays shut till it is.
local function climb_in(ctx, p, t)
  t.entry.state, t.entry.climbed = "smashed", true
  lights_off(t.car.object, true)
  crime_until = tick + 100
  enter_due = tick + 2
  log("%s: climbed in over the side", t.entry.model)
end

local function read_stick()
  local v = (FREECAM.pad.lx or 0) / 32767
  if math.abs(v) < 0.15 then v = 0 end
  local left = wml.key_down("A") or wml.key_down("LEFT")
  local right = wml.key_down("D") or wml.key_down("RIGHT")
  if left or right then
    -- (the lock's slow: a held key stays just under what would strain the pick)
    local rate = game and game.kind == "lockpick" and 0.016 or 0.036
    key_x = math.max(-1, math.min(1, key_x + ((right and 1 or 0) - (left and 1 or 0)) * rate))
    return key_x
  end
  if v ~= 0 then key_x = 0 return v end
  return key_x
end

-- Started: lights, then the starter turning over, then the engine, by the same call the game uses.
local function car_started(ctx, how)
  local c, e = game_car.car, game_car.entry
  e.state, e.started = "open", true
  mine[c.handle] = true
  lights_off(c.object, false)
  AUDIO.stop(AUDIO.WIRES)
  local seconds = AUDIO.start(e.model)
  if seconds then
    engine_due, engine_car = tick + math.floor(seconds * 50), c
  else
    pcall(G.call, ctx, ENGINE_RUN, { c.object })
    car_cue(ctx, e.model, "start")
  end
  shake = { from = tick, crank = seconds or 0.6 }   -- (without GTA's starter, the game's own start is about that)
  -- An alarm on it goes on a while yet, now it's started.
  if alarm and alarm.handle == c.handle and not alarm.fade_at then alarm.stop = os.clock() + ALARM_AFTER end
  log("%s: %s", e.model, how)
end

local function to_ignition()
  AUDIO.stop(AUDIO.WIRES)
  game = { kind = "ignition", t = 0 }
  armed = false
end
local function to_hotwire(ctx)
  game = GAME.hotwire(T.random)
  armed = false
  wire_next = math.max(wire_next, tick + 15)
end
local function to_search(e)
  if e.has_keys == nil then e.has_keys = T.random() < KEYS_INSIDE end
  game = GAME.search(e.has_keys)
  game.progress = e.searched or 0
  armed = false
end
local function get_out(ctx)
  stop_game(ctx)
  enter_due, rest_until = tick + 2, tick + 90     -- (Y again: out of the car)
end
-- How it ended, on show until it has faded (Y.settle).
local function ended(result)
  game.result, game.result_until, game.t = result, tick + Y.end_ticks(result), 0
end

-- The action's animation track (the take), while it's still the one we started.
local function jim_track(ctx, p)
  local h = game.handle
  if not h or r32(p + 760) ~= h or (h & 0xFF) > 8 then return nil end
  local owner = r32(p + G.ANIM_OWNER)
  if not G.pointer_ok(owner) then return nil end
  local ap = G.call(ctx, F.ANIM_PLAYER_OF, { r32(owner + G.OWNER_ANIM_PLAYER) })
  if not G.pointer_ok(ap) then return nil end
  local tr = ap + 7260 + (h & 0xFF) * 84
  if r32(tr) ~= (h >> 8) or (r32(tr + 16) & 0x400) == 0 then return nil end
  return tr
end
-- The lockpick's pop-up: the lower arc, the stud shivering as you get close, your Slim Jims' count.
-- How hard this catch needs working, in words (the keyboard has no rumble to say it).
local function jim_need_words(g)
  if g.pace and g.pace < 0 then return "Harder" end
  if g.pace and g.pace > 0 then return "Softer" end
  return g.need < 0.45 and "Soft" or g.need < 0.7 and "Firm" or "Hard"
end
local function jim_view()
  local status = "Slim Jim"
  local sx, sy = JIM.sx or 0, JIM.sy or 0
  if L.device() == "keys" then
    if not game.result then status = game.locked and ("Q E  " .. jim_need_words(game)) or "A D  Find It" end
    -- no stick on keys: it rests out along your line, or once locked flips end to end with each Q / E stroke
    local a, r = (game.x or 0) * math.pi / 2, game.locked and (JIM.key_side or 1) * (0.3 + 0.5 * math.min(1, game.effort or 0)) or 0.6
    sx, sy = math.cos(a) * r, math.sin(a) * r
  elseif game.locked then
    -- locked at the spot's angle: the stud only moves along that line, as far as you push up or down
    local a = (game.x or 0) * math.pi / 2
    sx, sy = math.cos(a) * (JIM.sy or 0), math.sin(a) * (JIM.sy or 0)
  end
  return { progress = game.progress, feel = game.feel, sx = sx, sy = sy, line = game.x, touching = game.touching,
    hover = game.hover, locked = game.locked,
    t = game.t, picks = jims(), kick = tick < kick_until, result = game.result, status = status, fx = Y.JIM_FX }
end
-- The pad for the Slim Jim: near the spot, pulses that quicken as you close in. On it, the slow motor says how hard
-- this catch wants working: gentle for a soft one (ease off), strong for a stiff one (jimmy fast). The quick motor
-- answers your pace: a light steady buzz when it's right, a rattle when you're going too hard. A catch is a thump.
local function jim_rumble(ctx, g)
  if L.device() == "keys" then return end
  if tick < kick_until then rumble(ctx, 52000, 36000) return end
  if g.locked_now then rumble(ctx, 30000, 30000) return end
  if g.locked then
    local light = g.pace == 0 and 9000 or (g.pace or 0) > 0 and (tick % 6 < 3 and 26000 or 0) or 0
    rumble(ctx, 6000 + g.need * 50000, light)
  elseif g.feel > 0 then
    rumble(ctx, 0, tick % math.floor(22 - 16 * g.feel) < 3 and 8000 + 24000 * g.feel or 0)
  else
    rumble(ctx, 0, 0)
  end
end
-- Q and E tapped in turn: each change of key is one stroke of the bar (the keyboard's jimmy).
local jim_key = nil
local function jim_strokes()
  local q, e = wml.key_down("Q"), wml.key_down("E")
  local now = (q and not e) and "Q" or (e and not q) and "E" or nil
  local stroke = now and jim_key and now ~= jim_key
  if now then jim_key = now; JIM.key_side = now == "Q" and -1 or 1 end
  return stroke and 1.5 or 0
end
-- The Slim Jim's stick: the whole left stick (up positive), or on keys A / D turning your line round (it stays
-- where you leave it; touching the stick hands it back to the stick).
function JIM.input()
  local sx, sy = (FREECAM.pad.lx or 0) / 32767, (FREECAM.pad.ly or 0) / 32767
  JIM.sx, JIM.sy = sx, sy
  if sx * sx + sy * sy > 0.04 then JIM.key_line = nil return sx, sy, nil end
  local left = wml.key_down("A") or wml.key_down("LEFT")
  local right = wml.key_down("D") or wml.key_down("RIGHT")
  if left or right then
    JIM.key_line = GAME.jim_wrap((JIM.key_line or game.x) + ((right and 1 or 0) - (left and 1 or 0)) * 0.02)
  end
  return 0, 0, JIM.key_line
end
-- Keeps the take in its pry loop while the game waits (free camera).
local function jim_hold(ctx, p)
  JIM.keep_set(p)
  local tr = game.emote and jim_track(ctx, p)
  if not tr then return end
  local now = r32(tr + 12)
  if now >= JIM_END * JIM_UNITS then
    local back = JIM_LOOP * JIM_UNITS
    w32(tr + 12, now - back); w32(tr + 8, math.max(0, r32(tr + 8) - back))
  end
end
local function jim_step(ctx, p, stick, press_b)
  if game.result then
    game.t = game.t + 0.02
    JIM.keep_set(p)
    UI.screen = Y.slimjim(jim_view())
    -- In, 2.6.125: as the hand comes back from the pocket (JIM_FREE) your own set is given back while the take plays
    -- on, so the stance the game blends into when the take ends is yours (2.6.124 pressed Y here: the door-open
    -- started from the take's last frames, the stock stance's shape). The take runs to its end, you stand in your
    -- stance for JIM.STANCE_TICKS, then in you get.
    local tr = game.result == "started" and game.emote and jim_track(ctx, p)
    if tr then JIM.probe_at(ctx, p, game.began, "jim", JIM.PROBE_JIM, r32(tr + 12) / JIM_UNITS) end
    if tr and not game.stance and r32(tr + 12) >= JIM_FREE * JIM_UNITS then
      game.stance = true
      JIM.drop_set(p)
      pcall(F.end_emote_set, p)
      log("Slim Jim: the hand's back from the pocket - your own stance from here (the take plays to its end)")
    end
    if (game.stance and not tr) or (tr and r32(tr + 12) >= (JIM_FRAMES - 1) * JIM_UNITS) or tick >= game.result_until then
      local result = game.result
      stop_game(ctx, result == "started")
      if result == "started" then
        enter_due = tick + JIM.STANCE_TICKS
        hold_until = enter_due - 1     -- (standing still in your stance till then)
      end
    end
    return
  end
  if press_b then stop_game(ctx) return end
  local sx, sy, line = JIM.input()
  GAME.slimjim_step(game, 0.02, sx, sy, jim_strokes(), line)
  stick = game.x
  if game.caught > 0 then
    kick_until = tick + 9
    if not AUDIO.jim_catch() then cue(ctx, FOUND_CUE) end
    game.jiggle_at = tick + 30
    log("%s: a catch gave (%d%%, %d%% in)", game_car.entry.model, math.floor(game.caught * 100 + 0.5), math.floor(math.min(1, game.progress) * 100))
  end
  if game.locked_now then
    UI.sound(ctx, "select")
    log("%s: Slim Jim spot locked (%.1f s in)", game_car.entry.model, game.t)
  end
  jim_rumble(ctx, game)
  -- The bar jiggling in the door now and then while you work it (GTA's forced-door jiggle and metal squeaks, one
  -- or a few run together): sooner and louder the harder you go.
  if game.locked and game.effort > 0.12 and tick >= (game.jiggle_at or 0) then
    AUDIO.jim(0.45 + 0.45 * game.effort)
    game.jiggle_at = tick + math.floor((40 + T.random() * 70) * (1.2 - 0.6 * game.effort))
  end
  if game.state == "broken" then
    -- Snapped partway: that one's gone, the hand comes away from the door at once.
    L.use_slim_jim()
    UI.sound(ctx, "back")
    kick_until = tick + 18
    log("%s: the Slim Jim snapped in the door (%d%% in)", game_car.entry.model, math.floor(game.progress * 100))
    L.tell(L.slim_jims() > 0 and "Your Slim Jim Snapped" or "Your Last Slim Jim Snapped")
    if game.emote then F.release_player(ctx, p); game.emote = false end
    ended("failed")
    UI.screen = Y.slimjim(jim_view())
    return
  end
  -- Where the take is. Still feeling for it at the end of the pry loop: back a loop, so it goes on prying.
  local tr, f = game.emote and jim_track(ctx, p), nil
  if tr then
    local now = r32(tr + 12)
    if game.state == "play" and now >= JIM_END * JIM_UNITS then
      local back = JIM_LOOP * JIM_UNITS
      w32(tr + 12, now - back); w32(tr + 8, math.max(0, r32(tr + 8) - back))
      now = now - back
      game.loops = (game.loops or 0) + 1
    end
    f = now / JIM_UNITS
    JIM.probe_at(ctx, p, game.began, "jim", JIM.PROBE_JIM, f)
    let_hold_props(p)
    JIM.keep_set(p)
    if not game.props_logged and f >= 40 then game.props_logged = true; log_props(ctx, p) end
    if not game.tracked then
      game.tracked = true
      -- which file the track plays: ours, or a stock one (the set lookup fell through)
      local ours = G.call(ctx, G.ANIM_FILE_ID, { G.cstr(ctx, (game.take or "") .. ".anim", 0) })
      local id = r32(tr + 4)
      log("%s: Slim Jim take found (track %d, animation %d: %s)", game_car.entry.model, game.handle & 0xFF, id,
        id == ours and "our take" or "NOT our take (a stock move)")
    end
  else
    -- no track to hold in the pry loop: by the clock (the take runs on to the catch by itself)
    f = (tick - (game.began or tick)) * 0.02 * JIM_FPS
    if game.emote and not game.lost then game.lost = true; log("%s: Slim Jim take not found: timed by the clock", game_car.entry.model) end
  end
  if game.state == "open" and f >= JIM_CAUGHT then
    game_car.entry.state = "picked"
    lights_off(game_car.car.object, true)
    if not AUDIO.jim_open() then cue(ctx, UNLOCK_CUE) end
    kick_until = tick + 12
    log("%s: opened with a Slim Jim (%.1f s, %d extra pry loops)", game_car.entry.model, (tick - game.began) * 0.02, game.loops or 0)
    if L.wear_slim_jim and L.wear_slim_jim() then
      log("%s: the Slim Jim wore out (its last car)", game_car.entry.model)
      L.tell(L.slim_jims() > 0 and "Your Slim Jim Wore Out" or "Your Last Slim Jim Wore Out")
    end
    ended("started")
    -- the move goes on: out of the door, into the back pocket and back into your stance; then in you get (by the
    -- track; this is only the clock's fallback, at the take's end: F.looping.once keeps it from being started over)
    if game.emote then
      game.result_until = math.max(game.result_until, tick + math.floor((JIM_FRAMES - f) / JIM_FPS * 50))
    end
  end
  UI.screen = Y.slimjim(jim_view())
end

local function lockpick_view(stick)
  return { progress = game.progress, strain = game.strain, feel = game.feel, stick = stick, t = game.t, picks = L.picks(),
    kick = tick < kick_until, result = game.result, status = tick < status_until and status or nil }
end
local function lockpick_step(ctx, p, stick, press_b)
  if game.result then
    game.t = game.t + 0.02
    if L.device() ~= "keys" then rumble(ctx, tick < kick_until and 56000 or 0, tick < kick_until and 40000 or 0) end
    UI.screen = Y.lockpick(lockpick_view(game.stick))
    if tick >= game.result_until then
      local result = game.result
      stop_game(ctx)
      if result == "started" then enter_due = tick + 2
      elseif L.picks() <= 0 then L.tell("Your Last Lockpick Broke") end
    end
    return
  end
  if press_b then stop_game(ctx) return end
  -- (the safe dial loops by itself; without it, the game's own unlocking, again and again)
  if not game.emote and tick >= anim_next then
    anim_next = tick + 150
    action(ctx, p, "unlock door")
  end
  GAME.lockpick_step(game, 0.02, stick)
  -- this one snaps partway through, however gently it's worked (loadout_ledger.lua snap_at)
  if game.state == "play" and game.snap_at and game.progress >= game.snap_at then game.state, game.snapped = "broken", true end
  -- (the closer you are, the quicker it ticks)
  if game.feel > 0 and tick % math.floor(26 - 20 * game.feel) == 0 and not game.set_now and game.state == "play" and not AUDIO.jim(.22 + .18 * game.feel) then UI.sound(ctx, "scroll") end
  if game.set_now then
    kick_until = tick + 10
    if game.state == "play" and not AUDIO.jim_catch() then cue(ctx, FOUND_CUE) end
  end
  feel_rumble(ctx, game)
  if game.state == "open" then
    game_car.entry.state = "picked"
    lights_off(game_car.car.object, true)
    log("%s: picked", game_car.entry.model)
    if L.wear_pick and L.wear_pick() then
      log("%s: the lockpick wore out (its last car)", game_car.entry.model)
      L.tell(L.picks() > 0 and "Your Lockpick Wore Out" or "Your Last Lockpick Wore Out")
    end
    if not AUDIO.jim_open() then cue(ctx, UNLOCK_CUE) end
    kick_until = tick + 12
    ended("started")
  elseif game.state == "broken" then
    L.use_pick()
    if not AUDIO.play(AUDIO.ONE_SHOT, "jim_8.wav", 1, false) then UI.sound(ctx, "back") end
    log("%s: the pick %s: the alarm's going", game_car.entry.model, game.snapped and "snapped partway" or "broke under strain")
    kick_until = tick + 18
    -- It's been tampered with: the alarm, and notoriety while it rings if you stay about.
    start_alarm(ctx, game_car.car, true)
    crime_until = tick + 150
    L.tell("The Alarm Is Going Off")
    ended("failed")
    -- Now and then it makes you jump: three seconds of it on the spot, then you can run or go
    -- for the window.
    if T.random() < STARTLE_CHANCE then
      game.emote = false     -- (the dial makes way for the jump, which goes when its time's up)
      if emote(ctx, p, STARTLE_ANIM) then
        hold_until, startle_until = tick + STARTLE_TICKS, tick + STARTLE_TICKS
        log("%s: the pick broke and it made you jump", game_car.entry.model)
      end
    end
  end
  UI.screen = Y.lockpick(lockpick_view(stick))
end

-- From the driver's seat: the choice, the wires, or the search. Only what you're doing is on
-- show: Y gets you out as it always does, and B goes back to the choice.
local function ignition_step(ctx, p, stick, press_a, press_b, press_x, press_y)
  local object, handle = G.vehicle_object(p)
  if not object or handle ~= game_car.car.handle then
    log("%s: the ignition ended: %s", game_car.entry.model, object and "a different car" or "not in a car any more")
    stop_game(ctx)
    return
  end
  local e = game_car.entry
  if e.state ~= "open" then hold_dead(object) end
  -- What just happened, on show until it's faded.
  if game.result then
    game.t = game.t + 0.02
    if game.kind == "hotwire" then
      UI.screen = Y.hotwire({ x = game.x, centre = game.centre, width = game.width, progress = game.progress, slip = game.slip, t = game.t, stick = stick, result = game.result })
    else
      UI.screen = Y.search({ progress = game.progress, t = game.t, result = game.result })
    end
    if tick >= game.result_until then
      if game.result == "started" then stop_game(ctx) else to_ignition() end
    end
    return
  end
  if press_y then
    -- 2.6.130: every ignition in the 2.6.129 log ended in a Y about a second after sitting down. After a Slim Jim
    -- or a smash the mod already puts you in the car, so your own Y to get in landed on the ignition as "get out".
    -- A Y in the first JIM.IGN_GRACE ticks is taken as that one and ignored.
    local how = (pad_now & PAD.Y) ~= 0 and "Y" or "a get-in key"
    local held = game.since and tick - game.since or 999
    if held < JIM.IGN_GRACE then
      if not game.grace_said then
        game.grace_said = true
        log("%s: %s at the ignition %d ticks in: taken as the get-in press, not out", e.model, how, held)
      end
    else
      log("%s: out of the car from the ignition (%s, %d ticks in)", e.model, how, held)
      get_out(ctx)
      return
    end
  end
  local can_search, can_hotwire = not e.no_keys, not e.no_wires
  if game.kind == "ignition" then
    if press_a and can_hotwire then to_hotwire(ctx) return
    elseif press_x and can_search then to_search(e) return end
    UI.screen = Y.ignition({ can_hotwire = can_hotwire, can_search = can_search, status = tick < status_until and status or nil })
  elseif game.kind == "hotwire" then
    if press_b then to_ignition() return end
    GAME.hotwire_step(game, 0.02, stick)
    -- The wires catching: a spark now and then while you're on the bar, never two close together.
    if game.touching and game.state == "play" and tick >= wire_next then
      wire_next = tick + WIRE_GAP
      AUDIO.wire(game_car.entry.model)
    end
    if game.state == "started" then
      car_started(ctx, "hotwired")
      ended("started")
    elseif game.state == "failed" then
      AUDIO.stop(AUDIO.WIRES)
      AUDIO.sputter()
      start_alarm(ctx, game_car.car, true)
      log("%s: the hotwire shorted: the alarm's going", e.model)
      ended("failed")
      -- Twice and the wires are past it: there's only the keys left to try.
      e.shorts = (e.shorts or 0) + 1
      if e.shorts >= SHORTS_ALLOWED then
        e.no_wires = true
        status, status_until = "The Wires Are Ruined", game.result_until + 150
      end
    end
    UI.screen = Y.hotwire({ x = game.x, centre = game.centre, width = game.width, progress = game.progress, slip = game.slip, touching = game.touching, t = game.t,
      stick = stick, result = game.result })
  else
    if press_b then e.searched = game.progress; to_ignition() return end
    GAME.search_step(game, 0.02)
    e.searched = game.progress
    if game.state == "found" then
      cue(ctx, FOUND_CUE)
      car_started(ctx, "started with the keys")
      ended("started")
    elseif game.state == "empty" then
      e.no_keys = true
      ended("failed")
      status, status_until = "No Keys In Here", game.result_until + 150
    end
    UI.screen = Y.search({ progress = game.progress, t = game.t, result = game.result })
  end
end

local function game_step(ctx, p)
  if rf(p + G.P.HEALTH) <= 0 or G.in_cutscene() then stop_game(ctx) return end
  -- The flying free camera or the menu has the pad and keys (the menu's B had ended the game and the move): the game
  -- waits, the Slim Jim's take keeps prying, and nothing counts after it till what was held for it has been let go.
  -- What plays out by itself once it's done (the Slim Jim back in the pocket, the result fading, getting in) goes on.
  -- 2.6.131: a fixed or tracking shot leaves you the pad, so the game takes input there (before, any free camera
  -- stopped it, and stopped the Slim Jim's ending too: its set was swapped out, the prop vanished, no getting in).
  if FREECAM.flying() or MENU.is_open() then
    armed = false
    JIM.quiet_until = tick + JIM.MENU_GRACE
    if game.result then
      local stick = read_stick()
      if game.kind == "lockpick" then lockpick_step(ctx, p, stick, false)
      elseif game.kind == "jim" then jim_step(ctx, p, stick, false)
      else ignition_step(ctx, p, stick, false, false, false, false) end
    elseif game.kind == "jim" then
      jim_hold(ctx, p)
    end
    return
  end
  local press_a = (pad_now & PAD.A) ~= 0 or wml.key_down("ENTER")
  local press_b = (pad_now & PAD.B) ~= 0 or wml.key_down("BACKSPACE")
  local press_x = (pad_now & PAD.X) ~= 0 or wml.key_down("X")
  local press_y = (pad_now & PAD.Y) ~= 0
  for _, k in ipairs(keys) do press_y = press_y or wml.key_down(k) end
  -- 2.6.133: the buttons stay the menu's a moment after it shuts (backing out of a page with B twice, the second B
  -- ended the Slim Jim: the 2.6.132 clips' early stops came right after the menu closed)
  local quiet = JIM.quiet_until or 0
  if quiet > tick + JIM.MENU_GRACE then JIM.quiet_until = nil elseif tick < quiet then armed = false end
  if not armed then
    if not (press_a or press_b or press_x or press_y) then armed = true end
    press_a, press_b, press_x, press_y = false, false, false, false
  end
  local stick = read_stick()
  L.fonts(ctx)
  if game.kind == "lockpick" then
    lockpick_step(ctx, p, stick, press_b)
  elseif game.kind == "jim" then
    jim_step(ctx, p, stick, press_b)
  else
    ignition_step(ctx, p, stick, press_a, press_b, press_x, press_y)
  end
end

-- ------------------------------------------------------------------ in the car
local function riding(ctx, p)
  local object, handle = G.vehicle_object(p)
  if not object then return end
  local e = cars[handle]
  if e and e.state == "locked" then
    log("%s: you got in while it was locked, so the game let you in some other way", e.model)
    e.state = "open"
  end
  if e and (e.state == "picked" or e.state == "smashed") then
    if PROBE.mission_flags() then
      e.state = "open"
      lights_off(object, false)
    else
      hold_dead(object)
      if tick < rest_until then return end     -- (getting out)
      start_ignition(ctx, object, handle, e)
      return
    end
  end
  mine[handle] = true
  -- One you started keeps its engine: driving with the flag off is tyres and no engine.
  if e and e.started and not engine_due and tick % 25 == 0 and (r32(object + ENGINE_FLAGS) & ENGINE_RUNNING) == 0 and G.vehicle_alive(object, handle) then
    pcall(G.call, ctx, ENGINE_RUN, { object })
  end
  -- Caught in it: police who see you in it (30 m, in sight) know the car, once: a star. Lose
  -- them (no notoriety at all) and it's just a car again. Seen in it with its alarm still
  -- going, it's on a BOLO till BOLO_SECONDS after they last saw it: while they see you in it, or
  -- are after you, notoriety climbs from wherever it is, to two stars and no further.
  local model = e and e.model or "car"
  local now = os.clock()
  local b = bolo[handle]
  if b and now > b.ends then
    bolo[handle], b = nil, nil
    log("the BOLO on the %s is over", model)
  end
  if (hot[handle] or b) and tick >= police_next then
    police_next = tick + 25
    local seen = L.police_near(ctx, p, 30)
    local ringing = alarm and alarm.handle == handle and not alarm.fade_at
    if seen and (b or ringing) then
      if not b then
        b = { level = notoriety_now(p) }
        bolo[handle] = b
        L.tell("Police: Be On The Lookout For That Car")
        log("police saw the %s with its alarm going: a BOLO on it", model)
      end
      b.ends = now + BOLO_SECONDS
      hot[handle] = hot[handle] or "known"
    end
    if b then
      local wanted = notoriety_now(p)
      if seen or wanted > 0 then
        b.level = math.min(BOLO_CAP, math.max(b.level, wanted) + 0.5 / BOLO_LEVEL_SECONDS)
        raise(ctx, p, b.level)
      end
    elseif hot[handle] == "known" then
      if notoriety_now(p) <= 0 then
        hot[handle] = nil
        log("the stolen %s is forgotten", model)
      end
    elseif hot[handle] and seen then
      hot[handle] = "known"
      F.set_notoriety(ctx, p, 4, 1)
      L.tell("The Police Know That Car")
      log("police within 30 m of the stolen %s", model)
    end
  end
end

-- The jump a broken pick gave you, cut off when its three seconds are up (the way features.lua
-- stops an emote).
local function startle_step(ctx, p)
  if not startle_until or tick < startle_until then return end
  startle_until = nil
  pcall(F.release_player, ctx, p)
end

-- The car turning over and catching, in your hands: the starter chugging, a thump as it catches,
-- then the idle settling to nothing.
local function shake_step(ctx)
  if not shake then return end
  if L.device() == "keys" then shake = nil return end
  local t, crank = (tick - shake.from) / 50, shake.crank
  if t < crank then
    rumble(ctx, 14000, tick % 5 < 2 and 30000 or 9000)
  elseif t < crank + 0.3 then
    rumble(ctx, 52000, 36000)
  elseif t < crank + 1.3 then
    local k = 1 - (t - crank - 0.3)
    rumble(ctx, 26000 * k, 9000 * k)
  else
    rumble(ctx, 0, 0)
    shake = nil
  end
end

local function alarm_step(ctx, p)
  if not alarm then return end
  local now = os.clock()
  local alive = G.vehicle_alive(alarm.object, alarm.handle)
  -- Where the car is now: how far from you, and which side of the camera.
  if alive then
    local px, _, pz = pos_of(p)
    local x, _, z = pos_of(alarm.object)
    alarm.d = math.sqrt((x - px) ^ 2 + (z - pz) ^ 2)
    alarm.pan = AUDIO.pan(rf(CAM + 44), rf(CAM + 52), rf(CAM + 80), rf(CAM + 88), x, z)
  end
  -- Fading out, wherever it's got to: it never just cuts off.
  if alarm.fade_at then
    local left = 1 - (now - alarm.fade_at) / ALARM_FADE
    if left <= 0 then
      alarm_quiet()
      alarm = nil
    elseif now >= alarm.next then
      alarm.next = now + 0.1
      AUDIO.volume(AUDIO.ALARM, alarm.volume * left, alarm.pan)
    end
    return
  end
  local d = alarm.d or 0
  -- Set off by a pick or a hotwire gone wrong: notoriety builds from nothing while it rings, until
  -- you're away from it.
  if alive and alarm.building and d <= RUN_AWAY then
    alarm.level = math.min(2, alarm.level + 0.02 / HEAT_SECONDS)
    if tick % 25 == 0 then raise(ctx, p, alarm.level) end
  end
  if now >= alarm.stop or not alive then
    alarm.fade_at = now
    return
  end
  if now < alarm.next then return end
  alarm.next = now + 0.1
  -- Falls away from the start, is still there, just, at the far edge of it, and goes to nothing
  -- beyond that; it's still going, so come back and you hear it again.
  local k = (1 - math.min(d, ALARM_REACH) / ALARM_REACH) ^ 2.2
  local beyond = math.max(0, math.min(1, (d - ALARM_REACH) / (ALARM_GONE - ALARM_REACH)))
  local want = G.screen_up() and 0 or (ALARM_FAR + (ALARM_NEAR - ALARM_FAR) * k) * (1 - beyond)
  if not alarm.playing then
    alarm.playing, alarm.volume = true, want
    AUDIO.play(AUDIO.ALARM, alarm.file, want, true, alarm.pan)
  else
    alarm.volume = alarm.volume + (want - alarm.volume) * 0.35
    AUDIO.volume(AUDIO.ALARM, alarm.volume, alarm.pan)
  end
end

-- --------------------------------------------------------- where lockpicks come from
T.JIM_REWARD = 0.05      -- of the finds that would be a lockpick, this many are a Slim Jim instead
local function reward(words)
  if L.add_slim_jim and T.random() < T.JIM_REWARD then
    L.add_slim_jim()
    L.tell("You Found A Slim Jim")
    return
  end
  L.add_pick()
  L.tell(words)
end

-- Neighborhoods: *0x8370D098 is the table (*0x8370D094 of them, 256 bytes each), the owner
-- team at +72, and +84 bit 7 set while it's contested. One that becomes yours has been
-- taken; one that stops being contested while still yours has been defended.
local function hood_step(ctx)
  if tick < hood_next then return end
  hood_next = tick + 100
  local count, base = r32(0x8370D094), r32(0x8370D098)
  if count == 0 or count > 256 or not G.pointer_ok(base) then return end
  if not my_team or my_team == 0xFFFFFFFF then my_team = G.call(ctx, G.TEAM_LOOKUP, { G.cstr(ctx, "Playas", 1) }) end
  for i = 0, count - 1 do
    local rec = base + i * 256
    local owner, contested = r32(rec + 72), (r8(rec + 84) & 0x80) ~= 0
    local was = hood_owner[i]
    if was ~= nil then
      local taken = owner == my_team and was ~= my_team
      local defended = owner == my_team and hood_contested[i] and not contested
      if (taken or defended) and T.random() < REWARD_CHANCE then
        reward("You Found A Lockpick")
        log("a lockpick from a neighborhood (%s)", taken and "taken" or "defended")
      end
    end
    hood_owner[i], hood_contested[i] = owner, contested
  end
end

-- Store robberies have no event to listen to. A jump in your cash close to the police
-- coming after you is the nearest thing: on foot and outside a mission.
local function robbery_step(p)
  local cash = r32(p + G.P.CASH)
  local heat = r32(p + G.P.NOTORIETY + 4 * 24)
  if heat >= 0x80000000 then heat = 0 end
  local now = os.clock()
  if cash_was and cash > cash_was and cash < 0x80000000 and cash - cash_was >= 50 then cash_at = now end
  if heat_was and heat > heat_was then heat_at = now end
  cash_was, heat_was = cash, heat
  if math.abs(cash_at - heat_at) < 10 and now - robbed_at > 120 and G.playing(p) and not PROBE.mission_flags() then
    robbed_at = now
    cash_at, heat_at = -100, -200
    if T.random() < REWARD_CHANCE then
      reward("You Found A Lockpick")
      log("a lockpick from a robbery")
    end
  end
end

-- -------------------------------------------------------------------- each update
-- Its own switch, and its own failure: anything wrong in here leaves the cars working.
local function witness_step(ctx, p)
  if witness_broken or (F.items.car_no_witnesses and F.on("car_no_witnesses")) then return end
  local crime = game ~= nil or tick < crime_until
  local ok, err = pcall(W.step, ctx, p, crime, tick, alarm ~= nil and not alarm.fade_at)
  if not ok then
    witness_broken = true
    log("witnesses off after an error: %s", tostring(err))
  end
end

local parked_set = {}   -- spot -> the chance it was given
local function more_parking()
  local n = r32(PARKING_COUNT)
  if n > 512 then return end
  for i = 0, n - 1 do
    local spot = PARKING + i * 108
    local chance = r32(spot + 92)
    if chance > 0 and chance < 100 and parked_set[spot] ~= chance then
      local more = math.min(100, math.ceil(chance * PARKED_CHANCE))
      w32(spot + 92, more)
      parked_set[spot] = more
    end
  end
end

local function step(ctx)
  -- 2.6.131: Freeze World (the world's time slowed ~100000 times while the menu or the flying camera is up) holds
  -- everything here too: the counts below are in updates, which go on while the world doesn't, so the Y that gets
  -- you in after a Slim Jim or a smash went to a frozen game and was lost. Only the borrowed sets are kept on (the
  -- mod's own movement code still runs and swapped them out: the Slim Jim vanished from the hand).
  if wml.read_f32(G.TIME_DIV) > 2 then
    JIM.frozen = true
    local fp = G.player()
    if fp ~= 0 then
      if game and game.jim_set then pcall(JIM.keep_set, fp) end
      local sm = JIM.smash
      local owner = sm and sm.set and r32(fp + G.ANIM_OWNER) or 0
      if G.pointer_ok(owner) and r32(owner + G.OWNER_SET) ~= sm.set then w32(owner + G.OWNER_SET, sm.set) end
    end
    return
  end
  JIM.frozen = false
  tick = tick + 1
  local p = G.player()
  if p == 0 or r8(G.MULTIPLAYER) ~= 0 then
    if game then stop_game(p ~= 0 and ctx or nil) end
    clear_prompt()
    last_p = p
    return
  end
  if p ~= last_p then
    last_p = p
    AUDIO.stop(AUDIO.ALARM)
    cars, mine, hot, alarm, bolo = {}, {}, {}, nil, {}
    nearby, sweep_list, sweep_at, seen, driven = {}, {}, 0, {}, {}
    hood_owner, hood_contested = {}, {}
    cash_was, heat_was = nil, nil
    request, enter_due, replay_left = false, nil, 0
    W.reset()
  end
  local private = F and F.innerCar and F.innerCar.near and not game and not JIM.smash and not MENU.is_open() and G.playing(p) and not L.screen()
  if not on() and private then
    request,enter_due,replay_left=false,nil,0
    target,blocker=nil,true
    UI.theft=nil
    hold_keys(true,true)
    return
  end
  if not on() then
    request,enter_due,replay_left=false,nil,0
    if game then stop_game(ctx) end
    clear_prompt()
    return
  end
  witness_step(ctx, p)
  if tick % 100 == 0 then pcall(more_parking) end
  alarm_step(ctx, p)
  shake_step(ctx)
  startle_step(ctx, p)
  if JIM.smash then JIM.smash_step(ctx, p) end
  JIM.keep_vitals(p, game ~= nil or JIM.smash ~= nil or enter_due ~= nil or (replay_left or 0) > 0)
  if glass_due and tick >= glass_due then
    glass_due = nil
    if not AUDIO.glass() then cue(ctx, GLASS_CUE) end
  end
  if engine_due and tick >= engine_due then
    if G.vehicle_alive(engine_car.object, engine_car.handle) then pcall(G.call, ctx, ENGINE_RUN, { engine_car.object }) end
    engine_due, engine_car = nil, nil
  end
  if game then game_step(ctx, p) return end
  if enter_due and tick >= enter_due then
    enter_due, replay_left = nil, 4
  end
  hood_step(ctx)
  robbery_step(p)
  riding(ctx, p)
  if game then return end
  if G.playing(p) then sweep(p) end
  if private then
    target,blocker,request,enter_due,replay_left=nil,true,false,nil,0
    UI.theft=nil
    hold_keys(true,true)
    return
  end
  if tick % 5 == 0 then look(ctx, p) end
  if JIM.smash then request = false return end   -- (the take plays out; nothing starts over it)
  if target and not request then
    for _, k in ipairs(keys) do
      if wml.key_pressed(k) then request = true end
    end
    if wml.key_pressed(smash_key) then request = "smash" end
  end
  if request then
    local what = request
    request = false
    if target then
      if what ~= "smash" and jims() > 0 then start_jim(ctx, p, target)
      elseif what == "smash" or L.picks() <= 0 then
        if target.entry.open_top then climb_in(ctx, p, target) else smash(ctx, p, target) end
        clear_prompt()
      else start_pick(ctx, p, target) end
    end
  end
end

function T.after(ctx)
  if broken then return end
  local ok, err = pcall(step, ctx)
  if not ok then
    broken = true
    pcall(stop_game, ctx)
    clear_prompt()
    log("off after an error: %s", tostring(err))
  end
end

-- From the controller read: blank (a minigame has the pad), the buttons to hide from the
-- game, and the ones to press for it.
function T.controller(buttons)
  pad_now = buttons
  if broken or not PAD then return false, 0, 0 end
  local replay = 0
  if replay_left > 0 and not JIM.frozen then
    replay_left = replay_left - 1
    replay = PAD.Y
  end
  -- (the game sees nothing pressed, but the right stick is left it: the camera's still yours)
  if game or tick < hold_until then return true, 0, 0, true end
  local down, x_down = (buttons & PAD.Y) ~= 0, (buttons & PAD.X) ~= 0
  if target or blocker then
    if target and down and not y_prev then request = request or true end
    if target and x_down and not x_prev then request = "smash" end
    y_prev, x_prev = down, x_down
    return false, target and (PAD.Y | PAD.X) or PAD.Y, replay
  end
  y_prev, x_prev = down, x_down
  return false, 0, replay
end

-- A trunk only opens once its car is open to you: picked, or broken into and started.
function T.trunk_open(ctx, c)
  if broken or not on() or PROBE.mission_flags() then return true end
  local x, _, z = pos_of(c.object)
  local e = entry_of(ctx, { object = c.object, handle = c.handle, x = x, z = z })
  return e.state ~= "locked" and e.state ~= "smashed"
end

function T.setup(features)
  F = features
  F.add_rows("Weapons", nil, {
    { id = "car_theft", label = "Locked Cars", kind = "toggle", needs = "none", v = S("car_theft", false),
      help = "Almost every parked car is locked. Pick the lock or smash the window, then hotwire it or search it for the keys." },
    { id = "car_no_witnesses", label = "Locked Cars: No Witnesses", kind = "toggle", needs = "none", v = S("car_no_witnesses", false),
      help = "Nobody notices you at a car. Off, police and passers-by who see you can bring notoriety, phone it in or run to an officer." },
  })
end

function T.install(menu, loadout)
  MENU, L = menu, loadout
  PAD = MENU.PAD
  local list = {}
  for k in tostring(S("car_theft_keys", "F,E")):upper():gmatch("[^,%s]+") do list[#list + 1] = k end
  if #list > 0 then keys = list end
  smash_key = tostring(S("car_theft_smash_key", "R")):upper()
  L.trunk_gate = T.trunk_open
  W.setup(F, L, raise)
  -- Forgive and Forget: forgiven by the police, and every car of yours forgotten with it.
  G.hook(FORGIVE, function(ctx)
    local p = G.player()
    local ok, before = pcall(notoriety_now, p)
    ctx:call_original()
    if ok and before > 0 and p ~= 0 then
      local ok2, now = pcall(notoriety_now, p)
      if ok2 and now <= 0 then T.forgive() end
    end
  end)
  G.hook(PARKING_LIMIT, function(ctx)
    ctx:call_original()
    if not broken and on() then ctx:set_r(3, (ctx:r(3) + PARKED_EXTRA) & 0xFFFFFFFF) end
  end)
  -- The game starts the engine itself as you sit down: not in a car that hasn't been started yet.
  G.hook(ENGINE_RUN, function(ctx)
    local ok, hold = pcall(function()
      local v = ctx:r(3) & 0xFFFFFFFF
      local e = not broken and on() and G.pointer_ok(v) and cars[r32(v + 68)]
      return e and (e.state == "picked" or e.state == "smashed")
    end)
    if ok and hold then return end
    ctx:call_original()
  end)
end

-- For the tests.
function T.target() return target end
function T.blocker() return blocker end
function T.game() return game end
function T.game_stop() stop_game(nil) end
function T.cars() return cars end
function T.hot() return hot end
function T.alarm() return alarm end
function T.bolo() return bolo end
function T.forgive()
  bolo, hot = {}, {}
  if alarm then alarm.building = false end
  pcall(W.forgive)
  log("forgiven: the police forget every car")
end
function T.is_broken() return broken end
function T.reset()
  broken, witness_broken, tick, last_p, request, enter_due, replay_left, rest_until, crime_until = false, false, 0, nil, false, nil, 0, 0, 0
  if game then stop_game(nil) end
  cars, mine, hot, alarm, bolo = {}, {}, {}, nil, {}
  nearby, sweep_list, sweep_at, seen, driven = {}, {}, 0, {}, {}
  hood_owner, hood_contested, hood_next, my_team = {}, {}, 0, nil
  cash_was, heat_was, cash_at, heat_at, robbed_at = nil, nil, -100, -200, -1000
  clear_prompt()
  y_prev, x_prev, pad_now, police_next = false, false, 0, 0
  rumble_now, kick_until, wire_next, engine_due, engine_car, shake = 0, 0, 0, nil, nil, nil
  startle_until = nil
  hold_until, glass_due, JIM.smash = 0, nil, nil
  W.reset()
end

return T
