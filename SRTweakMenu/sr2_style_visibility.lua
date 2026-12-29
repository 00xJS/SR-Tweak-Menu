local G = require("game")
local catalog = require("sr2_style_catalog")
local FADE = require("sr2_fade_probe")
local M = {}
local read, write = wml.read_u32, wml.write_u32
local find_category, load_items = 0x82310350, 0x82310610
local item_base, item_size, item_limit = 0x8303C710, 96, 700
local checked = false

local function item_pointer(p)
  return p >= item_base and p < item_base + item_limit * item_size
    and (p - item_base) % item_size == 0
end

local function find_item(ctx, name)
  return G.call(ctx, G.ITEM_FIND, { G.cstr(ctx, name) })
end

local function hide_category(ctx, kind, imports)
  local category = G.call(ctx, find_category, { G.cstr(ctx, kind) })
  if not G.pointer_ok(category) then return 0 end
  local head, count = read(category + 12), read(category + 16)
  if not item_pointer(head) or count < 1 or count > item_limit then return 0 end

  -- Validate the whole circular list before changing any links.
  local kept, hidden, seen = {}, {}, {}
  local current = head
  for _ = 1, count do
    if not item_pointer(current) or seen[current] then return 0 end
    seen[current] = true
    local next_item = read(current + 4)
    if not item_pointer(next_item) or read(next_item) ~= current then return 0 end
    local list = imports[current] and hidden or kept
    list[#list + 1] = current
    current = next_item
  end
  if current ~= head or #kept == 0 or #hidden == 0 then return 0 end

  for i, item in ipairs(kept) do
    write(item, kept[i - 1] or kept[#kept])
    write(item + 4, kept[i + 1] or kept[1])
  end
  for _, item in ipairs(hidden) do
    write(item, 0)
    write(item + 4, 0)
  end
  write(category + 12, kept[1])
  write(category + 16, #kept)
  return #hidden
end

local function isolate(ctx)
  local by_kind = { Hair = {}, Eyebrows = {} }
  local found = 0
  for _, style in ipairs(catalog) do
    local item = find_item(ctx, style[1])
    if item_pointer(item) then
      by_kind[style[4]][item] = true
      found = found + 1
    end
  end
  if found == 0 then return 0, 0 end
  return found, hide_category(ctx, "Hair", by_kind.Hair) + hide_category(ctx, "Eyebrows", by_kind.Eyebrows)
end

G.hook(load_items, function(ctx)
  local base_load = (ctx:r(4) & 0xFFFFFFFF) == 0xFFFFFFFF
  ctx:call_original()
  if base_load then
    local result = ctx:r(3) & 0xFF
    local found, hidden = 0, 0
    if result ~= 0 then
      found, hidden = isolate(ctx)
      FADE.prepare(ctx, find_item(ctx, "htop sr2fade"))
    end
    wml.log(string.format("SR2 catalog: native load=%d, imports=%d, hidden from editor=%d", result, found, hidden))
  end
end)

function M.check(ctx)
  if checked or G.player() == 0 then return end
  checked = true
  local stock_hair = item_pointer(find_item(ctx, "afro"))
  local stock_brows = item_pointer(find_item(ctx, "eyebrows 4"))
  local found, hidden = isolate(ctx)
  wml.log(string.format("SR2 catalog: stock hair=%s, stock brows=%s, imports=%d, editor fallback removals=%d",
    tostring(stock_hair), tostring(stock_brows), found, hidden))
end

return M
