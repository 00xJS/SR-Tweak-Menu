-- SR Tweak Menu - Locked Cars: who sees you at it. Its own switch (Locked Cars: No Witnesses), and
-- its own failure: an error in here turns this off and leaves the cars working.
--
--  * Police within 20 m who can see you: one star. You stay at the car if you want to risk it.
--  * Anyone else who isn't in a gang: notoriety builds slowly from nothing up to level 1, and
--    someone who watches for long enough does something about it. They show as a white dot on
--    the map until they've gone or you've stopped them:
--      with a phone (not everyone has one): they call it in and run off;
--      with an officer on the map too far off to see you: they run to him and tell him;
--      with neither: they run off, and an officer turns up at least 30 m from you.
--  * A wall or a fence takes most of it away, the more so the further off they are
--    (car_theft_game.lua's vision), from the game's own line of sight.

local G = require("game")
local GAME = require("car_theft_game")
local r8, r32, rf, w8 = wml.read_u8, wml.read_u32, wml.read_f32, wml.write_u8
local w32, wf = wml.write_u32, wml.write_f32

local W = { random = math.random }
local F, L, raise
-- los_check_do: the answer (0 not asked yet, 1 waiting, 2 clear, 3 blocked), and asking.
local LOS_STATE, LOS_ASK = 0x820EBB48, 0x820EB728
local FLEE = 0x820BFBE0                 -- flee_do: (who, from whose handle, flags); 2 flee, 16 however far
local FLEE_FAR = 18
local MOVE_INIT, MOVE_ORDER = 0x824A36F0, 0x82441670   -- as move_to_do: a position, with a speed
local RUN = 2
-- The dot: the enemy's dot in white (features.lua draws it for everyone in F.white_dots), and the
-- game told to keep them on the radar.
local ALWAYS_SHOWN, ALWAYS_SHOWN_BIT = 3616, 0x20      -- minimap_npc_always_show
local OFFICER = "LW_X_M_Officer_01"
local CAM = 0x827D9778

local SEARCH_RANGE = 28                 -- metres: who's worth watching (they may walk into range)
local LOS_FRESH = 50                    -- updates a clear line of sight counts for: then it's asked again
local PULSE_GAP = 60                    -- updates between a witness's pulses on the radar
local HEAT_TIME = 22                    -- seconds in plain sight to reach level 1
local COP_TIME = 0.8                    -- seconds in plain sight for an officer to be sure
local WATCH_TIME = 2.5                  -- seconds someone watches before they act on it
local PHONE_CHANCE = 0.55
local MAX_MARKED = 3
local PHONE_SECONDS, RUN_SECONDS, GONE_SECONDS = 7, 10, 20

local tick = 0
local people, order, sweep_list, sweep_at, next_los = {}, {}, {}, 0, 1
local marked, heat, caught, doing = {}, 0, false, false
local said, said_until = nil, 0
local teams

local function log(fmt, ...) wml.log("locked cars: " .. string.format(fmt, ...)) end
local function pos_of(o) return rf(o + 20), rf(o + 24), rf(o + 28) end
-- Once, for this car: being seen again and again doesn't need saying again and again.
local told, last_crime = {}, 0
local function say(words)
  if told[words] then return end
  told[words] = true
  said, said_until = words, tick + 150
  -- (one notice at a time: loadout.lua shows it when the one before has had its turn)
  if L and L.tell then L.tell(words) end
end
local alarm_on = false   -- a car alarm going where you are (car_theft.lua says)

-- Pimps and hustlers (PD_X_M_Pimp-02 and so on) don't report a car any more than a gang member does.
local function keeps_quiet(o)
  local def = r32(o + G.HUMAN_DEF)
  local namep = G.pointer_ok(def) and r32(def + G.D.NAME) or 0
  if not G.pointer_ok(namep) then return false end
  local chars = {}
  for i = 0, 39 do
    local c = r8(namep + i)
    if c == 0 then break end
    chars[#chars + 1] = string.char(c)
  end
  local name = table.concat(chars):lower()
  return name:find("pimp", 1, true) ~= nil or name:find("hustler", 1, true) ~= nil
end

local function here(rec)
  local o = rec.object
  return G.pointer_ok(o) and r32(o + 68) == rec.handle and r32(o + 72) == 1 and rf(o + G.P.HEALTH) > 0
end

local function teams_of(ctx)
  if teams then return teams end
  local function team(name) return G.call(ctx, G.TEAM_LOOKUP, { G.cstr(ctx, name, 1) }) end
  teams = { police = team("Police"), ours = team("Playas"), gangs = {} }
  for _, name in ipairs({ "Vice Lords", "Los Carnales", "Rollerz" }) do
    local t = team(name)
    if t and t ~= 0xFFFFFFFF then teams.gangs[t] = true end
  end
  return teams
end

-- A bit of the object table each update.
local function sweep(ctx, p)
  local t = teams_of(ctx)
  local px, py, pz = pos_of(p)
  for i = sweep_at, math.min(sweep_at + 255, 4095) do
    local o = r32(G.OBJECTS + 12 + i * 16)
    if o ~= 0 and o ~= p and G.pointer_ok(o) and r32(o + 72) == 1 and rf(o + G.P.HEALTH) > 0 then
      local team = r32(o + 232)
      if team ~= t.ours and not t.gangs[team] and not keeps_quiet(o) then
        local x, y, z = pos_of(o)
        local dx, dy, dz = x - px, y - py, z - pz
        if dx * dx + dy * dy + dz * dz < SEARCH_RANGE * SEARCH_RANGE then
          local police = team == t.police
          local in_car = r32(o + G.P.VEHICLE) ~= 0 and r32(o + G.P.VEHICLE) ~= 0xFFFFFFFF
          -- (an officer sees you from his car too; a pedestrian's on foot)
          if police or not in_car then
            local handle = r32(o + 68)
            local rec = people[handle] or { handle = handle, seen = 0, clear = false }
            rec.object, rec.police = o, police
            sweep_list[#sweep_list + 1] = rec
          end
        end
      end
    end
  end
  sweep_at = sweep_at + 256
  if sweep_at >= 4096 then
    people, order = {}, sweep_list
    for _, rec in ipairs(order) do people[rec.handle] = rec end
    sweep_list, sweep_at, next_los = {}, 0, 1
  end
end

-- One person a time, so the game's own queue isn't swamped.
local function ask_los(ctx, p)
  local rec = order[next_los]
  next_los = next_los >= #order and 1 or next_los + 1
  if not rec or not here(rec) then return end
  local mine = r32(p + 68)
  local answer = G.call(ctx, LOS_STATE, { rec.handle, mine })
  if answer == 2 or answer == 3 then rec.clear, rec.asked = answer == 2, tick end
  -- Asked again at once: someone who's stepped behind a wall is behind it from their next turn.
  if answer ~= 1 then G.call(ctx, LOS_ASK, { rec.handle, mine, 0 }) end
end

-- --------------------------------------------------------------- what they do about it
local function dot_add(ctx, m)
  F.white_dots[m.handle] = m.object
  w8(m.object + ALWAYS_SHOWN, r8(m.object + ALWAYS_SHOWN) | ALWAYS_SHOWN_BIT)
  m.dot_on = true
end
local function dot_remove(ctx, m)
  F.white_dots[m.handle] = nil
  if G.pointer_ok(m.object) and r32(m.object + 68) == m.handle then
    w8(m.object + ALWAYS_SHOWN, r8(m.object + ALWAYS_SHOWN) & (0xFF ~ ALWAYS_SHOWN_BIT))
  end
  m.dot_on = false
end
local function unmark(ctx, m, why)
  marked[m.handle] = nil
  pcall(dot_remove, ctx, m)
  log("witness %08X: %s", m.handle, why)
end

local function play(ctx, o, name)
  local n = F.action_number(ctx, name)
  if n then G.call(ctx, G.ACTION_PLAY, { o, n, 0, 1, 0, 0, 0, 0xFFFFFFFF }, { 0.0, 1.0, -1.0 }) end
end
local function flee(ctx, o, p) G.call(ctx, FLEE, { o, r32(p + 68), FLEE_FAR }) end
local function run_to(ctx, o, x, y, z)
  local pos = G.floats(ctx, { x, y, z, 0 }, 0)
  local how = G.floats(ctx, { 0, 0, 0, 0, 0, 0, 0, 0 }, 32)
  G.call(ctx, MOVE_INIT, { how, 0 })
  w8(how, r8(how) | 192)
  G.call(ctx, MOVE_ORDER, { o, pos, r32(o + G.P.STATE), RUN, 0xFFFFFFFF, how, 0, 0 })
end
-- An officer on the map, however far: the nearest to them.
local function officer_near(ctx, o)
  local t = teams_of(ctx)
  local x, y, z = pos_of(o)
  local best, best_d
  for i = 0, 4095 do
    local c = r32(G.OBJECTS + 12 + i * 16)
    if c ~= 0 and c ~= o and G.pointer_ok(c) and r32(c + 72) == 1 and r32(c + 232) == t.police and rf(c + G.P.HEALTH) > 0 then
      local cx, cy, cz = pos_of(c)
      local d = (cx - x) ^ 2 + (cy - y) ^ 2 + (cz - z) ^ 2
      if not best_d or d < best_d then best, best_d = c, d end
    end
  end
  return best, best_d and math.sqrt(best_d)
end
-- No officer is made up any more (2.6.110: spawned ones came in invisible in play, still shooting and
-- shot at, and Precise Aim fought over them): with nobody near, the stars bring the game's own police.
W.SPAWN_OFFICERS = false
local function call_officer(ctx, p)
  if not W.SPAWN_OFFICERS then log("no officer near: the game's police answer the call") return end
  local px, py, pz = pos_of(p)
  local cx, _, cz = G.vec(CAM + 44)
  local dx, dz = cx - px, cz - pz
  local length = math.sqrt(dx * dx + dz * dz)
  if length < 0.01 then dx, dz, length = 1, 0, 1 end
  local k = (32 + W.random() * 8) / length
  F.spawn_person(ctx, p, OFFICER, { px + dx * k, py + 0.5, pz + dz * k })
  log("an officer's on his way")
end
-- The first response (2.6.109: after a report, no officer came, even one in sight down the street).
-- The nearest officer within RESPOND_RANGE is sent for you at once: told to go for you, the
-- set_attack_player_flag bit, with no need to see you first, and run to where you are until he's
-- close enough for the game's own police to take over. None that near: one is called in behind the
-- camera, and he's the one sent.
W.ATTACK_FLAG, W.ATTACK_BIT, W.ATTACK_RANGE = 3697, 0x10, 60
W.RESPOND_RANGE, W.RESPOND_CLOSE, W.RESPOND_SECONDS = 150, 10, 60
local alerted = {}
local responder
local function go_for(o)
  w8(o + W.ATTACK_FLAG, r8(o + W.ATTACK_FLAG) | W.ATTACK_BIT)
  alerted[o] = r32(o + 68)
end
local function dispatch(ctx, p)
  if responder then return end
  responder = { at = tick, next = tick }
  local cop, far = officer_near(ctx, p)
  if not cop or far > W.RESPOND_RANGE then call_officer(ctx, p); responder.called = true end
end
local function respond(ctx, p)
  local r = responder
  if not r then return end
  local level = r32(p + G.P.NOTORIETY + 4 * 24)
  if level == 0 or tick - r.at > W.RESPOND_SECONDS * 50 then responder = nil return end
  local o = r.object
  if not (o and G.pointer_ok(o) and r32(o + 68) == r.handle and rf(o + G.P.HEALTH) > 0) then
    local cop, far = officer_near(ctx, p)
    if not cop or far > W.RESPOND_RANGE + 50 then
      if not r.called and tick - r.at > 200 then call_officer(ctx, p); r.called = true end
      return
    end
    o, r.object, r.handle = cop, cop, r32(cop + 68)
    go_for(o)
    log("officer %08X sent after you, %.0f m off", r.handle, far)
  end
  local px, py, pz = pos_of(p)
  local x, y, z = pos_of(o)
  if (x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2 < W.RESPOND_CLOSE ^ 2 then return end
  if tick >= r.next then
    r.next = tick + 75
    run_to(ctx, o, px, py, pz)
  end
end
function W.responder() return responder end

local function report(ctx, p, m, how)
  m.reported = tick
  -- their part's done: off the radar now, before you can go after them
  pcall(dot_remove, ctx, m)
  F.set_notoriety(ctx, p, 4, 1)
  pcall(dispatch, ctx, p)
  say("Someone Called The Police")
  log("witness %08X: %s: one star", m.handle, how)
end

local function mark(ctx, p, rec)
  local count = 0
  for _ in pairs(marked) do count = count + 1 end
  if count >= MAX_MARKED then return end
  rec.marked = true
  local m = { object = rec.object, handle = rec.handle, at = tick, next = tick }
  local cop, far = officer_near(ctx, rec.object)
  if W.random() < PHONE_CHANCE then m.how = "phone"
  elseif cop and far > GAME.POLICE_RANGE then m.how = "run_to"
  else m.how = "run_off" end
  marked[rec.handle] = m
  local ok, err = pcall(dot_add, ctx, m)
  if not ok then log("map dot: %s", tostring(err)) end
  say("Someone Saw You")
  log("witness %08X saw you: %s", m.handle, m.how)
  if m.how == "phone" then play(ctx, rec.object, "cell phone answer") else flee(ctx, rec.object, p) end
end

-- Their dot pulses as an enemy's does when they shoot: the game's own pulse, from the same list
-- (the oldest makes way if it's full), and features.lua draws it white.
local function pulse(o)
  local best, best_t
  for i = 0, 49 do
    local at = G.RADAR_PULSES + i * 8
    if r32(at) == 0 then best = at break end
    local t = rf(at + 4)
    if not best_t or t < best_t then best, best_t = at, t end
  end
  if best then w32(best, o); wf(best + 4, 1) end
end

local function follow_up(ctx, p, m)
  if not here(m) then unmark(ctx, m, "stopped") return end
  if not m.reported and tick >= (m.pulse_next or 0) then
    m.pulse_next = tick + PULSE_GAP
    pulse(m.object)
  end
  if m.reported then
    if tick - m.reported >= GONE_SECONDS * 50 then unmark(ctx, m, "gone") end
    return
  end
  local age = (tick - m.at) / 50
  if m.how == "phone" then
    if not m.running and age >= 2 then
      m.running = true
      flee(ctx, m.object, p)
    end
    if age >= PHONE_SECONDS then report(ctx, p, m, "phoned it in") end
  elseif m.how == "run_to" then
    local cop, far = officer_near(ctx, m.object)
    if not cop then
      m.how, m.at = "run_off", tick
      flee(ctx, m.object, p)
    elseif far < 6 then
      report(ctx, p, m, "told an officer")
    elseif tick >= m.next then
      m.next = tick + 75
      if wml.setting("car_theft_run_to_police", true) then
        local x, y, z = pos_of(cop)
        run_to(ctx, m.object, x, y, z)
      elseif not m.running then
        m.running = true
        flee(ctx, m.object, p)
      end
    end
    if age >= 40 then report(ctx, p, m, "got to an officer") end
  elseif age >= RUN_SECONDS then
    if not officer_near(ctx, m.object) then call_officer(ctx, p) end
    report(ctx, p, m, "got away and told someone")
  end
end

local function watch(ctx, p)
  local px, py, pz = pos_of(p)
  local dt, best = 0.02, 0
  for _, rec in ipairs(order) do
    if here(rec) then
      local x, y, z = pos_of(rec.object)
      local range = rec.police and GAME.POLICE_RANGE or GAME.WITNESS_RANGE + (alarm_on and GAME.ALARM_BONUS or 0)
      local v = GAME.vision(math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2), rec.clear and tick - (rec.asked or -LOS_FRESH - 1) <= LOS_FRESH, range)
      rec.seen = rec.seen + dt * v
      if rec.police then
        if rec.seen >= COP_TIME and not caught then
          caught = true
          F.set_notoriety(ctx, p, 4, 1)
          say("An Officer Saw You")
          pcall(dispatch, ctx, p)
          log("an officer saw you at the car: one star")
        end
      else
        if v > best then best = v end
        if rec.seen >= WATCH_TIME and not rec.marked then mark(ctx, p, rec) end
      end
    end
  end
  if best > 0 then
    heat = math.min(1, heat + dt * best / HEAT_TIME)
    if tick % 25 == 0 then raise(ctx, p, heat) end
  end
end

-- Wanted by the police (a witness's call sets the level straight, with no crime for them to have
-- seen): officers who can see you are told to go for you, the way set_attack_player_flag does
-- (0x824DA440: the person's +3697 bit 0x10). Each one told is remembered, and let go again once
-- the stars are gone. (2.6.108: an officer walked past you at one star.)
local function police_see(ctx, p)
  local level = r32(p + G.P.NOTORIETY + 4 * 24)
  if level == 0 or level > 5 then
    for o, h in pairs(alerted) do
      if G.pointer_ok(o) and r32(o + 68) == h then
        w8(o + W.ATTACK_FLAG, r8(o + W.ATTACK_FLAG) & (0xFF - W.ATTACK_BIT))
      end
    end
    alerted = {}
    return
  end
  local t = teams_of(ctx)
  local px, py, pz = pos_of(p)
  local mine = r32(p + 68)
  for i = 0, 4095 do
    local o = r32(G.OBJECTS + 12 + i * 16)
    if o ~= 0 and o ~= p and not alerted[o] and G.pointer_ok(o) and r32(o + 72) == 1 and r32(o + 232) == t.police
      and rf(o + G.P.HEALTH) > 0 then
      local x, y, z = pos_of(o)
      if (x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2 < W.ATTACK_RANGE ^ 2 then
        local them = r32(o + 68)
        local answer = G.call(ctx, LOS_STATE, { them, mine })
        if answer == 2 then
          go_for(o)
          log("officer %08X sees you while you're wanted: after you", them)
        elseif answer ~= 1 then
          G.call(ctx, LOS_ASK, { them, mine, 0 })
        end
      end
    end
  end
end
W.police_see = police_see
function W.alerted() return alerted end

-- crime: you're at a car right now. outer: the caller's own count of updates.
-- crime: you're at a car right now. outer: the caller's own count of updates. alarm: a car alarm's going.
function W.step(ctx, p, crime, outer, alarm)
  tick = outer or tick + 1
  alarm_on = alarm and true or false
  if crime and not doing then heat, caught = 0, false end
  if crime then last_crime = tick elseif tick - last_crime > 1500 then told = {} end
  doing = crime
  if crime or next(marked) then sweep(ctx, p) end
  if crime then
    ask_los(ctx, p)
    watch(ctx, p)
  end
  if tick % 10 == 0 then
    for _, m in pairs(marked) do follow_up(ctx, p, m) end
  end
  if tick % 25 == 5 then police_see(ctx, p) end
  if tick % 25 == 15 then respond(ctx, p) end
end

-- What to show on the strip for a moment, if anything.
function W.says(now)
  return now < said_until and said or nil
end

function W.setup(features, loadout, raise_notoriety)
  F, L, raise = features, loadout, raise_notoriety
end

function W.reset()
  tick, sweep_at, next_los = 0, 0, 1
  people, order, sweep_list, marked, heat, caught, doing = {}, {}, {}, {}, 0, false, false
  alerted, responder = {}, nil
  said, said_until, teams, told, last_crime = nil, 0, nil, {}, 0
  if F then F.white_dots = {} end
end

-- For the tests.
function W.marked() return marked end
function W.people() return order end
function W.heat() return heat end
function W.caught() return caught end
-- Forgive and Forget: whatever was building is gone.
function W.forgive() heat, caught = 0, false end
function W.tick() return tick end

return W
