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
-- Kept out of your way: none while you stand still, none right at the camera, and in Precise Aim
-- only the ones behind you (seen past your shoulder they'd sit across your sights), fading as the
-- aim comes up.
local M = {}
M.MAX = 10                 -- echoes at once
M.EVERY = .08              -- seconds between echoes (real time)
M.LIFE = 1.2               -- seconds an echo lasts
M.ALPHA = 1.7              -- the newest echo's strength (held under CAP: never solid)
M.CAP = .9                 -- the most see-through value an echo gets (1 = solid; .9 = 90% there, as asked)
M.DARK = .25               -- how much of the light at your spot the echoes get, times TINT
-- (2.6.107's amber cast read as a colour, not a shadow; asked for: dark and mostly solid, so a
-- dark silhouette at CAP's 90% that stands out by shape against the lit world)
M.TINT = {1, 1, 1}
-- (and spread out: by time alone, 0.08 s apart, they bunched up 10-15 cm behind you, hidden by your
-- own body from the camera behind; each one now waits until you're this far from the last)
M.SPACING = .5
M.list = {}
local max, min, sqrt = math.max, math.min, math.sqrt

M.ADDR = {draw = 0x82194FF8, copy = 0x82702900, bones = 0x826F6838, alloc = 0x8271B570,
  -- how many meshes are queued this frame: see-through list, solid list (0x82195330 adds to one)
  queued_clear = 0x8370D774, queued_solid = 0x8370D768}
M.REPORTS = 6               -- echo draws described in wml.log (what the game did with them)
M.reported = 0
-- the memory: two descriptors, then one block an echo (person copy, stand-in owner, bone matrices)
local DESC = 256
local PERSON, OWNER, BONES = 4608, 3648, 256 * 48
local PERSON_COPY = 600            -- the person record's part the draw reads (+4484 set apart)
local SLOT = PERSON + OWNER + BONES
M.BYTES = 2 * DESC + M.MAX * SLOT

local function setting(name, default)
  local ok, v = pcall(wml.setting, name, default)
  return ok and tonumber(v) or default
end
local function u32(v) return (v or 0) & 0xFFFFFFFF end
local function pointer(v) return v and v >= 0x10000 and v < 0xC0000000 end
local function log(s) if wml.log then wml.log("bullet time afterimage: " .. s) end end

-- where echo k's pieces are
function M.slot(k)
  local base = M.mem + 2 * DESC + (k - 1) * SLOT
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
    handle = handle, record = u32(wml.read_u32(person + 4484))}
  if not M.said then M.said = true; log(string.format("copies of you made (%d bones, %d bytes each)", count, SLOT)) end
end

-- How strong echo e shows now (0 = left out), by its age, how far you've gone from it, and the
-- camera (view: {x,y,z, fx,fy,fz, aim 0..1}).
function M.alpha(e, now_at, view, strength)
  local life = 1 - e.age / M.LIFE
  if life <= 0 then return 0 end
  -- (eased, not straight: they hold their strength most of their life and go quickly at the end;
  -- 2.6.105's straight fade left most of the trail too faint to see)
  local a = M.ALPHA * strength * sqrt(life)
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
  return a
end

-- The echoes, drawn right after you, by the game's own character draw.
local function draw(ctx, G, mesh, person, saved)
  if #M.list == 0 then return end
  local owner = u32(wml.read_u32(person + 568))
  local handle = pointer(owner) and u32(wml.read_u32(owner + 3592)) or 0
  local record = u32(wml.read_u32(person + 4484))
  local strength = max(0, min(2, setting("bullet_time_afterimage", 1)))
  local work = M.mem + DESC
  local r = function(at) return wml.read_f32(person + at) end
  local now_at = {r(20), r(24), r(28)}
  local drawn = 0
  for i = 1, #M.list do                                   -- oldest first
    local e = M.list[i]
    local a = M.alpha(e, now_at, M.view, strength)
    -- the same body and outfit as when it was made (a change of clothes or model: left out)
    if a > .02 and e.mesh == mesh and e.handle == handle and e.record == record then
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
