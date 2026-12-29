-- Offline test of the runtime mod: a fake wml with fake guest memory, a fake
-- player and car, fake game functions, then main.lua is loaded and the menu
-- is driven through every tab and item. No game needed.
--
--   python -I tools/run_lua.py tools/test_menu.lua [SRTweakMenu]
--
-- Checks that nothing errors, that toggles set and clear the right bits,
-- and prints the rendered menu text as the overlay DLL would show it.

local folder = arg[1] or "SRTweakMenu"
package.path = folder .. "/?.lua;" .. package.path

-- ---------------------------------------------------------------- memory
local mem = {}
local function rd(a) return mem[a] or 0 end
local function wr(a, v) mem[a] = v & 0xFF end
local function read_u8(a) return rd(a) end
local function read_u16(a) return (rd(a) << 8) | rd(a + 1) end
-- (read millions of times by the loadout test: no function calls in here)
local function read_u32(a) return ((mem[a] or 0) << 24) | ((mem[a + 1] or 0) << 16) | ((mem[a + 2] or 0) << 8) | (mem[a + 3] or 0) end
local function write_u8(a, v) wr(a, v) end
local function write_u16(a, v) wr(a, v >> 8); wr(a + 1, v) end
local function write_u32(a, v) v = v & 0xFFFFFFFF; wr(a, v >> 24); wr(a + 1, v >> 16); wr(a + 2, v >> 8); wr(a + 3, v) end
local function read_f32(a) return (string.unpack(">f", string.pack(">I4", read_u32(a)))) end
local function write_f32(a, v) write_u32(a, (string.unpack(">I4", string.pack(">f", v)))) end
local function read_cstr(a) local t = {} for i = 0, 1000 do local c = rd(a + i) if c == 0 then break end t[#t + 1] = string.char(c) end return table.concat(t) end

-- ---------------------------------------------------------------- settings
local settings = {}
for line in io.lines(folder .. "/mod.ini") do
  local k, v = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
  if k and not line:match("^%s*;") then settings[k] = v end
end
-- (both off in the shipped mod.ini, tested below)
settings.menu_hold_back, settings.menu_style = "true", "game"

-- ---------------------------------------------------------------- fake wml
local hooks, frame_cbs, keys_down, keys_prev, taken, logs = {}, {}, {}, {}, {}, {}
wml = {
  mod_name = "test", mod_folder = folder,
  log = function(...) local parts = {} for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)) end logs[#logs + 1] = table.concat(parts, " ") print("[log] " .. logs[#logs]) end,
  setting = function(name, default)
    local v = settings[name]
    if v == nil then return default end
    if type(default) == "number" then return tonumber(v) end
    if type(default) == "boolean" then return v == "true" or v == "1" end
    return v
  end,
  read_u8 = read_u8, read_u16 = read_u16, read_u32 = read_u32, read_f32 = read_f32,
  write_u8 = write_u8, write_u16 = write_u16, write_u32 = write_u32, write_f32 = write_f32,
  key_down = function(k) return keys_down[k:upper()] == true end,
  key_pressed = function(k) k = k:upper() return keys_down[k] == true and not keys_prev[k] end,
  take_key = function(k, on) taken[k:upper()] = (on ~= false) end,
  force_key = function() end,
  on_frame = function(f) frame_cbs[#frame_cbs + 1] = f end,
  -- (several hooks on one address chain as in the loader: the last one runs
  -- first and its call_original runs the one before)
  hook = function(addr, f)
    -- Addresses the real loader has refused in play: it raises, and an unguarded
    -- wml.hook then stops the whole mod from starting (2.6.41). G.hook catches it.
    if addr == 0x822E8488 or addr == 0x8250EEF8 or addr == 0x824108D0 then
      error(string.format("the loader refuses %08X", addr))
    end
    local prev = hooks[addr]
    if not prev then hooks[addr] = f return end
    hooks[addr] = function(ctx)
      local orig = ctx.call_original
      ctx.call_original = function(c) c.call_original = orig; prev(c); c.call_original = function(cc) end end
      f(ctx)
      ctx.call_original = orig
    end
  end,
}
wml.settings = settings
settings.inner_developer="true"

-- ---------------------------------------------------------------- game world
local PLAYER_PTR, OBJECTS = 0x8309ABEC, 0x830866C8
local P = 0x40000000          -- fake player object
local V = 0x41000000          -- fake vehicle object
local ENGINE = 0x42000000
local LUA_STATE = 0x43000000
write_u32(PLAYER_PTR, P)
write_u32(P + 72, 1)
write_u32(P + 1908, 1000); write_f32(P + 1912, 400)
write_u32(P + 2320, 500 * 100)
write_u32(P + 3860, 100)
write_u32(0x8370F8C4, LUA_STATE)
write_f32(0x827D099C, 0.85); write_f32(0x827ACF34, 4.5); write_f32(0x827ACE58, 0.2); write_f32(0x827D0988, 1.5)
write_f32(0x827AD060, 1.0); write_f32(0x827AD064, 1.0); write_f32(0x827D6C0C, 1.0); write_f32(0x82B2EF40, 40)
write_u8(0x827AD06C, 1); write_u8(0x827AD06D, 1); write_u8(0x827D95C5, 1)
write_u8(0x82B2EF34, 14)
-- The overlay DLL's mailbox header.
write_u32(0x00F00000, 0x53524D55)

local function put_in_vehicle(on)
  if on then
    local handle = 0x00050007
    write_u32(P + 2496, handle)
    write_u32(OBJECTS + 12 + 7 * 16, V)
    write_u32(V + 68, handle); write_u32(V + 72, 5)
    write_u8(V + 50300, 1); write_u32(V + 224, ENGINE); write_f32(ENGINE + 396, 1.0)
    write_u32(V + 53508, 2000); write_u32(V + 53512, 900)
  else
    write_u32(P + 2496, 0)
  end
end

-- Fake game functions reached through ctx:call.
local calls, hud_texts, scripts, consoles = {}, {}, {}, {}
ANIM_IDS, ANIM_NAMES, PLAYED_FILES = {}, {}, {}
local FAKE = {
  [0x82367568] = function(ctx)  -- HUD message: UTF-16 at r3
    local a, t = ctx.regs[3], {}
    for i = 0, 300 do local c = read_u16(a + i * 2) if c == 0 then break end t[#t + 1] = string.char(c) end
    hud_texts[#hud_texts + 1] = table.concat(t)
  end,
  [0x824F1C70] = function(ctx) scripts[#scripts + 1] = read_cstr(ctx.regs[4]); ctx.regs[3] = 0 end,
  [0x82626AD8] = function(ctx) consoles[#consoles + 1] = read_cstr(ctx.regs[3]); ctx.regs[3] = 0 end,
  [0x8256A638] = function(ctx) local name = read_cstr(ctx.regs[3]); ctx.regs[3] = name:find("^car_") and 12 or 0xFFFFFFFF end,
  [0x821D2F50] = function(ctx) write_u32(ctx.regs[3] + ctx.regs[4] * 24, math.floor(ctx.fregs[1])) end,
  [0x82114928] = function(ctx) ctx.regs[3] = 0x44000000 end,  -- model definition
  [0x82479AB0] = function(ctx)  -- create a person: check the stack arguments the game expects
    assert(read_u32(ctx.regs[1] + 84) == 0 and read_u16(ctx.regs[1] + 94) == 8, "spawn stack args missing")
    assert((ctx.regs[3] == 3 or ctx.regs[3] == 0) and ctx.regs[4] == 2 and ctx.regs[5] == 0x44000000 and ctx.regs[8] == 255, "spawn registers wrong")
    local sy = read_f32(ctx.regs[6] + 4)
    assert(sy > 0.05 and sy < 0.6, "spawn position not written")
    people_made = (people_made or 0) + 1
    ctx.regs[3] = 0x45000000
  end,
  [0x824194A8] = function(ctx) ctx.regs[3] = 12 end,
  -- Animation files: each "name.anim" gets its own id; playing records the name.
  [0x826F6BA8] = function(ctx)
    local name = read_cstr(ctx.regs[3])
    if not name:find("%.anim$") then ctx.regs[3] = 0xFFFFFFFF return end
    if not ANIM_IDS[name] then ANIM_IDS[name] = 100 + #ANIM_NAMES; ANIM_NAMES[#ANIM_NAMES + 1] = name end
    ctx.regs[3] = ANIM_IDS[name]
  end,
  [0x826F5C20] = function(ctx)
    PLAYED_FILES[#PLAYED_FILES + 1] = ANIM_NAMES[ctx.regs[4] - 99]
    ctx.regs[3] = 0x00AB0001
  end,
  [0x826F8658] = function(ctx)
    local info = 0x5C000000 + ctx.regs[3] * 28
    write_u32(info + 24, 0x5C100000)
    ctx.regs[3] = info
  end,
  [0x826F63D0] = function(ctx) ctx.regs[3] = 1 end,
  [0x8253FE38] = function(ctx) write_u8(ENGINE + 380, ctx.regs[4]) end,   -- nitrous on or off
  -- The animation-set lookup: everything is in the set except "pose" (state 31).
  [0x82226DA8] = function(ctx) ctx.regs[3] = (ctx.regs[5] == 31) and 0xFFFFFFFF or 5 end,
  [0x82229380] = function(ctx) ctx.regs[3] = 12 end,     -- every action name -> 12
  [0x82444F88] = function(ctx) ctx.regs[3] = 1 end,
  [0x822292F8] = function(ctx)   -- animation state name -> number
    local states = { ["dance a"] = 159, ["dance b"] = 160, ["dance c"] = 161, ["dance d"] = 162, stand = 42, ["pair dance a"] = 170,
      pose = 31, ["Warm Hands"] = 30, ["zombie eat"] = 32,
      ["pole stand"] = 164, ["stage stand"] = 163, ["react cheer"] = 33, ["Beer Stand"] = 300 }
    ctx.regs[3] = states[read_cstr(ctx.regs[3])] or (100 + #read_cstr(ctx.regs[3]))   -- every built-in name has a number
  end,
  [0x82569700] = function(ctx)
    assert(read_u32(ctx.regs[1] + 84) == 0 and read_u32(ctx.regs[1] + 100) == 0, "vehicle stack args missing")
    assert(ctx.regs[3] == 7 and ctx.regs[4] == 2 and ctx.regs[5] == 12, "vehicle registers wrong")
    vehicles_made = (vehicles_made or 0) + 1
    ctx.regs[3] = 0x00050009
  end,
  [0x82569630] = function(ctx) ctx.regs[3] = 0x47000000 end,
  [0x823ACF50] = function(ctx) destroyed = (destroyed or 0) + 1 end,
}
write_u32(0x830866C8 + 12 + 9 * 16, 0x47000000); write_u32(0x47000000 + 68, 0x00050009)
write_u32(0x45000000 + 228, 0x46000000); write_u32(0x46000000 + 608, 0x05000001)
write_u32(0x44000000 + 608, 0x05000001)
write_u32(0x45000000 + 68, 0x0006000B); write_u32(0x830866C8 + 12 + 11 * 16, 0x45000000)
write_f32(0x8208978C, 12); write_f32(0x82089998, 26)
local function make_ctx()
  local ctx = { regs = {}, fregs = {} }
  for i = 0, 31 do ctx.regs[i] = 0; ctx.fregs[i] = 0 end
  ctx.regs[1] = 0x7F010000
  function ctx:r(n) return self.regs[n] end
  function ctx:set_r(n, v) self.regs[n] = v end
  function ctx:f(n) return self.fregs[n] end
  function ctx:set_f(n, v) self.fregs[n] = v end
  function ctx:lr() return 0 end
  function ctx:call_original() end
  function ctx:call(addr)
    calls[#calls + 1] = addr
    assert(self.regs[1] < 0x7F010000, "r1 not lowered before a game call")
    local f = FAKE[addr]
    if f then f(self) else self.regs[3] = 0 end
  end
  return ctx
end

-- ---------------------------------------------------------------- run
-- The game is always the Windows build (under Wine on the Mac), and menu.lua
-- draws through the overlay only there; look like it on any host.
package.config = "\\" .. package.config:sub(2)
dofile(folder .. "/main.lua")
-- This suite drives menus on an established installation. First boot has its own suite.
require("hard_way").pending=false
require("menu").set_style("text")   -- the text tests read the overlay mailbox; the game look is tested on its own
assert(hooks[0x82209E30], "update hook missing")
assert(hooks[require("game").INPUT_GET_STATE], "input hook missing")
assert(hooks[0x824470D0], "damage hook missing")

-- Everything starts off: toggles off, sliders at the game's own value.
local F0 = require("features")
for _, cat in ipairs(F0.categories) do
  for _, it in ipairs(cat.items) do
    if it.kind == "toggle" and it.id ~= "master" and it.id ~= "cruise" and it.id ~= "main_continue" then assert(not it.v, it.id .. " should start off") end
  end
end
assert(F0.items.health_mult.v == 1, "health multiplier should start at x1")

local tick = 0
local function update(n)
  for _ = 1, (n or 1) do
    tick = tick + 1
    local ctx = make_ctx()
    hooks[0x82209E30](ctx)
    assert(ctx.regs[1] == 0x7F010000, "r1 not restored")
    keys_prev = {}
    for k, v in pairs(keys_down) do keys_prev[k] = v end
  end
end
local function press(key)
  keys_down[key] = true; update(1); keys_down[key] = nil; update(1)
end
local function mailbox_text()
  local n = read_u32(0x00F00014)
  local t = {}
  for i = 0, n - 1 do t[#t + 1] = string.char(rd(0x00F00040 + i)) end
  return table.concat(t)
end

update(5)
press("F5")
assert(taken["UP"] and taken["ENTER"], "menu did not take its keys")
print("---- menu after opening ----"); print(mailbox_text())

local F = require("features")
local G = require("game")

do
 local menu=require("menu")
 local tab=menu.tab
 for i,cat in ipairs(F.categories) do if cat.name=="Gameplay" then menu.tab=i end end
 assert(menu.current().id=="inner_circle")
 press("ENTER")
 press("ENTER")
 assert(F.items.inner_enabled.v)
 press("BACKSPACE")
 press("ENTER")
 assert(menu.view_rows()[3] and menu.view_rows()[3].label=="Phone simulation")
 press("DOWN");press("DOWN");press("ENTER")
 assert(menu.current().label=="Start simulation")
 press("ENTER")
 assert(menu.current().label=="Text Lin",menu.current().label)
 press("ENTER")
 assert(menu.current().label=="Which one?",menu.current().label)
 press("ENTER")
 assert(menu.current().label=="I'll be there.",menu.current().label)
 press("ENTER")
 assert(menu.current().label=="Simulate pickup",menu.current().label)
 press("ENTER")
 for i=1,5 do press("ENTER") end
 assert(menu.current().label=="Park at drop-off",menu.current().label)
 press("ENTER")
 for _,r in ipairs(menu.view_rows()) do assert(r.label~="Call Lin","she does not come running for a stranger") end
 assert(menu.current().label=="Text Lin")
 press("BACKSPACE");press("BACKSPACE")
 F.items.inner_enabled.v=false
 menu.tab=tab
end
-- Player opens on its submenus: Logic first, God mode its first row; toggle it and check the bit.
assert(require("menu").view_rows()[1].id == "player_health", "Player starts with Health & damage")
press("ENTER"); update(2)
assert(require("menu").view_rows()[1].id == "god", "God mode first in Health & damage")
press("ENTER"); update(2)
assert(F.items.god.v, "god not on")
assert((read_u32(P + 212) & 1) ~= 0, "god bit not set")
press("ENTER"); update(2)
assert((read_u32(P + 212) & 1) == 0, "god bit not cleared")
press("BACKSPACE"); update(2)
assert(#require("menu").pages == 0 and require("menu").is_open(), "B leaves the page, the menu stays open")

-- Walk every tab and every item: Left, Right, Enter must never error.
local errors = 0
for t = 1, #F.categories do
  local cat = F.categories[t]
  -- The rows shown (some only apply sometimes); a tab not shown is skipped by PgDn.
  local shown_rows = require("menu").rows(t)
  if cat.hidden and cat.hidden() then shown_rows = {} end
  for i = 1, #shown_rows do
    local it = shown_rows[i]
    if it.kind == "header" then goto next_walk_row end   -- (the cursor already passed over it)
    do
    if it.needs == "vehicle" then put_in_vehicle(true) else put_in_vehicle(false) end
    update(2)
    local ok, err = pcall(function()
      if it.kind == "list" then
        -- Lists open a page: browse, pick (runs the item), leave the page.
        -- Lists pick with Left/Right on the row and act on Enter.
        local before = it.v
        press("RIGHT")
        if it.usable then
          -- With only one usable entry, Right may stay on it.
        else
          assert(it.v == before % #it.items + 1, "Right should move to the next entry")
        end
        press("ENTER")
        assert(require("menu").is_open(), "the menu stays open after picking")
      elseif it.kind == "page" then
        -- A page: opened, then left again.
        press("ENTER")
        require("menu").leave_pages(make_ctx(), "test")
      else
        press("RIGHT"); press("LEFT"); press("ENTER")
        if it.kind == "toggle" and it.v and it.id ~= "master" and it.id ~= "run" and it.id ~= "jump" and it.id ~= "landing" and it.id ~= "fire" and it.id ~= "tank" then press("ENTER") end
      end
    end)
    if not ok then errors = errors + 1; print("ERROR in " .. cat.name .. "/" .. it.id .. ": " .. tostring(err)) end
    press("DOWN")
    end
    ::next_walk_row::
  end
  print("---- " .. cat.name .. " ----"); print(mailbox_text())
  if #shown_rows > 0 then press("PAGEDOWN") end
end
put_in_vehicle(false)
-- The walk above switched the master toggle off; back on for the checks.
F.items.master.v = true; F.enabled = true

-- Vehicle god mode: damage gets a repair; explosions can't break parts.
put_in_vehicle(true); F.items.veh_god.v = true
write_u32(V + 53512, 500)
local repairs_before = 0
for _, a in ipairs(calls) do if a == 0x82536F30 then repairs_before = repairs_before + 1 end end
update(1)
local repairs_after = 0
for _, a in ipairs(calls) do if a == 0x82536F30 then repairs_after = repairs_after + 1 end end
assert(repairs_after > repairs_before, "damage should trigger a repair")
assert(read_u32(V + 53512) == read_u32(V + 53508), "health not refilled")
do
  local ctx = make_ctx(); ctx.regs[3], ctx.regs[4] = 0x4D000000, V
  local ran = false; ctx.call_original = function() ran = true end
  hooks[0x825447D0](ctx)
  assert(not ran, "explosion part damage should be blocked on the player's car")
  ctx = make_ctx(); ctx.regs[3], ctx.regs[4] = 0x4D000000, 0x4E000000
  ran = false; ctx.call_original = function() ran = true end
  hooks[0x825447D0](ctx)
  assert(ran, "other cars still take explosion damage")
end
F.items.veh_god.v = false; put_in_vehicle(false); update(1)

-- Nitrous toggle off: a boost on an ordinary car is cancelled; a derby car keeps it.
do
  put_in_vehicle(true)
  local INFO = 0x56000000
  write_u32(V + 50324, INFO)
  local function name(s) for i = 1, #s do write_u8(INFO + 95 + i, s:byte(i)) end write_u8(INFO + 96 + #s, 0) end
  name("car_2dr_compact01")
  F.items.nitro_all.v = false
  write_u8(ENGINE + 380, 1); update(1)
  assert(read_u8(ENGINE + 380) == 0, "boost should be cancelled with nitrous off")
  -- Refused before it starts: the game is asked for "off", so no flames begin.
  local ctx = make_ctx(); ctx.regs[3], ctx.regs[4] = V, 1
  local asked; ctx.call_original = function() asked = ctx.regs[4] end
  hooks[0x8253FE38](ctx); assert(asked == 0, "V in a car must not set off nitrous")
  F.items.nitro_all.v = true
  write_u8(ENGINE + 380, 1); update(1)
  assert(read_u8(ENGINE + 380) == 1, "boost should stay with nitrous on")
  put_in_vehicle(false); update(1)
end

-- Vehicle bits are applied in a car and cleared when leaving it.
put_in_vehicle(true); F.items.bulletproof.v = true; update(2)
assert((read_u32(V + 53980) & 0x02000000) ~= 0, "bulletproof bit not set")
put_in_vehicle(false); update(2)
assert((read_u32(V + 53980) & 0x02000000) == 0, "bulletproof bit not cleared on exit")

-- Value items write their float while changed and put it back.
F.items.swim_speed.v = 12; update(1)
assert(math.abs(read_f32(0x827ACF34) - 12) < 0.01, "swim speed not written")
F.items.swim_speed.v = 4.5; update(1)
assert(math.abs(read_f32(0x827ACF34) - 4.5) < 0.01, "swim speed not restored")

-- Crowd: one person per update, through the game's creator with stack args.
people_made = 0; F.queue_crowd(5); update(5)
assert(people_made == 5, "crowd not spawned: " .. tostring(people_made))


-- Lists: Left/Right on the row, Shift jumps ten, Enter acts on the shown entry.
do
  local MENU = require("menu")
  if not MENU.is_open() then press("F5") end
  local tab
  for t, cat in ipairs(F.categories) do if cat.name == "Vehicles" then tab = t end end
  local guard = 0
  while MENU.tab ~= tab and guard < 20 do press("PAGEDOWN"); guard = guard + 1 end
  for i, it in ipairs(F.categories[tab].items) do if it.id == "spawn_vehicle" then MENU.cursor[MENU.tab] = i end end
  local it = F.items.spawn_vehicle
  it.v = 1
  press("RIGHT"); press("RIGHT")
  assert(it.v == 3, "Right twice should show entry 3")
  keys_down["SHIFT"] = true; press("RIGHT"); keys_down["SHIFT"] = nil; update(1)
  assert(it.v == 13, "Shift + Right should jump ten, got " .. it.v)
  print("---- vehicle row ----"); print(mailbox_text())
end

-- Everybody dance: every person but the player gets a dance state applied;
-- Back to normal puts them on "stand".
do
  local A, B = 0x50000000, 0x50001000
  write_u32(0x8309A788, A); write_u32(A + 204, B); write_u32(B + 204, A)
  write_u32(A + 68, 0x00070011); write_u32(B + 68, 0x00070012)
  write_f32(A + 1912, 100); write_f32(B + 1912, 100)
  local applied = 0
  FAKE[0x82440200] = function(ctx) applied = applied + 1 end
  -- Each person has an animation owner, so the "can they do it" check answers.
  for _, h in ipairs({ A, B }) do write_u32(h + 568, h + 0x800); write_u32(h + 0x800, 0x5E000000); write_u32(h + 0x800 + 3592, 0x5F000000) end
  F.items.everybody.v = 1
  local msg = F.activate(make_ctx(), F.items.everybody)
  assert(msg == "Everybody: Dance (2 people)", msg)
  assert(read_u32(A + 952) >= 159 and read_u32(A + 952) <= 162, "no dance state")
  assert(applied == 2, "apply not called per person")
  F.activate(make_ctx(), F.items.everybody)        -- again: nobody restarted
  assert(applied == 2, "dancers should not be restarted")
  F.items.everybody.v = #F.items.everybody.items
  F.activate(make_ctx(), F.items.everybody)
  assert(read_u32(A + 952) == 42 and read_u32(B + 952) == 42, "back to normal should stand everyone")
  write_u32(0x8309A788, 0)
end

-- Emotes, partners and scenes. Fakes for the direct animation calls:
-- every person gets an animation owner with a player handle; animation
-- files resolve to ids; playing a file returns a handle; actions resolve
-- by name and play. No script engine is used for any of it.
do
  local played_files, played_actions = PLAYED_FILES, {}
  local function give_owner(h)
    write_u32(h + 568, h + 0x1000); write_u32(h + 0x1000 + 3592, 0x5F000000)
  end
  give_owner(P)
  local shared_play = FAKE[0x826F5C20]
  FAKE[0x826F5C20] = function(ctx)                       -- play a file: check the arguments too
    assert(ctx.regs[3] == 0x5F000000 and (ctx.regs[5] == 16 or ctx.regs[5] == 17), "play-file args")
    assert(ctx.fregs[2] == 1.0 and ctx.fregs[4] == -1.0, "play-file floats")
    shared_play(ctx)
  end
  local actions = { ["flip off"] = 12 }
  FAKE[0x82229380] = function(ctx) ctx.regs[3] = actions[read_cstr(ctx.regs[3])] or 0xFFFFFFFF end
  FAKE[0x82444F88] = function(ctx)
    assert(ctx.regs[4] == 12 and ctx.regs[10] == 0xFFFFFFFF and ctx.fregs[3] == -1.0, "action args")
    played_actions[#played_actions + 1] = ctx.regs[3]; ctx.regs[3] = 1
  end

  write_u32(P + 2496, 0)
  local function pose(name, shown) return F.emote(make_ctx(), P, "pose", name, shown) end
  local function act(name, shown) return F.emote(make_ctx(), P, "action", name, shown, "GML1=gml1_test_flip") end
  -- Every pose and action is listed, by the game's categories.
  local pg = F.page_emotes("poses")(make_ctx())
  assert(#pg.rows > 10 and pg.rows[1].kind == "page", "pose categories")
  local dancing = pg.rows[1].open(make_ctx())
  assert(dancing.title == "Dancing" and #dancing.rows >= 4, "the dances")
  assert(#F.page_emotes("actions")(make_ctx()).rows > 10, "action categories")
  -- A state pose.
  local msg = pose("dance b", "Dance 2")
  assert(msg == "Dance 2" and read_u32(P + 952) == 160, msg)
  write_u32(P + 952, 42); update(1)                    -- the game reset it while still
  assert(read_u32(P + 952) == 160, "pose not held")
  write_f32(P + 20, read_f32(P + 20) + 2); update(1)    -- moved: the pose ends
  assert(F.posing == nil, "moving should end the pose")
  write_f32(P + 20, read_f32(P + 20) - 2)
  -- A pose with a prop: your body borrows the set that holds it (GML1's 40oz), then gets its own back.
  local set_find = FAKE[G.ANIM_SET_FIND]
  FAKE[G.ANIM_SET_FIND] = function(ctx)
    local name = read_cstr(ctx.regs[3]):upper()
    ctx.regs[3] = ({ GML1 = 0x5D000010, GFL1 = 0x5D000020, GHL1 = 0x5D000030, PML1 = 0x5D000040, PFL1 = 0x5D000050 })[name] or 0
  end
  local inst = read_u32(P + 568)
  local own = read_u32(inst + 4)
  msg = pose("forty drinking", "Forty drinking")
  assert(msg == "Forty drinking" and read_u32(inst + 4) == F.style_entry(make_ctx(), "GML1") and read_u32(inst + 4) ~= own,
    "the 40oz comes with GML1's set: " .. msg)
  F.activate(make_ctx(), F.items.stop_pose)
  assert(read_u32(inst + 4) == own and F.emote_set == nil, "your own set back after the pose")
  FAKE[G.ANIM_SET_FIND] = set_find; F.forget_sets()
  -- A pose no set will play as a state: its animation file, straight from memory; nothing stays borrowed.
  msg = pose("pose", "Pose")
  assert(msg == "Pose" and played_files[#played_files]:lower():find("^gml1") and read_u32(inst + 4) == own, msg .. " " .. tostring(played_files[#played_files]))
  F.activate(make_ctx(), F.items.stop_pose)
  -- Locked by an action: RB + D-pad Up frees the player and restores the lock fields.
  write_u32(P + 4040, 0); write_u8(P + 3593, 0)
  F.items.repeat_action.v = true
  act("flip off", "Flip off")
  assert(read_u32(P + 4040) == 3 and (read_u8(P + 3593) & 16) ~= 0, "action should mark the player busy")
  if require("menu").is_open() then press("F5") end
  keys_down["W"] = true; update(1); keys_down["W"] = nil
  assert(F.looping ~= nil, "W alone should not stop a loop")
  local PADS = 0x49000200
  local function pad(buttons)
    write_u16(PADS + 4, buttons)
    local c = make_ctx(); c.regs[3] = 0; c.regs[5] = PADS
    hooks[require("game").INPUT_GET_STATE](c)
    return read_u16(PADS + 4)
  end
  pad(0x0200)                                  -- RB held
  local seen = pad(0x0200 | 0x0001)            -- then D-pad Up
  assert((seen & 0x0001) == 0, "D-pad Up should be kept from the game while RB is held")
  update(1); pad(0)
  assert(F.looping == nil and read_u32(P + 4040) == 0 and (read_u8(P + 3593) & 16) == 0, "RB + Up should free the player")
  -- A pose puts back exactly the state the player was in before.
  write_u32(P + 952, 77)
  pose("dance b", "Dance 2")
  pad(0x0200); pad(0x0201); update(1); pad(0)
  assert(read_u32(P + 952) == 77, "the player's own state should come back, got " .. read_u32(P + 952))
  F.items.repeat_action.v = false
  press("F5")
  -- An action, played directly.
  local scripts_before = #scripts
  msg = act("flip off", "Flip off")
  assert(msg:find("^Flip off") and played_actions[#played_actions] == P, msg)
  assert(#scripts == scripts_before, "actions must not use the script engine")

  -- Looping: an emote action plays again each time it ends, until you move.
  F.items.repeat_action.v = false
  act("flip off", "Flip off")
  local plays = #played_actions
  local track_done = FAKE[G.ANIM_TRACK_DONE]
  FAKE[G.ANIM_TRACK_DONE] = function(ctx) ctx.regs[3] = 0 end
  write_u32(P + G.HUMAN_STATE_NOW, F.looping.slot); update(20)
  assert(#played_actions == plays, "not again while it's still playing")
  FAKE[G.ANIM_TRACK_DONE] = track_done
  write_u32(P + G.HUMAN_STATE_NOW, 42); update(2)
  assert(#played_actions > plays, "played again when it ended")
  write_f32(P + 20, read_f32(P + 20) + 2); update(1)
  assert(F.looping == nil, "moving should stop the loop")
  write_f32(P + 20, read_f32(P + 20) - 2)
  F.items.repeat_action.v = false
  -- Partner and scene: people spawn one per update, each in their part.
  local next_obj, next_handle = 0x51000000, 0x00080020
  local old_create = FAKE[0x82479AB0]
  FAKE[0x82479AB0] = function(ctx)
    local o = next_obj
    next_obj = next_obj + 0x2000
    write_u32(o + 68, next_handle)
    write_u32(0x830866C8 + 12 + (next_handle & 0xFFFF) * 16, o)
    write_f32(o + 1912, 100)
    give_owner(o)
    next_handle = next_handle + 1
    ctx.regs[3] = o
  end
  local destroyed_now = 0
  FAKE[0x823ACF50] = function(ctx) destroyed_now = destroyed_now + 1 end
  for i, sc in ipairs(F.items.scene.items) do if sc[2] == "Strip club" then F.items.scene.v = i end end
  msg = F.activate(make_ctx(), F.items.scene)
  assert(msg == "Staging Strip club (7 people)", msg)
  update(10)
  assert(#F.scene_actors == 7, "scene people: " .. #F.scene_actors)
  local d = F.scene_actors[2]
  local o = read_u32(0x830866C8 + 12 + (d.handle & 0xFFFF) * 16)
  local was = read_u32(o + 952)
  write_u32(o + 952, 42); update(25)                      -- the game reset one: put back
  assert(read_u32(o + 952) == was, "scene animation not held")
  msg = F.activate(make_ctx(), F.items.clear_scene)
  assert(msg == "Cleared 7 people" and destroyed_now == 7, msg)
  FAKE[0x82479AB0] = old_create
  FAKE[0x823ACF50] = function(ctx) destroyed = (destroyed or 0) + 1 end
  F.posing = nil
end

-- Paint: finds the Body Color slot, fits its paint part when none is fitted,
-- sets the colour with the garage's setter; an unallowed finish falls back
-- to gloss.
do
  put_in_vehicle(true)
  local STATE, CUST, SLOTS, TYPES, PARTS, CSLOT, PALS, PLIST = 0x52000000, 0x52001000, 0x52002000, 0x52003000, 0x52004000, 0x52005000, 0x52006000, 0x52007000
  write_u32(V + 54688, STATE); write_u32(STATE, 0); write_u32(STATE + 8, CUST)
  write_u32(0x83710108, 12); write_u32(0x8371010C, PALS); write_u32(0x8371012C, TYPES)
  for pal = 0, 11 do write_u32(PALS + pal * 24 + 16, 80); write_u32(PALS + pal * 24 + 20, 0x53000000 + pal * 0x10000) end
  write_u32(CUST, 1); write_u32(CUST + 4, SLOTS)
  write_u32(SLOTS, TYPES + 46 * 16); write_u32(SLOTS + 8, 1); write_u32(SLOTS + 12, PARTS)
  write_u32(PARTS + 36, 1); write_u32(PARTS + 40, CSLOT); write_u32(PARTS + 44, 0)
  write_u32(CSLOT + 20, 3); write_u32(CSLOT + 24, PLIST)   -- allowed: Gloss, Metallic, Iridescent
  write_u32(PLIST, PALS + 2 * 24); write_u32(PLIST + 4, PALS + 4 * 24); write_u32(PLIST + 8, PALS + 11 * 24)
  local fit, set = 0, nil
  FAKE[0x8254C848] = function(ctx) fit = fit + 1 end
  FAKE[0x8254CA48] = function(ctx) set = { ctx.regs[3], ctx.regs[4], ctx.regs[5], ctx.regs[6] } end
  F.items.paint.v = 21                                   -- Saints Purple: Iridescent 36
  local msg = F.activate(make_ctx(), F.items.paint)
  assert(msg == "Painted Saints Purple", msg)
  assert(fit == 1 and set[1] == STATE and set[2] == PARTS and set[3] == 0 and set[4] == 0x53000000 + 11 * 0x10000 + 36 * 80, "paint call args")
  F.items.paint.v = 2                                    -- Matte Black: not allowed, so gloss
  msg = F.activate(make_ctx(), F.items.paint)
  assert(msg == "Painted Matte Black (gloss on this car)" and set[4] == 0x53000000 + 2 * 0x10000 + 15 * 80, msg)
  F.items.paint2.v = 1
  msg = F.activate(make_ctx(), F.items.paint2)
  assert(msg == "This vehicle has no second colour", msg)
  write_u32(V + 54688, 0); put_in_vehicle(false); update(1)
end

-- Filters: saturation and tint written every update while on, the
-- post-process look set once; Off puts them back.
do
  local looks = {}
  wml.set_look = function(t) looks[#looks + 1] = t or "clear" end
  F.items.filter.v = 2                                    -- Noir
  local msg = F.activate(make_ctx(), F.items.filter)
  assert(msg == "Filter: Noir", msg)
  write_f32(0x827D6C0C, 1); update(1)
  assert(math.abs(read_f32(0x827D6C0C)) < 0.001, "saturation not held at 0")
  assert(type(looks[1]) == "table" and #looks[1] == 14, "look not set")
  F.items.filter.v = 1
  F.activate(make_ctx(), F.items.filter)
  assert(math.abs(read_f32(0x827D6C0C) - F.items.saturation.v) < 0.001 and read_f32(0x827DDD0C) == 1, "not restored")
  assert(looks[2] == "clear", "look not cleared")
end

-- Free camera: pushes mode 5, writes position/rows/FOV each update, moves
-- with W, pops mode 5 on exit.
do
  local CAM = 0x827D9778
  write_f32(CAM + 44, 10); write_f32(CAM + 48, 5); write_f32(CAM + 52, 20)
  write_f32(CAM + 104, 0); write_f32(CAM + 108, 0); write_f32(CAM + 112, 1)
  write_f32(CAM + 188, 70); write_f32(CAM + 192, 70)
  write_f32(P + 20, 10); write_f32(P + 24, 5); write_f32(P + 28, 20)
  wml.mouse_look = function() return 0, 0 end
  local fake_time = 0
  os.clock = function() fake_time = fake_time + 0.02 return fake_time end   -- 20 ms per call, like frames
  FAKE[0x8210A568] = function(ctx) write_u32(CAM, ctx.regs[3]); write_u32(CAM + 4, ctx.regs[3]); write_u32(CAM + 36, 1) end
  local popped = false
  FAKE[0x8210A650] = function(ctx) popped = true; write_u32(CAM, 0); write_u32(CAM + 36, 0) end
  local MENU = require("menu")
  if MENU.is_open() then press("F5") end
  F.items.free_cam.v = false
  local msg = F.toggle(make_ctx(), F.items.free_cam)
  assert(msg:find("Free camera on"), msg)
  assert(read_u32(CAM) == 5, "mode 5 not pushed")
  do
    local oldScene,oldMenu,oldP=read_u8(G.CUTSCENE_A),read_u32(G.MENU_A),read_u32(G.PLAYER)
    write_u8(G.CUTSCENE_A,1);write_u32(G.MENU_A,1);write_u32(G.PLAYER,0)
    write_u32(CAM,2);write_u32(CAM+36,0)
    assert(F.FREECAM.update(make_ctx(),true) and read_u32(CAM)==5,'theater cutscene camera recovered')
    write_u8(G.CUTSCENE_A,oldScene);write_u32(G.MENU_A,oldMenu);write_u32(G.PLAYER,oldP)
    local old=read_u32(0x82B3106C)
    write_u32(0x82B3106C,1);write_u32(CAM,2);write_u32(CAM+36,0)
    assert(F.FREECAM.update(make_ctx(),true) and read_u32(CAM)==5,'mission camera recovered')
    write_u32(CAM,2)
    assert(F.FREECAM.update(make_ctx(),true) and read_u32(CAM)==2,'buried replay freecam')
    write_u32(CAM,5)
    write_u32(0x82B3106C,old)
  end
  keys_down["W"] = true; update(10); keys_down["W"] = nil
  assert(read_f32(CAM + 52) > 20.0, "W should move the camera forward: " .. read_f32(CAM + 52))
  assert(read_f32(CAM + 64) == read_f32(CAM + 52), "wanted position not written")
  -- The pad is blanked while flying.
  local STATE = 0x49000100
  write_u16(STATE + 4, 0x1000)
  local c = make_ctx(); c.regs[3] = 0; c.regs[5] = STATE
  hooks[require("game").INPUT_GET_STATE](c)
  assert(read_u16(STATE + 4) == 0, "pad not blanked while flying")
  -- Before the game update the camera is back where flying started, so the
  -- player doesn't turn to it.
  local flown = read_f32(CAM + 52)
  F.FREECAM.before_update()
  assert(read_f32(CAM + 52) == 20 and read_f32(CAM + 64) == 20, "camera not put back before the update")
  update(1)
  assert(math.abs(read_f32(CAM + 52) - flown) < 0.5, "flown view not written after the update")
  -- A: play from the shot. The pad goes to the game and the camera stays.
  write_u16(STATE + 4, 0x1000)
  c = make_ctx(); c.regs[3] = 0; c.regs[5] = STATE
  hooks[require("game").INPUT_GET_STATE](c)
  update(1)
  assert(F.FREECAM.mode == 2 and F.items.cam_mode.v == 2, "A should hold the shot")
  write_u16(STATE + 4, 0x1000)
  c = make_ctx(); c.regs[3] = 0; c.regs[5] = STATE
  hooks[require("game").INPUT_GET_STATE](c)
  assert(read_u16(STATE + 4) == 0x1000, "the pad should reach the game when playing from the shot")
  local held = read_f32(CAM + 52)
  keys_down["W"] = true; update(10); keys_down["W"] = nil
  assert(read_f32(CAM + 52) == held, "the held camera moved")
  -- During the update the game aims from a camera behind the player, turned by the mouse.
  local yaw_before = F.FREECAM.aim_yaw
  wml.mouse_look = function() return 0.5, 0.3 end
  update(1)
  assert(math.abs(F.FREECAM.aim_yaw - yaw_before - 0.5 * F.FREECAM.AIM_TURN) < 1e-6, "aim should spin faster than the mouse")
  wml.mouse_look = function() return 0, 0 end
  F.FREECAM.before_update()
  local fx, fz = read_f32(CAM + 104), read_f32(CAM + 112)
  assert(math.abs(fx - math.sin(F.FREECAM.aim_yaw) * math.cos(F.FREECAM.aim_pitch)) < 0.01 and fx > 0.3, "aim camera not turned by the mouse")
  local bx, bz = read_f32(CAM + 44), read_f32(CAM + 52)
  assert(math.abs((10 - bx) - fx * 3.0) < 0.05 and math.abs((20 - bz) - fz * 3.0) < 0.05, "aim camera not behind the player")
  local tilt = F.FREECAM.AIM_PITCH
  assert(F.FREECAM.aim_pitch == tilt and math.abs(read_f32(CAM + 108) - math.sin(tilt)) < 1e-4, "aim should keep its slight downward tilt")
  assert(math.abs(read_f32(CAM + 48) - (5 + F.FREECAM.AIM_UP - math.sin(tilt) * 3.0)) < 0.01, "aim camera height wrong")
  update(1)
  assert(read_f32(CAM + 52) == held, "the shot not put back after the update")
  -- Tracking turns towards the player (who is ahead along +z... put them to the side).
  write_f32(P + 20, 40)
  F.adjust(make_ctx(), F.items.cam_mode, 1)
  assert(F.FREECAM.mode == 3, "tracking not set")
  update(60)
  assert(read_f32(CAM + 104) > 0.5, "tracking should turn the camera towards +x: " .. read_f32(CAM + 104))
  F.adjust(make_ctx(), F.items.cam_mode, 1)
  assert(F.FREECAM.mode == 1 and F.FREECAM.flying(), "back to flying")
  msg = F.toggle(make_ctx(), F.items.free_cam)
  assert(popped and not F.FREECAM.on, "mode 5 not popped")
  write_f32(P + 20, 0); write_f32(P + 24, 0); write_f32(P + 28, 0)
end

-- Rocket ammo: the player's gun borrows the RPG's rocket fields, is a
-- projectile only during the player's shot, and is put back when off.
-- Fire ammo: a hit from the player queues an ignite for the next update.
do
  local INFOS, RPG, AK = 0x54000000, 0x54000000, 0x54000208
  write_u32(0x832ABCA8, INFOS); write_u32(0x832ABCAC, 2)
  local function name_at(info, s, at)
    write_u32(info, at); for i = 1, #s do write_u8(at + i - 1, s:byte(i)) end; write_u8(at + #s, 0)
  end
  name_at(RPG, "rpg_launcher", 0x54100000); name_at(AK, "ak47", 0x54100100)
  write_u32(RPG + 100, 1); write_u32(RPG + 20, 4); write_u8(RPG + 12, 0x68); write_u32(RPG + 144, 0xEEEE0001); write_u32(RPG + 316, 0x42C80000)
  write_u32(AK + 100, 0); write_u32(AK + 20, 2); write_u8(AK + 12, 0x80); write_u8(AK + 164, 1); write_u32(AK + 144, 0)
  local item, ammo = 0x54200000, 0x54200100
  write_u32(P + 3548, item); write_u32(item + 16, ammo); write_u32(ammo + 8, AK)
  write_u32(P + 2496, 0)
  F.items.rocket_ammo.v = true
  local seen_type, seen_flags
  local ctx = make_ctx(); ctx.regs[3] = P
  ctx.call_original = function() seen_type, seen_flags = read_u32(AK + 100), read_u8(AK + 12) end
  hooks[0x82470A50](ctx)
  assert(seen_type == 1 and (seen_flags & 0x60) == 0x60, "the shot should be a rocket")
  assert(read_u32(AK + 100) == 0 and read_u8(AK + 12) == 0x80, "type and flags not put back after the shot")
  assert(read_u32(AK + 144) == 0xEEEE0001 and read_u32(AK + 316) == 0x42C80000, "rocket fields not borrowed")
  -- An NPC with the same gun is untouched.
  ctx = make_ctx(); ctx.regs[3] = 0x4C000000
  ctx.call_original = function() seen_type = read_u32(AK + 100) end
  hooks[0x82470A50](ctx)
  assert(seen_type == 0, "NPC shots must stay bullets")
  write_u32(0x8309A494, 0)
  F.items.rocket_ammo.v = false; update(2)
  assert(read_u32(AK + 144) == 0 and read_u32(AK + 316) == 0, "gun not restored")
  -- Fire ammo
  local V2 = 0x55000000
  write_u32(V2 + 72, 1); write_u32(V2 + 68, 0x0009002A); write_u32(V2 + 216, 0)
  write_u32(0x830866C8 + 12 + 0x2A * 16, V2)
  local lit = false
  FAKE[0x8245E3A0] = function(c)
    assert(c.regs[3] == V2 and c.regs[5] == P and c.fregs[1] > 0, "ignite args")
    lit = true; c.regs[3] = 1
  end
  F.items.fire_ammo.v = true
  local dctx = make_ctx(); dctx.regs[3], dctx.regs[4] = V2, P
  hooks[0x824470D0](dctx)
  assert(not lit, "ignite must wait for the next update")
  update(1)
  assert(lit, "victim not set alight")
  F.items.fire_ammo.v = false
  write_u32(P + 3548, 0); write_u32(0x832ABCA8, 0)
end

-- Bodyguards: created as a scripted character, Saints team, armed, then
-- joined to the party through the game's own insert.
do
  local made, joined = 0, false
  FAKE[0x8244A6A8] = function(ctx) ctx.regs[3] = 0 end            -- "Playas" -> team 0
  FAKE[0x823F7840] = function(ctx) ctx.regs[3] = 0x4F000000 end
  FAKE[0x82445C80] = function(ctx) ctx.regs[3] = 0x4F000100 end
  local GUARD = 0x45000000                                        -- the fake creator's object
  write_u32(GUARD + 68, 0x0006000B)
  write_u32(0x830866C8 + 12 + 11 * 16, GUARD)
  write_u32(GUARD + 1908, 100)
  write_u32(P + 2096, 2); write_u32(P + 68, 0x00010001)
  FAKE[0x82483828] = function(ctx)
    assert(ctx.regs[3] == P and ctx.regs[4] == GUARD and ctx.regs[5] == 1, "party insert args")
    joined = true; write_u32(P + 2096, 3); ctx.regs[3] = 1
  end
  FAKE[0x822D0188] = function(ctx) ctx.regs[3] = 2 end
  F.items.bodyguard.v = 1
  write_u32(P + 232, 4)                                           -- your team now (a gang, say)
  local msg = F.activate(make_ctx(), F.items.bodyguard)
  assert(msg:find("on the way"), msg)
  update(3)
  assert(joined, "bodyguard did not join the party")
  assert(read_u32(GUARD + 1908) == 300, "bodyguard health not raised")
  assert(read_u32(GUARD + 232) == 4, "a bodyguard should be on your team, whichever it is")
  write_u32(P + 232, 0)
  assert((read_u8(GUARD + 3697) & 0x40) ~= 0, "attack-enemies flag not set")
  local used = {}
  for _, a in ipairs(calls) do used[a] = true end
  assert(used[0x82446280] and used[0x82445B88] and used[0x822D1418], "weapon, ammo or HUD head missing")
  write_u32(P + 2096, 0)
end

-- God mode: no catching fire, no damage; weapons through the cheat routine;
-- freeze world only while the menu is open; one person spawned.
do
  F.items.god.v = true; update(1)
  local c = make_ctx(); c.regs[3] = P
  local lit = false; c.call_original = function() lit = true end
  hooks[0x8245E3A0](c)
  assert(not lit and c.regs[3] == 0, "god mode should stop you catching fire")
  c = make_ctx(); c.regs[3], c.regs[4] = P, 0x4C000000; c.fregs[1] = 50
  local dealt; c.call_original = function(self) dealt = self.fregs[1] end
  hooks[0x824470D0](c)
  assert(dealt == 0, "god mode should zero the damage")
  assert((read_u32(P + 212) & 1) ~= 0, "god mode should set the invulnerability bit")
  F.items.god.v = false; update(1)
  assert((read_u32(P + 212) & 1) == 0, "god mode off should clear the invulnerability bit")
  local cheat_name, cheat_rounds
  FAKE[0x821F56C0] = function(ctx) cheat_name = read_cstr(read_u32(ctx.regs[3])); cheat_rounds = read_u32(ctx.regs[3] + 4) end
  for i, w in ipairs(F.items.give_weapon.items) do if w[2] == "NR4" then F.items.give_weapon.v = i end end
  F.activate(make_ctx(), F.items.give_weapon)
  assert(cheat_name == "glock" and cheat_rounds == 500, "weapon cheat args: " .. tostring(cheat_name))
  local MENU = require("menu")
  if not MENU.is_open() then press("F5") end
  F.items.freeze_world.v = true; update(1)
  assert(read_f32(0x827AA6D4) > 1000, "frozen while the menu is open")
  press("F5"); update(1)
  assert(read_f32(0x827AA6D4) == 1.0, "closing the menu should unfreeze")
  F.items.freeze_world.v = false; update(1)
  local made_before = people_made or 0
  F.items.spawn_person.v = 1
  local msg = F.activate(make_ctx(), F.items.spawn_person)
  assert(msg:find("^Spawned "), msg)
  -- The game may never delete the menu's people; others it may.
  assert(hooks[0x8244BC40], "despawn check hook missing")
  local c = make_ctx(); c.regs[3] = 0x45000000
  local asked = false; c.call_original = function() asked = true end
  hooks[0x8244BC40](c)
  assert(c.regs[3] == 0 and not asked, "a spawned person should never be despawnable")
  c = make_ctx(); c.regs[3] = 0x4C000000; c.call_original = function() asked = true end
  hooks[0x8244BC40](c)
  assert(asked, "other people go to the game's own check")
  -- Each model reference is given back when the person goes.
  local refs, released = 0, 0
  for _, a in ipairs(calls) do if a == 0x8250C750 then refs = refs + 1 end end
  FAKE[0x8250CA48] = function(ctx)
    assert(ctx.regs[5] == 5 and ctx.regs[7] == 0, "release args")
    released = released + 1
  end
  F.remove_spawned(make_ctx(), F.spawned_people, "person")
  assert(released >= 1, "reference not given back")
  -- A ninth kind of person: the oldest spawned people make room.
  local old_lookup, old_create = FAKE[0x82114928], FAKE[0x82479AB0]
  local k, made = 0, 0
  FAKE[0x82114928] = function(ctx)
    k = k + 1
    local def = 0x5A000000 + k * 0x1000
    write_u32(def + 608, 0x05000100 + k)
    ctx.regs[3] = def
    write_u32(0x5A800000 + 4, def)              -- the next person made is of this model
  end
  local spots = {}
  FAKE[0x82479AB0] = function(ctx)
    made = made + 1
    spots[made] = { read_f32(ctx.regs[6]), read_f32(ctx.regs[6] + 8) }
    local o, handle = 0x5B000000 + made * 0x2000, 0x00070100 + made
    write_u32(o + 68, handle); write_u32(0x830866C8 + 12 + (handle & 0xFFFF) * 16, o)
    write_u32(o + 228, read_u32(0x5A800000 + 4)); write_f32(o + 1912, 100)
    ctx.regs[3] = o
  end
  local last
  for i = 1, 9 do F.items.spawn_person.v = i; last = F.activate(make_ctx(), F.items.spawn_person) end
  local kinds = {}
  for _, id in pairs(F.our_people) do kinds[id] = true end
  local n = 0
  for _ in pairs(kinds) do n = n + 1 end
  -- (the bodyguard from earlier holds one of the eight)
  assert(n == 8 and #F.spawned_people >= 7, "eight kinds at most: " .. n .. " kinds, " .. #F.spawned_people .. " people")
  assert(last:find("made room"), last)
  -- Each one stands somewhere else, all within a few metres of you.
  local px, pz = read_f32(P + 20), read_f32(P + 28)
  for i = 1, #spots do
    local d = math.sqrt((spots[i][1] - px) ^ 2 + (spots[i][2] - pz) ^ 2)
    assert(d > 2 and d < 7, "spawn spot " .. i .. " is " .. d .. " m away")
    for j = 1, i - 1 do
      assert((spots[i][1] - spots[j][1]) ^ 2 + (spots[i][2] - spots[j][2]) ^ 2 > 1, "people " .. j .. " and " .. i .. " on the same spot")
    end
  end
  local gone = {}
  for _, h in ipairs(F.spawned_people) do gone[#gone + 1] = h end
  F.remove_spawned(make_ctx(), F.spawned_people, "person")
  for _, h in ipairs(gone) do assert(F.our_people[h] == nil, "person left registered") end
  FAKE[0x82114928], FAKE[0x82479AB0] = old_lookup, old_create
  -- sorted lists
  for _, list in ipairs({ F.items.spawn_vehicle.items, F.items.give_weapon.items, F.items.spawn_person.items }) do
    for i = 2, #list do assert(list[i - 1][2]:lower() <= list[i][2]:lower(), "not alphabetical: " .. list[i][2]) end
  end
  for _, v in ipairs(F.items.spawn_vehicle.items) do assert(not v[1]:find("sp_trailer_"), "trailers should be gone") end
end

-- Vehicle spawner: create, stream, place; removal destroys the handle.
vehicles_made, destroyed = 0, 0
assert(F.spawn_vehicle(make_ctx(), P, "car_2dr_compact01"), "vehicle spawn failed")
assert(vehicles_made == 1 and #F.spawned_vehicles == 1, "vehicle not recorded")
F.remove_spawned(make_ctx(), F.spawned_vehicles, "vehicle")
assert(destroyed == 1 and #F.spawned_vehicles == 0, "vehicle not destroyed")

-- No reload: the reload hook fills the magazine and skips the game's reload.
assert(hooks[0x82474AB0], "reload hook missing")
do
  local item, info, ammo = 0x48000000, 0x48000100, 0x48000200
  write_u32(P + 3548, item); write_u32(item + 16, ammo); write_u32(ammo + 8, info)
  write_u32(info + 100, 1); write_u16(info + 104, 30); write_u32(ammo + 16, 0); write_u32(ammo + 20, 0)
  -- The per-update top-up too.
  F.items.no_reload.v = true; update(1)
  assert(read_u32(ammo + 16) == 30, "update did not fill the magazine")
  write_u32(ammo + 16, 0)
  F.items.no_reload.v = true
  local ctx = make_ctx(); ctx.regs[3] = P
  local ran = false; ctx.call_original = function() ran = true end
  hooks[0x82474AB0](ctx)
  assert(not ran and read_u32(ammo + 16) == 30, "reload not blocked")
  F.items.no_reload.v = false
  write_u32(ammo + 16, 0)
  ctx = make_ctx(); ctx.regs[3] = P; ran = false; ctx.call_original = function() ran = true end
  hooks[0x82474AB0](ctx)
  assert(ran, "reload should run when the feature is off")
  write_u32(P + 3548, 0)
end

-- Refill all ammo: walks the inventory ring in memory, calls no game code.
do
  local guns = { { 0x4A000000, 30, 500 }, { 0x4A001000, 5, 50 }, { 0x4A002000, 8, 100 } }
  for i, g in ipairs(guns) do
    local item, ammo, info = g[1], g[1] + 0x100, g[1] + 0x200
    write_u32(item, guns[i % #guns + 1][1])   -- next, back to the first at the end
    write_u32(item + 16, ammo); write_u32(ammo + 8, info)
    write_u16(info + 104, g[2]); write_u16(info + 106, g[3])
    write_u32(ammo + 16, 1); write_u32(ammo + 20, 0)
  end
  local melee = 0x4A003000                      -- an item with no ammo record
  write_u32(guns[3][1], melee); write_u32(melee, guns[1][1]); write_u32(melee + 16, 0)
  write_u32(P + 2324, guns[1][1])
  local before = #calls
  local msg = F.activate(make_ctx(), F.items.ammo_all)
  assert(#calls == before, "refill should not call into the game")
  for _, g in ipairs(guns) do
    assert(read_u32(g[1] + 0x100 + 16) == g[2] and read_u32(g[1] + 0x100 + 20) == g[3], "gun not refilled")
  end
  assert(msg == "Ammo refilled (3 guns)", msg)
  write_u32(P + 2324, 0)
end

-- Closing hides the text and gives the keys back.
press("BACKSPACE")
assert(not taken["UP"], "keys not released")
assert(read_u32(0x00F00014) == 0, "text not hidden")

-- The game look: the menu drawn in the game's 2D pass with its fonts, its
-- menu pictures (as stretched quads) and its menu sounds.
do
  local MENU = require("menu")
  MENU.set_style("game")
  local function wstr(a) local t = {} for i = 0, 200 do local c = wml.read_u16(a + i * 2) if c == 0 then break end t[#t + 1] = string.char(c) end return table.concat(t) end
  -- Fonts loaded (px_thin 3, px_giantvar 4), line heights 24 and 40.
  write_u32(0x827D6D1C, 3); write_u32(0x827D6D14, 4)
  write_u32(0x832B61D0 + 12, 0x5D000000); write_u16(0x5D000000 + 20, 24)
  write_u32(0x832B61D0 + 16, 0x5D000100); write_u16(0x5D000100 + 20, 40)
  -- HUD pictures: every name a handle on sheet 1 (texture 2, 512 x 512).
  local ids, names = {}, {}
  local old_find = FAKE[0x82643430]
  FAKE[0x82643430] = function(ctx)
    local nm = read_cstr(ctx.regs[4])
    if nm:find("^recruit") or nm:find("^map_") then ctx.regs[3] = 0xFFFF return end
    if not ids[nm] then names[#names + 1] = nm; ids[nm] = #names end
    ctx.regs[3] = ids[nm]
  end
  write_u32(0x8370DD60, 400)
  for h = 1, 60 do
    local e = 0x82FF5EC8 + h * 20
    write_u32(e, 1); write_u32(e + 4, 2); write_u32(e + 8, 152); write_u32(e + 12, 376); write_u32(e + 16, 8)
  end
  write_u32(0x82FFAEC8 + 8 + 4, 2); write_u32(0x832B61CC, 10)
  write_u32(0x832B6024, 0x5D100000); write_u32(0x5D100000 + 2 * 20 + 4, 0x5D200000)
  write_u16(0x5D200000 + 4, 512); write_u16(0x5D200000 + 6, 512)
  local texts, quads, sounds = {}, 0, {}
  FAKE[0x8264EF48] = function(ctx) write_u32(ctx.regs[3], 10 * #wstr(ctx.regs[5])); write_u32(ctx.regs[4], 24) end
  FAKE[0x8264EAA8] = function(ctx) texts[#texts + 1] = { wstr(ctx.regs[5]), ctx.fregs[1], ctx.fregs[2], ctx.fregs[3] } end
  FAKE[0x82641418] = function(ctx) ctx.regs[3] = 0x5D300000 end
  FAKE[0x826414E8] = function() quads = quads + 1 end
  FAKE[0x82287FC0] = function(ctx) sounds[#sounds + 1] = ctx.regs[3] end
  write_u32(0x827B05B0, 11); write_u32(0x827B05B4, 12); write_u32(0x827B05B8, 13); write_u32(0x827B05BC, 14); write_u32(0x827B05D8, 15)
  -- HUD scale 1.5 (1080p), no offset.
  write_f32(0x82FFB4E8, 1.5); write_f32(0x82FFB4EC, 1.5); write_u32(0x82FFB4F0, 0); write_u32(0x82FFB4F4, 0)
  MENU.tab, MENU.cursor[1], MENU.scroll[1] = 1, 1, 1
  press("F5")
  assert(MENU.is_open(), "menu did not open")
  assert(sounds[#sounds] == 15, "opening should play the pause menu's sound")
  hooks[0x82200700](make_ctx())
  local tab = require("features").categories[MENU.tab].name:upper()
  local saw_tab, saw_row = false, false
  for _, t in ipairs(texts) do
    if t[1] == tab then saw_tab = true end
    if t[1] == require("features").categories[MENU.tab].items[1].label then saw_row = true end
  end
  assert(saw_tab and saw_row, "the tab heading and the rows should be drawn as game text")
  assert(quads > 8, "the menu pictures should be drawn: " .. quads)
  assert(ids["ui_menu_text_selected"] and ids["ui_menu_ornate_0"] and ids["ui_menu_box_base_c"], "the pause menu's pictures should be used: " .. table.concat(names, ", "))
  -- The selection bar's corners: at 1.5 x the layout, the gold bar's own part of its sheet.
  assert(wml.read_f32(0x5D300000 + 20) > 0 and wml.read_u32(0x5D300000 + 16) >> 24 > 0, "quad corners not written")
  require("gameui").draw(make_ctx(), { { bitmap = ids["ui_menu_text_selected"], x = 100, y = 200, w = 30, h = 10,
    points = { { 102, 200 }, { 130, 200 }, { 100, 210 }, { 128, 210 } } } })
  assert(read_f32(0x5D300000) == 153 and read_f32(0x5D300000 + 4) == 300
    and read_f32(0x5D300000 + 56) == 150 and read_f32(0x5D300000 + 60) == 315,
    "native bitmap handles and slanted corners must follow HUD scale")
  require("gameui").draw(make_ctx(),{{bitmap=ids["ui_menu_text_selected"],x=100,y=200,w=30,h=10,
    uv_points={{.5,.5},{.5,.5},{0,1},{1,1}}}})
  assert(read_f32(0x5D300000+20)==190/512 and read_f32(0x5D300000+24)==156/512
    and read_f32(0x5D300000+56+20)==2/512 and read_f32(0x5D300000+56+24)==160/512,
    "native arc UV clips must map within the actual atlas rectangle")
  for _, t in ipairs(texts) do assert(t[4] > 0 and t[2] >= 0 and t[3] >= 0, "text placed off screen") end
  assert(read_u32(0x00F00014) == 0, "the plain text overlay should be empty in the game look")
  press("DOWN")
  assert(sounds[#sounds] == 11, "moving should play the scroll sound")
  press("PAGEDOWN")
  assert(sounds[#sounds] == 12, "changing tab should play the left / right sound")
  write_u32(0x827B05C4, 21); write_u32(0x827B05C8, 22); write_u32(0x827B05D0, 23); write_u32(0x827B05C0, 24); write_u32(0x827B05D4, 25)
  MENU.toggle_sound(make_ctx(), { id = "x", v = true }); assert(sounds[#sounds] == 21, "a toggle on should say Yes")
  MENU.toggle_sound(make_ctx(), { id = "x", v = false }); assert(sounds[#sounds] == 22, "a toggle off should say No")
  MENU.toggle_sound(make_ctx(), { id = "master", v = false }); assert(sounds[#sounds] == 25, "all tweaks off should sound like Quit")
  assert(MENU.failed("Change into a character with options first") and MENU.failed("That character can't be used as a model")
    and not MENU.failed("Changing into Dex...") and not MENU.failed("Gave you an AK-47"), "failed answers")
  press("BACKSPACE")
  assert(not MENU.is_open() and sounds[#sounds] == 14, "closing with B / Backspace should play the back sound")
  press("F5"); press("F5")
  assert(not MENU.is_open() and sounds[#sounds] == 23, "closing with the menu key should play the resume sound")
  texts = {}
  hooks[0x82200700](make_ctx())
  assert(#texts == 0, "nothing should be drawn once closed")
  MENU.tab = 1
  MENU.set_style("text")
  FAKE[0x82643430] = old_find
  print("Game look: fonts, pictures and sounds OK")
end
-- Controller: RB + D-pad down opens and closes the menu, and the D-pad press
-- never reaches the game (it is Cancel Activity there).
do
  local MENU = require("menu")
  local STATE = 0x49000000
  local RB, LB, DOWN, A, B = 0x200, 0x100, 0x2, 0x1000, 0x2000
  -- One controller read (what the game then sees) followed by one update.
  local function pad(buttons)
    write_u16(STATE + 4, buttons); write_u8(STATE + 6, 0); write_u8(STATE + 7, 0)
    local ctx = make_ctx(); ctx.regs[3] = 0; ctx.regs[5] = STATE
    hooks[require("game").INPUT_GET_STATE](ctx)
    local seen = read_u16(STATE + 4)
    update(1)
    return seen
  end
  assert(not MENU.is_open(), "menu should start closed")
  assert(pad(RB) == RB, "RB alone must reach the game (sprint)")
  assert(pad(RB | DOWN) == RB, "D-pad down leaked to the game with RB held")
  assert(MENU.is_open(), "RB + D-pad down did not open the menu")
  assert(pad(RB | DOWN) == 0, "the game should not see the menu's buttons while it is open")
  MENU.tab = 1
  pad(RB); pad(0)
  assert(MENU.tab == 1, "letting go of the RB that opened the menu changed tab")
  pad(RB)
  assert(MENU.tab == 1, "RB changed tab on press, before knowing it is not the combo")
  pad(0)
  assert(MENU.tab == 2, "an RB tap did not change tab")
  pad(LB); pad(0)
  assert(MENU.tab == 1, "LB did not change tab")
  -- Outside Customize you move with the menu open: the menu keeps its keys and
  -- buttons, the rest go to the game.
  assert(MENU.free_move and not taken["R"] and not taken["W"] and taken["UP"] and taken["ENTER"], "outside Customize the movement keys go to the game")
  assert(pad(0x4000) == 0x4000, "X reaches the game with the menu open (outside Customize)")
  pad(0)
  local tab_was = MENU.tab
  for k, c in ipairs(F.categories) do if c.name == "Customize" then MENU.tab = k end end
  pad(0)
  assert(not MENU.free_move and taken["SHIFT"] and taken["R"] and taken["Q"], "in Customize keyboard keys mapped onto the pad are taken")
  assert(pad(0x4000) == 0 and MENU.is_open(), "in Customize the game sees nothing")
  MENU.tab = tab_was
  pad(0)
  -- Emotes: came to it moving, you keep moving; came standing, you're held
  -- (the camera goes round you); held while an emote plays either way.
  local emotes_tab
  for k, c in ipairs(F.categories) do if c.name == "Emotes" then emotes_tab = k end end
  local x0 = read_f32(P + G.P.POS)
  for k = 1, 3 do write_f32(P + G.P.POS, x0 + k * 0.5); pad(0) end
  MENU.tab = emotes_tab
  write_f32(P + G.P.POS, x0 + 2); pad(0)
  assert(MENU.emote_free and MENU.free_move, "came to Emotes moving: you keep moving")
  local real_playing = MENU.emote_playing
  MENU.emote_playing = function() return true end
  pad(0)
  assert(not MENU.free_move, "held while an emote plays")
  MENU.emote_playing = real_playing
  MENU.tab = tab_was
  for _ = 1, 15 do pad(0) end
  MENU.tab = emotes_tab; pad(0)
  assert(not MENU.emote_free and not MENU.free_move, "came to Emotes standing: held")
  MENU.tab = tab_was; pad(0)
  write_f32(P + G.P.POS, x0)
  local c = MENU.cursor[1]
  pad(DOWN); pad(0)
  assert(MENU.cursor[1] == c + 1, "D-pad down did not move the cursor")
  assert(mailbox_text():find("A select", 1, true) and mailbox_text():find("RB + D-pad Down close", 1, true), "controller hints not shown")
  press("UP")
  assert(mailbox_text():find("Enter select", 1, true), "keyboard hints not back after a key")
  local cur = MENU.cursor[1]
  pad(RB); pad(RB | DOWN)
  assert(not MENU.is_open(), "the combo did not close the menu")
  assert(MENU.tab == 1 and MENU.cursor[1] == cur, "the closing combo also moved the menu")
  assert(pad(RB | DOWN) == 0, "buttons held from the menu leaked to the game")
  assert(not MENU.is_open(), "holding the combo reopened the menu")
  pad(0)
  assert(pad(RB) == RB, "RB must reach the game again once let go")
  pad(0)
  -- B closes, and that B never reaches the game.
  pad(RB); pad(RB | DOWN); pad(0)
  assert(MENU.is_open(), "menu did not reopen")
  pad(B)
  assert(not MENU.is_open(), "B did not close the menu")
  assert(pad(B) == 0, "the B that closed the menu reached the game")
  pad(0)
  assert(pad(B) == B, "B must reach the game after it is let go")
  pad(0)
  -- PlayStation names and other combos.
  local h, p = MENU.parse_combo("R1+DOWN"); assert(h == RB and p == DOWN, "R1 is not RB")
  h, p = MENU.parse_combo("l2 + cross"); assert(h == MENU.PAD.LT and p == A, "L2 + Cross wrong")
  h, p = MENU.parse_combo("LB+RB+DPAD_DOWN"); assert(h == LB | RB and p == DOWN, "three-button combo wrong")
  assert(MENU.parse_combo("RB+NOPE") == nil, "unknown button accepted")
  h, p = MENU.parse_combo(""); assert(h == 0 and p == 0, "empty combo should mean none")
  print("controller: combo, tabs, hints and swallowed buttons OK")
end

-- Health multiplier: the maximum times the slider, the bar keeps its share,
-- back to the game's own at x1; a maximum the game sets itself starts over.
do
  write_u32(P + 1908, 1000); write_f32(P + 1912, 500)
  F.items.health_mult.v = 3; update(1)
  assert(read_u32(P + 1908) == 3000 and math.abs(read_f32(P + 1912) - 1500) < 0.01, "x3 health: " .. read_u32(P + 1908))
  F.items.health_mult.v = 2; update(1)
  assert(read_u32(P + 1908) == 2000 and math.abs(read_f32(P + 1912) - 1000) < 0.01, "x2 health: " .. read_u32(P + 1908))
  write_u32(P + 1908, 1200); update(1)                  -- a health upgrade from the game
  assert(read_u32(P + 1908) == 2400, "new maximum not doubled: " .. read_u32(P + 1908))
  F.items.health_mult.v = 1; update(1)
  assert(read_u32(P + 1908) == 1200, "x1 should give the game's own maximum back: " .. read_u32(P + 1908))
  write_u32(P + 1908, 0); write_f32(P + 1912, 0)
end

-- Rapid fire: every weapon's own refire delay halved (never below 40 ms or
-- above the original), put back when off.
do
  F.items.fire.v = false; update(1)          -- an earlier test left rapid fire on
  local old_base, old_n = read_u32(0x832ABCA8), read_u32(0x832ABCAC)
  local W = 0x5C000000
  write_u32(0x832ABCA8, W); write_u32(0x832ABCAC, 3)
  write_u16(W + 122, 300); write_u16(W + 520 + 122, 60); write_u16(W + 1040 + 122, 0)
  F.items.fire.v = true; update(1)
  assert(read_u16(W + 122) == 150 and read_u16(W + 520 + 122) == 40 and read_u16(W + 1040 + 122) == 0, "refire not cut")
  update(3)
  assert(read_u16(W + 122) == 150, "cut more than once")
  F.items.fire.v = false; update(1)
  assert(read_u16(W + 122) == 300 and read_u16(W + 520 + 122) == 60, "refire not put back")
  F.items.bullet_force.v=false; update(1);write_u32(0x832ABCA8, old_base); write_u32(0x832ABCAC, old_n)
end

-- Rapid fire quadruples shotguns (class 3); harder hits triple the
-- killing-shot push (+304); both put back when off.
do
  local old_base, old_n = read_u32(0x832ABCA8), read_u32(0x832ABCAC)
  local W = 0x5C100000
  write_u32(0x832ABCA8, W); write_u32(0x832ABCAC, 2)
  write_u32(W + 20, 3); write_u16(W + 122, 800); write_f32(W + 304, 2.0)
  write_u32(W + 520 + 20, 0); write_u16(W + 520 + 122, 200); write_f32(W + 520 + 304, 0)
  F.items.fire.v = true; F.items.harder_hits.v = true; F.items.bullet_force.v=true; update(2)
  assert(read_u16(W + 122) == 200 and read_u16(W + 520 + 122) == 100, "shotgun x4 / gun x2")
  -- (bullet_force.lua: a nameless gun is "any other gun", twice as heavy at bullet_force 1,
  -- and Heavy knockback triples that; the record with no shove of its own is left alone)
  assert(math.abs(read_f32(W + 304) - 12.0) < 1e-4 and read_f32(W + 520 + 304) == 0, "harder hits")
  F.items.fire.v = false; F.items.harder_hits.v = false; update(1)
  assert(read_u16(W + 122) == 800 and math.abs(read_f32(W + 304) - 4.0) < 1e-4, "weapons not put back")
  write_u32(0x832ABCA8, old_base); write_u32(0x832ABCAC, old_n)
end

-- Soft landing raises the panic-fall speed, quick crouch the crouch camera;
-- the game's values come back off.
do
  F.items.landing.v = false; F.items.quick_crouch.v = false; update(1)   -- an earlier test left soft landing on
  write_f32(0x838F837C, 12); write_f32(0x827D9370, 3); write_f32(0x827D9374, 0.25)
  F.items.landing.v = true; F.items.quick_crouch.v = true; update(2)
  assert(read_f32(0x838F837C) == 100, "no flailing")
  assert(read_f32(0x827D9370) == 9 and read_f32(0x827D9374) == 0.75, "Quick Crouch")
  F.items.landing.v = false; F.items.quick_crouch.v = false; update(1)
  assert(read_f32(0x838F837C) == 12 and read_f32(0x827D9370) == 3 and read_f32(0x827D9374) == 0.25, "not put back")
end

-- Extra car grip: 5 more downforce on the car you drive, its own back when
-- you get out or switch it off.
do
  local ACT = 0x5D001000
  put_in_vehicle(true)
  write_u32(ENGINE + 216, ACT); write_f32(ACT + 28, -20)
  F.items.car_grip.v = true; update(2)
  assert(read_f32(ACT + 28) == -25, "grip not added: " .. read_f32(ACT + 28))
  put_in_vehicle(false); update(1)
  assert(read_f32(ACT + 28) == -20, "grip not put back on leaving: " .. read_f32(ACT + 28))
  put_in_vehicle(true); update(1)
  assert(read_f32(ACT + 28) == -25, "grip not added again")
  F.items.car_grip.v = false; update(1)
  assert(read_f32(ACT + 28) == -20, "grip not put back when off")
  put_in_vehicle(false); update(1)
end

-- Movement styles, the live model swap and homie heads, over a fake
-- animation set table, weapon groups, character definitions and body.
do
  local G = require("game")
  local MASKV = 0xFFFFFFFF
  local STR = 0x5C000000
  local strings = {}
  local function str(s)
    if strings[s] then return strings[s] end
    local a = STR; STR = STR + 64
    for i = 1, #s do write_u8(a + i - 1, s:byte(i)) end
    write_u8(a + #s, 0)
    strings[s] = a
    return a
  end
  -- Sets: GML1 (the player's), PML1, PFL1 (parent PML1), SRT_Player (parent GML1).
  local SETS = { GML1 = 0, PML1 = 1, PFL1 = 2, SRT_PLAYER = 3, GFL1 = 4 }
  local function entry(i) return G.ANIM_SETS + i * 12 end
  for name, i in pairs(SETS) do write_u32(entry(i), str(name)); write_u32(entry(i) + 8, 0) end
  write_u32(entry(SETS.PFL1) + 8, entry(SETS.PML1))
  write_u32(entry(SETS.SRT_PLAYER) + 8, entry(SETS.GML1))
  write_u32(entry(SETS.GFL1) + 8, entry(SETS.GML1))
  local old_find, old_index, old_lookup = FAKE[0x82229278], FAKE[0x822292F8], FAKE[0x82226DA8]
  FAKE[0x82229278] = function(ctx)
    local i = SETS[read_cstr(ctx.regs[3]):upper():gsub("%-", "_")]
    ctx.regs[3] = i and entry(i) or 0
  end
  -- State numbers as the harness gives them: stand 42, otherwise 100 + the name's length:
  -- walk 104, run 103, sprint 106, walk variant 3 = 114, run variant 2 = 113, walk variant 12 = 115.
  -- Groups: Default (0) and Pistol (2, parent Default); a pool of animations.
  local function group(i) return G.ANIM_GROUPS + i * G.ANIM_GROUP_SIZE end
  write_u32(group(0), 0); write_u32(group(2), group(0)); write_u32(group(3), group(0))
  local slot = 0
  local function add(g, state, set, anim)
    local ga = group(g)
    if read_u8(ga + 4 + state) == 0 then write_u16(ga + 872 + state * 2, slot) end
    write_u8(ga + 4 + state, read_u8(ga + 4 + state) + 1)
    write_u32(G.ANIM_POOL_SET + slot * 4, set); write_u32(G.ANIM_POOL_ANIM + slot * 4, anim)
    slot = slot + 1
  end
  -- (Each group/state's entries must be together, as the game lays them out.)
  add(0, 104, SETS.GML1, 1001); add(0, 104, SETS.PFL1, 2001)               -- walk
  add(0, 103, SETS.GML1, 1002)                                             -- run
  add(0, 106, SETS.GML1, 1003); add(0, 106, SETS.GFL1, 4003)               -- sprint: PFL1 has none, GFL1 her own
  add(0, 42, SETS.GML1, 1000); add(0, 42, SETS.PML1, 3000)               -- stand: PFL1 gets PML1's
  add(0, 114, SETS.GML1, 1013)                                             -- walk variant 3
  add(2, 104, SETS.GML1, 1101)                                             -- pistol walk: the player's only
  add(2, 42, SETS.PFL1, 2100); add(2, 42, SETS.GML1, 1102)               -- pistol stand: PFL1 has one, so has GML1
  add(3, 42, SETS.GML1, 1300)                                             -- shotgun stand: GML1 only
  -- The player's body, definitions and models.
  local INST = 0x5B000000
  local function def(at, name, set, id, rig)
    write_u32(at + G.D.NAME, str(name)); write_u32(at + G.D.ANIM_SET, str(set))
    write_u32(at + G.D.STREAM_ID, id); write_u32(at + G.D.RIG, rig)
    return at
  end
  local OWN = def(0x5A100000, "StyleTest_PC", "GML1", 0x05000010, 0x59000000)
  local DEX = def(0x5A200000, "TS_B_M_Dex-01", "GML1", 0x05000020, 0x59000100)
  local TANYA = def(0x5A300000, "AC_A_F_TanyaWinters", "PFL1", 0x05000030, 0x59000200)
  local BAD = def(0x5A400000, "VK_B_M_WWilliams", "GML1", 0x05000040, 0x59000300)
  local DEFS = { ["TS_B_M_Dex-01"] = DEX, ["AC_A_F_TanyaWinters"] = TANYA, ["VK_B_M_WWilliams"] = BAD }
  write_u32(P + G.ANIM_OWNER, INST); write_u32(P + G.HUMAN_DEF, OWN); write_u8(P + 3593, 0x80); write_u32(P + 3552, 0x0000ABCD)
  -- Voices, simulations (own: 2 from the outfit; the body lists its character's) and sliders.
  write_u32(DEX + G.D.PERSONA_COUNT, 1); write_u32(DEX + G.D.PERSONAS, str("SP_DEX"))
  write_u32(P + G.PLAYER_SIM_COUNT, 2); write_u32(P + G.PLAYER_SIMS, 7); write_u32(P + G.PLAYER_SIMS + 4, 8)
  SLIDERS = 0x56000000
  for i = 0, 127 do write_f32(SLIDERS + i * 12 + 4, 0.25 + (i % 4) * 0.125) end
  write_u32(INST + G.OWNER_SET, entry(SETS.GML1)); write_u32(INST + G.OWNER_GROUP, 0)
  write_u32(INST + G.OWNER_VARIANT, 7); write_u32(INST + G.OWNER_ANIM_PLAYER, 0x00AB0001)
  write_u32(P + G.HUMAN_ACTIVE, 3); write_u32(P + G.HUMAN_STATE_NOW, 104); write_f32(P + G.P.HEALTH, 400)
  local loaded, refs, order = { [0x05000010] = true }, {}, {}
  local old_model = FAKE[0x82114928]
  FAKE[0x82114928] = function(ctx) ctx.regs[3] = DEFS[read_cstr(ctx.regs[3])] or 0 end
  FAKE[G.MODEL_RESIDENT] = function(ctx) ctx.regs[3] = loaded[ctx.regs[3]] and 1 or 0 end
  FAKE[G.MODEL_LOAD_NOW] = function(ctx)
    loaded[ctx.regs[3]] = true
    for i = 0, 23 do
      if read_u32(G.MODEL_RESIDENT_TABLE + i * 112 + 108) == 0 then write_u32(G.MODEL_RESIDENT_TABLE + i * 112 + 108, ctx.regs[3]) break end
    end
  end
  write_u32(G.MODEL_RESIDENT_TABLE + 108, 0x05000010)
  FAKE[G.STREAM_REF] = function(ctx) refs[ctx.regs[4]] = (refs[ctx.regs[4]] or 0) + 1 end
  FAKE[G.STREAM_RELEASE] = function(ctx) refs[ctx.regs[4]] = (refs[ctx.regs[4]] or 0) - 1 end
  FAKE[G.HUMAN_DEACTIVATE] = function(ctx)
    order[#order + 1] = "off" .. ctx.regs[4]
    if ctx.regs[4] == 0 then write_u32(ENT + G.ENTITY_LAYER, 0x000000AA) end   -- the inactive layer
    write_u32(P + G.HUMAN_ACTIVE, read_u32(P + G.HUMAN_ACTIVE) & ~(1 << ctx.regs[4]))
    if ctx.regs[4] == 0 then write_u32(INST + G.OWNER_ANIM_PLAYER, MASKV) end
  end
  FAKE[G.HUMAN_ACTIVATE] = function(ctx)
    order[#order + 1] = "on"
    write_u8(P + 3593, 0xB3); write_u32(P + 3552, 0x12345678)   -- what activating does to a player's flags and voice
    if read_u32(P + G.HUMAN_DEF) == BAD then return end         -- this one never attaches
    write_u32(P + G.HUMAN_ACTIVE, 3); write_u32(INST + G.OWNER_ANIM_PLAYER, 0x00AB0002)
    -- The body lists the definition's simulations (3 for anyone but you).
    write_u32(INST + G.OWNER_SIM_COUNT, read_u32(P + G.HUMAN_DEF) == OWN and 0 or 3)
    for i = 0, 2 do write_u32(INST + G.OWNER_SIMS + i * 4, 40 + i) end
  end
  local placed
  FAKE[G.HUMAN_PLACE] = function(ctx) placed = { ctx.regs[3], read_f32(ctx.regs[4]), read_f32(ctx.regs[4] + 8), ctx.regs[6] } end
  FAKE[G.RIG_BONE] = function(ctx) ctx.regs[3] = (ctx.regs[3] & 0xFFF) + #read_cstr(ctx.regs[4]) end
  FAKE[0x82226DA8] = function(ctx)   -- through the hook when it's the player's set
    if ctx.regs[3] == entry(SETS.SRT_PLAYER) then hooks[0x82226DA8](ctx) else ctx.regs[3] = 4444 end
  end
  -- Clothes (customization record, slot 0) and the body's collision layer.
  RECORD, CTRL, ENT = 0x57000000, 0x57100000, 0x57200000
  write_u32(P + G.CUSTOM, RECORD); write_u32(RECORD + 8, 0); write_u32(G.WORN_COUNT, 3); write_u32(RECORD + 4, 0x56000000)
  write_u32(P + 476, CTRL); write_u32(CTRL + G.CONTROLLER_ENTITY, ENT); write_u32(ENT + G.ENTITY_LAYER, 0x00000049)
  local OUTFIT = { 3, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 }
  local worn_now, layer_fixed = nil, 0
  FAKE[G.OUTFIT_PACK] = function(ctx)
    assert(read_u32(P + G.CUSTOM) == 0, "own record must be hidden while packing")
    local n = read_u32(G.WORN_COUNT)
    local buf = read_u32(ctx.regs[3] + 4)
    write_u8(buf, n); for i = 2, #OUTFIT do write_u8(buf + i - 1, OUTFIT[i]) end
    write_u32(ctx.regs[3], n == 0 and 1 or #OUTFIT)
  end
  FAKE[G.OUTFIT_REMOVE_ONE] = function(ctx) assert(ctx.regs[3] == RECORD) end   -- (off the record only: the table keeps it)
  FAKE[G.WORN_REMOVE_AT] = function(ctx)
    assert(ctx.regs[3] == RECORD and ctx.regs[4] == read_u32(G.WORN_COUNT) - 1, "taken off from the last listed")
    write_u32(G.WORN_COUNT, math.max(0, read_u32(G.WORN_COUNT) - 1))
  end
  FAKE[G.OUTFIT_REMOVE] = function(ctx) assert(ctx.regs[3] == RECORD) end   -- (the same)
  FAKE[G.OUTFIT_WEAR] = function(ctx)
    local len, buf = read_u32(ctx.regs[4]), read_u32(ctx.regs[4] + 4)
    worn_now = {}; for i = 0, len - 1 do worn_now[#worn_now + 1] = read_u8(buf + i) end
    write_u32(G.WORN_COUNT, read_u8(buf)); write_u32(ctx.regs[5], len)
  end
  FAKE[G.COLLISION_UPDATE] = function(ctx) if ctx.regs[4] == ENT then layer_fixed = layer_fixed + 1 end end
  local saved_file = io.open(folder .. "/player_model.txt", "rb")
  local saved_text = saved_file and saved_file:read("a"); if saved_file then saved_file:close() end

  assert(F.items.loose_parts.v == 2, "hair and clothing should be held still by default")
  F.items.loose_parts.v = 1                                -- the sims tests below need them running
  local hook = hooks[0x82226DA8]
  assert(hook, "animation lookup hook missing")
  local function lookup(g, state)
    local c = make_ctx(); c.regs[3], c.regs[4], c.regs[5] = entry(SETS.SRT_PLAYER), g, state
    hook(c); return c.regs[3]
  end
  local passed = false
  do
    local c = make_ctx(); c.regs[3], c.regs[4], c.regs[5] = entry(SETS.GML1), 0, 104
    c.call_original = function() passed = true end
    hook(c)
    assert(passed, "other people's lookups must go to the game")
  end
  local function pick(row, key)
    local it = F.items[row]
    for i, e in ipairs(it.items) do if e[1] == key then it.v = i; return it.run(make_ctx(), P, 0, it) end end
    error(row .. " has no " .. tostring(key))
  end

  -- A style: the whole set, with the player's own for what it lacks.
  F.debug = false
  print(pick("move_style", "PFL1"))
  update(1)
  assert(read_u32(INST + G.OWNER_SET) == entry(SETS.SRT_PLAYER), "body not given the player set")
  assert(read_u32(P + G.HUMAN_ANIM_NOW) == 2001, "playing animation not refreshed: " .. read_u32(P + G.HUMAN_ANIM_NOW))
  assert(lookup(0, 104) == 2001, "walk should be the style's")
  assert(lookup(0, 106) == 4003, "sprint missing from a women's style should be a woman's (GFL1)")
  assert(lookup(0, 42) == 3000, "stand should come from the style's parent set")
  assert(lookup(2, 104) == 1101, "pistol walk should keep the game's weapon pose")
  assert(lookup(2, 42) == 2100, "the style's own pistol stand should be used")
  assert(lookup(0, 99) == MASKV, "unknown state should be -1")
  -- Variants: only the plain walk/run change; missing ones fall back.
  print(pick("walk_variant", 3)); print(pick("run_variant", 2)); update(1)
  assert(lookup(0, 104) == 1013, "walk variant 3 not used")
  assert(lookup(2, 104) == 1101, "a weapon walk must not take the variant")
  assert(lookup(0, 103) == 1002, "a missing run variant should leave the run")
  assert(F.variant_available(make_ctx(), "walk variant 3") and not F.variant_available(make_ctx(), "walk variant 12"), "variant check")
  -- Kept on a new body (respawn), and given back on Game's own.
  write_u32(INST + G.OWNER_SET, entry(SETS.GML1)); update(1)
  assert(read_u32(INST + G.OWNER_SET) == entry(SETS.SRT_PLAYER), "style not put back on a new body")
  pick("walk_variant", 0); pick("run_variant", 0); print(pick("move_style", false)); update(1)
  assert(read_u32(INST + G.OWNER_SET) == entry(SETS.GML1), "Game's own should give the player's set back")
  update(1)
  assert(read_u32(INST + G.OWNER_SET) == entry(SETS.GML1), "Game's own must leave the set alone")
  -- Parts: a walk style changes the walk alone, only with nothing in hand.
  local walk_part
  for _, part in ipairs(F.MOVEMENT) do if part[1] == "walk" then walk_part = part end end
  local vi
  for k, opt in ipairs(walk_part[5]) do if opt[3] == "walk variant 3" then vi = k end end
  F.move.parts.walk = vi; F.apply_movement(make_ctx(), P); update(1)
  assert(read_u32(INST + G.OWNER_SET) == entry(SETS.SRT_PLAYER), "a part needs the player set")
  assert(lookup(0, 104) == 1013, "walk style: walk variant 3")
  -- With a weapon out the choice carries over: the chosen set's own move for
  -- that weapon if it has one, else its empty-handed one (no pistol variant 3 here).
  assert(lookup(2, 104) == 1013, "a pistol walk takes the walk style too: " .. lookup(2, 104))
  -- Each part has its own slot: Melee & Throw Run (which covers walk too)
  -- doesn't replace the walk style.
  F.move.parts.melee_run = 1; F.apply_movement(make_ctx(), P); update(1)
  assert(F.move.over[104] and F.move.over[104].default and F.move.over[104].melee, "walk style and melee run side by side")
  assert(lookup(0, 104) == 1013, "the empty-handed walk still the walk style's")
  F.move.parts.melee_run = nil; F.apply_movement(make_ctx(), P); update(1)
  -- Held emotes are let go: their track's held flag cleared so the stop frees it.
  do
    local AP = 0x5E500000
    local real_ap = FAKE[F.ANIM_PLAYER_OF]
    FAKE[F.ANIM_PLAYER_OF] = function(ctx) ctx.regs[3] = AP end
    local tr = AP + 7260 + 3 * 84
    write_u32(tr, 0x1234); write_u32(tr + 16, 0x411)
    F.held_tracks[#F.held_tracks + 1] = { player = 7, index = 3, id = 0x1234 }
    F.free_held_tracks(make_ctx())
    assert(read_u32(tr + 16) == 0x410 and #F.held_tracks == 0, "the held track let go")
    write_u32(tr, 0x9999); write_u32(tr + 16, 0x411)
    F.held_tracks[1] = { player = 7, index = 3, id = 0x1234 }
    F.free_held_tracks(make_ctx())
    assert(read_u32(tr + 16) == 0x411, "a track reused by something else is left alone")
    FAKE[F.ANIM_PLAYER_OF] = real_ap
  end
  local stand_before = lookup(0, 42)
  F.move.parts.walk = nil; F.apply_movement(make_ctx(), P); update(1)
  assert(lookup(0, 42) == stand_before, "the stance untouched by a walk style")
  update(1)

  -- Model swap: fade, load, body out and back in with the new definition.
  local function run_until(cond, n) for _ = 1, n or 600 do if cond() then return true end update(1) end return cond() end
  local nscripts = #scripts
  print(F.request_model(P, { "TS_B_M_Dex-01", "Dex" }))
  update(1)
  assert(scripts[#scripts] == "fade_out_do(0.3, 0, 0, 0)", "no fade out")
  assert(refs[0x05000020] == 1, "model not referenced")
  order = {}
  assert(run_until(function() return F.model_job == nil end), "model change never finished")
  assert(read_u32(P + G.HUMAN_DEF) == DEX, "definition not switched")
  assert(order[1] == "off0" and order[2] == "off1" and order[3] == "on", "body not taken out and put back: " .. table.concat(order, ","))
  assert(read_u32(INST + G.OWNER_VARIANT) == MASKV, "variant should be the model's default")
  assert(read_u32(P + 3664) == 0x100 + 4 and read_u32(P + 3680) == 0x100 + 6, "look-at bones not from the new rig")
  assert(scripts[#scripts] == "fade_in(0.3)", "no fade in")
  assert(placed and placed[1] == P and placed[2] == read_f32(P + 20) and placed[4] == MASKV, "body not put back in place")
  assert(read_f32(P + G.P.HEALTH) == 400, "health not kept")
  assert(read_u32(ENT + G.ENTITY_LAYER) == 0x49 and layer_fixed == 1, "collision layer not put back")
  assert(read_u32(G.WORN_COUNT) == 0, "clothes should be off on another model")
  -- The game puts them back on (just after loading): taken off again.
  write_u32(G.WORN_COUNT, 2); update(60)
  assert(read_u32(G.WORN_COUNT) == 0, "clothes that came back on should be taken off again")
  assert(read_u32(P + G.PLAYER_SIM_COUNT) == 3 and read_u32(P + G.PLAYER_SIMS + 8) == 42, "body simulations not given to the player")
  assert(read_cstr(read_u32(P + 3552)) == "SP_DEX", "Dex should have his own voice")
  assert(math.abs(read_f32(SLIDERS + 4) - 0.25) < 1e-6, "your sliders must not be touched")
  do
    local baked = false
    local c = make_ctx(); c.call_original = function() baked = true end
    hooks[G.SLIDER_BAKE](c)
    assert(not baked, "the slider bake must not run on someone else's model")
  end
  write_u32(P + G.PLAYER_SIM_COUNT, 0); update(10)
  assert(read_u32(P + G.PLAYER_SIM_COUNT) == 3, "simulations not kept while swapped")
  f = io.open(folder .. "/player_outfit.txt", "rb"); assert(f and f:read("a"):find("^030102030405060708090A0B0C"), "outfit not kept in the file"); f:close()
  assert(hud_texts[#hud_texts] == "You're now Dex", "message: " .. tostring(hud_texts[#hud_texts]))
  local f = io.open(folder .. "/player_model.txt", "rb"); assert(f:read("a"):find("TS_B_M_Dex%-01")); f:close()
  assert(read_u32(INST + G.OWNER_SET) ~= entry(SETS.SRT_PLAYER), "Dex is on GML1 already: nothing to fill in")
  -- Tanya moves like herself (her set); what it lacks comes from GFL1.
  F.request_model(P, { "AC_A_F_TanyaWinters", "Tanya Winters" })
  assert(run_until(function() return F.model_job == nil end))
  update(1)
  assert(read_u32(P + G.HUMAN_DEF) == TANYA and read_u32(INST + G.OWNER_SET) == entry(SETS.SRT_PLAYER), "Tanya's body should take the filled-in set")
  assert(lookup(0, 104) == 2001, "her walk is her own")
  assert(lookup(0, 42) == 3000, "her stand comes from her set's parent")
  assert(lookup(0, 106) == 4003, "her sprint should come from GFL1, not a man's: " .. lookup(0, 106))
  assert(lookup(3, 42) == 1300, "a shotgun should be held as the gang set holds it")
  assert(lookup(2, 42) == 1102, "with a gun out the gang set's hold comes before her pedestrian one")
  assert(lookup(2, 104) == 1101 and lookup(0, 104) == 2001, "unarmed she still walks her own way")
  F.items.missing_moves.v = 2; update(1)
  assert(read_u32(INST + G.OWNER_SET) == entry(SETS.PFL1), "with filling off her own set is used as it is")
  F.items.missing_moves.v = 1; update(1)
  assert(read_u32(INST + G.OWNER_SET) == entry(SETS.SRT_PLAYER), "filling back on")
  -- Her loose bones (hair, clothes) are held at her rest pose under their parents.
  do
    local AP = G.ANIM_PLAYERS + (0x00AB0002 % 77) * G.ANIM_PLAYER_SIZE
    local RIG, BONES, MAP, LOCALS = 0x59100000, 0x59110000, 0x59120000, 0x59130000
    write_u32(AP + 7152, RIG); write_u32(AP + 7156, MAP)
    write_u32(RIG + 32, 4); write_u32(RIG + 36, 64); write_u32(RIG + 40, 41); write_u32(RIG + 44, 23); write_u32(RIG + 56, BONES)
    write_u32(MAP + 4, 64)
    for b = 0, 63 do
      write_u16(MAP + 140 + 2 * b, b)
      write_f32(BONES + b * 36 + 16, b / 100); write_f32(BONES + b * 36 + 20, 0.5); write_f32(BONES + b * 36 + 24, -b / 100)
    end
    F.bones.dirty = true; update(1)
    assert(F.bones.player == AP and F.bones.list and #F.bones.list == 23, "Tanya's 23 loose bones not found")
    for b = 0, 63 do for k = 0, 11 do write_f32(LOCALS + b * 48 + k * 4, 9) end end
    local built = false
    local c = make_ctx(); c.regs[3], c.regs[4] = AP, LOCALS
    c.call_original = function() built = true end
    hooks[G.POSE_BUILD](c)
    assert(built, "the pose must still be built")
    local a = LOCALS + 41 * 48
    assert(read_f32(a) == 1 and read_f32(a + 4) == 0 and read_f32(a + 16) == 1 and read_f32(a + 32) == 1, "loose bone not unturned")
    assert(math.abs(read_f32(a + 36) - 0.41) < 1e-6 and read_f32(a + 40) == 0.5 and math.abs(read_f32(a + 44) + 0.41) < 1e-6, "loose bone not at its rest offset")
    assert(read_f32(LOCALS + 40 * 48) == 9 and read_f32(LOCALS + 64 * 48) ~= 1, "animated bones must be left alone")
    c = make_ctx(); c.regs[3], c.regs[4] = AP + 8028, LOCALS + 4096
    hooks[G.POSE_BUILD](c)
    assert(read_f32(LOCALS + 4096 + 41 * 48) ~= 1, "someone else's pose must be left alone")
    -- Held still: no sims. Game's own: nothing held.
    F.items.loose_parts.v = 2; F.bones.dirty = true; update(10)
    assert(read_u32(P + G.PLAYER_SIM_COUNT) == 0, "held still should stop the sims")
    F.items.loose_parts.v = 3; F.bones.dirty = true; update(10)
    assert(F.bones.player == 0, "Game's own should hold nothing")
    assert(read_u32(P + G.PLAYER_SIM_COUNT) == 3, "the sims run again")
    F.items.loose_parts.v = 1; F.bones.dirty = true; update(1)
  end
  assert(refs[0x05000020] == 0 and refs[0x05000030] == 1, "old model reference not given back")
  -- A model that won't attach: the old body goes back.
  F.request_model(P, { "VK_B_M_WWilliams", "Warren" })
  assert(run_until(function() return F.model_job == nil end))
  assert(read_u32(P + G.HUMAN_DEF) == TANYA and (read_u32(P + G.HUMAN_ACTIVE) & 3) == 3, "failed swap not undone")
  assert(hud_texts[#hud_texts]:find("didn't fit"), "no failure message")
  assert(read_u32(G.WORN_COUNT) == 0, "still undressed as Tanya")
  -- A respawn rebuilds the player as themselves: Tanya goes back on.
  write_u32(P + G.HUMAN_DEF, OWN); write_u32(INST + G.OWNER_VARIANT, 7); write_u32(P + 3552, 0x0000ABCD); write_u8(P + 3593, 0x80)
  assert(run_until(function() return read_u32(P + G.HUMAN_DEF) == TANYA end, 800), "remembered model not put back after a respawn")
  -- Back to your own body, with its own variant.
  print(F.request_model(P, nil))
  assert(run_until(function() return F.model_job == nil end))
  assert(read_u32(P + G.HUMAN_DEF) == OWN and read_u32(INST + G.OWNER_VARIANT) == 7, "own body not restored")
  assert(read_u32(INST + G.OWNER_SET) == entry(SETS.GML1), "own set not restored")
  assert(worn_now and #worn_now == 13 and worn_now[1] == 3 and worn_now[13] == 12, "outfit not put back as it was")
  assert(read_u32(G.WORN_COUNT) == 3, "clothes not back on")
  assert(read_u8(P + 3593) == 0x80, "player flags not kept: " .. string.format("%02X", read_u8(P + 3593)))
  assert(read_u32(P + 3552) == 0x0000ABCD, "own voice not kept")
  assert(read_u32(P + G.PLAYER_SIM_COUNT) == 2 and read_u32(P + G.PLAYER_SIMS) == 7, "own simulations not put back")
  assert(math.abs(read_f32(SLIDERS + 4) - 0.25) < 1e-6 and math.abs(read_f32(SLIDERS + 3 * 12 + 4) - 0.625) < 1e-6, "sliders changed")
  do
    local baked = false
    local c = make_ctx(); c.call_original = function() baked = true end
    hooks[G.SLIDER_BAKE](c)
    assert(baked, "the slider bake must run as yourself")
  end
  assert(not io.open(folder .. "/player_outfit.txt", "rb"), "outfit file should be gone once worn again")
  f = io.open(folder .. "/player_model.txt", "rb"); assert(f:read("a"):find("original")); f:close()
  -- Variations: pick the model again for the next one. Customize (EXPERIMENTAL):
  -- each kind of part replayed into a quick rebuild; a mix rolls a copy of the
  -- variation holding every variation's part groups.
  do
    local V = require("variants")["PD_X_F_SkinnyHo"]
    assert(V and #V == 3 and V[2][1] == "asian ho", "variants.lua should list Skinny Ho's three variations")
    local SKINNY = def(0x5A500000, "PD_X_F_SkinnyHo", "PFL1", 0x05000050, 0x59000400)
    DEFS["PD_X_F_SkinnyHo"] = SKINNY
    -- Her mesh: the variation records (part groups +20/+24, materials +36/+40).
    local MESH, VARS = 0x59200000, 0x59300000
    for v, var in ipairs(V) do
      local rec, a = VARS + (v - 1) * 44, 0x59400000 + v * 0x1000
      local b = a + 0x800
      write_u32(rec + 20, #var[2]); write_u32(rec + 24, a)
      for k, grp in ipairs(var[2]) do write_u32(a + (k - 1) * 8, #grp[2]); write_u32(a + (k - 1) * 8 + 4, 0x59600000) end
      write_u32(rec + 36, #var[3]); write_u32(rec + 40, b)
      for k, grp in ipairs(var[3]) do write_u32(b + (k - 1) * 8, #grp[2]); write_u32(b + (k - 1) * 8 + 4, 0x59600000) end
    end
    local function groups_in(rec, at) local n = 0 for k = 0, read_u32(rec + at) - 1 do if read_u32(read_u32(rec + at + 4) + k * 8) > 0 then n = n + 1 end end return n end
    local act0, seen_replay, seen_rec = FAKE[G.HUMAN_ACTIVATE], nil, nil
    FAKE[G.HUMAN_ACTIVATE] = function(ctx)
      act0(ctx)
      if read_u32(P + G.HUMAN_DEF) ~= SKINNY then write_u8(INST + G.OWNER_MESH_KIND, 0) return end
      write_u8(INST + G.OWNER_MESH_KIND, 1); write_u32(INST + G.OWNER_MESH, MESH)
      write_u32(MESH, VARS); write_u32(MESH + 4, #V)
      local replay = read_u8(G.REPLAY_ON) == 1
      local buf = read_u32(G.REPLAY + 4)
      local v = replay and read_u8(buf) or read_u32(INST + G.OWNER_VARIANT)
      if v == MASKV then v = 0 end
      local c = make_ctx(); c.regs[3], c.regs[4] = MESH, VARS + v * 44
      c.call_original = function() seen_rec = c.regs[4] end
      hooks[G.VARIANT_ROLL](c)
      local n = 1 + groups_in(seen_rec, 20) + groups_in(seen_rec, 36) + 2
      local r = {}
      for i = 0, n - 1 do r[#r + 1] = replay and read_u8(buf + i) or (i == 0 and v or 0) end
      if replay then seen_replay = r end
      for i, b in ipairs(r) do write_u8(MESH + 643 + i, b) end
      write_u32(MESH + 640, #r)
    end
    F.request_model(P, { "PD_X_F_SkinnyHo", "Skinny Ho" })
    assert(run_until(function() return F.model_job == nil end))
    assert(read_u32(P + G.HUMAN_DEF) == SKINNY and hud_texts[#hud_texts]:find("white ho, variation 1 of 3", 1, true), hud_texts[#hud_texts])
    local held = refs[0x05000050]
    print(F.request_model(P, { "PD_X_F_SkinnyHo", "Skinny Ho" }))
    assert(run_until(function() return F.model_job == nil end))
    assert(read_u32(INST + G.OWNER_VARIANT) == 1 and read_u8(MESH + 644) == 1, "picking her again should give the next variation")
    assert(refs[0x05000050] == held, "another look of the same model must not hold it again")
    assert(hud_texts[#hud_texts]:find("asian ho, variation 2 of 3", 1, true), hud_texts[#hud_texts])
    -- The Customize rows.
    local race, hair, top = F.items.look_race, F.items.look_hair, F.items.look_top
    assert(#race.items == 3 and race.items[race.v][2] == "asian ho", "the race row should list her variations")
    local function pick(row, label)
      for i, e in ipairs(row.items) do if e[2] == label then row.v = i; row.change(make_ctx(), P, 0, row) return end end
      error(row.id .. " has no " .. label)
    end
    assert(top.items[1][2]:find("^dress: "), "her dresses are tops: " .. tostring(top.items[1][2]))
    local nscripts = #scripts
    pick(hair, "hair: wig")
    update(5); assert(not seen_replay or seen_replay[5] ~= 1, "rebuilt before the half second")
    assert(run_until(function() return F.model_job == nil and not F.look.pending end, 60))
    assert(seen_replay and seen_replay[1] == 1 and seen_replay[5] == 1, "the wig should be replayed (asian ho: black, wig)")
    assert(#scripts == nscripts, "a new look needs no fade")
    assert(read_u8(G.REPLAY_ON) == 0, "replay must be off again after")
    assert(hair.items[hair.v][2] == "hair: wig", "the row should show what you wear")
    -- Another race: the game rolls her parts.
    pick(race, "black ho")
    assert(run_until(function() return F.model_job == nil and not F.look.pending end, 60))
    assert(read_u32(INST + G.OWNER_VARIANT) == 2 and race.items[race.v][2] == "black ho", "race not changed")
    -- Mix: another variation's hairstyle on her.
    F.items.look_mix.v = 2; F.items.look_mix.change(make_ctx(), P, 0, F.items.look_mix)
    pick(race, "white ho")
    pick(hair, "hair: blonde")
    assert(run_until(function() return F.model_job == nil and not F.look.pending end, 60))
    assert(seen_rec ~= VARS and groups_in(seen_rec, 20) == #V[1][2] + #V[2][2] + #V[3][2], "a mix rolls a copy holding every variation's part groups")
    assert(seen_replay[1] == 0 and seen_replay[5] == 0, "white ho's own blonde hair")
    assert(seen_replay[9] == 255 and seen_replay[13] == 255, "the other variations' hair left off")
    assert(read_u32(MESH + 640) == 1 + #V[1][2] + #V[1][3] + 2 and read_u8(MESH + 644) == 0, "the mesh should keep rolls white ho alone can replay")
    pick(hair, "hair: cornrow")
    assert(run_until(function() return F.model_job == nil and not F.look.pending end, 60))
    assert(seen_replay[13] == 2 and seen_replay[5] == 255, "the black variation's cornrows in place of her hair")
    for _, e in ipairs(F.items.look_accessories.items) do assert(e[2]:find(": "), e[2]) end
    print(F.items.look_random.run(make_ctx(), P))
    assert(run_until(function() return F.model_job == nil end, 60))
    print(F.items.look_reset.run(make_ctx(), P))
    assert(run_until(function() return F.model_job == nil end, 60))
    assert(not F.look.mix and F.items.look_mix.v == 1, "reset should end the mix")
    -- The fitting room: the Customize tab open while she's worn -> a T-pose and the orbit camera.
    do
      local MENU, FC = require("menu"), require("freecam")
      local CAM = 0x827D9778
      local old_push, old_pop = FAKE[0x8210A568], FAKE[0x8210A650]
      FAKE[0x8210A568] = function() write_u32(CAM, 5); write_u32(CAM + 36, 1); write_u32(CAM + 4, 5) end
      FAKE[0x8210A650] = function() write_u32(CAM, 0); write_u32(CAM + 36, 0) end
      write_f32(CAM + 188, 70); write_f32(CAM + 192, 70)
      local custom
      for i, c in ipairs(F.categories) do if c.name == "Customize" then custom = i end end
      press("F5"); MENU.tab = custom; update(2)
      assert(F.fitting.on and FC.orbiting, "the Customize tab should start the fitting room")
      assert(read_f32(CAM + 188) == 50, "the orbit camera should be in place")
      local AP = G.ANIM_PLAYERS + (0x00AB0002 % 77) * G.ANIM_PLAYER_SIZE
      for b = 0, 63 do write_u16(0x59120000 + 12 + 2 * b, b) end   -- slot -> bone in the fake rig's map
      F.fitting.player = 0; update(1)
      local LOC = 0x59140000
      for k = 0, 64 * 12 - 1 do write_f32(LOC + k * 4, 9) end
      local c = make_ctx(); c.regs[3], c.regs[4] = AP, LOC
      hooks[G.POSE_BUILD](c)
      assert(read_f32(LOC + 5 * 48) == 1 and math.abs(read_f32(LOC + 5 * 48 + 36) - 0.05) < 1e-6, "every bone should be at its rest pose (a T-pose)")
      assert(read_f32(LOC) == 9, "the root stays where the game puts it")
      -- Still: the first pose comes back after every build, whatever the game added.
      local POSE = AP + 3072
      local kept = read_f32(POSE + 7 * 48 + 36)
      c = make_ctx(); c.regs[3], c.regs[4] = AP, LOC
      c.call_original = function() write_f32(POSE + 7 * 48 + 36, 5.5) end   -- the game turning a bone
      hooks[G.POSE_BUILD](c)
      assert(read_f32(POSE + 7 * 48 + 36) == kept, "the T-pose should not move at all")
      F.items.look_pose.v = 2; update(1)
      assert(not F.fitting.on and FC.orbiting, "Standing: no T-pose, the camera stays")
      F.items.look_pose.v = 1
      press("BACKSPACE"); update(1)
      assert(not F.fitting.on and not FC.orbiting and read_f32(CAM + 188) == 70, "closing the menu should end the fitting room")
      MENU.tab = 1
      FAKE[0x8210A568], FAKE[0x8210A650] = old_push, old_pop
    end
    F.request_model(P, nil); assert(run_until(function() return F.model_job == nil end))
    assert(race.items[1][1] == false and hair.items[1][1] == false, "no options as yourself")
    FAKE[G.HUMAN_ACTIVATE] = act0
  end  -- Customize as yourself: pages like the game's stores and creator. Trying
  -- on (the worn table, as the game keeps it), None taking off what you
  -- really have on, Enter keeping it, Back putting back what you had, hair
  -- colour, sliders, every gang's voice (your own when out of breath).
  do
    local MENU = require("menu")
    local CUSTOM = require("custom")
    local custom
    for i, c in ipairs(F.categories) do if c.name == "Customize" then custom = i end end
    local cat = F.categories[custom]
    local function ids(list) local s = {} for _, it in ipairs(list) do s[it.id] = true end return s end
    assert(not cat.hidden(), "Customize should be there for you")
    local r = ids(MENU.rows(custom))
    assert(r.style_face_body and r.style_style and r.style_personal and r.style_voice and r.style_movement
      and not r.style_head and not r.look_race, "Face & Body, Style, then Personalization: Voice and Movement")
    local list_now = MENU.rows(custom)
    local order = {}
    for k, it in ipairs(list_now) do order[it.id or ""] = k end
    assert(order.style_personal and list_now[order.style_personal].label == "Personalization"
      and order.style_voice == order.style_personal + 1 and order.style_expressions == order.style_voice + 1
      and order.style_movement == order.style_expressions + 1, "Personalization: Voice, Facial Expressions, Movement")
    assert(F.categories[custom].title == "Character", "the box says Character")
    local function inside(id) local s = {} for _, it in ipairs(F.items[id].open().rows) do s[it.id or it.label] = true end return s end
    local fb, st = inside("style_face_body"), inside("style_style")
    assert(fb.style_presets and fb.style_head and fb.style_eyes and fb.style_hair and fb.style_body and fb.style_skin, "Face & Body: presets to skin")
    assert(st["Saved Outfits"] and st.style_clothes and st.style_jewelry and st.style_tattoos, "Style: saved outfits, clothes, jewelry, tattoos")
    assert(F.items.style_style.open().rows[1].label == "Saved Outfits", "saved outfits first")
    local function page_ids(id) local s = {} for _, it in ipairs(F.items[id].open(make_ctx(), P).rows) do s[it.id or it.label] = true end return s end
    -- (00xJS's layout: every row reachable from some tab or page)
    local reach = {}
    local function walk(rows) for _, it in ipairs(rows) do if it.id then reach[it.id] = true end
      if it.kind == "page" and it.open and not it.vehicle then local ok, pg = pcall(it.open, make_ctx(), P)
        if ok and type(pg) == "table" and pg.rows then walk(pg.rows) end end end end
    for _, c in ipairs(F.categories) do walk(c.items) end
    for _, id in ipairs({ "missing_moves", "loose_parts", "outfit_back", "status", "look_pose", "unlock_music", "unlock_collectibles",
      "unlock_clothing", "god", "health_mult", "kill_self", "perfect_aim", "sprint", "noclip", "saints_enemies", "wanted_police",
      "no_cops", "no_gangs", "no_bust", "homies", "bodyguard", "dismiss_homies", "money", "respect" }) do
      assert(reach[id], "row not reachable in the menu: " .. id)
    end
    local un = page_ids("settings_unlocks")
    assert(un.unlock_music and un.unlock_collectibles and un.unlock_clothing, "Unlocks: music, collectibles, clothing")
    local vl = F.items.player_voice_lines.open(make_ctx(), P)
    assert(type(vl) == "string" or vl.title == "Voice Lines", "Voice Lines: by kind, or nothing to list")
    assert(#F.page_skin(make_ctx(), P).rows > 0 and F.page_skin(make_ctx(), P).rows[1].kind ~= "choice", "Skin: sliders only")
    F.model.name, F.look.ok = "TS_B_M_Dex-01", false
    assert(cat.hidden(), "Customize should be hidden for a model with no options")
    F.model.name, F.look.ok = nil, false
    -- The game's worn table and wearing functions, faked: one piece per part slot.
    local CAT_OF, SLOT_OF = {}, { Hair = 0, Beard = 1, Mustache = 2, Sideburns = 3, Eyebrows = 4 }
    local next_slot = 5
    for c, list in pairs(CUSTOM.items) do
      if not SLOT_OF[c] then SLOT_OF[c] = next_slot; next_slot = next_slot + 1 end
      for _, e in ipairs(list) do CAT_OF[e[1]] = c end
    end
    local heap, recs, names = 0x5E000000, {}, {}
    local function alloc(n) local a = heap; heap = heap + n; for i = 0, n - 1, 4 do write_u32(a + i, 0) end return a end
    local function obj(name) local o = alloc(16); write_u32(o + 4, str(name)); return o end
    local parts = {}
    local function part(slot) if not parts[slot] then parts[slot] = alloc(48); write_u32(parts[slot] + 32, slot) end return parts[slot] end
    FAKE[G.ITEM_FIND] = function(ctx)
      local name = read_cstr(ctx.regs[3])
      if not CAT_OF[name] then ctx.regs[3] = 0 return end
      if not recs[name] then recs[name] = alloc(64); names[recs[name]] = name end
      ctx.regs[3] = recs[name]
    end
    local subs = {}
    local function sub(item, name) local k = item .. "/" .. name if not subs[k] then subs[k] = obj(name:sub(3)) end return subs[k] end
    FAKE[G.WEAR_OPTION_FIND] = function(ctx) ctx.regs[3] = sub(ctx.regs[3], "m:" .. read_cstr(ctx.regs[4])) end
    FAKE[G.VARIANT_FIND] = function(ctx) ctx.regs[3] = sub(ctx.regs[3], "v:" .. read_cstr(ctx.regs[4])) end
    local list = {}
    local function sync()
      write_u32(G.WORN_COUNT, #list)
      for i, w in ipairs(list) do
        local a = G.WORN_TABLE + (i - 1) * 20
        write_u32(a, w.item); write_u32(a + 4, RECORD); write_u32(a + 8, w.mesh); write_u32(a + 12, w.variant); write_u32(a + 16, part(w.slot))
      end
    end
    local wears = 0
    FAKE[G.WEAR_ITEM] = function(ctx)
      assert(ctx.regs[3] == RECORD, "worn on your record")
      local item = ctx.regs[4]
      local slot = SLOT_OF[CAT_OF[names[item]]]
      for i = #list, 1, -1 do if list[i].slot == slot then table.remove(list, i) end end
      list[#list + 1] = { item = item, mesh = ctx.regs[5], variant = ctx.regs[6], slot = slot }
      sync(); wears = wears + 1; ctx.regs[3] = 1
    end
    -- Off the record only: still listed (the bug). Off the table: gone.
    FAKE[G.OUTFIT_REMOVE_ONE] = function() end
    FAKE[G.WORN_REMOVE_SLOT] = function(ctx)
      assert(ctx.regs[3] == RECORD, "taken off your record")
      local n = 0
      for i = #list, 1, -1 do if list[i].slot == ctx.regs[4] then table.remove(list, i); n = n + 1 end end
      sync(); ctx.regs[3] = n
    end
    -- (the game's names in the variant and wear option records: "v:..." here)
    local function vname(o) return read_cstr(read_u32(o + 4)) end
    -- Something on already: the red baseball cap, worn forward.
    local caps
    for _, e in ipairs(CUSTOM.items.Hat) do if e[1] == "baseball caps" then caps = e end end
    FAKE[G.ITEM_FIND](setmetatable({ regs = { [3] = str("baseball caps") } }, {}))
    local cap = recs["baseball caps"]
    list = { { item = cap, mesh = sub(cap, "m:" .. caps[3][1]), variant = sub(cap, "v:cap_red bill_red"), slot = SLOT_OF.Hat } }
    sync()
    write_u32(P + G.OWNED_COUNT, 0)
    -- Open Clothes > Hats from the menu, as you would.
    MENU.open = true; MENU.tab = custom; MENU.leave_pages(make_ctx())
    local function go(label)
      local rows_now = MENU.view_rows()
      for i, it in ipairs(rows_now) do
        if it.label == label or it.id == label then
          if MENU.pages[#MENU.pages] then MENU.pages[#MENU.pages].cursor = i else MENU.cursor[MENU.tab] = i end
          return it
        end
      end
      error("no row " .. label)
    end
    local function enter() keys_down.ENTER = true; update(1); keys_down.ENTER = nil; update(1) end
    local function back() keys_down.BACKSPACE = true; update(1); keys_down.BACKSPACE = nil; update(1) end
    go("style_style"); enter(); go("style_clothes"); enter()
    assert(MENU.pages[2] and MENU.pages[2].title == "Clothes", "Clothes should open its page")
    go("Hats"); enter()
    assert(#MENU.pages == 3 and MENU.view_rows()[1].label == "None", "Hats: None first")
    local rows_now = MENU.view_rows()
    assert(rows_now[MENU.pages[3].cursor].label == "Baseball Cap", "the cursor should start on the cap you wear")
    assert(rows_now[MENU.pages[3].cursor].note() == "WEARING", "the cap should say WEARING")
    -- Moving onto None takes nothing off; only pressing it does.
    MENU.pages[3].cursor = 2; keys_down.UP = true; update(1); keys_down.UP = nil
    update(15)
    assert(#list == 1 and list[1].item == cap, "moving onto None should leave the cap on")
    -- Trying another hat, then B: the game's question first; No puts the cap back.
    keys_down.DOWN = true; update(1); keys_down.DOWN = nil
    update(15)
    local other = list[1] and list[1].item
    assert(other and other ~= cap, "the next hat tried on")
    back()
    assert(#MENU.pages == 4 and MENU.pages[4].confirm and MENU.view_rows()[1].label == "Yes", "B with a change not accepted should ask to save")
    assert(MENU.view_rows()[1].help:find("save your changes"), "the game's question")
    back()
    assert(#MENU.pages == 3 and list[1].item == other, "B on the question stays on the page")
    back(); MENU.pages[4].cursor = 2; enter()
    assert(#MENU.pages == 2 and #list == 1 and list[1].item == cap and vname(list[1].variant) == "cap_red bill_red", "No should put the cap back")
    -- Yes keeps what was tried.
    go("Hats"); enter()
    MENU.pages[3].cursor = 1; keys_down.DOWN = true; update(1); keys_down.DOWN = nil
    update(15)
    back(); enter()
    assert(#MENU.pages == 2 and list[1].item == other, "Yes should keep the other hat")
    list = { { item = cap, mesh = sub(cap, "m:" .. caps[3][1]), variant = sub(cap, "v:cap_red bill_red"), slot = SLOT_OF.Hat } }
    sync()    -- None again, Enter keeps it off; Back leaves it off.
    go("Hats"); enter()
    MENU.pages[3].cursor = 2; keys_down.UP = true; update(1); keys_down.UP = nil
    enter()
    assert(#list == 0 and MENU.view_rows()[1].note() == "WEARING", "None kept: nothing on")
    back()
    assert(#list == 0, "kept off after Back")
    -- A piece with colours: its page, wear option and each colour; Enter keeps one.
    go("Hats"); enter()
    local row = go("Baseball Cap")
    assert(row.kind == "page", "the cap has colours")
    row.hover(make_ctx(), P, row)
    update(15)
    assert(#list == 1 and list[1].item == cap, "landing on it tries it on")
    enter()
    assert(#MENU.pages == 4 and MENU.view_rows()[1].label == "Wear Option" and MENU.view_rows()[2].label == "Black/Gray", "the cap's page")
    go("Red"); MENU.pages[4].cursor = MENU.pages[4].cursor - 1; keys_down.DOWN = true; update(1); keys_down.DOWN = nil
    update(15)
    assert(vname(list[1].variant) == "cap_red bill_red", "Red tried on")
    local way = go("Wear Option"); F.adjust(make_ctx(), way, 1); update(15)
    assert(read_cstr(read_u32(list[1].mesh + 4)) == caps[3][2], "the next wear option")
    go("Red"); enter()
    assert(read_u32(P + G.OWNED_COUNT) >= 1, "worn pieces go into your wardrobe")
    assert(MENU.pages[4].cursor == 1, "after choosing the colour, the cursor goes to Wear Option at the top")
    -- A wear option picked after the colour stays, even through Back.
    F.adjust(make_ctx(), MENU.view_rows()[1], 1); update(15)
    assert(read_cstr(read_u32(list[1].mesh + 4)) == caps[3][3] and vname(list[1].variant) == "cap_red bill_red", "the third way, still red")
    back(); back(); back()
    assert(#MENU.pages == 1 and #list == 1 and vname(list[1].variant) == "cap_red bill_red" and read_cstr(read_u32(list[1].mesh + 4)) == caps[3][3], "kept the red cap, worn the third way, through Back")
    -- Hair: colour, then styles; the colour goes on what you wear and stays.
    local base = alloc(16 * 76)
    write_u32(G.HAIR_COLOURS, base); write_u32(G.HAIR_COLOURS + 4, 16)
    local kept, put = {}, {}
    FAKE[G.HAIR_COLOUR_KEEP] = function(ctx) kept[ctx.regs[4]] = ctx.regs[5] end
    FAKE[G.HAIR_COLOUR_PUT] = function(ctx) put[#put + 1] = { ctx.regs[4], ctx.regs[5] } end
    MENU.leave_pages(make_ctx())
    go("style_face_body"); enter(); go("style_hair"); enter(); go("Hair"); enter()
    local hp = MENU.view_rows()
    assert(hp[1].label == "Color" and hp[2].label == "Hair Length" and hp[3].kind == "header" and hp[4].label == "None", "Hair: Color, Hair Length, then styles")
    go("Afro"); enter()
    local afro = list[#list]
    assert(names[afro.item] == "afro" and afro.slot == 0, "the afro on")
    local colour = go("Color"); colour.v = 1; F.adjust(make_ctx(), colour, 4)   -- Redhead (5th)
    assert(kept[0] == base + 4 * 76 and put[#put][1] == 0 and put[#put][2] == base + 4 * 76, "the colour on your hair")
    go("Mullet"); enter()
    assert(put[#put][2] == base + 4 * 76 and names[list[#list].item] == "mullet", "a new style keeps the colour")
    colour = go("Color")
    for i = 1, 16 do
      colour.v = i == 1 and 16 or i - 1
      F.adjust(make_ctx(), colour, 1)
      assert(kept[0] == base + (i - 1) * 76 and put[#put][1] == 0 and put[#put][2] == base + (i - 1) * 76, "stock hair uses native palette colour " .. i)
    end
    MENU.leave_pages(make_ctx())
    -- Sliders: the game's index for the n-th one, the value at +4 of its 12 bytes, the creator's bar.
    -- (sets as the game numbers them, Body 0; the sliders in file order, which starts with Face_Scale)
    local SET_ID = { Body = 0, Brow = 1, Ears = 2, Eyes = 3, Nose = 4, Cheeks = 5, Mouth = 6, Jaws = 7, Face_Scale = 8, Hair = 9, Skin = 10 }
    local CUST = require("custom")
    local function stock_sliders()
      write_u32(G.MORPH_COUNT, 70)
      for i = 0, 69 do write_u32(G.MORPHS + i * 36 + 8, SET_ID[CUST.sliders[i + 1][1]]); write_u32(G.MORPHS + i * 36 + 24, i) end
    end
    stock_sliders()
    -- Saints Reborn character adds 11 sliders to the end of Body (the game's 68th to 78th), and every
    -- later one moves along: Hair Length is still Hair, not its Body Type.
    local hair_n
    for n, s in ipairs(CUST.sliders) do if s[1] == "Hair" then hair_n = n end end
    write_u32(G.MORPH_COUNT, 81)
    for i = 0, 80 do
      local stock = i < 67 and i + 1 or (i >= 78 and i - 10 or nil)
      write_u32(G.MORPHS + i * 36 + 8, stock and SET_ID[CUST.sliders[stock][1]] or 0); write_u32(G.MORPHS + i * 36 + 24, i)
    end
    write_f32(SLIDERS + 67 * 12 + 4, 0); write_f32(SLIDERS + 78 * 12 + 4, 0)
    F.set_slider(P, hair_n, 30)
    assert(math.abs(read_f32(SLIDERS + 78 * 12 + 4) - 0.3) < 1e-6 and read_f32(SLIDERS + 67 * 12 + 4) == 0, "Hair Length should move the game's Hair slider, not the Body Type that was added")
    assert(F.slider_value(P, 66) ~= nil and F.slider_value(P, 70) ~= nil, "and the Body and Skin sliders are still found")
    stock_sliders()
    go("style_face_body"); enter(); go("style_head"); enter(); go("Nose"); enter()
    local np = MENU.view_rows()
    assert(np[1].kind == "header" and np[1].label == "Basic" and MENU.pages[3].cursor == 2, "Nose: Basic first, the cursor on its first slider")
    local width = go("Nose Width")
    assert(width.bar, "a slider bar")
    write_f32(SLIDERS + 16 * 12 + 4, 0.5); width.v = 50; F.adjust(make_ctx(), width, 1); F.adjust(make_ctx(), width, 1)
    -- (the first step goes in at once; the next waits for the game's bake, +8)
    assert(math.abs(read_f32(SLIDERS + 16 * 12 + 4) - 0.52) < 1e-6 and F.slider_value(P, 17) == 54, "a step waits for the last bake, showing its new value")
    write_f32(SLIDERS + 16 * 12 + 8, 0.52); F.flush_sliders(P)
    assert(math.abs(read_f32(SLIDERS + 16 * 12 + 4) - 0.54) < 1e-6 and F.slider_value(P, 17) == 54, "nose width should be 54")
    -- Held: one sound, then it glides, faster the longer it's held, and stops at the end.
    local sounds0 = #(UI_SOUNDS or {})
    local clock, real_clock = 100, os.clock
    os.clock = function() return clock end
    width.v = 50
    MENU.slide(make_ctx(), width, 1)
    local first = width.v
    for _ = 1, 10 do clock = clock + 0.02; MENU.slide(make_ctx(), width, 1) end
    local early = width.v - first
    for _ = 1, 60 do clock = clock + 0.02; MENU.slide(make_ctx(), width, 1) end
    local before_late = width.v
    clock = clock + 0.02; MENU.slide(make_ctx(), width, 1)
    local late = width.v - before_late
    assert(first == 52 and early > 0 and early < 3 and late > early / 10 * 2, string.format("gliding: first %s, early %.2f, late %.2f", first, early, late))
    for _ = 1, 200 do clock = clock + 0.02; MENU.slide(make_ctx(), width, 1) end
    assert(width.v == 100 and F.slider_value(P, 17) == 100, "stops at the end")
    MENU.slide(make_ctx(), nil, 0)
    os.clock = real_clock
    assert(width.fmt(54.4) == "54", "shown whole")
    local frame = MENU.build_frame(make_ctx())
    local saw = {}
    for _, op in ipairs(frame) do if op.image then saw[op.image] = true end end
    assert(saw.ui_menu_slide_base_control and saw.ui_menu_slide_base_border, "the game's slide bar should be drawn")
    MENU.leave_pages(make_ctx())
    -- Layers: a chain's two "Normal" ways are one choice, worn the way the shirt calls for.
    local shirt, si
    for _, c in ipairs({ "Overshirt", "Undershirt", "Coat", "Special T-Shirts" }) do
      for _, e in ipairs(CUSTOM.items[c] or {}) do
        for i, fl in ipairs(e[8] or {}) do
          if not shirt and (fl:match("^([^;]*)") or ""):find("NECKLACE 3B", 1, true) then shirt, si = e, i end
        end
      end
    end
    assert(shirt, "a shirt that sets NECKLACE 3B")
    FAKE[G.ITEM_FIND](setmetatable({ regs = { [3] = str(shirt[1]) } }, {}))
    local srec = recs[shirt[1]]
    list = { { item = srec, mesh = sub(srec, "m:" .. shirt[3][si]), variant = sub(srec, "v:" .. shirt[5][1]), slot = SLOT_OF[CAT_OF[shirt[1]]] } }
    sync()
    local chain
    for _, e in ipairs(CUSTOM.items["Necklace Low"]) do if e[1] == "long chain4" then chain = e end end
    assert(#F.way_choices(chain) == 1, "the chain's two Normal ways are one choice")
    go("style_style"); enter(); go("style_jewelry"); enter(); go(CUSTOM.categories["Necklace Low"]); enter(); go(chain[2]); enter()
    assert(MENU.view_rows()[1].label ~= "Wear Option", "no Wear Option for a chain with one way to wear it")
    go("Gold"); enter()
    local worn_chain
    for _, w in ipairs(list) do if names[w.item] == "long chain4" then worn_chain = w end end
    assert(worn_chain and read_cstr(read_u32(worn_chain.mesh + 4)) == chain[3][2], "worn the B way over this shirt: " .. tostring(worn_chain and read_cstr(read_u32(worn_chain.mesh + 4))))
    MENU.leave_pages(make_ctx())
    -- Tattoos: down to your underwear while you choose, dressed again after.
    local function shirts_on() local n = 0 for _, w in ipairs(list) do if w.item == srec then n = n + 1 end end return n end
    assert(shirts_on() == 1, "the shirt is on")
    -- Tattoos by where they go, None first.
    go("style_style"); enter(); go("style_tattoos"); enter()
    assert(shirts_on() == 0, "the shirt comes off for tattoos")
    assert(MENU.view_rows()[1].label == "Back" and #MENU.view_rows() >= 8, "tattoo areas")
    go("Right Shoulder"); enter()
    assert(MENU.view_rows()[1].label == "None" and MENU.pages[3].title == "Tattoo Right Shoulder", "tattoos for the right shoulder")
    MENU.leave_pages(make_ctx())
    assert(shirts_on() == 1, "the shirt goes back on after tattoos")
    -- Saved Presets: 10 slots, save, the warning when full, load, delete (asks first).
    os.remove(folder .. "/saved_looks.txt")
    go("style_face_body"); enter(); go("style_presets"); enter()
    assert(MENU.view_rows()[1].label == "Save Current" and MENU.view_rows()[3].label == "Preset 1", "presets page")
    for _ = 1, 20 do go("Save Current"); enter() end
    local full = F.page_presets(make_ctx(), P, "look").rows[1].run(make_ctx(), P)
    assert(full:find("No empty slots", 1, true), "the 21st save warns: " .. full)
    assert(F.presets.look[10] and F.presets.look[1].sliders[17] == 100, "presets saved with your sliders")
    local file2 = io.open(folder .. "/saved_looks.txt", "rb"); assert(file2 and file2:read("a"):find("%[look 10%]"), "kept in saved_looks.txt"); file2:close()
    go("Preset 3"); enter(); go("Delete"); enter()
    assert(MENU.pages[#MENU.pages].title == "Delete Preset 3?", "delete asks first")
    go("Yes"); enter()
    assert(F.presets.look[3] == nil and MENU.pages[#MENU.pages].title == "Saved Presets", "deleted, back on the list")
    assert(MENU.view_rows()[5].note() == "EMPTY", "slot 3 empty")
    go("Preset 1"); enter(); go("Load"); enter()
    MENU.leave_pages(make_ctx())
    os.remove(folder .. "/saved_looks.txt")
    F.presets = { look = {}, outfit = {} }
    do
      local n=0
      local original=FAKE[0x821FCA18]
      FAKE[0x821FCA18]=function(c)
        assert(c:r(3)==P+3992 and c:r(4)==5)
        for i=0,12,4 do assert(read_u32(P+3992+i)==read_u32(0x82B2EF30+i)) end
        n=n+1
      end
      local pg=F.page_presets(make_ctx(),P,"outfit")
      pg.rows[1].run(make_ctx(),P)
      local slot=pg.rows[3].open()
      assert(n==0,'preview leaves date unchanged')
      slot.rows[1].run(make_ctx(),P)
      assert(n==1,'confirmed outfit refreshes once')
      FAKE[0x821FCA18]=original
      os.remove(folder .. "/saved_looks.txt")
      F.presets.outfit={}
    end
    MENU.open = false
    -- Voice: None, then every voice by race (men, then women); moving onto one
    -- plays it; A keeps it; out of breath stays your own; the mouth moves.
    write_u32(P + G.PERSONA_NOW, str("SP_BMPLAYER"))
    MENU.open = true; MENU.tab = custom; MENU.leave_pages(make_ctx())
    go("style_voice"); enter()
    local vrows = MENU.view_rows()
    local vp = MENU.pages[#MENU.pages].prompts
    assert(vp and vp[1].pad == "X" and vp[1].key == "H" and MENU.prompt_label(vp[1]) == "PLAY SAMPLE", "Play Sample is a prompt: X / H")
    assert(vrows[1].label == "None" and vrows[1].note() == "CURRENT", "None first, current")
    assert(vrows[2].kind == "header" and vrows[2].label == "Male" and vrows[3].label == "African American Male 1", "men first, by race")
    local count, labels = 0, {}
    for _, r in ipairs(vrows) do if r.kind == "action" and r.label ~= "None" then count = count + 1; labels[r.label] = true end end
    assert(count == 60 and labels["Caucasian Male 12"] and labels["Hispanic Female 6"] and labels["Asian Male 6"], "60 voices: " .. count)
    assert(F.VOICE_LIST[4][1] == "BM_3SS1" and F.VOICE_LIST[4][2] == "African American Male 4", "the Saints' voices numbered after the gangs'")
    local pick
    for i, r in ipairs(vrows) do if r.label == "Caucasian Male 11" then pick = i end end   -- WM_3SS2
    MENU.pages[1].cursor = pick - 1; keys_down.DOWN = true; update(1); keys_down.DOWN = nil
    update(15)
    assert(scripts[#scripts]:find('human_set_persona("#PLAYER#", "WM_3SS2")', 1, true) and not scripts[#scripts]:find("audio_play_persona_line_do", 1, true), "moving onto it switches to it, no line")
    -- Play Sample (H): four different lines in turn, in that voice.
    local heard = {}
    for _ = 1, 5 do press("H"); update(1); heard[#heard + 1] = scripts[#scripts] end
    assert(heard[1]:find(F.SAMPLE_LINES[1], 1, true) and heard[4]:find(F.SAMPLE_LINES[4], 1, true) and heard[5]:find(F.SAMPLE_LINES[1], 1, true), "H plays the four sample lines in turn")
    back()
    assert(MENU.pages[#MENU.pages].confirm, "B with a voice heard but not kept asks first")
    back(); enter()   -- (No is the cursor''s second row: first B left it on Yes; pick Yes)
    assert(F.voice.want=="WM_3SS2","Yes keeps the voice for the current save")
    MENU.leave_pages(make_ctx()); MENU.open = false
    local own = read_u32(P + G.PERSONA_NOW)
    write_u32(P + G.PERSONA_NOW, str("WM_3SS2"))
    local during
    local pc = make_ctx(); pc.regs[3], pc.regs[4] = P, 73
    pc.call_original = function() during = read_u32(P + G.PERSONA_NOW) end
    hooks[G.PLAY_LINE](pc)
    assert(during == own and read_cstr(read_u32(P + G.PERSONA_NOW)) == "WM_3SS2", "out of breath should be your own voice, then theirs again")
    -- Lip sync: your mark is down only while the game starts your line.
    write_u32(P + G.P.PLAYER_MARK, 1)
    local mark_during
    local sc = make_ctx(); sc.regs[3], sc.regs[4] = P, 20
    sc.call_original = function() mark_during = read_u32(P + G.P.PLAYER_MARK) end
    hooks[G.SAY_LINE](sc)
    assert(mark_during == 0 and read_u32(P + G.P.PLAYER_MARK) == 1, "your mouth should move: the mark down for the line, then back")
    local other = make_ctx(); other.regs[3], other.regs[4] = 0x41000000, 20
    write_u32(0x41000000 + G.P.PLAYER_MARK, 0)
    other.call_original = function() mark_during = "other" end
    hooks[G.SAY_LINE](other)
    assert(mark_during == "other" and read_u32(P + G.P.PLAYER_MARK) == 1, "someone else's line: nothing changed")
    -- None: your own sounds again.
    print(F.set_voice(make_ctx(), P, nil, true))
    assert(scripts[#scripts]:find('human_set_persona("#PLAYER#", "SP_BMPLAYER")', 1, true), "None should give your own sounds back")    os.remove(folder .. "/player_voice.txt")
    -- Unlock all clothing: every piece the stores sell, into your wardrobe.
    write_u32(P + G.OWNED_COUNT, 0)
    FAKE[G.ITEM_FIND] = function(ctx)
      local name = read_cstr(ctx.regs[3])
      if not recs[name] then recs[name] = alloc(64); names[recs[name]] = name end
      local rec = recs[name]
      write_u32(rec + 36, rec + 8); write_u32(rec + 40, 1)
      ctx.regs[3] = rec
    end
    F.forget_items()
    local msg = F.items.unlock_clothing.run(make_ctx(), P)
    print(msg)
    local n = read_u32(P + G.OWNED_COUNT)
    assert(msg:find("added to your wardrobe") and n > 100 and n <= G.OWNED_MAX, "items not added: " .. n)
    write_u32(P + G.OWNED_COUNT, 0)
    list = {}; sync(); write_u32(G.WORN_COUNT, 0)
    print("Customize as yourself: pages, trying on, None, Back, colours, hair colour, sliders, tattoos, voices OK")
  end  -- In a car: refused, nothing faded.
  put_in_vehicle(true)
  local before = #scripts
  print(F.request_model(P, { "TS_B_M_Dex-01", "Dex" })); update(2)
  assert(read_u32(P + G.HUMAN_DEF) == OWN and #scripts == before, "should not change model in a car")
  put_in_vehicle(false)

  -- Homie heads: no head picture for their voice -> a No Render head (hers or his).
  local PICS = { recruit_norender_f = 0x501, recruit_norender_m = 0x502, recruit_vicekingz_m = 0x511, recruit_vicekingz_f = 0x512,
    recruit_carnales_m = 0x521, recruit_carnales_f = 0x522, recruit_wrollerz_m = 0x531, recruit_wrollerz_f = 0x532, recruit_coop_player = 0x540 }
  FAKE[G.BITMAP_FIND] = function(ctx) ctx.regs[3] = PICS[read_cstr(ctx.regs[4])] or 0xFFFF end
  local HTEAMS = { Playas = 1, ["Vice Lords"] = 11, ["Los Carnales"] = 12, Rollerz = 13 }
  local old_team = FAKE[G.TEAM_LOOKUP]
  FAKE[G.TEAM_LOOKUP] = function(ctx) ctx.regs[3] = HTEAMS[read_cstr(ctx.regs[3])] or 0xFFFFFFFF end
  F.saints.forget_teams()
  local A, B = 0x58000000, 0x58100000
  local DEFM, DEFF = 0x5AC00000, 0x5AD00000
  write_u32(DEFM + G.D.NAME, str("VK_X_M_Thug1-01")); write_u32(DEFM + G.D.ANIM_SET, str("GML1"))
  write_u32(DEFF + G.D.NAME, str("VK_B_F_Aisha")); write_u32(DEFF + G.D.ANIM_SET, str("GFL1"))
  write_u32(A + G.PERSONA, str("VK_THUG1")); write_u32(A + G.HUD_HEAD, MASKV); write_u32(A + 228, DEFM)
  write_u32(B + G.PERSONA, str("SP_DEX")); write_u32(B + G.HUD_HEAD, MASKV)
  F.apply_head(A, make_ctx()); F.apply_head(B, make_ctx())
  assert(read_u32(A + G.HUD_HEAD) == 0x502, "a man without a head picture gets the male No Render head")
  assert(read_u32(B + G.HUD_HEAD) == MASKV, "Dex keeps his own head")
  write_u32(A + 228, DEFF); write_u32(A + G.HUD_HEAD, MASKV); F.apply_head(A, make_ctx())
  assert(read_u32(A + G.HUD_HEAD) == 0x501, "a woman without a head picture gets the female No Render head")
  -- Gang members: their gang's head, his or hers.
  local GM, GF = 0x5AE80000, 0x5AE90000
  write_u32(GM + G.D.NAME, str("VK_X_M_Thug2")); write_u32(GM + G.D.ANIM_SET, str("GML1"))
  write_u32(GF + G.D.NAME, str("LC_X_F_Thug1")); write_u32(GF + G.D.ANIM_SET, str("GFL1"))
  local function head_for(def, team_id)
    write_u32(def + G.D.TEAM, team_id); write_u32(A + 228, def); write_u32(A + G.HUD_HEAD, MASKV)
    F.apply_head(A, make_ctx()); return read_u32(A + G.HUD_HEAD)
  end
  assert(head_for(GM, 11) == 0x511, "a Vice Kings man gets the Vice Kings head")
  assert(head_for(GF, 11) == 0x512, "a Vice Kings woman gets hers")
  assert(head_for(GM, 12) == 0x521 and head_for(GF, 12) == 0x522, "Los Carnales heads")
  assert(head_for(GM, 13) == 0x531 and head_for(GF, 13) == 0x532, "Rollerz heads")
  assert(head_for(GM, 7) == 0x502 and head_for(GF, 1) == 0x501, "no gang (or a Saint): No Render heads")
  -- Recruited in person they carry a Saints recruit's voice; their gang's head wins.
  write_u32(A + G.PERSONA, str("AF_3SS1"))
  assert(head_for(GF, 11) == 0x512, "a Vice Kings woman recruited in person gets the Vice Kings head")
  assert(head_for(GF, 1) == MASKV, "a Saints recruit keeps the game's head")
  write_u32(A + G.PERSONA, str("SP_DEX"))
  assert(head_for(GM, 11) == MASKV, "a story character's own head stays")
  write_u32(A + G.PERSONA, str("VK_THUG1"))
  -- Lin's model gets her picture whatever voice she has; without the picture, a No Render head.
  local LDEF = 0x5AEB0000
  write_u32(LDEF + G.D.NAME, str("TS_A_F_Lin")); write_u32(LDEF + G.D.ANIM_SET, str("GFL1"))
  assert(head_for(LDEF, 1) == 0x501, "no Lin picture in the sheets yet")
  PICS.recruit_story_lin = 0x550
  assert(head_for(LDEF, 1) == 0x550, "Lin gets her own head")
  write_u32(A + G.PERSONA, str("AF_3SS1"))
  assert(head_for(LDEF, 1) == 0x550, "with a recruit's voice too")
  write_u32(A + G.PERSONA, str("VK_THUG1"))
  assert(head_for(GF, 1) == 0x501, "nobody else gets it")
  -- The co-op partner: the co-op logo, wherever they are in the world.
  local PARTNER, PDEF = 0x58D00000, 0x5AEA0000
  write_u32(PDEF + G.D.NAME, str("StyleTest_PC_MP11"))
  write_u32(PARTNER + 228, PDEF); write_u32(PARTNER + G.HUD_HEAD, MASKV); write_u32(PARTNER + G.HUMAN_NEXT, PARTNER)
  local old_list = read_u32(G.HUMAN_LIST)
  write_u32(G.HUMAN_LIST, PARTNER)
  F.fix_guard_heads(make_ctx())
  assert(read_u32(PARTNER + G.HUD_HEAD) == 0x540, "the co-op partner should get the co-op logo")
  write_u32(G.HUMAN_LIST, old_list)
  write_u32(P + G.HUD_HEAD, 0x77)
  F.apply_head(P, make_ctx())
  assert(read_u32(P + G.HUD_HEAD) ~= 0x540, "you are never your own co-op partner")
  write_u32(A + 228, DEFF)
  FAKE[G.TEAM_LOOKUP] = old_team; F.saints.forget_teams()

  FAKE[0x82229278], FAKE[0x82226DA8], FAKE[0x82114928] = old_find, old_lookup, old_model
  write_u32(P + G.ANIM_OWNER, 0)
  if saved_text then f = io.open(folder .. "/player_model.txt", "wb"); f:write(saved_text); f:close()
  else os.remove(folder .. "/player_model.txt") end
  print("Movement styles, live model swap and homie heads OK")
end

-- Invulnerability has one owner: shields never leave god mode behind, and a
-- mission's own invulnerability is left alone.
do
  local G = require("game")
  local INV = 1
  local function inv() return (read_u32(P + 212) & INV) ~= 0 end
  write_u32(PLAYER_PTR, P); write_f32(P + 1912, 400)
  F.items.god.v = false; update(1)
  assert(not inv(), "start without the bit")
  F.shield("landing", true, P); assert(inv(), "landing shield should set it")
  F.shield("landing", false, P); assert(not inv(), "landing shield should clear it")
  -- A shield nobody lets go of (its owner lost track) still ends.
  F.shield("waypoint", true, P, 5); assert(inv())
  write_u32(PLAYER_PTR, 0); update(2); write_u32(PLAYER_PTR, P); update(6)
  assert(not inv(), "a forgotten teleport shield left god mode on")
  -- God on, a shield comes and goes, god off: nothing left behind.
  F.items.god.v = true; update(1); F.shield("landing", true, P); F.shield("landing", false, P)
  assert(inv(), "god mode should keep the bit through a shield")
  F.items.god.v = false; update(2)
  assert(not inv(), "god mode off should clear the bit")
  -- The game's own (a mission's) invulnerability isn't the menu's to clear.
  write_u32(P + 212, read_u32(P + 212) | INV); update(3)
  assert(inv(), "a mission's invulnerability must be left alone")
  write_u32(P + 212, read_u32(P + 212) & ~INV & 0xFFFFFFFF); update(1)
  -- Their lines: a kill while playing as someone else queues the line.
  local DEF = 0x5A900000
  F.model.name, F.model.def = "TS_B_M_Dex-01", DEF
  local own_def = read_u32(P + 228); write_u32(P + 228, DEF)
  local V2 = 0x58800000
  write_u32(V2 + 72, 1); write_f32(V2 + 1912, 50)
  local before = #scripts
  local c = make_ctx(); c.regs[3], c.regs[4] = V2, P; c.fregs[1] = 100
  c.call_original = function() write_f32(V2 + 1912, 0) end
  hooks[0x824470D0](c)
  update(2)
  local said = false
  for i = before + 1, #scripts do if scripts[i]:find('audio_play_persona_line_do("#PLAYER#", "combat - congratulate self"', 1, true) then said = true end end
  assert(said, "a kill should get the character's line")
  F.model.name, F.model.def = nil, nil; write_u32(P + 228, own_def)
  -- A damage factor left at 0 (an activity's start, then a teleport away) goes back to 1.
do
  local Pp = read_u32(PLAYER_PTR)
  write_f32(Pp + G.P.DAMAGE_FACTOR, 0); update(50)
  assert(read_f32(Pp + G.P.DAMAGE_FACTOR) == 0, "a short 0 (an activity starting) is left alone")
  update(60)
  assert(read_f32(Pp + G.P.DAMAGE_FACTOR) == 1, "a damage factor stuck at 0 should go back to 1")
  F.items.god.v = true; write_f32(Pp + G.P.DAMAGE_FACTOR, 0); update(120)
  assert(read_f32(Pp + G.P.DAMAGE_FACTOR) == 0, "with god mode on it is left alone")
  F.items.god.v = false; write_f32(Pp + G.P.DAMAGE_FACTOR, 1); update(1)
end
print("Invulnerability owner and character lines OK")
end

-- Music, Saints as enemies (team, notoriety, HUD meter), line rate, homie logo.
do
  local G = require("game")
  local MASKV = 0xFFFFFFFF
  -- Music: a stock .wma in a playlist request is switched to its MP3 copy.
  os.execute('mkdir "..\\game\\data\\audio\\MP3_Stocks" 2>nul')
  local f = assert(io.open("../game/data/audio/MP3_Stocks/AISHA_DFM.mp3", "wb")); f:write("ID3"); f:close()
  local SONGS, PATH, PATH2 = 0x55000000, 0x55100000, 0x55200000
  local function wput(a, s) for i = 1, #s do write_u16(a + (i - 1) * 2, s:byte(i)) end write_u16(a + #s * 2, 0) end
  local function wget(a) local t = {} for i = 0, 300 do local c = read_u16(a + i * 2) if c == 0 then break end t[#t + 1] = string.char(c) end return table.concat(t) end
  wput(PATH, "GAME:\\data\\audio\\MP3_Player\\AISHA_DFM.wma")
  wput(PATH2, "GAME:\\data\\audio\\MP3_Player\\NOT_CONVERTED.wma")
  write_u32(SONGS, PATH); write_u32(SONGS + 36, PATH2)
  local passed = false
  local c = make_ctx(); c.regs[4], c.regs[5] = SONGS, 2; c.call_original = function() passed = true end
  hooks[G.MUSIC_PLAYLIST](c)
  assert(passed, "the playlist must still go to the music player")
  assert(wget(PATH) == "GAME:\\data\\audio\\MP3_Stocks\\AISHA_DFM.mp3", "stock song not switched: " .. wget(PATH))
  assert(wget(PATH2) == "GAME:\\data\\audio\\MP3_Player\\NOT_CONVERTED.wma", "a song without a copy must be left alone")
  os.remove("../game/data/audio/MP3_Stocks/AISHA_DFM.mp3")

  -- Saints as enemies: your team becomes your model's gang (or Neutral Gang) and back.
  local TEAMS = { Playas = 1, Civilian = 7, Police = 6, ["Neutral Gang"] = 8, Kings = 5, ["Vice Lords"] = 11, Rollerz = 13, ["Los Carnales"] = 12 }
  local old_team = FAKE[G.TEAM_LOOKUP]
  FAKE[G.TEAM_LOOKUP] = function(ctx) ctx.regs[3] = TEAMS[read_cstr(ctx.regs[3])] or MASKV end
  F.saints.forget_teams(); F.items.saints_enemies.v = false; update(1); F.saints.own_team, F.saints.team = nil, nil
  write_u32(PLAYER_PTR, P); write_f32(P + 1912, 400)
  local DEFK = 0x5AA00000; write_u32(DEFK + G.D.TEAM, 5)
  local own_def = read_u32(P + 228)
  write_u32(P + 232, 1); write_u32(P + 228, DEFK)
  F.items.saints_enemies.v = true; update(2)
  assert(read_u32(P + 232) == 5, "as a Kings character you should be on the Kings team: " .. read_u32(P + 232))
  write_u32(DEFK + G.D.TEAM, 1); update(2)
  assert(read_u32(P + 232) == 8, "as a Saint you should be on Neutral Gang")
  -- Saints notoriety from hurting Saints (applied on the next update).
  local SAINT = 0x58900000; write_u32(SAINT + 72, 1); write_u32(SAINT + 232, 1); write_f32(SAINT + 1912, 50)
  local set_gang = nil
  local old_set = FAKE[G.NOTORIETY_SET]
  FAKE[G.NOTORIETY_SET] = function(ctx) set_gang = ctx.regs[4]; write_u32(ctx.regs[3] + ctx.regs[4] * 24, math.floor(ctx.fregs[1])); write_f32(ctx.regs[3] + ctx.regs[4] * 24 + 12, ctx.fregs[1]) end
  write_u32(P + G.P.NOTORIETY + 72, 0); write_f32(P + G.P.NOTORIETY + 84, 0)
  local k = make_ctx(); k.regs[3], k.regs[4] = SAINT, P; k.fregs[1] = 100
  k.call_original = function() write_f32(SAINT + 1912, 0) end
  hooks[0x824470D0](k); update(2)
  assert(set_gang == 3 and math.abs(F.saints_notoriety(P) - 0.34) < 0.01, "a kill should add a third of a level, not a whole one: " .. F.saints_notoriety(P))
  for _ = 1, 2 do
    local k2 = make_ctx(); k2.regs[3], k2.regs[4] = SAINT, P; k2.fregs[1] = 100
    write_f32(SAINT + 1912, 50); k2.call_original = function() write_f32(SAINT + 1912, 0) end
    hooks[0x824470D0](k2); update(1)
  end
  assert(read_u32(P + G.P.NOTORIETY + 72) == 1, "three kills should make level 1")
  -- The Saints level row works only with the toggle on.
  F.items.wanted_saints.v = 3; F.items.wanted_saints.change(make_ctx(), P, 0, F.items.wanted_saints)
  assert(read_u32(P + G.P.NOTORIETY + 72) == 3, "Saints level row should set level 3")
  -- The HUD shows it: the pick says a gang, the meter draws slot 3 with the logo in purple.
  write_u32(G.SAINTS_LOGO, 0xABC); write_u32(G.NOTORIETY_ICONS + 16, 0x111)
  write_u32(P + G.P.NOTORIETY + 24, 0)   -- Vice Kings below the Saints
  local pc = make_ctx(); pc.regs[3] = P; pc.call_original = function(self) self.regs[3] = 2 end
  hooks[G.NOTORIETY_PICK](pc)
  assert(pc.regs[3] == 1, "with the Saints highest, the meter should be shown")
  local drawn_slot, icon_seen, colour = nil, nil, nil
  local mc = make_ctx(); mc.regs[3], mc.regs[4] = P, 0
  mc.call_original = function(self)
    drawn_slot, icon_seen = self.regs[4], read_u32(G.NOTORIETY_ICONS + 16)
    local cc = make_ctx(); cc.regs[3], cc.regs[4], cc.regs[5] = 255, 255, 255
    cc.call_original = function(s) colour = { s.regs[3], s.regs[4], s.regs[5] } end
    hooks[G.DRAW_COLOR](cc)
  end
  hooks[G.NOTORIETY_METER](mc)
  write_u32(G.SAINTS_ICON, 0xDEF)
  mc.regs[4] = 0
  hooks[G.NOTORIETY_METER](mc)
  assert(drawn_slot == 3 and icon_seen == 0xDEF, "the meter should draw the Saints slot with the small fleur-de-lis")
  assert(colour and colour[1] == 150 and colour[3] == 220, "the Saints meter should be purple")
  assert(read_u32(G.NOTORIETY_ICONS + 16) == 0x111, "the gang icon must be put back")
  -- Lin joins the Rollerz.
  local DEFL = 0x5AE00000; write_u32(DEFL + G.D.NAME, 0x5C7F0000); write_u32(DEFL + G.D.TEAM, 1)
  for i, ch in ipairs({ string.byte("TS_A_F_Lin", 1, -1) }) do write_u8(0x5C7F0000 + i - 1, ch) end write_u8(0x5C7F0000 + 10, 0)
  write_u32(P + 228, DEFL); update(2)
  assert(read_u32(P + 232) == 13, "as Lin you should be on the Rollerz team")
  -- Minimap: Saints dots red; your own gang in its colour, put back after.
  write_u32(G.DOT_IMAGES + 8, 0xB1); write_u32(G.DOT_IMAGES + 12, 0xED); write_u32(G.DOT_IMAGES + 16, 0x9A)
  local seen
  local dc = make_ctx(); dc.call_original = function() seen = read_u32(G.DOT_IMAGES + 16) end
  hooks[G.DOT_SAINT](dc)
  assert(seen == 0xED and read_u32(G.DOT_IMAGES + 16) == 0x9A, "Saints dots should be red, then put back")
  local MATE = 0x58B00000; write_u32(MATE + 232, 13)
  dc = make_ctx(); dc.regs[3] = MATE + 20; dc.call_original = function() seen = read_u32(G.DOT_IMAGES + 12) end
  hooks[G.DOT_GANG](dc)
  assert(seen == 0xB1 and read_u32(G.DOT_IMAGES + 12) == 0xED, "a Rollerz homie's dot should be blue as Lin")
  write_u32(P + 232, 11); write_u32(MATE + 232, 11)
  FAKE[G.BITMAP_FIND] = function(ctx) ctx.regs[3] = read_cstr(ctx.regs[4]) == "map_other_blip_white" and 0x777 or 0xFFFF end
  local tints, tinted = {}, nil
  FAKE[G.DRAW_COLOR] = function(ctx) tints[#tints + 1] = { ctx.regs[3], ctx.regs[4], ctx.regs[5], ctx.regs[6] } end
  dc = make_ctx(); dc.regs[3] = MATE + 20; dc.call_original = function() seen = read_u32(G.DOT_IMAGES + 12); tinted = tints[#tints] end
  hooks[G.DOT_GANG](dc)
  assert(seen == 0x777 and tinted and tinted[1] == 255 and tinted[2] == 206 and tinted[3] == 20, "a Vice Kings homie's dot should be the white dot in yellow")
  assert(read_u32(G.DOT_IMAGES + 12) == 0xED and tints[#tints][2] == 255, "and the colour put back after")
  -- Someone who saw you at a car: white, whoever they are.
  local WIT = 0x58C00000; write_u32(WIT + 68, 0x1234); write_u32(WIT + 232, 2); F.white_dots[0x1234] = WIT
  dc = make_ctx(); dc.regs[3] = WIT + 20; dc.call_original = function() seen = read_u32(G.DOT_IMAGES + 12); tinted = tints[#tints] end
  hooks[G.DOT_GANG](dc)
  assert(seen == 0x777 and tinted[1] == 255 and tinted[2] == 255 and tinted[3] == 255 and F.white_drawn[0x1234], "a witness's dot should be white")
  -- Their pulse (the one an enemy's dot gives when they shoot) is white too; anyone else's stays red.
  dc = make_ctx(); dc.regs[3] = WIT + 20; dc.regs[4] = 3; dc.call_original = function() seen = read_u32(G.DOT_IMAGES + 12) end
  hooks[G.DOT_PULSE](dc)
  assert(seen == 0x777 and read_u32(G.DOT_IMAGES + 12) == 0xED, "a witness's pulse should be white, and the red put back")
  dc = make_ctx(); dc.regs[3] = MATE + 20; dc.regs[4] = 3; dc.call_original = function() seen = read_u32(G.DOT_IMAGES + 12) end
  hooks[G.DOT_PULSE](dc)
  assert(seen == 0xED, "anyone else's pulse stays red")
  -- One the radar leaves off: drawn after the rest, by the same routine, once.
  F.white_drawn = {}; write_u32(WIT + 72, 1); wml.write_f32(WIT + G.P.HEALTH, 100)
  local VIEW = 0x58D00000; write_u32(VIEW, 0xAB); write_u32(VIEW + 4, 0xCD)
  local drew, drew_at, drew_view = 0, nil, nil
  FAKE[G.DOT_GANG] = function(ctx) drew = drew + 1; seen = read_u32(G.DOT_IMAGES + 12); drew_at = ctx.regs[3]; drew_view = read_u32(ctx.regs[4]) end
  dc = make_ctx(); dc.regs[3] = VIEW; dc.call_original = function() end
  hooks[G.DOT_PEOPLE](dc)
  assert(drew == 1 and drew_at == WIT + 20 and drew_view == 0xAB and seen == 0x777, "a witness the radar left off should be drawn white after the rest")
  dc.call_original = function() local d2 = make_ctx(); d2.regs[3] = WIT + 20; hooks[G.DOT_GANG](d2) end
  drew = 0; hooks[G.DOT_PEOPLE](dc); assert(drew == 0, "and not twice")
  F.white_dots[0x1234] = nil; FAKE[G.DOT_GANG] = nil; FAKE[G.DRAW_COLOR] = nil
  write_u32(MATE + 232, 12)
  dc = make_ctx(); dc.regs[3] = MATE + 20; dc.call_original = function() seen = read_u32(G.DOT_IMAGES + 12) end
  hooks[G.DOT_GANG](dc)
  assert(seen == 0xED, "a gang that isn't yours stays red")
  -- Homie arrows: gang colours; no gang grey with a purple edge; Saints untouched.
  do
    local HOM, HDEF = 0x58C00000, 0x5AF00000
    write_u32(HOM + 228, HDEF)
    write_u32(G.ARROW_IMAGE, 0x0321)
    local colours, draws = {}, {}
    FAKE[G.DRAW_COLOR] = function(ctx) colours[#colours + 1] = { ctx.regs[3], ctx.regs[4], ctx.regs[5], ctx.regs[6] } end
    FAKE[G.DRAW_BITMAP] = function(ctx) draws[#draws + 1] = { ctx.regs[3], ctx.fregs[1], ctx.fregs[2] } end
    local function arrow(team_id)
      write_u32(HDEF + G.D.TEAM, team_id)
      colours, draws = {}, {}
      local tint, drawn
      local fc = make_ctx()
      fc.call_original = function()
        local t = make_ctx(); t.regs[31] = HOM + 20
        t.fregs[1], t.fregs[2], t.fregs[3], t.fregs[4] = 160, 0, 255, 200
        t.call_original = function() tint = { t.fregs[1], t.fregs[2], t.fregs[3] } end
        hooks[G.ARROW_TINT](t)
        local d = make_ctx(); d.regs[3] = 0x0321; d.fregs[1], d.fregs[2] = 100, 50
        d.call_original = function() drawn = true end
        hooks[G.DRAW_BITMAP](d)
      end
      hooks[G.FOLLOWER_ARROWS](fc)
      assert(drawn and not F.arrows.on, "the arrow itself must still be drawn")
      return tint
    end
    local t = arrow(11)
    assert(t[1] == 255 and t[2] == 206 and t[3] == 20 and #draws == 0, "a Vice Kings homie should have a yellow arrow")
    t = arrow(12); assert(t[1] == 220 and t[3] == 30, "a Carnales homie should have a red arrow")
    t = arrow(13); assert(t[3] == 255 and t[1] == 30, "a Rollerz homie should have a blue arrow")
    t = arrow(1); assert(t[1] == 160 and t[3] == 255 and #draws == 0, "a Saints homie keeps the purple arrow")
    t = arrow(7)
    assert(t[1] == 70 and t[2] == 70 and t[3] == 70, "a homie from no gang should be grey")
    assert(#draws == 4 and colours[1][1] == 160 and colours[1][3] == 255 and colours[1][4] == 200, "a purple edge should be drawn under the grey arrow")
    assert(colours[2][1] == 70 and draws[1][1] == 0x0321 and math.abs(draws[1][2] - 101.5) < 1e-6, "edge offsets or colour")
    -- Other tints are left alone.
    local o = make_ctx(); o.fregs[1], o.fregs[2], o.fregs[3] = 160, 0, 255
    local kept; o.call_original = function() kept = o.fregs[1] end
    hooks[G.ARROW_TINT](o)
    assert(kept == 160, "tints outside the follower arrows must not change")
  end
  -- As a gang character: nobody remarks on clothes, your gang praises you, no notoriety with them.
  do
    local MDEF = 0x5AF10000; write_u32(MDEF + G.D.TEAM, 11)
    local saved_name, saved_def, saved_pdef, saved_worn, saved_team = F.model.name, F.model.def, read_u32(P + 228), read_u32(G.WORN_COUNT), read_u32(P + 232)
    F.model.name, F.model.def = "VK_TEST", MDEF; write_u32(P + 228, MDEF); write_u32(G.WORN_COUNT, 0)
    local function person(at, def, team_id) write_u32(def + G.D.TEAM, team_id); write_u32(at + 228, def); return at end
    local VK = person(0x58E00000, 0x5AF20000, 11)
    local PED = person(0x58E10000, 0x5AF30000, 7)
    local LCM = person(0x58E20000, 0x5AF40000, 12)
    local c = make_ctx()
    assert(F.line_about_you(c, PED, 36) == nil and F.line_about_you(c, PED, 37) == nil, "no remarks on clothes")
    assert(F.line_about_you(c, PED, 46) == nil, "no clothing insults from passers-by")
    assert(F.line_about_you(c, VK, 47) == 38 and F.line_about_you(c, VK, 45) == 37, "your gang should praise you instead")
    assert(F.line_about_you(c, VK, 40) == nil and F.line_about_you(c, VK, 42) == 42, "no death insults; gang signs stay")
    assert(F.line_about_you(c, LCM, 47) == 47, "a rival gang still taunts")
    assert(F.line_about_you(c, P, 37) == 37, "your own lines are left alone")
    local played
    local h = make_ctx(); h.regs[3], h.regs[4] = VK, 46; h.call_original = function() played = h.regs[4] end
    hooks[G.PLAY_LINE](h); assert(played == 37, "the praise line should be picked")
    played = nil; h = make_ctx(); h.regs[3], h.regs[4] = PED, 38; h.call_original = function() played = true end
    hooks[G.PLAY_LINE](h); assert(not played, "a clothing remark must not play")
    played = nil; h = make_ctx(); h.regs[3], h.regs[4] = PED, 38; h.call_original = function() played = true end
    hooks[G.SAY_LINE](h); assert(not played, "a clothing remark must not be said")
    write_u32(P + G.P.NOTORIETY + 24, 3); write_f32(P + G.P.NOTORIETY + 36, 3.4); write_u32(P + G.P.NOTORIETY, 2)
    F.forgive_own_gang(make_ctx(), P)
    assert(read_u32(P + G.P.NOTORIETY + 24) == 0 and read_f32(P + G.P.NOTORIETY + 36) == 0, "no notoriety with your own gang")
    assert(read_u32(P + G.P.NOTORIETY) == 2, "other gangs' notoriety stays")
    write_u32(P + G.P.NOTORIETY, 0)
    F.model.name, F.model.def = saved_name, saved_def; write_u32(P + 228, saved_pdef); write_u32(G.WORN_COUNT, saved_worn); write_u32(P + 232, saved_team)
  end
  write_u32(P + 232, 13); write_u32(P + 228, DEFL)
  -- Off: your own team again.
  F.items.saints_enemies.v = false; update(2)
  assert(read_u32(P + 232) == 1, "your own team should come back")
  write_u32(P + 228, own_def)
  FAKE[G.TEAM_LOOKUP], FAKE[G.NOTORIETY_SET] = old_team, old_set

  -- Their lines: Off holds every line but screams.
  local DEFD = 0x5AB00000
  F.model.name, F.model.def = "TS_B_M_Dex-01", DEFD; write_u32(P + 228, DEFD)
  F.items.line_rate.v = 1
  local said = false
  local lc = make_ctx(); lc.regs[3], lc.regs[4] = P, 2; lc.call_original = function() said = true end
  hooks[G.SAY_LINE](lc)
  assert(not said and lc.regs[3] == 0, "Off should stop the reload line")
  lc = make_ctx(); lc.regs[3], lc.regs[4] = P, 72; lc.call_original = function() said = true end
  hooks[G.SAY_LINE](lc)
  assert(said, "pain screams always play")
  F.items.line_rate.v = 3
  F.model.name, F.model.def = nil, nil; write_u32(P + 228, own_def)

  -- The HUD's follower list: every follower without a head picture is covered.
  local H = 0x58A00000; write_u32(H + G.PERSONA, 0); write_u32(H + G.HUD_HEAD, MASKV)
  write_u32(H + 68, 0x000700AA); write_u32(H + 72, 1); write_u32(H + 228, 0x5AC00000)
  write_u32(G.OBJECTS + 12 + 0xAA * 16, H)
  write_u32(G.FOLLOWER_COUNT, 1); write_u32(G.FOLLOWER_SLOTS + 188, 0x000700AA)
  F.fix_guard_heads(make_ctx())
  assert(read_u32(H + G.HUD_HEAD) == 0x502, "a recruited follower should get a No Render head")
  write_u32(G.FOLLOWER_COUNT, 0)
  print("Music, Saints enemies, notoriety meter, line rate and follower heads OK")
end

-- Help text: whole sentences, at most 90 characters a line and 3 lines;
-- Kill Yourself, Kill Everyone (your homies spared), teleports to stores, No Clip,
-- and the swapped model kept loaded through a cutscene.
do
  local hits = {}
  local old = FAKE[G.TAKE_DAMAGE]
  FAKE[G.TAKE_DAMAGE] = function(ctx) hits[#hits + 1] = { ctx.regs[3], ctx.regs[4], ctx.fregs[1] } end
  print(F.kill_self(make_ctx(), P))
  assert(hits[1] and hits[1][1] == P and hits[1][3] == -1.0, "Kill Yourself: the game's kill damage on you")
  write_f32(P + G.P.HEALTH, 1000)
  hits = {}
  local H1, H2 = 0x5A100000, 0x5A200000
  for _, h in ipairs({ H1, H2 }) do write_u32(h + 72, 1); write_f32(h + G.P.HEALTH, 100) end
  write_u32(H1 + 68, 0x00090001); write_u32(H2 + 68, 0x00090002)
  local old_head = read_u32(G.HUMAN_LIST)
  write_u32(G.HUMAN_LIST, H1); write_u32(H1 + G.HUMAN_NEXT, H2); write_u32(H2 + G.HUMAN_NEXT, H1)
  local old_count = read_u32(G.FOLLOWER_COUNT)
  write_u32(G.FOLLOWER_COUNT, 1); write_u32(G.FOLLOWER_SLOTS + 188, 0x00090002)
  print(F.kill_everyone(make_ctx(), P))
  assert(#hits == 1 and hits[1][1] == H1 and hits[1][2] == 0 and hits[1][3] == -1.0, "Kill Everyone: not your homie, and no attacker (no notoriety)")
  for _,mode in ipairs({'burn','explode'}) do
    F.kill_everyone(make_ctx(),P,mode)
    assert(F.crowd_fx.mode==mode and #F.crowd_fx.targets==1 and F.crowd_fx.targets[1]==0x90001,mode)
    F.crowd_fx=nil
  end
  -- a story character (SP_ persona) is spared
  local name = 0x5A300000; for i, c in ipairs({ ("SP_JULIUS"):byte(1, -1) }) do write_u8(name + i - 1, c) end; write_u8(name + 9, 0)
  write_u32(H1 + G.PERSONA_NOW, name); write_f32(H1 + G.P.HEALTH, 100); hits = {}
  F.kill_everyone(make_ctx(), P); assert(#hits == 0, "Kill Everyone: story characters spared")
  write_u32(H1 + G.PERSONA_NOW, 0)
  write_u32(G.HUMAN_LIST, old_head); write_u32(G.FOLLOWER_COUNT, old_count)
  FAKE[G.TAKE_DAMAGE] = old
  -- Teleport: the script teleport to the navpoint outside a store.
  print(F.teleport_nav(make_ctx(), P, "shops_sr_city_$down_gun_out", "Downtown Gun"))
  assert(scripts[#scripts]:find('teleport("#PLAYER#", "shops_sr_city_$down_gun_out")', 1, true), "store teleport")
  -- No Clip: the left stick flies you the way the camera faces.
  local FREECAM = require("freecam")
  local tp = {}
  local old_tp = FAKE[0x8243E6F8]
  FAKE[0x8243E6F8] = function(ctx) tp[#tp + 1] = { read_f32(ctx.regs[4]), read_f32(ctx.regs[4] + 4), read_f32(ctx.regs[4] + 8) } end
  write_f32(G.CAMERA + 80, 1); write_f32(G.CAMERA + 88, 0); write_f32(G.CAMERA + 104, 0); write_f32(G.CAMERA + 112, 1)
  F.items.noclip.v = true
  local clock, real = 50, os.clock
  os.clock = function() return clock end
  FREECAM.pad.ly = 32767
  F.update_noclip(make_ctx(), P); clock = clock + 0.05; F.update_noclip(make_ctx(), P)
  FREECAM.pad.ly = 0
  os.clock = real
  F.items.noclip.v = false; F.update_noclip(make_ctx(), P)
  assert(#tp == 2 and tp[2][3] > tp[1][3] + 0.3, "No Clip should fly you forward")
  FAKE[0x8243E6F8] = old_tp
  -- Cutscene: giving back every reference to the model you wear gives back one.
  local M = F.model
  M.name, M.ref = "SP_Aisha", 0x0B000123
  local rc = make_ctx(); rc.regs[4], rc.regs[7] = 0x0B000123, 1
  local seen_all
  rc.call_original = function() seen_all = rc.regs[7] end
  hooks[G.STREAM_RELEASE](rc)
  assert(seen_all == 0, "a release of every reference to your model should give back one")
  -- ... and a reference the game gives back is taken again; ours aren't.
  local taken_again = 0
  local old_ref = FAKE[G.STREAM_REF]
  FAKE[G.STREAM_REF] = function(ctx) if ctx.regs[4] == 0x0B000123 then taken_again = taken_again + 1 end end
  M.extra_refs = 0
  rc = make_ctx(); rc.regs[4], rc.regs[7] = 0x0B000123, 0
  hooks[G.STREAM_RELEASE](rc)
  assert(taken_again == 1 and M.extra_refs == 1, "a reference given back by the game is taken again")
  F.own_release = true; hooks[G.STREAM_RELEASE](rc); F.own_release = nil
  assert(taken_again == 1, "the menu's own releases aren't undone")
  FAKE[G.STREAM_REF] = old_ref
  M.name, M.ref, M.extra_refs = nil, nil, 0
  -- Unlock all music: every store song yours (state 2), as the game's own unlock-all.
  local GEN, SONGS = 0x5B000000, 0x5B001000
  local old_g, old_c = read_u32(G.MUSIC_GENRES), read_u32(G.MUSIC_GENRE_COUNT)
  write_u32(G.MUSIC_GENRES, GEN); write_u32(G.MUSIC_GENRE_COUNT, 1)
  write_u32(GEN + 4, SONGS); write_u32(GEN + 8, 3)
  for k = 0, 2 do write_u32(SONGS + k * 44 + 24, k) end
  print(F.unlock_music(make_ctx()))
  for k = 0, 2 do assert(read_u32(SONGS + k * 44 + 24) == 2, "song " .. k .. " should be yours") end
  write_u32(G.MUSIC_GENRES, old_g); write_u32(G.MUSIC_GENRE_COUNT, old_c)
  -- Unlock all collectibles: 60 CDs, the statistic, the six bonus songs.
  local unlocked, added = 0, nil
  local old_u, old_s = FAKE[G.UNLOCK], FAKE[G.STAT_ADD]
  FAKE[G.UNLOCK] = function() unlocked = unlocked + 1 end
  FAKE[G.STAT_ADD] = function(ctx) if ctx.regs[3] == G.STAT_CDS then added = read_u32(ctx.regs[4]) end end
  write_u32(P + G.P_CDS, 12)
  print(F.unlock_collectibles(make_ctx(), P))
  assert(read_u32(P + G.P_CDS) == 60 and unlocked == 6 and added == 48, "all CDs, 6 songs, the statistic up by 48")
  assert(F.unlock_collectibles(make_ctx(), P):find("already"), "nothing twice")
  FAKE[G.UNLOCK], FAKE[G.STAT_ADD] = old_u, old_s
  write_u32(P + G.P_CDS, 0)
  -- Render modes: the flags written, and put back as they were.
  write_u8(0x827D6B04, 1); write_u8(0x8370D725, 0); write_u32(0x827D7838, 0xFFFFFFFF)
  F.set_render_mode(make_ctx(), 2)
  assert(read_u8(0x827D6B04) == 0, "no sky")
  F.set_render_mode(make_ctx(), 3)
  assert(read_u8(0x827D6B04) == 1 and read_u8(0x8370D725) == 1 and read_u32(0x827D7838) == 0, "sky back, no textures on")
  F.set_render_mode(make_ctx(), 1)
  assert(read_u8(0x8370D725) == 0 and read_u32(0x827D7838) == 0xFFFFFFFF, "textures back as they were")
  print("Kill Yourself, Kill Everyone, teleports, No Clip and the cutscene model guard OK")
  print("Unlock all music, unlock all collectibles and render modes OK")
  -- Movement rows: in Customize as your Playa, in Models as someone else.
  do
    local MENU = require("menu")
    local function tab_of(name) for i, c in ipairs(F.categories) do if c.name == name then return i end end end
    local function has(tab, id) for _, it in ipairs(MENU.rows(tab_of(tab))) do if it.id == id then return true end end return false end
    F.model.name = nil
    assert(has("Customize", "style_movement") and not has("Models", "move_style") and not has("Player", "move_style"),
      "as your Playa: a Movement page in Customize")
    local mp = F.items.style_movement.open()
    local want = { "move_part_stance", "move_part_walk", "move_part_run", "move_part_sprint", "move_part_melee_run", "move_part_combat", "move_part_melee_combat" }
    assert(mp.title == "Movement" and #mp.rows == 7, "the Movement page: seven parts")
    for k, id in ipairs(want) do assert(mp.rows[k].id == id, "part " .. k .. ": " .. tostring(mp.rows[k].id)) end
    assert(mp.rows[1].items[1][2] == "Default" and #mp.rows[2].items > 10, "Default first, every walk")
    F.model.name = "TS_B_M_Dex-01"
    assert(has("Models", "move_part_walk") and not has("Customize", "style_movement"), "as someone else: movement in Models")
    F.model.name = nil
    -- The preview: walking on the spot with the style shown; moving off keeps
    -- the one the row shows (and saves it).
    local it = F.items.move_part_walk
    local had, had_v = F.move.parts.walk, it.v
    local real_save, saved = F.save_movement, 0
    F.save_movement = function() saved = saved + 1 end
    it.v = math.min(3, #it.items)
    F.preview_move(make_ctx(), P, it)
    assert(F.move.parts.walk == it.items[it.v][1] and F.move_preview, "the walk shown is tried")
    F.end_preview_move(make_ctx(), P)
    assert(F.move.parts.walk == it.items[it.v][1] and F.move_preview == nil and saved == 1, "moving off keeps the walk shown")
    F.save_movement = real_save
    F.move.parts.walk, it.v = had, had_v
    F.apply_movement(make_ctx(), P)
    -- Combat preview: every kit through the game's own actions (the override
    -- answers them from the kit under the cursor), one every 1.1 s; steps the
    -- kit lacks are skipped; its files only when an action won't play.
    local own_owner = read_u32(P + 568)
    if own_owner == 0 then write_u32(P + 568, P + 0x1000) end
    write_u32(read_u32(P + 568) + 3592, 0x5F000000)       -- (the body's animation player)
    write_u32(read_u32(P + 568) + G.OWNER_GROUP, 0)
    local cb = F.items.move_part_combat
    cb.v = 2
    local real_clock, now = os.clock, 100
    os.clock = function() return now end
    local real_play, real_has = F.play_action, F.kit_has
    local acted = {}
    F.play_action = function(c, h, name) acted[#acted + 1] = name; return true end
    F.kit_has = function(c, name) return name ~= "punch move l" end
    write_u32(P + G.ANIM_STATE, 103)                     -- (left running on the spot by the row before)
    F.preview_move(make_ctx(), P, cb)
    assert(read_u32(P + G.ANIM_STATE) ~= 103, "standing still to show the moves")
    now = now + 0.5; F.preview_move(make_ctx(), P, cb)
    assert(#acted == 1, "nothing more before 1.1 s: " .. #acted)
    for _ = 1, 3 do now = now + 1.1; F.preview_move(make_ctx(), P, cb) end
    assert(table.concat(acted, ",") == "punch L 1,punch R 1,punch move r,punch L 1",
      "the kit's moves in turn, one it lacks skipped: " .. table.concat(acted, ","))
    -- An action that won't play: the kit's animation file instead.
    local played_before = #PLAYED_FILES
    F.play_action = function() return false end
    now = now + 1.1; F.preview_move(make_ctx(), P, cb)
    assert(#PLAYED_FILES == played_before + 1, "the kit's file when the action won't play")
    F.play_action, F.kit_has = real_play, real_has
    F.end_preview_move(make_ctx(), P)
    assert(read_u32(P + 4040) ~= 3, "free to move after the combat preview")
    os.clock = real_clock    -- Melee previews: your own melee weapon, else one you carry, else a bat;
    -- nothing is taken away after.
    local mr = F.items.move_part_melee_run
    local before = #scripts
    write_u32(read_u32(P + 568) + G.OWNER_GROUP, 0)
    F.preview_move(make_ctx(), P, mr)
    local s = scripts[#scripts] or ""
    assert(#scripts > before and s:find("inv_have_item", 1, true) and s:find('inv_item_add("baseball_bat"', 1, true) and s:find("inv_item_equip(w", 1, true),
      "empty-handed: a melee weapon you carry, else a bat: " .. s)
    before = #scripts
    F.end_preview_move(make_ctx(), P)
    for k = before + 1, #scripts do assert(not scripts[k]:find("inv_item_remove", 1, true), "the weapon isn't taken away") end
    -- (a weapon family: group 1 under Default, 2 under it with four groups of its own)
    local GS = G.ANIM_GROUP_SIZE
    local had_up = {}
    for i = 0, 21 do had_up[i] = read_u32(G.ANIM_GROUPS + i * GS) end
    write_u32(G.ANIM_GROUPS + 1 * GS, G.ANIM_GROUPS)
    write_u32(G.ANIM_GROUPS + 2 * GS, G.ANIM_GROUPS + 1 * GS)
    for i = 3, 6 do write_u32(G.ANIM_GROUPS + i * GS, G.ANIM_GROUPS + 2 * GS) end
    local had_melee = F.move.melee
    write_u32(read_u32(P + 568) + G.OWNER_GROUP, 4)
    before = #scripts
    F.preview_move(make_ctx(), P, mr)
    for k = before + 1, #scripts do assert(not scripts[k]:find("inv_item_equip", 1, true), "a melee weapon in hand is used as it is") end
    F.end_preview_move(make_ctx(), P)
    F.move.melee = had_melee
    for i = 0, 21 do write_u32(G.ANIM_GROUPS + i * GS, had_up[i]) end
    write_u32(read_u32(P + 568) + G.OWNER_GROUP, 0)
    write_u32(P + 568, own_owner)
  end
  -- Voice Lines, death scream, Remove Clothing, Facial Expressions.
  do
    local REC = 0x5E100000
    local was_persona = read_u32(P + G.PERSONA_NOW)
    write_u32(P + G.PERSONA_NOW, REC)
    for k = 0, 220 do write_u32(REC + (k + 9) * 4, 0) end
    write_u32(REC + (70 + 9) * 4, 1234)
    local vl = F.page_voice_lines(make_ctx(), P)
    local voice_kind
    for _, r in ipairs(vl.rows) do if r.label:find("^Voice") then voice_kind = r end end
    assert(#vl.rows == 1, "only kinds this voice has lines for: " .. #vl.rows)
    local rows = voice_kind.open().rows
    local scream = rows[1]
    assert(#rows == 1 and scream.label == "Death scream", "only the lines this voice has")
    write_u32(REC + (70 + 9) * 4, 0)
    local REC2 = 0x5E200000
    for k = 0, 220 do write_u32(REC2 + (k + 9) * 4, 0x77) end      -- (another "none" value)
    write_u32(P + G.PERSONA_NOW, REC2)
    assert(type(F.page_voice_lines(make_ctx(), P)) == "string", "a voice with no lines: nothing to list")
    write_u32(P + G.PERSONA_NOW, REC)
    write_u32(REC + (70 + 9) * 4, 1234)
    local before = #scripts
    scream.run(make_ctx(), P)
    assert(#scripts > before and scripts[#scripts]:find('audio_play_persona_line("#PLAYER#", "voice - death scream")', 1, true), "a line it has plays")
    -- Dying with a voice chosen: the death scream, once, unless the game screamed already.
    local Vo = F.voice
    local want, hp = Vo.want, read_f32(P + G.P.HEALTH)
    Vo.want, F.tick = "WM_3SS2", 1001
    write_f32(P + G.P.HEALTH, 100); F.update_voice(make_ctx(), P, false)
    write_f32(P + G.P.HEALTH, 0); F.update_voice(make_ctx(), P, false)
    before = #scripts
    for _ = 1, 12 do F.tick = F.tick + 1; F.update_voice(make_ctx(), P, false) end
    local screams = 0
    for k = before + 1, #scripts do if scripts[k]:find("death scream", 1, true) then screams = screams + 1 end end
    assert(screams == 1, "one death scream: " .. screams)
    write_f32(P + G.P.HEALTH, 100); F.update_voice(make_ctx(), P, false)
    write_f32(P + G.P.HEALTH, 0); F.update_voice(make_ctx(), P, false)
    Vo.screamed_at = F.tick
    before = #scripts
    for _ = 1, 12 do F.tick = F.tick + 1; F.update_voice(make_ctx(), P, false) end
    for k = before + 1, #scripts do assert(not scripts[k]:find("death scream", 1, true), "the game screamed: not twice") end
    Vo.want = want
    write_f32(P + G.P.HEALTH, hp)
    write_u32(P + G.PERSONA_NOW, was_persona)
    -- Low health sound echo: the warning played again twice, softer each time.
    do
      local SUBMIT, REQ = 0x821FE3E8, 0x5E300000
      local subs = {}
      local real_sub = FAKE[SUBMIT]
      FAKE[SUBMIT] = function(ctx) subs[#subs + 1] = { id = read_u32(ctx.regs[4] + 4), vol = read_f32(ctx.regs[4] + 20) } end
      write_u32(0x827ACCF4, 77)
      write_u32(REQ + 4, 77); write_f32(REQ + 20, 1.0)
      local clock, real = 500, os.clock
      os.clock = function() return clock end
      F.items.low_health_echo.v = true
      local rq = make_ctx(); rq.regs[4] = REQ
      hooks[SUBMIT](rq)
      write_u32(0x838F8428, 1000)
      local function run_for(secs) local stop = clock + secs; while clock < stop do clock = clock + 0.02; F.update_echo(make_ctx()) end end
      local function echo_after()   -- (seconds from the warning to its echo)
        local start, n = clock, #subs
        while #subs == n and clock - start < 3 do clock = clock + 0.01; F.update_echo(make_ctx()) end
        return clock - start
      end
      local t1 = echo_after()
      assert(#subs == 1 and subs[1].id == 77 and subs[1].vol < 0.5 and t1 > 1.25 and t1 < 1.4, "one softer echo as the warning ends: " .. t1)
      -- Warnings faster (low health), then slower (recovering): the echo is
      -- always as the warning ends, never early or late.
      for _, gap in ipairs({ 1.82, 1.82, 2.32, 2.32, 2.32 }) do
        run_for(gap - 1.33)
        hooks[SUBMIT](rq)
        local te = echo_after()
        assert(math.abs(te - 1.32) < 0.03, "echo as the warning ends, beat " .. gap .. ": " .. te)
      end
      assert(#subs == 6, "one echo per warning: " .. #subs)
      write_u32(REQ + 4, 78); hooks[SUBMIT](rq); run_for(2)
      assert(#subs == 6, "other sounds get no echo")
      F.items.low_health_echo.v = false
      write_u32(REQ + 4, 77); hooks[SUBMIT](rq); run_for(2)
      assert(#subs == 6, "off: no echo")
      F.items.low_health_echo.v = true
      os.clock = real
      FAKE[SUBMIT] = real_sub
      write_u32(0x827ACCF4, 0xFFFFFFFF)
    end
    -- Lin: a voice of her own choosing - Default, then every Caucasian and Asian woman's gang voice.
    do
      local M = F.model
      local was_name, was_def = M.name, M.def
      assert(F.items.model_voice.hidden(), "no Voice row in Models as your Playa")
      local DEF = 0x5E400000
      write_u32(DEF + G.D.PERSONA_COUNT, 1); write_u32(DEF + G.D.PERSONAS, 0x5E410000)
      M.name, M.def = "TS_A_F_Lin", DEF
      assert(not F.items.model_voice.hidden(), "Voice row as Lin")
      local pg = F.page_model_voice(make_ctx(), P)
      assert(pg.prompts[1].pad == "X" and pg.rows[1].label == "Default" and #pg.rows == 19, "Default and 18 voices, Play Sample prompt: " .. #pg.rows)
      for k = 2, #pg.rows do assert(pg.rows[k].label:find("^Caucasian Female") or pg.rows[k].label:find("^Asian Female"), pg.rows[k].label) end
      local before = #scripts
      pg.rows[2].run(make_ctx(), P)
      assert(#scripts > before and scripts[#scripts]:find("human_set_persona", 1, true) and F.model_voice.TS_A_F_Lin, "a voice kept for Lin")
      -- Her lines in that voice aren't held to the Character dialogue rate.
      local def_was = read_u32(P + G.HUMAN_DEF)
      write_u32(P + G.HUMAN_DEF, DEF)
      local rate_was = F.items.line_rate and F.items.line_rate.v
      if F.items.line_rate then F.items.line_rate.v = 1 end   -- (the strictest)
      local said = 0
      for _ = 1, 5 do
        local sc = make_ctx(); sc.regs[3], sc.regs[4] = P, 1
        sc.call_original = function() said = said + 1 end
        hooks[G.SAY_LINE](sc)
      end
      assert(said == 5, "every line in her chosen voice is said: " .. said)
      local kept = F.model_voice.TS_A_F_Lin
      F.model_voice.TS_A_F_Lin = nil
      said = 0
      for _ = 1, 5 do
        local sc = make_ctx(); sc.regs[3], sc.regs[4] = P, 1
        sc.call_original = function() said = said + 1 end
        hooks[G.SAY_LINE](sc)
      end
      assert(said < 5, "her own lines still follow Character dialogue")
      F.model_voice.TS_A_F_Lin = kept
      if F.items.line_rate then F.items.line_rate.v = rate_was end
      write_u32(P + G.HUMAN_DEF, def_was)
      pg.rows[1].run(make_ctx(), P)
      assert(F.model_voice.TS_A_F_Lin == nil and read_u32(P + G.PERSONA_NOW) == 0x5E410000, "Default: her own voice back")
      M.name, M.def = "SP_Aisha", DEF
      assert(type(F.page_model_voice(make_ctx(), P)) == "string", "only models that can take a voice")
      M.name, M.def = was_name, was_def
      os.remove(wml.mod_folder .. "/model_voice.txt")
    end
    -- Music: the next song when the player doesn't move on, and the volume.
    do
      local NEXT, SETVOL, XMPVOL = 0x82217118, 0x82102BF8, 0x826599F0
      local nexts, vols = 0, {}
      local real_next, real_vol = FAKE[NEXT], FAKE[SETVOL]
      FAKE[NEXT] = function(ctx) nexts = nexts + 1; assert(ctx.regs[4] == 0, "as a song's end, not a skip") end
      FAKE[SETVOL] = function(ctx) vols[#vols + 1] = ctx.fregs[1] end
      local clock, real = 900, os.clock
      os.clock = function() return clock end
      write_f32(0x827D94A8, 0.8)
      F.music = { song = "test.mp3", length = 10, played = 0, last = clock, volume_at = clock + 1 }
      write_u32(0x827E69D4, 1)                     -- (the MP3 player playing)
      for _ = 1, 30 do clock = clock + 0.1; F.update_music(make_ctx()) end   -- 3 s
      assert(#vols == 1 and math.abs(vols[1] - 0.8) < 1e-6, "the volume sent again a second in")
      write_u32(0x827E69D4, 2)                     -- (paused: the time doesn't count)
      for _ = 1, 200 do clock = clock + 0.1; F.update_music(make_ctx()) end
      assert(nexts == 0, "no next song while paused")
      write_u32(0x827E69D4, 1)
      for _ = 1, 85 do clock = clock + 0.1; F.update_music(make_ctx()) end   -- 11.5 s played
      assert(nexts == 0, "not before the song is over (and 2 s more)")
      for _ = 1, 20 do clock = clock + 0.1; F.update_music(make_ctx()) end
      assert(nexts == 1, "the next song once it's over: " .. nexts)
      for _ = 1, 50 do clock = clock + 0.1; F.update_music(make_ctx()) end
      assert(nexts == 1, "only once per song")
      -- Volume exactly 1 (the slider at the top) goes as 0.999, which the player applies.
      local vc = make_ctx(); vc.fregs[1] = 1.0; vc.call_original = function() end
      hooks[XMPVOL](vc)
      assert(vc.fregs[1] < 1 and vc.fregs[1] > 0.99, "1 sent as 0.999")
      vc.fregs[1] = 0.5; hooks[XMPVOL](vc)
      assert(vc.fregs[1] == 0.5, "other volumes as they are")
      os.clock = real
      F.music = nil
      write_u32(0x827E69D4, 0)
      FAKE[NEXT], FAKE[SETVOL] = real_next, real_vol
      -- HUD Options (Settings > UI+): the screen effects and the echo, under Extra Visuals.
      local ui = {}
      for _, it in ipairs(F.items.sr22_hud_settings.open(make_ctx(), P).rows) do if it.id then ui[it.id] = true end end
      assert(ui.low_health_fx and ui.low_sprint_fx and ui.low_health_echo, "HUD Options has the screen effects and the echo")
    end
    -- Reload Character: the model change's rebuild on the model you have now.
    do
      local was_job = F.model_job
      F.model_job = nil
      local msg = F.reload_character(make_ctx(), P)
      assert(F.model_job and F.model_job.reload and F.model_job.phase == "start", "reload queued: " .. tostring(msg))
      F.model_job = was_job
      -- A borrowed emote set left behind with no emote playing is given back.
      local inst = read_u32(P + G.ANIM_OWNER)
      if G.pointer_ok(inst) then
        local set_was = read_u32(inst + G.OWNER_SET)
        F.emote_set = { inst = inst, was = set_was }
        F.posing, F.looping, F.repeating, F.release_at = nil, nil, nil, nil
        F.update_movement(make_ctx(), P)
        assert(F.emote_set == nil, "the stale emote set given back")
      end
    end
    -- Facial Expressions: hovering shows one, A keeps it, B puts the kept one back.
    local ex = F.page_expressions(make_ctx(), P)
 do local actions={};local headers=0;for _,r in ipairs(ex.rows) do if r.kind=="header" then headers=headers+1 else actions[#actions+1]=r end end;assert(headers==3,"three expression groups");ex.rows=actions end
    assert(#ex.rows == 33 and ex.rows[1].id == "face_react" and ex.rows[2].label == "None" and ex.rows[9].face_expression=='Juiced_angry', "Reactive Expressions, None, six emotions and 25 imported expressions (no Blank: None does that)")
    local joy
    for _, r in ipairs(ex.rows) do if r.label == "Joy" then joy = r end end
    local facial=require('facial_expressions')
    local old_emotions,old_find=read_u32(facial.ADDR.count),FAKE[facial.ADDR.lookup]
    local old_face,old_mouth=read_u32(facial.ADDR.table+4),read_u32(facial.ADDR.table+12)
    write_u32(facial.ADDR.count,1);write_u32(facial.ADDR.table+4,123);write_u32(facial.ADDR.table+12,456)
    FAKE[facial.ADDR.lookup]=function(c) c.regs[3]=0 end
    joy.run(make_ctx(), P)
    assert(F.expression == "Joy" and facial.selected=='Joy', "Joy reaches the native render selection")
    ex.rows[2].run(make_ctx(), P)
    assert(F.expression == nil and facial.selected==nil, "None clears the render selection")
    write_u32(facial.ADDR.count,old_emotions);write_u32(facial.ADDR.table+4,old_face);write_u32(facial.ADDR.table+12,old_mouth)
    FAKE[facial.ADDR.lookup]=old_find;facial.cache={}
    os.remove(wml.mod_folder .. "/expression.txt")
    -- Remove Clothing asks first.
    local style_page
    for _, c in ipairs(F.categories) do if c.name == "Customize" then for _, it in ipairs(c.items) do if it.id == "style_style" then style_page = it end end end end
    local srows = style_page.open(make_ctx(), P).rows
    assert(srows[1].label == "Saved Outfits" and srows[2].label == "Remove Clothing", "Remove Clothing right below Saved Outfits")
    local rc = srows[2].open()
    assert(rc.rows[1].label == "Yes" and rc.rows[2].label == "No", "Remove Clothing asks first")
    local msg = rc.rows[1].run(make_ctx(), P)
    assert(type(msg) == "string" and (msg == "Clothing removed" or msg == "Nothing to take off"), "Remove Clothing runs: " .. tostring(msg))
    assert(rc.close_after == 1, "and the question closes")
  end
  -- Screen effects: low health draws the red vignette; off draws nothing.
  do
    local UI = require("gameui")
    local hmax = read_u32(P + G.P.HEALTH_MAX)
    write_u32(P + G.P.HEALTH_MAX, 1000); write_f32(P + G.P.HEALTH, 100)
    if require("menu").is_open() then press("F5") end
    F.items.low_health_fx.v = true
    local clock, real = 200, os.clock
    os.clock = function() return clock end
    F.fx.health, F.fx.clock = 0, nil
    F.update_effects(P)
    for _ = 1, 10 do clock = clock + 0.05; F.update_effects(P) end
    local early = F.fx.health
    assert(early > 0 and early < 0.6 and UI.overlay_under and UI.overlay_under[1].colours[1][1] == 120, "eases in from the corners: " .. early)
    assert(UI.overlay_under[1].x == 0 and UI.overlay_under[1].y == 0 and UI.overlay_under[1].colours[1][4] > UI.overlay_under[1].colours[4][4], "darkest in the corner, softer inwards")
    for _, op in ipairs(UI.overlay_under) do
      assert(not (op.x > 400 and op.x < 800 and op.y > 200 and op.y < 450), "nothing in the middle of the screen")
    end
    for _ = 1, 60 do clock = clock + 0.05; F.update_effects(P) end
    assert(F.fx.health > early, "deeper as it goes on")
    -- under Bullet Time's vignette: only a hint of it with a full bar, more as the bar drains
    do
      local BT = require("bullet_time")
      local function corner() F.update_effects(P); return UI.overlay_under[1].colours[1][4] end
      local plain = corner()
      local s0, m0 = BT.fx.s, BT.fx.mv
      BT.fx.s, BT.fx.mv = 1, 1; local full = corner()
      BT.fx.mv = .1; local low = corner()
      BT.fx.s, BT.fx.mv = s0, m0
      assert(full < plain * .4 and low > full * 2 and low <= plain, "softer under Bullet Time, back as it runs out: " .. plain .. " " .. full .. " " .. low)
    end
    F.items.low_health_fx.v = false
    clock = clock + 0.05; F.update_effects(P)
    assert(F.fx.health > 0 and F.fx.health < 1, "eases out, not off at once")
    for _ = 1, 80 do clock = clock + 0.05; F.update_effects(P) end
    assert(UI.overlay_under == nil and F.fx.health == 0, "gone once eased out")
    -- Low sprint: the HUD's meter; nothing above 40%, darker toward empty, gone as it refills.
    F.items.low_sprint_fx.v = true
    write_f32(P + G.P.HEALTH, 1000); write_u32(P + G.P.HEALTH_MAX, 1000)
    write_f32(G.SPRINT_METER_MAX, 5000)
    F.fx.sprint = 0
    for k = 0, 30 do clock = clock + 0.05; write_f32(G.SPRINT_METER, 5000 - k * 100); F.update_effects(P) end   -- 100% -> 40%
    assert(F.fx.sprint == 0, "nothing above 40%")
    for k = 31, 50 do clock = clock + 0.05; write_f32(G.SPRINT_METER, 5000 - k * 100); F.update_effects(P) end
    for _ = 1, 30 do clock = clock + 0.05; F.update_effects(P) end
    assert(F.fx.sprint > 0.5, "dark when empty: " .. F.fx.sprint)
    for k = 1, 50 do clock = clock + 0.1; write_f32(G.SPRINT_METER, k * 100); F.update_effects(P) end          -- refills
    for _ = 1, 60 do clock = clock + 0.05; F.update_effects(P) end
    assert(F.fx.sprint == 0 and UI.overlay == nil, "gone as it refills")
    os.clock = real
    F.items.low_health_fx.v = true
    write_f32(P + G.P.HEALTH, 1000); write_u32(P + G.P.HEALTH_MAX, hmax)
    F.update_effects(P)
  end
  print("Movement rows, movement preview and screen effects OK")
end

-- Spawn person breaks after its "start a fight." sentence.
do
  local MENU = require("menu")
  for _, cat in ipairs(F.categories) do
    for _, it in ipairs(cat.items) do
      local help = it.help or ""
      if it.kind == "value" then help = help .. "  Default " .. it.fmt(it.default) .. "." end
      local lines = MENU.wrap_help(help)
      if os.getenv("SHOW_HELP") then for _, l in ipairs(lines) do print("HELP " .. it.id .. ": " .. l) end end
      assert(#lines <= 3, it.id .. " help takes " .. #lines .. " lines")
      assert(#it.label <= 31, it.id .. " label runs into its value: " .. it.label)
      for _, l in ipairs(lines) do assert(#l <= 90, it.id .. " help line too long: " .. l) end
    end
  end
  local sp = MENU.wrap_help(F.items.spawn_person.help)
  assert(#sp == 1, "spawn person: one line: " .. table.concat(sp, " | "))
end

-- 1.9.9 regressions: exercise engine side effects that the old fakes omitted.
do
  local c, inst = make_ctx(), read_u32(P + G.ANIM_OWNER)
  F.end_preview_move(c, P); F.release_player(c, P)
  local original_owner = inst
  inst = P + 0x1000
  write_u32(P + G.ANIM_OWNER, inst)
  write_u32(inst + G.OWNER_ANIM_PLAYER, 0x5F000000)
  local real_clock, now = os.clock, 300
  os.clock = function() return now end
  local real_equip, real_script = FAKE[G.PLAYER_EQUIP], FAKE[G.LUA_DOSTRING]
  local weapon = 0x5B000000
  local was_weapon, was_flags = read_u32(P + G.P.EQUIPPED), read_u32(P + 212)
  write_u32(P + G.P.EQUIPPED, weapon)
  write_u32(P + 212, 0x10000000)
  FAKE[G.PLAYER_EQUIP] = function(ctx)
    assert(ctx.regs[3] == P, "player equip target")
    write_u32(P + G.P.EQUIPPED, ctx.regs[4])
    ctx.regs[3] = 1
  end
  -- The real holster wrapper sets bit 0x10; reproducing that catches the bug.
  FAKE[G.LUA_DOSTRING] = function(ctx)
    local code = read_cstr(ctx.regs[4])
    if code == "holster()" then write_u32(P + 212, read_u32(P + 212) | 16) end
    if code == "unholster()" then write_u32(P + 212, read_u32(P + 212) & ~16) end
    if real_script then real_script(ctx) end
  end
  local cb, melee = F.items.move_part_combat, F.items.move_part_melee_combat
  local cv, mv = cb.v, melee.v
  cb.v, melee.v = 2, 2
  local real_play, real_has = F.play_action, F.kit_has
  local acted = 0
  F.play_action = function() acted = acted + 1; return true end
  F.kit_has = function() return true end
  write_u32(P + 756, 0xFFFFFFFF); write_u32(P + 576, 42)
  F.preview_move(c, P, cb)
  assert(acted == 1, "combat starts at once")
  assert(read_u32(P + G.P.EQUIPPED) == 0 and (read_u32(P + 212) & 16) == 0, "fists must not script-lock weapons")
  for _, elapsed in ipairs({ 0.01, 0.2, 0.9, 1.09 }) do
    now = 300 + elapsed; F.tick = F.tick + 1000
    F.preview_move(c, P, cb)
    assert(acted == 1, "preview count before 1.1 seconds: " .. acted)
  end
  now = 301.1; F.preview_move(c, P, cb)
  assert(acted == 2, "preview must advance at 1.1 seconds")
  -- A melee kit waits for the melee weapon in hand, then starts.
  local GS = G.ANIM_GROUP_SIZE
  local had_up = {}
  for i = 0, 21 do had_up[i] = read_u32(G.ANIM_GROUPS + i * GS) end
  write_u32(G.ANIM_GROUPS + 1 * GS, G.ANIM_GROUPS)
  write_u32(G.ANIM_GROUPS + 2 * GS, G.ANIM_GROUPS + 1 * GS)
  for i = 3, 6 do write_u32(G.ANIM_GROUPS + i * GS, G.ANIM_GROUPS + 2 * GS) end
  local minst = read_u32(P + G.ANIM_OWNER)
  write_u32(minst + G.OWNER_GROUP, 0)
  F.preview_move(c, P, melee)
  assert(acted == 2, "no melee kit move with empty hands")
  write_u32(minst + G.OWNER_GROUP, 4)
  now = now + 0.2; F.preview_move(c, P, melee)
  assert(acted == 3, "the melee kit once the weapon is in hand")
  write_u32(minst + G.OWNER_GROUP, 0)
  for i = 0, 21 do write_u32(G.ANIM_GROUPS + i * GS, had_up[i]) end
  F.play_action, F.kit_has = real_play, real_has
  F.end_preview_move(c, P)
  assert(read_u32(P + G.P.EQUIPPED) == weapon, "original weapon must return after switching preview rows")
  assert(read_u32(P + 4040) ~= 3 and (read_u8(P + 3593) & 16) == 0, "preview must release player lock")
  -- Registered but not resident files must be hidden, including empty categories.
  local real_info = FAKE[G.ANIM_FILE_INFO]
  FAKE[G.ANIM_FILE_INFO] = function(ctx)
    write_u32(0x5B100000 + 24, 0); ctx.regs[3] = 0x5B100000
  end
  assert(#F.emote_candidates(c, P, "test", "GML1=registered_only") == 0, "registered is not loaded")
  assert(type(F.page_emotes("actions")(c)) == "string", "empty action categories must be hidden")
  assert(not F.start_anim(c, P, { file = "registered_only", hold = true }), "do not play an unpaged file")
  FAKE[G.ANIM_FILE_INFO] = real_info
  -- Set checks must be fresh for a different set in the same weapon group.
  local real_slot, real_action = FAKE[G.ANIM_SLOT_FOR], FAKE[G.ACTION_PLAY]
  local own_set = read_u32(inst + G.OWNER_SET)
  FAKE[G.ANIM_SLOT_FOR] = function(ctx)
    ctx.regs[3] = ctx.regs[3] == own_set and 5 or 0xFFFFFFFF
  end
  local real_index = FAKE[G.ACTION_INDEX]
  FAKE[G.ACTION_INDEX] = function(ctx) ctx.regs[3] = 12 end   -- (this block's own action names)
  F.forget_actions()
  assert(F.can_act(c, P, "punch L 1"), "own set has action")
  write_u32(inst + G.OWNER_SET, 0x5B200000)
  assert(not F.can_act(c, P, "punch L 1"), "positive result must not leak between sets")
  write_u32(inst + G.OWNER_SET, own_set)
  FAKE[G.ACTION_PLAY] = function(ctx)
    assert(ctx.regs[6] == 1, "action must replace a stopped previous track")
    write_u32(P + 756, ctx.regs[4]); ctx.regs[3] = 1
  end
  F.play_action(c, P, "punch L 1"); F.release_player(c, P)
  assert(read_u32(P + 756) == 0xFFFFFFFF, "action state must be saved before ACTION_PLAY modifies it")
  do -- soft: let go without stopping the move (the Slim Jim's take blends on into the player's stance)
    local stops, real_stop, ap_was = 0, FAKE[G.ANIM_STOP], read_u32(inst + 3592)
    FAKE[G.ANIM_STOP] = function(ctx) stops = stops + 1; ctx.regs[3] = 0 end
    write_u32(inst + 3592, 0x5B300000)
    F.play_action(c, P, "punch L 1"); stops = 0; F.release_player(c, P, true)
    assert(stops == 0 and read_u32(P + 4040) ~= 3, "soft release: controls back, move not stopped")
    F.play_action(c, P, "punch L 1"); stops = 0; F.release_player(c, P)
    assert(stops == 1, "a plain release still stops it")
    write_u32(inst + 3592, ap_was); FAKE[G.ANIM_STOP] = real_stop
  end
  FAKE[G.ACTION_PLAY] = function(ctx) ctx.regs[3] = 0 end
  assert(not F.play_action(c, P, "punch L 1"), "refused action")
  assert(read_u32(P + 4040) ~= 3 and (read_u8(P + 3593) & 16) == 0, "failure must not lock controls")
  FAKE[G.ANIM_SLOT_FOR], FAKE[G.ACTION_PLAY], FAKE[G.ACTION_INDEX] = real_slot, real_action, real_index
  local job = F.model_job
  F.model_job = nil
  write_u32(P + 212, read_u32(P + 212) | 16)
  F.reload_character(c, P)
  assert((read_u32(P + 212) & 16) == 0, "Reload Character must clear the old scripted holster lock")
  F.model_job = job
  FAKE[G.PLAYER_EQUIP], FAKE[G.LUA_DOSTRING] = real_equip, real_script
  cb.v, melee.v = cv, mv
  write_u32(P + G.ANIM_OWNER, original_owner)
  write_u32(P + G.P.EQUIPPED, was_weapon); write_u32(P + 212, was_flags)
  os.clock = real_clock
  print("1.9.9: preview cadence, melee, weapon restoration, residency and control recovery OK")
end
do
  local M = require("menu")
  if M.is_open() then press("F5") end
  local real_clock, now = os.clock, 1000
  os.clock = function() return now end
  local state = 0x49000200
  local function pad(bits)
    write_u16(state + 4, bits)
    local c = make_ctx(); c.regs[3], c.regs[5] = 0, state
    hooks[G.INPUT_GET_STATE](c)
    update(1)
    return read_u16(state + 4)
  end
  pad(0)
  assert((pad(0x20) & 0x20) == 0 and not M.is_open(), "Back must not open map at hold start")
  now = 1000.79; pad(0x20)
  assert(not M.is_open(), "hold threshold")
  now = 1000.81; pad(0x20)
  assert(M.is_open(), "a 0.8-second Back hold opens the menu")
  now = 1005; pad(0x20)
  assert(M.is_open(), "continued hold must not close it again")
  pad(0); now = 1006; pad(0x20); now = 1007; pad(0x20)
  assert(not M.is_open(), "new hold closes menu")
  assert((pad(0) & 0x20) == 0, "long hold release must not leak Back")
  now = 1008; pad(0x20); now = 1008.1
  assert((pad(0) & 0x20) ~= 0 and not M.is_open(), "short Back tap reaches game on release")
  assert((pad(0) & 0x20) == 0, "tap replay lasts one read")
  now = 1009; pad(0x20); M.reset_controller(); now = 1011; pad(0x20)
  assert(not M.is_open(), "disconnect must cancel a partial hold")
  pad(0); now = 1012; pad(0x20); now = 1013; pad(0x20)
  assert(M.is_open(), "release rearms after disconnect")
  pad(0); press("F5")
  os.clock = real_clock
  print("1.9.9: Back/Select hold, one toggle per hold, short tap and disconnect OK")
end

dofile("tools/test_tribal_hud.lua")({ player = P, hooks = hooks, ctx = make_ctx, fake = FAKE })
dofile("tools/test_map_hybrid.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_gta6_hud.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_talk_hud.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_map_gps.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_camera_quick.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_hud_corrections.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_map_polish.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_wheel_render_state.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_e3_hud.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_hud_space.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_bullet_time.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_e3_draw_execution.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_e3_native_boundaries.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_menu_startup_recovery.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_loadout_probe.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})
dofile("tools/test_loadout.lua")({player=P,hooks=hooks,ctx=make_ctx,fake=FAKE})

dofile("tools/test_map_native_headers.lua")
do  -- (needs the converted bodies, which are not in the repository)
  local bodies = io.open("SRTweakMenu/body_gender/gender_00.bin", "rb")
  if bodies then bodies:close(); dofile("tools/test_body_gender.lua")({ player = P, hooks = hooks, ctx = make_ctx, fake = FAKE }) else print("Body type: skipped, no body_gender folder") end
end

dofile("tools/test_menu_ui.lua")({player=P,ctx=make_ctx})

-- Face & Body and Hair undress while you choose; Show / Hide and Randomize are prompts.
do
  local fb = F.items.style_face_body.open(make_ctx(), P)
  local show, random = fb.prompts[1], fb.prompts[2]
  for _, r in ipairs(fb.rows) do assert(r.label ~= "Show Clothing", "no Show Clothing row") end
  assert(show.pad == "Y" and show.key == "C" and require("menu").prompt_label(show) == "SHOW CLOTHING", "Show Clothing: Y / C")
  assert(random.pad == "X" and random.key == "R" and require("menu").prompt_label(random) == "RANDOMIZE", "Randomize: X / R")
  show.run(make_ctx(), P); assert(require("menu").prompt_label(show) == "HIDE CLOTHING", "toggled")
  show.run(make_ctx(), P)
  local real = F.random; F.random = function(a, b) if a then return b end return 0.9 end
  local n = 1; F.set_slider(P, n, 10)
  assert(random.run(make_ctx(), P) == "Randomized." and F.slider_value(P, n) == 100, "randomize moves the sliders")
  F.random = real
  local hair = F.page_hair(make_ctx(), P)
  assert(require("menu").prompt_label(hair.prompts[1]) == "SHOW HEADWEAR", "Hair: Show Headwear prompt")
  hair.back(make_ctx()); fb.back(make_ctx())
  local was = F.body_gender.value
  F.body_gender.value = -20; assert(F.female_body(P), "past a quarter is female")
  F.body_gender.value = -10; assert(not F.female_body(P), "under a quarter is not")
  F.body_gender.value = was
  print("undress: prompts, randomize, female body OK")
end

-- Voice reactions: chances, shuffled rounds, the five-minute rest, and what triggers them.
do
  local R = F.REACT
  local real_random, real_clock, now = R.random, R.clock, 1000
  R.clock = function() return now end
  R.reset()
  local was_on = F.items.line_rate.v; F.items.line_rate.v = 3
  local real_has = R.has_line; R.has_line = function() return true end
  local said = {}
  local function say(l) said[#said + 1] = l end
  R.random = function(a, b) if a then return a end return 0.9 end   -- (above 25%: nothing)
  assert(R.try("hit", say) == nil, "25%: a roll of 0.9 says nothing")
  R.random = function(a, b) if a then return a end return 0.1 end
  local seen = {}
  for _ = 1, 4 do local l = R.try("hit", say); assert(l, "a line each time"); seen[l] = true; now = now + 5 end
  assert(seen["threat - alert (group attack)"] and seen["threat - damage received (melee)"], "all four lines in a round")
  assert(R.try("hit", say) == nil, "resting after a full round")
  now = now + 301
  assert(R.try("hit", say), "talks again after five minutes")
  -- A cop arresting you: always.
  R.reset(); said = {}
  R.heard(0x41000000, R.number["misc - arrest pc"], P, say)
  assert(said[1] == "special - arrested by cop", "arrested by cop")
  -- Grenade warnings only with homies.
  write_u32(P + G.PARTY_COUNT, 0)
  R.heard(0x41000000, R.number["observe - grenade incoming"], P, say)
  assert(#said == 1, "no grenade line alone")
  write_u32(P + G.PARTY_COUNT, 2)
  R.heard(0x41000000, R.number["observe - grenade incoming"], P, say)
  assert(said[2] == "observe - grenade incoming", "grenade line with homies")
  write_u32(P + G.PARTY_COUNT, 0)
  -- The update: first hit, cash, standing still.
  R.reset(); said = {}
  local hp, cash = read_f32(P + G.P.HEALTH), read_u32(P + G.P.CASH)
  R.update(P, say, false)
  R.random = function(a, b) if a then return a end return 0.6 end   -- (0.6: the hit's own kind first; 0.6 * rate 1 > 0.25 would skip, so...)
  R.random = function(a, b) if a then return a end return 0.1 end
  R.hit("vehicle", say)
  assert(said[1] == "threat - alert (group attack)" or said[1] == "threat - damage received (vehicle)", "run over: alert or the vehicle line")
  now = now + 1; R.hit("melee", say)
  assert(#said == 1, "not again within the same fight")
  -- Sprinting into someone: a person near you knocked over while you sprint.
  local real_sprint = R.sprinting; R.sprinting = function() return true end
  local people = { { object = 0x41000000, ragdoll = false } }
  local function near() return people end
  now = now + 30; R.update(P, say, false, near)
  people[1].ragdoll = true; now = now + 0.2; R.update(P, say, false, near)
  assert(said[#said] == "misc - collision with pc", "sprinting into someone")
  -- Attacking is never "running into someone": not while your attack plays, nor for the person you hit.
  local function bumps() local n = 0 for _, l in ipairs(said) do if l == "misc - collision with pc" then n = n + 1 end end return n end
  local n0 = bumps()
  people[1] = { object = 0x41000100, ragdoll = false }; now = now + 30; R.update(P, say, false, near)
  R.note_attack(); people[1].ragdoll = true; now = now + 0.2; R.update(P, say, false, near)
  assert(bumps() == n0, "a tackle or punch that knocks someone down says no bump line")
  people[1] = { object = 0x41000200, ragdoll = false }; now = now + 30; R.update(P, say, false, near)
  R.note_damage(0x41000200); now = now + 2; people[1].ragdoll = true; R.update(P, say, false, near)
  assert(bumps() == n0, "someone you hurt falling over is not a bump")
  R.heard(0x41000200, R.number["misc - collision with pc"], P, say)
  assert(bumps() == n0, "the person you hit saying 'watch it' is not a bump")
  now = now + 30; R.heard(0x41000300, R.number["misc - collision with pc"], P, say)
  assert(bumps() == n0 + 1, "walking into someone you didn't attack still talks")
  R.sprinting = real_sprint
  -- The party smaller with nobody dying: dismissed.
  write_u32(P + G.PARTY_COUNT, 2); now = now + 30; R.update(P, say, false)
  write_u32(P + G.PARTY_COUNT, 0); now = now + 1; R.update(P, say, false)
  assert(said[#said] == "group - dismiss confirm", "dismissing homies")
  write_u32(P + G.P.CASH, cash + 50); now = now + 30; R.update(P, say, false)
  assert(said[#said] == "special - counting cash" or said[#said - 1] == "special - counting cash", "counting cash on a pickup")
  now = now + 91; R.update(P, say, false)
  assert(said[#said] == "misc - timeout" or said[#said] == "misc - walk by ambient", "standing still about 90 s")
  write_f32(P + G.P.HEALTH, hp); write_u32(P + G.P.CASH, cash)
  -- Off: nothing.
  F.items.line_rate.v = 1; R.reset(); said = {}
  R.heard(0x41000000, R.number["misc - arrest pc"], P, say)
  assert(#said == 0, "off says nothing")
  F.items.line_rate.v = was_on; R.has_line = real_has; R.random, R.clock = real_random, real_clock; R.reset()
  print("voice reactions: chance, rounds, rest, arrest, grenade, hit, cash, standing still OK")
end

-- Reactive Expressions: pain, fire, death, powerups and shooting, ranked.
do
  local X = F.FACE
  local real_clock, real_random, now = X.clock, X.random, 500
  X.clock = function() return now end
  X.random = function(a) return a end
  local was = F.face_react_on; F.face_react_on = true; X.reset()
  local real_enabled = X.enabled; X.enabled = function() return F.face_react_on end
  local hp = read_f32(P + G.P.HEALTH)
  X.update(P); write_f32(P + G.P.HEALTH, hp - 10); X.update(P)
  assert(X.face(P) == "Juiced_pain", "hurt: a pained face")
  now = now + 0.4; write_f32(P + G.P.HEALTH, hp - 20); X.update(P); now = now + 0.4
  assert(X.face(P) == "Juiced_pain", "still being hurt: still pained")
  now = now + 0.3; X.update(P); assert(X.face(P) == nil, "pain ends right after the last hit")
  -- Fire: while you burn, gone the moment the flames are out.
  local flags = read_u32(P + 216)
  write_u32(P + 216, flags | G.BURNING); X.update(P)
  assert(X.face(P) == "Juiced_surprised", "on fire: surprised")
  X.trigger("shoot"); assert(X.face(P) == "Juiced_surprised", "a sneer doesn't cut the fire face short")
  now = now + 6; X.update(P); assert(X.face(P) == "Juiced_surprised", "held while still burning")
  write_u32(P + 216, flags & ~G.BURNING); X.update(P); assert(X.face(P) == nil, "fire face ends when the flames do")
  X.said(71); now = now + 0.1; assert(X.face(P) == "Juiced_surprised", "your fire scream starts it")
  now = now + 0.5; assert(X.face(P) == nil, "the scream alone doesn't hold it once you're not burning")
  -- Powerups: while the drinking / smoking animation plays.
  local live = true
  local real_live = X.track_live; X.track_live = function() return live end
  X.action("powerup liquor", 0x1234); assert(X.face(P) == "Juiced_inebriated", "liquor: inebriated")
  now = now + 3; X.update(P, make_ctx()); assert(X.face(P) == "Juiced_inebriated", "held while drinking")
  live = false; X.update(P, make_ctx()); assert(X.face(P) == nil, "stops the moment you stop drinking")
  live = true; X.action("powerup bong", 0x1235); now = now + 16; assert(X.face(P) == nil, "never stalls past the cap")
  X.track_live = real_live
  write_f32(P + G.P.HEALTH, 0); X.update(P)
  assert(X.face(P) == "Juiced_death", "dead: the death face")
  now = now + 60; assert(X.face(P) == "Juiced_death", "held while dead")
  write_f32(P + G.P.HEALTH, hp); assert(X.face(P) == nil, "gone when you're back")
  F.face_react_on = false; X.reset(); X.trigger("pain"); assert(X.face(P) == nil, "off: nothing")
  F.face_react_on = was; X.enabled = real_enabled; X.clock, X.random = real_clock, real_random; X.reset()
  print("reactive expressions: pain, fire, ranking, powerups, death OK")
end

-- Talking (talk_face.lua): mouth shapes while your line plays, then closed again.
do
  local K = require("talk_face")
  local real_clock, real_random, now = K.clock, K.random, 100
  K.clock = function() return now end
  K.random = function(a) return a or 0.5 end
  local bank = { id = 210, native = {} }
  for i, h in ipairs(K.SHAPES) do bank.native[h] = 41 + i end
  K.stop(); assert(not K.active() and K.commands(bank) == nil, "quiet: no mouth commands")
  K.start(1.0); K.update(); now = now + 0.06; K.update()
  local c = K.commands(bank)
  assert(K.active() and c and #c >= 1 and c[1].id == 210 and c[1].target >= 42 and c[1].weight > 0, "talking: a speech shape on the private library")
  for _ = 1, 30 do now = now + 0.05; K.update() end
  assert(not K.active() and K.commands(bank) == nil, "mouth closes after the line")
  local JR = require("juiced_runtime"); local real_owns = JR.owns
  JR.owns = function() return true end   -- (no bank loading here; test_juiced_private covers it)
  K.stop(); F.talk_start(make_ctx(), P, 70); assert(not K.active(), "a death scream is not talking")
  F.talk_start(make_ctx(), P, 12); assert(K.active(), "your own line starts the mouth")
  JR.owns = real_owns
  K.stop(); K.clock, K.random = real_clock, real_random
  print("talking mouth: shapes, private library, closes after the line, screams excluded OK")
end

-- Breast physics (breast_physics.lua): off below 25 % female, bounces on a jump, settles.
do
  local Q = require("breast_physics")
  local real_clock, now = Q.clock, 50
  Q.clock = function() return now end
  local x, y, z = G.vec(P + G.P.POS)
  local function at(h) write_f32(P + G.P.POS + 4, y + h) end
  Q.last = nil; Q.reset(); at(0)
  Q.update(P, -10, true); now = now + 0.03; at(0.05); Q.update(P, -10, true)
  assert(Q.commands(7, 100, -10) == nil, "20 % female: no bounce")
  Q.last = nil; Q.reset(); at(0); Q.update(P, -40, true)
  for i = 1, 6 do now = now + 0.03; at(0.04 * i); Q.update(P, -40, true) end
  for i = 1, 3 do now = now + 0.03; at(0.24); Q.update(P, -40, true) end
  local c = Q.commands(7, 100, -40)
  assert(c and #c >= 2 and c[1].id == 7 and c[1].target >= 100 and c[1].target <= 107, "80 % female: the jump moves them")
  for _ = 1, 200 do now = now + 0.03; Q.update(P, -40, true) end
  assert(Q.commands(7, 100, -40) == nil, "settles when still")
  at(0); Q.clock = real_clock; Q.last = nil; Q.reset()
  print("breast physics: 25 % threshold, jump bounce, settles OK")
end

-- Closing remembers the page and row; opening goes back to them.
do
  local MENU = require("menu")
  if not MENU.is_open() then press("F5") end
  MENU.leave_pages(make_ctx())
  for i, c in ipairs(F.categories) do if c.name == "Player" then MENU.tab = i end end
  MENU.cursor[MENU.tab] = 1
  press("ENTER"); update(2)
  assert(MENU.pages[1] and MENU.pages[1].from == "player_health", "Health & damage open")
  press("DOWN"); press("DOWN"); update(1)
  local row = MENU.view_rows()[MENU.pages[1].cursor].id
  press("F5"); update(1)
  assert(not MENU.is_open() and #MENU.pages == 0, "closed")
  press("F5"); update(1)
  assert(MENU.is_open() and #MENU.pages == 1 and MENU.pages[1].from == "player_health", "reopens on the same page")
  assert(MENU.view_rows()[MENU.pages[1].cursor].id == row, "on the same row")
  MENU.leave_pages(make_ctx()); press("F5"); update(1)
  print("menu: reopens where it was closed OK")
end

do  -- Items: food and drugs go through inv_item_add; Give Weapon queues weapons
  local pg = F.items.items.open(make_ctx(), P)
  local food = pg.rows[1].open(make_ctx(), P)
  assert(food.rows[#food.rows].label == "Give All", "food page ends with Give All")
  local before = #F.queue
  F.activate(make_ctx(), food.rows[#food.rows])
  assert(#F.queue - before == #F.FOOD, "Give All food queues every food")
  assert(F.queue[before + 1]:find('inv_item_add("chicken_bazooms", 1, "#PLAYER#")', 1, true), "drug add call")
  -- the Weapons tab starts with giving, removing and refilling weapons
  do
    local tab
    for _, c in ipairs(F.categories) do if c.name == "Weapons" then tab = c end end
    local first = {}
    for i=1,6 do first[i]=tab.items[i].id end
    assert(table.concat(first,',')=='weapons_aiming,give_weapons,give_weapon,remove_weapon,all_weapons,ammo_all')
    assert(F.items.style_style.open().rows[3].id=='outfit_back')
    assert(F.items.vehicles_gameplay.open().rows[2].id=='car_no_witnesses')
    local h=require("hard_way")
    assert(F.items.hard_way.label=="Saints Row: The Hard Way" and F.items.hard_way.open().title==F.items.hard_way.label)
    assert(not F.items.loadout_save_view and h.notes(false).rows[6].label=="Patch Notes")
    local rows=F.items.hard_way.open().rows
    assert(rows[3]==F.items.car_theft and rows[4]==F.items.car_no_witnesses and rows[6]==F.items.loadout)
    for _,cat in ipairs(F.categories) do for _,item in ipairs(cat.items) do
      assert(item.id~="vehicles_gameplay" and item.id~="weapons_loadout")
    end end
    h.shared=true
    assert(not F.on("loadout") and not F.on("car_theft") and #F.items.hard_way.open().rows==2)
    h.shared=false
    assert(F.items.visual_ui.open().rows[1].id=='settings_ui_plus')
    assert(#F.items.tp_movies.open().rows==2 and #F.items.tp_forgive.open().rows>=1)
  end
  local wpg = F.items.give_weapons.open(make_ctx(), P)
  assert(#wpg.rows == #F.items.give_weapon.items + 1, "a row per weapon and Give All")
  local rm = F.items.remove_weapon.open(make_ctx(), P)
  assert(#rm.rows >= 1, "remove weapon page has rows")
  print("menu: items pages OK")
end
do  -- heavy guns: styles fall back
  F.heavy_tick, F.heavy_now = F.tick, "ak"
  assert(F.heavy_blocks({ part = "sprint", label = "Gang: Female" }), "no sprint style with an AK")
  assert(F.heavy_blocks({ part = "run", label = "Street: Man" }), "street run off with an AK")
  assert(not F.heavy_blocks({ part = "run", label = "Gang: Female" }), "gang run stays")
  assert(F.heavy_blocks({ part = "walk", label = "Walk variant 7" }), "walk variants off")
  F.heavy_now = "rpg"
  assert(not F.heavy_blocks({ part = "run", label = "Street: Man" }), "RPG keeps runs")
  assert(F.heavy_blocks({ part = "walk", label = "Special: Mascot" }), "RPG drops the mascot walk")
  F.heavy_now = nil
  assert(not F.heavy_blocks({ part = "sprint", label = "Gang: Female" }), "no gun, style stays")
  F.heavy_tick = nil
  print("menu: heavy gun styles OK")
end

print(string.format("\n%d script calls, %d console lines, %d HUD messages, %d errors", #scripts, #consoles, #hud_texts, errors))
for _, s in ipairs(scripts) do print("  script: " .. s) end
for _, s in ipairs(consoles) do print("  console: " .. s) end
do
 local m=require("menu")
 if m.is_open() then press("F5") end
 local picked={}
 local pg={title="Visitor",quickReplies=true,rows={}}
 for i=1,4 do pg.rows[i]={kind="action",needs="none",label="Reply "..i,run=function() picked[#picked+1]=i;return "OK" end} end
 assert(m.show_page(make_ctx(),"Gameplay",function() return pg end))
 local t=20001
 local function tap(mask)
  m.pad=mask;t=t+1;m.input(make_ctx(),t)
 end
 tap(0);tap(3);tap(1);tap(0);assert(#picked==0)
 for i,b in ipairs({1,8,2,4}) do
  tap(b);tap(b);tap(0)
  assert(#picked==i and picked[i]==i,"visitor direction "..i)
 end
 for i=1,4 do keys_down[tostring(i)]=true;tap(0);keys_down[tostring(i)]=nil;tap(0);assert(picked[4+i]==i) end
 pg.quickReplies=nil;tap(2);tap(0);assert(#picked==8)
 assert(not m.dismissVisitor(pg) and m.is_open())
 pg.visitor=true
 assert(not m.dismissVisitor({visitor=true}))
 assert(m.dismissVisitor(pg) and not m.is_open() and not m.resume)
end
do
 local m,h=require("menu"),require("hard_way")
 local prev=m.tab
 local resume={tab=prev,path={}}
 m.resume=resume
 h.load(folder.."/test-notice.txt","2.6.189")
 assert(m.show_page(make_ctx(),"Settings",function() return h.notes(true) end))
 local function tap(mask)
  m.pad=mask;m.input(make_ctx(),20400)
  m.pad=0;m.input(make_ctx(),20401)
 end
 tap(m.PAD.RB);assert(m.pages[1].updates)
 tap(m.PAD.DOWN);assert(m.pages[1].cursor==3)
 for i=1,6 do tap(m.PAD.DOWN) end
 assert(m.pages[1].scroll>1 and m.controller(m.PAD.X,0,0))
 do
  -- the notes are a small window in the middle: under a third of the screen's width, about half its height
  local x0,x1,y0,y1=1e9,-1e9,1e9,-1e9
  for _,op in ipairs(m.build_frame(make_ctx())) do
   if op.image=="ui_menu_box_base_c" then x0,x1,y0,y1=math.min(x0,op.x),math.max(x1,op.x+op.w),math.min(y0,op.y),math.max(y1,op.y+op.h) end
  end
  assert(x1-x0<=400 and y1-y0<=400,"update notes window "..(x1-x0).." x "..(y1-y0))
  assert(math.abs((x0+x1)/2-640)<1 and y0>=18 and y1<=702,"centred and on the screen")
 end
 tap(0)
 local old=h.alerts
 tap(m.PAD.X);assert(h.alerts~=old)
 tap(m.PAD.B);assert(not m.is_open() and m.tab==prev and m.resume==resume)
 os.remove(folder.."/test-notice.txt")
end
assert(errors == 0, "there were errors")
print("OK")

