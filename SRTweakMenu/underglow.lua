-- SR Tweak Menu - Underglow: a glow of any colour on the road under a car.
--
-- Saints Row 1 never had it: none of the chop shop's 66 kinds of parts and colours is a light under
-- the car. This one is made of the game's own moving lights, the kind its headlights are. The game
-- empties its list of them before every picture and fills it again (0x8244D878 is the last to add
-- any). Nothing has to be put back: a light that isn't added again is gone, and no game file or save
-- is touched.
--
-- The lights burn inside the car's floor and shine all round. Only the car's underside faces them
-- and the car itself hides the road straight below, so the glow lies on the road round the car and
-- never on its paint, seen from above as well. They turn with the car: slopes, jumps, three wheels.
--
-- A picture holds 16 lights: the moon, then the moving ones, the nearest to the camera first, and what
-- is left goes to the street lamps. A glow among them would put out a street lamp in a busy street. So
-- the game first chooses without ours (M.choose), and the glow only gets places that stayed empty.
-- Your car has two lights (one under each half); with Every car near you each has one, six cars at most.
local G = require("game")
local M = {}
local read_u8, read_u32, read_f32 = wml.read_u8, wml.read_u32, wml.read_f32
local write_u32, write_f32 = wml.write_u32, wml.write_f32
local min, max, floor = math.min, math.max, math.floor

M.ADDR = {
  LAST_OF_THEM = 0x8244D878,                      -- the flashes of guns, added last
  LIST = 0x83950700, COUNT = 0x8370DC28,          -- the lights added: 72 bytes each, 64 at most
  CHOOSE = 0x8212B550,                            -- picks the 16 for this picture
  CHOSEN = 0x83734D88, CHOSEN_COUNT = 0x8370D0D8, -- those: 420 bytes each, the light first, +0x54 how many planes
  VEHICLES = 0x83289904,                          -- every vehicle, a ring: next at +50308, its info at +50324
}
local A = M.ADDR
local MOST, SIZE, PLACES, PLACE = 64, 72, 16, 420
local STREET = 0x100          -- shines on the street and on metal, not on people
local OURS = 0xC0A7           -- our lights' names (the game's are C0000000 and up, the film kit's C0A5 and C0A6)
M.REACH, M.NEAR = 3.8, .6     -- metres until it is dark, metres at full strength
M.CARS, M.FAR = 6, 60         -- Every car near you: how many, how far from the camera
M.POWER = { 1.5, 2.5, 4, 5, 6 }     -- seen in the game: 4 looks best, above 6 purple turns pink; white and yellow take a quarter less
M.COLOURS = {
  { "Purple", .5, .07, 1 }, { "Blue", .06, .2, 1 }, { "Cyan", .05, .8, 1 }, { "Green", .1, 1, .15 },
  { "Yellow", .75, .54, .04 }, { "Orange", 1, .35, .03 }, { "Red", 1, .05, .04 }, { "Pink", 1, .12, .55 },
  { "White", .75, .75, .75 }, { "Rainbow" },
}
M.RAINBOW = 8                 -- seconds once round: slow, nothing flashes

