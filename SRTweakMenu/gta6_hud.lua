-- GTA VI HUD (HUD style 5). Built on the GTA x Saints Row radar (map_hybrid.lua): the native map, its
-- blips, routes and the custom-map fixes are untouched; this draws what goes round it.
--   top left     GTA VI's stacked bars: health (Saints red), stamina (Saints gold) and focus (Bullet Time's
--                meter, deep orange; only while Bullet Time is on), no icons, a notch at half of the bar,
--                framed by the game's own tribal pieces (the SR '22 HUD's
--                hud_act_ornate_*). Health and stamina bars grow as the game raises their maximum. Shown
--                always, or SR '22's way (in combat, hurt, sprinting, low: g6_bars).
--   lower left   a 2006 GPS unit round the map: matte black body with a sunk screen, speaker grille, power
--                key and light, the ILLWIRELESS logo cut from the game's phone sprite, a soft drop shadow,
--                the radar's tribal art round it, and the respect meter as a lit glass tube in its right
--                edge. Inside the screen at the lower left, a black plate for heat: police stars on one
--                left, the active gang's icons mirrored at the right, each side widening one icon per level.
--   top right    map_upper's cash, ammo and weapon (no heat rows: the heat is in the GPS).
-- The GPS is drawn in map_hybrid's layout units (B.layout, a 260 x 158 map) and scaled with it; the bars
-- are in screen units (1280 x 720).
local C = require("hud_settings")
local M = {}

