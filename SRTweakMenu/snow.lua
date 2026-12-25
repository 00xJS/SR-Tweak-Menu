-- SR Tweak Menu - Christmas snow: falling snow, a white city, and mud where cars drive through it.
--
-- Everything is done in the game's memory while it's on and put back when it's off; no game file
-- is changed.
--
-- * Falling snow. Rain is three cones round the camera with a drop picture scrolling down them. The
--   rain table (*0x8370D194, 64 bytes a level, count *0x8370D190) holds, for each cone, its speed,
--   picture scale, drop length, opacity and picture. While it snows every level is slow, short
--   drops, and the rain picture (rain_heavy.tga, 256 x 512 DXT3) is drawn over with flakes. The
--   weather is held at Overcast and Rain_density says how much falls. The rain's sound is kept off.
-- * White ground. The city's textures come in packs, one an area (the table at *0x832B9564: 12
--   bytes a pack, +8 the pack in memory, count *0x83710380; in a pack, 72 bytes a texture from +24:
--   +0 its pixels, +4 / +6 / +8 width, height, format, +23 its name). The ones that lie on the
--   ground (snow_textures.lua, measured from the city's geometry) have the two colours of each 4 x 4
--   block turned to snow, by how bright they were, so cracks and kerbs still show. The pixels'
--   order doesn't matter for that. A little is done each update; packs that stream in later are
--   caught by a look round four times a second.
-- * Tracks. The game lays skid marks as pictures cast on the ground (0x82244078: r7 = a 3 x 3
--   matrix, f1 = radius, f2 = strength), one a tyre's width, 128 at most, 15 seconds each. While
--   there's snow every moving car's wheels count as skidding, each mark is stretched along the
--   road (so 128 make a real trail) and lasts longer, the skid picture is mud, and the tyre smoke is
--   the game's own dirt spray.
-- * Paint. An area's materials (level +256: u16 count, +4 the list, 56 bytes each) tint its ground
--   dark in places (parking lots) and say how its water looks; both are changed there.
-- * Ice. A flat sheet over the city's water (snow_ice.lua), made solid by the routine the game builds
--   an area's rain shelters with (0x822500D8), as ordinary ground of the area
--   that has the sea (always loaded). Ground nobody owns holds things up, but people never land on it.
local G = require("game")
local M = {}
local read_u8, read_u16, read_u32, read_f32 = wml.read_u8, wml.read_u16, wml.read_u32, wml.read_f32
local write_u32, write_f32 = wml.write_u32, wml.write_f32
local floor, min, max = math.floor, math.min, math.max

M.ADDR = {
  RAIN_COUNT = 0x8370D190, RAIN_TABLE = 0x8370D194,
  PACKS = 0x832B9564, PACK_COUNT = 0x83710380,
  WHEELS = 0x825528D8,      -- a car's tyre marks and spray (r3 = the car)
  MARKS = 0x825519F0,       -- one wheel's marks since the last ones (f1 strength, f2 size and spacing)
  MARK = 0x82244078,        -- one mark (r7 = matrix, f1 = radius)
  FX_SKID = 0x827AC1B4, FX_DIRT = 0x827AC1B8,
  MARK_LIFE = 0x827D0AD8,   -- milliseconds
  LEVELS = 0x829A97E8,      -- the areas loaded: count, +16 a pointer each
  BITMAPS = 0x832B6024,     -- textures by handle: 20 bytes each, +4 the pack's entry
  SOLID = 0x822500D8, UNSOLID = 0x822503E8,      -- make a fixed body from a mesh / take one away
  SHELTER_TYPE = 0x827E79A8, GROUND_TYPE = 0x827E799C,
  SET_PROPERTY = 0x826CE460,      -- (body, which, value)
  BODIES = 0x82FAF1B8,      -- fixed bodies by handle, 16 bytes each
  ALLOC = 0x8271B570,
  WEATHER_HELD = 0x8370D200,
  RAIN_SOUND = 0x820FDAE8,  -- picks the rain loop and its volume by RAIN_NOW
  RAIN_NOW = 0x8370D178,    -- how much rain is falling, 0 to 1
}
local A = M.ADDR
local DXT1, DXT3, DXT5 = 0x190, 0x191, 0x192

M.on = false
M.ground, M.tracks, M.ice = true, true, true
M.weather = function() return -1 end      -- (the weather to go back to: the menu's World row)
local function log(s) wml.log("snow: " .. s) end

-- ------------------------------------------------------------------ colours
-- Snow for a 16-bit colour: near white with a cold tint, the old brightness left as light shading
-- and a trace of the old colour. weight 1 = covered, less = a dusting.
function M.snow_colour(c, weight)
  local r, g, b = ((c >> 11) & 31) / 31, ((c >> 5) & 63) / 63, (c & 31) / 31
  local l = 0.30 * r + 0.59 * g + 0.11 * b
  local s = 0.86 + 0.14 * l ^ 0.7
  local function mix(old, tint) return old + (s * tint * 0.94 + old * 0.06 - old) * weight end
  r, g, b = mix(r, 0.95), mix(g, 0.98), mix(b, 1.0)
  local function q(v, n) return max(0, min(n, floor(v * n + 0.5))) end
  return (q(r, 31) << 11) | (q(g, 63) << 5) | q(b, 31)
end
local maps = {}
local function map_for(weight)
  local m = maps[weight]
  if not m then
    -- (worked out as each colour first comes up)
    m = setmetatable({}, { __index = function(t, c) local v = M.snow_colour(c, weight); t[c] = v; return v end })
    maps[weight] = m
  end
  return m
end

-- A colour block's two words turned to snow. Which colour is larger decides how a DXT1 block is
-- read, so the order is kept: swapped colours swap the pixels' indices too.
function M.snow_block(colours, bits, map)
  local c0, c1 = colours >> 16, colours & 0xFFFF
  local n0, n1 = map[c0], map[c1]
  if c0 > c1 then
    if n0 < n1 then return (n1 << 16) | n0, bits ~ 0x55555555 end
    if n0 == n1 then if n1 & 31 > 0 then n1 = n1 - 1 else n0 = n0 + 1 end end
  elseif n0 > n1 then
    -- (three colours and a clear one: only the first two swap)
    return (n1 << 16) | n0, bits ~ (0x55555555 & ~((bits >> 1) & 0x55555555))
  end
  return (n0 << 16) | n1, bits
end

-- ------------------------------------------------------------------ the ground
local wanted                      -- name -> weight
local function load_names()
  if wanted then return wanted end
  wanted = {}
  local T = require("snow_textures")
  for n in T.FULL:gmatch("%S+") do wanted[n .. ".tga"] = 1 end
  for n in T.PART:gmatch("%S+") do wanted[n .. ".tga"] = 0.6 end
  for n in T.DECAL:gmatch("%S+") do wanted[n .. ".tga"] = 0.8 end
  return wanted
end

local function name_at(a)
  local t = {}
  for i = 0, 40 do
    local c = read_u8(a + i)
    if c == 0 then break end
    if c < 32 or c > 126 then return "" end
    t[#t + 1] = string.char(c)
  end
  return table.concat(t):lower()
end

-- done[pixels] = { slot, pack, from, ranges, weight, keep = {the old words}, mark = {address, the word there now} }
local done, queue, packs = {}, {}, {}
M.stats = { textures = 0, blocks = 0 }

-- Xenos tiled place of block (bx, by) in a picture bw blocks wide, blocks of 8 or 16 bytes.
local function tiled(bx, by, bw, bytes)
  local aw, log = max(32, (bw + 31) & ~31), bytes == 8 and 3 or 4
  local macro = ((bx >> 5) + (by >> 5) * (aw >> 5)) << (log + 7)
  local micro = ((bx & 7) + ((by & 6) << 2)) << log
  local off = macro + ((micro & ~15) << 1) + (micro & 15) + ((by & 8) << (3 + log)) + ((by & 1) << 4)
  off = (((off & ~511) << 3) + ((off & 448) << 2) + (off & 63) + ((by & 16) << 7)
    + (((((by & 8) >> 2) + (bx >> 3)) & 3) << 6)) >> log
  return off * bytes
end
M.tiled = tiled

-- Where a w x h texture's pixels are, as { from, to } byte ranges. Its smaller copies follow it,
-- each on a multiple of 32 x 32 blocks, the last few together in one. A copy of 64 pixels or less
-- leaves most of its square empty, and the game's packer tucks a second, small texture (a door, a
-- sign) in there, so only the blocks really used are named. `room` = the bytes there are.
local shapes = {}
function M.shape(w, h, bytes, room)
  local key = w .. "x" .. h .. "x" .. bytes .. "x" .. room
  local r = shapes[key]
  if r then return r end
  r = {}
  local at, k = 0, 0
  while true do
    local lw, lh = max(1, w >> k), max(1, h >> k)
    local tail = k > 0 and min(lw, lh) <= 16
    -- (the last copies share the corner of their square: 8 x 8 blocks of it, more if long)
    local bw, bh = (lw + 3) // 4, (lh + 3) // 4
    if tail then bw, bh = max(8, 2 * bw), max(8, 2 * bh) end
    local aw, ah = max(32, (bw + 31) & ~31), max(32, (bh + 31) & ~31)
    local size = aw * ah * bytes
    if k > 0 and at + size > room then break end
    if bw == aw and bh == ah then r[#r + 1] = { at, at + size }
    else
      local offs = {}
      for by = 0, bh - 1 do for bx = 0, bw - 1 do offs[#offs + 1] = tiled(bx, by, bw, bytes) end end
      table.sort(offs)
      for _, o in ipairs(offs) do
        local last = r[#r]
        if last and last[2] == at + o then last[2] = at + o + bytes else r[#r + 1] = { at + o, at + o + bytes } end
      end
    end
    at = at + size
    if tail then break end
    k = k + 1
  end
  shapes[key] = r
  return r
end

-- The textures of a pack that take snow: { pixels, ranges, format, weight }.
function M.pack_textures(pack, size)
  local names, out = load_names(), {}
  local n = read_u16(pack + 20)
  if n == 0 or n > 2000 then return out end
  local starts, seen, list = {}, {}, {}
  for i = 0, n - 1 do
    local e = pack + 24 + i * 72
    local px = read_u32(e)
    if px > pack and px < pack + size then
      if not seen[px] then starts[#starts + 1] = px; seen[px] = 0 end
      seen[px] = seen[px] + 1
      local w = names[name_at(e + 23)]
      if w then list[#list + 1] = { px, read_u16(e + 8), w, read_u16(e + 4), read_u16(e + 6), read_u8(e + 20) & 0x30 } end
    end
  end
  table.sort(starts)
  local after = {}
  for i, px in ipairs(starts) do after[px] = starts[i + 1] or (pack + size) end
  for _, t in ipairs(list) do
    local px, fmt, w, h = t[1], t[2], t[4], t[5]
    -- (0x10 = no smaller copies; one of those sharing an address is the tucked in one: left alone)
    if (fmt == DXT1 or fmt == DXT3 or fmt == DXT5) and w >= 4 and h >= 4 and w <= 2048 and h <= 2048
        and not (seen[px] > 1 and t[6] == 0x10) then
      local room = after[px] - px
      if t[6] == 0x10 then room = 0 end      -- (just the picture itself)
      out[#out + 1] = { px, M.shape(w, h, fmt == DXT1 and 8 or 16, room), fmt, t[3] }
    end
  end
  return out
end

-- Works on job j until `left` blocks are used up; true when it's finished.
local function cover(j, left)
  local step, off = j.fmt == DXT1 and 8 or 16, j.fmt == DXT1 and 0 or 8
  local map, keep, block, n = map_for(j.weight), j.keep, M.snow_block, 0
  while j.range <= #j.ranges and n < left do
    local r = j.ranges[j.range]
    local a, to = j.from + r[1] + j.done, j.from + r[2]
    while a + step <= to and n < left do
      local c = read_u32(a + off)
      keep[#keep + 1] = c
      if c ~= 0 then
        local bits = read_u32(a + off + 4)
        local nc, nb = block(c, bits, map)
        if nc ~= c then write_u32(a + off, nc) end
        if nb ~= bits then write_u32(a + off + 4, nb) end
        if not j.mark and nc ~= c then j.mark = { a + off, nc } end
      end
      a = a + step
      n = n + 1
    end
    if a + step > to then j.range, j.done = j.range + 1, 0 else j.done = a - j.from - r[1] end
  end
  return j.range > #j.ranges, n
end
local function uncover(j)
  local step, off = j.fmt == DXT1 and 8 or 16, j.fmt == DXT1 and 0 or 8
  local map, i, n = map_for(j.weight), 0, #j.keep
  for _, r in ipairs(j.ranges) do
    for a = j.from + r[1] + off, j.from + r[2] - step + off, step do
      i = i + 1
      if i > n then return end
      local c = j.keep[i]
      if c ~= 0 then
        -- (the same rule again tells whether the indices were swapped)
        local _, flip = M.snow_block(c, 0, map)
        write_u32(a, c)
        if flip ~= 0 then
          local bits = read_u32(a + 4)
          write_u32(a + 4, (c >> 16) > (c & 0xFFFF) and bits ~ 0x55555555 or bits ~ (0x55555555 & ~((bits >> 1) & 0x55555555)))
        end
      end
    end
  end
end
local function still_there(j)
  return read_u32(read_u32(A.PACKS) + j.slot * 12 + 8) == j.pack
    and (not j.mark or read_u32(j.mark[1]) == j.mark[2])
end

-- The packs loaded now: new ones (the same on two looks, so not half read) have their ground
-- textures queued; ones that left, or came back fresh to the same spot, are forgotten.
local function look_round()
  local base, count = read_u32(A.PACKS), read_u32(A.PACK_COUNT)
  if not G.addr_ok(base) or count == 0 or count > 4096 then return end
  for px, j in pairs(done) do if not still_there(j) then done[px] = nil end end
  for i = #queue, 1, -1 do if not still_there(queue[i]) then table.remove(queue, i) end end
  for s = 0, count - 1 do
    local size, pack = read_u32(base + s * 12 + 4), read_u32(base + s * 12 + 8)
    local was = packs[s]
    if pack == 0 or not G.addr_ok(pack) or size < 100 or size > 0x4000000 then
      packs[s] = nil
    elseif not was or was.pack ~= pack or was.size ~= size then
      packs[s] = { pack = pack, size = size }
    else
      if not was.list then was.list = M.pack_textures(pack, size) end
      for _, t in ipairs(was.list) do
        if not done[t[1]] then
          local j = { slot = s, pack = pack, from = t[1], ranges = t[2], range = 1, done = 0, fmt = t[3], weight = t[4], keep = {} }
          done[t[1]] = j
          queue[#queue + 1] = j
        end
      end
    end
  end
end
M.look_round = look_round

M.BLOCKS = 6000            -- blocks a turn (about 2 ms)
local function ground_update()
  local left = M.BLOCKS
  while left > 0 and queue[1] do
    local j = queue[1]
    if not still_there(j) then table.remove(queue, 1); done[j.from] = nil
    else
      local finished, n = cover(j, left)
      left = left - n
      M.stats.blocks = M.stats.blocks + n
      if finished then table.remove(queue, 1); M.stats.textures = M.stats.textures + 1 end
    end
  end
end
local function ground_off()
  for _, j in pairs(done) do if still_there(j) then uncover(j) end end
  done, queue, packs = {}, {}, {}
  M.stats.textures, M.stats.blocks = 0, 0
end
M.ground_off = ground_off
function M.waiting() return #queue end
M.update_ground_for_test = ground_update

-- ------------------------------------------------------------------ pictures of our own
-- A texture by name in the loaded packs: its entry, or nil.
local function find_texture(name)
  local base, count = read_u32(A.PACKS), read_u32(A.PACK_COUNT)
  if not G.addr_ok(base) or count > 4096 then return nil end
  for s = 0, count - 1 do
    local pack = read_u32(base + s * 12 + 8)
    if pack ~= 0 and G.addr_ok(pack) then
      local n = read_u16(pack + 20)
      if n > 0 and n <= 2000 then
        for i = 0, n - 1 do
          local e = pack + 24 + i * 72
          if name_at(e + 23) == name and read_u32(e) > pack then return e end
        end
      end
    end
  end
end
M.find_texture = find_texture

-- A picture put over a texture of the game's, kept to put back: pixel(x, y) -> r, g, b, a (0-1).
-- DXT3 and DXT5; each block gets one colour pair along its brightness.
local pictures, drawing = {}, {}
local function draw_picture(name, pixel)
  local e = find_texture(name)
  if not e then return false end
  local px, w, h, fmt = read_u32(e), read_u16(e + 4), read_u16(e + 6), read_u16(e + 8)
  if fmt ~= DXT3 and fmt ~= DXT5 then return false end
  local keep = {}
  pictures[name] = keep
  for by = 0, h // 4 - 1 do
    if by > 0 and by % 2 == 0 then coroutine.yield() end
    for bx = 0, w // 4 - 1 do
      local a = px + tiled(bx, by, w // 4, 16)
      local old = { a, read_u32(a), read_u32(a + 4), read_u32(a + 8), read_u32(a + 12) }
      keep[#keep + 1] = old
      local p, lo, hi, lo_l, hi_l = {}, nil, nil, 9, -1
      for i = 0, 15 do
        local r, g, b, al = pixel(bx * 4 + (i & 3), by * 4 + (i >> 2), w, h)
        local l = r + g + b
        p[i] = { r, g, b, al, l }
        if l < lo_l then lo_l, lo = l, p[i] end
        if l > hi_l then hi_l, hi = l, p[i] end
      end
      local function c565(q) return (floor(q[1] * 31 + .5) << 11) | (floor(q[2] * 63 + .5) << 5) | floor(q[3] * 31 + .5) end
      local c0, c1 = c565(hi), c565(lo)
      local flip = c0 < c1
      if flip then c0, c1 = c1, c0 end
      local bits = 0
      if hi_l - lo_l > .001 then
        for i = 0, 15 do
          local q = floor((hi_l - p[i][5]) / (hi_l - lo_l) * 3 + .5)    -- 0 = brightest .. 3 = darkest
          if flip then q = 3 - q end
          bits = bits | ((q == 0 and 0 or q == 3 and 1 or q + 1) << (2 * i))
        end
      end
      local alpha = {}
      if fmt == DXT3 then
        for row = 0, 3 do
          local v = 0
          for x = 0, 3 do v = v | (floor(p[row * 4 + x][4] * 15 + .5) << (4 * x)) end
          alpha[row + 1] = v
        end
      else
        -- (a0 = 255 > a1 = 0: index 0 = 1, 1 = 0, 2..7 = 6/7 .. 1/7)
        local v = 0
        for i = 0, 15 do
          local q = floor((1 - p[i][4]) * 7 + .5)
          v = v | ((q == 0 and 0 or q == 7 and 1 or q + 1) << (3 * i))
        end
        alpha = { 0x00FF, v & 0xFFFF, (v >> 16) & 0xFFFF, (v >> 32) & 0xFFFF }
      end
      -- (16-bit words, high byte first: two to each 32-bit write, the first one on top)
      write_u32(a, (alpha[1] << 16) | alpha[2]); write_u32(a + 4, (alpha[3] << 16) | alpha[4])
      write_u32(a + 8, (c0 << 16) | c1); write_u32(a + 12, ((bits & 0xFFFF) << 16) | (bits >> 16))
    end
  end
  return true
end
-- Asks for a picture; draw_some does two rows of blocks a call until it's there.
local function put_picture(name, pixel)
  if pictures[name] or drawing[name] then return end
  drawing[name] = coroutine.create(function() draw_picture(name, pixel()) end)
end
local function draw_some()
  for name, co in pairs(drawing) do
    local ok, err = coroutine.resume(co)
    if not ok then log("picture " .. name .. ": " .. tostring(err)) end
    if coroutine.status(co) == "dead" then drawing[name] = nil end
    return
  end
end
local function take_pictures()
  drawing = {}
  for _, keep in pairs(pictures) do
    for _, b in ipairs(keep) do for i = 0, 3 do write_u32(b[1] + i * 4, b[i + 2]) end end
  end
  pictures = {}
end

-- Flakes: soft round dots of a few sizes, wrapping at the picture's edges.
M.FLAKES = 420
local function flake_pixels(w, h)
  local a = {}
  local seed = 20061017
  local function rnd() seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF return (seed >> 8) / 0x7FFFFF end
  for _ = 1, M.FLAKES do
    local cx, cy, r, s = rnd() * w, rnd() * h, 0.35 + 0.75 * rnd() ^ 2, 0.4 + 0.6 * rnd()
    for y = floor(cy - r - 1), floor(cy + r + 1) do
      for x = floor(cx - r - 1), floor(cx + r + 1) do
        local d = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
        local v = s * max(0, min(1, r + .5 - d))
        local i = (y % h) * w + x % w
        if v > (a[i] or 0) then a[i] = v end
      end
    end
  end
  return function(x, y) return 0.94, 0.97, 1, a[y * w + x] or 0 end
end
M.flake_pixels = flake_pixels

-- Mud: two worn ruts running along the road, wetter in the middle, slushy at the sides. Marks overlap
-- by M.OVERLAP of their gap, and there one fades out as the next fades in: with see-through
-- 1 - (1 - a)^t on one and 1 - (1 - a)^(1 - t) on the other the two together are a again, so no
-- seam or square end shows.
M.OVERLAP = 0.5
M.MUD = 0.8                -- how solid the middle is
local function noise(x, y, w, h, cell)
  local function at(i, j)
    i, j = i % (w // cell), j % (h // cell)
    return ((i * 7919 + j * 104729 + i * j * 31 + cell * 17) % 251) / 250
  end
  local gx, gy = x / cell, y / cell
  local i, j = floor(gx), floor(gy)
  local fx, fy = gx - i, gy - j
  fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
  local a, b = at(i, j) + (at(i + 1, j) - at(i, j)) * fx, at(i, j + 1) + (at(i + 1, j + 1) - at(i, j + 1)) * fx
  return a + (b - a) * fy
end
local function mud_pixel(x, y, w, h)
  local u, v = (x + .5) / w, (y + .5) / h
  local n = 0.6 * noise(x, y, w, h, 16) + 0.4 * noise(x, y, w, h, 8)
  local off = math.abs(u - .5) * 2                                       -- 0 middle .. 1 side
  local side = max(0, min(1, (0.86 + 0.08 * n - off) / 0.4))
  side = side * side * (3 - 2 * side)
  local fade = M.OVERLAP / (1 + M.OVERLAP)
  local t = max(0, min(1, (0.5 - math.abs(v - .5)) / fade))
  local rut = 0.5 + 0.5 * math.cos((off - 0.42) * 7)                     -- (darkest along two lines)
  local s = 1.12 - 0.22 * rut * side + 0.16 * (n - .5)
  local slush = (1 - side) * 0.35
  local r, g, b = 0.33 * s, 0.24 * s, 0.165 * s
  r, g, b = r + (0.72 - r) * slush, g + (0.72 - g) * slush, b + (0.73 - b) * slush
  return r, g, b, 1 - (1 - M.MUD * side) ^ t
end
M.mud_pixel = mud_pixel

-- ------------------------------------------------------------------ paint
-- A material: +0 its shader (a small number once loaded), +10 / +12 its textures (12 bytes: which
-- one, handle), +28 / +32 and +40 / +44 its numbers (24 bytes: which one, +8 four floats).
local DIFFUSE = { [0x69B48F91] = true, [0x79A00DFF] = true, [0xE0A95C45] = true, [0x12CB5C0B] = true, [0x8BC20DB1] = true }
local TINT = { [0x03E0B860] = true, [0xCCBA1258] = true, [0x55B343E2] = true }
local WATER_DAY = 0x2EDB7252
-- What frozen water's numbers become: a colour, or a number times its own.
local ICE_LOOK = {
  [WATER_DAY] = { 0.70, 0.80, 0.88 }, [0x5576EBA3] = { 0.26, 0.32, 0.40 },     -- its depth's colour, day and night
  [0xDE91B218] = 1.0,                                                              -- Opacity
  [0x976BD408] = 0.06, [0x19E4D3EB] = 0.06, [0xD54ED375] = 0.04, [0xDF8BDA6C] = 0.04,   -- the four ripples
  [0x8BB974CD] = 0, [0x7FB49C67] = 0,                                               -- and how fast they move
}
local FIXED = { [0xDE91B218] = true }
local painted = {}      -- level -> { mats = its material list, { address, was, now } ... }
local function paint(level)
  local mats = read_u32(level + 256)
  if not G.addr_ok(mats) then return end
  local n, list = read_u16(mats), read_u32(mats + 4)
  if n == 0 or n > 4000 or not G.addr_ok(list) or read_u32(list) > 0xFFFF then return end     -- (still loading)
  local out, names, bitmaps = { mats = mats, ice = M.ice, ground = M.ground }, load_names(), read_u32(A.BITMAPS)
  local function put(a, v)
    out[#out + 1] = { a, read_u32(a), 0 }
    write_f32(a, v)
    out[#out][3] = read_u32(a)
  end
  for i = 0, n - 1 do
    local m = list + i * 56
    local nc, consts = read_u16(m + 40), read_u32(m + 44)
    if nc > 0 and nc < 64 and G.addr_ok(consts) then
      local tints, water = nil, false
      for k = 0, nc - 1 do
        local h = read_u32(consts + k * 24)
        if TINT[h] then tints = tints or {}; tints[#tints + 1] = consts + k * 24 + 8
        elseif h == WATER_DAY then water = true end
      end
      if water and M.ice then
        local lists = { { nc, consts }, { read_u16(m + 28), read_u32(m + 32) } }
        for _, l in ipairs(lists) do
          for k = 0, (l[1] < 64 and G.addr_ok(l[2])) and l[1] - 1 or -1 do
            local a = l[2] + k * 24
            local want = ICE_LOOK[read_u32(a)]
            if type(want) == "table" then for q = 0, 2 do put(a + 8 + q * 4, want[q + 1]) end
            elseif want then for q = 0, 3 do put(a + 8 + q * 4, FIXED[read_u32(a)] and want or read_f32(a + 8 + q * 4) * want) end end
          end
        end
      elseif tints and M.ground then
        local w
        local nt, tex = read_u16(m + 10), read_u32(m + 12)
        for k = 0, (nt < 32 and G.addr_ok(tex)) and nt - 1 or -1 do
          if DIFFUSE[read_u32(tex + k * 12)] then
            local handle = read_u32(tex + k * 12 + 4)
            local e = handle < 0x10000 and read_u32(bitmaps + handle * 20 + 4) or 0
            if G.addr_ok(e) then w = max(w or 0, names[name_at(e + 23)] or 0) end
          end
        end
        if w and w > 0 then
          for _, a in ipairs(tints) do
            for q = 0, 2 do
              local v = read_f32(a + q * 4)
              if v >= 0 and v < 0.95 then put(a + q * 4, v + (0.95 - v) * 0.85 * w) end
            end
          end
        end
      end
    end
  end
  painted[level] = out
end
local function unpaint(level, p)
  if read_u32(level + 256) ~= p.mats then return end
  for i = #p, 1, -1 do if read_u32(p[i][1]) == p[i][3] then write_u32(p[i][1], p[i][2]) end end
end
-- One area an update: the ones loaded are painted, ones that left are forgotten.
local function paint_update()
  local n, there = read_u32(A.LEVELS), {}
  if n > 256 then return end
  local todo
  for i = 0, n - 1 do
    local l = read_u32(A.LEVELS + 16 + i * 4)
    if G.addr_ok(l) then
      there[l] = true
      local p = painted[l]
      if not p or p.mats ~= read_u32(l + 256) or p.ice ~= M.ice or p.ground ~= M.ground or (p[1] and read_u32(p[1][1]) ~= p[1][3]) then
        todo = todo or l
      end
    end
  end
  for l in pairs(painted) do if not there[l] then painted[l] = nil end end
  if todo then
    if painted[todo] then unpaint(todo, painted[todo]); painted[todo] = nil end
    paint(todo)
  end
end
local function paint_off()
  local n, there = read_u32(A.LEVELS), {}
  for i = 0, min(n, 256) - 1 do there[read_u32(A.LEVELS + 16 + i * 4)] = true end
  for l, p in pairs(painted) do if there[l] then unpaint(l, p) end end
  painted = {}
end
function M.painted() local n, v = 0, 0 for _, p in pairs(painted) do n = n + 1; v = v + #p end return n, v end

-- ------------------------------------------------------------------ ice
-- The mesh in game memory: a 40 byte header (corners: count, where; triangles: count, where; bounds),
-- the corners (3 floats), the triangles (3 numbers) and the search tree.
local ice_mem, ice, ice_failed
local function ice_mesh(ctx)
  if ice_mem then return ice_mem end
  local D = require("snow_ice")
  local v, t, tree = {}, {}, D.TREE:gsub("%s", "")
  for n in D.VERTS:gmatch("[%-%d%.e]+") do v[#v + 1] = tonumber(n) end
  for n in D.TRIS:gmatch("%d+") do t[#t + 1] = tonumber(n) end
  local bytes = 64 + #v * 4 + #t * 4 + #tree // 2 + 128
  local mem = G.call(ctx, A.ALLOC, { 0, bytes, 0x3000, 4 })
  if not G.addr_ok(mem) then return nil end
  local at_v = mem + 64
  local at_t = at_v + #v * 4
  local at_tree = (at_t + #t * 4 + 63) & ~63
  local lo, hi = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
  for i, x in ipairs(v) do
    write_f32(at_v + (i - 1) * 4, x)
    local k = (i - 1) % 3 + 1
    lo[k], hi[k] = min(lo[k], x), max(hi[k], x)
  end
  for i, x in ipairs(t) do write_u32(at_t + (i - 1) * 4, x) end
  tree = tree .. ("0"):rep((8 - #tree % 8) % 8)
  for i = 0, #tree // 8 - 1 do write_u32(at_tree + i * 4, tonumber(tree:sub(i * 8 + 1, i * 8 + 8), 16)) end
  write_u32(mem, #v // 3); write_u32(mem + 4, at_v); write_u32(mem + 8, #t // 3); write_u32(mem + 12, at_t)
  for k = 1, 3 do write_f32(mem + 12 + k * 4, lo[k]); write_f32(mem + 24 + k * 4, hi[k]) end
  ice_mem = { header = mem, tree = at_tree }
  return ice_mem
end
local function ice_there() return ice and read_u32(A.BODIES + ice.handle * 16) == ice.body end
local function ice_on(ctx)
  if ice_there() or ice_failed then return end
  ice = nil
  -- (not over your head: it waits until you're out of the water)
  local p = G.player()
  if p == 0 or (read_u8(p + 124) & 0x80) ~= 0 then return end
  local mem = ice_mesh(ctx)
  if not mem then ice_failed = true; log("ice: no memory for it") return end
  -- (owned by the area that has the sea, always loaded: people only land on ground that's some area's)
  local owner
  for i = 0, min(read_u32(A.LEVELS), 256) - 1 do
    local l = read_u32(A.LEVELS + 16 + i * 4)
    if G.addr_ok(l) and read_u32(l + 372) >= 20 then owner = read_u8(l + 8) end
  end
  if not owner then return end
  local kind = read_u32(A.SHELTER_TYPE)
  write_u32(A.SHELTER_TYPE, read_u32(A.GROUND_TYPE))
  local handle = G.call(ctx, A.SOLID, { mem.tree, mem.header, 1, owner })
  write_u32(A.SHELTER_TYPE, kind)
  if handle > 4095 then ice_failed = true; log("ice: the game has no room for it") return end
  ice = { handle = handle, body = read_u32(A.BODIES + handle * 16) }
  -- (what it's made of, said outright: else it's looked up in the area's own meshes)
  G.call(ctx, A.SET_PROPERTY, { ice.body, 5, 0 })
  log(string.format("the water is frozen (body %d)", handle))
end
local function ice_off(ctx)
  if ice_there() and ctx then G.call(ctx, A.UNSOLID, { ice.handle }); log("the water is water again") end
  ice, ice_failed = nil, nil      -- (switched on again, it tries again)
end
function M.frozen() return ice_there() and ice or nil end

-- ------------------------------------------------------------------ falling snow
-- Each cone of a rain level: +0 speed, +4 picture scale, +8 drop length, +12 opacity, +16 picture.
local CONES = { 4, 24, 44 }
M.FALL = { speed = 0.02, scale = 1.0, length = 0.15, opacity = 1.0 }
local rain_kept
local function rain_on()
  local base, n = read_u32(A.RAIN_TABLE), read_u32(A.RAIN_COUNT)
  if not G.addr_ok(base) or n == 0 or n > 64 then return false end
  if rain_kept and rain_kept.base ~= base then rain_kept = nil end
  if not rain_kept then
    rain_kept = { base = base }
    for i = 0, n - 1 do
      for _, c in ipairs(CONES) do
        for k = 0, 4 do local a = base + i * 64 + c + k * 4; rain_kept[a] = read_u32(a) end
      end
    end
  end
  -- (the heaviest level's picture is the one drawn over; every cone of every level uses it)
  local pic = M.flake_handle
  if not pic then
    for i = 0, n - 1 do if read_f32(base + i * 64) >= 0.9 then pic = rain_kept[base + i * 64 + 60] end end
    M.flake_handle = pic
  end
  for i = 0, n - 1 do
    for k, c in ipairs(CONES) do
      local a = base + i * 64 + c
      write_f32(a, M.FALL.speed * (0.85 + 0.15 * k)); write_f32(a + 4, M.FALL.scale); write_f32(a + 8, M.FALL.length)
      write_f32(a + 12, M.FALL.opacity)
      if pic then write_u32(a + 16, pic) end
    end
  end
  return true
end
local function rain_off()
  if not rain_kept then return end
  if read_u32(A.RAIN_TABLE) == rain_kept.base then
    for a, v in pairs(rain_kept) do if a ~= "base" then write_u32(a, v) end end
  end
  rain_kept, M.flake_handle = nil, nil
end

-- ------------------------------------------------------------------ tracks
M.TRACK_LENGTH = 1.8       -- metres a mark covers along the road
M.TRACK_LIFE = 90000       -- milliseconds
M.TRACK_STRENGTH = 1.0
local SUB, WHEEL_COUNT, SKID, IS_CAR = 220, 44064, 44100, 50080
local tracking = false     -- inside a car's wheel routine with snow on
local laying               -- { width } while one wheel's marks are laid
local last_spot = {}       -- car -> x, z, when: how fast it goes

local function moving(v)
  local x, z, now = read_f32(v + 20), read_f32(v + 28), os.clock()
  local s = last_spot[v]
  if not s then last_spot[v] = { x, z, now, 0 } return false end
  local dt = now - s[3]
  if dt >= 0.1 then
    s[4] = math.sqrt((x - s[1]) ^ 2 + (z - s[2]) ^ 2) / dt
    s[1], s[2], s[3] = x, z, now
  end
  return s[4] > 1.0 and s[4] < 150
end

function M.install()
  -- Snow is quiet: the rain loop is told there's no rain.
  G.hook(A.RAIN_SOUND, function(ctx)
    if not M.on then return ctx:call_original() end
    local rain = read_u32(A.RAIN_NOW)
    write_u32(A.RAIN_NOW, 0)
    ctx:call_original()
    write_u32(A.RAIN_NOW, rain)
  end)
  G.hook(A.WHEELS, function(ctx)
    local v = ctx:r(3) & 0xFFFFFFFF
    if not (M.on and M.tracks) or not G.pointer_ok(v) or read_u8(v + SUB + IS_CAR) ~= 1 then return ctx:call_original() end
    local n = read_u32(v + SUB + WHEEL_COUNT)
    if n == 0 or n > 8 then return ctx:call_original() end
    -- (one that's hardly moving lays none: the game's own short marks would be squares of mud)
    local strength = moving(v) and M.TRACK_STRENGTH or 0
    local was = {}
    for i = 0, n - 1 do
      local a = v + SUB + SKID + i * 4
      was[i] = read_u32(a)
      write_f32(a, strength)
    end
    local fx = read_u32(A.FX_SKID)
    write_u32(A.FX_SKID, read_u32(A.FX_DIRT))
    tracking = true
    ctx:call_original()
    tracking = false
    write_u32(A.FX_SKID, fx)
    for i = 0, n - 1 do write_u32(v + SUB + SKID + i * 4, was[i]) end
  end)
  -- (f2 is the tyre's width: the marks' size, and how far apart they are)
  G.hook(A.MARKS, function(ctx)
    if not tracking then return ctx:call_original() end
    local width = ctx:f(2)
    laying = { width = width > .05 and width < 1.5 and width or .25 }
    ctx:set_f(2, M.TRACK_LENGTH)
    ctx:call_original()
    laying = nil
  end)
  -- (each mark: a little longer than the gap between them, squeezed back to the tyre's width. The
  -- caller uses its matrix again for the next one, so a copy is changed.)
  G.hook(A.MARK, function(ctx)
    if not laying then return ctx:call_original() end
    local m, r1 = ctx:r(7) & 0xFFFFFFFF, ctx:r(1)
    local copy = (r1 - 0x1800) & 0xFFFFFFF0
    local radius = M.TRACK_LENGTH * (1 + M.OVERLAP) / 2
    local squeeze = radius * 2 / (laying.width * 1.3)
    for i = 0, 8 do write_f32(copy + i * 4, read_f32(m + i * 4) * ((i < 3) and squeeze or 1)) end
    ctx:set_r(7, copy)
    ctx:set_f(1, radius)
    ctx:call_original()
    ctx:set_r(7, m)
  end)
end

local life_kept
local function tracks_on()
  put_picture("ds_skidmark01.tga", function() return mud_pixel end)
  if not life_kept then life_kept = read_u32(A.MARK_LIFE) end
  write_u32(A.MARK_LIFE, M.TRACK_LIFE)
end
local function tracks_off()
  if life_kept then write_u32(A.MARK_LIFE, life_kept); life_kept = nil end
end

-- ------------------------------------------------------------------ on and off
M.DENSITY = { 0.35, 0.65, 1.0 }
M.amount = 2
local started, waiting, next_look, shown = false, false, 0, nil

function M.start(ctx)
  if M.weather() < 0 then G.script(ctx, "set_weather(5, true)") end      -- Overcast, unless the World row picked one
  G.console(ctx, "trees_show_leaves off")
  put_picture("rain_heavy.tga", function() return flake_pixels(256, 512) end)
  started, shown, next_look = true, nil, 0
  log("on")
end
function M.stop(ctx)
  if not started then return end
  started, waiting = false, false
  M.on = false
  rain_off(); tracks_off(); take_pictures(); ground_off(); paint_off(); ice_off(ctx)
  last_spot = {}
  if ctx then
    G.console(ctx, "Rain_density")
    G.console(ctx, "trees_show_leaves on")
    G.script(ctx, string.format("set_weather(%d, true)", M.weather()))
  end
  log("off")
end
-- Every update while it's switched on and a world is up.
function M.update(ctx)
  if not G.scripts_ready then            -- (a load: the weather and the falling snow are set again after it)
    if started then waiting = true end
    M.on = false
    return
  end
  if not started or waiting then waiting = false; M.start(ctx) end
  M.on = true
  local now = os.clock()
  if now >= next_look then
    next_look = now + 0.25
    rain_on()
    if M.tracks then tracks_on() else tracks_off() end
    if M.ground then look_round() elseif next(done) then ground_off() end
    if shown ~= M.amount then
      shown = M.amount
      G.console(ctx, string.format("Rain_density %.2f", M.DENSITY[M.amount] or .65))
    end
    if M.ice then ice_on(ctx) else ice_off(ctx) end
    -- (the Weather row put back on Default lets the weather go: overcast again)
    if M.weather() < 0 and read_u8(A.WEATHER_HELD) == 0 then G.script(ctx, "set_weather(5, true)") end
    for v, s in pairs(last_spot) do if now - s[3] > 5 then last_spot[v] = nil end end
  end
  draw_some()
  paint_update()
  if M.ground then ground_update() end
end

-- ------------------------------------------------------------------ menu rows (World > Christmas snow)
function M.setup(F)
  local S = wml.setting
  local function on() return F.items.christmas_snow.v end
  M.weather = function() return (F.items.weather and F.items.weather.v or 1) - 2 end
  F.add_rows("World", "weather", {
    { id = "christmas_snow", label = "Christmas snow", kind = "toggle", needs = "none", v = S("christmas_snow", false),
      help = "Snow falls on a white Stilwater, and cars leave muddy tracks through it. The ground turns white over a few seconds.",
      update = function(ctx)
        M.amount = F.items.snow_amount.v
        M.ground, M.tracks, M.ice = F.items.snow_ground.v, F.items.snow_tracks.v, F.items.snow_ice.v
        M.update(ctx)
      end,
      off = function(ctx) M.stop(ctx) end },
    { id = "snow_amount", label = "Snowfall", kind = "value", needs = "none", default = 2, min = 1, max = 3, step = 1,
      v = S("snow_amount", 2), oneshot = true, hidden = function() return not on() end,
      fmt = function(v) return ({ "Light", "Steady", "Heavy" })[v] or tostring(v) end,
      help = "How much snow is in the air." },
    { id = "snow_ground", label = "White ground", kind = "toggle", needs = "none", v = S("snow_ground", true),
      hidden = function() return not on() end, update = function() end,
      help = "Roads, sidewalks, grass and flat roofs under snow. Off: snow only falls." },
    { id = "snow_tracks", label = "Muddy tracks", kind = "toggle", needs = "none", v = S("snow_tracks", true),
      hidden = function() return not on() end, update = function() end,
      help = "Cars near you cut through to the mud and throw dirt. The oldest tracks fade." },
    { id = "snow_ice", label = "Frozen water", kind = "toggle", needs = "none", v = S("snow_ice", true),
      hidden = function() return not on() end, update = function() end,
      help = "The river, sea, lakes and ponds freeze over: walk and drive on them. If you're swimming, it freezes once you're out." },
  })
end

return M
