-- Bullet trails (from itsMJQ's 2.6.148-2.6.150): every shot fired near you is a bullet you can see,
-- a brass round flying from the gun to where it hit with a thin trail of smoke behind it that spreads,
-- thins out and lingers a moment after it lands.
-- The shots come from the game's bullet ray (G.BULLET_RAY, hooked in features.lua: start, end and the
-- point it hit), so the bullet goes where the game's bullet went. features.lua moves them on each
-- frame and gameui.lua draws M.ops in the game's 2D pass (UI.world), with plain swatch quads: a few a
-- bullet, six bullets at most (the 2D buffer is shared with the whole HUD). Nothing is drawn behind
-- the camera. Pure Lua: no hooks or game writes of its own.
local M = {}
M.MAX = 6                 -- bullets at once (the oldest goes)
M.TRAIL = 9               -- metres of smoke behind a bullet
M.LINGER = .9             -- seconds the smoke stays after the bullet lands
M.list = {}
local IMAGE, PART = "px_swatch_color", {10, 8, 26, 14}   -- (on the swatch 128 is white)
M.art = {IMAGE}
local sqrt, floor, max, min = math.sqrt, math.floor, math.max, math.min

local function finite(v) return type(v) == "number" and v == v and v > -1e7 and v < 1e7 end

