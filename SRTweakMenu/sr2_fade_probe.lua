local G = require("game")
local R = require("juiced_runtime")
local read, byte = wml.read_u32, wml.read_u8
local M = {}
local player, fade, stock, worn_name, last_status
local watched_mesh, last_draw
local FLAG_FIND = 0x8230FE90
local FADE_MESH_ID = 845

function M.prepare(ctx, item)
  if not G.pointer_ok(item) or read(item + 32) ~= 1 then return end
  local option = read(item + 28)
  if not G.pointer_ok(option) or read(option + 8) ~= FADE_MESH_ID then return end
  if read(option + 32) ~= 1 then return end
  local incompatible = read(option + 28)
  if not G.pointer_ok(incompatible) then return end
  local hat = G.call(ctx, FLAG_FIND, { G.cstr(ctx, "HAT ACTIVE") })
  if hat == 0xFFFFFFFF or read(incompatible) ~= hat then return end
  -- Only this one imported wear option has no alternate hat mesh.
  wml.write_u32(option + 32, 0)
  wml.log("SR2 hair render: cleared Fade's inherited hat restriction after catalog load")
end

local function render_status(record, asset)
  local first = read(record)
  local node = first
  for _ = 1, 54 do
    if not G.pointer_ok(node) then break end
    local component = read(node + 12)
    if G.pointer_ok(component) then
      local name = R.text(read(component))
      if name and name:lower():find(asset, 1, true) then
        local mesh = read(component + 8)
        local slot = read(node)
        local active = G.pointer_ok(slot) and read(slot + 24) == 0 and byte(node + 4) == 0
        local ready = (byte(component + 132) & 0x80) ~= 0
        return string.format("component present, slot active=%s, render ready=%s, mesh=%s",
          tostring(active), tostring(ready), tostring(G.pointer_ok(mesh))), mesh
      end
    end
    node = read(node + 16)
    if node == first then break end
  end
  return "no matching render component"
end

function M.draw(ctx)
  local mesh = ctx:r(3) & 0xFFFFFFFF
  if not watched_mesh or mesh ~= watched_mesh or (ctx:r(4) & 0xFFFFFFFF) ~= player then
    ctx:call_original()
    return
  end
  local descriptor = ctx:r(5) & 0xFFFFFFFF
  local alpha = G.pointer_ok(descriptor) and wml.read_f32(descriptor + 4) or -1
  local root = read(mesh + 48)
  local groups = G.pointer_ok(root) and wml.read_u16(root + 28) or 0
  ctx:call_original()
  local submitted = (ctx:r(3) & 0xFFFFFFFF) ~= 0
  local state = string.format("%s/%s/%d", tostring(submitted), tostring(alpha > 0), groups)
  if state ~= last_draw then
    last_draw = state
    wml.log(string.format("SR2 hair draw: %s draw packet=%s alpha=%.3f mesh groups=%d",
      worn_name, tostring(submitted), alpha, groups))
  end
end

function M.check(ctx, features, tick)
  if tick % 30 ~= 0 then return end
  local p = G.player()
  if p ~= player then
    player, fade, stock, worn_name, last_status = p, nil, nil, nil, nil
    watched_mesh, last_draw = nil, nil
  end
  if p == 0 then return end
  if fade == nil then
    fade = G.call(ctx, G.ITEM_FIND, { G.cstr(ctx, "htop sr2fade") })
    stock = G.call(ctx, G.ITEM_FIND, { G.cstr(ctx, "short clippered") })
    M.prepare(ctx, fade)
  end
  if fade == 0 then return end
  local record = read(p + G.CUSTOM)
  if not G.pointer_ok(record) then return end
  local name
  for _, item in ipairs(features.worn(p)) do
    if item.item == fade then name = "htop_sr2fade"; break end
    if item.item == stock then name = "htop_shortclippered"; break end
  end
  if not name then
    worn_name, last_status = nil, nil
    watched_mesh, last_draw = nil, nil
    return
  end
  local status, mesh = render_status(record, name)
  if name ~= worn_name or mesh ~= watched_mesh then last_draw = nil end
  watched_mesh = mesh and G.pointer_ok(mesh) and mesh or nil
  if name ~= worn_name or status ~= last_status then
    wml.log("SR2 hair render: " .. name .. " registered as worn; " .. status)
    worn_name, last_status = name, status
  end
end

return M