-- Length of a car, and how far its floor is below its own middle, in metres (measured from the models).
local SIZES = {}
for n, l, y in ([[
sp_derbycar02 4.7 -0.90 suv_4dr_03 4.3 -0.83 car_2dr_compact01 4.4 -0.48 car_2dr_compact03 4.2 -0.66
car_2dr_compact04 3.5 -0.60 car_2dr_compact05 3.8 -0.63 car_2dr_compact06 4.5 -0.76
car_2dr_exolux01 5.4 -0.63 car_2dr_exoticsports01 4.8 -0.49 car_2dr_exoticsports02 5.0 -0.48
car_2dr_exoticsports03 5.0 -0.30 car_2dr_exoticsports04 4.4 -0.55 car_2dr_luxury01 4.5 -0.33
car_2dr_luxury02 5.3 -0.40 car_2dr_luxury04 4.4 -0.61 car_2dr_muscle01 4.9 -0.10 car_2dr_muscle02 5.2 -0.56
car_2dr_muscle03 5.5 -0.60 car_2dr_sports03 5.0 -0.62 car_2dr_sports04 5.4 -0.56 car_2dr_sports05 5.4 -0.63
car_2dr_standard02 5.5 -0.63 car_2dr_standard03 4.8 -0.62 car_2dr_standard04 5.6 -0.61
car_4dr_classic01 5.5 -0.59 car_4dr_exoticluxury01 5.4 -0.63 car_4dr_irs01 5.3 -0.88
car_4dr_lowrider01 6.0 -0.63 car_4dr_luxury01 4.8 -0.67 car_4dr_luxury03 4.8 -0.73 car_4dr_luxury04 4.7 -0.64
car_4dr_luxury05 5.0 -0.66 car_4dr_police01 5.5 -0.89 car_4dr_sports01 4.7 -0.47 car_4dr_standard02 5.0 -0.87
car_4dr_standard03 4.5 -0.66 car_4dr_standard05 4.8 -0.90 car_4dr_standard08 4.3 -0.59
car_4dr_std01 5.2 -0.79 car_4dr_std06 5.8 -0.47 car_4dr_taxi01 5.3 -0.64 heli_4dr_police01 20.2 -2.26
minivan_4dr_01 5.1 -0.69 minivan_4dr_02 5.2 -0.82 sp_ambulance01 6.7 -0.98 sp_backhoe01 6.7 -1.57
sp_bagcart01 4.2 -1.06 sp_bagtrailer01 3.6 -0.44 sp_bulldozer01 9.7 -2.23 sp_charterbus02 13.4 -1.43
sp_charterbus03 13.4 -0.56 sp_derbycar01 6.6 -0.59 sp_dlvry_truck01 6.4 -0.85 sp_eltrain_01 12.8 -2.16
sp_forklift01 4.3 -0.93 sp_hearse01 5.1 -0.55 sp_limo01 7.5 -0.59 sp_limosuv01 8.0 -0.80
sp_limosuv02 8.2 -0.72 sp_metermaid01 2.7 -0.67 sp_trailer_box01 16.2 -1.24 sp_trailer_carri01 18.8 -1.08
sp_trailer_tank1 15.2 -1.05 suv_4dr_04 4.9 -0.70 suv_4dr_05 5.3 -0.90 suv_4dr_fbi01 6.1 -0.59
suv_4dr_luxury01 5.8 -1.03 suv_4dr_luxury05 5.5 -0.89 suv_4dr_luxury06 4.7 -0.77
truck_2dr_airport01 9.2 -1.75 truck_2dr_armored01 6.7 -1.58 truck_2dr_classic01 5.4 -0.93
truck_2dr_garbage01 8.4 -1.90 truck_2dr_mail01 3.5 -0.96 truck_2dr_mover01 9.7 -1.03
truck_2dr_pickup02 5.5 -0.81 truck_2dr_pickup03 5.4 -0.80 truck_2dr_semi01 8.9 -1.86
truck_2dr_semi02 9.4 -2.31 van_2dr_riot01 7.1 -1.63 van_4dr_01 6.2 -0.93 van_4dr_news01 6.0 -1.22
wagon_4dr_01 5.0 -0.71 wagon_4dr_sprt01 4.6 -0.72
]]):gmatch("(%S+) (%S+) (%S+)") do SIZES[n] = { tonumber(l), tonumber(y) } end
local USUAL = { 4.7, -.65 }

local cars = {}               -- what glows: { v, h, size }
M.cars = function() return cars end
local on, everyone, colour, power = false, false, 1, 3

