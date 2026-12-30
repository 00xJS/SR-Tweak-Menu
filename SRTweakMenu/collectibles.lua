-- SR Tweak Menu - the 60 hidden CDs.
--
-- The game keeps the CDs you found as a list of their ids (player+20988, room for 60) and how many there are
-- (player+21228); a save has the same at +336 and +332. Loading a save (0x822066C0) looks each id up in the world's
-- script items and marks it found, and crashes on an id no item has. Menus up to 2.11.0 set the count to 60 and left
-- the ids empty, so a save made after Unlock all collectibles never loaded again. C.unlock writes the ids too, and
-- C.install puts the missing ones into such a save as it loads (in memory, the file changes with your next save).
--
-- A script item: +0 its functions, +76 the next one, +80 id, +96 its kind (items_3d: +68 what touching it runs,
-- +112 how many of the kind were found).

local G = require("game")
local read_u32, write_u32 = wml.read_u32, wml.write_u32

local C = {}
local ITEMS, TOUCH_COLLECTIBLE = 0x8370F8CC, 0x824064A8
local LOAD_FOUND, SAVE_COUNT, SAVE_IDS = 0x822066C0, 332, 336
local IDS = 20988

-- Every item's id, and the CDs in the world's order: { id =, item =, kind = }.
local function world()
  local ids, cds = {}, {}
  local head = read_u32(ITEMS)
  local item = head
  for _ = 1, 20000 do
    if not G.pointer_ok(item) then break end
    local id, kind = read_u32(item + 80), read_u32(item + 96)
    if G.pointer_ok(kind) then
      if id ~= 0 and not ids[id] and read_u32(kind + 68) == TOUCH_COLLECTIBLE then
        cds[#cds + 1] = { id = id, item = item, kind = kind }
      end
      ids[id] = true
    end
    item = read_u32(item + 76)
    if item == head then break end
  end
  ids[0] = nil
  return ids, cds
end

-- The ids of a list, each once: with `ids` only those the world has an item for, else all but the empty ones.
local function real(at, count, ids)
  local list, has = {}, {}
  for i = 0, math.min(count, G.CD_MAX) - 1 do
    local id = read_u32(at + i * 4)
    if id ~= 0 and (not ids or ids[id]) and not has[id] then list[#list + 1] = id; has[id] = true end
  end
  return list, has
end

local function count_of(at)
  local n = read_u32(at)
  return n < 0x80000000 and n or 0
end

-- The CDs you really have (their ids are there; the CD itself may be gone from the world), and those left.
function C.found(p)
  local _, cds = world()
  local list, has = real(p + IDS, count_of(p + G.P_CDS))
  local left = {}
  for _, cd in ipairs(cds) do
    if not has[cd.id] and #list + #left < G.CD_MAX then left[#left + 1] = cd end
  end
  return list, left
end

function C.unlock(ctx, p)
  local list, left = C.found(p)
  if #left == 0 then
    return #list > 0 and string.format("All %d CDs already found", #list) or "The hidden CDs aren't loaded yet"
  end
  local before = count_of(p + G.P_CDS)
  for _, cd in ipairs(left) do list[#list + 1] = cd.id end
  for i, id in ipairs(list) do write_u32(p + IDS + (i - 1) * 4, id) end
  write_u32(p + G.P_CDS, #list)
  -- Found, and out of the world, the way loading a save does it.
  for _, cd in ipairs(left) do
    write_u32(cd.kind + 112, read_u32(cd.kind + 112) + 1)
    local functions = read_u32(cd.item)
    if (G.call(ctx, read_u32(functions + 20), { cd.item }) & 0xFF) ~= 0 then
      G.call(ctx, read_u32(functions + 12), { cd.item })
    end
  end
  if #list > before then
    local buf = G.buffer(ctx, 3)
    write_u32(buf, #list - before)
    G.call(ctx, G.STAT_ADD, { G.STAT_CDS, buf })
  end
  for k = 1, math.min(6, #list // 10) do
    G.call(ctx, G.UNLOCK, { G.call(ctx, G.UNLOCK_HASH, { G.cstr(ctx, "cd_collectible" .. k, 0), 0 }) })
  end
  return string.format("All %d CDs found: every bonus song unlocked", #list)
end

-- A save about to be loaded: ids no item has make way for CDs that aren't in the list, or go.
function C.mend(save)
  local count = count_of(save + SAVE_COUNT)
  if count == 0 then return end
  local ids, cds = world()
  local whole = count <= G.CD_MAX
  for i = 0, math.min(count, G.CD_MAX) - 1 do
    if not ids[read_u32(save + SAVE_IDS + i * 4)] then whole = false break end
  end
  if whole then return end
  local list, has = real(save + SAVE_IDS, count, ids)
  local kept = #list
  for _, cd in ipairs(cds) do
    if #list >= math.min(count, G.CD_MAX) then break end
    if not has[cd.id] then list[#list + 1] = cd.id end
  end
  for i, id in ipairs(list) do write_u32(save + SAVE_IDS + (i - 1) * 4, id) end
  write_u32(save + SAVE_COUNT, #list)
  wml.log(string.format("hidden CDs: this save has %d, %d of them known; loaded with %d", count, kept, #list))
end

function C.install()
  G.hook(LOAD_FOUND, function(ctx)
    local save = ctx:r(3) & 0xFFFFFFFF
    if G.pointer_ok(save) then
      local ok, err = pcall(C.mend, save)
      if not ok then wml.log("hidden CDs: " .. tostring(err)) end
    end
    ctx:call_original()
  end)
end

return C
