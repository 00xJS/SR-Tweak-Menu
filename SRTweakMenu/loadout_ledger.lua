-- SR Tweak Menu - Limited Weapons & Cash Storage: the books. Pure Lua: no game
-- memory and no files, so all of it is tested offline (tools/test_loadout.lua).
--
-- state = {
--   stash = cents in the safe,
--   trunk = { weapon, ... },   -- the same trunk from any vehicle
--   cache = { weapon, ... },   -- put away at the crib, with their ammo
--   saves = { { crc, time, stash, trunk, cache }, ... },   -- oldest first
-- }
-- weapon = { name, rounds, reserve }
--
-- Each save is its own: a save can't hold this itself, so every save gets a
-- snapshot under the CRC the save file starts with, and loading it brings that
-- snapshot back. A save with no snapshot, or a new game, starts empty. Nothing
-- carries from one save to another.

local L = { TRUNK_CAPACITY = 4, MAX_SAVES = 1024, MAX_CASH = 2000000000 }

-- The game keeps one weapon per class and swaps on pickup (seen in play for
-- pistols, SMGs, shotguns and melee; rifles, sniper and rocket by the same rule).
L.GROUP = {
  beretta = "pistol", glock = "pistol", magnum = "pistol", ["desert eagle"] = "pistol", desert_eagle_gold = "pistol",
  tec9 = "smg", tec9b = "smg", mac10 = "smg",
  pump_action_shotgun = "shotgun", twelve_gauge = "shotgun", spas12 = "shotgun", spas12b = "shotgun",
  ak47 = "rifle", m16 = "rifle", sniper_rifle = "sniper", rpg_launcher = "rocket", rpg_laser = "rocket",
  knife = "melee", nightstick = "melee", tire_iron = "melee", pimpcane = "melee", baseball_bat = "melee", pimp_slap = "melee",
}
L.LABEL = {
  beretta = "Vice 9", glock = "NR4", magnum = ".44 Shepherd", ["desert eagle"] = "GDHC .50", desert_eagle_gold = "Gold GDHC .50",
  tec9 = "T3K Urban", tec9b = "T3K Urban", mac10 = "SKR-7 Spree",
  pump_action_shotgun = "Tombstone", twelve_gauge = "12 Gauge", spas12 = "AS12 Riot", spas12b = "AS12 Riot",
  ak47 = "K6 Krukov", m16 = "AR-40 Xtnd", sniper_rifle = "McManus", rpg_launcher = "RPG", rpg_laser = "Platinum RPG",
  knife = "Knife", nightstick = "Nightstick", tire_iron = "Crowbar", pimpcane = "Pimp Cane", baseball_bat = "Baseball Bat", pimp_slap = "Pimp Slap",
  grenade = "Grenades", molotov = "Molotovs", pipe_bomb = "Pipe Bombs",
  chicken_bazooms = "Chicken Bazooms", burgera = "The Twins", the_fist = "The Fist", large_softdrink = "Big Swallow",
  lockpick = "Lockpick",
  slim_jim = "Slim Jim",
}
function L.label(name) return L.LABEL[name] or name end

-- Kilograms. Within each class the lightest comes first; the NR4 is the lightest
-- sidearm, the GDHC the heaviest, and the RPG the heaviest of everything.
L.WEIGHT = {
  knife = 0.3, nightstick = 0.5, pimpcane = 0.7, tire_iron = 0.8, baseball_bat = 1.0, pimp_slap = 1.2,
  glock = 0.7, tec9 = 1.2, tec9b = 1.2, beretta = 1.3, mac10 = 1.6, magnum = 1.8, ["desert eagle"] = 2.1, desert_eagle_gold = 2.1,
  twelve_gauge = 3.0, pump_action_shotgun = 3.5, spas12 = 4.4, spas12b = 4.4,
  m16 = 3.2, ak47 = 3.9, sniper_rifle = 5.6, rpg_launcher = 8.0, rpg_laser = 8.0,
}
function L.weight(name) return L.WEIGHT[name] or 0 end
-- Two long arms weigh you down at least as much as an RPG does.
function L.total_weight(names)
  local total, long, long_kg = 0, 0, 0
  for _, name in ipairs(names) do
    local w = L.weight(name)
    total = total + w
    if L.kind(name, 0) == "primary" then long, long_kg = long + 1, long_kg + w end
  end
  if long >= 2 then total = math.max(total, total - long_kg + L.WEIGHT.rpg_launcher) end
  return total