local function text(a)
  local t = {}
  for i = 0, 47 do
    local c = read_u8(a + i)
    if c == 0 then break end
    t[#t + 1] = string.char(c)
  end
  return table.concat(t):lower()
end
local names = {}
local function name_of(v)
  local info = read_u32(v + 50324)
  if not G.pointer_ok(info) then return "" end
  if not names[info] then
    local p = read_u32(info + 96)
    names[info] = G.pointer_ok(p) and text(p) or text(info + 96)
  end
  return names[info]
end
local function glows(v)       -- (no helicopter, no trailer)
  local n = name_of(v)
  return not (n:find("^heli") or n:find("trailer"))
end
local function entry(v, h) return { v = v, h = h, size = SIZES[name_of(v)] or USUAL } end

-- the nearest cars to the camera, looked up a few times a second
local function near_you()
  local head = read_u32(A.VEHICLES)
  local L = {}
  if not G.pointer_ok(head) then return L end
  local cx, cy, cz = G.vec(G.CAMERA + 44)
  local v = head
  for _ = 1, 512 do
    local x, y, z = G.vec(v + 20)
    local d = (x - cx) ^ 2 + (y - cy) ^ 2 + (z - cz) ^ 2
    if d < M.FAR ^ 2 and glows(v) then L[#L + 1] = { d, v } end
    v = read_u32(v + 50308)
    if v == head or not G.pointer_ok(v) then break end
  end
  table.sort(L, function(a, b) return a[1] < b[1] end)
  local R = {}
  for i = 1, min(M.CARS, #L) do R[i] = entry(L[i][2], read_u32(L[i][2] + 68)) end
  return R
end

-- every game update while it's on. Your car keeps its glow when you get out, until you take another.
local next_look, mine = 0, nil
function M.update(p, v)
  on = true
  if v ~= 0 then
    local h = read_u32(p + G.P.VEHICLE)
    if not (mine and mine.v == v and mine.h == h) and glows(v) then mine = entry(v, h) end
  end
  if not everyone then
    cars, next_look = { mine }, 0
  elseif os.clock() >= next_look then
    next_look = os.clock() + .3
    cars = near_you()
  end
end
function M.stop() on = false; cars, mine, next_look = {}, nil, 0 end

function M.rgb(which, now, shift)
  local c = M.COLOURS[which] or M.COLOURS[1]
  if c[2] then return c[2], c[3], c[4] end
  local h = (now / M.RAINBOW + shift) % 1 * 6
  local function part(at) local d = math.abs((h - at + 3) % 6 - 3); return max(.04, min(1, 2 - d)) end
  return part(0), part(2), part(4)
end

M.GIVES_WAY = 25              -- metres: a headlight farther away than that may give its place to your car's glow

local function add(n, x, y, z, r, g, b)
  local a = A.LIST + n * SIZE
  write_u32(a, 0); write_u32(a + 4, OURS << 16 | n); write_u32(a + 8, STREET); write_u32(a + 12, 0)
  for i, f in ipairs({ x, y, z, 0, -1, 0, r, g, b, M.NEAR, M.REACH, 0, 0, 0 }) do write_f32(a + 12 + i * 4, f) end
end

-- this picture's lights, the most important first: { x, y, z, r, g, b }
local lit, one = {}, nil      -- (one = your car's glow as a single light, for when there is only one place)
function M.shine()
  lit, one = {}, nil
  if not on then return end
  local now = os.clock()
  for _, c in ipairs(cars) do
    local v = c.v
    if G.vehicle_alive(v, c.h) then
      local x, y, z = G.vec(v + 20)
      local ux, uy, uz = G.vec(v + 44)
      local ax, ay, az = G.vec(v + 56)
      local r, g, b = M.rgb(colour, now, everyone and (c.h & 0xFFFF) * .37 or 0)
      local function at(s, up) return { x + ax * s + ux * up, y + ay * s + uy * up, z + az * s + uz * up, r * power, g * power, b * power } end
      local mid, half = at(0, c.size[2] + .45), .28 * c.size[1]
      if everyone then lit[#lit + 1] = mid
      else lit, one = { at(half, c.size[2] + .25), at(-half, c.size[2] + .25) }, mid end
    end
  end
end

local function rows(a) local t = {}; for i = 0, SIZE - 4, 4 do t[#t + 1] = read_u32(a + i) end; return t end
local function put_rows(a, t) for i, w in ipairs(t) do write_u32(a + (i - 1) * 4, w) end end
-- a light's name and place, to know it again
local function mark(a) return table.concat({ read_u32(a + 4), read_u32(a + 16), read_u32(a + 24) }, " ") end

-- the farthest headlight or other moving light among the chosen (never the moon or a street lamp:
-- those aren't in the game's list): its number in the list
local function far_one(n, count)
  local cx, cy, cz = G.vec(G.CAMERA + 44)
  local best, which = M.GIVES_WAY ^ 2, nil
  local chosen = {}
  for i = 0, n - 1 do chosen[mark(A.CHOSEN + i * PLACE)] = true end
  for j = 0, count - 1 do
    local a = A.LIST + j * SIZE
    local x, y, z = G.vec(a + 16)
    local d = (x - cx) ^ 2 + (y - cy) ^ 2 + (z - cz) ^ 2
    if d > best and chosen[mark(a)] then best, which = d, j end
  end
  return which
end

-- how many cars may glow: fewer at once when places run out, more only after a second with room, so
-- that they don't go on and off
local allowed, tight = 99, 0
local function calm(k)
  local now = os.clock()
  if k <= allowed then
    if k < #lit then allowed, tight = k, now end
  elseif now - tight > 1 or now < tight then allowed = k end
  return min(k, allowed)
end

-- The game has chosen its lights without ours, r3 and r4 are what it was called with. It chooses once
-- more with as many of ours as there are empty places, so all the others come out as before.
function M.choose(ctx, r3, r4)
  if not on or #lit == 0 then return end
  local n, count = read_u32(A.CHOSEN_COUNT), read_u32(A.COUNT)
  if n == 0 or n > PLACES or count > MOST then return end
  local flags = {}
  for i = 0, n - 1 do local a = A.CHOSEN + i * PLACE; flags[mark(a)] = read_u32(a + 8) end
  local L, taken, left = lit, {}, count
  local room = min(PLACES - n, MOST - count)
  while not everyone and room < #L do
    local j = far_one(n, left)
    if not j then break end
    left = left - 1
    taken[#taken + 1] = { j, rows(A.LIST + j * SIZE) }
    put_rows(A.LIST + j * SIZE, rows(A.LIST + left * SIZE))
    room = room + 1
  end
  if everyone then room = calm(min(room, #L)) elseif room == 1 then L = { one } end
  local k = min(room, #L)
  if k > 0 then
    local keep = {}
    for i = 1, k do keep[i] = rows(A.LIST + (left + i - 1) * SIZE); add(left + i - 1, table.unpack(L[i])) end
    write_u32(A.COUNT, left + k)
    ctx:set_r(3, r3); ctx:set_r(4, r4)
    ctx:call_original()
    for i = 1, k do put_rows(A.LIST + (left + i - 1) * SIZE, keep[i]) end
    -- Only four lights may throw shadows, and the game counts ours too although they throw none.
    -- For each piece of road it also asks whether it lies inside the planes round "what of the picture
    -- this light can light". That only saves work; ours have none, so their reach alone decides.
    for i = 0, min(PLACES, read_u32(A.CHOSEN_COUNT)) - 1 do
      local a = A.CHOSEN + i * PLACE
      if read_u32(a + 4) >> 16 == OURS then write_u32(a + 0x54, 0)
      elseif flags[mark(a)] then write_u32(a + 8, flags[mark(a)]) end
    end
  end
  for i = #taken, 1, -1 do put_rows(A.LIST + taken[i][1] * SIZE, taken[i][2]) end
  write_u32(A.COUNT, count)
end

-- a fault switches the glow off, never the game's own lights
local function guarded(fn)
  return function(ctx)
    local r3, r4 = ctx:r(3), ctx:r(4)
    ctx:call_original()
    if M.failed then return end
    local ok, err = pcall(fn, ctx, r3, r4)
    if not ok then M.failed = true; wml.log("underglow: off for this session: " .. tostring(err)) end
  end
end
function M.install()
  M.ready = G.hook(A.LAST_OF_THEM, guarded(M.shine))
  G.hook(A.CHOOSE, guarded(M.choose))
end

-- ------------------------------------------------------------------ menu rows (Vehicles > Look)
function M.setup(F)
  local S = wml.setting
  local options, start = {}, 1
  for i, c in ipairs(M.COLOURS) do
    options[i] = c[1]
    if c[1]:lower() == tostring(S("underglow_color", "purple")):lower() then start = i end
  end
  local function hidden() return not F.items.underglow.v end
  F.add_rows("Vehicles", "brake_lights", {
    { id = "underglow", label = "Underglow", kind = "toggle", needs = "none", v = S("underglow", false),
      help = "A colored glow on the road under your car. Best at night. It stays on the car when you get out, until you take another.",
      change = function() if not M.ready or M.failed then return "Underglow isn't available here" end end,
      update = function(ctx, p, v)
        everyone, colour, power = F.items.underglow_cars.v == 2, F.items.underglow_color.v, M.POWER[F.items.underglow_bright.v] or 3
        if p ~= 0 then M.update(p, v) end
      end,
      off = function() M.stop() end },
    { id = "underglow_color", label = "Underglow color", kind = "choice", needs = "none", options = options, v = start, hidden = hidden,
      help = "Rainbow goes slowly through all of them." },
    { id = "underglow_bright", label = "Underglow brightness", kind = "value", needs = "none", default = 3, min = 1, max = #M.POWER, step = 1,
      v = S("underglow_brightness", 3), oneshot = true, hidden = hidden, fmt = function(v) return string.format("%d", v) end,
      help = "1 is a hint, 5 is a show car." },
    { id = "underglow_cars", label = "Underglow on", kind = "choice", needs = "none", options = { "Your car", "Every car near you" },
      v = S("underglow_every_car", false) and 2 or 1, hidden = hidden,
      help = "Every car near you: the six closest to the camera, fewer where many street lamps and headlights are lit." },
  })
end

return M