M.SIDE, M.TOP, M.RIGHT, M.BOTTOM = 10, 10, 20, 20   -- bezel widths round the screen (right holds respect)
M.ROW, M.GAP, M.BAR_W = 10, 8, 236                  -- bar height, gap between rows, longest bar
-- Colours are the engine's half scale (128 = full): Saints red, Saints gold, Bullet Time's deep orange.
M.COLOURS = {health = {112, 18, 22}, sprint = {126, 92, 18}, focus = {122, 46, 6}}
M.LOGO = {104, 332, 103, 16}                        -- ILLWIRELESS on phone_base (hud_sheet_08)
M.HEAT_ICONS = {[0] = "notoriety_cross", [1] = "notoriety_crown", [2] = "notoriety_rim", [3] = "hud_health_ico_saints", [4] = "notoriety_star"}
M.HEAT_RGB = {[0] = {120, 26, 22}, [1] = {128, 100, 18}, [2] = {34, 76, 128}, [3] = {92, 36, 124}, [4] = {28, 70, 128}}
-- The Saints' own pictures (2.6.144), baked into the carfx font (tools/build_carfx_font.py): J the Saints
-- notoriety icon (a silver fleur-de-lis drawn like the gangs' cross, crown and rim), I the chrome fleur for
-- respect. Without that font (mod.ini car_theft_pictures off) the HUD's own pictures stand in.
M.SAINTS_GLYPH, M.CHROME_GLYPH = "J", "I"
-- How far the game raises each maximum, as a multiple of where it starts: stamina 10 s of sprint plus
-- 10 for each of the three tagging rewards (unlockables.xtbl, metered_sprint.xtbl); health has no table
-- (story rewards), so its top is a guess, widened whenever the game goes past it. Logged to check.
M.SPRINT_GROWTH, M.HEALTH_GROWTH = 4, 2
M.persist = true

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function ease(t) t = clamp(t, 0, 1); return t * t * (3 - 2 * t) end
function M.has_glyphs()
  local UI = package.loaded.gameui
  return type(UI) == "table" and rawget(UI, "carfx") ~= nil and rawget(UI, "carfx") ~= false
end
-- One of those pictures as a text op (size = its height in the units of the ops; c in the HUD's half scale).
function M.glyph(ops, letter, x, y, size, c, tag)
  local function byte(v) return math.floor(clamp(v, 0, 255) + .5) end
  ops[#ops + 1] = {text = letter, font = "carfx", size = size / 124, x = x, y = y,
    colour = {byte(c[1] * 2), byte(c[2] * 2), byte(c[3] * 2), byte(c[4] or 255)}, tag = tag}
  return ops[#ops]
end

function M.active() return (C.preview or C.values.design) == 5 end

-- Bullet Time's meter, published by gta_aim (bullet_time.live); nil while Bullet Time is off, so the
-- focus row is simply not there for players who don't use it.
function M.focus()
  local ok, BT = pcall(require, "bullet_time")
  if not ok or type(BT) ~= "table" or type(BT.live) ~= "function" then return nil end
  local ok2, on, sm = pcall(BT.live)
  if not ok2 or not on or type(sm) ~= "table" then return nil end
  return sm
end

-- ------------------------------------------------------------------ how long each bar is
-- The bar's length is its share of the most the game can give: half the full length at the starting
-- maximum, all of it fully raised. The starting maximum is the lowest seen, kept in gta6_hud.txt.
M.base = nil
local function store()
  if not M.persist or not wml or not wml.mod_folder then return end
  local f = io.open(wml.mod_folder .. "/gta6_hud.txt", "wb")
  if not f then return end
  f:write(string.format("health_base=%.3f\nsprint_base=%.3f\n", M.base.health or 0, M.base.sprint or 0)); f:close()
end
local function load()
  M.base = {}
  if not M.persist or not wml or not wml.mod_folder then return end
  local f = io.open(wml.mod_folder .. "/gta6_hud.txt", "rb")
  if not f then return end
  for k, v in f:read("*a"):gmatch("(%w+)_base=([%d%.]+)") do
    local n = tonumber(v); if n and n > 0 then M.base[k] = n end
  end
  f:close()
end
function M.length(kind, max)
  if not max or max ~= max or max <= 0 or max > 1e7 then return 1 end
  if not M.base then load() end
  local base = M.base[kind]
  if not base or max < base - 1e-3 then
    M.base[kind] = max; base = max; store()
    if wml and wml.log then wml.log(string.format("GTA VI HUD: %s starts at %.2f", kind, max)) end
  end
  local top = base * (kind == "sprint" and M.SPRINT_GROWTH or M.HEALTH_GROWTH)
  if max > top then top = max end
  if top <= base then return .5 end
  return .5 + .5 * clamp((max - base) / (top - base), 0, 1)
end
local function maxima(s)
  local G = package.loaded.game
  if not G or not G.P or not s.player or not wml then return nil, nil end
  local hmax, smax
  pcall(function()
    local v = wml.read_u32(s.player + G.P.HEALTH_MAX)
    if v and v > 0 and v < 1e7 then hmax = v end
    -- Reward multiplier only. Carry weight changes the timer every update.
    local f=wml.read_f32(0x8309ABE0)
    if f>=1 and f<=4 then smax=f end
  end)
  return hmax, smax
end

-- Per frame: the health the bar shows. A drop shows at once (a lighter chip drains after it, GTA
-- style); a jump up - food, mostly - fills in smoothly to where it brings you and glows while it does
-- and a moment after; the game's own slow refill is followed as it comes.
M.RISE_RATE, M.JUMP, M.CHIP_WAIT, M.CHIP_RATE, M.CHIP_LAG = .32, .02, .2, 11, .06
function M.sample(s, now)
  local h = clamp(s.health or 0, 0, 1)
  local v = M.v
  if not v or v.player ~= s.player or v.handle ~= s.handle or now < (v.clock or 0) or now - (v.clock or 0) > 1 then
    v = {player = s.player, handle = s.handle, shown = h, chip = h, clock = now, alpha = 1}
    M.v = v
  end
  local dt = clamp(now - v.clock, 0, .1); v.clock = now
  if h < v.shown - .0005 then
    -- a hit after a quiet spell holds its chip a moment; steady damage (burning) gets no hold
    if now - (v.hit_at or -10) > .4 then v.chip_hold = now + M.CHIP_WAIT end
    v.chip=math.max(v.chip,v.shown); v.hit_at=now
    v.shown, v.rising = h, false
  elseif v.rising or h > v.shown + M.JUMP then
    v.rising = true
    v.shown = math.min(h, v.shown + dt * M.RISE_RATE * (.35 + .65 * ease((h - v.shown) / .15 + .2)))
    v.glow_until = now + .9
    if v.shown >= h - .0005 then v.shown, v.rising = h, false end
  else
    v.shown = h
  end
  -- The chip catches up fast: right behind the bar while damage keeps coming (fire), never more than
  -- M.CHIP_LAG behind it, and gone a fraction of a second after the damage stops.
  if v.chip>v.shown and now>=(v.chip_hold or 0) then
    local steady=now-(v.hit_at or -10)<.3 and now-(v.chip_hold or -10)>.3
    v.chip=v.shown+(v.chip-v.shown)*math.exp(-dt*(steady and M.CHIP_RATE*1.6 or M.CHIP_RATE))
    if v.chip-v.shown<.001 then v.chip=v.shown end
  end
  if v.chip>v.shown+M.CHIP_LAG and now-(v.hit_at or -10)<.3 and now>=(v.chip_hold or 0) then v.chip=v.shown+M.CHIP_LAG end
  if v.chip < v.shown then v.chip = v.shown end
  s.g6_health, s.g6_chip = v.shown, v.chip
  local left = (v.glow_until or 0) - now
  s.g6_heal = v.rising and 1 or clamp(left / .9, 0, 1)
  local stamina=clamp(s.sprint or 1,0,1)
  v.energy=v.energy and v.energy+(stamina-v.energy)*(1-math.exp(-dt*19)) or stamina
  s.g6_energy=v.energy
  s.g6_focus = M.focus()
  if s.reference and not s.g6_focus then s.g6_focus = {meter = .7, alpha = 1, active = false, blink = 1} end
  local hmax, smax = maxima(s)
  -- a raised maximum grows the bar over half a second (the notch slides along with it)
  local hl, sl = M.length("health", hmax), (.5+((smax or v.reward or 1)-1)/6)
  v.reward=smax or v.reward
  local step = dt * 2
  v.hlen = v.hlen and (hl > v.hlen and math.min(hl, v.hlen + step) or math.max(hl, v.hlen - step)) or hl
  v.slen = v.slen and (sl > v.slen and math.min(sl, v.slen + step) or math.max(sl, v.slen - step)) or sl
  s.g6_health_len, s.g6_sprint_len = v.hlen, v.slen
  -- Bars: always, or SR '22's way. tribal_hud worked out s.visibility (armed, hurt, sprinting, low,
  -- just after a hit or a respect gain) before the radar HUD sets it to 1; food and Bullet Time count too.
  local mode = C.values.g6_bars or 2
  local want = 1
  if mode == 2 and not s.reference then
    local pose=require('map_upper').pose
    local shown=pose and pose.owner==s.player and (pose.alpha or 0)>.01 and C.values.g6_weapon~=false
    local activity=package.loaded.tribal_hud and package.loaded.tribal_hud.activity
    local combat=activity and activity.player==s.player and now<activity.until_time
    local active=combat or (s.armed and (not pose or C.values.g6_weapon==false)) or shown or s.attacking or s.sprinting or s.exhausted or (s.g6_focus and s.g6_focus.active)
    if active or s.mission then v.quiet=now+10 end
    want=(now<math.max(v.quiet or -1,(v.hit_at or -11)+10)) and 1 or 0
    if s.armed==nil then want=s.visibility or 1 end
    if s.g6_heal > 0 or (s.g6_focus and s.g6_focus.active) or (v.chip > v.shown + .002) then want = 1 end
  end
  if want >= v.alpha then v.alpha = math.min(want, v.alpha + dt * 4) else v.alpha = math.max(want, v.alpha - dt * 4) end
  s.g6_bars_alpha = v.alpha
  local n=tonumber(s.respect_text)
  if n then
    local free=not require("loadout_probe").mission_flags() and not require("game").screen_up() and not require("game").in_cutscene()
    if not v.reminder then v.reminder=math.random(1200,1800) end
    if free then v.reminder=v.reminder-dt end
    if n~=v.level or (free and (v.reminder<=0 or now<(M.corona or 0))) then
      v.numberUntil=now+4
      if v.reminder<=0 then v.reminder=math.random(1200,1800) end
    end
    v.level=n
    s.g6_number=ease(((v.numberUntil or 0)-now)/.55)
  end
  local ok, E = pcall(require, "e3_hud")
  if ok and E.sample then pcall(E.sample, s, now) end
  M.heat_step(s, now)
  -- the distance along the GPS route, worked out five times a second
  local first=wml.read_u32(M.ROUTE_FIRST)
  local gx,gz=wml.read_f32(M.ROUTE_TARGET),wml.read_f32(M.ROUTE_TARGET+8)
  if first==0 or (s.x and s.z and (gx-s.x)^2+(gz-s.z)^2<6.25) then
    v.route,v.route_at=nil,nil
    M.goal_cache=nil
  elseif not v.route_at or now - v.route_at > .2 or now < v.route_at or gx~=v.gx or gz~=v.gz then
    v.gx,v.gz=gx,gz
    v.route_at = now
    local okr, m = pcall(M.route_metres, s)
    v.route = okr and m or nil
    if not v.route and s.x and s.z and wml.read_u32(M.ROUTE_HEAD)~=0 then
      local dx=wml.read_f32(M.ROUTE_TARGET)-s.x
      local dz=wml.read_f32(M.ROUTE_TARGET+8)-s.z
      local distance=math.sqrt(dx*dx+dz*dz)
      if distance<100000 then v.route=distance end
    end
  end
  s.g6_route = s.reference and (s.g6_route or 1234) or v.route
end

-- ------------------------------------------------------------------ the heat plates' comings and goings
-- Per side (police, gang): when its heat starts, the plate slides in from off the screen's edge (police
-- from the left, the gang from the right), flashes white and then shows its icons; when the heat is gone
-- (it ran out, or Forgive and Forget) it turns 90% black and slides back out the way it came.
M.HEAT_IN, M.HEAT_FLASH, M.HEAT_BLACK, M.HEAT_HOLD, M.HEAT_OUT = .4, .35, .25, .15, .45
function M.heat_step(s, now)
  local levels, visual = s.e3_levels or {}, s.e3_visual or s.e3_levels or {}
  M.hs = M.hs or {police = {phase = "off"}, gang = {phase = "off"}}
  local out = {}
  for _, side in ipairs({"police", "gang"}) do
    local h = M.hs[side]
    local slot = side == "police" and 4 or s.e3_gang
    local present = slot ~= nil and (levels[slot] or 0) > 0
    if present then h.slot = slot; h.v = math.max(1, clamp(visual[slot] or 0, 0, 5), h.phase == "on" and 0 or (levels[slot] or 0)) end
    if now < (h.t0 or 0) then h.t0 = now end
    local age = now - (h.t0 or now)
    if h.phase == "off" or h.phase == "black" or h.phase == "out" then
      if present then h.phase, h.t0, age = "in", now, 0 end
    elseif not present then h.phase, h.t0, age = "black", now, 0 end
    -- (each step starts when the one before ended, not on the frame that noticed)
    local function after(next_phase, dur) h.phase, h.t0 = next_phase, h.t0 + dur; age = now - h.t0 end
    if h.phase == "in" and age >= M.HEAT_IN then after("flash", M.HEAT_IN) end
    if h.phase == "flash" and age >= M.HEAT_FLASH then after("on", M.HEAT_FLASH) end
    if h.phase == "black" and age >= M.HEAT_BLACK + M.HEAT_HOLD then after("out", M.HEAT_BLACK + M.HEAT_HOLD) end
    if h.phase == "out" and age >= M.HEAT_OUT then h.phase = "off" end
    if h.phase ~= "off" and h.slot then
      local d = {slot = h.slot, v = h.v or 1, slide = 0, white = 0, black = 0, icons = 1}
      if h.phase == "in" then
        local u = clamp(age / M.HEAT_IN, 0, 1); d.slide = (1 - u) ^ 3; d.icons = 0
      elseif h.phase == "flash" then
        local u = clamp(age / M.HEAT_FLASH, 0, 1); d.white = u < .3 and u / .3 or 1 - (u - .3) / .7; d.icons = u
      elseif h.phase == "black" then
        d.black = clamp(age / M.HEAT_BLACK, 0, 1)
      elseif h.phase == "out" then
        local u = clamp(age / M.HEAT_OUT, 0, 1); d.black = 1; d.slide = u * u * u
      end
      out[side] = d
    end
  end
  s.g6_heat = out
end

-- ------------------------------------------------------------------ distance along the GPS route
-- The game's route is a ring of road pieces from *0x82FFE744 (piece +0 next, until it comes back to
-- *0x83005148; piece +12 its road; road +60 point count (short), +84 points of 12 bytes, x at +0, z at +8),
-- read the way the route draw (0x822A9E10) walks it. The pieces are put end to end, each turned to carry on
-- from the last; the distance is from where the player is on it to where the waypoint is (0x839E125C),
-- plus the waypoint's own step off the road. World units are taken as metres.
M.ROUTE_FIRST, M.ROUTE_HEAD, M.ROUTE_TARGET = 0x82FFE744, 0x83005148, 0x839E125C
function M.route_metres(s)
  local G = package.loaded.game
  if not wml or not G or not G.pointer_ok then return nil end
  local ru, rf = wml.read_u32, wml.read_f32
  local first, head = ru(M.ROUTE_FIRST), ru(M.ROUTE_HEAD)
  if first == 0 or head == 0 or not G.pointer_ok(first) or not G.pointer_ok(head) then return nil end
  local roads, seg, n = {}, first, 0
  repeat
    local road = ru(seg + 12)
    if G.pointer_ok(road) then
      local cnt = wml.read_u16(road + 60)
      if cnt >= 0x8000 then cnt = 0 end
      local arr = ru(road + 84)
      if cnt > 0 and cnt <= 512 and G.pointer_ok(arr) then
        local list = {}
        for i = 0, cnt - 1 do list[#list + 1] = {rf(arr + i * 12), rf(arr + i * 12 + 8)} end
        roads[#roads + 1] = list
      end
    end
    seg = ru(seg); n = n + 1
  until seg == 0 or seg == head or seg == first or n > 600 or not G.pointer_ok(seg)
  if #roads == 0 then return nil end
  local function d2(a, b) return (a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 end
  local function reverse(t) local r = {}; for i = #t, 1, -1 do r[#r + 1] = t[i] end; return r end
  -- turn each road to carry on from the one before (the first by the second's nearer end)
  if #roads > 1 then
    local a, b = roads[1], roads[2]
    local near_first = math.min(d2(a[1], b[1]), d2(a[1], b[#b]))
    local near_last = math.min(d2(a[#a], b[1]), d2(a[#a], b[#b]))
    if near_first < near_last then roads[1] = reverse(a) end
  end
  local path = {}
  for i, r in ipairs(roads) do
    if i > 1 and #path > 0 and d2(path[#path], r[#r]) < d2(path[#path], r[1]) then r = reverse(r) end
    for _, p in ipairs(r) do path[#path + 1] = p end
  end
  -- where a point falls on the path: (distance along it, its step off it)
  local function place(q)
    local best, along, run, off = math.huge, 0, 0, 0
    for i = 1, #path - 1 do
      local a, b = path[i], path[i + 1]
      local dx, dz = b[1] - a[1], b[2] - a[2]
      local len2 = dx * dx + dz * dz
      local t = len2 > 0 and clamp(((q[1] - a[1]) * dx + (q[2] - a[2]) * dz) / len2, 0, 1) or 0
      local px, pz = a[1] + dx * t, a[2] + dz * t
      local dd = (q[1] - px) ^ 2 + (q[2] - pz) ^ 2
      local len = math.sqrt(len2)
      if dd < best then best, along, off = dd, run + len * t, math.sqrt(dd) end
      run = run + len
    end
    return along, off
  end
  local pp = ru(G.PLAYER or 0x8309ABEC)
  if not G.pointer_ok(pp) then return nil end
  local me = {rf(pp + 20), rf(pp + 28)}
  local goal = {rf(M.ROUTE_TARGET), rf(M.ROUTE_TARGET + 8)}
  for _, v in ipairs({me[1], me[2], goal[1], goal[2]}) do if v ~= v or math.abs(v) > 1e6 then return nil end end
  if #path < 2 then return math.sqrt(d2(me, goal)) end
  local a = place(me)
  local b, off = place(goal)
  return math.max(0, b - a) + off
end
-- 1.0 MI and up in tenths of a mile, under a mile in feet (to the nearest 10)
function M.distance_text(m)
  if not m or m < 5 then return nil end           -- (there: no "0 FT")
  local miles = m / 1609.344
  if miles >= 1 then return string.format("%.1f MI", math.floor(miles * 10 + .5) / 10) end
  return string.format("%d FT", math.max(0, math.floor(m * 3.28084 / 10 + .5) * 10))
end

-- ------------------------------------------------------------------ drawing helpers
local function painter(ops, a)
  local P = {ops = ops}
  -- vertex colours go to the game as whole bytes
  local function byte(v) return math.floor(clamp(v, 0, 255) + .5) end
  local function col(c, k) return {byte(c[1]), byte(c[2]), byte(c[3]), byte((c[4] or 255) * a * (k or 1))} end
  P.col = col
  function P.rect(x, y, w, h, c, tag)
    if w <= 0 or h <= 0 then return end
    local op = {image = "px_swatch_color", part = {10, 8, 26, 14}, x = x, y = y, w = w, h = h, colour = col(c), tag = tag}
    ops[#ops + 1] = op; return op
  end
  function P.vgrad(x, y, w, h, top, bottom, tag)
    local op = P.rect(x, y, w, h, top, tag)
    if op then op.colours = {col(top), col(top), col(bottom), col(bottom)} end
    return op
  end
  function P.hgrad(x, y, w, h, left, right, tag)
    local op = P.rect(x, y, w, h, left, tag)
    if op then op.colours = {col(left), col(right), col(left), col(right)} end
    return op
  end
  -- Four corners (top left, top right, bottom left, bottom right) from the plain swatch.
  function P.quad(p1, p2, p3, p4, top, bottom, tag)
    bottom = bottom or top
    local x = math.min(p1[1], p3[1])
    ops[#ops + 1] = {image = "px_swatch_color", part = {10, 8, 26, 14}, x = x, y = p1[2],
      w = math.max(p2[1], p4[1]) - x, h = p3[2] - p1[2],
      points = {{p1[1], p1[2]}, {p2[1], p2[2]}, {p3[1], p3[2]}, {p4[1], p4[2]}},
      colours = {col(top), col(top), col(bottom), col(bottom)}, tag = tag}
  end
  -- A rounded box with a rectangular hole (hx0, hy0, hx1, hy1) left open: the radar is drawn by the
  -- game under the HUD, so nothing of the unit may cover the screen. Without a hole, a filled box.
  function P.ring(x0, y0, x1, y1, rad, hole, top, bottom, tag)
    bottom = bottom or top
    local h = y1 - y0
    local function at(y)
      local t = clamp((y - y0) / h, 0, 1)
      return {top[1] + (bottom[1] - top[1]) * t, top[2] + (bottom[2] - top[2]) * t, top[3] + (bottom[3] - top[3]) * t,
              (top[4] or 255) + ((bottom[4] or 255) - (top[4] or 255)) * t}
    end
    local cuts = {y0, y1}
    if hole then cuts[3] = hole[2]; cuts[4] = hole[4] end
    local steps = math.min(3, math.max(1, math.floor(rad + .5)))
    for i = 1, steps - 1 do cuts[#cuts + 1] = y0 + i * rad / steps; cuts[#cuts + 1] = y1 - i * rad / steps end
    table.sort(cuts)
    for i = 1, #cuts - 1 do
      local ya, yb = cuts[i], cuts[i + 1]
      if yb - ya > .01 and ya >= y0 and yb <= y1 then
        local mid = (ya + yb) / 2
        local dy = math.max(0, math.max(y0 + rad - mid, mid - (y1 - rad)))
        local inset = rad - math.sqrt(math.max(0, rad * rad - dy * dy))
        local ca, cb = at(ya), at(yb)
        if hole and ya >= hole[2] - .01 and yb <= hole[4] + .01 then
          P.vgrad(x0 + inset, ya, hole[1] - x0 - inset, yb - ya, ca, cb, tag)
          P.vgrad(hole[3], ya, x1 - inset - hole[3], yb - ya, ca, cb, tag)
        else
          P.vgrad(x0 + inset, ya, x1 - x0 - 2 * inset, yb - ya, ca, cb, tag)
        end
      end
    end
  end
  -- A filled triangle from the plain swatch (corners 1, 2 and 3; the fourth repeats the third).
  function P.tri(p1, p2, p3, c, tag)
    ops[#ops + 1] = {image = "px_swatch_color", part = {10, 8, 26, 14}, x = p1[1], y = p1[2], w = 1, h = 1,
      points = {{p1[1], p1[2]}, {p2[1], p2[2]}, {p3[1], p3[2]}, {p3[1], p3[2]}}, colour = col(c), tag = tag}
  end
  function P.image(name, x, y, w, h, c, tag, part)
    local op = {image = name, x = x, y = y, w = w, h = h, colour = col(c), tag = tag, part = part}
    ops[#ops + 1] = op; return op
  end
  return P
end
M.painter = painter

-- ------------------------------------------------------------------ one stacked bar
-- fill 0..1 of this bar; extra.length: the bar's share of M.BAR_W (it grows with the maximum);
-- extra.chip: the lighter part drained after a hit; extra.heal: food glow 0..1;
-- extra.glow: H.glow's low / recovering flash ({opacity, pulse}) or nil.
function M.bar(P, x, y, kind, fill, s, extra)
  extra = extra or {}
  local rgb = M.COLOURS[kind]
  local glow = extra.glow
  local hot = glow and clamp(glow.pulse or 0, 0, 1) or 0
  local bx, bh = x, M.ROW                             -- no icons: the colours say which bar is which
  local bw = M.BAR_W * clamp(extra.length or 1, .2, 1)
  fill = clamp(fill or 0, 0, 1)
  -- soft shadow, black stroke, the empty channel
  P.rect(bx - 1, y + bh + 1, bw + 2, 1.5, {0, 0, 0, 60}, "g6_" .. kind .. "_shadow")
  P.rect(bx - 1, y - 1, bw + 2, bh + 2, {0, 0, 0, 225}, "g6_" .. kind .. "_stroke")
  P.vgrad(bx, y, bw, bh, {rgb[1] * .16, rgb[2] * .16, rgb[3] * .16, 225}, {rgb[1] * .07, rgb[2] * .07, rgb[3] * .07, 235}, "g6_" .. kind .. "_empty")
  -- the chip a hit leaves, draining
  local chip = clamp(extra.chip or fill, 0, 1)
  if chip > fill then
    P.vgrad(bx + bw * fill, y, bw * (chip - fill), bh, {118, 112, 110, 200}, {80, 76, 74, 200}, "g6_" .. kind .. "_chip")
  end
  if fill > 0 then
    local k = 1 + .45 * hot + .35 * (extra.heal or 0)
    local function shade(m) return {math.min(128, rgb[1] * m * k), math.min(128, rgb[2] * m * k), math.min(128, rgb[3] * m * k), 255} end
    local fw = bw * fill
    P.vgrad(bx, y, fw, bh * .5, shade(1.25), shade(1), "g6_" .. kind .. "_fill")
    P.vgrad(bx, y + bh * .5, fw, bh * .5, shade(.88), shade(.62), "g6_" .. kind .. "_fill")
    -- the gloss: a glassy band over the top half, a fine specular line, a darker lip underneath
    P.vgrad(bx, y, fw, bh * .46, {128, 128, 128, 105}, {128, 128, 128, 14}, "g6_" .. kind .. "_gloss")
    P.rect(bx + 1, y + .8, math.max(0, fw - 2), .7, {128, 128, 128, 150}, "g6_" .. kind .. "_spec")
    P.rect(bx, y + bh - 1, fw, 1, {0, 0, 0, 70}, "g6_" .. kind .. "_lip")
    P.hgrad(bx + fw - math.min(fw, 6), y, math.min(fw, 6), bh, {128, 128, 128, 0}, {128, 128, 128, 60 + 60 * hot}, "g6_" .. kind .. "_tip")
  end
  -- the chrome notch at half: a dark cut with a bar of bright chrome in it (2.6.145, user: a little wider and
  -- chrome, not grey - painter colours over 128 brighten the white, so the bands run up to 2x)
  local nx=bx+bw/2
  P.rect(nx-1.5,y,3,bh,{6,7,10,215},"g6_notch_edge")
  P.vgrad(nx-1,y,2,bh*.42,{255,255,255,255},{170,176,190,255},"g6_"..kind.."_notch")
  P.vgrad(nx-1,y+bh*.42,2,bh*.16,{96,100,112,255},{150,156,170,255},"g6_notch_base")
  P.vgrad(nx-1,y+bh*.58,2,bh*.42,{200,206,220,255},{110,116,130,255},"g6_notch_base")
  P.rect(nx-.25,y+.4,.5,bh-.8,{255,255,255,120},"g6_notch_shine")
  -- low / recovering: feathered halo round the whole bar in its colour, pulsing with the warning
  if glow and (glow.opacity or 0) > .1 then
    local o = clamp(glow.opacity / 255, 0, 1)
    for i = 2, 1, -1 do
      local v = o * (1 - i / 6) * 70
      P.rect(bx - i, y - i, bw + 2 * i, 1, {rgb[1], rgb[2], rgb[3], v}, "g6_" .. kind .. "_glow")
      P.rect(bx - i, y + bh + i - 1, bw + 2 * i, 1, {rgb[1], rgb[2], rgb[3], v}, "g6_" .. kind .. "_glow")
      P.rect(bx - i, y - i + 1, 1, bh + 2 * i - 2, {rgb[1], rgb[2], rgb[3], v}, "g6_" .. kind .. "_glow")
      P.rect(bx + bw + i - 1, y - i + 1, 1, bh + 2 * i - 2, {rgb[1], rgb[2], rgb[3], v}, "g6_" .. kind .. "_glow")
    end
    P.rect(bx, y, bw * fill, bh, {128, 128, 128, 70 * hot}, "g6_" .. kind .. "_flash")
  end
  -- food: a soft warm wash over the fill and a light breathing halo while health fills back in
  local heal = extra.heal or 0
  if heal > .01 then
    local v = heal * (.7 + .3 * math.sin((s.time or 0) * 6))
    P.rect(bx, y, bw * fill, bh, {128, 110, 104, 46 * v}, "g6_heal_wash")
    for i = 3, 1, -1 do
      P.rect(bx - i, y - i, bw * fill + 2 * i, bh + 2 * i, {128, 70, 70, v * (1 - i / 4) * 55}, "g6_heal_glow")
    end
    P.rect(bx + bw * fill - 1.5, y - 1, 3, bh + 2, {128, 128, 120, 150 * v}, "g6_heal_edge")
  end
  return bx + bw
end

-- ------------------------------------------------------------------ top left: the bars
-- Built on its own (B.build only scales the GPS): returns screen-unit ops.
function M.bars(s, H)
  local ops = {}
  local a = (s.alpha or 1) * (s.g6_bars_alpha or 1)
  if a <= .002 or (s.health or 0) <= 0 then return ops end
  local P = painter(ops, a)
  local c = C.values
  local span=M.BAR_W*math.max(s.g6_health_len or 1,s.g6_sprint_len or 1)
  local x, y, fit = M.bars_origin(s.g6_focus and 3 or 2,s.mission,span)
  local rows = {"health", "sprint"}
  local focus = s.g6_focus
  if focus then rows[3] = "focus" end
  local bx = x
  local bottom = y + #rows * (M.ROW + M.GAP) - M.GAP
  -- (2.6.144, user's layout: one see-through box round the bars, no wider than the longest bar, with the tribal
  -- along its top, bottom and both sides)
  P.rect(x-3,y-3,span+6,bottom-y+6,{0,0,0,110},"g6_bars_wash")
  local yy = y
  for _, kind in ipairs(rows) do
    if kind == "health" then
      M.bar(P, x, yy, kind, s.g6_health or s.health or 1, s,
        {chip = s.g6_chip, heal = s.g6_heal, length = s.g6_health_len, glow = H and H.glow and H.glow(s, "health") or nil})
    elseif kind == "sprint" then
      M.bar(P, x, yy, kind, s.g6_energy or s.sprint or 1, s, {length = s.g6_sprint_len, glow = H and H.glow and H.glow(s, "sprint") or nil})
    else
      local glow
      local t = s.time or 0
      if focus.active then glow = {opacity = 120 + 60 * math.sin(t * 7), pulse = .5 + .5 * math.sin(t * 7)} end
      if focus.blink and focus.blink < 1 then glow = {opacity = 160 * (1 - focus.blink), pulse = 1 - focus.blink} end
      M.bar(P, x, yy, kind, focus.meter or 0, s, {glow = glow, length = s.g6_sprint_len})
    end
    yy = yy + M.ROW + M.GAP
  end
  M.box_ink(P, x - 3, y - 3, x + span + 3, bottom + 3)
  local scale=(c.g6_bar_size or 100)/100*fit
  for _,op in ipairs(ops) do
    op.x=x+(op.x-x)*scale;op.y=y+(op.y-y)*scale
    op.w=op.w*scale;op.h=op.h*scale
    for _,pt in ipairs(op.points or {}) do pt[1]=x+(pt[1]-x)*scale;pt[2]=y+(pt[2]-y)*scale end
  end
  return ops
end

-- ------------------------------------------------------------------ the heat plate inside the screen
-- Police from the screen's lower left corner, the active gang mirrored from its lower right, so the two
-- face each other with the map between them. Each side is a black slanted plate that widens one icon per
-- level (room for five), easing with E3 2005's smoothed levels, and fades when it empties.
-- (2.6.144: flush with the screen's bottom and sides, as if part of the screen; HEAT_INSET 0)
M.HEAT_H, M.HEAT_ICON, M.HEAT_STEP, M.HEAT_INSET = 15, 11, 13, 0
function M.heatRaw(P, L, s)
  local plates = s.g6_heat
  if not plates then
    -- (no animation state: drawn as they stand, from E3 2005's fields)
    local levels, visual, vis = s.e3_levels or {}, s.e3_visual or s.e3_levels or {}, s.e3_visibility or {}
    plates = {}
    local function static(side, slot)
      if not slot then return end
      local v = clamp(visual[slot] or 0, 0, 5)
      local show = vis[slot] or ((levels[slot] or 0) > 0 and 1 or 0)
      if show > .001 and v > .001 then plates[side] = {slot = slot, v = v, slide = 0, white = 0, black = 0, icons = show, alpha = show} end
    end
    static("police", 4); static("gang", s.e3_gang)
  end
  local bottom = L.y + L.h - M.HEAT_INSET
  local top = bottom - M.HEAT_H
  local sk = 4                                       -- the slant, leaning in towards the map's middle
  local lo, hi = L.x, L.x + L.w                      -- nothing is drawn past the screen's sides
  local function side(d, right)
    local slot, v = d.slot, clamp(d.v or 1, 0, 5)
    local w = 9 + v * M.HEAT_STEP
    local rgb = M.HEAT_RGB[slot]
    local alpha = d.alpha or 1
    -- slid out: the whole plate (and its slant) is past the screen's edge
    local shift = (d.slide or 0) * (w + sk + M.HEAT_INSET + 3)
    local edge = right and (L.x + L.w - M.HEAT_INSET + shift) or (L.x + M.HEAT_INSET - shift)
    local function X(u) return clamp(right and edge - u or edge + u, lo, hi) end
    local white, black = d.white or 0, d.black or 0
    local function tone(c)
      local r, g, b = c[1], c[2], c[3]
      r, g, b = r + (128 - r) * white, g + (128 - g) * white, b + (128 - b) * white
      r, g, b = r * (1 - black), g * (1 - black), b * (1 - black)
      local o = (c[4] or 255) * alpha
      if black > 0 then o = o + (230 * alpha - o) * black end
      return {r, g, b, o}
    end
    local function quad(ut0, ut1, ub0, ub1, ya, yb, c1, c2, tag)
      local a, b, c, e = {X(ut0), ya}, {X(ut1), ya}, {X(ub0), yb}, {X(ub1), yb}
      if right then a, b, c, e = b, a, e, c end
      if b[1] - a[1] < .05 and e[1] - c[1] < .05 then return end
      P.quad(a, b, c, e, tone(c1), c2 and tone(c2) or nil, tag)
    end
    -- a soft shadow, the black plate, a lit top edge, the side's colour as a thin stripe at its foot
    quad(0, w + sk, 0, w, top, bottom, {18, 18, 20, 232}, {3, 3, 4, 240}, "g6_heat_plate")
    quad(0, w + sk, 0, w + sk - .2, top, top + .8, {128, 128, 128, 46}, nil, "g6_heat_edge")
    quad(0, w + .4, 0, w, bottom - 1.6, bottom, {rgb[1], rgb[2], rgb[3], 220}, nil, "g6_heat_stripe")
    local icons = clamp(d.icons or 1, 0, 1) * alpha
    if icons <= .001 then return end
    for i = 1, 5 do
      local on = clamp(v - (i - 1), 0, 1)
      if on > 0 then
        local u = 3 + (i - 1) * M.HEAT_STEP
        local raw = right and edge - u - M.HEAT_ICON or edge + u
        if raw >= lo and raw + M.HEAT_ICON <= hi then
          local c = {128 * (1 - black), 128 * (1 - black), 128 * (1 - black), 255 * on * icons}
          local iy = top + (M.HEAT_H - 1.6 - M.HEAT_ICON) / 2
          if slot == 3 and M.has_glyphs() then
            M.glyph(P.ops, M.SAINTS_GLYPH, raw, iy, M.HEAT_ICON, c, "g6_heat_gang")
          else
            P.image(M.HEAT_ICONS[slot], raw, iy, M.HEAT_ICON, M.HEAT_ICON, c, slot == 4 and "g6_heat_star" or "g6_heat_gang")
          end
        end
      end
    end
  end
  if plates.police then side(plates.police, false) end
  if plates.gang then side(plates.gang, true) end
end

function M.heat(P,L,s)
  local vertical=C.values.g6_heat==2 and not s.compassHeat
  local k=(C.values.g6_heat_size or 100)/100
  local raw={}
  local w=vertical and L.h or L.w
  local scale=vertical and k*.82 or k
  local bounds={x=0,y=0,w=w/scale,h=30}
  M.heatRaw(painter(raw,1),bounds,s)
  for _,o in ipairs(raw) do
    local function xy(x,y)
      if vertical then return L.x+L.w-(30-y)*scale,L.y+x*scale end
      return L.x+x*scale,L.y+L.h-(30-y)*scale
    end
    local x,y=xy(o.x,o.y)
    if o.text then
      -- (the Saints' picture: a font letter can't turn, so it stands upright in the vertical layout)
      local copy={};for k2,v2 in pairs(o) do copy[k2]=v2 end
      copy.x,copy.y=x,y;copy.size=(o.size or 0)*scale
      P.ops[#P.ops+1]=copy
    elseif o.points then
      local q={}
      for i,t in ipairs(o.points) do q[i]={xy(t[1],t[2])} end
      local c=o.colours
      if vertical then q={q[1],q[3],q[2],q[4]};c={c[1],c[3],c[2],c[4]} end
      P.quad(q[1],q[2],q[3],q[4],c[1],c[3],o.tag)
    else
      local icon=P.image(o.image,x,y,o.w*scale,o.h*scale,o.colour,o.tag)
      if vertical then icon.uv_points={{1,0},{1,1},{0,0},{0,1}} end
    end
  end
end

-- ------------------------------------------------------------------ the route distance, top left of the screen
-- A short black plate in the screen's top left corner like the heat plates, the distance in Compacta.
function M.distance(ops, P, L, s)
  local text = M.distance_text(s.g6_route)
  if not text then return end
  -- (2.6.145, user: barely readable on the smallest map - the map's scaling shrinks the text with it, so the
  -- smaller sizes get it back up to what it is at the middle size)
  local size = M.DIST_SIZE * math.max(1, 70 / (C.values.g6_gps or 70))
  local x,y=L.x+M.HEAT_INSET,L.y+5
  ops[#ops+1]={text=text,x=x+6,y=y+2.2,size=size,font="compacta",colour=P.col({0,0,0,220}),tag="g6_route_shadow"}
  ops[#ops + 1] = {text = text, x = x + 5, y = y + 1.2, size = size, font = "compacta",
    colour = P.col({255, 255, 255, 255}), tag = "g6_route_text"}
end
M.DIST_SIZE, M.DIST_CHAR = .42, 14

-- ------------------------------------------------------------------ the respect meter: a lit glass tube
-- Drawn by map_hybrid in place of its plain track (it keeps the level glow, flash and symbol).
function M.respect(ops, rx, L, f, white, a)
  local P = painter(ops, a)
  local y0, h = L.y + 3, L.h - 6
  -- the slot cut into the bezel: dark inside, its lower edge catching the light
  P.rect(rx - 1.6, y0 - 1.6, 8.2, h + 3.2, {2, 2, 3, 255}, "respect_track")
  P.rect(rx - 1.6, y0 + h + 1.6, 8.2, .7, {128, 128, 128, 34}, "respect_lip")
  -- scale marks beside the tube, every quarter
  for i = 1, 3 do P.rect(rx - 4.4, y0 + h * i / 4 - .4, 2.2, .8, {128, 128, 128, 60}, "respect_mark") end
  -- the empty glass: deep violet, a touch lighter in the middle (round)
  P.hgrad(rx, y0, 2.5, h, {10, 5, 15, 255}, {20, 11, 28, 255}, "respect_empty")
  P.hgrad(rx + 2.5, y0, 2.5, h, {20, 11, 28, 255}, {8, 4, 12, 255}, "respect_empty")
  if f > 0 then
    local fy, fh = y0 + h * (1 - f), h * f
    local w = clamp(white or 0, 0, 1)
    local function tone(c) return {c[1] + (123 - c[1]) * w, c[2] + (121 - c[2]) * w, c[3] + (126 - c[3]) * w, 255} end
    -- the lit column: brighter at its core, falling off to the walls, a glow just under its top
    P.hgrad(rx, fy, 2.5, fh, tone({40, 8, 66}), tone({96, 40, 128}), "respect_fill")
    P.hgrad(rx + 2.5, fy, 2.5, fh, tone({96, 40, 128}), tone({34, 6, 58}), "respect_fill")
    P.vgrad(rx, fy, 5, math.min(fh, 10), {128, 112, 128, 70}, {128, 112, 128, 0}, "respect_glow_top")
    -- the meniscus: a bright line where the column ends
    P.rect(rx + .3, fy - .3, 4.4, .9, {128, 120, 128, 190}, "respect_meniscus")
  end
  -- the glass over it all: a highlight down the left wall, shade on the right, a glint at the top
  P.rect(rx + .7, y0, .9, h, {128, 128, 128, 80}, "respect_gloss")
  P.rect(rx + 4.1, y0, .6, h, {0, 0, 0, 70}, "respect_shade")
  P.vgrad(rx + .5, y0, 4, 5, {128, 128, 128, 90}, {128, 128, 128, 0}, "respect_glint")
end

-- ------------------------------------------------------------------ the GPS unit
-- Called by map_hybrid's B.build in place of its own frame, tribal and bars. Returns the x the
-- respect tube takes (inside the unit's right edge).
function M.device(ops, L, s, H, a, F)
  local P = painter(ops, a)
  local x0, y0, x1, y1 = L.x - M.SIDE, L.y - M.TOP, L.x + L.w + M.RIGHT, L.y + L.h + M.BOTTOM
  local rad = 10
  -- a soft drop shadow for contrast: feathered rings outside the unit, a little below it
  local unit = {x0, y0 + 3, x1, y1 + 3}
  for i = 5, 1, -4 do
    P.ring(x0 - i, y0 + 3 - i, x1 + i, y1 + 3 + i, rad + i, unit, {0, 0, 0, 26 * (1 - i / 10)}, nil, "g6_unit_shadow")
  end
  local hole = {L.x - 3, L.y - 3, L.x + L.w + 3, L.y + L.h + 3}
  -- the body, built like the moulded part it would be: a dark rubbery outer edge, a chamfer round the
  -- front that catches light on top and falls into shade below, and the matte front face set inside it
  -- (the step between them reads as the seam where the two halves of the shell meet)
  local ch = 1.8
  P.ring(x0 - .8, y0 - .8, x1 + .8, y1 + .8, rad + .8, hole, {0, 0, 0, 255}, nil, "g6_unit_edge")
  P.ring(x0, y0, x1, y1, rad, hole, {64, 64, 67, 255}, {9, 9, 10, 255}, "g6_unit_chamfer")
  P.ring(x0 + ch, y0 + ch, x1 - ch, y1 - ch, rad - ch, hole, {30, 30, 32, 255}, {15, 15, 16, 255}, "g6_unit_body")
  -- matte light: a broad, very soft sheen over the top of the face and down its left side, no hard band
  P.vgrad(x0 + rad, y0 + ch, x1 - x0 - 2 * rad, hole[2] - y0 - ch, {128, 128, 128, 16}, {128, 128, 128, 2}, "g6_unit_sheen")
  P.hgrad(x0 + ch, y0 + rad, hole[1] - x0 - ch, hole[4] - y0 - rad, {128, 128, 128, 12}, {128, 128, 128, 0}, "g6_unit_sheen")
  P.vgrad(x0 + rad, hole[4], x1 - x0 - 2 * rad, y1 - ch - hole[4], {0, 0, 0, 0}, {0, 0, 0, 60}, "g6_unit_lip")
  -- the seam: a hairline of shadow just inside the chamfer, with the chamfer's top lip lit above it
  P.rect(x0 + rad, y0 + ch - .4, x1 - x0 - 2 * rad, .4, {0, 0, 0, 160}, "g6_unit_seam")
  P.rect(x0 + rad, y1 - ch, x1 - x0 - 2 * rad, .4, {0, 0, 0, 120}, "g6_unit_seam")
  P.rect(x0 + rad, y0 + .25, x1 - x0 - 2 * rad, .6, {128, 128, 128, 60}, "g6_unit_lit")
  -- two screws holding the shell, in the left edge: a dark head, its slot, a lit lower rim
  for _, sy in ipairs({y0 + 12, y1 - 15}) do
    local sx = x0 + 2.4
    P.image("radial_circle", sx - .3, sy - .3, 3.8, 3.8, {0, 0, 0, 200}, "g6_unit_screw")
    P.image("radial_circle", sx, sy, 3.2, 3.2, {40, 40, 42, 255}, "g6_unit_screw")
    P.rect(sx + .5, sy + 1.4, 2.2, .45, {0, 0, 0, 230}, "g6_unit_screw")
    P.rect(sx + .6, sy + 2.7, 2, .35, {128, 128, 128, 50}, "g6_unit_screw")
  end
  -- the screen sunk into the body: a dark gasket, shade under the top and left walls of the recess,
  -- the recess's lower lip lit
  P.rect(hole[1], hole[2], hole[3] - hole[1], 3, {3, 3, 4, 255}, "g6_unit_gasket")
  P.rect(hole[1], L.y + L.h, hole[3] - hole[1], 3, {3, 3, 4, 255}, "g6_unit_gasket")
  P.rect(hole[1], L.y, 3, L.h, {3, 3, 4, 255}, "g6_unit_gasket")
  P.rect(L.x + L.w, L.y, 3, L.h, {3, 3, 4, 255}, "g6_unit_gasket")
  P.rect(hole[1] - 1, hole[2] - 1.2, hole[3] - hole[1] + 2, 1.2, {0, 0, 0, 150}, "g6_unit_recess")
  P.rect(hole[1] - 1.2, hole[2] - 1, 1.2, hole[4] - hole[2] + 2, {0, 0, 0, 110}, "g6_unit_recess")
  P.rect(hole[1] - 1, hole[4], hole[3] - hole[1] + 2, .8, {128, 128, 128, 40}, "g6_unit_recess_lit")
  P.rect(hole[3], hole[2] - 1, .8, hole[4] - hole[2] + 2, {128, 128, 128, 22}, "g6_unit_recess_lit")
  P.rect(L.x - .8, L.y - .8, L.w + 1.6, .8, {0, 0, 0, 255}, "frame")
  P.rect(L.x - .8, L.y + L.h, L.w + 1.6, .8, {0, 0, 0, 255}, "frame")
  P.rect(L.x - .8, L.y, .8, L.h, {0, 0, 0, 255}, "frame")
  P.rect(L.x + L.w, L.y, .8, L.h, {0, 0, 0, 255}, "frame")
  -- the power key on the top edge (raised, lit along its top) and the power light in the bezel
  local kx = x1 - 46
  P.ring(kx, y0 - 2.4, kx + 16, y0 + 1, 1.2, nil, {44, 44, 46, 255}, {14, 14, 15, 255}, "g6_unit_key")
  P.rect(kx + 1.5, y0 - 2.2, 13, .5, {128, 128, 128, 60}, "g6_unit_key")
  P.image("radial_circle", x1 - 27, y0 + 3.2, 3.6, 3.6, {20, 104, 44, 255}, "g6_unit_led")
  P.image("radial_circle", x1 - 28.4, y0 + 1.8, 6.4, 6.4, {20, 110, 44, 40}, "g6_unit_led")
  -- ILLWIRELESS, cut from the phone sprite, printed on the bottom bezel (a slight shadow under it)
  local lh = 7.4
  local lx, ly = L.x + 1, L.y + L.h + (M.BOTTOM - lh) / 2 + 1.2
  local lw = lh * M.LOGO[3] / M.LOGO[4]
  P.image("phone_base", lx + .5, ly + .6, lw, lh, {0, 0, 0, 150}, "g6_logo_shadow", {M.LOGO[1], M.LOGO[2], M.LOGO[3], M.LOGO[4]})
  P.image("phone_base", lx, ly, lw, lh, {116, 116, 116, 235}, "g6_logo", {M.LOGO[1], M.LOGO[2], M.LOGO[3], M.LOGO[4]})
  -- the speaker grille: rows of small holes on the bottom bezel, right side, each with a lit lower rim
  local gx, gy = L.x + L.w - 76, L.y + L.h + 6.2
  for row = 0, 1 do
    for col = 0, 6 do
      local hx, hy = gx + col * 6 + (row % 2) * 2.2, gy + row * 3.6
      P.rect(hx, hy, 1.8, 1.6, {1, 1, 1, 255}, "g6_unit_grille")

    end
  end
  -- heat inside the screen, lower left
  M.heat(P, L, s)
  M.distance(ops, P, L, s)
  return L.x + L.w + (M.RIGHT - 5) / 2 + .5
end

-- ------------------------------------------------------------------ the bars' tribal ink
-- 2.6.144: the game's own tattoo strokes (the SR '22 HUD's hud_act_ornate_*), black with a faint chrome
-- edge, kept outside the bars. Each bar has its own: a long tapering stroke under it that ends where the
-- bar ends (so it grows with the bar) and a hooked piece curling round its tip; health and focus take the
-- swoosh, stamina the stroke with the fine trailing line. M.bars adds a side piece down the left of the
-- stack, so the set reads as one finished piece rather than the same cap repeated.
-- (the art is dark grey: tinted black for the ink; the edge copy at 2x, the most a tint gives, reads as chrome)
M.INK, M.INK_LIT = {0, 0, 0, 220}, {255, 255, 255, 210}
function M.bar_ink(P, bx, y, bw, bh, kind)
  local function stroke(name, x, yy, w, h, flip_h)
    local ink = P.image(name, x, yy, w, h, M.INK, "g6_bars_tribal")
    local lit = P.image(name, x + .4, yy - .5, w, h, M.INK_LIT, "g6_bars_tribal_lit")
    ink.flip_h, lit.flip_h = flip_h, flip_h
  end
  local uw = bw * .62
  if kind == "sprint" then
    stroke("hud_act_ornate_bottom_left", bx + bw - uw, y + bh - .5, uw, 7.5, true)
  else
    stroke("hud_act_ornate_bottom_right", bx + bw - uw, y + bh - .5, uw, 7, kind == "focus")
  end
  local cap = P.image("hud_act_ornate_bottom_right", bx + bw + 1, y - 3.5, 10, bh + 7, M.INK, "g6_bars_tribal")
  local capl = P.image("hud_act_ornate_bottom_right", bx + bw + 1.4, y - 4, 10, bh + 7, M.INK_LIT, "g6_bars_tribal_lit")
  cap.uv_points = {{1, 0}, {1, 1}, {0, 0}, {0, 1}}
  capl.uv_points = cap.uv_points
end
M.FRAME_K = .62
M.FRAME_ZONES = {{0, 56, false}, {56, 126, true}, {126, 168, false}, {168, 238, true}, {238, 296, false}}
function M.box_ink(P, x0, y0, x1, y1)
  local tiles = require("map_asset_tiles")["srt_map_border"]
  if not tiles then return end
  local kx, ky = M.FRAME_K, (y1 - y0) / 168
  local fixed, loose = 0, 0
  for _, z in ipairs(M.FRAME_ZONES) do
    if z[3] then loose = loose + z[2] - z[1] else fixed = fixed + z[2] - z[1] end
  end
  local total = (x1 - x0) + 35 * kx
  local ks = math.max(.05, (total - fixed * kx) / loose)
  local left = x0 - 17.5 * kx
  local function fx(u)
    local x = left
    for _, z in ipairs(M.FRAME_ZONES) do
      local k = z[3] and ks or kx
      if u <= z[2] then return x + (math.max(u, z[1]) - z[1]) * k end
      x = x + (z[2] - z[1]) * k
    end
    return x
  end
  local top = y0 - 17.5 * ky
  -- one pass, black like the map's (a chrome copy doubled the quads in the shared UI buffer and didn't show).
  -- In a stretched run every tile of a row is the same straight rule, so its first tile is stretched over
  -- the whole run and the rest are left out (24 fewer quads).
  local run_done = {}
  for _, tile in ipairs(tiles) do
    local u0, u1 = tile[2], tile[2] + tile[4]
    local zone
    for zi, z in ipairs(M.FRAME_ZONES) do if z[3] and u0 >= z[1] and u1 <= z[2] then zone = zi end end
    local key = zone and (zone * 1000 + tile[3])
    if not (key and run_done[key]) then
      local xa, xb = fx(u0), fx(u1)
      if key then run_done[key] = true; xa, xb = fx(M.FRAME_ZONES[zone][1]), fx(M.FRAME_ZONES[zone][2]) end
      P.image(tile[1], xa, top + tile[3] * ky, xb - xa, tile[5] * ky, {0, 0, 0, 255}, "g6_bars_tribal", {tile[6], tile[7], tile[4], tile[5]})
    end
  end
end

function M.bars_origin(rows,mission,span)
  local Q=require('map_geometry')
  local c=C.values
  local scale=(c.g6_bar_size or 100)/100
  local h=(rows*(M.ROW+M.GAP)-M.GAP)*scale
  local dx=clamp(c.g6_bars_dx or 0,-100,100)/100
  local dy=clamp(c.g6_bars_dy or 0,-12,20)
  span=span or M.BAR_W
  if c.g6_view==2 then
    local x,y=Q.status()
    Q.status_width,Q.status_half=span*scale,h/2
    return x,y-h/2,1
  end
  if mission or c.g6_bars_at==2 then
    local L=Q.map()
    local left=L.x-M.SIDE*L.k
    local width=L.w+(M.SIDE+M.RIGHT)*L.k
    local fit=math.min(1,width/((span+30)*scale))
    local available=math.max(0,width-(span+30)*scale*fit)
    local x=left+15*scale*fit+available*(dx+1)/2
    local y=L.y-M.TOP*L.k-34-(h+9*scale)*fit+dy
    return x,y,fit
  end
  return math.max(16,(c.g6_bars_x or 34)+dx*150),math.max(12,(c.g6_bars_y or 30)+dy),1
end

-- ------------------------------------------------------------------ the compass (top middle)
-- Screen units. A black band fading out at both ends, chrome ticks, the GPS's own Compacta for the letters
-- and the distance, the game's tribal flourish under it, and the player's radar arrow in the middle.
-- Markers come from what the radar itself draws (map_markers.lua, in metres from its zoom) and from the
-- game's faction dots (G.compass_contact): dots in their radar colour at the radar's size; stores,
-- activities, strongholds and missions as their own radar sprites, only within M.NEAR (310 ft) - fading
-- out towards it - or when they are the GPS destination; clustered sprites are pushed apart. In Compass
-- only mode the notoriety icons sit above the band (police left of the middle, the gang right, the same
-- spacing; a white flash as they come, GTA x Saints Row's glow on each new level and at five), and the
-- chrome Saints respect shows just left of it when the GPS would have shown it.
M.NEAR, M.DOT_RANGE = 150, 75
-- Compass sprites grow as you close in (2.6.150): small at the edge of their range, full size up close.
-- Stores and the like over M.NEAR; enemy squares and objectives (shown at any distance) over 250 m;
-- the waypoint's sprite over 300 m and never below 15, so it stays readable however far it is.
M.ICON_MIN, M.ICON_MAX, M.ICON_FULL_AT = 11, 22, 12   -- px, px, metres: full size from here in
function M.icon_size(m, kind)
  local range, lo, hi = M.NEAR, M.ICON_MIN, M.ICON_MAX
  if kind == 'goal' then range, lo, hi = 300, 15, 24 elseif kind then range = 250 end
  local t = 1 - math.max(0, math.min(1, ((m or range) - M.ICON_FULL_AT) / (range - M.ICON_FULL_AT)))
  t = t * t * (3 - 2 * t)
  return lo + (hi - lo) * t
end     -- metres: stores and the like (fading over the last 40), dots
M.SPREAD, M.EDGE, M.POINTER, M.DOT_FADE = 112, .22, 21, .5
M.trail = {}
-- A radar sprite's name as the compass shows it (the plain one for its glow / off-screen / above / below
-- forms), or nil for what isn't a place: the player's arrow, north, people blips, radii, the waypoint.
function M.marker_name(n)
  if not n then return nil end
  n = n:gsub("_glow$", ""):gsub("_offscr$", ""):gsub("_up$", ""):gsub("_down$", ""):gsub("_above$", ""):gsub("_below$", "")
  if n == "map_blip" or n == "map_north" or n:match("^map_other_blip") or n:find("radius", 1, true) or n:find("crosshair", 1, true)
    or n:find("waypoint", 1, true) or n == "map_empty" or n == "map_full" or n == "map_full_hl" or n == "map_mask"
    or n == "map_other_replaceme" or n == "map_other_hidden" then return nil end
  return n
end
-- Mission objectives and multiplayer markers show at any distance (GTA: the objective is always on the band).
function M.objective(n) return n:match("^map_act_") ~= nil or n:match("^map_mp_") ~= nil end
M.CX, M.CY, M.HALF = 640, 52, 195
-- Compacta's white bold capitals (build_compacta_font.py: codes 192 on, this set), as a text op whose
-- capitals are `height` tall with their top at y; centred on x by an estimate of the condensed face.
local WHITE_SET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 /.,-+&'"
function M.caps(ops, s, x, y, height, alpha, tag)
  local text = s:upper():gsub(".", function(ch)
    local at = WHITE_SET:find(ch, 1, true)
    return at and string.char(191 + at) or ch
  end)
  local size = height / 29.5
  local width = #s * height * .5
  ops[#ops + 1] = {text = text, font = "compacta", size = size, x = x - width / 2, y = y - 5 * size,
    colour = {255, 255, 255, math.floor(clamp(255 * alpha, 0, 255) + .5)}, tag = tag}
  return ops[#ops]
end
function M.compass(ops, s)
  local only = C.values.g6_view == 2
  local alpha = s.alpha or 1
  local P = painter(ops, alpha)
  local G = require("game")
  local F = require("map_font")
  local rf = wml.read_f32
  local yaw = math.atan(rf(G.CAMERA + 104), rf(G.CAMERA + 112))
  local north = s.north or -yaw
  local now = s.time or os.clock()
  local cx, cy, half = M.CX, M.CY, M.HALF
  -- (2.6.145, user: things slide off the band's ends and fade out there as the camera turns, rather than
  -- stopping at the end and vanishing)
  local function pos(angle)
    local t = math.atan(math.sin(angle), math.cos(angle))
    local x = cx + t * M.SPREAD
    return x, math.abs(x - cx) < half + 8
  end
  local function fade(x) return clamp((half - math.abs(x - cx)) / (half * M.EDGE), 0, 1) end
  -- the band, the tribal flourish under it (black ink, a faint chrome edge) and a fine chrome rule
  local clear, ink = {0, 0, 0, 0}, {0, 0, 0, 150}
  P.hgrad(cx - half - 24, cy - 16, half + 24, 26, clear, ink, "compass_back")
  P.hgrad(cx, cy - 16, half + 24, 26, ink, clear, "compass_back")
  P.hgrad(cx - half, cy + 7, half, .8, {128, 128, 128, 0}, {128, 128, 128, 60}, "compass_rule")
  P.hgrad(cx, cy + 7, half, .8, {128, 128, 128, 60}, {128, 128, 128, 0}, "compass_rule")
  -- chrome ticks every 15 degrees (longer at the quarters), letters every 45
  for i = 0, 23 do
    local x, inside = pos(north + i * math.pi / 12)
    if inside then
      local f = fade(x)
      local h = i % 6 == 0 and 5 or (i % 3 == 0 and 3.5 or 2)
      P.vgrad(x - .4, cy + 7 - h, .8, h, {128, 128, 128, 140 * f}, {62, 68, 76, 100 * f}, "compass_tick")
      if i % 3 == 0 and f > .02 then
        local major = i % 6 == 0
        M.caps(ops, ({"N", "NE", "E", "SE", "S", "SW", "W", "NW"})[1 + i // 3], x, cy - 14, major and 9 or 6.5,
          f * alpha * (major and 1 or .8), "compass_label")
      end
    end
  end
  -- markers
  local icons = {}
  local text = M.distance_text(s.g6_route)
  local gx, gz
  if text or (s.g6_route and s.g6_route>0) then gx, gz = rf(M.ROUTE_TARGET), rf(M.ROUTE_TARGET + 8) end
  local goal_sprite, goal_best = nil, 18 * 18
  local function near(m, obj) return M.icon_size(m, obj) end
  local function place(name, angle, a, size, metres)
    local x, inside = pos(angle)
    if inside and a > .01 then icons[#icons + 1] = {x = x, name = name, a = a, size = size, metres=metres}; return icons[#icons] end
  end
  local marked = {}           -- world spots that already have a sprite (a dot there is left out)
  if s.markers and s.x and s.z then
    -- (2.6.145: every radar object from the game's own lists, map_markers K.scan, at its real distance)
    -- Service coronas, direction variants and their glow can all report
    -- the same location. Resolve these in world space before spreading.
    local places={}
    for _,mk in ipairs(s.markers) do
      local name=M.marker_name(mk.name)
      if name then
        local dx,dz=mk.x-s.x,mk.z-s.z
        local d=math.sqrt(dx*dx+dz*dz)
        local radius=name:match('^map_store_') and 22 or M.objective(name) and 6 or 12
        local same
        for _,q in ipairs(places) do
          if q.name==name and (q.x-mk.x)^2+(q.z-mk.z)^2<radius*radius then same=q;break end
        end
        if not same then same={name=name};places[#places+1]=same end
        if not same.d or d<same.d then same.d,same.x,same.z=d,mk.x,mk.z end
      end
    end
    local selected
    if gx then
      for _,q in ipairs(places) do
        local e=(q.x-gx)^2+(q.z-gz)^2
        if e<goal_best and not q.name:match('^map_other_') then goal_best,selected=e,q end
      end
    end
    for _,q in ipairs(places) do
      local name,m=q.name,q.d
      local mission=name:match('^map_start_mission_') or M.objective(name)
      local arrived=(mission and m<6.096) or m<=2.2
      marked[#marked+1]={q.x,q.z}
      if q==selected then
        if arrived or (mission and s.g6_route<6.096) then text=nil
        else goal_sprite=name end
      elseif not arrived then
        local obj=M.objective(name)
        local a=obj and 1 or clamp((M.NEAR-m)/40,0,1)
        place(name,math.atan(q.x-s.x,q.z-s.z)-yaw,a,near(m,obj),m)
      end
    end
  else
    -- (fallback: the sprites the radar drew this frame, map_markers K.draw)
    local seen={}
    for _, d in ipairs(s.contacts or {}) do
      if not d.dot then
        local m = d.metres or d.dist or 0
        local name = M.marker_name(d.name)
        if name and text and s.g6_route<6.096 and (M.objective(name) or name:match('^map_start_mission_')) and m<6.096 then text=nil end
        if name and m<M.NEAR and m>1.5 and not seen[name] and
           not (m<6.096 and (M.objective(name) or name:match('^map_start_mission_'))) then
          seen[name]=true
          place(name,d.angle,clamp((M.NEAR-m)/40,0,1),near(m),m)
        end
      end
    end
  end
  if text then
    local cache=M.goal_cache
    if goal_sprite then M.goal_cache={gx,gz,goal_sprite,now}
    elseif cache and cache[1]==gx and cache[2]==gz and now>=cache[4] and now-cache[4]<.5 then goal_sprite=cache[3] end
    local x = pos(math.atan(gx - (s.x or 0), gz - (s.z or 0)) - yaw)
    icons[#icons + 1] = {x = clamp(x,cx-half+20,cx+half-20), name = goal_sprite, goal = true, a = 1, size = 24, metres=math.sqrt((gx-(s.x or 0))^2+(gz-(s.z or 0))^2)}
  end
  -- pushed apart so a cluster of shops or objectives stays readable
  -- Resolve crowding by bearing before rendering. Keep the waypoint pinned.
  table.sort(icons,function(a,b)
    if not not a.goal~=not not b.goal then return a.goal==true end
    if (a.metres or 0)~=(b.metres or 0) then return (a.metres or 0)<(b.metres or 0) end
    return (a.name or '')<(b.name or '')
  end)
  local visible={}
  for _,e in ipairs(icons) do
    local overlap=false
    for _,v in ipairs(visible) do
      if math.abs(e.x-v.x)<9 and (v.goal or e.name==v.name) then overlap=true;break end
    end
    if not overlap then visible[#visible+1]=e end
  end
  icons=visible
  table.sort(icons, function(p1, p2) return p1.x < p2.x end)
  for _ = 1, 4 do
    for i = 2, #icons do
      local gap = icons[i].x - icons[i - 1].x
      local space=math.max(15,(icons[i].size+icons[i-1].size)/2+1)
      if gap < space and not (icons[i].goal or icons[i-1].goal) then local push = (space - gap) / 2; icons[i - 1].x = icons[i - 1].x - push; icons[i].x = icons[i].x + push end
    end
  end
  -- dots (homies, gangs, police, targets): kept between frames and following the person, so one walking
  -- out of range or past the band's end eases away instead of blinking out
  local trail = M.trail
  for _, d in ipairs(s.contacts or {}) do
    if d.dot then
      local key = d.pos or d
      local e = trail[key] or {born = now}
      e.pos, e.colour, e.seen = d.pos, d.colour, now
      e.pulse = d.pulse
      e.angle, e.m = d.angle, d.metres or d.dist or 0
      trail[key] = e
    end
  end
  for key, e in pairs(trail) do
    local age = now - e.seen
    if age > M.DOT_FADE + .05 or age < -1 then trail[key] = nil
    else
      local wx, wz
      if e.pos and s.x and G.pointer_ok and G.pointer_ok(e.pos) then
        wx, wz = rf(e.pos), rf(e.pos + 8)
        if wx == wx and wz == wz and math.abs(wx) < 1e6 and math.abs(wz) < 1e6 then
          local dx, dz = wx - s.x, wz - s.z
          e.angle, e.m = math.atan(dx, dz) - yaw, math.sqrt(dx * dx + dz * dz)
        else wx = nil end
      end
      local covered = false
      if wx then for _, q in ipairs(marked) do if (q[1] - wx) ^ 2 + (q[2] - wz) ^ 2 < 4 then covered = true; break end end end
      if not covered then
        local x, inside = pos(e.angle)
        local a = clamp(.35 + (now - e.born) / .25, 0, 1) * clamp(1 - (age - .05) / M.DOT_FADE, 0, 1)
          * clamp((M.DOT_RANGE - e.m) / 15, 0, 1) * clamp(1.25 - e.m / M.DOT_RANGE, .45, 1) * fade(x)
        if (inside or e.pulse) and a > .01 then
          local c = e.colour or {128, 128, 128, 255}
          if e.pulse and e.pulse > 0 then
            local radius = 4 + 6 * e.pulse
            P.image("map_other_waypoint", x - radius, cy + 1 - radius, 2 * radius, 2 * radius, {c[1], c[2], c[3], 110 * e.pulse * a}, "compass_pulse")
          end
          P.image("map_other_waypoint", x - 4.5, cy - 3.5, 9, 9, {0, 0, 0, 170 * a}, "compass_dot_edge")
          P.image("map_other_waypoint", x - 3.5, cy - 2.5, 7, 7, {c[1], c[2], c[3], (c[4] or 255) * a}, "compass_marker")
        end
      end
    end
  end
  for _, e in ipairs(icons) do
    local f = fade(e.x) * e.a
    if e.goal then
      e.x=clamp(e.x,cx-half+20,cx+half-20)
      local g,h=1,M.icon_size(math.sqrt((gx-(s.x or 0))^2+(gz-(s.z or 0))^2),'goal')
      if e.name then P.image(e.name, e.x-h/2,cy+1-h/2,h,h, {128, 128, 128, 255 * g}, "compass_goal")
      else
        local r=7.5
        local glow=math.max(0,math.sin(now*3.2))^2
        P.image('map_other_waypoint_glow',e.x-r*2,cy+1-r*2,4*r,4*r,{10,112,42,235*glow},'compass_goal_edge')
        P.image('map_other_waypoint',e.x-r,cy+1-r,2*r,2*r,{5,68,25,255},'compass_goal')
      end
      M.caps(ops, text, e.x, cy + 12, 6.5, g * alpha, "compass_distance")
    elseif f > .01 then
      local h = e.size or 14
      P.image(e.name, e.x - h / 2, cy + 1 - h / 2, h, h, {128, 128, 128, 255 * f}, "compass_marker")
    end
  end
  -- A centred destination keeps its bearing. Fade the arrow behind it.
  local arrow=255
  for _,e in ipairs(icons) do
    local close=clamp((9.144-(e.metres or 100))/6.944,0,1)
    arrow=math.min(arrow,255*(1-close*clamp((19-math.abs(e.x-cx))/16,0,1)))
  end
  -- the player: the radar's own arrow, in the radar's yellow
  -- (2.6.145, user: bigger than everything else on the band so it reads at a glance)
  local ph = M.POINTER
  P.image("map_blip", cx - ph / 2 - 1.5, cy + 1 - ph / 2 - 1.5, ph + 3, ph + 3, {0, 0, 0, arrow*.66}, "compass_pointer_edge")
  P.image("map_blip", cx - ph / 2, cy + 1 - ph / 2, ph, ph, {128, 107, 52, arrow}, "compass_pointer")
  if not only then return end
  -- notoriety above the band
  local N = require("map_notoriety")
  local heat = s.g6_heat or {}
  if s.player and not s.heat_rows then pcall(N.update, s, now, s.e3_levels) end
  local function side(d, police)
    if not d then return end
    local slot, v = d.slot, clamp(d.v or 0, 0, 5)
    local row = (s.heat_rows or {})[slot]
    local shown = clamp(d.icons or 1, 0, 1) * (d.alpha or 1) * (1 - (d.black or 0)) * (1 - (d.slide or 0))
    local white = clamp(d.white or 0, 0, 1)
    local size, step = 13, 15
    for i = 1, 5 do
      local on = clamp(v - (i - 1), 0, 1)
      if on > 0 then
        -- (2.6.144, user: police aligned to the compass's left end, the gang to its right end; 2.6.145:
        -- g6_compass_heat 2 keeps the first layout, both growing out from the middle)
        local x
        if (C.values.g6_compass_heat or 1) == 2 then
          x = police and (cx - 10 - size - (i - 1) * step) or (cx + 10 + (i - 1) * step)
        else
          x = police and (cx - half + (i - 1) * step) or (cx + half - size - (i - 1) * step)
        end
        local y = cy - 33
        local a = on * math.max(shown, white) * alpha
        if row and a > .01 then
          local start = #ops
          local ok = pcall(N.glow, ops, row, i, x, y, size, now)
          for k = start + 1, #ops do local op = ops[k]; op.tag = "compass_heat_glow"
            for _, c in ipairs(op.colours or {}) do c[4] = math.floor(c[4] * a + .5) end end
          if slot == 3 and ok then
            local gain = N.effect(row, i, now) * (C.values.map_heat_glow or 100) / 100
            if gain > .01 then P.image("map_other_waypoint", x - size * .3, y - size * .3, size * 1.6, size * 1.6, {68, 15, 120, 255 * math.min(.8, gain) * a}, "compass_heat_glow") end
          end
        end
        local c = {128, 128, 128, 255 * a}
        if slot == 3 and M.has_glyphs() then M.glyph(ops, M.SAINTS_GLYPH, x, y, size, c, "compass_heat")
        else P.image(M.HEAT_ICONS[slot], x, y, size, size, c, "compass_heat") end
        if white > .01 then P.image(M.HEAT_ICONS[slot] == "hud_health_ico_saints" and "notoriety_star" or M.HEAT_ICONS[slot], x, y, size, size, {255, 255, 255, 255 * white * on}, "compass_heat_flash") end
      end
    end
  end
  side(heat.police, true)
  side(heat.gang, false)
  -- respect just left of the band, when the GPS would show it
  local shown = s.reference and 1 or (s.g6_number or 0)
  if shown > .01 then
    local x, y = cx - half - 46, cy - 14
    local a = 255 * shown * alpha
    if M.has_glyphs() then M.glyph(ops, M.CHROME_GLYPH, x, y, 18, {128, 128, 128, a}, "compass_respect")
    else for r = 0, 1 do for c2 = 0, 1 do P.image("srt_respect_" .. (r * 2 + c2), x + c2 * 9, y + r * 9, 9, 9, {128, 128, 128, a / alpha}, "compass_respect") end end end
    F.text(ops, tostring(s.respect_text or "0"), "bold", x + 21, y + 3, 12, shown * alpha, false, "compass_respect_text", "left")
  end
end

return M