end
-- What the rounds weigh, each, and what you throw, each. One weapon's ammo stops at
-- MAX_AMMO_WEIGHT and all of it together at MAX_TOTAL_AMMO, so cheat ammo can't outweigh
-- an RPG or flatten the sprint.
L.ROUND_WEIGHT = { pistol = 0.008, smg = 0.006, shotgun = 0.025, rifle = 0.01, sniper = 0.03, rocket = 0.25 }
L.THROWN_WEIGHT = { grenade = 0.4, molotov = 0.5, pipe_bomb = 0.5 }
L.MAX_AMMO_WEIGHT, L.MAX_TOTAL_AMMO = 3, 4
-- As many of each as you can carry: they're a slot of their own, outside the limit, but not endless.
L.THROWN_CAP = { grenade = 3, pipe_bomb = 5, molotov = 10 }
-- nil if that's within it; otherwise what the rounds and the reserve should be.
function L.thrown_over(name, rounds, reserve)
  local cap = L.THROWN_CAP[name]
  if not cap then return nil end
  rounds, reserve = math.max(0, rounds or 0), math.max(0, reserve or 0)
  if rounds + reserve <= cap then return nil end
  local keep = math.min(rounds, cap)
  return keep, cap - keep
end
function L.ammo_weight(name, rounds, reserve)
  local each = L.THROWN_WEIGHT[name] or L.ROUND_WEIGHT[L.GROUP[name]]
  if not each then return 0 end
  return math.min(L.MAX_AMMO_WEIGHT, (math.max(0, rounds or 0) + math.max(0, reserve or 0)) * each)
end
-- Food, drink and the rest from the stores (drugs.xtbl), each. Anything else: 0.3.
L.FOOD_WEIGHT = {
  chicken_bazooms = 0.4, burgera = 0.4, the_fist = 0.5, large_softdrink = 0.6,
  ["40oz"] = 0.7, gin_n_juice = 0.4, hennessy = 0.75, krystal = 1.0,
  spliff = 0.05, blunt = 0.05, pipe = 0.2, bong = 0.8,
}
L.MAX_TOTAL_FOOD = 4
function L.food_weight(name) return L.FOOD_WEIGHT[name] or 0.3 end
-- What the carry meter calls full.
L.FULL_LOAD = 18
-- How much faster your sprint runs out: the game's ten seconds come down towards six,
-- quickly at first and slowly near the end, and never below it: 1 kg about 9 s, 4 kg
-- about 7.3, an RPG about 6.4, a nearly full load about 6. The real sprint and the number
-- on the screens both come from here.
L.MAX_STAMINA_FACTOR = 10 / 6
function L.stamina_factor(kilograms)
  return 1 / (0.6 + 0.4 * math.exp(-math.max(0, kilograms) / 3.5))
end

-- What might be in a vehicle you open. Police cars are known by their model. The game marks
-- a gang's car with a variant (Gang_VK) that can't be read yet, so these are the models only
-- gangs tend to drive; the caller also counts a car with gang members round it.
L.POLICE_CARS = { car_4dr_police01 = true, van_2dr_riot01 = true, suv_4dr_fbi01 = true, heli_4dr_police01 = true }
L.GANG_CARS = { car_2dr_muscle03 = true, car_4dr_lowrider01 = true, car_4dr_luxury03 = true, suv_4dr_luxury06 = true }
function L.vehicle_kind(name)
  name = (name or ""):lower()
  return (L.POLICE_CARS[name] and "police") or (L.GANG_CARS[name] and "gang") or "regular"
