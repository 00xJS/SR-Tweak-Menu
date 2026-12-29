-- GTA Inspired Precise Aim 1.1 for Saints Reborn

-- Game addresses
local A = {
  PLAYER        = 0x8309ABEC,
  OBJECTS       = 0x830866C8,
  CAMERA        = 0x827D9778,
  CAMERA_MODE   = 0x827DA15C,
  CLOCK         = 0x827AA6E0,   -- game clock, ms
  MENU_WORDS    = { 0x839E0DF8, 0x839E0FB0, 0x82FFE434, 0x82FFE43C },
  WEAPON_TABLE  = 0x832ABCA8,
  WEAPON_COUNT  = 0x832ABCAC,
  CROUCH_OFFSET = 0x827D937C,   -- camera_free.xtbl crouch_y_offset
  INVERT        = 0x829B83F2,   -- bit 0x40 invert X, 0x20 invert Y
  HUD_BITMAPS   = 0x827AF1C8,   -- HUD bitmap table, 8 bytes per entry (name, handle)
  BIND_TABLE    = 0x829CC818,   -- the controller scheme's buttons, 16 bytes per action
  AXIS_TABLE    = 0x829CCD28,   -- the stick bindings, 16 bytes per action
  PAD_STATE     = 0x832BAAE8,   -- right stick deadzone at +520
  -- camera_free.xtbl pan multipliers, the look timer
  SLOW_PAN_H    = 0x827D9348,
  SLOW_PAN_V    = 0x827D934C,
  FAST_PAN      = 0x827D9350,

  -- functions
  FRAME_FN      = 0x82167690,   -- per-frame player update
  PAD_READ      = 0x82788EC4,   -- XamInputGetState (state r5); the port merges keyboard and mouse in here
  CAMERA_UPDATE = 0x82109608,
  CAMERA_TURN   = 0x8210D518,   -- third-person camera step (f1 = frame time)
  FIRE          = 0x82470A50,   -- fires the equipped gun (character r3); the clip loses a round
  ASSIST_FN     = 0x824878D0,   -- the game's target tracking
  RAISE_FN      = 0x82449708,   -- weapon raise (character, on, hold ms)
  CROUCH_FN     = 0x82461F58,   -- the game's own "crouch now"
  SPREAD_FN     = 0x824703A8,   -- weapon cone (out min r3, out max r4, character r7)
  DRAW_BITMAP   = 0x8227E720,   -- HUD bitmap draw (handle r3, scale f4)
}
A.CAM_POS    = A.CAMERA + 44
A.CAM_RIGHT  = A.CAMERA + 80
A.CAM_UP     = A.CAMERA + 92
A.CAM_FWD    = A.CAMERA + 104
A.CAM_FOV    = A.CAMERA + 188
A.TURN_YAW   = A.CAMERA + 320
A.TURN_YAW2  = A.CAMERA + 324
A.TURN_PITCH = A.CAMERA + 336
A.TRACK_YAW  = A.CAMERA + 344   -- extra turn speeds (radians per second), added to the
A.TRACK_PITCH = A.CAMERA + 340  -- look input by the camera step and cleared after it
A.BODY_YAW   = A.CAMERA + 356   -- his heading at the camera's last step
A.LOOK_SPEED_X, A.LOOK_SPEED_Y = A.CAMERA + 312, A.CAMERA + 316  -- OPTIONS > CONTROLS look sensitivity

local P_POS, P_RIGHT, P_UP, P_FWD = 20, 32, 44, 56
local P_FLAGS, P_MOVE, P_STATE, P_SEAT, P_EXPIRY, P_EQUIP, P_RAGDOLL = 0xD8, 0x200, 508, 2496, 0x7C8, 3548, 780
local CROUCH_BIT = 0x20000000
local VEH_RAISE_BITS = 0x88024120

local VEHICLE  = { [7] = true, [21] = true }
local GAMEPLAY = { [6] = true, [7] = true, [15] = true, [16] = true, [17] = true, [18] = true, [21] = true }
local RMB = 2
local RETICLE_FIRST, RETICLE_LAST = 9, 19
local SLOT_STRIDE, SLOT_ID, SLOT_MIN, SLOT_MAX = 520, 0x20, 0xA8, 0xAC

-- Weapons that are not aimed like a gun: the sniper rifle keeps the game's own scope, grenades and melee weapons
-- keep the game's own handling.
local GRENADES = { "grenade", "bombsml", "molotov", "pipe_bomb" }
local MELEE_WEAPONS = { "knife", "knifel", "baseball_bat", "nightstick", "tire_iron", "kabob", "40oz" }
local NO_AIM = { sniper_rifle = true }
for _, n in ipairs(GRENADES) do NO_AIM[n] = true end
for _, n in ipairs(MELEE_WEAPONS) do NO_AIM[n] = true end

-- Settings
local function on(v) return v == 1 or v == true or v == "1" end
local function setting(name, default)
  local v = wml.setting(name, default)
  if v == nil then return default end
  return v
end
local function num(name, default, lo, hi)
  local v = tonumber(setting(name, default)) or default
  if lo and v < lo then v = lo end
  if hi and v > hi then v = hi end
  return v
end

local S = {
  aim_key        = setting("aim_key", 2),
  aim_toggle     = on(setting("aim_toggle", 0)),
  aim_speed      = num("aim_speed", 8.0, 0.5, 40),
  raise_hold_ms  = 500,
  remap_melee    = on(setting("remap_melee", 1)),
  melee_key      = setting("melee_key", "X"),
  aim_body_max   = num("aim_body_max", 20, 0, 180),
  face_aim       = on(setting("face_aim", 1)),
  recoil         = on(setting("recoil", 1)),
  recoil_kick    = num("recoil_kick", -0.6, -5, 5),         -- degrees the aim climbs per shot
  recoil_recover = num("recoil_recover", 0.5, 0, 1),       -- how much of the climb settles back
  dot            = on(setting("dot_reticle", 1)),
  dot_size       = num("dot_size", 0.9, 0.3, 8),           -- period size (1 = the font's own size)
  dot_alpha      = num("dot_opacity", 235, 30, 255),
  dot_enemy      = on(setting("dot_enemy_red", 1)),        -- red dot over an enemy
  dot_friend     = on(setting("dot_friendly_x", 1)),       -- green x over a friendly
  dot_friend_sz  = num("dot_friendly_size", 0.9, 0.3, 6),
  dot_dx         = num("dot_nudge_x", 0, -40, 40),         -- pixels, to centre it by eye
  dot_dy         = num("dot_nudge_y", 0, -40, 40),
  hitmarker      = on(setting("hitmarker", 1)),
  hit_hits       = on(setting("hitmarker_hits", 1)),       -- also a small mark for hits that don't kill
  hit_size       = num("hitmarker_size", 0.6, 0.3, 6),
  hit_head_size  = num("headshot_size", 1.0, 0.5, 6),     -- the gold x's size, as a multiple of hitmarker_size
  hit_time       = num("hitmarker_time", 0.4, 0.1, 2),     -- seconds
  hit_head       = num("headshot_damage", 600, 0, 100000), -- a kill asking this much or more is a headshot (0 = off)
  lock_mode      = tostring(setting("lock_on", "soft")):lower(),   -- off, soft or hard
  lock_range     = num("lock_range", 30, 5, 100),                  -- metres
  lock_cone_soft = num("lock_soft_cone", 15, 1, 45),               -- degrees around the aim a target can be snapped to
  lock_cone_hard = num("lock_hard_cone", 70, 3, 120),              -- degrees a target can be picked from
  lock_pull_soft = num("lock_soft_pull", 30.0, 2, 80),
  lock_pull_hard = num("lock_hard_pull", 40.0, 1, 120),
  lock_height    = num("lock_height", 1.7, 0.2, 2.5),              -- metres above a person's position (only when their size can't be read)
  lock_aim_point = num("lock_aim_point", 0.8, 0.3, 1.0),          -- where on a person the lock aims: share of their height from the feet (0.8 upper chest, 0.93 head)
  lock_fov_scale = num("lock_fov_scale", 1.0, 0.3, 2),             -- the camera's vertical field of view as a multiple of the game's fov number
  lock_off_screen = on(setting("lock_off_screen", 0)),             -- hard lock may pick and swap to enemies that are off screen
  lock_off_cone  = num("lock_off_screen_cone", 100, 3, 150),       -- degrees off screen enemies can be picked from
  lock_auto_next = on(setting("lock_auto_next", 0)),               -- hard lock moves on to the next enemy by itself
  lock_near      = num("lock_near_range", 6, 1, 30),               -- metres: closer than this, hard lock takes the closest to you
  lock_atk_cone  = num("lock_attack_cone", 100, 10, 180),          -- degrees: an attacker must be facing within this of you
  lock_atk_grace = num("lock_attack_grace", 2.0, 0, 10),           -- seconds an attacker stays a target after he stops looking like one
  lock_flee_ids  = tostring(setting("lock_flee_ids", "6,7")),      -- behaviour numbers (data +0xE84) of people running away
  lock_lead      = num("lock_lead", 1.0, 0, 2),                    -- how much to look ahead for movement (0 = off)
  police_stance  = on(setting("police_stance", 1)),                -- aim with the police officers' stance after standing still
  police_delay   = num("police_delay", 1, 0, 60),                  -- seconds standing still in Precise Aim before it starts
  slowmo         = on(setting("slowmo", 1)),                       -- slow motion in a vehicle
  slowmo_speed   = num("slowmo_speed", 0.5, 0.3, 0.9),             -- game speed during slow motion (1 = normal)
  slowmo_time    = num("slowmo_time", 10, 5, 15),                  -- seconds one full bar lasts
  slowmo_infinite = on(setting("slowmo_infinite", 0)),           -- 1 = the bar never runs down
  slowmo_recharge = num("slowmo_recharge", 1.0, 0.2, 5),           -- how fast the bar refills compared with how fast it drains (1 = the same)
  slowmo_kills   = on(setting("slowmo_kills_only", 0)),            -- 1 = the bar only refills by killing people with a gun
  slowmo_kill_gain = num("slowmo_kill_refill", 0.15, 0.01, 1),     -- bar refill per kill (1 = a full bar)
  slowmo_head_gain = num("slowmo_headshot_bonus", 0.1, 0, 1),      -- extra refill for a headshot kill
  slowmo_kills_full = on(setting("slowmo_kills_start_full", 1)),   -- kills-only mode: start with a full bar
  slowmo_bar_x   = num("slowmo_bar_x", 985, 0, 1500),              -- bar centre, in HUD units from the left (the screen is 720 units high)
  slowmo_bar_y   = num("slowmo_bar_y", 113, 0, 800),               -- bar centre, in HUD units from the top
  slowmo_bar_size = num("slowmo_bar_size", 0.8, 0.3, 4),           -- size of the bar (1 = default)
  slowmo_bar_layout = tostring(setting("slowmo_bar_layout", "vertical")):lower(),   -- vertical (by the weapon wheel) or horizontal
  slowmo_bar_vx  = num("slowmo_bar_vx", 1224, 0, 1500),            -- vertical layout: centre x, y and size
  slowmo_bar_vy  = num("slowmo_bar_vy", 113, 0, 800),
  slowmo_bar_vsize = num("slowmo_bar_vsize", 1.0, 0.3, 4),
  slowmo_bar     = on(setting("slowmo_bar", 1)),                   -- show the bar
  slowmo_tint    = math.floor(num("slowmo_tint", 1, 0, 5) + 0.5),   -- 0 off, 1 default, 2 muted, 3 sepia, 4 muted sepia, 5 custom
  slowmo_tint_r  = num("slowmo_tint_r", 0.95, 0, 2),               -- custom tint (slowmo_tint = 5)
  slowmo_tint_g  = num("slowmo_tint_g", 0.65, 0, 2),
  slowmo_tint_b  = num("slowmo_tint_b", 1.25, 0, 2),
  slowmo_bar_warn = num("slowmo_bar_warn", 0.25, 0, 0.6),         -- bar blinks below this fraction (0 = off)
  slowmo_saturation = num("slowmo_saturation", 0.6, 0, 1),         -- colour left during slow motion (1 = unchanged)
  slowmo_vignette = num("slowmo_vignette", 0.35, 0, 0.5),            -- dark screen edges during slow motion (0 = off)
  slowmo_contrast = num("slowmo_contrast", 1.1, 0.8, 1.5),         -- contrast (1 = unchanged = off)
  pad_slowmo     = setting("pad_slowmo", "RS"),
  slowmo_key     = setting("slowmo_key", "F10"),
  shoulder_key   = setting("shoulder_key", "Z"),                   -- keyboard: swap the camera to the other shoulder
  shoulder_pad   = setting("shoulder_pad", ""),                    -- controller: the same (one button = tap it, A+B = both together)
  shoulder_dpad  = on(setting("shoulder_dpad", 1)),                -- controller: while aiming, D-pad left = left shoulder, right = right
  lock_tfreeze   = on(setting("lock_target_freeze", 1)),            -- also hold the up/down aim while the hard-locked target moves
  lock_move      = num("lock_move_speed", 0.5, 0, 10),             -- m/s: moving faster than this counts as moving for the hard lock (0 = never)
  lock_break     = num("lock_break_speed", 1.2, 0.1, 20),          -- look speed (rad/s) that lets go of a hard lock
  start_preset   = tostring(setting("preset", "GTAV")),
  vehicle_fov    = num("vehicle_fov", 0.85, 0.5, 1.0),


  crouch_moving  = on(setting("crouch_while_moving", 1)),
  crouch_key     = setting("crouch_key", "C"),
  crouch_scale   = num("crouch_scale", 1.25, 0, 3),

  cone_model     = on(setting("cone_model", 1)),
  moving_speed   = num("moving_speed", 0.6, 0, 10),
  cone = {},
  reticle_cone   = on(setting("reticle_follows_cone", 1)),
  reticle_grow   = num("reticle_grow", 0.4, 0, 2),
  reticle_shrink = num("reticle_shrink", 0.5, 0, 1),
  reticle_aim    = num("aim_reticle_scale", 0.8, 0.1, 2),
  reticle_vehicle = num("vehicle_reticle_scale", 0.7, 0.1, 2),


  pad            = on(setting("controller", 1)),
  pad_aim        = setting("pad_aim", "LT"),
  pad_melee      = setting("pad_melee", "LB"),
  pad_veh_aim    = setting("pad_vehicle_aim", "LB"),
  pad_veh_split  = num("pad_vehicle_split", 0.8, 0.3, 0.98),
  pad_direct_aim = on(setting("pad_aim_direct", 1)),
  pad_direct_hip = on(setting("pad_hip_direct", 1)),
  pad_direct_veh = on(setting("pad_vehicle_direct", 1)),
  pad_hip_x      = num("pad_hip_speed_x", 3.6, 0.1, 20),
  pad_hip_y      = num("pad_hip_speed_y", 2.2, 0.1, 20),
  pad_curve      = num("pad_aim_curve", 1.8, 1, 4),
  pad_boost      = num("pad_turn_boost", 0.5, 0, 2),
  pad_boost_time = num("pad_turn_boost_time", 0.35, 0.05, 2),
  pad_zoom_scale = on(setting("pad_zoom_scale", 1)),
  pad_game_sens  = on(setting("pad_use_game_sensitivity", 1)),
  mouse_game_sens = on(setting("mouse_use_game_sensitivity", 1)),
  aim_sens       = num("aim_sensitivity", 1.0, 0.1, 3.0),
  zoom_match     = on(setting("aim_zoom_match", 1)),
  pad_dz         = num("pad_deadzone", 0.08, 0, 0.5),
  pad_outer_dz   = num("pad_outer_deadzone", 0.03, 0, 0.3),
  pad_game_dz    = 0.24,
}
-- Aiming turns as fast as not aiming unless these are set; aim_sensitivity scales both.
S.pad_aim_x     = num("pad_aim_speed_x", S.pad_hip_x, 0.1, 20)
S.pad_aim_y     = num("pad_aim_speed_y", S.pad_hip_y, 0.1, 20)
S.pad_boost_aim = num("pad_turn_boost_aim", S.pad_boost, 0, 2)
for _, k in ipairs({
    { "stand_hip", 1.00 }, { "stand_ads", 0.40 }, { "crouch_hip", 0.80 }, { "crouch_ads", 0.30 },
    { "move_hip", 1.60 }, { "move_ads", 0.70 }, { "crouch_move_hip", 1.30 }, { "crouch_move_ads", 0.55 },
   
     { "sprint", 2.00 }, { "vehicle_hip", 2.00 }, { "vehicle_ads", 1.00 } }) do
  S.cone[k[1]] = num("cone_" .. k[1], k[2], 0.01, 10)
end

-- Helpers
local function clamp(v, lo, hi) return v < lo and lo or (v > hi and hi or v) end
local function ok_num(v) return type(v) == "number" and v == v and v > -1e9 and v < 1e9 end
local function s16(v) return v >= 0x8000 and v - 0x10000 or v end
local function read_vec(a) return wml.read_f32(a), wml.read_f32(a + 4), wml.read_f32(a + 8) end
local function write_vec(a, x, y, z) wml.write_f32(a, x) wml.write_f32(a + 4, y) wml.write_f32(a + 8, z) end
local function clock_now() return wml.read_u32(A.CLOCK) or 0 end
local function key_ok(k)
  if type(k) == "number" then return k > 0 and k < 256 end
  return k ~= nil and k ~= "" and pcall(wml.key_down, k)
end
local function down(k) return k ~= nil and wml.key_down(k) == true end
local function wrap_pi(a) return (a + math.pi) % (2 * math.pi) - math.pi end

