-- Bullet Time afterimages, Sandevistan style: while Bullet Time runs and you move, copies of you
-- are left behind a few times a second - your real character, the body and everything you wear,
-- head to toe, in the pose you had there - darker and see-through, each fading as you pull away.
--
-- They are drawn by the game itself. Your character is put on screen by 0x82194FF8(mesh, person,
-- descriptor): the body through 0x82195330, then every worn piece (the outfit's record at
-- person+4484, laid out by 0x8248E118), each mesh placed by the person's spot (+20) and rows (+32),
-- its bounds (+240, +252), and posed by the bone matrices its animation owner (+568) hands over:
-- owner+3616 points at this frame's matrices (48 bytes a bone, in the model's own space, how many
-- from 0x826F6838(owner+3592)), and only when it's empty does the game build them.
--
-- So each echo keeps, in memory of its own: a copy of your person record as it was (spot, rows,
-- bounds, model), a stand-in animation owner whose +3616 points at a copy of that moment's bone
-- matrices, and your draw descriptor with its see-through value (+4: under 1 puts the meshes in the
-- game's see-through list, as people fading in are) and its light (+16..+24) turned down. Right
-- after the game draws you, the same call is made again for each echo: the game's own meshes,
-- textures and clothes, nothing redrawn by hand. Nothing in the game's lists points at the copies.
--
-- What you hold is not part of that draw. The game puts it on screen right after it (0x824659E0): the
-- item at person+3548, where the hand has it from 0x82473208(person, spot, rows), and then
-- 0x82195860(mesh, spot, rows, a fresh descriptor, 0, f1 = -1). An echo keeps the spot and the rows of its
-- moment and is drawn the same way, under the same conditions, while you still hold that very thing.
-- Read from the game's code and not seen in play yet, so it goes through inner_guard.
--
-- Kept out of your way: none while you stand still, none right at the camera, and in Precise Aim
-- only the ones behind you (seen past your shoulder they'd sit across your sights), fading as the
-- aim comes up.
local M = {}
M.MAX = 5
M.EVERY = .055
M.LIFE = .88
M.ALPHA = .30
M.CAP = .30
M.DARK = .65
M.TINT = {1, 1, 1}
-- (and spread out: by time alone, 0.08 s apart, they bunched up 10-15 cm behind you, hidden by your
-- own body from the camera behind; each one now waits until you're this far from the last)
M.SPACING = .40
M.list = {}
local max, min, sqrt = math.max, math.min, math.sqrt

M.ADDR = {draw = 0x82194FF8, copy = 0x82702900, bones = 0x826F6838, alloc = 0x8271B570,
  -- how many meshes are queued this frame: see-through list, solid list (0x82195330 adds to one)
  hand = 0x82473208, item = 0x82195860, fresh = 0x82122350, resting = 0x82448010, drawn = 0x82474878,
  queued_clear = 0x8370D774, queued_solid = 0x8370D768}
M.REPORTS = 6               -- echo draws described in wml.log (what the game did with them)
M.reported = 0
-- the memory: one saved descriptor plus one per pose, then one block an echo (person copy, stand-in owner, bone matrices)
local DESC = 256
local PERSON, OWNER, BONES = 4608, 3648, 256 * 48
local PERSON_COPY = 600            -- the person record's part the draw reads (+4484 set apart)
local SLOT = PERSON + OWNER + BONES
local GUN = 64                     -- spot (12 bytes) and rows (36) of what you hold, one an echo, and one descriptor for all
M.GUNS = (M.MAX + 1) * DESC + M.MAX * SLOT
M.BYTES = M.GUNS + M.MAX * GUN + DESC

local function setting(name, default)
  local ok, v = pcall(wml.setting, name, default)
  return ok and tonumber(v) or default
end
local function u32(v) return (v or 0) & 0xFFFFFFFF end
local function pointer(v) return v and v >= 0x10000 and v < 0xC0000000 end
local function log(s) if wml.log then wml.log("bullet time afterimage: " .. s) end end

-- where echo k's pieces are
function M.slot(k)
  local base = M.mem + (M.MAX + 1) * DESC + (k - 1) * SLOT
  return base, base + PERSON, base + PERSON + OWNER
end

-- Memory of its own, once (from the game's update, never from the draw).
function M.prepare(ctx, G)
  if M.mem or M.off or M.no_memory then return M.mem ~= nil end
  local mem = G.call(ctx, M.ADDR.alloc, {0, M.BYTES, 0x3000, 4})
  if not pointer(mem) or mem + M.BYTES >= 0xC0000000 then
    M.no_memory = true
    log("no memory for the copies of you; off")
    return false
  end
  for at = 0, M.BYTES - 4, 4 do wml.write_u32(mem + at, 0) end
  M.mem = mem
  return true
end

-- The game's own functions, called from inside the draw with only a little stack room (the
-- character draw takes 15 KB of its own; the usual 24 KB on top isn't needed here).
local function call(ctx, G, fn, args)
  local keep = G.SCRATCH
  G.SCRATCH = 0x1100
  local ok, r = pcall(G.call, ctx, fn, args)
  G.SCRATCH = keep
  if not ok then error(r, 0) end
  return r
end

-- What is in your hand right now, if the game would draw it: the item, its kind and its mesh.
local function held(ctx, G, person)
  local r, b = function(at) return u32(wml.read_u32(at)) end, function(at) return wml.read_u8(at) or 0 end
  local item = r(person + 3548)
  if not pointer(item) or r(person + 3524) ~= 0 or r(person + 508) == 23 then return end
  if b(person + 2328) ~= 0 or r(person + 2332) >= 0x80000000 or r(person + 212) & 0x8000 ~= 0 then return end
  if b(person + 3594) & 0x20 ~= 0 then return end                      -- a spray can
  local kind, info = r(item + 8), r(item + 16)
  if not pointer(kind) then return end
  -- something else is in that hand instead
  local other = r(person + 2380)
  other = pointer(other) and r(other + 8) or 0
  if pointer(other) and r(other + 20) ~= 0 and r(other + 44) ~= 1 and not (pointer(info) and b(info + 12) & 0x80 ~= 0) then return end
  local model = r(kind + 16)
  local mesh = pointer(model) and r(model + 72) or 0
  if not pointer(mesh) then return end
  return item, kind, mesh
end
M.held = held
-- Unproven calls: written down before the first one, and off for this version if the game closed in it.
local function guarded(key, fn)
  if M.guard == nil then
    local ok, g = pcall(function()
      local folder = wml.mod_folder
      return require("inner_guard").new(type(folder) == "string" and folder .. "/afterimage_guard.txt" or nil, require("inner_probe").version, wml.log)
    end)
    M.guard = ok and g or false
  end
  if M.guard then return M.guard:run(key, fn) end
end
local function keep_gun(ctx, G, person, e)
  local item, kind, mesh = held(ctx, G, person)
  if not item then return end
  -- (put away for a moment: the game leaves it out as well)
  if call(ctx, G, M.ADDR.resting, {person}) & 255 ~= 0 and wml.read_u32(person + 216) & 0x80000000 == 0
    and call(ctx, G, M.ADDR.drawn, {person}) & 255 == 0 then return end
  local at = M.mem + M.GUNS + (e.slot - 1) * GUN
  call(ctx, G, M.ADDR.hand, {person, at, at + 16})
  local x, y, z = wml.read_f32(at), wml.read_f32(at + 4), wml.read_f32(at + 8)
  -- (a hand is never far from its owner: anything else is not a place)
  if not (x == x and y == y and z == z) or math.abs(x - e.at[1]) + math.abs(z - e.at[3]) > 4 or math.abs(y - e.at[2]) > 4 then return end
  e.gun = {item = item, kind = kind, mesh = mesh, at = at, spot = {x, y, z}}
end
local function draw_gun(ctx, G, e, now, a, saved)
  local g = e.gun
  if not now or now[1] ~= g.item or now[2] ~= g.kind or now[3] ~= g.mesh then return end
  local d = M.mem + M.GUNS + M.MAX * GUN
  call(ctx, G, M.ADDR.fresh, {d})
  wml.write_u32(d, 0x80000 | (wml.read_u8(now[4] + 212) & 1 == 0 and 1 or 0))
  wml.write_f32(d + 4, min(M.CAP, a))
  for c = 0, 2 do
    local l = wml.read_f32(saved + 16 + c * 4)
    if l == l then wml.write_f32(d + 16 + c * 4, l * M.DARK * M.TINT[c + 1]) end
  end
  wml.write_u32(d + 228, wml.read_u32(g.kind))
  local shown = e.shown or e.at
  for k = 1, 3 do wml.write_f32(g.at + (k - 1) * 4, g.spot[k] + shown[k] - e.at[k]) end
  local r1 = G.SCRATCH
  G.SCRATCH = 0x1100
  local ok, err = pcall(G.call, ctx, M.ADDR.item, {g.mesh, g.at, g.at + 16, d, 0}, -1)
  G.SCRATCH = r1
  if not ok then error(err, 0) end
  if not M.said_gun then M.said_gun = true; log("what you hold is in the copies as well") end
end

-- A new echo from what was just drawn: this frame's bones and your record as it is now.
local function capture(ctx, G, mesh, person)
  local owner = u32(wml.read_u32(person + 568))
  if not pointer(owner) then return end
  local bones = u32(wml.read_u32(owner + 3616))
  local handle = u32(wml.read_u32(owner + 3592))
  if not pointer(bones) then return end
  local count = call(ctx, G, M.ADDR.bones, {handle})
  if count < 1 or count > 256 then
    if not M.said_count then M.said_count = true; log("the body has " .. count .. " bones; none made") end
    return
  end
  -- the slot the oldest echo had (or a free one)
  local used = {}
  for _, e in ipairs(M.list) do used[e.slot] = true end
  local k
  for i = 1, M.MAX do if not used[i] then k = i break end end
  if not k then k = table.remove(M.list, 1).slot end
  local p, o, b = M.slot(k)
  call(ctx, G, M.ADDR.copy, {p, person, PERSON_COPY})
  call(ctx, G, M.ADDR.copy, {b, bones, count * 48})
  wml.write_u32(p + 568, o)
  wml.write_u32(p + 4484, wml.read_u32(person + 4484))
  wml.write_u32(o + 3592, handle)
  wml.write_u32(o + 3616, b)
  local r = function(at) return wml.read_f32(person + at) end
  M.list[#M.list + 1] = {slot = k, age = 0, at = {r(20), r(24), r(28)}, mesh = mesh, count = count,
    bounds={r(240),r(244),r(248),r(252),r(256),r(260)}, handle = handle, record = u32(wml.read_u32(person + 4484))}
  local e = M.list[#M.list]
  guarded("gunspot", function() keep_gun(ctx, G, person, e) end)
  if not M.said then M.said = true; log(string.format("copies of you made (%d bones, %d bytes each)", count, SLOT)) end
end

-- How strong echo e shows now (0 = left out), by its age, how far you've gone from it, and the
-- camera (view: {x,y,z, fx,fy,fz, aim 0..1}).
function M.alpha(e, now_at, view, strength)
  local life = 1 - e.age / M.LIFE
  if life <= 0 then return 0 end
  -- Rank follows the trail around corners, independent of camera direction.
  -- The last two lose opacity more rapidly as the next pose approaches.
  local rank = e.rank or 0
  local tail = max(0,rank-2)
  local a = min(M.CAP,M.ALPHA*strength)*life^(1.05+.48*tail)
    * (1-.09*rank-.065*tail*tail)
  if now_at then
    local d = sqrt((e.at[1] - now_at[1]) ^ 2 + (e.at[3] - now_at[3]) ^ 2)
    if d > 12 then return 0 end                           -- (a teleport: not you any more)
    a = a * max(0, min(1, (d - .3) / .3))                 -- still inside you: left out
  end
  if view then
    local fx, fy, fz = view[4], view[5], view[6]
    local function depth(x, y, z) return (x - view[1]) * fx + (y + 1 - view[2]) * fy + (z - view[3]) * fz end
    local de = depth(e.at[1], e.at[2], e.at[3])
    if de < 1.3 then return 0 end                         -- right at the camera
    local aim = max(0, min(1, view[7] or 0))
    if aim > 0 and now_at then
      local dp = depth(now_at[1], now_at[2], now_at[3])
      -- aiming: only the ones further off than you (behind your shoulder, out of your sights)
      if de < dp + .5 then a = a * (1 - aim) end
      a = a * (1 - .5 * aim)
    end
  end
  return max(0,a)
end

-- Advance each copied root along the trail as the next sample approaches.
-- Always start from captured coordinates, even on a second camera pass.
function M.progress(last,now)
  local d=sqrt((now[1]-last.at[1])^2+(now[3]-last.at[3])^2)
  if d>3 then return 0 end
  return min(1,last.age/M.EVERY,d/M.SPACING)
end
local function slide(e,nextPose,f)
  local p=M.slot(e.slot)
  e.shown=e.shown or {}
  if nextPose.mesh~=e.mesh or nextPose.handle~=e.handle or nextPose.record~=e.record then f=0 end
  for k=1,3 do if math.abs(nextPose.at[k]-e.at[k])>3 then f=0 end end
  for k=1,3 do
    local delta=(nextPose.at[k]-e.at[k])*f
    e.shown[k]=e.at[k]+delta
    wml.write_f32(p+16+4*k,e.shown[k])
    wml.write_f32(p+236+4*k,e.bounds[k]+delta)
    wml.write_f32(p+248+4*k,e.bounds[k+3]+delta)
  end
end

-- The echoes, drawn right after you, by the game's own character draw.
local function draw(ctx, G, mesh, person, saved)
  if #M.list == 0 then return end
  local owner = u32(wml.read_u32(person + 568))
  local handle = pointer(owner) and u32(wml.read_u32(owner + 3592)) or 0
  local record = u32(wml.read_u32(person + 4484))
  local strength = max(0, min(2, setting("bullet_time_afterimage", 1)))
  local r = function(at) return wml.read_f32(person + at) end
  local now_at = {r(20), r(24), r(28)}
  local drawn = 0
  local hand = {held(ctx, G, person)}
  hand[4] = person
  local phase=M.progress(M.list[#M.list],now_at)
  for i=1,#M.list-1 do slide(M.list[i],M.list[i+1],phase) end
  for i = 1, #M.list do                                   -- oldest first
    local e = M.list[i]
    local pos=e.shown or e.at
    e.rank = #M.list-i + (i<#M.list and phase or 0)
    local a = M.alpha({at=pos,age=e.age,rank=e.rank}, now_at, M.view, strength)
    local work = M.mem + e.slot * DESC
    -- Looking straight down the trail stacks several transparent bodies.
    -- Attenuate overlapping silhouettes using their separation across the view.
    if M.view and a>0 then
      local x,z=M.view[4],M.view[6]
      local n=sqrt(x*x+z*z)
      if n>.1 then
        local overlap=0
        for j=i+1,#M.list do
          local q=M.list[j].shown or M.list[j].at
          local side=math.abs((pos[1]-q[1])*z-(pos[3]-q[3])*x)/n
          overlap=overlap+max(0,1-side/.58)
        end
        a=a/(1+.36*overlap)
      end
    end
    -- the same body and outfit as when it was made (a change of clothes or model: left out)
    if a > .005 and e.mesh == mesh and e.handle == handle and e.record == record then
      call(ctx, G, M.ADDR.copy, {work, saved, DESC})
      wml.write_f32(work + 4, min(M.CAP, a))
      for c = 0, 2 do
        local l = wml.read_f32(work + 16 + c * 4)
        if l == l then wml.write_f32(work + 16 + c * 4, l * M.DARK * M.TINT[c + 1]) end
      end
      wml.write_u32(work + 40, 0)                         -- (no distance fade of the person's own)
      local p = M.slot(e.slot)
      local c0, s0 = wml.read_u32(M.ADDR.queued_clear), wml.read_u32(M.ADDR.queued_solid)
      local got = call(ctx, G, M.ADDR.draw, {mesh, p, work})
      drawn = drawn + 1
      if e.gun then guarded("gunecho", function() draw_gun(ctx, G, e, hand[1] and hand, a, saved) end) end
      if M.reported < M.REPORTS then
        M.reported = M.reported + 1
        local d = sqrt((e.at[1] - now_at[1]) ^ 2 + (e.at[3] - now_at[3]) ^ 2)
        log(string.format("echo %d: see-through %.2f, %.2f m from you, the draw gave %08X; queued %d see-through, %d solid meshes (age %.2f s)",
          M.reported, min(M.CAP, a), d, got or 0, (wml.read_u32(M.ADDR.queued_clear) or 0) - (c0 or 0),
          (wml.read_u32(M.ADDR.queued_solid) or 0) - (s0 or 0), e.age))
      end
    end
  end
  if drawn > 0 and not M.said_drawn then M.said_drawn = true; log(drawn .. " drawn by the game's character draw") end
end

-- The hook on the character draw: you are drawn as always, then your echoes.
function M.hook(ctx, G)
  local person = u32(ctx:r(4))
  if M.inside or M.off or not M.mem or person ~= M.person or not (M.want or #M.list > 0) then
    ctx:call_original()
    return
  end
  local mesh, desc = u32(ctx:r(3)), u32(ctx:r(5))
  M.inside = true
  local original = false
  local ok, err = pcall(function()
    -- (the draw changes its descriptor as it goes: the one the echoes get is kept from before)
    call(ctx, G, M.ADDR.copy, {M.mem, desc, DESC})
    ctx:call_original()
    original = true
    if M.want then M.want = false; capture(ctx, G, mesh, person) end
    draw(ctx, G, mesh, person, M.mem)
  end)
  M.inside = false
  if not ok then
    M.off, M.list = true, {}
    log("stopped: " .. tostring(err))
    if not original then ctx:call_original() end
  end
end

function M.install(G)
  if M.installed then return end
  M.installed = true
  if not G.hook(M.ADDR.draw, function(ctx) M.hook(ctx, G) end) then
    M.off = true
    log("the character draw couldn't be hooked; no copies of you")
  end
end

-- Each update. on: Bullet Time running (eased 0..1); moving: metres a second you're moving; person:
-- you; view: the camera {x,y,z, fx,fy,fz, aim}.
M.timer = 0
function M.update(dt, on, moving, person, view)
  dt = max(0, min(.1, dt or 0))
  M.person, M.view = person, view
  for i = #M.list, 1, -1 do
    local e = M.list[i]
    e.age = e.age + dt
    if e.age > M.LIFE then table.remove(M.list, i) end
  end
  if M.off or not M.mem or (on or 0) < .5 or setting("bullet_time_afterimage", 1) <= 0 or (moving or 0) < 1.2 then
    M.timer, M.want = M.EVERY * .5, false
    return
  end
  M.timer = M.timer + dt
  if M.timer < M.EVERY then return end
  local last = M.list[#M.list]
  if last and person and person ~= 0 then
    local x, z = wml.read_f32(person + 20), wml.read_f32(person + 28)
    if x == x and z == z and sqrt((x - last.at[1]) ^ 2 + (z - last.at[3]) ^ 2) < M.SPACING then return end
  end
  M.timer = 0
  M.want = true                                           -- (made at your next draw)
end
function M.clear() M.list, M.want = {}, false end
-- (the 2D pass draws nothing for them any more: they're in the world)
function M.ops() return {} end
return M
