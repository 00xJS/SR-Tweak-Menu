-- SR Tweak Menu - bone probe (2.6.128): what the game itself computed for the player's skeleton while one of our
-- takes plays, written to wml.log so it can be compared bone by bone with the take file offline
-- (stage/tools/compare_probe.py). Read-only: memory reads and the game's own handle lookup.
--
-- What is read (from the game code, 2.6.128):
--   anim player = 0x826F0BC0([owner+3592]), owner = [human+568]
--   bone model matrices at anim player + 3072 + bone*48: 3 rows then position (row vectors: v * rows + pos);
--     the prop tags use these (0x826FB2F8 -> 0x8222AB98: tag rows * bone rows, tag pos * bone rows + bone pos)
--   the rig at [anim player + 7152]: bone count +36, tag count +48, tags at [+60] (60 or 56 bytes each)
--   tracks: 84 bytes each at anim player + 7260, +4 animation id, +12 time (4800ths), +16 flags (0x400 in use),
--     +20 rate, +28 / +32 weights
--   the person: position human+20, rows human+32; hand tag indexes human+2332 (right) and +2336 (left)
--   held props: count human+2420, rows from human+2424 (+0 start, +4 end, +8 left hand, +12 item)
local G = require("game")
local r32, rf = wml.read_u32, wml.read_f32
local M = { done = {} }

local ANIM_PLAYER_OF = 0x826F0BC0

local function floats(a, n)
  local t = {}
  for i = 0, n - 1 do t[#t + 1] = string.format("%.4f", rf(a + i * 4)) end
  return table.concat(t, " ")
end

-- Writes the probe once per (run, label). run: anything that changes per take (its start tick).
function M.at(ctx, p, run, label, frame)
  local key = tostring(run) .. ":" .. label
  if M.done[key] then return end
  M.done[key] = true
  local ok, err = pcall(function()
    local owner = r32(p + G.ANIM_OWNER)
    if not G.pointer_ok(owner) then wml.log("bone probe " .. label .. ": no animation owner") return end
    local ap = G.call(ctx, ANIM_PLAYER_OF, { r32(owner + 3592) })
    if not G.pointer_ok(ap) then wml.log("bone probe " .. label .. ": no anim player") return end
    local rig = r32(ap + 7152)
    local nb = G.pointer_ok(rig) and r32(rig + 36) or 0
    if nb < 1 or nb > 64 then nb = 41 end
    wml.log(string.format("bone probe %s f=%.2f: person pos %s rows %s; tags right %d left %d; bones %d tags %d; owner+3616 %08X",
      label, frame or -1, floats(p + 20, 3), floats(p + 32, 9), r32(p + 2332), r32(p + 2336), nb,
      G.pointer_ok(rig) and r32(rig + 48) or -1, r32(owner + 3616)))
    local tr = {}
    for i = 0, 8 do
      local t = ap + 7260 + i * 84
      local flags = r32(t + 16)
      if flags & 0x400 ~= 0 then
        tr[#tr + 1] = string.format("[%d id %d time %d flags %08X rate %.3f w %.3f %.3f]", i, r32(t + 4), r32(t + 12),
          flags, rf(t + 20), rf(t + 28), rf(t + 32))
      end
    end
    wml.log(string.format("bone probe %s tracks: %s", label, table.concat(tr, " ")))
    for b = 0, nb - 1 do
      wml.log(string.format("bone probe %s B%d %s", label, b, floats(ap + 3072 + b * 48, 12)))
    end
    local n = r32(p + 2420)
    for i = 0, math.min(n, 2) - 1 do
      local row = r32(p + 2424 + i * 4)
      if G.pointer_ok(row) then
        wml.log(string.format("bone probe %s prop %d: frames %d-%d left %d item %08X", label, i, r32(row), r32(row + 4),
          r32(row + 8), r32(row + 12)))
      end
    end
  end)
  if not ok then wml.log("bone probe " .. label .. ": " .. tostring(err)) end
end

return M