end
L.LOOT = {
  regular = { chance = 0.06, weapons = { "knife", "baseball_bat", "glock" } },
  gang = { chance = 0.3, weapons = { "knife", "baseball_bat", "tec9", "mac10", "beretta", "magnum", "ak47" } },
  police = { chance = 0.4, weapons = { "nightstick", "beretta", "pump_action_shotgun" } },
}
L.LOOT_FOOD, L.FOOD_CHANCE = { "chicken_bazooms", "burgera", "the_fist", "large_softdrink" }, 0.2
L.PICK_CHANCE = 0.15
-- A Slim Jim: rarer than a lockpick, and it opens a car quickly with no lock to work.
L.JIM_CHANCE = 0.03
-- Wear. A Slim Jim is good for JIM_USES cars and a lockpick for PICK_USES (a pick is commoner and flimsier); either
-- wears out after its last car. Any one go can also snap it partway through (JIM_BREAK, PICK_BREAK): snap_at says
-- where, as how far along the meter (nil: this one holds).
L.JIM_USES, L.JIM_BREAK = 8, 0.15
L.PICK_USES, L.PICK_BREAK = 2, 0.12
function L.snap_at(rand, chance)
  if rand() >= chance then return nil end
  return 0.15 + rand() * 0.7
end
-- One car opened with the Slim Jim in hand: true when that one's worn out (the next one, if any, starts fresh).
function L.wear_slim_jim(state)
  if (state.jims or 0) <= 0 then return false end
  state.jim_uses = (state.jim_uses or 0) + 1
  if state.jim_uses >= L.JIM_USES then
    state.jims, state.jim_uses = state.jims - 1, 0
    return true
  end
  return false
end
-- The same for the lockpick in hand.
function L.wear_pick(state)
  if (state.picks or 0) <= 0 then return false end
  state.pick_uses = (state.pick_uses or 0) + 1
  if state.pick_uses >= L.PICK_USES then
    state.picks, state.pick_uses = state.picks - 1, 0
    return true
  end
  return false
