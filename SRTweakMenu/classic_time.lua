-- SR Tweak Menu - Bullet Time (ported from itsMJQ's 2.6.150: his bullet_time.lua look and the
-- slow motion driver from his GTA aim add-on, cut down to what runs without that add-on).
--
-- Slow motion on a key (Insert; F10 is Saints Reborn's own frame rate cap) or a pad button (right stick click), on foot or at the wheel. The
-- engine divides every frame time by the float at G.TIME_DIV (1.0 normally), so 1 / speed slows
-- the whole game. A meter drains while it runs (one full meter lasts bt_seconds of real time) and
-- refills while it doesn't; kills by you refill it, headshots more, and while it runs only
-- headshots do. As the meter runs low the world catches up (catch_up).
--
-- Everything past the slow motion is its own row, off at start:
--   Your speed, Quicker moves   you a little faster than the slowed world (nudged along your own
--                               movement by main.lua; your animation step hooked at 0x826F52B8)
--   Golden colour               the game's own saturation and tint (before the HUD is drawn)
--   Vignette                    a warm dark frame and a glow in the middle, drawn under the HUD
--   Start flash                 a burst toward white and a blur as it starts
--   Depth of field              the game's depth of field: you sharp, the world softened
--   Motion trails, Game glows   the game's frame feedback and glows (Fb_params_sim at 0x838B4AD8).
--                               These two are what made buildings and lights flash in 2.6.150
--                               (CO-DEV-HANDOFF issue 2), so they're apart from the rest.
--   Afterimages                 copies of you left behind as you move (afterimage.lua)
-- The game's own values are read before the first write and put back when it ends.
--
-- The split runtime supports the custom cues independently of world pitch.
local Audio = require("car_audio")
local G = require("game")
local M = {}
local read_u8, read_u32, read_f32 = wml.read_u8, wml.read_u32, wml.read_f32
local write_u8, write_f32 = wml.write_u8, wml.write_f32
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function lerp(a, b, t) return a + (b - a) * t end

local F                                   -- features, from setup
local function on(id) return F and F.items[id] and F.on(id) or false end
local function val(id, default) local it = F and F.items[id] return it and it.v or default end

-- ------------------------------------------------------------------ settings
local function S(name, default)
  local ok, v = pcall(wml.setting, name, default)
  if ok and v ~= nil then return v end
  return default
end
M.KEY = tostring(S("bullet_time_key", "INSERT"))
if M.KEY == "" or M.KEY:lower() == "none" then M.KEY = nil end
-- The pad button (mod.ini bullet_time_pad, a menu-style combo such as RS or LB+RS), read the
-- first time it's needed (menu.lua is loaded by then).
M.PAD_HOLD, M.PAD_PRESS = nil, nil
local function pad_combo()
  if M.PAD_PRESS then return end
  M.PAD_HOLD, M.PAD_PRESS = 0, 0
  local text = tostring(S("bullet_time_pad", "RS"))
  if text == "" or text:lower() == "none" then return end
  local MENU = package.loaded.menu
  if type(MENU) ~= "table" or not MENU.parse_combo then return end
  local hold, press = MENU.parse_combo(text)
  if hold == nil then
    wml.log("bullet_time_pad: unknown button in '" .. text .. "'; using RS")
    hold, press = MENU.parse_combo("RS")
  end
  M.PAD_HOLD, M.PAD_PRESS = hold or 0, press or 0
end
M.HEADSHOT = 600                          -- a hit asking this much or more is a headshot (body shots ask 200)
M.KILL_GAIN, M.HEAD_GAIN = .15, .10       -- meter back per kill, and extra for a headshot
M.DRIVE_WORLD = .72                       -- world speed at the wheel with "Lighter at the wheel"

-- ------------------------------------------------------------------ the meter and the speed
local sm = { active = false, meter = 1, factor = 1, written = false, owed = 0, alpha = 0, t = 0, blink = 1 }
M.sm = sm
M.CATCH_UP = .3
function M.catch_up(meter)
  local p = clamp((meter or 1) / M.CATCH_UP, 0, 1)
  return p * p * (3 - 2 * p)
end
M.in_car, M.car = false, 0
-- At the wheel the world goes at DRIVE_WORLD instead of the slow motion speed, eased with the car.
function M.drive_k(speed)
  if not on("bt_drive") or not speed or speed >= 1 or M.DRIVE_WORLD <= speed then return 1 end
  local ratio = (1 / M.DRIVE_WORLD - 1) / (1 / speed - 1)
  return 1 + (ratio - 1) * M.car
end
-- Kills by you (main.lua's damage hook): owed to the meter, flowed in smoothly.
function M.note_kill(asked)
  if not on("bullet_time") then return end
  local head = asked and asked >= M.HEADSHOT
  if sm.active and not head then return end      -- (while it runs only headshots earn time back)
  sm.owed = clamp((sm.owed or 0) + M.KILL_GAIN + (head and M.HEAD_GAIN or 0), 0, 1 - sm.meter)
end
-- The world's speed back to normal now.
local function release_time()
  if sm.written or sm.factor ~= 1 then write_f32(G.TIME_DIV, 1.0) end
  sm.factor, sm.written = 1, false
  M.owns_time = false
end

-- ------------------------------------------------------------------ input
M.pad_buttons, M.pad_prev, M.key_prev, M.taking = 0, 0, false, false
-- From main.lua's controller hook: which buttons to keep from the game (the toggle's button).
-- The GTA aim add-on owns time, animation and the meter in its own style.
function M.available()
  return F and (not F.items.aim_style or F.items.aim_style.v ~= 4)
end
function M.pad(buttons)
  if not M.available() then M.pad_buttons=0;return 0 end
  M.pad_buttons = buttons
  pad_combo()
  if M.PAD_PRESS == 0 or not M.can_pad() then return 0 end
  if (buttons & M.PAD_HOLD) == M.PAD_HOLD and (buttons & M.PAD_PRESS) ~= 0 then return M.PAD_PRESS end
  return 0
end
-- Not with Fine Aim, whose aim is on the right stick click.
function M.can_pad()
  if not on("bullet_time") then return false end
  local aim = F.items.aim_style
  return not (aim and aim.v == 3 and M.PAD_PRESS == 0x80)
end
local function pressed()
  local edge = false
  local pad = M.pad_buttons
  pad_combo()
  local down = M.can_pad() and M.PAD_PRESS ~= 0 and (pad & M.PAD_HOLD) == M.PAD_HOLD and (pad & M.PAD_PRESS) ~= 0
  if down and not M.pad_was then edge = true end
  M.pad_was = down
  if M.KEY then
    local ok, k = pcall(wml.key_down, M.KEY)
    k = ok and k or false
    if k and not M.key_prev then edge = true end
    M.key_prev = k
  end
  return edge
end
local function take_key(want)
  if not M.KEY or want == M.taking then return end
  M.taking = want
  pcall(wml.take_key, M.KEY, want)
end

-- ------------------------------------------------------------------ the frame look
-- Fb_params_sim and the colour the game grades the 3D picture with (before the HUD is drawn).
local FX = { SAT = 0x827D6C0C, TINT = 0x827DDD0C, BLUR_R = 0x838B4AD8, FEEDBACK = 0x838B4B84,
  ON_TINT = 0x838B4B88, ON_BLUR = 0x838B4B89, ON_DOF = 0x838B4B8A, ON_GLOWS = 0x838B4B8C, ON_FEEDBACK = 0x838B4B8D,
  DOF_DEPTH = 0x838B4B48, DOF_COC = 0x838B4B44 }
M.FX = FX
local FLAGS = { "ON_TINT", "ON_BLUR", "ON_GLOWS", "ON_FEEDBACK", "ON_DOF" }
local BEAT = 4.70 / 4
M.PULSE, M.FLASH_TIME, M.RIPPLE_TIME = 2 * BEAT, .3, .8
M.DOF_BLUR, M.SHARP_FRONT, M.SHARP_BEHIND = 3.5, 3, 2.5
M.DEEPEN, M.VIGNETTE_MIN = .07, .32
local fx = { s = 0, move = 0, flash = 0, pulse = 0, t = 0, v = 0, mv = 1, ripple = 1 }
M.fx = fx
function M.vignette_landing(rp)
  local p = clamp(((rp or 1) - .5) / .5, 0, 1)
  return p * p * (3 - 2 * p)
end

local function restore()
  local w = fx.saved
  if not w then return end
  write_f32(FX.SAT, w.sat)
  for i = 0, 2 do write_f32(FX.TINT + i * 4, w.tint[i + 1]) end
  write_f32(FX.BLUR_R, w.blur_r)
  write_f32(FX.FEEDBACK, w.feedback)
  for i = 0, 3 do write_f32(FX.DOF_DEPTH + i * 4, w.dof[i + 1]) end
  write_f32(FX.DOF_COC, w.coc)
  for _, k in ipairs(FLAGS) do write_u8(FX[k], w[k]) end
  fx.saved, fx.cam = nil, nil
end
M.restore = restore
local function save()
  local w = { sat = read_f32(FX.SAT), tint = { read_f32(FX.TINT), read_f32(FX.TINT + 4), read_f32(FX.TINT + 8) },
    blur_r = read_f32(FX.BLUR_R), feedback = read_f32(FX.FEEDBACK), coc = read_f32(FX.DOF_COC), dof = {} }
  for i = 0, 3 do w.dof[i + 1] = read_f32(FX.DOF_DEPTH + i * 4) end
  for _, k in ipairs(FLAGS) do w[k] = read_u8(FX[k]) end
  fx.saved = w
  if not fx.logged then
    fx.logged = true
    wml.log(string.format("bullet time: the game's frame look was saturation %.2f, tint %.2f %.2f %.2f (on %d), blur %d radius %.2f, glows %d, feedback %d strength %.2f, depth of field %d",
      w.sat, w.tint[1], w.tint[2], w.tint[3], w.ON_TINT, w.ON_BLUR, w.blur_r, w.ON_GLOWS, w.ON_FEEDBACK, w.feedback, w.ON_DOF))
  end
end

-- Any of the rows that touch the game's frame look on?
local function any_look()
  return on("bt_colour") or on("bt_flash") or on("bt_focus") or on("bt_trails") or on("bt_glows")
end

function M.frame(active, dt, meter)
  dt = clamp(dt or 0, 0, .1)
  local k = M.catch_up(meter)
  if active and not fx.was_on then fx.flash, fx.t, fx.ripple, fx.mv = 1, 0, 0, clamp(meter or 1, 0, 1) end
  fx.was_on = active
  fx.flash = fx.flash * math.exp(-dt / M.FLASH_TIME)
  if fx.ripple < 1 then fx.ripple = math.min(1, fx.ripple + dt / M.RIPPLE_TIME) end
  fx.s = fx.s + ((active and 1 or 0) - fx.s) * (1 - math.exp(-dt / (active and .25 or .45)))
  if active then
    fx.t = fx.t + dt
    local phase = (fx.t % M.PULSE) / M.PULSE
    fx.pulse = phase < .68 and math.sin(phase / .68 * math.pi) ^ 2 or 0
    fx.v = math.max(fx.v, M.vignette_landing(fx.ripple))
    local m = clamp(meter or 1, 0, 1)
    fx.mv = fx.mv + (m - fx.mv) * (1 - math.exp(-dt / .4))
  else
    fx.pulse = fx.pulse * math.exp(-dt / .2)
    fx.v = fx.v * math.exp(-dt / .35)
  end
  M.car = M.car + (((active and M.in_car) and 1 or 0) - M.car) * (1 - math.exp(-dt / .5))
  local lead = active and fx.s * k or 0
  M.player_boost = 1 + (clamp(val("bt_player_speed", 1), 1, 2) - 1) * lead
  M.anim_boost = on("bt_quick_moves") and (1 + .5 * lead) or 1
  if not active and fx.s < .003 and fx.flash < .003 and fx.ripple >= 1 then fx.s = 0; restore(); return end
  if not any_look() then restore(); return end
  if not fx.saved then save() end
  local w = fx.saved
  -- how fast the camera's moving (10 m/s or more counts as all; a cut doesn't count)
  local cam = { read_f32(G.CAMERA + 44), read_f32(G.CAMERA + 48), read_f32(G.CAMERA + 52) }
  if fx.cam and dt > 0 then
    local d = math.sqrt((cam[1] - fx.cam[1]) ^ 2 + (cam[2] - fx.cam[2]) ^ 2 + (cam[3] - fx.cam[3]) ^ 2) / dt
    local want = d < 100 and math.min(1, d / 10) or 0
    fx.move = fx.move + (want - fx.move) * (1 - math.exp(-dt / .3))
  end
  fx.cam = cam
  local s = fx.s
  local flash = on("bt_flash") and fx.flash or 0
  -- colour: drained toward a golden orange, a slow swell of light every other heartbeat
  if on("bt_colour") or flash > .003 then
    local colour = on("bt_colour") and s or 0
    local lift = .08 * fx.pulse * colour + .9 * flash + .04 * colour
    local base = w.sat > .01 and w.sat or 1
    write_f32(FX.SAT, base + (base * .62 - base) * colour)
    local warm = { 1.24, .92, .56 }
    for i = 1, 3 do
      local b = w.tint[i] > .01 and w.tint[i] or 1
      write_f32(FX.TINT + (i - 1) * 4, (b + (b * warm[i] - b) * colour) * (1 + lift) * (1 - M.DEEPEN * colour))
    end
    write_u8(FX.ON_TINT, 1)
  else
    write_f32(FX.SAT, w.sat)
    for i = 0, 2 do write_f32(FX.TINT + i * 4, w.tint[i + 1]) end
    write_u8(FX.ON_TINT, w.ON_TINT)
  end
  -- the whole-screen blur only for the start's burst
  local blur = 6.0 * flash
  if blur > .02 then write_u8(FX.ON_BLUR, 1); write_f32(FX.BLUR_R, blur)
  else write_u8(FX.ON_BLUR, w.ON_BLUR); write_f32(FX.BLUR_R, w.blur_r) end
  -- depth of field: a band round your distance from the camera stays sharp
  local person = on("bt_focus") and G.player() or 0
  local focused = false
  if s > .02 and person ~= 0 and G.pointer_ok(person) then
    local px, py, pz = read_f32(person + G.P.POS), read_f32(person + G.P.POS + 4), read_f32(person + G.P.POS + 8)
    local d = math.sqrt((px - cam[1]) ^ 2 + (py + 1 - cam[2]) ^ 2 + (pz - cam[3]) ^ 2)
    if d == d and d < 160 then
      local near_s, far_s = math.max(.3, d - M.SHARP_FRONT), d + M.SHARP_BEHIND
      local depths = { math.max(.1, near_s - 4), near_s, far_s, far_s + 35 / math.max(.25, s) }
      for i = 0, 3 do write_f32(FX.DOF_DEPTH + i * 4, depths[i + 1]) end
      write_f32(FX.DOF_COC, M.DOF_BLUR * s)
      write_u8(FX.ON_DOF, 1)
      focused = true
    end
  end
  if not focused then
    for i = 0, 3 do write_f32(FX.DOF_DEPTH + i * 4, w.dof[i + 1]) end
    write_f32(FX.DOF_COC, w.coc)
    write_u8(FX.ON_DOF, w.ON_DOF)
  end
  -- trails: the frame feedback, each frame left faintly on the next (kept light)
  local trails = on("bt_trails") and (s * (.025 + .045 * fx.move) + .45 * flash) or 0
  if trails > .01 then write_u8(FX.ON_FEEDBACK, 1); write_f32(FX.FEEDBACK, math.min(flash > .05 and .48 or .09, trails))
  else write_u8(FX.ON_FEEDBACK, w.ON_FEEDBACK); write_f32(FX.FEEDBACK, w.feedback) end
  -- glows: the game's own, switched on while it runs
  write_u8(FX.ON_GLOWS, (on("bt_glows") and s > .05) and 1 or w.ON_GLOWS)
