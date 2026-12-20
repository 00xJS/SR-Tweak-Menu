-- SR Tweak Menu - living next to Snapshot (Ricsow's photo mode, a separate
-- native mod). Nothing here needs Snapshot: every check is a no-op without it.
--
-- Is it installed? Its folder sits next to ours: ../Snapshot/Snapshot.dll and
-- a mod.ini naming "Snapshot". Checked once at start (the loader has already
-- loaded every mod by the time our menu runs).
--
-- Is it open? Snapshot flies the game camera by pushing mode 5 on the camera
-- object at 0x827D9778, as our free camera does, and it refuses to open while
-- the camera is already in mode 5 (Begin() in its snapshot.cpp). So "mode 5
-- on, and not ours (free camera, orbit view) nor SR Creator's build camera"
-- means Snapshot has it.
--
-- Opening it from the menu: Snapshot only opens on the F9 key (read straight
-- from Windows), both sticks clicked, or its pause-menu tab, and exports
-- nothing, so the menu shows a row naming those controls instead. Pressing
-- its shortcut while our free camera is on turns ours off so a second press
-- opens Snapshot (it would otherwise refuse, the camera being in mode 5).
--
-- The handshake (docs/snapshot-handshake.md): a small block at 0x00F0C000
-- says when the menu's startup scripts are safe to run, so Snapshot can stop
-- matching our script text.

local G = require("game")

local S = {}
local CAM, MODE_FREE = 0x827D9778, 5
local CREATOR_BOX, CREATOR_MAGIC = 0x00F08000, 0x53524352
local PAD_BOTH_STICKS = 0x00C0

-- Handshake block. +0 magic 'SRTM', +4 layout version, +8 ready (1 when the
-- menu runs game scripts right away, 0 while it holds them), +12 the game Lua
-- state that ready applies to, +16 bits: 1 our free camera owns the camera.
S.BOX, S.MAGIC, S.VERSION = 0x00F0C000, 0x5352544D, 1

local function file_has(path, text)
  local f = io.open(path, "r")
  if not f then return false end
  local body = f:read("*a") or ""
  f:close()
  return text == nil or body:find(text, 1, true) ~= nil
end

function S.installed()
  if S._installed == nil then
    local dir = (wml.mod_folder or ".") .. "/../Snapshot/"
    S._installed = file_has(dir .. "Snapshot.dll") and file_has(dir .. "mod.ini", "name = Snapshot")
    wml.log("Snapshot photo mode " .. (S._installed and "found" or "not installed"))
  end
  return S._installed
end

-- SR Creator's build camera is flying (its mailbox, status bit 8): the two
-- cameras push and pop the same camera stack, so only one may run.
function S.creator_camera()
  return wml.read_u32(CREATOR_BOX) == CREATOR_MAGIC and ((wml.read_u32(CREATOR_BOX + 16) or 0) & 8) ~= 0
end

-- Snapshot has the camera: mode 5 is on, and it is not ours or SR Creator's.
function S.active(fc)
  if not S.installed() then return false end
  if wml.read_u32(CAM) ~= MODE_FREE then return false end
  if fc and (fc.on or fc.orbiting) then return false end
  if wml.read_u32(CREATOR_BOX) == CREATOR_MAGIC and (wml.read_u32(CREATOR_BOX + 16) & 8) ~= 0 then return false end
  return true
end

-- Snapshot's own shortcut went down this frame (F9, or both sticks clicked).
local was = false
function S.shortcut(buttons)
  if not S.installed() then return false end
  local ok, f9 = pcall(wml.key_down, "F9")
  local now = (ok and f9) or ((buttons or 0) & PAD_BOTH_STICKS) == PAD_BOTH_STICKS
  local edge = now and not was
  was = now
  return edge
end

local published = {}
function S.publish(ready, freecam)
  local L = wml.read_u32(G.LUA_STATE) or 0
  local bits = freecam and 1 or 0
  local r = ready and 1 or 0
  if published.r == r and published.L == L and published.bits == bits and wml.read_u32(S.BOX) == S.MAGIC then return end
  published.r, published.L, published.bits = r, L, bits
  wml.write_u32(S.BOX + 4, S.VERSION)
  wml.write_u32(S.BOX + 8, r)
  wml.write_u32(S.BOX + 12, L)
  wml.write_u32(S.BOX + 16, bits)
  wml.write_u32(S.BOX, S.MAGIC)
end

return S
