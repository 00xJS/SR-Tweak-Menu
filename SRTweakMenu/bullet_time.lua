local audio = require("car_audio")
local E = require("e3_hud")
local M = { swatch = "px_swatch_color" }
local channel, cue = 4, 5        -- the loop; its intro, outro and warning

-- Max Payne 3's own Bullet Time sounds (tools/build_bt_sounds.py, from its special_effects.awc):
-- the intro as it starts, over the start of the loop (the time-warp bed with its heartbeat), which
-- repeats till it stops; then the outro. Once per use, "running out" when the meter gets low.
M.LOW = .25
M.sound = audio.bullet

local function lerp(a, b, t) return a + (b - a) * t end
-- The tribal wrap: two ribbons wound round the tube from its foot to its top, half a turn apart,
-- each passing behind the tube (drawn before it) and coming round in front (drawn after it), so it
-- reads as wrapped round the glass and climbing. Solid, in the two tones of the game's own HUD
-- tribals (a near-black body on a grey edge), and shaped like a tribal blade: it swells and
-- narrows as it goes round and comes to a point at each end. Cut from the plain swatch, so it's
-- clean at any size (the stock flourish's fine detail, sliced along a curve, came out in lines).
M.art = {"px_swatch_color"}
-- (kept lean: the game has one 80 KB buffer a frame for everything drawn in 2D, the HUD
-- included, and a meter of ~700 shapes overran it and knocked out other parts of the HUD;
-- this one is about 150, and only while Bullet Time runs or winds back)
local HELIX_TURNS, HELIX_STEPS = 1.1, 24
-- While Bullet Time runs the wrap turns round the tube; when it stops it winds back to where it
-- started, like a clock wound back to the present. How it winds back goes by what's left in the
-- meter when you let go: run dry, it snaps back quickly; let go with plenty left, it eases back
-- slowly and smoothly. In between, in between.
local SPIN_SPEED = 1.7                                  -- radians a second while it runs
M.spin, M.clock = 0, os.clock
local spun_at, rewind
local function ease_out(p) return 1 - (1 - p) ^ 3 end
local function ease_in_out(p) return p < .5 and 4 * p ^ 3 or 1 - (-2 * p + 2) ^ 3 / 2 end
-- How long the wind-back takes, by the meter left when you let go (0 empty .. 1 full).
function M.busy() return M.spin > 0 or rewind ~= nil end
function M.rewind_seconds(left) return .6 + 1.4 * math.max(0, math.min(1, left)) end
local function spin(active, meter)
  local now = M.clock()
  local dt = spun_at and math.max(0, math.min(.1, now - spun_at)) or 0
  spun_at = now
  if active then
    rewind = nil
    M.spin = M.spin + SPIN_SPEED * dt
    if M.spin > 4 * math.pi then M.spin = M.spin - 2 * math.pi end   -- (at most two turns to wind back)
  elseif M.spin > 0 then
    if not rewind then
      local left = math.max(0, math.min(1, meter or 0))
      rewind = {from = M.spin, at = now, seconds = M.rewind_seconds(left), left = left}
    end
    local p = math.min(1, (now - rewind.at) / rewind.seconds)
    -- empty: a quick start that settles; fuller: a gentle start and a gentle stop
    local e = lerp(ease_out(p), ease_in_out(p), rewind.left)
    M.spin = rewind.from * (1 - e)
    -- the outro's sound ends as the blades come to rest: it fades over the last quarter of the
    -- wind-back and stops with it
    if p > .75 then audio.volume(cue, .85 * (1 - p) / .25) end
    if p >= 1 then M.spin, rewind = 0, nil; audio.stop(cue) end
  end
  return M.spin
end
local FINS = {.14, .38, .62}                            -- where the fins stand, along each ribbon
-- Each fin its own: length, how far out its bow goes, how far out its tip ends, its thickness,
-- and how high its tip goes. One row per fin, ribbon by ribbon, fixed so they don't flicker.
local FIN_SHAPES = {
  {1.00, .55, .95, .80, 1.05}, {.84, .48, .82, .72, .92}, {1.10, .62, 1.08, .86, 1.15},
  {.92, .52, .98, .76, .95}, {1.04, .58, .88, .84, 1.12}, {.80, .45, .85, .70, .88},
}
-- "spike": a straight point; "tribal": one thin blade that sweeps out and up to a sharp point,
-- bowed like a flame, its tip still pointing outward (no hook back).
-- The second ribbon's fins sit halfway between the first's, so no two face each other.
M.FIN_STYLE = "tribal"
local BLADE = {10, 8, 26, 14}
local tone = 1                                          -- the wrap's brightness: chrome 1, darker below
local tint = {1, 1, 1}                                  -- and its colour (SR '22's purple ink)
local function tinted(v, k) return math.min(255, math.floor(v * tint[k] + .5)) end
local function helix(ops, cx, top, bottom, k, alpha, front, turned)
  local radius = 7.2 * k                                -- the tube is 11 across
  local thick = 2.0 * k
  local edge = .7 * k                                   -- the grey rim, each side
  -- (from cap to cap: the ends tuck under the top and bottom caps, drawn over them, so it runs
  -- seamlessly into the gauge)
  local y0, y1 = bottom - .4 * k, top + .4 * k
  local a = math.floor(255 * alpha + .5)
  for strand = 0, 1 do
    local phase = strand * math.pi + .6 + (turned or 0)
    local function at(t)
      local angle = 2 * math.pi * HELIX_TURNS * t + phase
      -- a blade: to a point at each end, swelling and narrowing along its length. The swells
      -- belong to the ribbon (by t, not by angle), so when it turns they travel round the tube:
      -- that's what makes it read as turning rather than sliding up like a barber's pole.
      local width = thick * (.78 + .22 * math.sin(math.pi * t)) * (.62 + .38 * math.cos(2 * math.pi * 2.5 * t))
      return cx + radius * math.sin(angle), lerp(y0, y1, t), math.cos(angle), width
    end
    local pts = {}
    for j = 0, HELIX_STEPS do pts[j] = {at(j / HELIX_STEPS)} end
    -- the outline of each piece, widened by w each side
    local function piece(j, w)
      local p, q = pts[j], pts[j + 1]
      local function normal(i)
        local lo, hi = pts[math.max(0, i - 1)], pts[math.min(HELIX_STEPS, i + 1)]
        local dx, dy = hi[1] - lo[1], hi[2] - lo[2]
        local len = math.sqrt(dx * dx + dy * dy)
        return -dy / len, dx / len
      end
      local nax, nay = normal(j)
      local nbx, nby = normal(j + 1)
      local wa, wb = p[4] / 2 + w, q[4] / 2 + w
      return {p[1] + nax * wa, p[2] + nay * wa}, {q[1] + nbx * wb, q[2] + nby * wb},
             {p[1] - nax * wa, p[2] - nay * wa}, {q[1] - nbx * wb, q[2] - nby * wb}
    end
    local function quad(pa, pb, qa, qb, colour, tag)
      local x0 = math.min(pa[1], pb[1], qa[1], qb[1])
      local y0_ = math.min(pa[2], pb[2], qa[2], qb[2])
      ops[#ops + 1] = {image = M.swatch, part = BLADE, x = x0, y = y0_,
        w = math.max(pa[1], pb[1], qa[1], qb[1]) - x0, h = math.max(pa[2], pb[2], qa[2], qb[2]) - y0_,
        colour = colour, points = {pa, pb, qa, qb}, tag = tag}
    end
    local mine = {}
    for j = 0, HELIX_STEPS - 1 do
      if ((pts[j][3] + pts[j + 1][3]) / 2 >= 0) == front then mine[#mine + 1] = j end
    end
    -- rims first, then the bodies over them, so the pieces join without seams
    local tag = front and "bullet_time_wrap_front" or "bullet_time_wrap_back"
    local grey = math.floor((front and 60 or 44) * (.5 + .5 * tone) + .5)   -- (on the swatch 128 is white)
    for _, j in ipairs(mine) do
      local pa, pb, qa, qb = piece(j, edge * math.min(1, pts[j][4] / thick * 3))
      quad(pa, pb, qa, qb, {tinted(grey, 1), tinted(grey, 2), tinted(grey + 3, 3), a}, tag .. "_edge")
    end
    -- the body, chrome: dark at its edges, a bright streak down the middle, and the shine moving
    -- with the angle it faces (light from the upper left), so it turns like metal as it winds round
    local dim = front and 1 or .55
    local function chrome(j)
      local angle = 2 * math.pi * HELIX_TURNS * (j / HELIX_STEPS) + phase
      local shine = .5 + .5 * math.cos(angle + .9)
      local streak = math.exp(-((math.sin(angle * 2 + .4)) / .35) ^ 2) * .35
      local mid = math.floor((44 + 80 * math.min(1, shine + streak)) * dim * tone + .5)
      local side = math.floor((16 + 30 * shine) * dim * tone + .5)
      return {tinted(mid, 1), tinted(mid, 2), tinted(mid + 2, 3), a}, {tinted(side, 1), tinted(side, 2), tinted(side + 2, 3), a}
    end
    for _, j in ipairs(mine) do
      local pa, pb, qa, qb = piece(j, 0)
      local ca, sa = chrome(j)
      local cb, sb = chrome(j + 1)
      -- one piece: lit along one edge, dark along the other (corners: top left, top right,
      -- bottom left, bottom right)
      quad(pa, pb, qa, qb, nil, tag)
      ops[#ops].colour, ops[#ops].colours = nil, {ca, cb, sa, sb}
    end
    -- Fins: small tribal points standing out from the ribbon at set places along it. A fin sticks
    -- straight out from the tube, so it shows long at the sides and short as it comes round to
    -- face you or goes behind: as the wrap turns, they swing round it.
    for fi, ft0 in ipairs(FINS) do
      local shape = FIN_SHAPES[strand * #FINS + fi] or FIN_SHAPES[1]
      local ft = ft0 + strand * .12
      local j = math.max(1, math.min(HELIX_STEPS - 1, math.floor(ft * HELIX_STEPS + .5)))
      local p = pts[j]
      if (p[3] >= 0) == front then
        local angle = 2 * math.pi * HELIX_TURNS * (j / HELIX_STEPS) + phase
        local out = math.sin(angle)
        local lo, hi = pts[math.max(0, j - 1)], pts[math.min(HELIX_STEPS, j + 1)]
        local tx, ty = hi[1] - lo[1], hi[2] - lo[2]
        local tl = math.sqrt(tx * tx + ty * ty)
        tx, ty = tx / tl, ty / tl
        local base = thick * .95
        local length = 4.6 * k
        -- the tip: out from the tube by how much the fin faces sideways, and swept up
        local tip = {p[1] + (math.abs(out) < .05 and 0 or out) * length, p[2] - length * .55}
        local function fin(w, colours)
          local b1 = {p[1] - tx * (base / 2 + w), p[2] - ty * (base / 2 + w)}
          local b2 = {p[1] + tx * (base / 2 + w), p[2] + ty * (base / 2 + w)}
          local t2 = {tip[1] + (out >= 0 and w or -w), tip[2] - w}
          ops[#ops + 1] = {image = M.swatch, part = BLADE, x = math.min(b1[1], b2[1], t2[1]), y = math.min(b1[2], b2[2], t2[2]),
            w = 1, h = 1, colours = colours, points = {b1, b2, t2, t2}, tag = tag .. "_fin"}
        end
        local c, sd = chrome(j)
        local rim = {grey, grey, grey + 3, a}
        if M.FIN_STYLE == "tribal" then
          -- A curved blade: from the ribbon out and up along a curve whose tip turns back in
          -- towards the tube, wide at the root and drawn out to a point. Sideways parts are
          -- scaled by how much the fin faces sideways (out), so it foreshortens as it turns.
          local function blade(bx, by, dx1, dy1, dx2, dy2, root, w, colour_of)
            local N = 4
            local prev
            for n = 0, N do
              local u = n / N
              local cx = 2 * (1 - u) * u * dx1 + u * u * dx2
              local cy = 2 * (1 - u) * u * dy1 + u * u * dy2
              local px, py = bx + cx * out, by + cy
              local half = (root / 2) * (1 - u) ^ 1.15 + w * (1 - u * .5)
              -- across the curve
              local ddx = (2 * (1 - 2 * u) * dx1 + 2 * u * dx2) * out
              local ddy = 2 * (1 - 2 * u) * dy1 + 2 * u * dy2
              local dl = math.sqrt(ddx * ddx + ddy * ddy)
              if dl < 1e-6 then ddx, ddy, dl = 0, -1, 1 end
              local nx, ny = -ddy / dl * half, ddx / dl * half
              local here = {{px + nx, py + ny}, {px - nx, py - ny}, colour_of(u)}
              if prev then
                ops[#ops + 1] = {image = M.swatch, part = BLADE, x = math.min(prev[1][1], here[1][1], prev[2][1], here[2][1]),
                  y = math.min(prev[1][2], here[1][2], prev[2][2], here[2][2]), w = 1, h = 1,
                  colours = {prev[3], prev[3], here[3], here[3]}, points = {prev[1], prev[2], here[1], here[2]}, tag = tag .. "_fin"}
              end
              prev = here
            end
          end
          local function shade(u) return {lerp(c[1], sd[1], u), lerp(c[2], sd[2], u), lerp(c[3], sd[3], u), a} end
          local L = 6.2 * k * shape[1]
          local root = thick * shape[4]
          -- one thin blade: out and up, bowed, to a point still facing outward
          blade(p[1], p[2], L * shape[2], -L * .1, L * shape[3], -L * shape[5], root, 0, shade)
        else
          fin(edge, {rim, rim, rim, rim})
          fin(0, {c, c, sd, sd})
        end
      end
    end
  end
end
-- The look, with the game's own frame effects, which work on the 3D picture before the HUD is
-- drawn, so the HUD, map and menus stay sharp and untinted:
--   colour   drained toward a golden orange (the values set_framebuffer_saturation and
--            set_framebuffer_tint write)
--   haze     the full-screen blur (Fb_params_sim: fb_blur, fb_blur_radius), more as the camera moves
--   trails   the frame feedback (Fb_params_sim: active_fb_effects[FB_FEEDBACK], feedback_strength),
--            each frame left faintly on the next, so movement smears; more as the camera moves
--   glow     the game's glows switched on (active_fb_effects[FB_GLOWS])
-- On top: as it starts, a burst like Max Payne 3's - the picture blown out toward white, smeared and
-- blurred for a moment, then settling into the slowed look; and a slow swell of light every other
-- heartbeat in its sound (about 2.35 s: up for a second, down for a second, then still).
-- All of it eases in and out with Bullet Time, and the game's own values are put back after.
-- mod.ini: bullet_time_blur, bullet_time_colour, bullet_time_trails, bullet_time_flash (0 = none,
-- 1 = normal).
local FX = {SAT = 0x827D6C0C, TINT = 0x827DDD0C, BLUR_R = 0x838B4AD8, FEEDBACK = 0x838B4B84,
  ON_TINT = 0x838B4B88, ON_BLUR = 0x838B4B89, ON_GLOWS = 0x838B4B8C, ON_FEEDBACK = 0x838B4B8D,
  -- depth of field (Fb_params_sim: active_fb_effects[FB_DOF_BLUR], dof_focal_depth[0..3] = full blur near,
  -- sharp from, sharp to, full blur far, in metres from the camera; dof_max_coc_radius)
  ON_DOF = 0x838B4B8A, DOF_DEPTH = 0x838B4B48, DOF_COC = 0x838B4B44}
M.FX = FX
local BEAT = 4.70 / 4                                   -- seconds between heartbeats in the loop
M.PULSE = 2 * BEAT                                      -- one swell of light every other beat
M.FLASH_TIME = .3                                       -- how long the burst takes to fade (time constant)
local fx = {s = 0, move = 0, flash = 0, pulse = 0, t = 0, v = 0, v_from = 1, mv = 1}
-- The vignette comes in from the edges as the flash fades (over RIPPLE_TIME). Then it holds still (no breathing) and tells
-- the time left: full and deep with a full meter, thinning and going dull (greyer, less of it) as
-- the meter runs down, never gone - still a dark frame against Bullet Time's gold. It goes with
-- Bullet Time when it ends.
M.VIGNETTE_MIN = .32           -- how much of it is left with the meter empty
-- how far the vignette is in, by how far its entrance has run (0..1)
function M.vignette_landing(rp)
  local p = math.max(0, math.min(1, ((rp or 1) - .5) / .5))
  return p * p * (3 - 2 * p)
end
local function setting(name, default)
  local ok, v = pcall(wml.setting, name, default)
  v = ok and tonumber(v) or default
  return v
end

-- The haze over the world, with the flash and the pulse in it; strength is how far in it is.
-- On top of the haze, in one grid of soft cells (12 x 7, the colour blended across each cell):
--   bloom     a warm glow from the middle of the screen, as if the light itself has thickened
--   vignette  a deep warm dark at the edges and corners, steady, thinning and dulling as the meter drains
-- and, as Bullet Time starts, the flash: a pale gold wash, with the vignette coming in as it fades.
-- mod.ini: bullet_time_flash, bullet_time_vignette, bullet_time_bloom (0 = none, 1 = normal, up to 2).
M.RIPPLE_TIME = .8
-- The world catches up as the bar runs low: full Bullet Time above CATCH_UP of the bar, then the
-- world's speed (and its sound, and your lead on it) eases back to normal as the bar empties.
M.CATCH_UP = .3
function M.catch_up(meter)
  local p = math.max(0, math.min(1, (meter or 1) / M.CATCH_UP))
  return p * p * (3 - 2 * p)
end
-- Your voice isn't slowed: the game's sound is one stream, so while your character says a line (any
-- voice: your own, a gang's or a model's chosen in the menu) the world's sound is let back up to speed
-- for the line (VOICE_TIME), easing back down after.
M.VOICE_TIME = 2.2
M.voice_till = 0
function M.voice_heard(seconds) M.voice_till = math.max(M.voice_till, os.clock() + (seconds or M.VOICE_TIME)) end
M.DOF_BLUR = 3.5               -- the most the world softens (the game's own is 16)
M.SHARP_FRONT, M.SHARP_BEHIND = 3, 2.5   -- metres kept sharp in front of you and behind
-- The cover's oranges (Saints Row's box art: a golden amber in the middle, a strong orange around it, a
-- deep burnt orange in the sky and shadows), halved for the swatch (its 128 is white).
M.AMBER, M.ORANGE, M.BURNT = {124, 91, 22}, {116, 61, 10}, {100, 37, 4}
local function mix(a, b, t) return {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t} end
-- the haze's colour by how far out from the middle (0 middle, 1 the middle of an edge)
function M.grade(r)
  local t = math.max(0, math.min(1, r / 1.15))
  if t < .45 then return mix(M.AMBER, M.ORANGE, t / .45) end
  return mix(M.ORANGE, M.BURNT, (t - .45) / .55)
end
-- One grid of soft cells (12 x 7), each corner the haze, the bloom and the vignette laid over one
-- another into one colour: the haze a gradient in the cover's oranges (amber in the middle, burnt
-- orange out to the edges), the bloom a warm glow in the middle, the vignette a dark frame.
function M.overlay(strength)
  local s = math.max(strength or 0, fx.s)
  local flash = fx.flash * math.max(0, setting("bullet_time_flash", 1))
  if s <= .01 and flash <= .01 and (fx.ripple or 1) >= 1 then return nil end
  -- (only a trace of it, toward the edges: laid over the picture it lifted the blacks to a milky orange;
  -- the colour itself is the game's tint now, which keeps blacks black)
  local wash = math.min(170, 14 * s + 6 * fx.pulse * s + 150 * flash) / 255
  -- (the flash goes toward a pale gold; on the swatch 128 is white)
  local f = math.min(1, flash * 1.3)
  local left = math.max(0, math.min(1, fx.mv or 1))
  local depth = (M.VIGNETTE_MIN + (1 - M.VIGNETTE_MIN) * left) * fx.v * math.max(0, math.min(2, setting("bullet_time_vignette", 1)))
  -- (its colour: a warm near-black, going a flat grey-brown as time runs out)
  local dull = 1 - left
  local dark_c = {12 + 8 * dull, 6 + 10 * dull, 1 + 12 * dull}
  local glow = s * (.8 + .35 * fx.pulse) * math.max(0, math.min(2, setting("bullet_time_bloom", 1))) + .6 * flash
  local glow_c = {128, 104, 58}
  -- (16 x 9 cells, the screen's own shape: 12 x 7 drew the corners boxy; it starts further out and fades
  -- in more softly than 2.6.104's, so the corners stay round)
  local GX, GY, W, H = 16, 9, 1280, 720
  local inner, width = 1.22 - .3 * math.min(1, depth), .7
  local function over(top, ta, under, ua)       -- top laid over under: colour, alpha (0..1)
    local a = ta + ua * (1 - ta)
    if a <= 0 then return under, 0 end
    local k = ua * (1 - ta)
    return {(top[1] * ta + under[1] * k) / a, (top[2] * ta + under[2] * k) / a, (top[3] * ta + under[3] * k) / a}, a
  end
  local function shade(i, j)
    local nx, ny = i / GX * 2 - 1, j / GY * 2 - 1
    local r = math.sqrt(nx * nx + ny * ny)
    local c, a = mix(M.grade(r), {128, 122, 100}, f), wash * (math.max(f, .15) + .95 * math.min(1, r))
    local g = math.max(0, 1 - r / .85)
    c, a = over(glow_c, math.min(50, 26 * glow * g * g) / 255, c, a)
    local t = math.max(0, math.min(1, (r - inner) / width))
    t = t * t * (3 - 2 * t)
    c, a = over(dark_c, math.min(185, 170 * depth * t) / 255, c, a)
    return {math.floor(c[1] + .5), math.floor(c[2] + .5), math.floor(c[3] + .5), math.floor(math.min(1, a) * 255 + .5)}
  end
  local ops = {}
  for j = 0, GY - 1 do
    for i = 0, GX - 1 do
      local tl, tr, bl, br = shade(i, j), shade(i + 1, j), shade(i, j + 1), shade(i + 1, j + 1)
      if tl[4] + tr[4] + bl[4] + br[4] > 0 then
        local x0, y0, x1, y1 = i * W / GX, j * H / GY, (i + 1) * W / GX, (j + 1) * H / GY
        ops[#ops + 1] = {image = M.swatch, part = {10,8,26,14}, x = x0, y = y0, w = x1 - x0, h = y1 - y0,
          points = {{x0, y0}, {x1, y0}, {x0, y1}, {x1, y1}}, colours = {tl, tr, bl, br}, tag = "bullet_time_look"}
      end
    end
  end
  return ops
end

local function restore()
  local was = fx.saved
  if not was then return end
  wml.write_f32(FX.SAT, was.sat)
  for i = 0, 2 do wml.write_f32(FX.TINT + i * 4, was.tint[i + 1]) end
  wml.write_f32(FX.BLUR_R, was.blur_r)
  wml.write_f32(FX.FEEDBACK, was.feedback)
  for i = 0, 3 do wml.write_f32(FX.DOF_DEPTH + i * 4, was.dof[i + 1]) end
  wml.write_f32(FX.DOF_COC, was.coc)
  for _, k in ipairs({"ON_TINT", "ON_BLUR", "ON_GLOWS", "ON_FEEDBACK", "ON_DOF"}) do wml.write_u8(FX[k], was[k]) end
  fx.saved, fx.cam = nil, nil
end
-- The world's sound, slowed and pitched down with the world. music_player.dll finds the runtime's audio
-- stream and sets its speed from 0x00F03020 (f32; it writes 'SPD1' at +4 once it has checked the runtime, so
-- nothing is written without it). Bullet Time's own sounds and the music play apart and keep their speed.
local SOUND_BOX, SOUND_READY = 0x00F03020, 0x53504431
M.sound_speed = 1
-- Menus keep their own sound: while a menu is up (the game's pause menu, this mod's menu, the weapon
-- wheel) the stream plays at full speed, so their clicks and swishes never sound slowed; Bullet Time's
-- slowing comes back as the menu closes. (gta_aim's update says when one is up.)
M.menu_open, M.sound_s = false, 0
function M.menu_sound(open)
  open = open and true or false
  if open == M.menu_open then return end
  M.menu_open = open
  M.world_sound(M.sound_s)
end
function M.world_sound(s)
  M.sound_s = s or 0
  if M.menu_open then s = 0 end
  if wml.read_u32(SOUND_BOX + 4) ~= SOUND_READY then return end
  local slow = math.max(.4, math.min(1, setting("bullet_time_sound_speed", .7)))
  local v = math.floor((1 - (1 - slow) * math.max(0, math.min(1, s))) * 100 + .5) / 100
  if v ~= M.sound_speed or math.abs(wml.read_f32(SOUND_BOX)-v)>.001 then M.sound_speed = v; wml.write_f32(SOUND_BOX, v) end
end
function M.frame(on, dt, meter)
  spin(on, meter)
  dt = math.max(0, math.min(.1, dt or 0))
  fx.k = M.catch_up(meter)
  fx.voice = (fx.voice or 0) + ((os.clock() < M.voice_till and 1 or 0) - (fx.voice or 0)) * (1 - math.exp(-dt / .12))
  if on and not fx.was_on then fx.flash, fx.t, fx.v_from, fx.ripple, fx.mv = 1, 0, math.max(0, math.min(1, meter or 1)), 0, math.max(0, math.min(1, meter or 1)) end   -- it's just started
  fx.was_on = on
  fx.flash = fx.flash * math.exp(-dt / M.FLASH_TIME)
  if fx.ripple and fx.ripple < 1 then fx.ripple = math.min(1, fx.ripple + dt / M.RIPPLE_TIME) end
  fx.s = fx.s + ((on and 1 or 0) - fx.s) * (1 - math.exp(-dt / (on and .25 or .45)))
  if on then
    fx.t = fx.t + dt
    local phase = (fx.t % M.PULSE) / M.PULSE
    -- a slow swell: up and down over two thirds of the time, then still till the next
    fx.pulse = phase < .68 and math.sin(phase / .68 * math.pi) ^ 2 or 0
    fx.v = math.max(fx.v, M.vignette_landing(fx.ripple))
    -- the time left, eased so it thins smoothly
    local m = math.max(0, math.min(1, meter or 1))
    fx.mv = (fx.mv or m) + (m - (fx.mv or m)) * (1 - math.exp(-dt / .4))
  else
    fx.pulse = fx.pulse * math.exp(-dt / .2)
    fx.v = fx.v * math.exp(-dt / .35)
  end
  -- you, a little faster than the slowed world (main.lua nudges you along your own movement);
  -- back to the game's own balance as soon as it ends
  local lead = on and fx.s * fx.k or 0
  -- at the wheel the world eases off a little more (drive_k), so the car has the edge on it
  fx.car = (fx.car or 0) + (((on and M.in_car) and 1 or 0) - (fx.car or 0)) * (1 - math.exp(-dt / .5))
  M.player_boost = 1 + (math.max(1, setting("bullet_time_player_speed", 1.6)) - 1) * lead
  -- and your animations (every move, melee and hand-to-hand included) a little quicker than the world's
  M.anim_boost = 1 + (math.max(1, math.min(2, setting("bullet_time_player_anim_speed", 1.5))) - 1) * lead
  M.world_sound(lead * (1 - fx.voice))
  if not on and fx.s < .003 and fx.flash < .003 and (fx.ripple or 1) >= 1 then fx.s = 0; M.push_look(0); restore(); return end
  if not fx.saved then
    fx.saved = {sat = wml.read_f32(FX.SAT), tint = {wml.read_f32(FX.TINT), wml.read_f32(FX.TINT + 4), wml.read_f32(FX.TINT + 8)},
      blur_r = wml.read_f32(FX.BLUR_R), feedback = wml.read_f32(FX.FEEDBACK), coc = wml.read_f32(FX.DOF_COC), dof = {}}
    for i = 0, 3 do fx.saved.dof[i + 1] = wml.read_f32(FX.DOF_DEPTH + i * 4) end
    for _, k in ipairs({"ON_TINT", "ON_BLUR", "ON_GLOWS", "ON_FEEDBACK", "ON_DOF"}) do fx.saved[k] = wml.read_u8(FX[k]) end
    local w = fx.saved
    if not fx.logged then
      fx.logged = true
      wml.log(string.format("bullet time: the game's frame look was saturation %.2f, tint %.2f %.2f %.2f (on %d), blur %d radius %.2f, glows %d, feedback %d strength %.2f, depth of field %d (%.2f %.2f %.2f %.2f, max blur %.2f)",
        w.sat, w.tint[1], w.tint[2], w.tint[3], w.ON_TINT, w.ON_BLUR, w.blur_r, w.ON_GLOWS, w.ON_FEEDBACK, w.feedback,
        w.ON_DOF, w.dof[1], w.dof[2], w.dof[3], w.dof[4], w.coc))
    end
  end
  local w = fx.saved
  -- how fast the camera's moving, eased (metres a second, 10 or more counts as all)
  local G = require("game")
  local cam = {wml.read_f32(G.CAMERA + 44), wml.read_f32(G.CAMERA + 48), wml.read_f32(G.CAMERA + 52)}
  if fx.cam and dt > 0 then
    local dx, dy, dz = cam[1] - fx.cam[1], cam[2] - fx.cam[2], cam[3] - fx.cam[3]
    local speed = math.sqrt(dx * dx + dy * dy + dz * dz) / dt
    local want = speed < 100 and math.min(1, speed / 10) or 0       -- (a cut, not movement)
    fx.move = fx.move + (want - fx.move) * (1 - math.exp(-dt / .3))
  end
  fx.cam = cam
  local s = fx.s
  local flash = fx.flash * math.max(0, setting("bullet_time_flash", 1))
  -- the beat, the flash, and the bloom: the light a touch thicker and brighter all the while it runs
  local bloom = math.max(0, math.min(2, setting("bullet_time_bloom", 1)))
  local lift = .08 * fx.pulse * s + .9 * flash + .04 * bloom * s
  local colour = math.max(0, math.min(1, setting("bullet_time_colour", 1))) * s
  local base_sat = w.sat > .01 and w.sat or 1
  wml.write_f32(FX.SAT, base_sat + (base_sat * .62 - base_sat) * colour)
  local warm = {1.24, .92, .56}
  for i = 1, 3 do
    local b = w.tint[i] > .01 and w.tint[i] or 1
    wml.write_f32(FX.TINT + (i - 1) * 4, (b + (b * warm[i] - b) * colour) * (1 + lift) * (1 - M.DEEPEN * colour))
  end
  wml.write_u8(FX.ON_TINT, 1)
  -- The blur keeps you sharp: the whole screen is only blurred for the burst; while it runs it's the
  -- game's depth of field, gently: a wide band around your distance from the camera stays sharp (you and
  -- the copies trailing you), and the world nearer and further off only softens a little, slowly.
  -- (2.6.102 had it at the game's full 16 and a narrow band: far too much.)
  local k = math.max(0, math.min(2, setting("bullet_time_blur", 1)))
  local blur = k * 6.0 * flash
  local dof = k * s
  local person = type(G.player) == "function" and G.player() or 0
  if dof > .02 and person ~= 0 and G.pointer_ok(person) then
    local px, py, pz = wml.read_f32(person + G.P.POS), wml.read_f32(person + G.P.POS + 4), wml.read_f32(person + G.P.POS + 8)
    local d = math.sqrt((px - cam[1]) ^ 2 + (py + 1 - cam[2]) ^ 2 + (pz - cam[3]) ^ 2)
    -- (aiming at someone in Precise Aim, the focus slides out to them, and back to you after)
    local you, want = d, d
    if type(G.precise_aim_focus) == "function" then
      local okF, fd = pcall(G.precise_aim_focus)
      if okF and type(fd) == "number" and fd == fd and fd > d and fd < 150 then want = fd end
    end
    fx.focus = fx.focus and (fx.focus + (want - fx.focus) * (1 - math.exp(-dt / .25))) or want
    if fx.focus ~= fx.focus then fx.focus = want end
    local aim = fx.focus > d + 1
    d = fx.focus
    if d == d and d < 160 then
      -- (focused out on a target, the band reaches back to you so you stay sharp too, and scales with range)
      local sharp_near, sharp_far = math.max(.3, d - M.SHARP_FRONT), d + M.SHARP_BEHIND
      if aim then sharp_near, sharp_far = math.max(.3, math.min(sharp_near, you - M.SHARP_FRONT)), d + math.max(M.SHARP_BEHIND, d * .25) end
      local near, far = math.max(.1, sharp_near - 4), sharp_far + 35 / math.max(.25, dof)
      local depths = {near, sharp_near, sharp_far, far}
      for i = 0, 3 do wml.write_f32(FX.DOF_DEPTH + i * 4, depths[i + 1]) end
      wml.write_f32(FX.DOF_COC, M.DOF_BLUR * math.min(1.5, dof))
      wml.write_u8(FX.ON_DOF, 1)
    end
  else
    for i = 0, 3 do wml.write_f32(FX.DOF_DEPTH + i * 4, w.dof[i + 1]) end
    wml.write_f32(FX.DOF_COC, w.coc)
    wml.write_u8(FX.ON_DOF, w.ON_DOF)
  end
  if blur > .02 then
    wml.write_u8(FX.ON_BLUR, 1)
    wml.write_f32(FX.BLUR_R, blur)
  else
    wml.write_u8(FX.ON_BLUR, w.ON_BLUR)
    wml.write_f32(FX.BLUR_R, w.blur_r)
  end
  -- (and a smear with the burst)
  -- (kept light: at up to .57 a fast camera, driving above all, smeared old frames' colours into new ones)
  local trails = math.max(0, setting("bullet_time_trails", 1)) * (s * (.025 + .045 * fx.move) + .45 * flash)
  if trails > .01 then
    wml.write_u8(FX.ON_FEEDBACK, 1)
    wml.write_f32(FX.FEEDBACK, math.min(flash > .05 and .48 or .09, trails))
  else
    wml.write_u8(FX.ON_FEEDBACK, w.ON_FEEDBACK)
    wml.write_f32(FX.FEEDBACK, w.feedback)
  end
  wml.write_u8(FX.ON_GLOWS, w.ON_GLOWS)
  M.push_look(s)
end
-- The curve: the loader's post-process look (wml.set_look: sharpen, bloom, bloom threshold, exposure,
-- contrast, saturation, vibrance, filmic, temperature, tint, vignette, black level, FXAA, anisotropic)
-- with more contrast, a filmic shoulder and a black level, laid over the menu's Filter (or a neutral
-- look) by how far Bullet Time is in, so shadows stay deep and the midtones keep their shape under the
-- orange. features.lua's push_look gives the Filter's look back when it ends.
M.LOOK = {contrast = .18, filmic = .3, black = .03}
-- 2.6.106: off. wml.set_look grades the finished frame at swap time, after the HUD is drawn, so the
-- curve went over the map, the meter and the HUD (the minimap turned blue). Kept for a hand-back only:
-- push_look never sets a look now; the depth it gave comes from DEEPEN in the game's own tint instead,
-- which is applied before the HUD.
M.LOOK_OVER_HUD = false
M.DEEPEN = .07
M.look_on, M.look_q = false, nil
function M.push_look(s)
  if type(wml.set_look) ~= "function" then return end
  local k = M.LOOK_OVER_HUD and math.max(0, math.min(2, setting("bullet_time_contrast", 1))) or 0
  local q = math.floor(math.max(0, math.min(1, s or 0)) * 20 + .5) / 20
  if q == M.look_q then return end
  M.look_q = q
  local F = package.loaded.features
  if q <= 0 or k <= 0 then
    if M.look_on then
      M.look_on = false
      -- (the Filter's own look back, or none)
      if type(F) == "table" and F.base_look and F.base_look() then pcall(F.push_look) else pcall(wml.set_look) end
    end
    return
  end
  local base = type(F) == "table" and F.base_look and F.base_look() or nil
  local look = {}
  for i, v in ipairs(base or {0, 0, .8, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0}) do look[i] = v end
  local t = q * k
  look[5] = look[5] * (1 + M.LOOK.contrast * t)
  look[8] = math.min(1, look[8] + M.LOOK.filmic * t)
  look[12] = look[12] + M.LOOK.black * t
  M.look_on = true
  pcall(wml.set_look, look)
end
-- At the wheel, how much of the world's slow-down is kept (gta_aim multiplies it in): the world goes
-- at bullet_time_drive_world_speed instead of the slow-motion speed, eased in and out with the car.
M.in_car = false
function M.drive_k(speed)
  local want = math.max(.3, math.min(1, setting("bullet_time_drive_world_speed", .72)))
  if not speed or speed >= 1 or want <= speed then return 1 end
  local ratio = (1 / want - 1) / (1 / speed - 1)
  return 1 + (ratio - 1) * (fx.car or 0)
end
-- Gone at once (a cutscene, a mission's end): no fade, no ripple, the look and the sound back now.
function M.stop_now()
  M.frame_off()
  fx.car, fx.focus, fx.mv = 0, nil, nil
  local okA, AI = pcall(require, "afterimage")
  if okA and type(AI) == "table" and AI.clear then pcall(AI.clear) end
end
function M.frame_off() fx.s, fx.flash, fx.pulse, fx.v, fx.was_on, fx.ripple, M.player_boost, M.anim_boost = 0, 0, 0, 0, false, 1, 1, 1; M.push_look(0); M.world_sound(0); restore() end
M.fx = fx

-- Your animations, quicker: 0x826F52B8(animation player, f1 seconds) moves one person's animations on
-- (each track's time += its rate (+20) x the seconds); for yours the seconds are multiplied by
-- anim_boost. main.lua says which animation player is yours (M.anim_player, from 0x826F0BC0(handle)).
M.ANIM_STEP, M.ANIM_PLAYER_OF = 0x826F52B8, 0x826F0BC0
M.anim_boost, M.anim_player = 1, 0
-- Not while you aim (2.6.110: in Precise Aim the quicker upper body ran its aim and fire tracks out
-- ahead of the game's own aim pose, and the run's arms kept taking over between shots).
function M.aiming()
  local G = package.loaded.game
  local f = G and G.precise_aim_on
  if not f then return false end
  local ok, on = pcall(f)
  return ok and on and true or false
end
function M.anim_hook(ctx)
  local shared=package.loaded.classic_time
  if shared and shared.fx.was_on and shared.available() then return shared.anim_hook(ctx) end
  local b = M.anim_boost
  if b > 1.001 and M.aiming() then b = 1 end
  if b > 1.001 and M.anim_player ~= 0 and (ctx:r(3) & 0xFFFFFFFF) == M.anim_player then
    local dt = ctx:f(1)
    if dt == dt and dt > 0 and dt < 1 then
      ctx:set_f(1, dt * b)
      if not M.anim_said then M.anim_said = true; wml.log(string.format("bullet time: your animations x%.2f (animation player %08X)", b, M.anim_player)) end
    end
  end
  ctx:call_original()
end
function M.install_anim(G)
  if M.anim_installed then return end
  M.anim_installed = true
  if not G.hook(M.ANIM_STEP, M.anim_hook) then M.anim_refused=true; wml.log("bullet time: the animation step couldn't be hooked; your moves keep the world's speed") end
end

-- The juice: drawn here in place of the gauge's own five-column fill, in thin slices so the
-- surface and the shading are smooth. Rounded like liquid in a glass tube (dark at the sides,
-- a soft highlight down one side), deep amber at the bottom to bright at the top, a pale
-- meniscus line along the surface, and while Bullet Time runs the surface sloshes and a few
-- small bubbles rise.
local SWATCH = {10, 8, 26, 14}
local SLICES = 6                          -- (the game blends colours across each piece, so few are needed)
local function juice(ops, left, top, width, height, fill, alpha, now, flash, warm)
  local n = math.max(0, math.min(1, fill))
  if n <= 0 then return end
  local a = math.floor(255 * alpha + .5)
  local level = top + height * (1 - n)
  local amp = now and math.min(2.2 * width / 5, height * n * .5, height * (1 - n) * .5 + .6 * width / 5) or 0
  local t = now or 0
  local function surface(across)
    if amp <= 0 then return level end
    return level + amp * (.62 * math.sin(t * 4.2 + across * 2.6) * (2 * across - 1)
      + .38 * math.sin(t * 6.3 - across * 5.1))
  end
  local f = flash or 0
  -- Brighter orange at the top of the tube, a little darker towards the bottom: the colour goes by
  -- height in the tube, so the juice keeps it as the level drops.
  local high, low = {255, 168, 42}, {214, 104, 14}
  if warm then high, low = {255, 120, 40}, {200, 58, 18} end
  local function tone(py, body)
    local d = math.max(0, math.min(1, (py - top) / height))
    local c = {}
    for q = 1, 3 do c[q] = lerp(lerp(high[q], low[q], d) * body, 255, f) * .5 end   -- (128 is white)
    return {c[1], c[2], c[3], a}
  end
  local ROWS, bottom = 2, top + height
  for i = 0, SLICES - 1 do
    local a0, a1 = i / SLICES, (i + 1) / SLICES
    -- round glass: darker towards both sides, a highlight a third of the way across (worked out
    -- at each edge of the slice; the game blends between them)
    local function glass(x) return .62 + .38 * math.sin(math.pi * x) ^ .6 + math.exp(-((x - .3) / .12) ^ 2) * .45 end
    local g0, g1 = glass(a0), glass(a1)
    local xa, xb = left + width * a0, left + width * a1
    local sa, sb = surface(a0), surface(a1)
    for r = 0, ROWS - 1 do
      local ta, tb = lerp(sa, bottom, r / ROWS), lerp(sb, bottom, r / ROWS)
      local ba, bb = lerp(sa, bottom, (r + 1) / ROWS), lerp(sb, bottom, (r + 1) / ROWS)
      ops[#ops + 1] = {image = M.swatch, part = SWATCH, x = xa, y = math.min(ta, tb), w = xb - xa,
        h = math.max(ba, bb) - math.min(ta, tb), colours = {tone(ta, g0), tone(tb, g1), tone(ba, g0), tone(bb, g1)},
        points = {{xa, ta}, {xb, tb}, {xa, ba}, {xb, bb}}, tag = "bullet_time_juice"}
    end
    -- the meniscus: a thin pale line on the surface, soft below
    local m = math.min(.9 * width / 5, bottom - math.max(sa, sb))
    if m > 0 then
      local lip = {124, 92, 40, math.floor(a * .6)}          -- pale amber, on the swatch
      local under = {lip[1], lip[2], lip[3], 0}
      ops[#ops + 1] = {image = M.swatch, part = SWATCH, x = xa, y = math.min(sa, sb), w = xb - xa, h = m,
        colours = {lip, lip, under, under}, points = {{xa, sa}, {xb, sb}, {xa, sa + m}, {xb, sb + m}},
        tag = "bullet_time_meniscus"}
    end
  end
  if now then
    -- a few small bubbles rising through it
    for b = 1, 4 do
      local speed = .35 + .13 * b
      local rise = (t * speed + b * .37) % 1
      local by = top + height - rise * height * n
      local bx = left + width * (.25 + .5 * ((b * .61) % 1)) + math.sin(t * 3 + b) * width * .06
      local r = width * (.07 + .025 * (b % 2))
      if by > surface((bx - left) / width) + r then
        ops[#ops + 1] = {image = M.swatch, part = SWATCH, x = bx - r, y = by - r, w = 2 * r, h = 2 * r,
          colour = {128, 112, 70, math.floor(a * .45)}, tag = "bullet_time_bubble"}
      end
    end
  end
end

-- The horizontal layout: the same meter turned a quarter turn clockwise about (cx, cy), so it
-- fills from the left. Every piece is turned by its corners.
function M.rotate(ops, cx, cy)
  local function turn(px, py) return {cx - (py - cy), cy + (px - cx)} end
  for _, op in ipairs(ops) do
    if not op.text then
      local pts = op.points or {{op.x, op.y}, {op.x + op.w, op.y}, {op.x, op.y + op.h}, {op.x + op.w, op.y + op.h}}
      local out, x0, y0, x1, y1 = {}, math.huge, math.huge, -math.huge, -math.huge
      for i, q in ipairs(pts) do
        out[i] = turn(q[1], q[2])
        x0, y0 = math.min(x0, out[i][1]), math.min(y0, out[i][2])
        x1, y1 = math.max(x1, out[i][1]), math.max(y1, out[i][2])
      end
      op.points, op.x, op.y, op.w, op.h = out, x0, y0, math.max(x1 - x0, .01), math.max(y1 - y0, .01)
    end
  end
  return ops
end

-- Where it goes. It isn't part of any HUD: it's this mod's own piece, set beside whichever HUD
-- style is in use, in that HUD's own way, and each style keeps its own place for it (moved and
-- sized from Precise Aim's options, the meter showing live while you do):
--   E3 2005           a fourth gauge in the row after respect, gang and police, at the HUD's size
--   GTA x Saints Row  beside the respect bar at the map's right, as tall as the map
--   SR '22            down the left of its painted block, in its purple ink
--   the game's own, Default+   top right, by the respect bar, in the game's flat look
-- Lying on its side: under the E3 block, over the GTA x Saints Row map, under the respect bar.
M.HUD_NAMES = {stock = "the game's own HUD", dplus = "Default+", sr22 = "SR '22", gtax = "GTA x Saints Row", e3 = "E3 2005", gta6 = "GTA VI"}
function M.hud()
  local h=package.loaded.tribal_hud
  if require("gta6_hud").active() and h and h.enabled and h.enabled() then return "gta6" end
  local C = require("hud_settings")
  local ok, on = pcall(function() return require("hud_layout").enabled() end)
  if not (ok and on) and not C.preview then return "stock" end
  return ({"sr22", "dplus", "gtax", "e3", "gta6"})[C.preview or C.values.design] or "stock"
end
function M.anchor(hud, horizontal)
  if hud == "e3" then
    local hx, hy, k = E.geometry()
    if horizontal then return hx + 101 * k, hy + 152 * k, k end
    return hx + 225 * k, hy + 58 * k, k
  elseif hud == "gtax" or hud == "gta6" then
    local m = require("map_geometry").map()
    if horizontal then return m.x + m.w / 2, m.y - 20 * m.k, m.k end
    local s = m.h / 108 * .92
    local rx = m.x + m.w + (require("hud_settings").values.map_respect_gap or 24)
    return rx + 5 + 18 * s, m.y + m.h / 2, s
  end
  if hud == "sr22" then
    -- SR '22: down the left of its painted block, level with the respect emblem; lying down, over it
    local L = require("tribal_hud").LAYOUT
    if horizontal then return L.x + L.width / 2, L.y - 14, .72 end
    return L.x - 14, L.y + L.height / 2, L.height / 108 * .95
  end
  if horizontal then return 985, 113, .8 end
  return 1224, 113, 1
end
-- The art for each: E3 2005's chrome gauge; elsewhere a plain dark track with a black edge (the
-- GTA x Saints Row respect bar's) and the wrap in the darker tones of the HUD's own tribals.
M.STYLE = {e3 = "chrome", gtax = "track", gta6 = "track", sr22 = "paint", dplus = "native", stock = "native"}
-- GTA VI (2.6.136): the meter is the HUD's own focus bar (gta6_hud.lua), so gta_aim draws no gauge for
-- it; gta_aim sets M.live = function() return on, sm end so the HUD can read it.

-- Saved places: offsets from the anchor (HUD units) and a size (percent), per HUD and layout.
M.place = {}
local function place_file()
  local folder = (wml and wml.mod_folder) or "."
  return folder .. "/bullet_time_place.txt"
end
function M.load_places()
  M.place = {}
  local f = io.open(place_file(), "r")
  if not f then return end
  for line in f:lines() do
    local key, dx, dy, size = line:match("^%s*([%w_]+)%s*=%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)%s*,%s*([%d%.]+)")
    if key then M.place[key] = {dx = tonumber(dx), dy = tonumber(dy), size = tonumber(size)} end
  end
  f:close()
end
local function save_places()
  local lines = {}
  for key, p in pairs(M.place) do lines[#lines + 1] = string.format("%s=%g,%g,%g\n", key, p.dx, p.dy, p.size) end
  table.sort(lines)
  local f = io.open(place_file(), "w")
  if not f then return false end
  f:write(table.concat(lines)); f:close()
  return true
end
local function place_key(hud, horizontal) return hud .. (horizontal and "_h" or "_v") end
function M.placement(hud, horizontal)
  local p = M.place[place_key(hud, horizontal)] or {}
  return p.dx or 0, p.dy or 0, p.size or 100
end
function M.set_placement(hud, horizontal, field, value)
  local key = place_key(hud, horizontal)
  local p = M.place[key] or {dx = 0, dy = 0, size = 100}
  p[field] = value
  M.place[key] = p
  return save_places()
end
function M.reset_placement(hud, horizontal)
  M.place[place_key(hud, horizontal)] = nil
  return save_places()
end
pcall(M.load_places)
-- The meter's middle and scale for this HUD and layout, kept on the screen.
function M.where(horizontal, hud)
  hud = hud or M.hud()
  local x, y, k = M.anchor(hud, horizontal)
  local dx, dy, size = M.placement(hud, horizontal)
  k = k * size / 100
  x, y = x + dx, y + dy
  local hw, hh = (horizontal and 70 or 18) * k, (horizontal and 18 or 70) * k
  return math.max(hw, math.min(1280 - hw, x)), math.max(hh, math.min(720 - hh, y)), k, hud
end

-- The track look: a black edge round a dark empty channel, the way GTA x Saints Row draws respect.
-- The track's colours for each look: edge, its width, channel, how solid
M.TRACKS = {
  track = {edge = {0, 0, 0}, rim = 1.5, channel = {12, 8, 15}, solid = .86},           -- GTA x Saints Row's respect bar
  paint = {edge = {85, 51, 110}, rim = 2, channel = {42, 16, 64}, solid = .95},        -- SR '22's purple brush ink
  native = {edge = {150, 150, 158}, rim = 1, channel = {0, 0, 0}, solid = .6},         -- the game's own flat HUD
}
local function track(ops, left, top, width, height, k, alpha, style)
  local a = math.floor(255 * alpha + .5)
  local t = M.TRACKS[style] or M.TRACKS.track
  local function box(x, y, w, h, c, tag)
    ops[#ops + 1] = {image = M.swatch, part = SWATCH, x = x, y = y, w = w, h = h, colour = c, tag = tag}
  end
  local e, c = t.edge, t.channel
  box(left - t.rim * k, top - t.rim * k, width + 2 * t.rim * k, height + 2 * t.rim * k, {e[1], e[2], e[3], math.floor(a * t.solid)}, "bullet_time_track_edge")
  box(left, top, width, height, {c[1], c[2], c[3], math.floor(a * t.solid)}, "bullet_time_track")
end

-- horizontal: drawn lying on its side (M.rotate), (x, y) still its middle.
-- style: "chrome" (E3 2005's gauge) or "track"; by default the style of the HUD in use.
function M.meter(meter, alpha, active, blink, x, y, scale, time, horizontal, style)
  local ic=package.loaded.inner_menu
  if ic and ic.phoneVisible and ic.phoneVisible() then return {} end
  local ops = {}
  if M.hud()=="gta6" then return ops end
  style = style or M.STYLE[M.hud()] or "chrome"
  local cx, cy = x, y
  local turned = M.spin
  tone = style == "chrome" and 1 or (style == "paint" and .8 or .62)
  tint = style == "paint" and {1.2, .72, 1.5} or {1, 1, 1}
  helix(ops, x + .5 * scale, y - 54 * scale, y + 54 * scale, scale, alpha, false, turned)
  local glint = active and (.07 + .30 * (1 - blink)) or 0
  if style == "chrome" then
    -- the gauge's chrome and notches, empty; the juice goes in over it, then the notches again
    E.bar(ops, x - scale, y - 54 * scale, scale, 0, {239, 137, 32}, alpha, "e3_bullet_time")
    -- (the gauge's drop shadow showed as a black box under the bottom notch: not wanted here)
    for i = #ops, 1, -1 do if ops[i].tag == "e3_bullet_time_shadow" then table.remove(ops, i) end end
  else
    track(ops, x - scale, y - 54 * scale, 5 * scale, 108 * scale, scale, alpha, style)
  end
  juice(ops, x - scale, y - 54 * scale, 5 * scale, 108 * scale, meter, alpha, active and time or nil, glint,
    blink and blink < 1)
  local grey = style == "chrome" and {88, 90, 95} or {30, 30, 34}
  local function notch(i)
    ops[#ops + 1] = {image = M.swatch, part = SWATCH, x = x - 5 * scale, y = y - 54 * scale + i * 54 * scale,
      w = 11 * scale, h = scale, colour = {grey[1], grey[2], grey[3], math.floor(255 * alpha + .5)}, tag = "e3_bullet_time_notch"}
  end
  if style == "chrome" then notch(1) end                -- the middle one, under the wrap
  helix(ops, x + .5 * scale, y - 54 * scale, y + 54 * scale, scale, alpha, true, turned)
  notch(0); notch(2)                                    -- the caps, over the wrap's ends
  tone, tint = 1, {1, 1, 1}
  if horizontal then M.rotate(ops, cx + .5 * scale, cy) end
  return ops
end

return M
