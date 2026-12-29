-- SR Tweak Menu - Locked Cars: the two minigames. Pure Lua: no game memory, so they are
-- tested offline and the reference GIFs run this same code (tools/preview_theft.py).
local M = {}
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

-- The lock: pins, one after another, found by feel with the left stick. The pick follows the stick
-- slowly. Each pin has a hidden spot that creeps about. Close to it you can feel it (the pad rumbles,
-- the stud shivers, it ticks); on it with a steady thumb the pin lifts; when it sets, the next pin's
-- spot is somewhere else. It's how you move that counts: a fidgeting thumb lifts nothing, and yanking
-- the stick strains the pick until it breaks.
M.NEAR, M.SPEED, M.YANK, M.JERK, M.PIN_SECONDS = 0.24, 0.9, 0.45, 3.2, 1.5
function M.lockpick(rand, tolerance, pins)
  local home = -0.8 + rand() * 1.6
  return { kind = "lockpick", rand = rand, home = home, sweet = home, tolerance = tolerance or 0.11, pins = pins or 3, pin = 1, lift = 0,
    x = 0, stick = 0, progress = 0, strain = 0, feel = 0, drift_at = 0, state = "play", t = 0 }
end
function M.lockpick_step(g, dt, stick)
  g.set_now = false
  if g.state ~= "play" then return g.state end
  g.t = g.t + dt
  stick = clamp(stick, -1, 1)
  local thumb = math.abs(stick - g.stick) / dt        -- how fast your thumb's moving
  g.stick = stick
  local gap = stick - g.x
  g.x = g.x + clamp(gap, -dt * M.SPEED, dt * M.SPEED)
  -- The spot creeps about where it is.
  g.drift_at = g.drift_at - dt
  if g.drift_at <= 0 then
    g.drift_to = clamp(g.home - 0.13 + g.rand() * 0.26, -0.9, 0.9)
    g.drift_at = 1.2 + g.rand() * 0.8
  end
  g.sweet = g.sweet + clamp(g.drift_to - g.sweet, -dt * 0.09, dt * 0.09)
  -- Too much force strains the pick; easing off lets it recover.
  local force = 0
  if math.abs(gap) > M.YANK then force = force + 0.6 end
  if thumb > M.JERK then force = force + (thumb - M.JERK) * 0.06 end
  if force > 0 then g.strain = g.strain + dt * force else g.strain = math.max(0, g.strain - dt * 0.35) end
  local off = math.abs(g.x - g.sweet)
  if off <= g.tolerance then
    g.lift = g.lift + dt / M.PIN_SECONDS * (1 - math.min(1, thumb / 2.5))
    g.feel = 1
  elseif off <= g.tolerance + M.NEAR then
    g.feel = (1 - (off - g.tolerance) / M.NEAR) * 0.6
  else
    g.lift = math.max(0, g.lift - dt * 0.45)
    g.feel = 0
  end
  if g.lift >= 1 then
    g.set_now = true
    g.lift = 0
    g.pin = g.pin + 1
    if g.pin > g.pins then
      g.pin, g.progress, g.state = g.pins, 1, "open"
      return g.state
    end
    -- The next one's somewhere else, far enough that you have to go and find it.
    local to = -0.8 + g.rand() * 1.6
    if math.abs(to - g.sweet) < 0.45 then to = g.sweet + (g.sweet <= 0 and 0.6 or -0.6) end
    g.home, g.sweet, g.drift_at = to, to, 0
  end
  g.progress = (g.pin - 1 + g.lift) / g.pins
  if g.strain >= 1 then g.state = "broken" end
  return g.state
end

-- The ignition: keep your wire on the orange bar as it drifts. On it, the charge builds; off it,
-- the slip builds, and it slowly forgives you when you're back on. Too much slip and it shorts.
M.HOTWIRE_SECONDS, M.HOTWIRE_SLIP, M.HOTWIRE_WIDTH, M.HOTWIRE_SPEED = 8, 1.35, 0.16, 0.58
function M.hotwire(rand)
  return { kind = "hotwire", rand = rand, x = 0, centre = -0.5 + rand() * 1.0, target = 0, retarget = 0, width = M.HOTWIRE_WIDTH,
    progress = 0, slip = 0, state = "play", t = 0 }
