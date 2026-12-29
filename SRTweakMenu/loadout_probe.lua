-- SR Tweak Menu - read-only probe for Limited Weapons & Cash Storage (stage 0).
--
-- Answers what can't be proven offline, in one normal play session, by writing
-- to mods/wml.log only: what the mission flag reads in free roam, whether the
-- save and load hooks see the same CRC, how weapons reach the inventory, how
-- death and busted move the cash, which way a parked car's facing row points,
-- when parked cars go away, and whether the crib navpoints resolve.
--
-- It changes nothing in the game: no memory writes, no script calls. Its only
-- game calls are the two lookups the script function get_dist_char_to_nav
-- makes (name hash, navpoint by hash; a miss returns 0). The three hooks always
-- run the original exactly once and do their reads inside pcall.
--
-- Off with loadout_probe = false in mod.ini (no hooks are installed then).

local G = require("game")
local r8, r32, rf = wml.read_u8, wml.read_u32, wml.read_f32

local P = { lines = 0, MAX_LINES = 3000, tick = 0 }

local function log(fmt, ...)
  if P.lines >= P.MAX_LINES then return end
  P.lines = P.lines + 1
  if P.lines == P.MAX_LINES then wml.log("loadout probe: line limit reached, quiet from here") return end
  wml.log("loadout probe: " .. string.format(fmt, ...))
end

local function s32(v) return v >= 0x80000000 and v - 0x100000000 or v end

-- The test inside the script function is_mission_active with no name (0x824D0778).
function P.mission_flags()
  local a, b, c = r32(0x82B3106C), r32(0x82B31080), r32(0x827D578C)
  return a ~= 0 or b == 5 or b == 6 or c ~= 4, a, b, c
end

