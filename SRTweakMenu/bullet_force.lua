-- Bullet force: how hard bullets push what they hit, Max Payne 3 style. Saints Row keeps two of
-- these per weapon (weapons.xtbl), in each weapon's record (G.WEAPON_INFOS, 520 bytes each, name
-- pointer at +0; the table parser 0x825BC290 fills them):
--   +304  Ragdoll_Force_Shoot                  the shove a body gets from the shot that drops it
--   +308  Object_Bullet_Hit_Impulse_Magnitude  the knock a loose object gets from a bullet
-- Stock, they're light (a glock's 150 barely moves a body) and most guns leave objects be. In Max
-- Payne 3 every shot has weight: handguns push, a magnum or a Desert Eagle shoves, a shotgun throws
-- a body, and bullets knock props about. So each gun's shove is scaled by its class, in that order
-- of weight, every gun knocks objects, and while Bullet Time runs shots hit harder still, the way
-- slow-motion kills fling bodies there. Heavy knockback (the Weapons tab) triples the shove on top.
-- (From itsMJQ's 2.6.148-2.6.150.) The menu's Weapons > Bullet force row sets the strength (0 = the
-- game's own, 1 = normal, up to 3); mod.ini bullet_force_bullet_time is the extra while Bullet Time
-- runs, if that module is there (1 = none). The game's own values are put back when all of it is off.
local G = require("game")
local M = {}
local RAGDOLL, OBJECT, STRIDE = 304, 308, 520
-- by weapon: how much heavier its shove than stock, and the knock it gives objects
local CLASS = {
  glock = {2.2, 6}, glockl = {2.2, 6}, beretta = {2.2, 6}, tanya_pistol = {2.0, 8},
  ["desert eagle"] = {2.6, 12}, desert_eagle_gold = {2.6, 12}, magnum = {2.6, 14}, magnuml = {2.6, 14},
  mac10 = {2.0, 5}, mac10l = {2.0, 5}, tec9 = {2.0, 5}, tec9b = {2.0, 5},
  ak47 = {2.6, 9}, ak47l = {2.6, 9}, m16 = {2.4, 9},
  pump_action_shotgun = {2.4, 22}, spas12 = {2.2, 24}, spas12b = {6.0, 22}, twelve_gauge = {2.2, 24},
  sniper_rifle = {2.0, 30}, pimpcane = {1.6, 10},
}
local OTHER = {2.0, 6}                                  -- any other gun with a shove of its own
M.CLASS = CLASS
local function setting(name, default)
  local ok, v = pcall(wml.setting, name, default)
  return ok and tonumber(v) or default
end
local function read_name(p)
  if not G.pointer_ok(p) then return nil end
  local out = {}
  for i = 0, 40 do
    local b = wml.read_u8(p + i)
    if not b or b < 32 or b > 126 then break end
    out[#out + 1] = string.char(b)
  end
  return table.concat(out):lower()
end

M.weapons, M.base, M.count, M.applied, M.heavy_on = {}, 0, 0, nil, false
-- The guns, with the game's own values (read once per table: the game rebuilds it on a reload).
local function scan()
  local base, count = wml.read_u32(G.WEAPON_INFOS), wml.read_u32(G.WEAPON_COUNT)
  if not G.pointer_ok(base) or not count or count <= 0 or count > 512 then return false end
  if base == M.base and count == M.count then return true end
  M.weapons, M.base, M.count, M.applied = {}, base, count, nil
  for i = 0, count - 1 do
    local rec = base + i * STRIDE
    local name = read_name(wml.read_u32(rec)) or ""
    local ragdoll, object = wml.read_f32(rec + RAGDOLL), wml.read_f32(rec + OBJECT)
    if ragdoll and ragdoll > 0 and ragdoll < 100000 and object and object >= 0 and object < 10000 then
      M.weapons[#M.weapons + 1] = {rec = rec, name = name, ragdoll = ragdoll, object = object, class = CLASS[name] or OTHER}
    end
  end
  return true
end
-- A gun's two values at a strength (0 = the game's own), Bullet Time boost and Heavy knockback.
function M.values(w, strength, boost, heavy)
  local c = w.class
  local ragdoll = w.ragdoll * (1 + (c[1] - 1) * strength) * boost * (heavy and 3 or 1)
  local object = (w.object + (math.max(w.object, c[2]) - w.object) * strength) * boost
  return ragdoll, object
end
function M.heavy(on)
  M.heavy_on = on and true or false
end
function M.update(bullet_time, strength)
  -- (the game rebuilds the table on a reload, maybe in the same place: if the first gun's shove
  -- isn't what was written, read the game's own values again)
  local first = M.weapons[1]
  if first and first.wrote and math.abs((wml.read_f32(first.rec + RAGDOLL) or 0) - first.wrote) > 1e-3 then M.base = 0 end
  if not scan() then return end
  strength = math.max(0, math.min(3, tonumber(strength) or 0))
  -- (the Bullet Time push only with Bullet force on: Bullet Time alone leaves guns alone)
  local boost = (bullet_time and strength > 0) and math.max(1, setting("bullet_force_bullet_time", 1.5)) or 1
  local key = strength .. ":" .. boost .. ":" .. tostring(M.heavy_on)
  if key == M.applied then return end
  -- (all off and nothing written yet: the game's own values are there already)
  if M.applied == nil and strength == 0 and boost == 1 and not M.heavy_on then M.applied = key return end
  M.applied = key
  for _, w in ipairs(M.weapons) do
    if (read_name(wml.read_u32(w.rec)) or "") == w.name then        -- (still this gun's record)
      local ragdoll, object = M.values(w, strength, boost, M.heavy_on)
      w.wrote = ragdoll
      wml.write_f32(w.rec + RAGDOLL, ragdoll)
      wml.write_f32(w.rec + OBJECT, object)
    end
  end
end
return M