end
-- Yours follows the stick; the orange bar wanders. Shared by the hotwire and the Slim Jim.
local function drift(g, dt, stick)
  g.t = g.t + dt
  g.x = g.x + (clamp(stick, -1, 1) - g.x) * math.min(1, dt * 10)
  g.retarget = g.retarget - dt
  if g.retarget <= 0 then
    g.target = -0.78 + g.rand() * 1.56
    g.retarget = 0.85 + g.rand() * 0.95
  end
  local speed = M.HOTWIRE_SPEED * dt
  g.centre = g.centre + clamp(g.target - g.centre, -speed, speed)
  g.touching = math.abs(g.x - g.centre) <= g.width
end
function M.hotwire_step(g, dt, stick)
  if g.state ~= "play" then return g.state end
  drift(g, dt, stick)
  if g.touching then
    g.progress = g.progress + dt / M.HOTWIRE_SECONDS
    g.slip = math.max(0, g.slip - dt * 0.25)
  else
    g.slip = g.slip + dt / M.HOTWIRE_SLIP
  end
  if g.progress >= 1 then g.progress, g.state = 1, "started"
  elseif g.slip >= 1 then g.state = "failed" end
  return g.state
end

-- The Slim Jim (2.6.122, user's design): two parts.
--   Feeling for it: the spot is a line through the middle of the left stick, at any angle. Sweep the stick round;
--   the closer your line is to it, the more the white halo comes up (feel, faint to full). Hold on it for
--   JIM_LOCK_SECONDS and it locks: the stick is held at that angle from then on.
--   Working it: flick the stick up and down (only up-down travel counts; Q / E strokes on keys). Each catch wants
--   its own pace, soft or hard, and the pad's rumble says which. Within JIM_BAND of it the catch gives, 10-15% of
--   the way in at once (now and then 25%); too soft holds it, too hard slips it back. It stays locked to the end.
-- Angles are in "line" units: -1..1 is half a turn (0 left-right, +-1 up-down, .5 up-right/down-left), wrapping.
-- slimjim_step(g, dt, sx, sy, jimmy, line): sx, sy the stick (-1..1, up positive); jimmy extra travel this step
-- (keyboard taps); line (optional) sets your line outright (keyboard A / D) instead of the stick.
-- g.x your line (the spot's once locked), g.sweet the spot's; g.hover 0-1 toward the lock; g.locked; g.locked_now
-- true on the step it locks; g.caught the size of the catch that gave this step (0 otherwise); g.need the effort
-- this catch needs (0-1); g.effort how hard you're working it (0-1). break_at: progress at which it snaps.
M.JIM_TOLERANCE, M.JIM_CREEP_SECONDS, M.JIM_CATCH_SECONDS = 0.15, 150, 0.6
M.JIM_POS_RATE, M.JIM_FULL_TRAVEL, M.JIM_RARE = 3.0, 12.0, 0.1   -- full-range flicks ~3 a second = flat out
M.JIM_NEED_MIN, M.JIM_NEED_MAX, M.JIM_BAND = 0.2, 0.9, 0.17
M.JIM_LOCK_SECONDS = 1.0      -- on the spot this long: locked
M.JIM_FEEL_RANGE = 0.75       -- how far off (line units, past the tolerance) the halo starts to come up
local function new_need(rand) return M.JIM_NEED_MIN + rand() * (M.JIM_NEED_MAX - M.JIM_NEED_MIN) end
local function wrap(a) a = (a + 1) % 2 - 1 if a <= -1 then a = a + 2 end return a end
M.jim_wrap = wrap
function M.jim_line(sx, sy) return math.atan(sy, sx) / (math.pi / 2) end   -- a stick direction's line (wrapped below)
function M.slimjim(rand, break_at)
  local home = wrap(-1 + rand() * 2)
  local g = { kind = "jim", rand = rand, home = home, sweet = home, tolerance = M.JIM_TOLERANCE, x = 0,
    sx = 0, sy = 0, ax = 1, ay = 0, progress = 0, strain = 0, feel = 0, drift_at = 0, touching = false,
    state = "play", t = 0, effort = 0, work = 0, caught = 0, catches = 0, break_at = break_at, hover = 0,
    locked = false, locked_now = false }
  g.need = new_need(rand)
  return g
end
local function jim_feel(g)
  local off = math.abs(wrap(g.x - g.sweet))
  g.touching = off <= g.tolerance
  if g.touching then g.feel = 1
  else
    local k = clamp(1 - (off - g.tolerance) / M.JIM_FEEL_RANGE, 0, 1)
    g.feel = k * k * 0.85      -- faint far off, coming up fast close in; full only on it
  end
end
function M.slimjim_step(g, dt, sx, sy, jimmy, line)
  g.caught, g.locked_now = 0, false
  if g.state ~= "play" then return g.state end
  g.t = g.t + dt
  sx, sy = clamp(sx or 0, -1, 1), clamp(sy or 0, -1, 1)
  local dy = sy - g.sy
  g.sx, g.sy = sx, sy
  local k = math.min(1, dt * M.JIM_POS_RATE)
  if not g.locked then
    if line then
      g.x = wrap(line)
    else
      -- your line: the stick's direction, both ends the same (angle doubled), smoothed over about a third of a second
      local r = math.sqrt(sx * sx + sy * sy)
      if r > 0.3 then
        local a2 = 2 * math.atan(sy, sx)
        g.ax = g.ax + (math.cos(a2) - g.ax) * k
        g.ay = g.ay + (math.sin(a2) - g.ay) * k
        g.x = wrap(math.atan(g.ay, g.ax) / math.pi)
      end
    end
    -- the spot wanders a little while you feel for it
    g.drift_at = g.drift_at - dt
    if g.drift_at <= 0 then
      g.drift_to = wrap(g.home - 0.1 + g.rand() * 0.2)
      g.drift_at = 1.2 + g.rand() * 0.8
    end
    local to = wrap((g.drift_to or g.sweet) - g.sweet)
    g.sweet = wrap(g.sweet + clamp(to, -dt * 0.07, dt * 0.07))
    jim_feel(g)
    if g.touching then g.hover = g.hover + dt / M.JIM_LOCK_SECONDS
    else g.hover = math.max(0, g.hover - dt * 2) end
    if g.hover >= 1 then
      g.hover, g.locked, g.locked_now, g.x = 1, true, true, g.sweet
      g.effort, g.work = 0, 0
      jim_feel(g)
    end
    g.effort = 0
    if g.break_at and g.progress >= g.break_at then g.state = "broken" end
    return g.state
  end
  -- locked: up-down flicks of the stick (out and back both count) are the work
  g.touching, g.feel = true, 1
  local travel = math.abs(dy) + (jimmy or 0)
  g.effort = clamp(g.effort + (travel / dt / M.JIM_FULL_TRAVEL - g.effort) * k, 0, 1)
  -- g.pace: -1 too soft, 0 right, 1 too hard
  local miss = g.effort - g.need
  g.pace = miss < -M.JIM_BAND and -1 or miss > M.JIM_BAND and 1 or 0
  if g.pace == 0 then g.work = g.work + dt / M.JIM_CATCH_SECONDS
  elseif g.pace < 0 then g.work = math.max(0, g.work - dt * 0.2)
  else g.work = math.max(0, g.work - dt * 0.6) end
  if g.effort > 0.1 then g.progress = g.progress + dt / M.JIM_CREEP_SECONDS end
  if g.work >= 1 then
    g.work = 0
    g.caught = g.rand() < M.JIM_RARE and 0.25 or (0.10 + g.rand() * 0.05)
    g.progress = g.progress + g.caught
    g.catches = g.catches + 1
    g.need = new_need(g.rand)
  end
  if g.break_at and g.progress >= g.break_at then g.state = "broken" return g.state end
  if g.progress >= 1 then g.progress, g.state = 1, "open" end
  return g.state
end

-- The search: under the seats and in the visor, 0 to 100. The keys are there or they aren't.
M.SEARCH_SECONDS = 7
function M.search(has_keys)
  return { kind = "search", has_keys = has_keys, progress = 0, state = "play", t = 0 }
end
function M.search_step(g, dt)
  if g.state ~= "play" then return g.state end
  g.t = g.t + dt
  g.progress = g.progress + dt / M.SEARCH_SECONDS
  if g.progress >= 1 then
    g.progress = 1
    g.state = g.has_keys and "found" or "empty"
  end
  return g.state
end

-- What someone takes in of you from d metres: all of it close to, half at the edge of their range.
-- Only with a clear line of sight: through a wall, a fence or a car, nothing at all. Passers-by
-- see 20 m (5 more while a car alarm's going: it makes them look), police 15 m.
M.WITNESS_RANGE, M.POLICE_RANGE, M.ALARM_BONUS = 20, 15, 5
function M.vision(d, clear, range)
  range = range or M.WITNESS_RANGE
  if d > range or not clear then return 0 end
  return 1 - 0.5 * d / range
end
return M