end

-- ------------------------------------------------------------------ the 2D look and the meter
M.AMBER, M.ORANGE, M.BURNT = { 124, 91, 22 }, { 116, 61, 10 }, { 100, 37, 4 }
local function mix(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end
function M.grade(r)
  local t = clamp(r / 1.15, 0, 1)
  if t < .45 then return mix(M.AMBER, M.ORANGE, t / .45) end
  return mix(M.ORANGE, M.BURNT, (t - .45) / .55)
end
local SWATCH = { 10, 8, 26, 14 }
-- The haze, a glow in the middle, the warm dark frame (deep with a full meter, thinner and duller
-- as it drains) and the start's pale wash, as one grid of soft cells. Nil when there's nothing.
function M.overlay()
  local vig = on("bt_vignette")
  local s = vig and fx.s or 0
  local flash = on("bt_flash") and fx.flash or 0
  if s <= .01 and flash <= .01 then return nil end
  local wash = math.min(170, 14 * s + 6 * fx.pulse * s + 150 * flash) / 255
  local f = math.min(1, flash * 1.3)
  local left = clamp(fx.mv or 1, 0, 1)
  local depth = vig and (M.VIGNETTE_MIN + (1 - M.VIGNETTE_MIN) * left) * fx.v or 0
  local dull = 1 - left
  local dark_c = { 12 + 8 * dull, 6 + 10 * dull, 1 + 12 * dull }
  local glow = s * (.8 + .35 * fx.pulse) + .6 * flash
  local glow_c = { 128, 104, 58 }
  local GX, GY, W, H = 16, 9, 1280, 720
  local inner, width = 1.22 - .3 * math.min(1, depth), .7
  local function over(top, ta, under, ua)
    local a = ta + ua * (1 - ta)
    if a <= 0 then return under, 0 end
    local k = ua * (1 - ta)
    return { (top[1] * ta + under[1] * k) / a, (top[2] * ta + under[2] * k) / a, (top[3] * ta + under[3] * k) / a }, a
  end
  local function shade(i, j)
    local nx, ny = i / GX * 2 - 1, j / GY * 2 - 1
    local r = math.sqrt(nx * nx + ny * ny)
    local c, a = mix(M.grade(r), { 128, 122, 100 }, f), wash * (math.max(f, .15) + .95 * math.min(1, r))
    local g = math.max(0, 1 - r / .85)
    c, a = over(glow_c, math.min(50, 26 * glow * g * g) / 255, c, a)
    local t = clamp((r - inner) / width, 0, 1)
    t = t * t * (3 - 2 * t)
    c, a = over(dark_c, math.min(185, 170 * depth * t) / 255, c, a)
    return { math.floor(c[1] + .5), math.floor(c[2] + .5), math.floor(c[3] + .5), math.floor(math.min(1, a) * 255 + .5) }
  end
  local ops = {}
  for j = 0, GY - 1 do
    for i = 0, GX - 1 do
      local tl, tr, bl, br = shade(i, j), shade(i + 1, j), shade(i, j + 1), shade(i + 1, j + 1)
      if tl[4] + tr[4] + bl[4] + br[4] > 0 then
        local x0, y0, x1, y1 = i * W / GX, j * H / GY, (i + 1) * W / GX, (j + 1) * H / GY
        ops[#ops + 1] = { image = "px_swatch_color", part = SWATCH, x = x0, y = y0, w = x1 - x0, h = y1 - y0,
          colours = { tl, tr, bl, br }, tag = "bullet_time_look" }
      end
    end
  end
  return ops
end

-- The meter: a thin glass tube top right by the respect bar (his "native" look), amber juice
-- that sloshes while it runs, blinking when low. Only while Bullet Time runs or just after.
M.METER_X, M.METER_Y, M.METER_K = 1224, 113, 1
function M.meter_ops()
  local ic=package.loaded.inner_menu
  if ic and ic.phoneVisible and ic.phoneVisible() then return nil end
  local a = sm.alpha
  if a <= .02 or on("bt_hide_meter") then return nil end
  local ops, k = {}, M.METER_K
  local left, top, w, h = M.METER_X - k, M.METER_Y - 54 * k, 5 * k, 108 * k
  local A = math.floor(255 * a * sm.blink + .5)
  local function box(x, y, bw, bh, c, tag)
    ops[#ops + 1] = { image = "px_swatch_color", part = SWATCH, x = x, y = y, w = bw, h = bh, colour = c, tag = tag }
  end
  box(left - k, top - k, w + 2 * k, h + 2 * k, { 75, 75, 79, math.floor(A * .6) }, "bullet_time_track_edge")
  box(left, top, w, h, { 0, 0, 0, math.floor(A * .6) }, "bullet_time_track")
  local n = clamp(sm.meter, 0, 1)
  if n > 0 then
    local level = top + h * (1 - n)
    local amp = sm.active and math.min(2.2 * k, h * n * .5) or 0
    local hi, lo = { 128, 84, 21 }, { 107, 52, 7 }          -- (the swatch's 128 is white)
    local SL = 5
    for i = 0, SL - 1 do
      local a0, a1 = i / SL, (i + 1) / SL
      local xa, xb = left + w * a0, left + w * a1
      local sa = level + amp * math.sin(sm.t * 4.2 + a0 * 2.6) * (2 * a0 - 1)
      local sb = level + amp * math.sin(sm.t * 4.2 + a1 * 2.6) * (2 * a1 - 1)
      local function tone(y) local d = clamp((y - top) / h, 0, 1) return { lerp(hi[1], lo[1], d), lerp(hi[2], lo[2], d), lerp(hi[3], lo[3], d), A } end
      local bottom = top + h
      ops[#ops + 1] = { image = "px_swatch_color", part = SWATCH, x = xa, y = math.min(sa, sb), w = xb - xa, h = bottom - math.min(sa, sb),
        colours = { tone(sa), tone(sb), tone(bottom), tone(bottom) }, points = { { xa, sa }, { xb, sb }, { xa, bottom }, { xb, bottom } },
        tag = "bullet_time_juice" }
    end
  end
  return ops
end

-- ------------------------------------------------------------------ your animations, quicker
M.ANIM_STEP, M.ANIM_PLAYER_OF = 0x826F52B8, 0x826F0BC0
M.anim_boost, M.anim_player, M.player_boost = 1, 0, 1
function M.anim_hook(ctx)
  local b = M.anim_boost
  if b > 1.001 and M.anim_player ~= 0 and (ctx:r(3) & 0xFFFFFFFF) == M.anim_player then
    local dt = ctx:f(1)
    if dt == dt and dt > 0 and dt < 1 then ctx:set_f(1, dt * b) end
  end
  ctx:call_original()
end
-- Hooked the first time Quicker moves is used; a refusal turns only that row off.
function M.install_anim()
  local owner=package.loaded.bullet_time
  return owner and owner.anim_installed and not owner.anim_refused
end
-- Which animation player is yours (from main.lua's update, where a game call is allowed).
function M.find_anim_player(ctx, p)
  local owner = read_u32(p + G.ANIM_OWNER)
  local handle = G.pointer_ok(owner) and read_u32(owner + G.OWNER_ANIM_PLAYER) or 0
  if handle ~= 0 and handle ~= M.anim_handle then
    M.anim_handle = handle
    local ok, ptr = pcall(G.call, ctx, M.ANIM_PLAYER_OF, { handle })
    M.anim_player = (ok and G.pointer_ok(ptr)) and (ptr & 0xFFFFFFFF) or 0
  end
end

-- ------------------------------------------------------------------ afterimages
local function afterimage()
  local ok, AI = pcall(require, "afterimage")
  return ok and type(AI) == "table" and AI or nil
end
local function afterimages(ctx, p, dt)
  local AI = afterimage()
  if not AI then return end
  local want = on("bt_afterimages") and sm.active and p ~= 0 and not M.in_car
  if want and not AI.installed then pcall(AI.install, G) end
  if want and not AI.mem then pcall(AI.prepare, ctx, G) end
  if p == 0 or not G.pointer_ok(p) then AI.clear() return end
  local x, y, z = G.vec(p + G.P.POS)
  local moving = 0
  local was = M.after_prev
  if was and dt > 0 and x == x then
    local d = math.sqrt((x - was[1]) ^ 2 + (z - was[3]) ^ 2)
    if d < 3 then moving = d / dt end
  end
  M.after_prev = x == x and { x, y, z } or nil
  local cx, cy, cz = read_f32(G.CAMERA + 44), read_f32(G.CAMERA + 48), read_f32(G.CAMERA + 52)
  local fx_, fy, fz = read_f32(G.CAMERA + 104), read_f32(G.CAMERA + 108), read_f32(G.CAMERA + 112)
  local view = (cx == cx and fx_ == fx_) and { cx, cy, cz, fx_, fy, fz, 0 } or nil
  AI.update(dt, want and fx.s or 0, moving, p, view)
end

-- ------------------------------------------------------------------ each update
local last_clock
-- Off at once (a cutscene, the row switched off): no fade, the look and the speed back now.
local function world_audio(amount)
  if wml.read_u32(0x00F03024) ~= 0x53504431 then return end
  local menu, wheel = package.loaded.menu, package.loaded.loadout
  if (type(menu)=="table" and menu.is_open and menu.is_open())
    or (type(wheel)=="table" and wheel.wheel_up and wheel.wheel_up()) then amount=0 end
  local slow = clamp(tonumber(S("bullet_time_sound_speed",.7)) or .7,.4,1)
  local rate = math.floor(100*(1-(1-slow)*clamp(amount,0,1))+.5)/100
  if math.abs(read_f32(0x00F03020)-rate)>.001 then write_f32(0x00F03020,rate) end
end
function M.stop_now()
  if M.available() or sm.active then world_audio(0) end
  Audio.bullet(sm, false)
  sm.factor=1
  sm.active, sm.alpha = false, 0
  release_time()
  fx.s, fx.flash, fx.pulse, fx.v, fx.was_on, fx.ripple = 0, 0, 0, 0, false, 1
  M.player_boost, M.anim_boost, M.car = 1, 1, 0
  restore()
  local AI = package.loaded.afterimage
  if type(AI) == "table" and AI.clear then pcall(AI.clear) end
end

M.clock = os.clock
function M.update(ctx, p)
  if not M.available() then
    if sm.active or sm.written or fx.saved or M.taking then M.off() end
    last_clock=nil
    return
  end
  local now = M.clock()
  local dt = last_clock and clamp(now - last_clock, 0, .1) or 0
  last_clock = now
  -- (not G.playing: that is false at the wheel, and Bullet Time works driving too)
  local playing = p ~= 0 and read_f32(p + G.P.HEALTH) > 0 and not G.in_cutscene()
    and not G.screen_up() and not G.in_front_end()
  take_key(playing)
  local edge = pressed()
  if not playing then
    if sm.active or sm.factor ~= 1 or fx.saved then M.stop_now() end
    return
  end
  M.in_car = (G.vehicle_object(p) or 0) ~= 0
  -- (the world paused by Freeze world with the menu or free camera up: the meter waits too)
  local M_MENU, M_FC = package.loaded.menu, package.loaded.freecam
  if on("freeze_world") and ((type(M_MENU) == "table" and M_MENU.is_open and M_MENU.is_open())
      or (type(M_FC) == "table" and M_FC.flying and M_FC.flying())) then dt = 0 end
  local seconds = val("bt_seconds", 10)
  if sm.active then
    if edge or sm.meter <= 0 then sm.active = false
    elseif on("bt_infinite") then sm.meter = 1
    else
      sm.meter = math.max(0, sm.meter - dt / seconds)
      if sm.meter == 0 then sm.active = false end
    end
  elseif edge and sm.meter >= .05 then
    sm.active = true
  end
  if not sm.active and not on("bt_kills_only") then sm.meter = sm.meter + dt / seconds * .30 end
  if (sm.owed or 0) > 0 then
    local step = math.min(sm.owed, dt * .5)
    sm.meter, sm.owed = sm.meter + step, sm.owed - step
  end
  sm.meter = clamp(sm.meter, 0, 1)
  if sm.meter >= 1 then sm.owed = 0 end
  Audio.bullet(sm, sm.active)
  sm.t = sm.active and sm.t + dt or 0
  -- the world's speed, eased
  local speed = val("bt_speed", .5)
  local k = M.catch_up(sm.meter) * M.drive_k(speed)
  local target = sm.active and (1 + (1 / speed - 1) * k) or 1
  if sm.factor ~= target then
    sm.factor = sm.factor + (target - sm.factor) * (1 - math.exp(-dt / .12))
    if math.abs(target - sm.factor) < .005 then sm.factor = target end
  end
  if sm.active or sm.audio_pitch then
    world_audio(sm.active and speed<1 and (sm.factor-1)/(1/speed-1) or 0)
    sm.audio_pitch=sm.active
  end
  -- (Freeze world has the world paused while the menu or the free camera is up: left to it)
  local MENU, FREECAM = package.loaded.menu, package.loaded.freecam
  local frozen = on("freeze_world") and ((type(MENU) == "table" and MENU.is_open and MENU.is_open())
    or (type(FREECAM) == "table" and FREECAM.flying and FREECAM.flying()))
  if (sm.factor ~= 1 or sm.written) and not frozen then
    write_f32(G.TIME_DIV, sm.factor)
    sm.written = sm.factor ~= 1
  end
  M.owns_time = sm.written
  -- the meter: shown while it runs, blinking below a quarter
  if sm.active and sm.meter < .25 then
    sm.bphase = ((sm.bphase or 0) + dt * (2.5 + 3.5 * (1 - sm.meter / .25)) * 2 * math.pi) % (2 * math.pi)
    sm.blink = .4 + .6 * (.5 + .5 * math.cos(sm.bphase))
  else sm.blink, sm.bphase = 1, 0 end
  local show = sm.active and 1 or 0
  sm.alpha = sm.alpha + (show - sm.alpha) * (1 - math.exp(-dt / (sm.active and .12 or .3)))
  if sm.alpha < .01 and show == 0 then sm.alpha = 0 end
  local ok, err = pcall(M.frame, sm.active, dt, sm.meter)
  if not ok and not M.frame_failed then M.frame_failed = true; wml.log("bullet time: frame look failed: " .. tostring(err)) end
  if on("bt_quick_moves") and sm.active and M.install_anim() then pcall(M.find_anim_player, ctx, p) end
  ok, err = pcall(afterimages, ctx, p, dt)
  if not ok and not M.after_failed then M.after_failed = true; wml.log("bullet time: afterimages failed: " .. tostring(err)) end
end

-- What main.lua draws under the HUD (the look, then the meter).
function M.ops(list)
  if not on("bullet_time") then return end
  for _, src in ipairs({ M.overlay() or {}, M.meter_ops() or {} }) do
    for _, op in ipairs(src) do list[#list + 1] = op end
  end
end

-- Switched off (the row, or the menu's master switch).
function M.off()
  if M.available() or sm.active or sm.written or fx.saved then M.stop_now() end
  take_key(false)
  sm.meter, sm.owed = 1, 0
end

-- ------------------------------------------------------------------ the rows
local function fmt1(v) return string.format("%.1f", v) end
local function fmtx(v) return string.format("x%.1f", v) end
local function fmts(v) return string.format("%d s", v) end
function M.setup(features)
  F = features
  local how = (M.KEY and (M.KEY .. " or ") or "") .. "right stick click"
  F.add_rows("Weapons", nil, {
    { id = "bullet_time", label = "Bullet Time", kind = "toggle", needs = "none", v = S("bullet_time", false) == true,
      help = "Slow motion on " .. how .. " (not the stick with Fine Aim), on foot or driving. A meter drains while it runs; kills refill it, headshots more.",
      update = function(ctx, p) M.update(ctx, p) end,
      off = function() M.off() end },
    { id = "bt_speed", label = "World speed", kind = "value", default = .5, min = .3, max = .9, step = .1, fmt = fmt1,
      help = "How fast the world goes during Bullet Time (1 would be normal)." },
    { id = "bt_seconds", label = "Meter length", kind = "value", default = 10, min = 5, max = 15, step = 1, fmt = fmts,
      help = "Seconds of Bullet Time in a full meter." },
    { id = "bt_infinite", label = "Infinite Bullet Time", kind = "toggle", needs = "none",
      help = "The meter never runs down: Bullet Time lasts until you press the button again." },
    { id = "bt_kills_only", label = "Refill by kills only", kind = "toggle", needs = "none",
      help = "The meter no longer refills by itself, only by killing people (headshots give more)." },
    { id = "bt_hide_meter", label = "Hide the meter", kind = "toggle", needs = "none",
      help = "No meter by the respect bar while Bullet Time runs." },
    { id = "bt_player_speed", label = "Your speed", kind = "value", default = 1, min = 1, max = 2, step = .1, fmt = fmtx,
      help = "You move this much faster than the slowed world (x1 = the world's speed; x1.6 is itsMJQ's)." },
    { id = "bt_quick_moves", label = "Quicker moves", kind = "toggle", needs = "none",
      help = "Your animations (runs, melee, reloads) play half again as fast as the slowed world's." },
    { id = "bt_drive", label = "Lighter at the wheel", kind = "toggle", needs = "none",
      help = "Driving, the world slows less (to about three quarters), so the car keeps its edge." },
    { id = "bt_colour", label = "Golden colour", kind = "toggle", needs = "none",
      help = "The world drained toward a golden orange while Bullet Time runs. The HUD keeps its colours." },
    { id = "bt_vignette", label = "Vignette", kind = "toggle", needs = "none",
      help = "A warm dark frame round the screen that thins as the meter drains, and a soft glow in the middle." },
    { id = "bt_flash", label = "Start flash", kind = "toggle", needs = "none",
      help = "A burst of light and blur as Bullet Time starts." },
    { id = "bt_focus", label = "Depth of field", kind = "toggle", needs = "none",
      help = "You stay sharp, the world nearer and further off softens a little." },
    { id = "bt_trails", label = "Motion trails", kind = "toggle", needs = "none",
      help = "Movement smears into the next frame. Can make building lights flash at night." },
    { id = "bt_glows", label = "Game glows", kind = "toggle", needs = "none",
      help = "Switches the game's glows on while Bullet Time runs. Can make building lights flash." },
    { id = "bt_afterimages", label = "Afterimages", kind = "toggle", needs = "none",
      help = "Dark see-through copies of you left behind as you move during Bullet Time. On foot only." },
  })
end

M.ROWS = { "bullet_time", "bt_speed", "bt_seconds", "bt_infinite", "bt_kills_only", "bt_hide_meter", "bt_player_speed",
  "bt_quick_moves", "bt_drive", "bt_colour", "bt_vignette", "bt_flash", "bt_focus", "bt_trails", "bt_glows", "bt_afterimages" }
return M