end
-- rand() is 0 to 1, rand(n) is 1 to n, as math.random. { { name, food = true if it's food,
-- pick = true if it's a lockpick, jim = true if it's a Slim Jim (only with Locked Cars on) } }.
function L.roll_loot(kind, rand, picks)
  local loot, out = L.LOOT[kind] or L.LOOT.regular, {}
  if rand() < loot.chance then out[#out + 1] = { name = loot.weapons[rand(#loot.weapons)] } end
  if rand() < L.FOOD_CHANCE then out[#out + 1] = { name = L.LOOT_FOOD[rand(#L.LOOT_FOOD)], food = true } end
  if picks and rand() < L.PICK_CHANCE then out[#out + 1] = { name = "lockpick", pick = true } end
  if picks and rand() < L.JIM_CHANCE then out[#out + 1] = { name = "slim_jim", jim = true } end
  return out
end
-- A vehicle's size: metres from its middle to its back, half its width, its height, and how far in from that
-- half width its door skin is at handle height (0.12, the middle of the measured cars, when not measured).
L.CARS = require("loadout_cars")
function L.car_size(name)
  local c = L.CARS[(name or ""):lower()]
  if c then return c[1], c[2], c[3], c[4] or 0.12 end
  return 2.5, 0.93, 1.33, 0.12
end

function L.clear(state) state.stash, state.trunk, state.cache, state.picks, state.jims, state.jim_uses, state.pick_uses = 0, {}, {}, 0, 0, 0, 0 end
function L.new() local state = { saves = {} }; L.clear(state); return state end

-- What a weapon counts as: "sidearm", "primary", "melee", or nil when it's outside
-- the limit (class -1 no ammo record, 2 thrown). Class 3 is melee.
function L.kind(name, class)
  if not class or class < 0 or class == 2 then return nil end
  if class == 3 or L.GROUP[name] == "melee" then return "melee" end
  local group = L.GROUP[name]
  return (group == "pistol" or group == "smg") and "sidearm" or "primary"
end
local LIMIT = { sidearm = 2, primary = 1, melee = 1 }
-- Or two long arms, and then no sidearm at all (and the sprint of an RPG: total_weight).
local TWO_LONG = { sidearm = 0, primary = 2, melee = 1 }

-- The six-circle wheel (Limited Weapons). The game's eight places go round from the top: 0 top,
-- 1 upper right, 2 right, 3 lower right, 4 bottom, 5 lower left, 6 left, 7 upper left. Fists on
-- top, melee upper right, what you throw upper left, the pistol left and the SMG right, the long
-- arm at the bottom (a second one, with no sidearm, where a sidearm would be). The lower left and
-- right aren't shown. items: { { at = the game's place, name, class } }; returns { [at] = place }.
L.WHEEL_HIDDEN = { [3] = true, [5] = true }
function L.wheel_layout(items)
  local taken, out = { [0] = true }, {}
  for _, it in ipairs(items) do
    local kind = it.class == 2 and "thrown" or L.kind(it.name, it.class)
    local group = L.GROUP[it.name]
    it.want = (kind == "melee" and { 1 }) or (kind == "thrown" and { 7 })
      or (kind == "sidearm" and (group == "smg" and { 2, 6 } or { 6, 2 }))
      or (kind == "primary" and { 4, 6, 2 }) or { 6, 2, 4, 7, 1 }
    it.order = (kind == "sidearm" and 1) or ((kind == "melee" or kind == "thrown") and 2) or (kind == "primary" and 3) or 4
  end
  local list = {}
  for _, it in ipairs(items) do list[#list + 1] = it end
  table.sort(list, function(a, b) if a.order ~= b.order then return a.order < b.order end return a.at < b.at end)
  for _, it in ipairs(list) do
    local placed = false
    for _, s in ipairs(it.want) do
      if not taken[s] then taken[s], out[it.at], placed = true, s, true break end
    end
    if not placed then
      for _, s in ipairs({ 6, 2, 4, 7, 1, 3, 5 }) do
        if not taken[s] then taken[s], out[it.at] = true, s break end
      end
    end
  end
  return out
end

-- Which of the carried weapons have to go. carried = { { name, class, rank } };
-- the highest rank stays (the caller ranks the one in hand, then the newest).
function L.over_limit(carried)
  local by_kind = { sidearm = {}, primary = {}, melee = {} }
  for _, c in ipairs(carried) do
    local kind = L.kind(c.name, c.class)
    if kind then table.insert(by_kind[kind], c) end
  end
  local out = {}
  for _, list in pairs(by_kind) do
    table.sort(list, function(a, b)
      if (a.rank or 0) ~= (b.rank or 0) then return (a.rank or 0) > (b.rank or 0) end
      return a.name < b.name
    end)
  end
  -- (two long arms only when there's no sidearm: one is never thrown out to make room for them)
  local limit = (#by_kind.primary >= 2 and #by_kind.sidearm == 0) and TWO_LONG or LIMIT
  for kind, list in pairs(by_kind) do
    for i = limit[kind] + 1, #list do out[#out + 1] = list[i].name end
  end
  table.sort(out)
  return out
end

-- Which carried weapons must come off before `name` can be taken: its own
-- class, then whatever the limit needs (the lowest rank first).
function L.make_room(carried, name, class)
  local out, kept = {}, {}
  local group = L.GROUP[name]
  for _, c in ipairs(carried) do
    if c.name == name or (group and L.GROUP[c.name] == group) then out[#out + 1] = c.name
    else kept[#kept + 1] = c end
  end
  local kind = L.kind(name, class)
  if kind then
    local same, sidearms, longs = {}, 0, {}
    for _, c in ipairs(kept) do
      local k = L.kind(c.name, c.class)
      if k == kind then same[#same + 1] = c end
      if k == "sidearm" then sidearms = sidearms + 1 elseif k == "primary" then longs[#longs + 1] = c end
    end
    -- A second long arm fits when you carry no sidearm; a sidearm with two long arms means one goes.
    local cap = LIMIT[kind]
    if kind == "primary" and sidearms == 0 then cap = TWO_LONG.primary end
    if kind == "sidearm" and #longs >= 2 then
      table.sort(longs, function(a, b) return (a.rank or 0) < (b.rank or 0) end)
      out[#out + 1] = longs[1].name
    end
    table.sort(same, function(a, b)
      if (a.rank or 0) ~= (b.rank or 0) then return (a.rank or 0) < (b.rank or 0) end
      return a.name < b.name
    end)
    for i = 1, #same - cap + 1 do out[#out + 1] = same[i].name end
  end
  return out
end

-- ------------------------------------------------------------------- cash
function L.deposit(state, cash, amount)
  local moved = math.max(0, math.min(amount, cash))
  state.stash = state.stash + moved
  return moved
end
function L.withdraw(state, cash, amount)
  local moved = math.max(0, math.min(amount, state.stash, L.MAX_CASH - math.max(cash, 0)))
  state.stash = state.stash - moved
  return moved
end

-- ---------------------------------------------------------------- weapons
-- The cache never holds two of a weapon: a second one's ammo joins the first (its magazine stays,
-- the rest goes in reserve). Returns where it went and, when it joined one, what that one had.
function L.add(list, w)
  for i, have in ipairs(list) do
    if have.name == w.name then
      local was = { rounds = have.rounds, reserve = have.reserve }
      if have.rounds ~= nil or w.rounds ~= nil then
        have.rounds = have.rounds or 0
        have.reserve = (have.reserve or 0) + (w.rounds or 0) + (w.reserve or 0)
      end
      return i, was
    end
  end
  list[#list + 1] = w
  return #list, nil
end
-- undo an add (a store that didn't go through)
function L.unadd(list, i, was)
  if was then list[i].rounds, list[i].reserve = was.rounds, was.reserve else table.remove(list, i) end
end
-- one of each, in the order first seen (older files and saves had doubles)
function L.dedupe(list)
  local out = {}
  for _, w in ipairs(list or {}) do L.add(out, w) end
  return out
end
local function copy(w) return { name = w.name, rounds = math.max(0, w.rounds or 0), reserve = math.max(0, w.reserve or 0) } end
local function copies(list)
  local out = {}
  for _, w in ipairs(list) do out[#out + 1] = copy(w) end
  return out
end
L.copy = copy
function L.trunk_has_room(state, coming, going)
  return #state.trunk + (coming or 1) - (going or 0) <= L.TRUNK_CAPACITY
end
function L.find(list, name)
  for i, w in ipairs(list) do if w.name == name then return w, i end end
end

-- ------------------------------------------------------------------ saves
function L.snapshot(state, crc, now)
  for i = #state.saves, 1, -1 do
    if state.saves[i].crc == crc then table.remove(state.saves, i) end
  end
  state.saves[#state.saves + 1] = { crc = crc, time = now or 0, stash = state.stash, trunk = copies(state.trunk), cache = copies(state.cache), picks = state.picks or 0, jims = state.jims or 0, jim_uses = state.jim_uses or 0, pick_uses = state.pick_uses or 0 }
  while #state.saves > L.MAX_SAVES do table.remove(state.saves, 1) end
end

function L.find_save(state, crc)
  for i = #state.saves, 1, -1 do
    if state.saves[i].crc == crc then return state.saves[i] end
  end
end

-- A load: that save's own snapshot, or nothing at all. True when it had one.
function L.on_load(state, crc)
  local save = crc and L.find_save(state, crc)
  if not save then
    L.clear(state)
    return false
  end
  state.stash, state.trunk, state.cache, state.picks, state.jims = save.stash, copies(save.trunk), L.dedupe(copies(save.cache)), save.picks or 0, save.jims or 0
  state.jim_uses, state.pick_uses = save.jim_uses or 0, save.pick_uses or 0
  return true
end

function L.is_empty(state)
  return state.stash == 0 and #state.trunk == 0 and #state.cache == 0 and (state.picks or 0) == 0 and (state.jims or 0) == 0
end

-- ------------------------------------------------------------------ files
local HEADER = "srtm loadout 2"
local function int(text)
  local n = tonumber(text)
  return n and math.tointeger(n)
end
local function weapons_text(list)
  local parts = {}
  for _, w in ipairs(list) do parts[#parts + 1] = string.format("%s,%d,%d", w.name, w.rounds, w.reserve) end
  return table.concat(parts, "|")
end
local function weapons_parse(text)
  local list = {}
  for part in (text or ""):gmatch("[^|]+") do
    local name, rounds, reserve = part:match("^([%w_%. %-]+),(%d+),(%d+)$")
    if not name then return nil end
    list[#list + 1] = { name = name, rounds = int(rounds), reserve = int(reserve) }
  end
  return list
end

function L.serialize(state)
  local lines = { HEADER, string.format("live\t%d\t%s\t%s\t%d\t%d\t%d\t%d", state.stash, weapons_text(state.trunk), weapons_text(state.cache), state.picks or 0, state.jims or 0, state.jim_uses or 0, state.pick_uses or 0) }
  for _, s in ipairs(state.saves) do
    lines[#lines + 1] = string.format("save\t%08X\t%d\t%d\t%s\t%s\t%d\t%d\t%d\t%d", s.crc, s.time, s.stash, weapons_text(s.trunk), weapons_text(s.cache), s.picks or 0, s.jims or 0, s.jim_uses or 0, s.pick_uses or 0)
  end
  return table.concat(lines, "\n") .. "\n"
end

-- Returns a state, or nil and the reason (the caller keeps the bad file).
function L.parse(text)
  if not text or text == "" then return L.new() end
  local state = L.new()
  local first, got_live = true, false
  for line in text:gmatch("[^\r\n]+") do
    if first then
      if line ~= HEADER then return nil, "unknown header" end
      first = false
    else
      local fields = {}
      for field in (line .. "\t"):gmatch("(.-)\t") do fields[#fields + 1] = field end
      if fields[1] == "live" then
        local stash, trunk, cache = int(fields[2]), weapons_parse(fields[3]), weapons_parse(fields[4])
        if not stash or stash < 0 or not trunk or not cache then return nil, "bad live line" end
        state.stash, state.trunk, state.cache, got_live = stash, trunk, L.dedupe(cache), true
        state.picks = math.max(0, int(fields[5]) or 0)     -- (older files have none)
        state.jims = math.max(0, int(fields[6]) or 0)
        state.jim_uses = math.max(0, int(fields[7]) or 0)   -- (uses on the Slim Jim in hand; older files have none)
        state.pick_uses = math.max(0, int(fields[8]) or 0)  -- (and on the lockpick in hand, from 2.6.117)
      elseif fields[1] == "save" then
        local crc, time, stash = tonumber(fields[2] or "", 16), int(fields[3]), int(fields[4])
        local trunk, cache = weapons_parse(fields[5]), weapons_parse(fields[6])
        if not (crc and time and stash and stash >= 0 and trunk and cache) then return nil, "bad save line" end
        state.saves[#state.saves + 1] = { crc = crc, time = time, stash = stash, trunk = trunk, cache = L.dedupe(cache), picks = math.max(0, int(fields[7]) or 0), jims = math.max(0, int(fields[8]) or 0), jim_uses = math.max(0, int(fields[9]) or 0), pick_uses = math.max(0, int(fields[10]) or 0) }
      else
        return nil, "unknown line"
      end
    end
  end
  if first or not got_live then return nil, "no live line" end
  return state
end

return L
