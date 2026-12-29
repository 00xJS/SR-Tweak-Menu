-- Locked Cars: the window smash take (assets/window_smash, export_smash_anim.py), played on the player when they
-- smash a car's window: three tugs on the locked handle, a look round, an elbow through the glass with the other
-- hand driving it, a reach in to the inside handle, and back into the stance the game's own door-open starts from.
--
-- 2.6.123 and 2.6.124 kept it out of every pack: the file was copied into low guest memory, given a record in the
-- game's animation table (0x826F92F8, paged in with 0x826F69A0) and played as a file (2.6.124 under a Slim Jim
-- slot's record). In play the track was gone the moment it started both times ("the take's track is gone after
-- 0.0 s") and the player just stood there till the door opened. Since 2.6.125 it plays exactly the way the Slim
-- Jim's moves already do in game: patch.lua writes it over an unused preload clip (SLOT, pml1_bs_walk_f) and adds
-- the set SET whose "sit Deal Drugs" action is that clip, with no prop; car_theft.lua plays the action through
-- that set (its JIM.play_take, the Slim Jim's own path). mod.ini window_smash_take = false: the old punch / kick.
local G = require("game")
local r32, w32 = wml.read_u32, wml.write_u32

local M = {}
M.SET, M.SLOT = "SRT_Smash", "pml1_bs_walk_f"
local ok_timing, timing = pcall(require, "window_smash_timing")
M.T = ok_timing and type(timing) == "table" and timing or nil
local UNITS = 4800                           -- track time a second

local function log(fmt, ...) wml.log("window smash: " .. string.format(fmt, ...)) end

-- 2.6.134: three window heights in the one file (export_smash_anim.py). The take is the same for every car up to
-- the elbow and again once the hand is back on the handle; the middle is in the file three times, built for sills
-- of 0.75, 1.00 and 1.25 m. M.T.segments says where each part sits ({ sill or false, first take frame, last take
-- frame, first file frame }): the 1.00 m part runs from the start, the low and high middles follow, and the shared
-- end is last, so the file still ends where the take does. M.frame moves the track (time and time before, as the
-- Slim Jim's pry loop does) into the chosen middle as it reaches it and on into the shared end, and gives back the
-- take's own frame. M.choose(seal) picks the middle nearest the car's window seal (car_theft JIM.line_up).
function M.choose(seal)
  local segs, best = M.T and M.T.segments, nil
  M.mid, M.sill, M.seg = nil, nil, nil
  if not segs then return end
  for i, sg in ipairs(segs) do
    if sg[1] and (not best or math.abs(sg[1] - seal) < math.abs(segs[best][1] - seal)) then best = i end
  end
  M.mid, M.sill = best, best and segs[best][1]
end
-- Which part a take frame belongs in: the shared end from its first frame, the chosen middle from its first.
local function part_for(f)
  local segs = M.T.segments
  local last, mid = segs[#segs], segs[M.mid or 1]
  if f >= last[2] then return #segs end
  if f >= mid[2] then return M.mid or 1 end
  return 1
end
-- The take's frame from a file frame, in the part the track is in now (M.seg), and the track moved if it should
-- be in another part. Returns the take's frame.
local function follow(tr, file_f)
  local segs = M.T.segments
  local cur = segs[M.seg or 1]
  local f = cur[2] + (file_f - cur[4])
  local want = part_for(f)
  if want ~= (M.seg or 1) then
    local to = segs[want]
    local shift = math.floor(((to[4] - to[2]) - (cur[4] - cur[2])) * UNITS / M.T.fps + 0.5)
    w32(tr + 12, math.max(0, r32(tr + 12) + shift)); w32(tr + 8, math.max(0, r32(tr + 8) + shift))
    M.seg = want
    M.jumps = (M.jumps or 0) + 1
  end
  return f
end
M.follow = follow   -- (for the tests)

-- Plays it on the player through `play(set, slot)` (car_theft's JIM.play_take: true and what it borrowed, or
-- false). The track's handle goes in M.handle. Returns true and the borrowed set's info, or false (the punch /
-- kick plays).
function M.play(ctx, p, F, play)
  M.handle, M.seg, M.jumps = nil, 1, 0
  if not M.mid then M.choose(1.0) end
  if not wml.setting("window_smash_take", true) or not M.T then return false end
  local ok, info = play(M.SET, M.SLOT)
  if not ok then
    log("it wouldn't play through %s (%s): the punch / kick plays", M.SET, M.SLOT)
    return false
  end
  M.handle = r32(p + 760)
  log("playing through %s (%s, track %d, state %d, the %.2f m sill)", M.SET, M.SLOT, M.handle & 0xFF, r32(p + 756), M.sill or 1)
  return true, info
end

-- The take's frame now, from its track (nil when the track isn't ours any more).
function M.frame(ctx, p, F)
  local h = M.handle
  if not h or r32(p + 760) ~= h or (h & 0xFF) > 8 then return nil end
  local owner = r32(p + G.ANIM_OWNER)
  if not G.pointer_ok(owner) then return nil end
  local ap = G.call(ctx, F.ANIM_PLAYER_OF, { r32(owner + G.OWNER_ANIM_PLAYER) })
  if not G.pointer_ok(ap) then return nil end
  local tr = ap + 7260 + (h & 0xFF) * 84
  if r32(tr) ~= (h >> 8) or (r32(tr + 16) & 0x400) == 0 then return nil end
  local file_f = r32(tr + 12) * M.T.fps / UNITS
  if not M.T.segments then return file_f end
  return follow(tr, file_f)
end

return M