local function cstring(address)
  local chars = {}
  for i = 0, 31 do
    local c = r8(address + i)
    if c < 32 or c > 126 then break end
    chars[#chars + 1] = string.char(c)
  end
  return table.concat(chars):lower()
end
P.cstring = cstring

-- What's carried: name -> { rounds, reserve, class, clip } (item+8 record,
-- record+0 name; item+16 ammo: +8 weapon info, +16 rounds, +20 reserve; info
-- +100 class: 0 bullet, 1 projectile, 2+ melee and thrown; +104 magazine).
function P.inventory(p)
  local out = {}
  local head = r32(p + G.P.INVENTORY)
  if not G.pointer_ok(head) then return out end
  local item = head
  for _ = 1, 64 do
    local record = r32(item + 8)
    local namep = G.pointer_ok(record) and r32(record) or 0
    if G.pointer_ok(namep) then
      local entry = { rounds = -1, reserve = -1, class = -1, clip = -1, item = item }
      local ammo = r32(item + 16)
      if G.pointer_ok(ammo) then
        entry.rounds, entry.reserve = r32(ammo + 16), r32(ammo + 20)
        -- (inv_weapon_add_temporary sets 0x04 at +12: the mission's, given back when it ends)
        entry.temporary = (r8(ammo + 12) & 0x04) ~= 0
        local info = r32(ammo + 8)
        if G.pointer_ok(info) then entry.class, entry.clip = r32(info + 100), wml.read_u16(info + 104) end
      end
      out[cstring(namep)] = entry
    end
    item = r32(item)
    if item == head or not G.pointer_ok(item) then break end
  end
  return out
end

local function equipped_name(p)
  local item = r32(p + G.P.EQUIPPED)
  if not G.pointer_ok(item) then return "none" end
  local record = r32(item + 8)
  local namep = G.pointer_ok(record) and r32(record) or 0
  return G.pointer_ok(namep) and cstring(namep) or "?"
end
P.equipped = equipped_name

-- Food, drink and the rest from the stores: a ring of their own at human+2376, one item
-- for each one you hold (sub_8245B518; item+0 next, item+8 record, record+0 name).
function P.consumables(p)
  local out = {}
  local head = r32(p + 2376)
  if not G.pointer_ok(head) then return out end
  local item = head
  for _ = 1, 128 do
    local record = r32(item + 8)
    local namep = G.pointer_ok(record) and r32(record) or 0
    if G.pointer_ok(namep) then out[#out + 1] = cstring(namep) end
    item = r32(item)
    if item == head or not G.pointer_ok(item) then break end
  end
  return out
end

-- The ring's items themselves, with their names: { { item, name } ... }.
function P.food_items(p)
  local out = {}
  local head = r32(p + 2376)
  if not G.pointer_ok(head) then return out end
  local item = head
  for _ = 1, 128 do
    local record = r32(item + 8)
    local namep = G.pointer_ok(record) and r32(record) or 0
    if G.pointer_ok(namep) then out[#out + 1] = { item = item, name = cstring(namep) } end
    item = r32(item)
    if item == head or not G.pointer_ok(item) then break end
  end
  return out
end

-- An object's position (+20) and facing row (+32+24), as the player's are read.
local function pos_of(object) return rf(object + 20), rf(object + 24), rf(object + 28) end
local function forward_of(object) return rf(object + 56), rf(object + 60), rf(object + 64) end

function P.context(p)
  local active, a, b, c = P.mission_flags()
  return string.format("mission %s (%d,%d,%d) cutscene %s screen %s front-end %s health %.0f cash %d",
    tostring(active), a, b, c, tostring(G.in_cutscene()), tostring(G.screen_up()), tostring(G.in_front_end()),
    p ~= 0 and rf(p + G.P.HEALTH) or 0, p ~= 0 and s32(r32(p + G.P.CASH)) or 0)
end

function P.install()
  if not wml.setting("loadout_probe", false) then return end
  P.on = true
  -- The CRC the save is about to be written with (sub_82207428 puts it in the
  -- buffer's first word; the file starts with it).
  wml.hook(0x82207428, function(ctx)
    ctx:call_original()
    pcall(function()
      local buffer = r32(0x82B2FC28)
      P.saved_crc = G.pointer_ok(buffer) and r32(buffer) or nil
      log("SAVE crc %08X size %d; %s", P.saved_crc or 0, r32(0x82B2FC24), P.context(G.player()))
    end)
  end)
  -- A save being applied (r3 = its buffer, first word = the CRC the loader
  -- has just checked). Called on Load Game and once at start-up.
  wml.hook(0x82203ED8, function(ctx)
    local buffer = ctx:r(3)
    local crc
    pcall(function() if G.pointer_ok(buffer) then crc = r32(buffer) end end)
    ctx:call_original()
    pcall(function()
      log("LOAD crc %08X same as last save: %s; %s", crc or 0, tostring(crc ~= nil and crc == P.saved_crc), P.context(G.player()))
    end)
  end)
  -- Going down in an arrest (r3 = the human; the player gets YOU'RE BUSTED).
  wml.hook(0x82202358, function(ctx)
    pcall(function()
      local p = G.player()
      if p ~= 0 and ctx:r(3) == p then log("BUSTED; %s", P.context(p)) end
    end)
    ctx:call_original()
  end)
  log("on; lines at most %d", P.MAX_LINES)
end

local CRIBS = {
  { "King Penthouse", "downtown_$crib_cash000" },
  { "Saints Row Loft", "saintsrow_$cash pickup001" },
  { "Lopez Mansion", "barrio_$crib_cash000" },
  { "Price Mansion", "wrsuburb_$crib_cash000" },
}

local function look_at_cribs(ctx, p)
  local px, py, pz = pos_of(p)
  for _, crib in ipairs(CRIBS) do
    if not crib.pos then
      local hash = G.call(ctx, G.NAME_HASH, { G.cstr(ctx, crib[2], 1), 0 })
      local record = G.call(ctx, 0x824C12D0, { hash })
      if G.pointer_ok(record) then
        crib.pos = { rf(record + 4), rf(record + 8), rf(record + 12) }
        log("crib %s: navpoint at %.1f %.1f %.1f", crib[1], crib.pos[1], crib.pos[2], crib.pos[3])
      elseif not crib.missed then
        crib.missed = true
        log("crib %s: navpoint %s not found yet", crib[1], crib[2])
      end
    end
    if crib.pos then
      local dx, dy, dz = crib.pos[1] - px, crib.pos[2] - py, crib.pos[3] - pz
      local near = dx * dx + dy * dy + dz * dz < 9
      if near ~= (crib.near or false) then
        crib.near = near
        log("crib %s: %s its cash spot", crib[1], near and "at" or "left")
      end
    end
  end
end

-- Runs every update while the probe is on; a failure turns it off for good.
function P.after(ctx, pad)
  if not P.on then return end
  local ok, err = pcall(P.step, ctx, pad or 0)
  if not ok then P.on = false; wml.log("loadout probe: off after an error: " .. tostring(err)) end
end

function P.step(ctx, pad)
  P.tick = P.tick + 1
  P.pad_seen = P.pad_seen or {}
  P.pad_seen[P.tick % 30] = pad
  local p = G.player()
  if p ~= P.player then
    log("player object %08X -> %08X; %s", P.player or 0, p, P.context(p))
    P.player, P.carried, P.cash, P.health, P.ride = p, nil, nil, nil, nil
  end
  local front = G.in_front_end()
  if front ~= P.front then P.front = front; log("front end %s", tostring(front)) end
  if p == 0 then return end

  local health = rf(p + G.P.HEALTH)
  if P.health then
    if P.health > 0 and health <= 0 then log("DEAD; %s", P.context(p)) end
    if P.health <= 0 and health > 0 then log("BACK UP; %s", P.context(p)) end
    if health < P.health and health > 0 and P.tick >= (P.hit_quiet or 0) then
      P.hit_quiet = P.tick + 250
      log("hurt %.0f -> %.0f", P.health, health)
    end
  end
  P.health = health

  local cash = s32(r32(p + G.P.CASH))
  if P.cash and cash ~= P.cash then
    log("cash %d -> %d (%+d); shown +3688 %d; %s", P.cash, cash, cash - P.cash, r32(p + 3688), P.context(p))
  end
  P.cash = cash

  if P.tick % 10 ~= 0 then return end

  local active = P.mission_flags()
  if active ~= P.mission then P.mission = active; log("MISSION %s; %s", tostring(active), P.context(p)) end

  local levels = {}
  for slot = 0, 4 do levels[#levels + 1] = r32(p + G.P.NOTORIETY + slot * 24) end
  local heat = table.concat(levels, ",")
  if heat ~= P.heat then P.heat = heat; log("notoriety %s", heat) end

  local now = P.inventory(p)
  if P.carried then
    local pressed = 0
    for _, v in pairs(P.pad_seen) do pressed = pressed | v end
    for name, e in pairs(now) do
      if not P.carried[name] then
        log("GOT %s rounds %d reserve %d class %d clip %d; pad in the last 30 updates %05X; %s",
          name, e.rounds, e.reserve, e.class, e.clip, pressed, P.context(p))
      end
    end
    for name in pairs(P.carried) do
      if not now[name] then log("LOST %s; %s", name, P.context(p)) end
    end
  else
    local list = {}
    for name, e in pairs(now) do list[#list + 1] = string.format("%s(%d/%d c%d)", name, e.rounds, e.reserve, e.class) end
    table.sort(list)
    log("carrying %s", table.concat(list, " "))
  end
  P.carried = now
  local held = equipped_name(p)
  if held ~= P.held then P.held = held; log("in hand: %s", held) end

  -- Cars: does the facing row point the way a car drives, where do you stand
  -- when you get out, and how long does a parked car last?
  local object, handle = G.vehicle_object(p)
  if object then
    local x, y, z = pos_of(object)
    local ride = P.ride
    if not ride or ride.handle ~= handle then
      ride = { handle = handle, object = object, x = x, y = y, z = z, samples = 0 }
      P.ride = ride
      log("in vehicle %08X", handle)
    else
      local dx, dz = x - ride.x, z - ride.z
      local moved = math.sqrt(dx * dx + dz * dz)
      if moved > 3 then
        if ride.samples < 3 then
          ride.samples = ride.samples + 1
          local fx, _, fz = forward_of(object)
          log("driving: moved %.1f, along facing row %.2f (1 = it points forward)", moved, (dx * fx + dz * fz) / moved)
        end
        ride.x, ride.y, ride.z = x, y, z
      end
    end
  elseif P.ride then
    local ride = P.ride
    P.ride = nil
    if G.vehicle_alive(ride.object, ride.handle) then
      P.parked = { handle = ride.handle, object = ride.object, tick = P.tick }
      local x, y, z = pos_of(ride.object)
      local fx, _, fz = forward_of(ride.object)
      local px, py, pz = pos_of(p)
      local dx, dz = px - x, pz - z
      log("out of vehicle: you are %.1f along its facing row, %.1f to the side, %.1f up", dx * fx + dz * fz, dx * fz - dz * fx, py - y)
    end
  end
  if P.parked and not G.vehicle_alive(P.parked.object, P.parked.handle) then
    log("parked vehicle %08X went away after %d updates", P.parked.handle, P.tick - P.parked.tick)
    P.parked = nil
  end

  if P.tick % 100 == 0 and G.playing(p) then look_at_cribs(ctx, p) end
end

return P