local FOLDER = wml.mod_folder
local function read_file(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local t = f:read("a")
  f:close()
  return t
end
local function write_file(path, text)
  local f = io.open(path, "w")
  if not f then wml.log("Precise Aim: could not write " .. path) return false end
  f:write(text)
  f:close()
  return true
end

local function set_facing(p, yaw)
  local r0x, r0y, r0z = read_vec(p + P_RIGHT)
  local r1x, r1y, r1z = read_vec(p + P_UP)
  local r2x, r2y, r2z = read_vec(p + P_FWD)
  local nfx, nfz = math.sin(yaw), math.cos(yaw)
  local cx, cy, cz = r1y * r2z - r1z * r2y, r1z * r2x - r1x * r2z, r1x * r2y - r1y * r2x
  local sign = (cx * r0x + cy * r0y + cz * r0z) >= 0 and 1 or -1
  write_vec(p + P_RIGHT, sign * nfz, 0, -sign * nfx)
  write_vec(p + P_UP, 0, 1, 0)
  write_vec(p + P_FWD, nfx, 0, nfz)
end
-- Upright: not tipped over or lying on the ground.
local function upright(p)
  local uy = wml.read_f32(p + P_UP + 4)
  return ok_num(uy) and uy >= 0.9
end
local function facing_of(p)
  if not upright(p) then return nil end
  return math.atan(wml.read_f32(p + P_FWD), wml.read_f32(p + P_FWD + 8))
end
local function camera_yaw()
  local fx, _, fz = read_vec(A.CAM_FWD)
  if not (ok_num(fx) and ok_num(fz)) or fx * fx + fz * fz < 1e-6 then return nil end
  return math.atan(fx, fz)
end

-- Controller: buttons, the game's scheme, the look stick
local PAD_BITS = {
  DPAD_UP = 0x0001, DPAD_DOWN = 0x0002, DPAD_LEFT = 0x0004, DPAD_RIGHT = 0x0008,
  START = 0x0010, BACK = 0x0020, LS = 0x0040, RS = 0x0080, LB = 0x0100, RB = 0x0200,
  A = 0x1000, B = 0x2000, X = 0x4000, Y = 0x8000,
}
local TRIGGER_ON = 30
local BIND_BITS = { [0] = 0x1000, 0x2000, 0x4000, 0x8000, 0x0100, 0x0200, 0, 0,
                    0x0008, 0x0001, 0x0004, 0x0002, 0x0010, 0x0020, 0x0040, 0x0080 }
local ACT = { weapon_menu = 0, sprint = 9, crouch = 14 }
local GAME = { sprint = PAD_BITS.RB, wheel = PAD_BITS.B, crouch = PAD_BITS.LS,
               look_x = { code = 0, neg = false }, look_y = { code = 1, neg = false } }

local VEH_KEYS = {
  LT = { "SPACE" }, RT = { 1 }, A = { "W", "ENTER" }, X = { "S" }, B = { "Q", "BACKSPACE" },
  Y = { "E" }, LB = { "Z", "X" }, RB = { "C", "X" }, LS = { "CTRL" }, RS = { "SHIFT", "V", 4 },
  BACK = { "TAB" }, START = { "ESC", "M" },
  DPAD_UP = { "UP" }, DPAD_DOWN = { "DOWN" }, DPAD_LEFT = { "LEFT" }, DPAD_RIGHT = { "RIGHT" },
}
local function any_key(list)
  for _, k in ipairs(list or {}) do if down(k) then return true end end
  return false
end

local function pad_input(name, what)
  if name == nil or name == 0 or name == "" or name == "0" then return nil end
  local n = tostring(name):upper():gsub("%s", "")
  if n == "LT" or n == "RT" then return { trigger = n, name = n } end
  if PAD_BITS[n] then return { bit = PAD_BITS[n], name = n } end
  wml.log("Precise Aim: " .. what .. " = " .. tostring(name) .. " is not a controller button")
  return nil
end

local function bind_bit(slot)
  local code = wml.read_u32(A.BIND_TABLE + slot * 16)
  if type(code) ~= "number" or code > 15 then return 0 end
  return BIND_BITS[code] or 0
end
local function axis_bind(action)
  local e = A.AXIS_TABLE + action * 16
  local code, neg = wml.read_u32(e), wml.read_u8(e + 4)
  if type(code) ~= "number" or code > 3 then code, neg = wml.read_u32(e + 8), wml.read_u8(e + 12) end
  if type(code) ~= "number" or code > 3 then return nil end
  return { code = code, neg = (neg or 0) ~= 0 }
end
local function read_bindings()
  if (wml.read_u32(A.BIND_TABLE + 12) or 0) == 0 then return end
  GAME.sprint, GAME.wheel, GAME.crouch = bind_bit(ACT.sprint), bind_bit(ACT.weapon_menu), bind_bit(ACT.crouch)
  local x, y = axis_bind(0), axis_bind(1)
  if x and y then GAME.look_x, GAME.look_y = x, y end
end

if not key_ok(S.aim_key) then wml.log("Precise Aim: aim_key is not a usable key; mouse aiming is off") S.aim_key = nil end
if S.remap_melee and not key_ok(S.melee_key) then
  wml.log("Precise Aim: melee_key is not a usable key; melee stays on right mouse")
  S.remap_melee = false
end
if S.crouch_moving and not key_ok(S.crouch_key) then S.crouch_key = nil end
if S.pad then
  S.pad_aim     = pad_input(S.pad_aim, "pad_aim")
  S.pad_melee   = pad_input(S.pad_melee, "pad_melee")
  S.pad_veh_aim = pad_input(S.pad_veh_aim, "pad_vehicle_aim")
  S.pad_slowmo  = pad_input(S.pad_slowmo, "pad_slowmo")
  if S.pad_melee and S.pad_melee.trigger then S.pad_melee = nil end
else
  S.pad_aim, S.pad_melee, S.pad_veh_aim, S.pad_slowmo = nil, nil, nil, nil
end
if S.pad_slowmo and S.pad_slowmo.trigger then S.pad_slowmo = nil end
if S.slowmo_key == "" or S.slowmo_key == 0 or not key_ok(S.slowmo_key) then S.slowmo_key = nil end
if S.shoulder_key == "" or S.shoulder_key == 0 or not key_ok(S.shoulder_key) then S.shoulder_key = nil end
do
  local mask, n = 0, 0
  local raw = S.pad and S.shoulder_pad
  if raw ~= nil and raw ~= "" and raw ~= 0 and raw ~= "0" then
    for part in tostring(raw):gmatch("[^+]+") do
      local b = pad_input(part, "shoulder_pad")
      if b and b.bit then mask, n = mask | b.bit, n + 1 else mask, n = 0, 0 break end
    end
  end
  S.pad_shoulder = mask ~= 0 and { mask = mask, n = n } or nil
  local c = S.pad and pad_input(setting("pad_preset_cycle", "BACK"), "pad_preset_cycle")
  S.pad_cycle = c and c.bit and c or nil
end
S.pad_aim_lt = S.pad_aim ~= nil and S.pad_aim.trigger == "LT"
S.veh_split = math.floor(S.pad_veh_split * 255)
local ANY_AIM = S.aim_key ~= nil or S.pad_aim ~= nil or S.pad_veh_aim ~= nil

-- Weapons
local W = { built = false, retry_at = 0, by_id = {}, by_name = {}, rec = nil, name = nil, misses = 0, miss_key = nil }

local function read_name(addr)
  if type(addr) ~= "number" or addr < 0x80000000 or addr >= 0xC0000000 then return nil end
  local out = {}
  for w = 0, 12 do
    local v = wml.read_u32(addr + w * 4)
    if type(v) ~= "number" then return nil end
    for b = 3, 0, -1 do
      local c = (v >> (b * 8)) & 0xFF
      if c == 0 then return table.concat(out) end
      if c < 32 or c > 126 then return nil end
      out[#out + 1] = string.char(c)
    end
  end
  return nil
end

local function table_changed()
  return wml.read_u32(A.WEAPON_TABLE) ~= W.base or wml.read_u32(A.WEAPON_COUNT) ~= W.count
end

local function build_weapons(frame)
  if W.built and not table_changed() then return true end
  W.built = false
  if frame < W.retry_at then return false end
  W.retry_at = frame + 60
  local base, cnt = wml.read_u32(A.WEAPON_TABLE), wml.read_u32(A.WEAPON_COUNT)
  if type(base) ~= "number" or base == 0 or type(cnt) ~= "number" or cnt <= 0 or cnt > 4096 then return false end
  W.by_name, W.by_id = {}, {}
  for i = 0, cnt - 1 do
    local slot = base + i * SLOT_STRIDE
    local nm = read_name(wml.read_u32(slot))
    if nm and nm ~= "" then
      local mn, mx = wml.read_f32(slot + SLOT_MIN), wml.read_f32(slot + SLOT_MAX)
      local e = { name = nm, min = mn, max = mx,
                  cone = ok_num(mx) and ok_num(mn) and mx > 0 and mx <= 1.0 and mn >= 0 and mn <= mx }
      W.by_name[nm] = e
      local id = wml.read_u32(slot + SLOT_ID)
      if id and id ~= 0 then W.by_id[id] = e end
    end
  end
  W.built = next(W.by_id) ~= nil
  W.base, W.count = base, cnt
  return W.built
end

local function equipped_weapon(p, frame)
  if p == 0 then return nil end
  local w = wml.read_u32(p + P_EQUIP)
  if type(w) ~= "number" or w == 0 then W.rec, W.name = nil, nil return nil end
  local direct, alt = wml.read_u32(w + 8), wml.read_u32(w + 16)
  if type(alt) == "number" and alt ~= 0 then alt = wml.read_u32(alt + 8) end
  if W.built and w == W.rec and direct == W.direct and alt == W.alt then
    if W.name or frame < W.retry_at then return W.name end
    W.built = false
  end
  if not build_weapons(frame) then return nil end
  local e = W.by_id[alt] or W.by_id[direct]
  W.rec, W.direct, W.alt, W.name = w, direct, alt, e and e.name or nil
  local key = w .. ":" .. tostring(direct) .. ":" .. tostring(alt)
  if key ~= W.miss_key then W.miss_key, W.misses = key, 0 end
  if e then
    W.misses = 0
  else
    W.misses = W.misses + 1
    W.built, W.retry_at = false, frame + (W.misses < 5 and 60 or 180)
  end
  return W.name
end

local function aims_with(name) return type(name) == "string" and name ~= "" and not NO_AIM[name] end

-- Camera presets, camera.cfg, tuning keys
local LIM = { zoom = { -3.5, 1.6 }, fov = { 0.5, 1.0 }, height = { 0.8, 2.6 }, shoulder = { -1.5, 1.5 } }
local FILES = { presets = FOLDER .. "/presets.ini", state = FOLDER .. "/camera.cfg" }
local PR = { list = {}, order = {}, name = nil, style = "zoom", zoom = 0, fov = 1, height = 1.7, shoulder = 0.6 }

local function add_preset(name, p)
  if not (p.zoom and p.fov and p.height and p.shoulder) then
    wml.log("Precise Aim: preset [" .. name .. "] is missing a value and was skipped")
    return
  end
  p.name, p.style = name, p.style or "zoom"
  for k, l in pairs(LIM) do p[k] = clamp(p[k], l[1], l[2]) end
  if not PR.list[name] then PR.order[#PR.order + 1] = name end
  PR.list[name] = p
end

local function parse_presets(text)
  if not text then return end
  local name, cur = nil, nil
  local function flush() if name and cur then add_preset(name, cur) end end
  for raw in text:gmatch("[^\r\n]+") do
    local line = (raw:gsub("%s*[;#].*$", ""))
    local hdr = line:match("^%s*%[(.-)%]%s*$")
    if hdr then
      flush()
      name = hdr:match("^%s*(.-)%s*$")
      cur = (name ~= "") and {} or nil
    elseif cur then
      local k, v = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
      if k == "style" then cur.style = (v:lower() == "orbit") and "orbit" or "zoom"
      elseif LIM[k] then cur[k] = tonumber(v) end
    end
  end
  flush()
end

local function apply_preset(name)
  local p = PR.list[name]
  if not p and type(name) == "string" then   -- names are matched ignoring case
    for n, q in pairs(PR.list) do
      if n:lower() == name:lower() then name, p = n, q break end
    end
  end
  if not p then return false end
  PR.name, PR.style = name, p.style
  PR.zoom, PR.fov, PR.height, PR.shoulder = p.zoom, p.fov, p.height, p.shoulder
  return true
end

parse_presets(read_file(FILES.presets))
if #PR.order == 0 then
  add_preset("GTAV", { style = "orbit", zoom = -0.51, fov = 0.78, height = 1.68, shoulder = 0.40 })
end
if not apply_preset(S.start_preset) then apply_preset(PR.order[1]) end
PR.v = { zoom = PR.zoom, fov = PR.fov, height = PR.height, shoulder = PR.shoulder }   -- what the camera uses: glides to the preset

local CFG = { last = nil, dirty = false }
local function cfg_text()
  return string.format("preset = %s\nside = %d\n", PR.name, (CFG.side or 1) < 0 and -1 or 1)
end
local function apply_cfg(text)
  for line in text:gmatch("[^\r\n]+") do
    local k, v = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
    if k == "preset" and v ~= "" then apply_preset(v)
    elseif k == "side" then CFG.side = (tonumber(v) or 1) < 0 and -1 or 1 end
  end
  CFG.last = text
end
local function save_cfg()
  local text = cfg_text()
  if write_file(FILES.state, text) then CFG.last = text end
  CFG.dirty = false
end
do
  local text = read_file(FILES.state)
  if text and text ~= "" then apply_cfg(text) end
end

local MODS = { CTRL = "CTRL", CONTROL = "CTRL", ALT = "ALT", SHIFT = "SHIFT" }
local TUNE = { fired = false }

local function bind(name, default)
  local out, raw = {}, setting(name, default)
  if raw ~= nil and raw ~= "" then
    local mod, key = nil, raw
    if type(raw) == "string" then
      local m, rest = raw:match("^%s*(%a+)%s*%+%s*(.-)%s*$")
      if m and MODS[m:upper()] then mod, key = MODS[m:upper()], rest end
      key = tonumber(key) or key
    end
    if key_ok(key) then
      pcall(wml.take_key, key)
      out.key, out.mod = key, mod
    else
      wml.log("Precise Aim: " .. name .. " is not a usable key")
    end
  end
  if out.key == nil then return nil end
  return out
end

local function step_preset(d)
  local i = 1
  for k, n in ipairs(PR.order) do if n == PR.name then i = k break end end
  apply_preset(PR.order[((i - 1 + d) % #PR.order) + 1])
  CFG.dirty = true
  pcall(wml.overlay_text, "Camera: " .. tostring(PR.name))
end
TUNE.prev = bind("key_preset_prev", "CTRL+K")
TUNE.next = bind("key_preset_next", "CTRL+Y")

-- Runtime state
local st = {
  player = 0, last_player = 0, frames = 0, clock = 0, last_clock = nil,
  paused = false, frozen = 0, in_veh = false, seated = false,
  equipped = nil, last_gun = nil,
  pad_buttons = 0, pad_lt = 0, pad_rt = 0, pad_lx = 0, pad_ly = 0, pad_rx = 0, pad_ry = 0,
  pad_edit = false, pad_veh_edit = false, pad_remap = false, pad_hold = false,
  aim_input = false, aim_held_prev = false, aim_tog = false, aim_latch = false,
  shift = false, prev_shift = false, prev_latch = false, sprint_wins = false,
  shift_taken = false, kb_melee = false, rmb_hold = false,
  fallen = false,
  wheel = false, wheel_until = 0, switching = false,
  aiming = false,
  raise = false, armed = false, hold_raise = false, sprint_wait = 0,
  blend = 0.0,
  rc_up = 0, rc_back = 0,
  crouched = false, crouch_now = 0.0, crouch_prev = false, crouch_key_prev = false,
  crouch_at = 0, crouch_until = 0, move_state = 0, speed = 0.0, sx = nil, sz = nil, sclock = nil,
  veh_kb = false, veh_zone = 0, veh_pad = false, veh_aim = false, veh_tog = false, veh_held_prev = false, vblend = 0.0, veh_held = false,
  cam_saved = false, saved_pos = { 0, 0, 0 }, written_pos = { 0, 0, 0 },
  fov_base = 60.0, fov_written = false, fov_last = nil,
  turn_x = 0.0, turn_y = 0.0, direct_was = false, turn_frame = -100, edge_time = 0,
  ret_now = 1.0, ret_handles = {}, ret_set = {},
}

-- Start clean, also after a reload
pcall(wml.take_key, "SHIFT", false)
pcall(wml.take_key, RMB, false)
pcall(wml.force_key, RMB, false)

local function riding() return st.in_veh or st.seated end
local function allowed()
  return wml.read_u32(A.CAMERA) == 0 and GAMEPLAY[wml.read_u32(A.CAMERA_MODE)] == true
end
local function menu_up()
  for _, a in ipairs(A.MENU_WORDS) do if (wml.read_u32(a) or 0) ~= 0 then return true end end
  return false
end
local function seat_is_vehicle(p)
  if p == 0 then return false end
  local s = wml.read_u32(p + P_STATE) or 0
  if s == 9 or s == 12 then return false end
  local idx = (wml.read_u32(p + P_SEAT) or 0) & 0xFFFF
  if idx == 0 or idx >= 4096 then return false end
  local ob = wml.read_u32(A.OBJECTS + 12 + idx * 16) or 0
  return ob ~= 0 and (wml.read_u32(ob + 72) or 0) == 5
end
local function pad_down(b)
  if b == nil then return false end
  if b.trigger == "LT" then return st.pad_lt > TRIGGER_ON end
  if b.trigger == "RT" then return st.pad_rt > TRIGGER_ON end
  return (st.pad_buttons & b.bit) ~= 0
end
local function pad_bits(mask)
  return (st.pad_buttons & mask) ~= 0
end

local function cone_mult(ads)
  if st.seated then return ads and S.cone.vehicle_ads or S.cone.vehicle_hip end
  local s
  if st.move_state == 3 and not ads then s = "sprint"
  elseif st.speed > S.moving_speed then s = st.crouched and "crouch_move" or "move"
  else s = st.crouched and "crouch" or "stand" end
  if s ~= "sprint" then s = s .. (ads and "_ads" or "_hip") end
  return S.cone[s] or 1.0
end

-- Per frame: read the inputs, decide the state
local function update_inputs(p, clock)
  st.shift = down("SHIFT") or pad_bits(GAME.sprint)

  local mouse = down(S.aim_key)
  local held = mouse or (pad_down(S.pad_aim) and not (S.pad_aim_lt and st.kb_melee))
  if S.aim_toggle then
    local live = p ~= 0 and not st.paused and allowed()
    if live and held and not st.aim_held_prev then st.aim_tog = not st.aim_tog end
    if p == 0 or (st.shift and not st.prev_shift) or st.seated or st.in_veh or st.fallen
       or not aims_with(st.equipped) then
      st.aim_tog = false
    end
    st.aim_input = st.aim_tog
  else
    st.aim_input = held
  end
  st.aim_held_prev = held

  local va = S.pad_veh_aim
  st.veh_kb = va ~= nil and any_key(VEH_KEYS[va.name])
  if (st.seated or st.in_veh) and va and not st.paused then
    if va.trigger then
      local v = va.trigger == "LT" and st.pad_lt or st.pad_rt
      if v <= TRIGGER_ON or st.veh_kb then st.veh_zone, st.veh_pad = 0, false
      elseif v < S.veh_split then
        st.veh_zone = st.veh_zone + 1
        if st.veh_zone >= 3 then st.veh_pad = true end
      end
    else
      st.veh_pad = pad_down(va) and not st.veh_kb
    end
  else
    st.veh_zone, st.veh_pad = 0, false
  end
  local rd = riding()
  local veh_held = mouse or (va ~= nil and va.bit ~= nil and st.veh_pad)
  if not rd then
    st.veh_tog = false
  elseif S.aim_toggle and not st.paused and veh_held and not st.veh_held_prev then
    st.veh_tog = not st.veh_tog
  end
  st.veh_held_prev = veh_held
  local veh_in = veh_held
  if S.aim_toggle then veh_in = st.veh_tog end
  if rd then
    st.aim_latch = veh_in or (va ~= nil and va.trigger ~= nil and st.veh_pad)
  else
    st.aim_latch = st.aim_input
  end

  if st.seated or st.in_veh or not st.shift then
    st.sprint_wins = false
  else
    if not st.prev_shift and st.aim_latch then st.sprint_wins = true end
    if st.aim_latch and not st.prev_latch then st.sprint_wins = false end
  end
  st.prev_shift, st.prev_latch = st.shift, st.aim_latch

  st.wheel = GAME.wheel ~= 0 and (st.pad_buttons & GAME.wheel) ~= 0
  if st.wheel then st.wheel_until = clock + 500 end
  st.switching = st.wheel or clock < st.wheel_until

  return mouse
end

local function update_body(p, clock, dt)
  local flags = p ~= 0 and (wml.read_u32(p + P_FLAGS) or 0) or 0
  st.crouched = (flags & CROUCH_BIT) ~= 0
  st.move_state = p ~= 0 and (wml.read_u32(p + P_MOVE) or 0) or 0

  if S.crouch_moving then
    local cd = down(S.crouch_key) or (S.pad and pad_bits(GAME.crouch))
    if cd and not st.crouch_key_prev and not st.crouched and not st.crouch_prev
       and not st.seated and not st.in_veh and not st.paused then
      st.crouch_at, st.crouch_until = st.frames + 1, st.frames + 4
    end
    if st.crouched then st.crouch_until = 0 end
    st.crouch_key_prev = cd
  end
  st.crouch_prev = st.crouched
  local target = st.crouched and (wml.read_f32(A.CROUCH_OFFSET) or 0.45) * S.crouch_scale or 0
  local k = 1 - math.exp(-dt * (target < st.crouch_now and 6 or 8))
  st.crouch_now = clamp(st.crouch_now + (target - st.crouch_now) * k, 0, 1.5)

  if p ~= 0 then
    local x, z = wml.read_f32(p + P_POS), wml.read_f32(p + P_POS + 8)
    if st.sx and clock > st.sclock then
      local v = math.sqrt((x - st.sx) ^ 2 + (z - st.sz) ^ 2) / ((clock - st.sclock) / 1000)
      st.speed = st.speed + (v - st.speed) * (1 - math.exp(-(clock - st.sclock) / 47))
      if st.speed ~= st.speed or st.speed > 50 then st.speed = 0 end
    end
    if clock ~= st.sclock then st.sx, st.sz, st.sclock = x, z, clock end
  end
end

local function update_melee()
  st.kb_melee = false
  if not S.remap_melee then return end
  if st.paused or st.in_veh then
    wml.take_key(RMB, false) wml.force_key(RMB, false)
  elseif aims_with(st.equipped) then
    wml.take_key(RMB, true)
    st.kb_melee = down(S.melee_key)
    wml.force_key(RMB, st.kb_melee)
    st.rmb_hold = down(RMB)
  elseif st.rmb_hold and down(RMB) then
    wml.take_key(RMB, true) wml.force_key(RMB, false)
  else
    st.rmb_hold = false
    wml.take_key(RMB, false) wml.force_key(RMB, false)
  end
end

local function update_aim_state(p)
  local gun = aims_with(st.equipped)
  -- Ragdolled or knocked over ends the aim like any other interruption.
  local on_foot = p ~= 0 and not st.paused and not st.in_veh and not st.seated and not st.fallen and allowed()

  st.aiming = ANY_AIM and st.aim_input and gun and on_foot and not st.sprint_wins

  if st.aiming and st.move_state == 3 and st.sprint_wait < 20 then
    st.sprint_wait, st.hold_raise = st.sprint_wait + 1, true
  else
    st.hold_raise = false
    if not st.aiming then st.sprint_wait = 0 end
  end

  st.raise = st.aiming and not st.hold_raise and not st.switching

  if st.aiming ~= st.shift_taken then
    wml.take_key("SHIFT", st.aiming)
    st.shift_taken = st.aiming
  end

  st.veh_aim = st.seated and st.aim_latch and not st.paused and (st.equipped == nil or gun)
  if st.equipped and gun then st.last_gun = st.equipped end
end

local function update_blends(dt)
  local kr = 1 - math.exp(-S.aim_speed * dt)
  if riding() or st.fallen or not allowed() then st.blend = 0 end
  st.blend = st.blend + ((st.aiming and 1 or 0) - st.blend) * kr
  if st.blend < 0.002 then st.blend = 0 end
  if st.blend > 0.998 and st.aiming then st.blend = 1 end
  -- (features.lua's bullet ray asks where the reticle points, to send your shots along it in Precise Aim)
  if wml.srtm and not st.ray_shared then
    st.ray_shared = true
    local okG, G = pcall(require, "game")
    if okG and type(G) == "table" then
      G.precise_aim_ray = function() return st.reticle_dir() end
      G.precise_aim_on = function() return (st.blend or 0) > .05 or (st.vblend or 0) > .05 end
      G.precise_aim_focus = function()
        if st.focus_dist and (st.blend or 0) > .5 and os.clock() - (st.focus_at or 0) < .3 then return st.focus_dist end
      end
    end
  end
  st.vblend = st.vblend + ((st.veh_aim and 1 or 0) - st.vblend) * kr
  if st.vblend < 0.002 then st.vblend = 0 end
end

-- Hand the camera back: undo our last position and field-of-view writes. The camera hook
-- does this too, but the game may not run it every frame (while he is knocked down, say),
-- and then the zoom would stay.
local function release_camera()
  if st.cam_saved then
    local x, y, z = read_vec(A.CAM_POS)
    local w, sp = st.written_pos, st.saved_pos
    if math.abs(x - w[1]) + math.abs(y - w[2]) + math.abs(z - w[3]) < 0.5 then write_vec(A.CAM_POS, sp[1], sp[2], sp[3]) end
    st.cam_saved = false
  end
  if st.fov_written then
    wml.write_f32(A.CAM_FOV, st.fov_base)
    st.fov_written = false
  end
end

local function update_reticle(dt)
  if st.frames % 30 == 1 then
    local changed = false
    for i = RETICLE_FIRST, RETICLE_LAST do
      local h = wml.read_u32(A.HUD_BITMAPS + i * 8 + 4) or 0xFFFFFFFF
      if st.ret_handles[i] ~= h then st.ret_handles[i], changed = h, true end
    end
    if changed then
      st.ret_set = {}
      for i = RETICLE_FIRST, RETICLE_LAST do
        local h = st.ret_handles[i]
        if h ~= 0xFFFFFFFF and h ~= 0 then st.ret_set[h] = true end
      end
    end
  end
  local size = 1.0
  local eq = st.equipped or (st.seated and st.last_gun) or nil
  local e = eq and W.by_name[eq]
  if e and e.cone and (aims_with(eq) or eq == "sniper_rifle") then
    if S.cone_model and S.reticle_cone then
      local m = cone_mult(st.aiming or st.veh_aim)
      size = m > 1 and 1 + (m - 1) * S.reticle_grow or 1 - (1 - m) * S.reticle_shrink
    else
      size = 1 - math.max(st.blend, st.vblend) * (1 - S.reticle_aim)
    end
  end
  if st.seated then size = size * S.reticle_vehicle end
  st.ret_now = st.ret_now + (size - st.ret_now) * (1 - math.exp(-dt / 0.075))
  if math.abs(st.ret_now - size) < 0.002 then st.ret_now = size end
end

local function vehicle_raise(p)
  if p == 0 then return end
  if st.veh_aim then
    wml.write_u32(p + P_EXPIRY, (clock_now() + 30000) & 0xFFFFFFFF)
    wml.write_u32(p + P_FLAGS, (wml.read_u32(p + P_FLAGS) or 0) | VEH_RAISE_BITS)
    st.veh_held = true
  elseif st.veh_held then
    wml.write_u32(p + P_EXPIRY, 0)
    st.veh_held = false
  end
end

local function update_tuning()
  local function held(b)
    return b ~= nil and b.key ~= nil and (b.mod == nil or down(b.mod)) and down(b.key)
  end
  local once = (held(TUNE.next) and 1) or (held(TUNE.prev) and -1)
  if not once then
    TUNE.fired = false
  elseif not TUNE.fired then
    TUNE.fired = true
    if st.blend > 0 and not st.in_veh and not st.seated and not st.paused then step_preset(once) end
  end
  if CFG.dirty then save_cfg() end
end

local FOV = { ref = nil, now = nil }
wml.on_frame(function()
  st.frames = st.frames + 1
  if st.frames % 30 == 1 then read_bindings() end
  local p = wml.read_u32(A.PLAYER) or 0
  st.player = p
  if p ~= 0 and p ~= st.last_player then
    W.built, W.retry_at, W.rec, W.name, W.misses, W.miss_key = false, 0, nil, nil, 0, nil
    FOV.ref, FOV.now = nil, nil
  end
  st.last_player = p
  local clock = clock_now()
  local dt = st.last_clock and clamp((clock - st.last_clock) / 1000, 0, 0.1) or 0
  st.last_clock, st.clock = clock, clock

  if dt > 0 then st.frozen = 0 else st.frozen = st.frozen + 1 end
  st.paused = st.frozen >= 3 or menu_up()
  -- (menus keep their sounds at full speed while Bullet Time slows the world's)
  if st.bullet_time and st.bullet_time.menu_sound then
    local MENU, L = package.loaded.menu, package.loaded.loadout
    local open = st.paused or (type(MENU) == "table" and MENU.is_open and MENU.is_open())
      or (type(L) == "table" and L.wheel_up and L.wheel_up())
    pcall(st.bullet_time.menu_sound, open)
  end
  st.in_veh = VEHICLE[wml.read_u32(A.CAMERA_MODE)] == true
  st.seated = seat_is_vehicle(p)
  -- player+780 is nonzero while he is a ragdoll; tipped over or lying down also counts
  st.fallen = p ~= 0 and ((wml.read_u32(p + P_RAGDOLL) or 0) ~= 0 or not upright(p))
  st.pad_edit = p ~= 0 and not st.paused and not st.in_veh and not st.seated
  st.pad_veh_edit = S.pad and p ~= 0 and not st.paused and riding() and S.pad_veh_aim ~= nil

  update_inputs(p, clock)
  update_body(p, clock, dt)
  update_melee()

  local pad_aim_held = pad_down(S.pad_aim)
  if not (S.pad and st.pad_edit and S.pad_aim) then
    st.pad_remap, st.pad_hold = false, false
  elseif aims_with(st.equipped) and (S.remap_melee or not S.pad_aim_lt) then
    st.pad_remap, st.pad_hold = true, pad_aim_held
  else
    st.pad_remap, st.pad_hold = false, st.pad_hold and pad_aim_held
  end

  update_aim_state(p)
  update_blends(dt)
  if st.blend == 0 and st.vblend == 0 then release_camera() end
  update_reticle(dt)
  vehicle_raise(p)
  update_tuning()
  st.slowmo_update(p, dt)
  st.swap_update(dt)
end)

-- Hooks: raise the gun, crouch on the move
local function call_with(ctx, fn, regs, fregs)
  local saved, fsaved = {}, {}
  for r, v in pairs(regs) do saved[r] = ctx:r(r) ctx:set_r(r, v) end
  for r, v in pairs(fregs or {}) do fsaved[r] = ctx:f(r) ctx:set_f(r, v) end
  local ok, err = pcall(function() ctx:call(fn) end)
  for r, v in pairs(saved) do ctx:set_r(r, v) end
  for r, v in pairs(fsaved) do ctx:set_f(r, v) end
  return ok, err
end

local function hook(addr, fn)
  if not pcall(wml.hook, addr, fn) then
    wml.log(string.format("Precise Aim: could not hook %08X", addr))
  end
end

-- Police stance. The police officers use their own animation set (the game's CML1; yours is GML1), which holds
-- a two-handed aim, fire and reload for every weapon. Once you have stood still for police_delay seconds with a
-- gun up in Precise Aim, your character is switched to that set and stays on it until you physically move
-- (shooting and turning the camera do not interrupt it). Stopping the aim, crouching, getting in a vehicle or
-- falling also put your own set back, so running, shooting on the move and crouching stay yours.
-- The set is chosen by a pointer in the character's pose object (+0x238, word +4: a table with 12 bytes per
-- set) and a flag in its definition record (+0xE4, word +0x258): writing both is the same as building the
-- character on the police set, without the left hand drifting off the gun.
do
local POLICE_GUNS = { beretta = true, ["desert eagle"] = true, desert_eagle_gold = true, glock = true, mac10 = true,
                      mac10L = true, tec9 = true, tec9b = true, magnum = true, Tanya_pistol = true,
                      pump_action_shotgun = true, spas12 = true, spas12b = true, twelve_gauge = true,
                      ak47 = true, ak47L = true, m16 = true }
local P_POSE, P_DEF = 0x238, 0xE4
local POSE_SET, DEF_FLAG = 4, 0x258
local SET_YOU, SET_COP = 0x82C06D64, 0x82C06D58   -- GML1 and CML1 entries of the set table
local FLAG_COP = 0x03000000
local police = { on = false, still = nil, px = nil, pz = nil, pt = nil, flag = nil, shown = 0 }

local function police_note(text)
  if police.shown < 30 then police.shown = police.shown + 1 wml.log("Precise Aim police stance: " .. text) end
end

local function police_ptr(p, off)
  local a = wml.read_u32(p + off)
  if a and a >= 0x10000 and a < 0xC0000000 then return a end
end

-- Switch to the police set (true) or back to your own (false). Only touches data it recognises.
local function police_set(p, cop)
  local o, d = police_ptr(p, P_POSE), police_ptr(p, P_DEF)
  if not o or not d then return false end
  local cur = wml.read_u32(o + POSE_SET)
  if cop then
    -- Whatever set you're on (GML1, or another the menu's movement styles or your body type
    -- chose: any entry of the same table) is remembered and put back after.
    local table_entry = type(cur) == "number" and cur >= SET_COP - 12 * 64 and cur <= SET_COP + 12 * 64
      and (cur - SET_COP) % 12 == 0
    if not table_entry or cur == SET_COP then return false end
    police.set = cur
    police.flag = wml.read_u32(d + DEF_FLAG)
    wml.write_u32(o + POSE_SET, SET_COP)
    wml.write_u32(d + DEF_FLAG, FLAG_COP)
  else
    if cur == SET_COP then wml.write_u32(o + POSE_SET, police.set or SET_YOU) end
    if police.flag and wml.read_u32(d + DEF_FLAG) == FLAG_COP then wml.write_u32(d + DEF_FLAG, police.flag) end
  end
  return true
end

st.police_release = function()
  if police.on and st.player ~= 0 then police_set(st.player, false) end
  police.on, police.still = false, nil
end

st.police_update = function(p)
  if not S.police_stance then return end
  local now = clock_now()
  -- he only counts as moving when he really walks or runs (position over the ground)
  local x, z = wml.read_f32(p + P_POS), wml.read_f32(p + P_POS + 8)
  local moving = true
  if ok_num(x) and ok_num(z) then
    if police.pt and now > police.pt and now - police.pt < 500 then
      moving = math.sqrt((x - police.px) ^ 2 + (z - police.pz) ^ 2) / ((now - police.pt) / 1000) > 0.3
    end
    police.px, police.pz, police.pt = x, z, now
  end
  local eligible = st.raise and st.blend > 0.95 and not st.seated and not st.crouched and not st.fallen
                   and st.equipped ~= nil and POLICE_GUNS[st.equipped] == true
  -- once on, only leaving the aim, crouching, a vehicle or a fall (above) or moving ends it
  if police.on then
    if moving or not eligible then
      police_set(p, false)
      police.on, police.still = false, nil
      police_note("off")
    elseif wml.read_u32((police_ptr(p, P_POSE) or 0) + POSE_SET) ~= SET_COP then
      police.on = false   -- the game rebuilt the character: start over
    end
    return
  end
  if eligible and not moving then police.still = police.still or now else police.still = nil end
  if police.still and now - police.still >= S.police_delay * 1000 then
    if police_set(p, true) then
      police.on = true
      police_note(string.format("on (%s)", st.equipped))
    else
      police.still = now + 3600000   -- unknown data: leave it alone until he moves
      police_note(string.format("the animation set data is not what was expected (set %08X), so it is left alone",
        wml.read_u32((police_ptr(p, P_POSE) or 0) + POSE_SET) or 0))
    end
  end
end
end

-- Vehicle slow motion. The engine divides every frame time by a number next to its frame time copies (0x827AA6D4,
-- normally 1.0), so writing 1 / speed slows the whole game, vehicles and people included, and the camera. RB while
-- in a vehicle starts it (aiming or not). The bar drains while it runs (one full bar lasts slowmo_time seconds of real
-- time) and refills while it does not (slowmo_recharge = 1: as fast as it drains), so what you get is what you
-- let recharge. It ends when the bar is empty, you press the button again or leave the vehicle.
st.sm = { active = false, meter = 1.0, factor = 1.0, prev = false, alpha = 0.0, written = false, full = true, done = 0, blink = 1 }
do
  local v = wml.read_f32(0x827AA6D4)
  if not wml.srtm and ok_num(v) and v > 1.01 and v < 6 then wml.write_f32(0x827AA6D4, 1.0) end   -- a reload while slowed: back to normal
end
do   -- a reload while the look was on: clear it (only when this mod uses it)
  if not wml.srtm and S.slowmo and type(wml.set_look) == "function" and (S.slowmo_vignette > 0 or S.slowmo_contrast ~= 1) then
    pcall(wml.set_look)
  end
end
-- tint presets (red, green, blue multipliers): 1 default gold, 2 muted, 3 sepia, 4 muted sepia, 5 custom
st.tints = { { 1.16, 0.86, 0.52 }, { 0.93, 0.80, 1.10 }, { 1.10, 0.92, 0.68 }, { 1.06, 0.95, 0.80 },
             { S.slowmo_tint_r, S.slowmo_tint_g, S.slowmo_tint_b } }
st.bullet_time = wml.srtm and require("bullet_time")
st.slowmo_available = function(p)
  return p ~= 0 and not st.paused and allowed() and wml.read_f32(p + 1912) > 0
    and (wml.read_u8(0x8370D991) or 0) == 0 and (wml.read_u8(0x8370D990) or 0) == 0
end
st.slowmo_pad_owns = function(p)
  return S.slowmo and S.pad_slowmo and st.slowmo_available(p)
end
st.slowmo_melee_chord = function()
  return not riding() and S.pad_aim_lt and S.pad_melee and S.pad_slowmo
    and S.pad_melee.bit == S.pad_slowmo.bit and st.pad_lt > TRIGGER_ON
end
-- Bullet Time's bullets in flight (bullet_trails.lua) and your afterimages (afterimage.lua): moved on
-- here each update, drawn in the 2D pass after the HUD.
st.slowmo_extras = function(p, dt)
  local G = require("game")
  local trails, after = require("bullet_trails"), require("afterimage")
  local features=package.loaded.features
  if not (features and features.on("bullet_trails")) then trails.update(dt, st.sm.factor) end
  if p == 0 or not G.pointer_ok(p) then after.clear() return end
  local x, y, z = read_vec(p + P_POS)
  local moving = 0
  local was = st.after_prev
  if was and dt > 0 and ok_num(x) then
    local d = math.sqrt((x - was[1]) ^ 2 + (z - was[3]) ^ 2)
    if d < 3 then moving = d / dt end
  end
  st.after_prev = ok_num(x) and { x, y, z } or nil
  local on = st.bullet_time.fx and st.bullet_time.fx.was_on and st.bullet_time.fx.s or 0
  if riding() then on = 0 end
  -- the camera, so echoes stay out of your face and out of your sights in Precise Aim
  local cx, cy, cz = read_vec(A.CAM_POS)
  local w = st.written_pos
  if w and (w[1] ~= 0 or w[2] ~= 0 or w[3] ~= 0) then cx, cy, cz = w[1], w[2], w[3] end
  local fx, fy, fz = read_vec(A.CAM_FWD)
  local view = (ok_num(cx) and ok_num(fx)) and { cx, cy, cz, fx, fy, fz, st.blend or 0 } or nil
  -- (moving is measured in the slowed world: what you cover in a real second)
  after.update(dt, on, moving / math.max(.2, st.sm.factor), p, view)
end
st.slowmo_extras_draw = function(ctx)
  local trails, after = require("bullet_trails"), require("afterimage")
  if not trails.busy() and #after.list == 0 then return end
  local UI = require("gameui")
  if not UI.bitmap_ready(UI.bitmap(ctx, "px_swatch_color")) then return end
  local cx, cy, cz = read_vec(A.CAM_POS)
  local w = st.written_pos
  if w[1] ~= 0 or w[2] ~= 0 or w[3] ~= 0 then cx, cy, cz = w[1], w[2], w[3] end
  local rx, ry, rz = read_vec(A.CAM_RIGHT)
  local ux, uy, uz = read_vec(A.CAM_UP)
  local fx, fy, fz = read_vec(A.CAM_FWD)
  if not (ok_num(cx) and ok_num(rx) and ok_num(ux) and ok_num(fx)) then return end
  local cam = { cx, cy, cz, rx, ry, rz, ux, uy, uz, fx, fy, fz }
  local fov = wml.read_f32(A.CAM_FOV)
  fov = (ok_num(fov) and fov > 5 and fov < 170 and fov or 60) * S.lock_fov_scale
  local ops = after.ops(cam, fov, st.after_prev)
  local features=package.loaded.features
  if not (features and features.on("bullet_trails")) then
    for _, op in ipairs(trails.ops(cam, fov)) do ops[#ops + 1] = op end
  end
  if #ops > 0 then UI.with_state(ctx, false, function() UI.draw(ctx, ops) end) end
end
-- Time earned back (kills, hits taken): owed, and flowed into the bar by slowmo_update, never more than fills it.
st.slowmo_gain = function(x)
  local sm = st.sm
  sm.owed = math.max(0, math.min(1 - sm.meter, (sm.owed or 0) + (x or 0)))
end
st.slowmo_update = function(p, dt)
  if not S.slowmo then return end
  local sm = st.sm
  if not sm.init then
    sm.init = true
    if S.slowmo_kills and not S.slowmo_kills_full then sm.meter = 0 end
  end
  if S.slowmo_key ~= nil then
    local take = p ~= 0 and not st.paused and (riding() or tostring(S.slowmo_key):upper() == "F10")
    if take ~= sm.taking then sm.taking = take pcall(wml.take_key, S.slowmo_key, take) end
  end
  local pad_held = pad_down(S.pad_slowmo)
  local key_held = down(S.slowmo_key)
  local edge = (key_held and not sm.prev) or (pad_held and not sm.pad_prev and not st.slowmo_melee_chord())
  sm.prev, sm.pad_prev = key_held, pad_held
  local cut = (wml.read_u8(0x8370D991) or 0) ~= 0 or (wml.read_u8(0x8370D990) or 0) ~= 0
  local can = st.slowmo_available(p)
  -- A cutscene, or the mission ending (its complete screen): off at once, look and speed included,
  -- not eased out (the game's own is_mission_active test, loadout_probe.mission_flags)
  local okP, PROBE = pcall(require, "loadout_probe")
  local mission = okP and type(PROBE) == "table" and PROBE.mission_flags and PROBE.mission_flags() or false
  local ended = sm.mission and not mission
  sm.mission = mission
  if (cut or ended) and (sm.active or sm.factor ~= 1.0) then
    sm.active, sm.factor, sm.written = false, 1.0, false
    wml.write_f32(0x827AA6D4, 1.0)
    if st.bullet_time and st.bullet_time.stop_now then pcall(st.bullet_time.stop_now) end
  end
  local real_dt = math.min(.1, dt * sm.factor)
  if sm.active then
    if edge or not can or sm.meter <= 0 then sm.active = false
    else
      if S.slowmo_infinite then sm.meter = 1 else sm.meter = math.max(0, sm.meter - real_dt / S.slowmo_time) end
      if sm.meter == 0 then sm.active = false end
    end
  elseif edge and can and sm.meter >= 0.05 then
    sm.active = true
  end
  sm.liquid_time = sm.active and ((sm.liquid_time or 0) + real_dt) or 0
  if not sm.active and not S.slowmo_kills and can then
    sm.meter = sm.meter + real_dt / S.slowmo_time * S.slowmo_recharge * .30
  end
  -- what kills and hits have earned flows in smoothly (half a bar a second), never in jumps
  if (sm.owed or 0) > 0 then
    local step = math.min(sm.owed, real_dt * .5)
    sm.meter, sm.owed = sm.meter + step, sm.owed - step
    if sm.meter >= 1 then sm.owed = 0 end
  end
  if st.bullet_time then st.bullet_time.sound(sm, sm.active) end
  if st.bullet_time then pcall(st.slowmo_extras, p, dt) end
  sm.meter = clamp(sm.meter, 0, 1)
  -- (the world catches up as the bar runs low: bullet_time.lua's catch_up)
  local k = (st.bullet_time and st.bullet_time.catch_up) and st.bullet_time.catch_up(sm.meter) or 1
  if st.bullet_time and st.bullet_time.drive_k then k = k * st.bullet_time.drive_k(S.slowmo_speed) end
  local target = sm.active and (1.0 + (1.0 / S.slowmo_speed - 1.0) * k) or 1.0
  if sm.factor ~= target then
    sm.factor = sm.factor + (target - sm.factor) * (1 - math.exp(-dt / 0.12))
    if math.abs(target - sm.factor) < 0.005 then sm.factor = target end
  end
  if sm.factor ~= 1.0 or sm.written then
    wml.write_f32(0x827AA6D4, sm.factor)
    sm.written = sm.factor ~= 1.0
  end
  -- bar effects: a blink while the bar runs low, and a short double pulse when it has refilled completely
  if sm.active then
    sm.done = 0
    sm.full = false
    if S.slowmo_bar_warn > 0 and sm.meter < S.slowmo_bar_warn then
      local hz = 2.5 + 3.5 * (1 - sm.meter / S.slowmo_bar_warn)      -- faster as it runs out
      sm.bphase = ((sm.bphase or 0) + dt * hz * 2 * math.pi) % (2 * math.pi)
      sm.blink = 0.4 + 0.6 * (0.5 + 0.5 * math.cos(sm.bphase))
    else sm.blink = 1 sm.bphase = 0 end
  else
    sm.blink = 1
    if sm.meter < 0.999 then sm.full = false
    elseif not sm.full then sm.full = true sm.done = 1.0 end
  end
  if (sm.done or 0) > 0 then sm.done = math.max(0, sm.done - dt) end
  -- Shown only while it's in use (running, or winding back after), the way the notoriety meter
  -- only shows while you have some: the rest of the time it takes no room and draws nothing.
  local show = sm.active or (st.bullet_time ~= nil and st.bullet_time.busy())
  local alpha = (can and show) and 1 or 0
  sm.alpha = sm.alpha + (alpha - sm.alpha) * (1 - math.exp(-real_dt / (show and .12 or .3)))
  if sm.alpha < .01 and alpha == 0 then sm.alpha = 0 end
  -- Screen colour belongs before the native HUD pass. A swap-time look
  -- would also process the HUD and the menu.
  require("gameui").bullet_time_overlay = st.bullet_time and st.bullet_time.overlay(sm.active and 1 or 0)
  -- the game's own frame look (colour, haze) eases in and out with it
  if st.bullet_time and st.bullet_time.frame then
    local ok, err = pcall(st.bullet_time.frame, sm.active, real_dt, sm.meter)
    if not ok and not sm.frame_failed then sm.frame_failed = true; wml.log("bullet time: frame look failed: " .. tostring(err)) end
  end

end

-- Shoulder swap. The key flips the camera to the other shoulder (the preset's shoulder value, mirrored) and back;
-- the camera glides across. It stays swapped until you press the key again.
st.side, st.swap_prev = CFG.side or 1, false
st.side_v = st.side
-- Walls: place_camera records how far the game's own camera sits from the pivot (st.sq_dist). The game pulls it in
-- when a wall is behind him, so against the longest distance seen while aiming (ref) that gives how squeezed the
-- camera is, and the mod's camera is pulled in by the same fraction (wall_k) so it does not go through walls.
st.wall = { ref = nil, k = 1, kv = 1 }
st.wall_update = function(dt)
  local w = st.wall
  local d = st.sq_dist
  st.sq_dist = nil
  if d == nil or st.paused or st.in_veh or st.seated then
    w.ref, w.k = nil, 1
    return
  end
  w.ref = w.ref and math.max(d, w.ref - 0.01 * dt) or d
  w.k = clamp(d / w.ref, 0.15, 1)
  if w.k > 0.97 then w.k = 1 end
end

st.side_flip = function()
  st.side = -st.side
  CFG.side = st.side
  save_cfg()
  pcall(wml.overlay_text, st.side > 0 and "Shoulder: normal" or "Shoulder: swapped")
end
st.pad_sw = { held = false, other = false, t = 0, act = false }
-- Controller swap, only while Precise Aim is on. One button: a quick tap swaps (a button used with others, or held
-- longer, does not, so it can share a button with another job). Two or more buttons (A+B): pressing them together swaps.
st.pad_swap_update = function(dt)
  -- D-pad left / right while aiming: the camera to that shoulder (the preset's own side is the right)
  if S.pad and S.shoulder_dpad then
    local b = st.pad_buttons or 0
    local act = not st.paused and not st.in_veh and not st.seated and st.blend > 0
    local l, r = (b & PAD_BITS.DPAD_LEFT) ~= 0, (b & PAD_BITS.DPAD_RIGHT) ~= 0
    if act and l and not st.dpad_l and st.side > 0 then st.side_flip() end
    if act and r and not st.dpad_r and st.side < 0 then st.side_flip() end
    st.dpad_l, st.dpad_r = l, r
  end
  local sp, w = S.pad_shoulder, st.pad_sw
  if not sp then return end
  local b = st.pad_buttons or 0
  local act = not st.paused and not st.in_veh and not st.seated and st.blend > 0
  local all = (b & sp.mask) == sp.mask
  if sp.n > 1 then
    if all and not w.held then
      w.held = true
      if act then st.side_flip() end
    elseif not all then w.held = false end
    return
  end
  if all then
    if not w.held then w.held, w.other, w.t, w.act = true, false, 0, act end
    if (b & ~sp.mask) ~= 0 then w.other = true end
    w.t = w.t + dt
  elseif w.held then
    w.held = false
    if not w.other and w.t < 0.6 and w.act and act then st.side_flip() end
  end
end

st.pad_cycle_update = function()
  local c = S.pad_cycle
  if not c then return end
  local down_now = (st.pad_buttons & c.bit) ~= 0
  if down_now and not st.cycle_prev and not st.paused and not st.in_veh and not st.seated
     and st.blend > 0 then
    step_preset(1)
  end
  st.cycle_prev = down_now
end

st.swap_update = function(dt)
  -- the camera glides to a new preset the way it does to the other shoulder
  local v, k = PR.v, 1 - math.exp(-dt / 0.12)
  for _, f in ipairs({ "zoom", "fov", "height", "shoulder" }) do
    local d = PR[f] - v[f]
    v[f] = math.abs(d) < 0.002 and PR[f] or v[f] + d * k
  end
  st.pad_cycle_update()
  st.wall_update(dt)
  st.wall.kv = st.wall.kv + (st.wall.k - st.wall.kv) * (1 - math.exp(-dt / 0.08))
  st.pad_swap_update(dt)
  if S.shoulder_key ~= nil then
    local held = down(S.shoulder_key)
    if held and not st.swap_prev and not st.paused and not st.in_veh and not st.seated and st.blend > 0 then
      st.side_flip()
    end
    st.swap_prev = held
  end
  if st.side_v ~= st.side then
    st.side_v = st.side_v + (st.side - st.side_v) * (1 - math.exp(-dt / 0.12))
    if math.abs(st.side - st.side_v) < 0.005 then st.side_v = st.side end
  end
end

hook(A.FRAME_FN, function(ctx)
  st.equipped = equipped_weapon(st.player, st.frames)
  ctx:call_original()
  local p = st.player
  if p == 0 then st.armed = false return end
  st.police_update(p)
  if st.crouch_until > 0 and st.frames >= st.crouch_at then
    if st.frames <= st.crouch_until and not st.seated
       and ((wml.read_u32(p + P_FLAGS) or 0) & CROUCH_BIT) == 0 then
      call_with(ctx, A.CROUCH_FN, { [3] = p })
    end
    st.crouch_until = 0
  end
  if st.seated then return end
  if st.raise then
    call_with(ctx, A.RAISE_FN, { [3] = p, [4] = 1, [5] = S.raise_hold_ms })
    st.armed = true
  elseif st.armed then
    call_with(ctx, A.RAISE_FN, { [3] = p, [4] = 0, [5] = 0 })
    st.armed = false
  end
end)

-- Hook: the controller state the game reads (keyboard and mouse merged in)
local function game_deadzone()
  local v = wml.read_f32(A.PAD_STATE + 520)
  if ok_num(v) and v >= 0 and v <= 0.6 then return v end
  return S.pad_game_dz
end

local function shape_stick(addr, scale)
  local rx, ry = s16(wml.read_u16(addr + 12) or 0), s16(wml.read_u16(addr + 14) or 0)
  if rx == 0 and ry == 0 then return false end
  local gdz = S.pad_game_dz > 0 and game_deadzone() or 0
  if gdz <= 0 and scale >= 1 then return false end
  local m = math.sqrt(rx * rx + ry * ry) / 32767
  local nx, ny = 0, 0
  if m > S.pad_dz then
    local t = math.min(1, (m - S.pad_dz) / (1 - S.pad_dz)) * scale
    local dx, dy = rx / 32767 / m, ry / 32767 / m
    local out = (gdz + t * (1 - gdz)) / math.max(math.abs(dx), math.abs(dy))
    nx = clamp(math.floor(dx * out * 32767 + 0.5), -32767, 32767)
    ny = clamp(math.floor(dy * out * 32767 + 0.5), -32767, 32767)
  end
  if nx == rx and ny == ry then return false end
  wml.write_u16(addr + 12, nx & 0xFFFF)
  wml.write_u16(addr + 14, ny & 0xFFFF)
  return true
end

local function direct_now()
  if not S.pad or st.paused or st.player == 0 then return false end
  if riding() then return S.pad_direct_veh end
  if not st.pad_edit then return false end
  if st.aiming then return S.pad_direct_aim end
  return S.pad_direct_hip
end

hook(A.PAD_READ, function(ctx)
  local user, addr = ctx:r(3) & 0xFF, ctx:r(5)
  ctx:call_original()
  if addr == 0 or ctx:r(3) ~= 0 or (user ~= 0 and user ~= 0xFF) then return end
  local b, lt, rt = wml.read_u16(addr + 4) or 0, wml.read_u8(addr + 6) or 0, wml.read_u8(addr + 7) or 0
  st.pad_buttons, st.pad_lt, st.pad_rt = b, lt, rt
  st.pad_lx, st.pad_ly = s16(wml.read_u16(addr + 8) or 0), s16(wml.read_u16(addr + 10) or 0)
  st.pad_rx, st.pad_ry = s16(wml.read_u16(addr + 12) or 0), s16(wml.read_u16(addr + 14) or 0)
  local nb, nlt, nrt, changed = b, lt, rt, false

  local owns_slowmo = st.slowmo_pad_owns(st.player)
  if owns_slowmo then nb = nb & ~S.pad_slowmo.bit end
  if st.pad_veh_edit then
    local va = S.pad_veh_aim
    if not st.veh_kb then
      if va.bit then nb = nb & ~va.bit
      elseif va.trigger == "LT" and lt < S.veh_split then nlt = 0
      elseif va.trigger == "RT" and rt < S.veh_split then nrt = 0 end
    end
    nb = nb & ~PAD_BITS.RB   -- RB's quick look to the right is off in vehicles, like the quick look to the left on LB
    if not (direct_now() and st.frames - st.turn_frame < 10)
       and shape_stick(addr, 1) then
      changed = true
    end
  elseif st.pad_edit then
    if S.pad and (st.pad_remap or st.pad_hold) then
      local aim = S.pad_aim
      if aim.bit then nb = nb & ~aim.bit end
      if aim.trigger == "RT" then nrt = 0 end
      if S.pad_aim_lt then
        local melee_button = S.pad_melee and (b & S.pad_melee.bit) ~= 0
        if owns_slowmo and S.pad_melee and S.pad_melee.bit == S.pad_slowmo.bit then
          melee_button = melee_button and st.slowmo_melee_chord()
        end
        local melee = st.pad_remap and (melee_button or st.kb_melee)
        nlt = melee and 255 or 0
        if st.pad_remap and S.pad_melee then nb = nb & ~S.pad_melee.bit end
      end
    end
    if st.aiming then nb = nb & ~GAME.sprint end
    if st.aiming and S.pad_cycle then nb = nb & ~S.pad_cycle.bit end
    if st.aiming and S.shoulder_dpad then nb = nb & ~(PAD_BITS.DPAD_LEFT | PAD_BITS.DPAD_RIGHT) end

    if S.pad and not (direct_now() and st.frames - st.turn_frame < 10)
       and shape_stick(addr, 1) then
      changed = true
    end
  elseif not owns_slowmo then
    return
  end

  if nb ~= b then wml.write_u16(addr + 4, nb) changed = true end
  if nlt ~= lt then wml.write_u8(addr + 6, nlt) changed = true end
  if nrt ~= rt then wml.write_u8(addr + 7, nrt) changed = true end
  if changed then wml.write_u32(addr, ((wml.read_u32(addr) or 0) + 1) & 0xFFFFFFFF) end
end)

-- Hook: turning the camera with the controller
local function note_game_fov(f)
  FOV.now = f
  if not FOV.ref or f > FOV.ref then FOV.ref = f
  else FOV.ref = FOV.ref + (f - FOV.ref) * 0.0002 end
end
-- How much narrower a field of view is than another, on screen (degrees or radians).
local function fov_ratio(now, ref)
  local deg = ref > 3.2
  local function t(v) return math.tan(math.min(deg and math.rad(v) or v, 3.0) / 2) end
  return t(now) / t(ref)
end
local function zoom_scale()
  if not S.pad_zoom_scale or not (FOV.ref and FOV.now) or FOV.ref <= 0 then return 1.0 end
  local r = fov_ratio(FOV.now, FOV.ref)
  if not ok_num(r) or r >= 0.85 then return 1.0 end
  if r > 0.7 then return r + (1 - r) * (r - 0.7) / 0.15 end
  return clamp(r, 0.1, 1.0)
end
-- The game's look sensitivity (OPTIONS > CONTROLS, 1.0 = default)
local function game_sens(addr, use)
  if not use then return 1.0 end
  local v = wml.read_f32(addr)
  if not ok_num(v) or v < 0.05 or v > 10 then return 1.0 end
  return v
end
-- While the aim camera zooms in, the same turn moves the picture further. Turning slower
-- by the zoom keeps a mouse or stick movement moving the view as far as when not aiming.
local function aim_zoom()
  if not (S.zoom_match and st.fov_written and st.fov_last) or st.fov_base <= 0 then return 1.0 end
  local r = fov_ratio(st.fov_last, st.fov_base)
  if not ok_num(r) then return 1.0 end
  return clamp(r, 0.1, 1.0)
end
-- Turn speed while aiming, on foot or from a vehicle, compared with not aiming.
local function aim_scale()
  local b = riding() and st.vblend or st.blend
  return (1 + (S.aim_sens - 1) * clamp(b, 0, 1)) * aim_zoom()
end
local function raw_axis(code)
  if code == 0 then return st.pad_rx elseif code == 1 then return st.pad_ry elseif code == 2 then return st.pad_lx end
  return st.pad_ly
end

local function stick_turn(dt)
  local bx, by = GAME.look_x, GAME.look_y
  local x, y = raw_axis(bx.code) / 32767, raw_axis(by.code) / 32767
  if bx.neg then x = -x end
  if by.neg then y = -y end
  local m = math.sqrt(x * x + y * y)
  local t = 0.0
  st.turn_x, st.turn_y = 0.0, 0.0
  if m > S.pad_dz then
    t = math.min(1, (m - S.pad_dz) / math.max(0.05, 1 - S.pad_dz - S.pad_outer_dz))
    local mag = t ^ S.pad_curve
    st.turn_x, st.turn_y = x / m * mag, y / m * mag
  end
  local b = clamp(st.blend, 0, 1)
  local a = aim_scale()
  local sx = (S.pad_hip_x + (S.pad_aim_x - S.pad_hip_x) * b) * game_sens(A.LOOK_SPEED_X, S.pad_game_sens) * a
  local sy = (S.pad_hip_y + (S.pad_aim_y - S.pad_hip_y) * b) * game_sens(A.LOOK_SPEED_Y, S.pad_game_sens) * a
  local boost = S.pad_boost + (S.pad_boost_aim - S.pad_boost) * b
  if boost > 0 and t > 0.95 and math.abs(st.turn_x) > 0.7 then st.edge_time = st.edge_time + dt else st.edge_time = 0 end
  local ramp = clamp((st.edge_time - 0.15) / S.pad_boost_time, 0, 1)
  sx = sx * (1 + boost * ramp * ramp * (3 - 2 * ramp))
  if st.blend <= 0 and not riding() then
    local z = zoom_scale()
    sx, sy = sx * z, sy * z
  end
  local inv = wml.read_u8(A.INVERT) or 0
  if (inv & 0x40) ~= 0 then sx = -sx end
  if (inv & 0x20) ~= 0 then sy = -sy end
  return st.turn_x * sx, st.turn_y * sy
end

-- While the look timer runs (the mouse and stick start it too), the camera step adds every
-- turn of his body since its last step to the camera. While aiming his body turns after the
-- camera, so the camera chased his body and his body the camera: a spin that sped up every
-- frame. Telling the step he has not turned keeps the camera on the mouse and stick alone.
local function pin_body_heading()
  local p = st.player
  if p == 0 or st.paused or riding() then return end
  if not (st.aiming or st.blend > 0) then return end
  local yaw = facing_of(p)
  if yaw then wml.write_f32(A.BODY_YAW, yaw) end
end

-- Mouse sensitivity, on foot and in vehicles: the game's look sensitivity and aim_sensitivity.
-- The port turns the camera by the mouse inside the camera step. Left / right: the extra
-- turn goes in through wml.turn_camera, which the port adds to the mouse turn of this very
-- step, so it takes exactly the mouse's path. Up / down: as an extra turn speed in the
-- step's pitch tracking input, which the step adds to the look input.
local STICK_LOOK = 0.24 * 32767   -- where the port counts the right stick into mouse_look
local function mouse_extra(dt)
  if type(wml.mouse_look) ~= "function" or type(wml.turn_camera) ~= "function" then return 0, 0, false end
  local my, mp = wml.mouse_look()   -- read every step, so it holds just this step's mouse
  st.look_in = (ok_num(my) and ok_num(mp) and dt > 0.0001) and math.sqrt(my * my + mp * mp) / dt or 0
  st.look_p = (ok_num(mp) and dt > 0.0001) and math.abs(mp) / dt or 0
  -- the sideways mouse speed (rad/s the camera would turn at, right = positive): the hard lock reads it while he is
  -- moving, when the camera itself does not turn from his look
  st.look_yaw = (ok_num(my) and dt > 0.0001) and my / dt * game_sens(A.LOOK_SPEED_X, S.mouse_game_sens) * aim_scale() or 0
  if not (ok_num(my) and ok_num(mp)) or (my == 0 and mp == 0) then return 0, 0, false end
  -- the hard lock holds the aim while he moves: his up/down look is taken out. This comes before the
  -- stick check below, as a stick pushed past STICK_LOOK is counted into mouse_look as well.
  if st.lock_freeze and st.player ~= 0 and not st.paused and dt > 0.0001 and dt < 0.5 then return 0, -(mp / dt), true end
  if st.player == 0 or st.paused or not (dt > 0.0001 and dt < 0.5)
     or math.abs(st.pad_rx) > STICK_LOOK or math.abs(st.pad_ry) > STICK_LOOK then
    return 0, 0, true
  end
  local a = aim_scale()
  local sx = game_sens(A.LOOK_SPEED_X, S.mouse_game_sens) * a
  local sy = game_sens(A.LOOK_SPEED_Y, S.mouse_game_sens) * a
  -- The port caps the turn speed in vehicles at 6 radians per second (also the extra yaw).
  local rp = mp / dt
  if riding() then rp = clamp(rp, -6, 6) end
  return my * (sx - 1), rp * (sy - 1), true
end
local function add_f32(addr, v)
  local old = wml.read_f32(addr)
  wml.write_f32(addr, (ok_num(old) and old or 0) + v)
end

-- Recoil, only while Precise Aim is on: each shot makes the aim climb quickly and then settle
-- partly back. It goes in as an extra pitch turn speed (positive = up).
local RC_RISE, RC_SETTLE = 0.045, 0.30   -- seconds
local function recoil_shot(scale)
  local kick = math.rad(S.recoil_kick) * scale
  st.rc_up, st.rc_back = st.rc_up + kick, st.rc_back + kick * S.recoil_recover
end
local rc_err_logged = false
local function recoil_clear() st.rc_up, st.rc_back = 0, 0 end
local function recoil_step(dt)
  if st.rc_up == 0 and st.rc_back == 0 then return end
  if st.paused or st.fallen or not st.aiming or not (dt > 0.0001 and dt < 0.5) then recoil_clear() return end
  local rise, settle = 1 - math.exp(-dt / RC_RISE), 1 - math.exp(-dt / RC_SETTLE)
  local up, back = st.rc_up * rise, st.rc_back * settle
  st.rc_up, st.rc_back = st.rc_up - up, st.rc_back - back
  -- the tail never reaches zero on its own: end it once it is too small to see
  if math.abs(st.rc_up) < 1e-5 and math.abs(st.rc_back) < 1e-5 then recoil_clear() end
  if up ~= back then add_f32(A.TRACK_PITCH, (up - back) / dt) end
end
-- Never let recoil stop the camera step itself: any error ends the recoil and is logged once.
local function recoil_apply(dt)
  if not pcall(recoil_step, dt) then
    recoil_clear()
    if not rc_err_logged then rc_err_logged = true wml.log("Precise Aim: recoil error, recoil stopped") end
  end
end

local lock_apply, lock_prepare   -- lock-on, below
local DIRECT = S.pad and (S.pad_direct_aim or S.pad_direct_hip or S.pad_direct_veh)
hook(A.CAMERA_TURN, function(ctx)
  pin_body_heading()
  st.turn_frame = st.frames
  local dt = ctx:f(1)
  local ex, ey, mouse = mouse_extra(dt)
  if not DIRECT or not direct_now() or not (dt > 0.0001 and dt < 0.5) then
    st.turn_x, st.turn_y = 0.0, 0.0
    if st.direct_was then
      -- in vehicles the game keeps the turn inputs between steps: drop the mod's last one
      st.direct_was = false
      for _, addr in ipairs({ A.TURN_YAW, A.TURN_YAW2, A.TURN_PITCH }) do wml.write_f32(addr, 0.0) end
    end
    if ex ~= 0 or ey ~= 0 then
      if ex ~= 0 then wml.turn_camera(ex) end
      add_f32(A.TRACK_PITCH, ey)
    elseif not mouse and not st.paused and aim_scale() ~= 1 then
      -- the game's own stick turn
      local a = aim_scale()
      for _, addr in ipairs({ A.TURN_YAW, A.TURN_YAW2, A.TURN_PITCH }) do
        local v = wml.read_f32(addr)
        if ok_num(v) then wml.write_f32(addr, v * a) end
      end
    end
    recoil_apply(dt)
    lock_apply(dt, mouse)
    ctx:call_original()
    return
  end

  -- The mod turns the camera from the right stick: slow pan at 1:1, no fast-pan acceleration.
  st.direct_was = true
  local yaw, pitch = stick_turn(dt)
  if st.wheel then yaw, pitch, st.turn_x, st.turn_y = 0.0, 0.0, 0.0, 0.0 end
  local sh, sv, th = wml.read_f32(A.SLOW_PAN_H), wml.read_f32(A.SLOW_PAN_V), wml.read_f32(A.FAST_PAN)
  wml.write_f32(A.SLOW_PAN_H, 1.0)
  wml.write_f32(A.SLOW_PAN_V, 1.0)
  wml.write_f32(A.FAST_PAN, 1.0e6)
  wml.write_f32(A.TURN_YAW, yaw)
  wml.write_f32(A.TURN_YAW2, 0.0)
  wml.write_f32(A.TURN_PITCH, pitch)
  -- on foot the game's target tracking is off; in vehicles it keeps the camera behind the car
  if not riding() then wml.write_f32(A.TRACK_YAW, 0.0) end
  if ex ~= 0 then wml.turn_camera(ex) end
  if ey ~= 0 then add_f32(A.TRACK_PITCH, ey) end
  recoil_apply(dt)
  lock_apply(dt, mouse)
  ctx:call_original()
  wml.write_f32(A.SLOW_PAN_H, sh)
  wml.write_f32(A.SLOW_PAN_V, sv)
  wml.write_f32(A.FAST_PAN, th)
end)
if DIRECT then
  hook(A.ASSIST_FN, function(ctx)
    if direct_now() and not riding() then wml.write_f32(A.TRACK_YAW, 0.0) return end
    ctx:call_original()
  end)
end

-- Shots: the fire function takes a round from the clip (equipped item +16 = ammo record,
-- its +16 = rounds in the clip, +8 = the weapon's info record, +122 there = refire delay in ms).
-- A round gone after the call means he fired. Slow weapons kick harder, fast ones softer.
local function ptr_ok(v) return type(v) == "number" and v >= 0x10000 and v < 0xC0000000 end
local function clip_of(p)
  local item = wml.read_u32(p + P_EQUIP)
  local ammo = ptr_ok(item) and wml.read_u32(item + 16) or 0
  if not ptr_ok(ammo) then return nil end
  return wml.read_u32(ammo + 16), ammo
end
hook(A.FIRE, function(ctx)
  local p = st.player
  if p ~= 0 and (ctx:r(3) & 0xFFFFFFFF) == p then st.last_fire = clock_now() end
  local watch = S.recoil and p ~= 0 and st.aiming
                and (ctx:r(3) & 0xFFFFFFFF) == p
  local before = watch and clip_of(p)
  ctx:call_original()
  if not before then return end
  local after, ammo = clip_of(p)
  if after and after < before then
    local info = wml.read_u32(ammo + 8)
    local refire = ptr_ok(info) and wml.read_u16(info + 122) or 100
    recoil_shot(clamp(math.sqrt(math.max(refire, 1) / 100), 0.6, 2.0))
  end
end)

-- Hooks: the cone, the crosshair
hook(A.SPREAD_FN, function(ctx)
  local mine, a, b = ctx:r(7) == st.player, ctx:r(3), ctx:r(4)
  ctx:call_original()
  local eq = st.equipped or (st.seated and st.last_gun) or nil
  if mine and S.cone_model and a ~= 0 and b ~= 0 and eq then
    local e = W.by_name[eq]
    if e and e.cone then
      local m = cone_mult(st.aiming or st.veh_aim)
      wml.write_f32(a, e.min * m)
      wml.write_f32(b, e.max * m)
    end
  end
end)

-- Dot reticle, only while Precise Aim is active (on foot or aiming from a vehicle): the vanilla reticle pieces are not drawn and
-- a period from the game's own font is drawn where they were, in the same 2D pass (the way
-- the pass draws its text: 0x8264EAA8 for text, 0x8263E7D8 for the colour). The free-aim
-- reticle is left alone. Any failure here puts the vanilla reticle back for good.
local PASS_2D, TEXT_FN, MEASURE_FN, COLOR_FN = 0x82200700, 0x8264EAA8, 0x8264EF48, 0x8263E7D8
local FONT_SLOT, FONTS_REC, CLIP_REC = 0x827D6D1C, 0x832B61D0, 0x82839AA0
local SCALE_X, SCALE_Y = 0x82FFB4E8, 0x82FFB4EC
local dot = { cr = 255, cg = 255, cb = 255, mine = false, cls = 0, e1 = 0, e2 = 0, state = 0,
              x = 0, y = 0, n = 0, seen = false, fails = 0, off = false, w = nil }

local function dot_wanted()
  local f = wml.read_u32(FONT_SLOT)
  if not (S.dot and not dot.off and f and f < 64 and f ~= 0 and not st.paused) then return false end
  if st.seated then return st.veh_aim and st.vblend > 0.3 end   -- aiming from a vehicle
  return st.aiming and st.blend > 0.3
end
local rp = { x = 0, y = 0, n = 0, lx = nil, ly = nil }   -- where the reticle was drawn this pass
hook(A.DRAW_BITMAP, function(ctx)
  local h = ctx:r(3)
  local piece = st.ret_set[h]
  if piece then rp.x, rp.y, rp.n = rp.x + ctx:f(1), rp.y + ctx:f(2), rp.n + 1 end
  if dot_wanted() and piece then
    dot.x, dot.y, dot.n, dot.seen = dot.x + ctx:f(1), dot.y + ctx:f(2), dot.n + 1, true
    -- the colour the game set for this piece: red over an enemy, green over a friendly
    local r, g, b = dot.cr, dot.cg, dot.cb
    if r >= 150 and g < 110 and b < 110 then dot.cls = 1
    elseif g >= 150 and r < 120 and b < 120 and dot.cls ~= 1 then dot.cls = 2 end
    return
  end
  if st.ret_now ~= 1 and piece then ctx:set_f(4, ctx:f(4) * st.ret_now) end
  ctx:call_original()
end)

-- the colour the game sets before it draws
hook(COLOR_FN, function(ctx)
  if not dot.mine then dot.cr, dot.cg, dot.cb = ctx:r(3) & 0xFF, ctx:r(4) & 0xFF, ctx:r(5) & 0xFF end
  ctx:call_original()
end)

-- Game function call from inside a hook (arguments in r3.., floats in f1..), r1 lowered for the callee.
local function gcall(ctx, fn, args, fl)
  local r1 = ctx:r(1)
  local sr, sf = {}, {}
  for i = 3, 10 do sr[i] = ctx:r(i) end
  for i = 1, 4 do sf[i] = ctx:f(i) end
  for i, v in ipairs(args) do ctx:set_r(2 + i, v & 0xFFFFFFFF) end
  if fl then for i, v in ipairs(fl) do ctx:set_f(i, v) end end
  ctx:set_r(1, r1 - 0x6000)
  ctx:call(fn)
  local out = ctx:r(3) & 0xFFFFFFFF
  ctx:set_r(1, r1)
  for i = 3, 10 do ctx:set_r(i, sr[i]) end
  for i = 1, 4 do ctx:set_f(i, sf[i]) end
  return out
end
local function dot_wstr(ctx, ch, slot)
  local buf = ctx:r(1) - 0x1000 + slot * 0x400
  wml.write_u16(buf, ch:byte())
  wml.write_u16(buf + 2, 0)
  return buf
end

-- One character from the game's font, its middle on (x, y). Metrics are measured once per character.
local GLYPH_LOW = { ["."] = 0.78, ["x"] = 0.58, ["|"] = 0.55 }   -- where the ink's middle sits in the line (from the top)
local glyph_m = {}
local function glyph(ctx, font, ch, x, y, sz, r, g, b, a)
  local str = dot_wstr(ctx, ch, 2)
  local m = glyph_m[ch]
  if not m then
    local out = ctx:r(1) - 0x1000
    gcall(ctx, MEASURE_FN, { out, out + 4, str, 0xFFFFFFFF, font })
    local w = wml.read_u32(out)
    local rec = wml.read_u32(FONTS_REC + font * 4)
    local lh = (rec and rec >= 0x10000) and wml.read_u16(rec + 20) or 20
    m = { w = (w and w > 0 and w < 200) and w or 4, lh = (lh > 0 and lh < 200) and lh or 20 }
    glyph_m[ch] = m
  end
  dot.mine = true
  gcall(ctx, COLOR_FN, { r, g, b, math.floor(a) })
  gcall(ctx, TEXT_FN, { 0, 0, str, 0, font, CLIP_REC },
    { x - m.w * sz * 0.5, y - m.lh * sz * (GLYPH_LOW[ch] or 0.6), sz })
  dot.mine = false
  return m
end
local function hud_font_scale()
  local font = wml.read_u32(FONT_SLOT)
  if not font or font >= 0x80000000 or font > 64 then return nil end   -- fonts not loaded yet
  local sx, sy = wml.read_f32(SCALE_X), wml.read_f32(SCALE_Y)
  local hs = math.max(sx or 1, sy or 1)
  if not (hs > 0.1 and hs < 20) then hs = 1 end
  return font, hs
end

-- the reticle's state, steadied over a few frames so it can't flicker: 0 normal, 1 enemy, 2 friendly
local function dot_state_update()
  local cls = dot.cls
  dot.cls = 0
  dot.e1 = dot.e1 + ((cls == 1 and 1 or 0) - dot.e1) * 0.3
  dot.e2 = dot.e2 + ((cls == 2 and 1 or 0) - dot.e2) * 0.3
  local was = dot.state
  if was == 1 then if dot.e1 < 0.3 then dot.state = 0 end
  elseif was == 2 then if dot.e2 < 0.3 then dot.state = 0 end
  else
    if dot.e1 > 0.6 then dot.state = 1 elseif dot.e2 > 0.6 then dot.state = 2 end
  end
end

local function dot_draw(ctx)
  local font, hs = hud_font_scale()
  if not font then return end
  local x, y = dot.x / dot.n, dot.y / dot.n
  if not (ok_num(x) and ok_num(y)) then return end
  dot_state_update()
  local size = S.dot_size * hs
  x, y = x + S.dot_dx, y + S.dot_dy
  if dot.state == 2 and S.dot_friend then
    local fs = S.dot_friend_sz * hs
    glyph(ctx, font, "x", x, y, fs * 1.3, 0, 0, 0, 160)
    glyph(ctx, font, "x", x, y, fs, 70, 230, 70, 255)
    return
  end
  -- A dark dot a little larger goes underneath so the white one shows on bright ground.
  glyph(ctx, font, ".", x, y, size * 1.6, 0, 0, 0, S.dot_alpha * 0.6)
  if dot.state == 1 and S.dot_enemy then glyph(ctx, font, ".", x, y, size, 255, 40, 40, S.dot_alpha)
  else glyph(ctx, font, ".", x, y, size, 255, 255, 255, S.dot_alpha) end
end

-- Lock-on, only while Precise Aim is on, on foot. Enemies are the people near you who are not on
-- your team, not civilians and not dead (people come from the game's ring of humans at *0x8309A788,
-- next at +204; team at +232, health at +1912, position at +20).
--   soft: when you start aiming, the aim snaps to the enemy closest to it, then lets go.
--   hard: the closest enemy is picked and kept in the reticle until it dies, you stop aiming, or you
--         swing the look hard, which lets go and picks the next one in the way you swung.
-- The camera is steered with the same two inputs recoil uses. How far a unit of input really turns
-- the camera (and which way) is measured from the camera itself, so it needs no guessing.
local HUMANS, HUMAN_NEXT, TEAM_LOOKUP = 0x8309A788, 204, 0x8244A6A8
local lock = { civ = {}, hot = {}, civ_done = false, cand = {}, scan = -99, target = nil, was = false,
               gy = 1, gp = -1, cmd_y = 0, cmd_p = 0, prev = nil,
               away = 0, hoff = 0, hside = 0, switch_ok = 0, snap = 0, snap_t = 0, fails = 0 }
local function lptr(v) return type(v) == "number" and v >= 0x10000 and v < 0xC0000000 end

-- team ids of the people who are not a fight: looked up once, by name, with a game call
local function lock_teams(ctx)
  if lock.civ_done then return end
  lock.civ_done = true
  pcall(function()
    for _, name in ipairs({ "Civilian", "Neutral", "Prostitute", "Hooker" }) do
      local buf = ctx:r(1) - 0x1000 + 1 * 0x400
      for k = 1, #name do wml.write_u8(buf + k - 1, name:byte(k)) end
      wml.write_u8(buf + #name, 0)
      local id = gcall(ctx, TEAM_LOOKUP, { buf })
      if id ~= 0xFFFFFFFF then lock.civ[id] = name end
    end
  end)
end

-- Is he attacking you? The game keeps a combat state in his data (1 = calm, 2 = in a fight: attacking or
-- running away; his behaviour number +0xE84 tells those apart, see lock_flee_ids), and he must be facing you.
-- Anyone who passed stays one for lock_attack_grace seconds (a reload, a turn, taking cover).
local LOCK_STATE, LOCK_DOING = 0x120, 0xE84
local flee_ids = {}
for n in tostring(S.lock_flee_ids):gmatch("%d+") do flee_ids[tonumber(n)] = true end
local function lock_attacker(h, p, px, pz, now)
  local hot = lock.hot[h]
  local verdict, deg = false, nil
  -- in a fight, and what he is doing is not running away (measured: 10 gang, 3 cop, 4 civilian fighting
  -- back; 6 and 7 running away; 17 calm)
  if wml.read_u32(h + LOCK_STATE) == 2 and not flee_ids[wml.read_u32(h + LOCK_DOING) or -1] then
    local x, z = wml.read_f32(h + P_POS), wml.read_f32(h + P_POS + 8)
    local fx, fz = wml.read_f32(h + P_FWD), wml.read_f32(h + P_FWD + 8)
    if ok_num(x) and ok_num(z) and ok_num(fx) and ok_num(fz) then
      local dx, dz = px - x, pz - z
      local dl, fl = math.sqrt(dx * dx + dz * dz), math.sqrt(fx * fx + fz * fz)
      if dl > 0.05 and fl > 0.05 then
        deg = math.deg(math.acos(clamp((dx * fx + dz * fz) / (dl * fl), -1, 1)))
        verdict = deg <= S.lock_atk_cone
      end
    end
  end
  if verdict then lock.hot[h] = now
  elseif hot and now - hot > S.lock_atk_grace * 1000 then lock.hot[h] = nil end
  return verdict or lock.hot[h] ~= nil
end

local function lock_scan(p, now)
  local out, mine = {}, wml.read_u32(p + 232)
  local head = wml.read_u32(HUMANS)
  local h = head
  local px, py, pz = read_vec(p + P_POS)
  for _ = 1, 300 do
    if not lptr(h) then break end
    if h ~= p and wml.read_u32(h + 72) == 1 then
      local team = wml.read_u32(h + 232)
      local hp = wml.read_f32(h + 1912)
      local x, y, z = read_vec(h + P_POS)
      if team ~= mine and ok_num(hp) and hp > 0 and ok_num(x) and ok_num(y) and ok_num(z)
         and (x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2 <= S.lock_range * S.lock_range then
        -- hostile teams (gangs, cops...) always, and anyone else who is attacking you (a pimp, a civilian who fights back)
        if not lock.civ[team] or lock_attacker(h, p, px, pz, now) then out[#out + 1] = h end
      end
    end
    h = wml.read_u32(h + HUMAN_NEXT)
    if h == head then break end
  end
  lock.cand = out
end

-- The reticle's place on screen as angles off the camera's forward (the reticle sits a little above
-- the middle), from where the game last drew it (in 1280 x 720 HUD units times the HUD scale).
-- The camera's field of view is the number the game keeps in degrees.
local reticle_offset
-- Where the reticle points (a unit vector), while Precise Aim is fully up on foot; nil otherwise.
st.reticle_dir = function()
  if (st.blend or 0) < .95 or riding() then return nil end
  local rx, ry, rz = read_vec(A.CAM_RIGHT)
  local ux, uy, uz = read_vec(A.CAM_UP)
  local fx, fy, fz = read_vec(A.CAM_FWD)
  if not (ok_num(rx) and ok_num(ux) and ok_num(fx)) then return nil end
  local fov = wml.read_f32(A.CAM_FOV)
  local offx, offy = reticle_offset(ok_num(fov) and fov or 60)
  local tx, ty = math.tan(offx), math.tan(offy)
  local dx, dy, dz = fx + rx * tx + ux * ty, fy + ry * tx + uy * ty, fz + rz * tx + uz * ty
  local dl = math.sqrt(dx * dx + dy * dy + dz * dz)
  if not (dl > .5) then return nil end
  return dx / dl, dy / dl, dz / dl
end
function reticle_offset(fov)
  local hs = math.max(wml.read_f32(SCALE_X) or 1, wml.read_f32(SCALE_Y) or 1)
  if not (hs > 0.1 and hs < 20) or not rp.lx then return 0, 0 end
  local half = math.tan(math.rad(clamp(fov * S.lock_fov_scale, 10, 120)) / 2)
  local ox = (rp.lx - 640 * hs) / (360 * hs) * half
  local oy = (360 * hs - rp.ly) / (360 * hs) * half
  return math.atan(ox), math.atan(oy)
end

-- the angles (right, up) from the reticle's aim to a person's chest (plus the height he has moved
-- the aim to), and how far away they are. The camera is the one the picture is drawn from.
-- How high above a person's feet the lock aims: lock_aim_point of their own height, from the bounds their
-- body is drawn with (person+240 max, +252 min, x y z in the model's space: the draw takes its radius from
-- them); lock_height when they don't read sane. (1.7 m above the feet sat on or over most heads.)
local function aim_height(h)
  local top, bottom = wml.read_f32(h + 244), wml.read_f32(h + 256)
  if ok_num(top) and ok_num(bottom) then
    local tall = top - bottom
    if tall > 1.0 and tall < 2.6 and bottom > -1.5 and bottom < .6 then return bottom + tall * S.lock_aim_point end
  end
  return S.lock_height
end
local function lock_error(h, hoff, cam, offx, offy, pos, side)
  local cx, cy, cz, rx, ry, rz, ux, uy, uz, fx, fy, fz = cam[1], cam[2], cam[3], cam[4], cam[5], cam[6], cam[7], cam[8], cam[9], cam[10], cam[11], cam[12]
  local x, y, z
  if pos then x, y, z = pos[1], pos[2], pos[3] else x, y, z = read_vec(h + P_POS) end
  if not (ok_num(x) and ok_num(y) and ok_num(z)) then return nil end
  side = side or 0
  local dx, dy, dz = x + rx * side - cx, y + aim_height(h) + hoff + ry * side - cy, z + rz * side - cz
  local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
  if dist < 0.3 then return nil end
  local df = dx * fx + dy * fy + dz * fz
  local dr = dx * rx + dy * ry + dz * rz
  local du = dx * ux + dy * uy + dz * uz
  local ey = wrap_pi(math.atan(dr, df) - offx)
  local ep = math.atan(du, math.sqrt(dr * dr + df * df)) - offy
  return ey, ep, dist, dr, du, df
end

-- where a target is now, a step ahead by how far it moved last step
local function lock_tpos(t)
  local x, y, z = read_vec(t + P_POS)
  if not (ok_num(x) and ok_num(y) and ok_num(z)) then return nil end
  local tv = lock.tvel
  if S.lock_lead > 0 and tv and lock.tid == t then
    return { x + tv[1] * S.lock_lead, y + tv[2] * S.lock_lead, z + tv[3] * S.lock_lead }
  end
  return { x, y, z }
end

local function lock_alive(h)
  if not lptr(h) then return false end
  local hp = wml.read_f32(h + 1912)
  return wml.read_u32(h + 72) == 1 and ok_num(hp) and hp > 0
end

-- alive and on foot: nobody in a vehicle is locked onto (they are picked up the moment they get out)
local function lock_targetable(h)
  return lock_alive(h) and not seat_is_vehicle(h)
end

local function lock_reset()
  lock.target, lock.prev, lock.cmd_y, lock.cmd_p, lock.away, lock.snap, lock.was, lock.hoff = nil, nil, 0, 0, 0, 0, false, 0
  lock.idle, lock.moving, lock.tmoving = false, false, false
  st.lock_freeze = false
  lock.hside, lock.tid, lock.tpos, lock.pprev, lock.tvel, lock.cvel = 0, nil, nil, nil, nil, nil
  lock.sw = 0
  st.focus_dist = nil
end

-- the nearest good target to the aim, within a cone (radians)
local function lock_best(cone, cam, offx, offy)
  local best, t, ey, ep, dist = cone, nil, nil, nil, nil
  for _, h in ipairs(lock.cand) do
    local a, b, d = lock_error(h, 0, cam, offx, offy)
    if a then
      local ang = math.sqrt(a * a + b * b)
      if ang < best and lock_targetable(h) then best, t, ey, ep, dist = ang, h, a, b, d end
    end
  end
  return t, ey, ep, dist
end

-- is a point (right, up, forward distances from the camera) on screen?
local function lock_on_screen(dr, du, df, fov)
  local half = math.tan(math.rad(clamp(fov * S.lock_fov_scale, 10, 120)) / 2)
  return df > 0.3 and math.abs(dr / df) < half * 16 / 9 * 0.95 and math.abs(du / df) < half * 0.95
end

-- on screen; with lock_off_screen on, also off screen within lock_off_screen_cone (to the side or behind)
local function lock_pickable(dr, du, df, fov, ey, ep)
  return lock_on_screen(dr, du, df, fov)
         or (S.lock_off_screen and math.sqrt(ey * ey + ep * ep) < math.rad(S.lock_off_cone))
end

-- Hard lock's first pick: close to the player (within lock_near) the closest to the player wins,
-- further away the one closest to the reticle.
local function lock_nearest(p, cam, offx, offy, fov)
  local px, py, pz = read_vec(p + P_POS)
  local best_p, t_p, best_r, t_r = math.huge, nil, math.huge, nil
  local near2 = S.lock_near * S.lock_near
  for _, h in ipairs(lock.cand) do
    if lock_targetable(h) then
      local x, y, z = read_vec(h + P_POS)
      if ok_num(x) and ok_num(y) and ok_num(z) then
        local d2 = (x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2
        local ey, ep, _, dr, du, df = lock_error(h, 0, cam, offx, offy)
        if ey and lock_pickable(dr, du, df, fov, ey, ep) then
          if d2 <= near2 and d2 < best_p then best_p, t_p = d2, h end
          local ang = math.sqrt(ey * ey + ep * ep)
          if ang < best_r then best_r, t_r = ang, h end
        end
      end
    end
  end
  local t = t_p or t_r
  if not t then return nil end
  local ey, ep, dist = lock_error(t, 0, cam, offx, offy)
  if not ey then return nil end
  return t, ey, ep, dist
end

local function lock_step(dt, mouse)
  st.lock_freeze = false
  local mode = S.lock_mode
  local p = st.player
  if (mode ~= "soft" and mode ~= "hard") or p == 0 or st.paused or st.fallen or st.seated
     or not st.aiming or st.blend < 0.5 or not (dt > 0.0001 and dt < 0.5) then
    lock_reset()
    return
  end
  local now = clock_now()
  -- Precise Aim moves the camera after the game's own camera step, so the position the game keeps
  -- is not where the picture is drawn from: use the one written for the picture.
  local cx, cy, cz = read_vec(A.CAM_POS)
  local w = st.written_pos
  if w[1] ~= 0 or w[2] ~= 0 or w[3] ~= 0 then cx, cy, cz = w[1], w[2], w[3] end
  local rx, ry, rz = read_vec(A.CAM_RIGHT)
  local ux, uy, uz = read_vec(A.CAM_UP)
  local fx, fy, fz = read_vec(A.CAM_FWD)
  if not (ok_num(cx) and ok_num(rx) and ok_num(ux) and ok_num(fx)) then return end
  -- The camera position kept for the picture is last step's, and the player has moved since: look
  -- one step ahead, by how far it moved last step.
  -- (it is the player's own movement that is looked ahead, not the camera's: the camera also swings
  -- round the player when it turns, which is not movement to follow. The speed is smoothed over a few
  -- steps because positions are not updated evenly every step.)
  local qx, qy, qz = read_vec(p + P_POS)
  local qp = lock.pprev
  local cv = lock.cvel or { 0, 0, 0 }
  if ok_num(qx) and qp then
    local mx, my_, mz = qx - qp[1], qy - qp[2], qz - qp[3]
    if mx * mx + my_ * my_ + mz * mz < 4 then
      cv = { cv[1] + (mx - cv[1]) * 0.35, cv[2] + (my_ - cv[2]) * 0.35, cv[3] + (mz - cv[3]) * 0.35 }
    else
      cv = { 0, 0, 0 }
    end
  end
  lock.pprev = ok_num(qx) and { qx, qy, qz } or nil
  lock.cvel = cv
  if S.lock_lead > 0 then
    cx, cy, cz = cx + cv[1] * S.lock_lead, cy + cv[2] * S.lock_lead, cz + cv[3] * S.lock_lead
  end
  local cam = { cx, cy, cz, rx, ry, rz, ux, uy, uz, fx, fy, fz }

  -- how the camera really turned since last step (right and up, radians), and how much of that was him
  local stick = math.sqrt(st.pad_rx * st.pad_rx + st.pad_ry * st.pad_ry) / 32767
  local user = (mouse and (st.look_in or 0) > 0.05) or stick > 0.2
  local obs_y, obs_p, user_y, user_p = 0, 0, 0, 0
  local pv = lock.prev
  if pv then
    local df = fx * pv[7] + fy * pv[8] + fz * pv[9]
    obs_y = math.atan(fx * pv[1] + fy * pv[2] + fz * pv[3], df)
    obs_p = math.atan(fx * pv[4] + fy * pv[5] + fz * pv[6], df)
    if math.abs(obs_y) > 0.6 or math.abs(obs_p) > 0.6 then obs_y, obs_p, pv = 0, 0, nil end   -- a cut, not a turn
  end
  lock.prev = { rx, ry, rz, ux, uy, uz, fx, fy, fz }
  if pv then user_y, user_p = obs_y - lock.cmd_y * lock.gy, obs_p - lock.cmd_p * lock.gp end
  -- Measured in game: a unit sent left/right turns the camera by 1.0, and up/down by -1 (a positive
  -- pitch speed looks down). The up/down one lags, so it is not re-measured.
  lock.cmd_y, lock.cmd_p = 0, 0
  lock.gy, lock.gp = 1, -1

  if now - (lock.scan_time or 0) >= 130 or not lock.was then lock.scan_time = now lock_scan(p, now) end
  local fov = wml.read_f32(A.CAM_FOV)
  local offx, offy = reticle_offset(ok_num(fov) and fov or 60)
  -- (Bullet Time's depth of field focuses where you aim: the held target, or the person nearest the reticle)
  do
    local ft, fd = lock.target, nil
    if ft and lock_targetable(ft) then fd = select(3, lock_error(ft, 0, cam, offx, offy)) end
    if not fd then local _; ft, _, _, fd = lock_best(math.rad(8), cam, offx, offy) end
    st.focus_dist, st.focus_at = fd, os.clock()
  end

  local hard = mode == "hard"
  -- (a few lines in wml.log while aiming, to see why a lock does or doesn't take)
  if (lock.diag_n or 0) < 20 and now - (lock.diag_at or 0) >= 2000 then
    lock.diag_at, lock.diag_n = now, (lock.diag_n or 0) + 1
    wml.log(string.format("Precise Aim lock-on (%s): %d possible targets in %d m, holding %s, fov %.1f, reticle %s",
      mode, #lock.cand, S.lock_range, lock.target and string.format("%08X", lock.target) or "none",
      ok_num(fov) and fov or -1, rp.lx and string.format("%.0f,%.0f", rp.lx, rp.ly) or "not seen"))
  end
  -- while he moves, the game does not turn the camera from his look the way it does standing still
  do
    local pspeed = math.sqrt(cv[1] * cv[1] + cv[3] * cv[3]) / math.max(dt, 0.0001)
    if S.lock_move <= 0 then lock.moving = false
    elseif pspeed > S.lock_move then lock.moving = true
    elseif pspeed < S.lock_move * 0.5 then lock.moving = false end
  end
  local started = not lock.was
  lock.was = true
  local ey, ep, dist
  local t = lock.target

  if hard then
    -- Fully locked: the target is kept while it lives and is not too far, however he looks. Small
    -- pushes of the look move where on the target the aim sits (a limb, the head) and it stays there
    -- as the target moves; a hard push left or right hands the lock to the next enemy on that side.
    -- While he is moving the game does not turn the camera from his look the way it does standing
    -- still, so his fine aim cannot be read reliably (none until he stops); a hard push is read from the look input itself.
    local still = not lock.moving
    local yaw_speed = pv and math.abs(user_y) / dt or 0
    -- A hard push is read two ways: from how the camera turned (standing still), and from the look input itself, the
    -- stick pushed nearly all the way over or a fast mouse flick. The input is the one that works while he moves
    -- (the game does not turn the camera then) and while the target moves (the lock is turning the camera itself,
    -- which hides his push).
    local raw_y = 0
    if mouse then raw_y = st.look_yaw or 0 end
    local sxn = st.pad_rx / 32767
    if math.abs(sxn) > 0.9 and math.abs(raw_y) < S.lock_break then raw_y = (sxn > 0 and 1 or -1) * S.lock_break * 2 end
    local fast = (still and yaw_speed > S.lock_break) or math.abs(raw_y) > S.lock_break
    local pitch_act = still and ((mouse and (st.look_p or 0) > 0.03) or math.abs(st.pad_ry) / 32767 > 0.15)
    local fine_y = still and pv and yaw_speed > 0.02 and not fast
    local yielding = false
    if t and lock_targetable(t) then
      if lock.tpos and lock.tid == t and (fine_y or pitch_act) and now >= (lock.settle or 0) then
        -- his input, measured against where the target was last step so its own motion is not counted as his
        local oe, pe, od = lock_error(t, lock.hoff, cam, offx, offy, lock.tpos, lock.hside)
        if oe then
          -- only a small miss is his adjusting; a big one is the lock still on its way to the target
          if fine_y and math.abs(oe) < 0.05 then lock.hside = clamp(lock.hside - oe * od, -0.6, 0.6) end
          if pitch_act and math.abs(pe) < 0.05 then lock.hoff = clamp(lock.hoff - pe * od, -1.0, 0.6) end
        end
      end
      ey, ep, dist = lock_error(t, lock.hoff, cam, offx, offy, lock_tpos(t), lock.hside)
      if not ey or dist > S.lock_range * 1.5 then ey, t = nil, nil end
    else
      t = nil
    end
    -- the target died, left range or got into a vehicle: unless the lock is meant to move on by itself,
    -- it lets go and waits for a hard push (or aiming again) to pick the next one
    if lock.target and not t and not S.lock_auto_next then lock.idle = true end
    if t and fast then lock.away = lock.away + dt else lock.away = math.max(0, lock.away - dt * 2) end
    if t and fast and now >= lock.switch_ok then
      local side = (raw_y ~= 0 and raw_y or user_y) > 0 and 1 or -1
      local best, bt, bey, bep, bd = math.huge, nil, nil, nil, nil
      for _, h in ipairs(lock.cand) do
        if h ~= t and lock_targetable(h) then
          local a, b, d, dr_, du_, df_ = lock_error(h, 0, cam, offx, offy)
          if a and lock_pickable(dr_, du_, df_, ok_num(fov) and fov or 60, a, b) and a * side > math.rad(1.5) and math.sqrt(a * a + b * b) < math.rad(S.lock_off_screen and math.max(S.lock_cone_hard, S.lock_off_cone) or S.lock_cone_hard) then
            local score = math.abs(a) + 0.5 * math.abs(b)
            if score < best then best, bt, bey, bep, bd = score, h, a, b, d end
          end
        end
      end
      if bt then
        if lock.away >= 0.03 then
          t, ey, ep, dist = bt, bey, bep, bd
          lock.hoff, lock.hside, lock.tpos, lock.switch_ok, lock.away = 0, 0, nil, now + 150, 0
          lock.settle = now + 400      -- let the aim land on the new target before his look can move it
          lock.boost = now + 250       -- a quick, hard pull onto the new target
        else
          yielding = true              -- a swap is coming: stop pulling back against it
        end
      end
    end
    if started then lock.idle = false end
    if not t and not (lock.idle and not (fast and now >= lock.switch_ok)) then
      lock.idle = false
      lock.hoff, lock.hside, lock.tpos = 0, 0, nil
      lock.settle = now + 400
      t, ey, ep, dist = lock_nearest(p, cam, offx, offy, ok_num(fov) and fov or 60)
    end
    lock.yielding = yielding
  else
    -- soft (as in GTA V): when aiming starts the aim snaps to the enemy closest to it, then holds and follows him
    -- until you move the look; then it lets go and stays off until you aim again. It also lets go if he dies,
    -- goes out of range or gets into a vehicle.
    if started then
      lock.snap, lock.snap_t = 1, 0
      t, ey, ep, dist = lock_best(math.rad(S.lock_cone_soft), cam, offx, offy)
      if not t then lock.snap = 0 end
    elseif lock.snap == 1 and t and lock_targetable(t) then
      ey, ep, dist = lock_error(t, 0, cam, offx, offy, lock_tpos(t), 0)
      lock.snap_t = lock.snap_t + dt
      if not ey or dist > S.lock_range * 1.5 or (user and lock.snap_t > 0.15) then
        lock.snap, t, ey = 0, nil, nil   -- he took over, or the target is gone
      end
    else
      lock.snap, t, ey = 0, nil, nil
    end
  end
  lock.target = t
  if not (t and ey) then return end

  do
    local tx, ty, tz = read_vec(t + P_POS)
    local old, oldv = lock.tpos, lock.tvel
    if ok_num(tx) and old and lock.tid == t and (tx - old[1]) ^ 2 + (ty - old[2]) ^ 2 + (tz - old[3]) ^ 2 < 4 then
      oldv = oldv or { 0, 0, 0 }
      lock.tvel = { oldv[1] + (tx - old[1] - oldv[1]) * 0.35, oldv[2] + (ty - old[2] - oldv[2]) * 0.35, oldv[3] + (tz - old[3] - oldv[3]) * 0.35 }
    else
      lock.tvel = nil
    end
    lock.tid, lock.tpos = t, ok_num(tx) and { tx, ty, tz } or nil
  end
  if math.abs(ep) > 1.2 then lock.target = nil return end   -- never haul the camera this far (safety)
  -- While he is moving the aim stays where the lock holds it: his up/down look is taken out (the stick's
  -- turn here, the mouse's in mouse_extra next step), as it lags and fights the lock into a jitter.
  -- The same when the hard-locked target is the one moving (lock_move_speed counts for it as well).
  do
    local tv = lock.tvel
    local tsp = (tv and lock.tid == t) and math.sqrt(tv[1] * tv[1] + tv[3] * tv[3]) / math.max(dt, 0.0001) or 0
    if not hard or not S.lock_tfreeze or S.lock_move <= 0 then lock.tmoving = false
    elseif tsp > S.lock_move then lock.tmoving = true
    elseif tsp < S.lock_move * 0.5 then lock.tmoving = false end
  end
  if lock.moving or lock.tmoving then
    st.lock_freeze = true
    wml.write_f32(A.TURN_PITCH, 0.0)
  end
  local rate = hard and S.lock_pull_hard or S.lock_pull_soft
  if hard and now < (lock.boost or 0) then rate = rate * 2 end
  local k = 1 - math.exp(-rate * dt)
  local kp = 1 - math.exp(-math.min(rate, 16) * dt)    -- the up/down step lags a little, so it is pulled more gently
  local dy, dp = clamp(ey * k, -0.25, 0.25), clamp(ep * kp, -0.25, 0.25)
  if math.abs(ey) < 0.002 then dy = 0 end
  if math.abs(ep) < 0.002 then dp = 0 end
  if lock.yielding and hard then dy = 0 end
  -- what to send to get that much turn out of the camera
  local gy = math.abs(lock.gy) < 0.15 and (lock.gy < 0 and -0.15 or 0.15) or lock.gy
  local gp = math.abs(lock.gp) < 0.15 and (lock.gp < 0 and -0.15 or 0.15) or lock.gp
  local cy_, cp_ = clamp(dy / gy, -0.4, 0.4), clamp(dp / gp, -0.4, 0.4)
  lock.cmd_y, lock.cmd_p = cy_, cp_
  if cy_ ~= 0 then wml.turn_camera(cy_) end
  if cp_ ~= 0 then add_f32(A.TRACK_PITCH, cp_ / dt) end
end
lock_apply = function(dt, mouse)
  if S.lock_mode ~= "soft" and S.lock_mode ~= "hard" then return end
  if not pcall(lock_step, dt, mouse) then
    lock.fails = lock.fails + 1
    lock.target = nil
    if lock.fails == 1 then wml.log("Precise Aim lock-on: error, lock-on skipped this step") end
    if lock.fails >= 5 then S.lock_mode = "off" wml.log("Precise Aim lock-on: off after repeated errors") end
  end
end
lock_prepare = function(ctx)
  if S.lock_mode == "soft" or S.lock_mode == "hard" then lock_teams(ctx) end
end

-- What the reticle is over, worked out here rather than from the game's reticle colour (which the
-- game does not change while Precise Aim moves the camera): the aim ray against each person near
-- you. 1 = someone who is not on your team (red dot), 2 = someone on your team (green x), 0 = nobody.
local geo = { list = {}, at = -99 }
local function dot_geo()
  local p = st.player
  if p == 0 or not rp.lx then return 0 end    -- on foot or aiming from a vehicle (dot_wanted decides)
  local now = clock_now()
  if now - geo.at > 100 then
    geo.at = now
    local out, mine, head = {}, wml.read_u32(p + 232), wml.read_u32(HUMANS)
    local h = head
    -- aiming from a vehicle: the people in your own vehicle (and the vehicle) are not targets
    local own = 0
    if st.seated then own = wml.read_u32(A.OBJECTS + 12 + ((wml.read_u32(p + P_SEAT) or 0) & 0xFFFF) * 16) or 0 end
    for _ = 1, 300 do
      if not lptr(h) then break end
      local mine_car = false
      if own ~= 0 and h ~= p then
        local hs = (wml.read_u32(h + P_SEAT) or 0) & 0xFFFF
        mine_car = hs ~= 0 and hs < 4096 and (wml.read_u32(A.OBJECTS + 12 + hs * 16) or 0) == own and seat_is_vehicle(h)
      end
      if h ~= p and not mine_car and lock_alive(h) then out[#out + 1] = { h, wml.read_u32(h + 232) == mine } end
      h = wml.read_u32(h + HUMAN_NEXT)
      if h == head then break end
    end
    geo.list = out
  end
  local cx, cy, cz = read_vec(A.CAM_POS)
  local w = st.written_pos
  if not st.seated and (w[1] ~= 0 or w[2] ~= 0 or w[3] ~= 0) then cx, cy, cz = w[1], w[2], w[3] end   -- (a vehicle's camera is not moved by the mod)
  local rx, ry, rz = read_vec(A.CAM_RIGHT)
  local ux, uy, uz = read_vec(A.CAM_UP)
  local fx, fy, fz = read_vec(A.CAM_FWD)
  if not (ok_num(cx) and ok_num(rx) and ok_num(ux) and ok_num(fx)) then return 0 end
  local fov = wml.read_f32(A.CAM_FOV)
  local offx, offy = reticle_offset(ok_num(fov) and fov or 60)
  local tx, ty = math.tan(offx), math.tan(offy)
  local dx, dy, dz = fx + rx * tx + ux * ty, fy + ry * tx + uy * ty, fz + rz * tx + uz * ty
  local dl = math.sqrt(dx * dx + dy * dy + dz * dz)
  dx, dy, dz = dx / dl, dy / dl, dz / dl
  local xz = dx * dx + dz * dz
  if xz < 1e-6 then return 0 end
  local best, res = math.huge, 0
  for _, e in ipairs(geo.list) do
    local x, y, z = read_vec(e[1] + P_POS)
    if ok_num(x) and ok_num(y) and ok_num(z) then
      local t = ((x - cx) * dx + (z - cz) * dz) / xz            -- along the ray, where it passes the person
      if t > 0.5 and t < S.lock_range * 2 and t < best then
        local hx, hz = cx + dx * t - x, cz + dz * t - z
        local yy = cy + dy * t
        if hx * hx + hz * hz < 0.45 * 0.45 and yy > y - 0.1 and yy < y + 1.95 then
          best, res = t, e[2] and 2 or 1
        end
      end
    end
  end
  return res
end

-- Hitmarker: a small "x" over the reticle for a moment after you kill someone with a gun (red; gold
-- and bigger for a headshot, which asks for 600 where a body shot asks for 200; white for a hit). The game's damage function (0x824470D0: victim r3, attacker r4, f1 damage) is hooked and a
-- kill is a person (+72 = 1) of yours whose health (+1912) was above 0 and is not after the call.
local TAKE_DAMAGE, P_TYPE, P_HEALTH = 0x824470D0, 72, 1912
local hm = { at = 0, kill = false, head = false, off = false, fails = 0 }
hook(TAKE_DAMAGE, function(ctx)
  local p = wml.read_u32(A.PLAYER) or 0
  local victim, attacker = ctx:r(3) & 0xFFFFFFFF, ctx:r(4) & 0xFFFFFFFF
  -- only gun damage counts: you fired within the last 2 seconds (not running people over, not melee)
  local shot = st.last_fire and ((clock_now() - st.last_fire) & 0xFFFFFFFF) < 2000
  local watch = ((S.hitmarker and not hm.off) or S.slowmo) and shot and p ~= 0 and attacker == p and victim ~= p
                and victim >= 0x10000 and victim < 0xC0000000 and wml.read_u32(victim + P_TYPE) == 1
  local before = watch and wml.read_f32(victim + P_HEALTH)
  local asked = watch and ctx:f(1)
  local incoming = S.slowmo and not S.slowmo_kills and not st.sm.active and p ~= 0 and victim == p
    and attacker ~= p and attacker >= 0x10000 and attacker < 0xC0000000
    and wml.read_u32(attacker + P_TYPE) == 1
  local health = incoming and wml.read_f32(p + P_HEALTH)
  ctx:call_original()
  if health and health > 0 then
    local remaining = wml.read_f32(p + P_HEALTH)
    if remaining > 0 and remaining < health then
      local sm = st.sm
      st.slowmo_gain(math.min(.06, (health - remaining) / 1200))
    end
  end
  if not (before and ok_num(before) and before > 0) then return end
  local after = wml.read_f32(victim + P_HEALTH)
  if not ok_num(after) then return end
  if after <= 0 then
    local head = S.hit_head > 0 and asked >= S.hit_head
    if S.hitmarker and not hm.off then hm.at, hm.kill, hm.head = clock_now(), true, head end
    -- (while Bullet Time runs only headshots earn time back, so it can't be kept going on kills)
    if S.slowmo and wml.read_u32(victim + 232) ~= wml.read_u32(p + 232) and (head or not st.sm.active) then
      st.slowmo_gain(S.slowmo_kill_gain + (head and S.slowmo_head_gain or 0))
    end
  elseif S.hitmarker and not hm.off and S.hit_hits and after < before then
    hm.at, hm.kill, hm.head = clock_now(), false, false
  end
end)

local function marker_draw(ctx)
  local age = ((clock_now() - hm.at) & 0xFFFFFFFF) / 1000
  if age > S.hit_time then hm.at = 0 return end
  local font, hs = hud_font_scale()
  if not font then return end
  local x, y
  if rp.n > 0 then x, y = rp.x / rp.n, rp.y / rp.n rp.lx, rp.ly = x, y else x, y = rp.lx, rp.ly end
  if not (ok_num(x) and ok_num(y)) then return end
  local fade = 1 - (age / S.hit_time) ^ 2
  local size = S.hit_size * hs * (1.25 - 0.25 * fade)          -- settles in as it appears
  if hm.head then size = size * S.hit_head_size end                         -- a headshot: bigger and gold
  glyph(ctx, font, "x", x, y, size * 1.3, 0, 0, 0, 160 * fade)
  if hm.head then glyph(ctx, font, "x", x, y, size, 255, 205, 40, 255 * fade)
  elseif hm.kill then glyph(ctx, font, "x", x, y, size, 255, 50, 50, 255 * fade)
  else glyph(ctx, font, "x", x, y, size, 255, 255, 255, 255 * fade) end
end

-- Draw the Bullet Time gauge where it goes for the HUD in use (bullet_time.where). While one of
-- its rows is highlighted in the menu it shows as it will look there, so you can see where it'll
-- sit and how big as you move it.
st.slowmo_preview = function()
  local ok, MENU = pcall(require, "menu")
  if not ok or not MENU.is_open or not MENU.is_open() then return false end
  local row = MENU.current()
  return row ~= nil and type(row.id) == "string" and row.id:match("^gta_bt_") ~= nil
end
st.slowmo_draw = function(ctx, preview)
  local sm = st.sm
  if (sm.alpha <= .02 and not preview) or not S.slowmo_bar or not st.bullet_time then return end
  -- GTA VI HUD: its focus bar is this meter (gta6_hud.lua reads it through bullet_time.live)
  if st.bullet_time.hud and st.bullet_time.hud() == "gta6" then return end
  local UI = require("gameui")
  for _,name in ipairs(st.bullet_time.art) do
    if not UI.bitmap_ready(UI.bitmap(ctx,name)) then return end
  end
  local horizontal = S.slowmo_bar_layout == "horizontal"
  local x, y, k = st.bullet_time.where(horizontal)
  local ops
  if preview and sm.alpha <= .02 then
    ops = st.bullet_time.meter(.7, 1, false, 1, x, y, k, nil, horizontal)
  else
    ops = st.bullet_time.meter(sm.meter, sm.alpha, sm.active, sm.blink, x, y, k, sm.liquid_time, horizontal)
  end
  UI.with_state(ctx, false, function() UI.draw(ctx, ops) end)
end

-- The meter as it'll look where it's placed, for the menu's HUD placement preview (hud_layout.lua
-- shows it while a meter row is highlighted, the way the other HUD pieces show while moved; the
-- HUD pass here doesn't run under the menu).
if st.bullet_time then
  st.bullet_time.live = function() return S.slowmo and S.slowmo_bar, st.sm, S.slowmo_bar_layout == "horizontal" end
  st.bullet_time.preview_ops = function()
    if not S.slowmo or not S.slowmo_bar then return nil end
    local horizontal = S.slowmo_bar_layout == "horizontal"
    local x, y, k = st.bullet_time.where(horizontal)
    return st.bullet_time.meter(.7, 1, false, 1, x, y, k, nil, horizontal)
  end
end

hook(PASS_2D, function(ctx)
  dot.x, dot.y, dot.n, dot.seen = 0, 0, 0, false
  rp.x, rp.y, rp.n = 0, 0, 0
  ctx:call_original()
  if rp.n > 0 then rp.lx, rp.ly = rp.x / rp.n, rp.y / rp.n end
  if st.player ~= 0 then pcall(lock_prepare, ctx) end
  if not dot.seen then dot.state, dot.e1, dot.e2, dot.cls = 0, 0, 0, 0 end
  if dot.seen and dot.n > 0 then
    if dot_wanted() and (S.dot_enemy or S.dot_friend) then
      local ok, g = pcall(dot_geo)
      if ok and g ~= 0 then dot.cls = g end
    end
    local ok, err = pcall(dot_draw, ctx)
    if not ok then
      dot.fails = dot.fails + 1
      wml.log("Precise Aim dot: drawing failed: " .. tostring(err))
      if dot.fails >= 3 then dot.off = true wml.log("Precise Aim dot: off, vanilla reticle restored") end
    end
  end
  if S.slowmo and st.bullet_time and not st.sm.extras_off then
    local ok, err = pcall(st.slowmo_extras_draw, ctx)
    if not ok then
      st.sm.extras_fails = (st.sm.extras_fails or 0) + 1
      wml.log("Precise Aim bullet time trails: drawing failed: " .. tostring(err))
      if st.sm.extras_fails >= 3 then st.sm.extras_off = true wml.log("Precise Aim bullet time trails: off") end
    end
  end
  local bt_preview = S.slowmo and st.slowmo_preview()
  if (st.sm.alpha > 0.02 or bt_preview) and S.slowmo_bar then
    local ok, err = pcall(st.slowmo_draw, ctx, bt_preview)
    if not ok then
      st.sm.bar_fails = (st.sm.bar_fails or 0) + 1
      wml.log("Precise Aim slow motion bar: drawing failed: " .. tostring(err))
      if st.sm.bar_fails >= 3 then S.slowmo_bar = false wml.log("Precise Aim slow motion bar: off") end
    end
  end
  if hm.at ~= 0 and S.hitmarker and not hm.off then
    local ok, err = pcall(marker_draw, ctx)
    if not ok then
      hm.fails = hm.fails + 1
      wml.log("Precise Aim hitmarker: drawing failed: " .. tostring(err))
      if hm.fails >= 3 then hm.off = true wml.log("Precise Aim hitmarker: off") end
    end
  end
end)

-- Hook: the camera (placement, field of view) and his facing
local ORBIT_DIST, ORBIT_UP, PITCH_MAX, HALF_PI = 1.85, 0.15, 0.9414778, math.pi / 2
local PIVOT_H, AIM_LIFT, HEIGHT_RATE = 1.4, 0.1, 0.8

local function orbit_target(px, py, pz, ux, uy, uz)
  local rx, ry, rz = read_vec(A.CAM_RIGHT)
  local vx, vy, vz = read_vec(A.CAM_UP)
  local fx, fy, fz = read_vec(A.CAM_FWD)
  local pitch = clamp(math.asin(clamp(-fy, -1, 1)), -PITCH_MAX, PITCH_MAX)
  local back, up = ORBIT_DIST, ORBIT_UP
  if pitch < 0 then
    local t = (pitch + HALF_PI) / HALF_PI - 1
    back = back + 0.4 * t * t * t
  elseif pitch > 0 then
    local t = (HALF_PI - pitch) / HALF_PI - 1
    up = up + 0.18 * t * t
  end
  back = back * 2 ^ (PR.v.zoom / 2)
  local eye = PR.v.height - ORBIT_UP - st.crouch_now
  local ex, ey, ez = px + ux * eye, py + uy * eye, pz + uz * eye
  local sh = PR.v.shoulder * st.side_v
  return ex + rx * sh + vx * up - fx * back, ey + ry * sh + vy * up - fy * back, ez + rz * sh + vz * up - fz * back
end

local function place_camera(p, blend)
  local px, py, pz = read_vec(p + P_POS)
  local ux, uy, uz = read_vec(p + P_UP)
  if not (uy > 0.5 and uy < 1.5) then ux, uy, uz = 0, 1, 0 end
  local ox, oy, oz = px + ux * PIVOT_H, py + uy * PIVOT_H, pz + uz * PIVOT_H
  local cx, cy, cz = read_vec(A.CAM_POS)
  local dx, dy, dz = cx - ox, cy - oy, cz - oz
  local d2 = dx * dx + dy * dy + dz * dz
  if d2 >= 1600 then return end
  st.sq_dist = math.sqrt(d2)
  local nx, ny, nz
  if PR.style == "orbit" then
    local tx, ty, tz = orbit_target(px, py, pz, ux, uy, uz)
    nx, ny, nz = cx + (tx - cx) * blend, cy + (ty - cy) * blend, cz + (tz - cz) * blend
  else
    local f, sx = 2 ^ (PR.v.zoom * blend / 2), PR.v.shoulder * st.side_v * blend
    local rx, _, rz = read_vec(A.CAM_RIGHT)
    nx, nz = ox + dx * f + rx * sx, oz + dz * f + rz * sx
    local want_y = py + uy * (PR.v.height - st.crouch_now) + AIM_LIFT
    ny = cy + (want_y - cy) * math.min(1.0, blend * HEIGHT_RATE)
  end
  local wk = st.wall.kv
  if wk < 1 then nx, ny, nz = ox + (nx - ox) * wk, oy + (ny - oy) * wk, oz + (nz - oz) * wk end
  write_vec(A.CAM_POS, nx, ny, nz)
  local sp, w = st.saved_pos, st.written_pos
  sp[1], sp[2], sp[3], w[1], w[2], w[3] = cx, cy, cz, nx, ny, nz
  st.cam_saved = true
end

-- His body follows the aim. The camera step ignores these turns (pin_body_heading), so the
-- camera itself only moves with the mouse or stick.
local function update_facing(p)
  local want = camera_yaw()
  local have = p ~= 0 and facing_of(p) or nil
  if S.face_aim and st.aiming and st.blend > 0 and want and have and S.aim_body_max < 180 then
    local lim = math.rad(S.aim_body_max)
    local d = wrap_pi(have - want)
    if math.abs(d) > lim then set_facing(p, want + (d > 0 and lim or -lim)) end
  end
end

hook(A.CAMERA_UPDATE, function(ctx)
  if st.cam_saved then
    local x, y, z = read_vec(A.CAM_POS)
    local w, sp = st.written_pos, st.saved_pos
    if math.abs(x - w[1]) + math.abs(y - w[2]) + math.abs(z - w[3]) < 0.5 then write_vec(A.CAM_POS, sp[1], sp[2], sp[3]) end
    st.cam_saved = false
  end
  if st.fov_written and st.fov_last then
    local f = wml.read_f32(A.CAM_FOV)
    if ok_num(f) and math.abs(f - st.fov_last) < 1e-4 then wml.write_f32(A.CAM_FOV, st.fov_base) end
  end

  ctx:call_original()

  local fov = wml.read_f32(A.CAM_FOV)
  if ok_num(fov) and fov > 0 then
    st.fov_base = fov
    if not riding() then note_game_fov(fov) end
  end

  local p = st.player
  local active = st.blend > 0 and not st.paused and not st.in_veh and not st.seated
  if active and p ~= 0 then place_camera(p, st.blend) end

  update_facing(p)

  local vb = (not st.paused) and st.vblend or 0
  if active or vb > 0 then
    local f = active and (1 - st.blend * (1 - PR.v.fov)) or (1 - vb * (1 - S.vehicle_fov))
    st.fov_last = st.fov_base * f
    wml.write_f32(A.CAM_FOV, st.fov_last)
    st.fov_written = true
  elseif st.fov_written then
    wml.write_f32(A.CAM_FOV, st.fov_base)
    st.fov_written = false
  end
end)

-- Edits to mod.ini apply while the game runs
if type(wml.on_settings_changed) == "function" and type(wml.reload_lua_mod) == "function" then
  wml.on_settings_changed(function() wml.reload_lua_mod(wml.mod_name) end)
end

wml.log("Precise Aim 1.1 ready")


-- SRTweaks owns activation, input isolation, settings and cleanup.
if type(wml.srtm) == "table" then
  local M = wml.srtm
  local own_toggle = S.aim_toggle
  local function end_slowmo()
    local sm = st.sm
    require("gameui").bullet_time_overlay = nil
    if st.bullet_time then st.bullet_time.sound(sm, false) end
    if st.bullet_time and st.bullet_time.frame_off then pcall(st.bullet_time.frame_off) end
    if sm.taking then
      pcall(wml.take_key, S.slowmo_key, false)
      sm.taking = false
    end
    if sm.written then wml.write_f32(0x827AA6D4, 1) end
    if sm.tinted then
      for _, at in ipairs({0x827DDD0C,0x827DDD10,0x827DDD14}) do wml.write_f32(at,1) end
    end
    if sm.satted then wml.write_f32(0x827D6C0C,1) end
    if sm.looked and type(wml.set_look) == "function" then pcall(wml.set_look) end
    sm.active, sm.factor, sm.alpha, sm.prev = false, 1, 0, false
    sm.pad_prev, sm.liquid_time = pad_down(S.pad_slowmo), 0
    sm.written, sm.tinted, sm.satted, sm.looked = false, false, false, false
    sm.tint, sm.sat, sm.look, sm.look_sent, sm.yaw = 0, 0, 0, nil, nil
  end
  function M.release()
    st.aiming, st.throw_aim, st.melee_aim, st.precise, st.raise = false, false, false, false, false
    st.aim_tog, st.aim_input, st.aim_latch, st.veh_tog, st.veh_aim = false, false, false, false, false
    st.blend, st.vblend = 0, 0
    st.crouch_until = 0
    release_camera()
    end_slowmo()
    if st.police_release then st.police_release() end
    lock_reset()
    pcall(set_swap, false)
    if st.fp_ours then
      if (wml.read_u8(A.FP_CONSOLE) or 0) == 0 then wml.write_u8(A.FP_FLAG,0) end
      st.fp_ours = false
    end
    if st.veh_held and st.player ~= 0 then wml.write_u32(st.player + P_EXPIRY,0) end
    st.veh_held, st.last_clock = false, nil
    st.ret_now = 1
    if CFG.dirty then save_cfg() end
  end
  function M.must(addr) return addr == A.FRAME_FN and st.armed end
  function M.set_toggle(on)
    if on == nil then on = own_toggle end
    S.aim_toggle = on
    st.aim_tog, st.veh_tog = false, false
  end
  function M.apply(name)
    if not apply_preset(name) then return false end
    save_cfg()
    return true
  end
  function M.option(key, value)
    if value == nil then return S[key] end
    if type(S[key]) ~= type(value) then return false end
    S[key] = value
    if key == "slowmo" and not value then end_slowmo() end
    if key == "police_stance" and not value and st.police_release then st.police_release() end
    if key == "lock_mode" then lock_reset() end
    return true
  end
end