-- A shot from (sx,sy,sz) that hit (ex,ey,ez). skip: metres at the start not to draw (a shot from the
-- camera's own spot would otherwise start across the screen).
function M.shot(sx, sy, sz, ex, ey, ez, skip)
  for _, v in ipairs({sx, sy, sz, ex, ey, ez}) do if not finite(v) then return false end end
  local dx, dy, dz = ex - sx, ey - sy, ez - sz
  local len = sqrt(dx * dx + dy * dy + dz * dz)
  if len < 1.5 or len > 300 then return false end
  if #M.list >= M.MAX then table.remove(M.list, 1) end
  skip = min(max(0, skip or 0), len * .5)
  M.list[#M.list + 1] = {s = {sx, sy, sz}, d = {dx / len, dy / len, dz / len}, len = len,
    head = skip, from = skip, done = nil, seed = math.random() * 50}
  return true
end

-- How fast a bullet looks: quick at full speed, slow enough to follow while the world is slowed.
function M.speed(game_speed)
  return min(160, max(22, 110 * (game_speed or 1)))
end
function M.update(dt, game_speed)
  dt = max(0, min(.1, dt or 0))
  local v = M.speed(game_speed)
  for i = #M.list, 1, -1 do
    local b = M.list[i]
    if not b.done then
      b.head = min(b.len, b.head + v * dt)
      if b.head >= b.len then b.done = 0 end
    else
      b.done = b.done + dt
      if b.done > M.LINGER then table.remove(M.list, i) end
    end
  end
end
function M.clear() M.list = {} end
function M.busy() return #M.list > 0 end

-- cam = {cx,cy,cz, rx,ry,rz, ux,uy,uz, fx,fy,fz}, fov = vertical, degrees. The screen is 1280 x 720.
local function projector(cam, fov)
  local half = math.tan(math.rad(min(120, max(10, fov or 60))) / 2)
  local focal = 360 / half
  return function(x, y, z)
    local dx, dy, dz = x - cam[1], y - cam[2], z - cam[3]
    local df = dx * cam[10] + dy * cam[11] + dz * cam[12]
    if df < .35 then return nil end
    local dr = dx * cam[4] + dy * cam[5] + dz * cam[6]
    local du = dx * cam[7] + dy * cam[8] + dz * cam[9]
    return 640 + dr / df * focal, 360 - du / df * focal, focal / df
  end, focal
end
M.projector = projector

-- A piece from a to b, shaded across its width: offs are places across it (-1 one edge, 1 the other,
-- along the normal n), ca/cb the colours at those places at a's end and b's end. Each pair of places is
-- one quad, blended corner to corner (top left, top right, bottom left, bottom right).
local function band(ops, ax, ay, aw, bx, by, bw, nx, ny, offs, ca, cb, tag)
  for i = 1, #offs - 1 do
    local o1, o2 = offs[i], offs[i + 1]
    ops[#ops + 1] = {image = IMAGE, part = PART, x = min(ax, bx), y = min(ay, by), w = 1, h = 1,
      points = {{ax + nx * aw * o1, ay + ny * aw * o1}, {ax + nx * aw * o2, ay + ny * aw * o2},
                {bx + nx * bw * o1, by + ny * bw * o1}, {bx + nx * bw * o2, by + ny * bw * o2}},
      colours = {ca[i], ca[i + 1], cb[i], cb[i + 1]}, tag = tag}
  end
end
M.band = band
local function normal(ax, ay, bx, by)
  local nx, ny = by - ay, ax - bx
  local n = sqrt(nx * nx + ny * ny)
  if n < .01 then return nil end
  nx, ny = nx / n, ny / n
  if ny > 0 then nx, ny = -nx, -ny end               -- (pointing up the screen: the lit side)
  return nx, ny
end
local function on_screen(x, y) return x > -200 and x < 1480 and y > -200 and y < 920 end
local function rgba(c, a) return {c[1], c[2], c[3], floor(max(0, min(255, a)))} end

-- The round: lit from above, a bright line along its top, dark underneath; the brass case then the
-- copper nose curving to its point. Across it: top edge, the shine, the body, the shadowed edge.
local SHADE = {-1, -.45, .3, 1}
local BRASS = {{60, 44, 20, 255}, {128, 116, 86, 255}, {92, 66, 32, 255}, {30, 20, 8, 255}}
local COPPER = {{62, 34, 18, 255}, {128, 98, 74, 255}, {98, 52, 28, 255}, {32, 16, 8, 255}}
-- (along it, from the base: where each piece starts and how wide it is there)
local PROFILE = {{0, .92, BRASS}, {.05, 1, BRASS}, {.58, 1, COPPER}, {.74, .86, COPPER}, {.88, .58, COPPER}, {1, .08, COPPER}}
M.SMOKE = {112, 112, 115}

-- the draw list for every bullet and trail
function M.ops(cam, fov)
  local ops = {}
  if #M.list == 0 then return ops end
  local project = projector(cam, fov)
  for _, b in ipairs(M.list) do
    local fade = b.done and max(0, 1 - b.done / M.LINGER) or 1
    local s, d = b.s, b.d
    local function at(t) return s[1] + d[1] * t, s[2] + d[2] * t, s[3] + d[3] * t end
    -- the smoke: from the bullet back along its path, soft at its edges, spreading and thinning out,
    -- with a slow wave in it
    local tail = max(b.from, b.head - M.TRAIL)
    local span = b.head - tail
    if span > .05 and fade > .01 then
      local n = 6
      local prev
      for i = 0, n do
        local t = b.head - span * i / n
        local x, y, k = project(at(t))
        if x then
          local back = (b.head - t) / M.TRAIL                  -- 0 at the bullet, 1 at the far end
          local wave = math.sin(b.seed + t * 2.1) * back * .035 * k
          local cur = {x, y + wave, max(1.2, (.015 + .12 * back) * k), (1 - back) ^ 1.3 * fade}
          if prev and (on_screen(prev[1], prev[2]) or on_screen(cur[1], cur[2])) then
            local nx, ny = normal(prev[1], prev[2], cur[1], cur[2])
            if nx then
              local function across(a) local c = rgba(M.SMOKE, 150 * a); return {rgba(M.SMOKE, 0), c, rgba(M.SMOKE, 0)} end
              band(ops, prev[1], prev[2], prev[3], cur[1], cur[2], cur[3], nx, ny, {-1, 0, 1}, across(prev[4]), across(cur[4]), "bullet_trail_smoke")
            end
          end
          prev = cur
        else
          prev = nil
        end
      end
    end
    -- the round itself, until it lands
    if not b.done then
      local L = .2
      local hx, hy, k = project(at(b.head))
      local tx, ty = project(at(max(0, b.head - L)))
      if hx and tx and on_screen(hx, hy) then
        local dx, dy = hx - tx, hy - ty
        local len = sqrt(dx * dx + dy * dy)
        if len < .01 then dx, dy, len = 1, 0, 1 end
        local ux, uy = dx / len, dy / len
        local w = max(3, .02 * k)                                    -- half its width
        local want = max(len, w * 7)                                 -- (a round's shape however it's seen)
        local bx, by = hx - ux * want, hy - uy * want
        local nx, ny = normal(bx, by, hx, hy)
        if nx then
          for i = 1, #PROFILE - 1 do
            local p, q = PROFILE[i], PROFILE[i + 1]
            local ax, ay = bx + ux * want * p[1], by + uy * want * p[1]
            local cx, cy = bx + ux * want * q[1], by + uy * want * q[1]
            band(ops, ax, ay, w * p[2], cx, cy, w * q[2], nx, ny, SHADE, p[3], p[3], i <= 2 and "bullet_round" or "bullet_round_nose")
          end
        end
      end
    end
  end
  return ops
end
return M
