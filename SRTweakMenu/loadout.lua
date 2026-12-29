-- SR Tweak Menu - Limited Weapons & Cash Storage: one switch on the Weapons tab.
--
--  * Cash on you goes when you die or get busted; a safe in every crib keeps the rest.
--  * A pistol, an SMG, one big gun and one melee weapon; extras wait at the crib.
--  * One trunk per save, the same one behind any parked vehicle.
--  * The crib's weapon cache is reworked in the same look.
--  * What you carry has weight, and weight makes your sprint run out sooner.
--
-- Every HUD keeps working because cash moves through the game's own function and
-- weapons through its own inventory, which is what each HUD and wheel reads. The
-- screens and prompt draw in the game's 2D pass, on top of any HUD.
--
-- Found in play (loadout_probe.lua, 2.6.34):
--  * The game keeps one weapon per class and swaps on A.
--  * is_mission_active's test reads (0,0,4) in free roam, (0,0,1) in a mission.
--  * A save writes a CRC (0x82207428) and loading it sees the same one (0x82203ED8),
--    but that also runs straight after every save: only a player rebuild means a load.
--  * Death takes 20% and busted 10% at the respawn; the rest goes after that.
--
-- When unsure it does nothing: in a mission, a cutscene, a screen or multiplayer
-- no weapon is touched, and a failure turns all of this off.

local G = require("game")
local UI = require("gameui")
local B = require("loadout_ledger")
local Y = require("loadout_ui")
local PROBE = require("loadout_probe")
local FREECAM = require("freecam")
local r8, r16, r32, rf, w32, w8, wf = wml.read_u8, wml.read_u16, wml.read_u32, wml.read_f32, wml.write_u32, wml.write_u8, wml.write_f32
local S = wml.setting

local L = {}
local F, MENU
local MONEY = 0x82481748       -- (player, cents, 0): what money_add and money_remove call
local NAV_BY_HASH = 0x824C12D0 -- (name hash) -> navpoint or 0; position at +4
local LOAD_FONT = 0x8263C240   -- (name, pool, -1) -> font index, or -1 if it isn't there
local FONT_POOL = 0x827DD26C
local NATIVE_STASH = 0x8370D828 -- f32 dollars: hood income the game pays out at the crib (sub_821A9230)
local DOOR_FIND, DOOR_MOVE = 0x82534EC8, 0x825352E0 -- what vehicle_door_open calls
local UNLIMITED_SPRINT, SPRINT_BONUS, SPRINT_USE = 0x8307B1C7, 0x8309ABE0, 0x8309ABE4
local POLICE_RANGE = 15         -- metres: how close police have to be to see you at the trunk (and in sight)
L.FILE = wml.mod_folder .. "/loadout_state.txt"

local CRIBS = {
  { name = "King Penthouse", safe = "downtown_$crib_cash000", cache = "downtown_$crib_weapon000" },
  { name = "Saints Row Loft", safe = "saintsrow_$cash pickup001", cache = "saintsrow_$crib weapons001" },
  { name = "Lopez Mansion", safe = "barrio_$crib_cash000", cache = "barrio_$crib_weapons000" },
  { name = "Price Mansion", safe = "wrsuburb_$crib_cash000", cache = "wrsuburb_$crib_weapons000" },
}

local state = B.new()
local broken = false
local tick = 0
local last_p            -- the player object at the last update (0 while there is none)
local pending_load      -- { crc, at }: a save was applied; a player rebuild confirms it
local saved_crc, saved_at = nil, -100
local new_game_check    -- when to look whether a rebuild with no load was a new game
local loss              -- { kind, cash, at }: cash goes once you are back up
local health_was = nil
local settle_until = 0
local removing, stuck, rank, rank_next = {}, {}, {}, 0
local nearby, sweep_list, sweep_at, seen = {}, {}, 0, {}
local target            -- { kind = "safe" | "cache" | "trunk" }
local request = false
local pad_prev = 0
local pad_hold, pad_press, pad_name
local key_name = "G"
local triggers_off, trigger_next = false, 0
local factor_was = 1
local browsing          -- { object, handle, door, camera }: at the open trunk
local police_team
local hud_next = 0
local income_total, income_next = 0, 0   -- hood income not yet told about, and when it may be
local screen            -- the safe, trunk or cache that's up: a page of its own, not the menu's
local screen_cursor, screen_status, status_until, screen_armed = 1, nil, 0, false
local pad_now = 0
local held = {}
local view_index = 1    -- which of the trunk's views you're on
local banner, banner_until = nil, 0   -- something to tell you, in the prompt's place
local wheel_clock, drop_request, drop_prev = nil, nil, false
local reach, view_key, drop_key = 2, "V", "G"
local browse_cursor, browse_delay, real_hand, just_moved = nil, 25, nil, false
local preview = nil     -- a stored weapon lent to you while it's under the cursor: { name, back = what made room }
local dropping = nil    -- the weapon the game is putting on the ground right now
local THROW = 0.9       -- metres to your right that a dropped thing lands, so you don't walk back over it
-- (a weapon a little further: at 0.9 m the game picked it straight back up, seen in play 2.6.109)
local WEAPON_THROW = 1.5
-- Long things (rifles, shotguns, launchers, bats, nightsticks, the cane: weapons.xtbl classes rifle, shotgun, launcher,
-- bat, nightstick) a little further again: their pickup reaches further from where they lie, and at 1.5 m the
-- game took them straight back (seen in play 2.6.115: pistols, SMGs and knives stayed down).
local LONG_THROW = 2.3
B.LONG_WEAPONS = { ak47 = true, ak47L = true, m16 = true, sniper_rifle = true, pump_action_shotgun = true, spas12 = true,
  spas12b = true, twelve_gauge = true, pimpcane = true, rpg_launcher = true, rpg_laser = true, baseball_bat = true,
  kabob = true, nightstick = true, tire_iron = true }
local FOOD_SLOTS = 4    -- kinds of food the wheel holds
local dropped_food = {} -- food you've put down: { name, x, y, z, until } (it has no model of its own)
local watch_car = nil   -- the car whose trunk the police caught you at, to see if it's still there
local idle_due, idle_wait, idle_last, idle_playing = nil, nil, 0, nil
local loot, gang_teams = {}, nil    -- what each vehicle had in it when first opened, by handle

-- Where you stand at a trunk: this far behind its bumper, with room for the idles to breathe.
-- How far back the bumper is depends on the vehicle (loadout_cars.lua).
local TRUNK_GAP = 0.8
-- The views there, one press of Back, Share or the key apart. Each is { along the car, to the
-- car's right, up } in metres from your feet, for the camera and for what it looks at; the
-- panel goes on whichever side hides the least. `over` sits above a low trunk lid, so tall
-- vehicles skip it: the camera would be inside them.
local TRUNK_VIEWS = {
  { pos = { -3.0, -1.15, 3.2 }, look = { 0.9, -0.95, 0.35 }, panel = "left" },  -- high behind, you on the right
  { pos = { 0.85, 3.3, 1.05 }, look = { 0.85, 0, 0.95 }, panel = "right" },     -- from the side, the car on the right
  { pos = { -1.85, 0.85, 3.0 }, look = { 1.0, 0.05, 0.25 }, panel = "right" },  -- down over your shoulder at the trunk
  { pos = { 1.8, 0, 1.25 }, look = { 0, 0, 1.3 }, panel = "left", over = true }, -- from over the trunk, back at you
  { pos = { -0.55, 2.75, 0.2 }, look = { -0.55, 0, 0.95 }, panel = "left" },    -- low from the side, looking up
  { pos = { 0.7, 1.45, 0.1 }, look = { 0, -0.05, 1.05 }, panel = "left" },      -- from the ground looking up at you
}
L.TRUNK_VIEWS = TRUNK_VIEWS
local views = TRUNK_VIEWS   -- yours once you've saved any (Save Trunk View, loadout_views.txt)
L.VIEWS_FILE = wml.mod_folder .. "/loadout_views.txt"
L.random = math.random

local function log(fmt, ...) wml.log("loadout: " .. string.format(fmt, ...)) end
local function s32(v) return v >= 0x80000000 and v - 0x100000000 or v end
local function cash_of(p) return s32(r32(p + G.P.CASH)) end
-- Money moves through the game's own function, and the counter goes straight to the
-- new amount (+3688 is the number it shows, which otherwise rolls for a second or two).
local function add_cash(ctx, p, amount)
  G.call(ctx, MONEY, { p, amount & 0xFFFFFFFF, 0 })
  w32(p + 3688, r32(p + G.P.CASH))
end
local function on() return F.on("loadout") end

-- Amounts are in cents, as the game keeps them (player+2320 and +3688 read 940475 with the counter
-- at $9,404.75; hood income $2,000.00 is 200000). Shown in whole dollars: the change stays on you,
-- it never goes in the safe and isn't shown as dollars (2.6.107 read 940475 as $940,475).
local function plain(amount)
  local dollars = math.floor(math.abs(amount) / 100)
  return (tostring(dollars):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
L.plain = plain
local function money(amount) return (amount < 0 and "-$" or "$") .. plain(amount) end
L.money = money

-- ------------------------------------------------------------------ files
local function read_file(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local text = f:read("a")
  f:close()
  return text
end

function L.save_file()
  local text = B.serialize(state)
  local temp = L.FILE .. ".tmp"
  local f = io.open(temp, "wb")
  if not f then log("couldn't write %s", temp) return false end
  f:write(text)
  f:close()
  os.remove(L.FILE)
  if not os.rename(temp, L.FILE) then log("couldn't rename %s", temp) return false end
  return true
end

function L.load_file()
  local text = read_file(L.FILE) or read_file(L.FILE .. ".tmp")
  local parsed, why = B.parse(text)
  if parsed then state = parsed return end
  -- Never written over: kept for a person to look at.
  local bad = io.open(L.FILE .. ".bad", "wb")
  if bad then bad:write(text); bad:close() end
  log("%s couldn't be read (%s); kept as .bad, starting empty", L.FILE, why)
  state = B.new()
end

-- ----------------------------------------------------------------- weapons
local function carried_list(p)
  local inv = PROBE.inventory(p)
  local held = PROBE.equipped(p)
  local list = {}
  for name, e in pairs(inv) do
    list[#list + 1] = { name = name, class = e.class, rank = (rank[name] or 0) + (name == held and 1000000 or 0) }
  end
  return list, inv
end

-- Into the game, with the exact rounds it left with (inv_item_add gives a
-- weapon's default ammo, so stored ammo is written afterwards). A weapon from
-- the crib's own list has no rounds: it keeps the default.
local function give(ctx, p, w, equip)
  if not G.script(ctx, string.format('inv_item_add("%s", 1, "#PLAYER#")', w.name)) then return false end
  local e = PROBE.inventory(p)[w.name]
  if not e then return false end
  local ammo = G.pointer_ok(e.item) and r32(e.item + 16) or 0
  if G.pointer_ok(ammo) and w.rounds then
    w32(ammo + 16, w.rounds)
    w32(ammo + 20, w.reserve)
  end
  if equip then G.script(ctx, string.format('inv_item_equip("%s", "#PLAYER#")', w.name)) end
  return true
end
local function take_away(ctx, name)
  return G.script(ctx, string.format('inv_item_remove("%s", 1, "#PLAYER#")', name))
end
local function entry_of(name, e) return B.copy({ name = name, rounds = e.rounds, reserve = e.reserve }) end

-- What you really carry: a weapon lent to you to look at isn't yours yet, and what made
-- room for it still is.
local function real_inventory(p)
  local inv = PROBE.inventory(p)
  if preview then
    inv[preview.name] = nil
    for _, e in ipairs(preview.back) do inv[e.name] = { rounds = e.rounds, reserve = e.reserve, class = e.class } end
  end
  return inv
end
L.real_inventory = real_inventory

-- Lend the one under the cursor; written down before anything's touched.
local function preview_begin(ctx, p, w)
  local list, inv = carried_list(p)
  if inv[w.name] then
    G.script(ctx, string.format('inv_item_equip("%s", "#PLAYER#")', w.name))
    return
  end
  local room, back = B.make_room(list, w.name, 0), {}
  for _, name in ipairs(room) do
    local e = inv[name]
    back[#back + 1] = { name = name, rounds = e.rounds, reserve = e.reserve, class = e.class }
  end
  preview = { name = w.name, back = back }
  for _, name in ipairs(room) do take_away(ctx, name) end
  give(ctx, p, w, true)
end
local function preview_end(ctx, p)
  local pv = preview
  preview = nil
  if not pv or not ctx or p == 0 then return end
  take_away(ctx, pv.name)
  for _, e in ipairs(pv.back) do give(ctx, p, e, false) end
end

-- Over the limit: the extras wait in the cache. Written down first, so a crash
-- between the two can't lose one.
local function enforce_limit(ctx, p)
  if os.clock() < settle_until then return end
  if PROBE.mission_flags() or G.in_cutscene() or G.screen_up() or G.in_front_end() or MENU.is_open() or screen then return end
  if rf(p + G.P.HEALTH) <= 0 then return end
  local list, inv = carried_list(p)
  for _, c in ipairs(list) do
    if not rank[c.name] then rank_next = rank_next + 1; rank[c.name] = rank_next end
  end
  for name, at in pairs(removing) do
    if not inv[name] then removing[name] = nil
    elseif tick - at > 100 then
      -- The game kept it: take it off the books again, and leave it be.
      local _, i = B.find(state.cache, name)
      if i then table.remove(state.cache, i) end
      removing[name] = nil; stuck[name] = true
      L.save_file()
      log("%s couldn't be removed; left with you", name)
    end
  end
  list = carried_list(p)
  for _, name in ipairs(B.over_limit(list)) do
    if not removing[name] and not stuck[name] then
      B.add(state.cache, entry_of(name, inv[name]))
      L.save_file()
      if take_away(ctx, name) then
        removing[name] = tick
        G.hud(B.label(name) .. " Moved To Your Weapon Cache")
        log("%s (%d / %d) over the limit, moved to the cache", name, inv[name].rounds, inv[name].reserve)
      else
        table.remove(state.cache)
        L.save_file()
        stuck[name] = true
      end
    end
  end
end

-- What's carried, in three parts: the weapons, their rounds with what you throw, and food.
local function load_of(p, inv)
  local names, ammo, food = {}, 0, 0
  for name, e in pairs(inv) do
    if B.kind(name, e.class) then names[#names + 1] = name end
    ammo = ammo + B.ammo_weight(name, e.rounds, e.reserve)
  end
  if p ~= 0 then
    for _, name in ipairs(PROBE.consumables(p)) do food = food + B.food_weight(name) end
  end
  return B.total_weight(names), math.min(ammo, B.MAX_TOTAL_AMMO), math.min(food, B.MAX_TOTAL_FOOD)
end
local function carried_kilos(p, inv)
  local weapons, ammo, food = load_of(p, inv)
  return weapons + ammo + food
end

-- The sprint's length, written again and again: the game reloads its own table
-- on a respawn or a load, so one write doesn't last.
local function weight_step(p)
  if tick % 25 ~= 0 then return end
  local active = on()
  local kilos = active and carried_kilos(p, real_inventory(p)) or 0
  local factor = B.stamina_factor(kilos)
  local changed = math.abs(factor - factor_was) > 0.001
  if not (active or changed) then return end
  factor_was = factor
  F.sprint_factor = factor
  if F.sprint_apply then F.sprint_apply() end
  if changed then
    log("carrying %.1f kg: sprint x%.2f shorter, use %.0f ms; reward bonus %.2f, unlimited %d, cheat %s", kilos, factor,
      rf(SPRINT_USE), rf(SPRINT_BONUS), r8(UNLIMITED_SPRINT), tostring(F.items.sprint and F.items.sprint.v))
  end
end

-- The hood income the game keeps at the crib goes in the safe, so its own stack
-- and its "take out from your stash" prompt never come up.
local function native_stash_step()
  if tick % 25 ~= 0 then return end
  local dollars = rf(NATIVE_STASH)
  if dollars ~= dollars or dollars < 0.01 then return end
  -- (what taking it from the game's own stash pays: seen in play, $2,000.00 there is 200000 here)
  local amount = math.floor(dollars * 100 + .5)
  state.stash = state.stash + amount
  L.save_file()
  wf(NATIVE_STASH, 0)
  -- It comes in all the time, so it's only mentioned every half an hour, as a total.
  income_total = income_total + amount
  if os.clock() >= income_next then
    G.hud(money(income_total) .. " Added To Your Safe")
    income_total, income_next = 0, os.clock() + 1800
  end
  log("%s of hood income went in the safe", money(amount))
end

-- ------------------------------------------------------------------- cash
local function cash_step(ctx, p, health)
  if not on() then loss = nil return end
  if health_was and health_was > 0 and health <= 0 then loss = { kind = "dead", at = os.clock() } end
  if not loss then return end
  local cash = cash_of(p)
  local due
  if loss.kind == "dead" then
    due = health > 0
  else
    due = cash < loss.cash or os.clock() - loss.at > 30
  end
  if due then
    loss = nil
    if cash > 0 then
      add_cash(ctx, p, -cash)
      G.hud("Lost " .. money(cash) .. " In Cash")
      log("lost %s on hand", money(cash))
    end
  end
end

-- ------------------------------------------------------------- saves, loads
-- Each save is its own: its snapshot, or nothing.
local function apply_load(crc)
  local matched = B.on_load(state, crc)
  L.save_file()
  log("load %08X: %s; safe %s, trunk %d, cache %d", crc or 0, matched and "its stash is back" or "no record, this save starts empty", money(state.stash), #state.trunk, #state.cache)
end

local function player_gone()
  loss, target, UI.prompt = nil, nil, nil
  dropped_food = {}
  L.close_screen()
end

local function player_back()
  if pending_load and os.clock() - pending_load.at < 300 then
    apply_load(pending_load.crc)
    new_game_check = nil
  else
    new_game_check = os.clock() + 5
  end
  pending_load = nil
  health_was, loss = nil, nil
  removing, stuck, rank, rank_next = {}, {}, {}, 0
  nearby, sweep_list, sweep_at, seen = {}, {}, 0, {}
  wheel_clock, drop_request, drop_prev = nil, nil, false
  loot = {}
  settle_until = os.clock() + 3
  trigger_next = 0
end

-- A rebuild with no load: a new game has no cash and no guns. Anything else (a
-- mission restart, say) keeps what's there.
local function new_game_step(p)
  if not new_game_check or os.clock() < new_game_check then return end
  new_game_check = nil
  if cash_of(p) ~= 0 then return end
  for name, e in pairs(PROBE.inventory(p)) do
    if B.kind(name, e.class) then return end
  end
  if not B.is_empty(state) then
    B.clear(state)
    L.save_file()
    log("a new game: starting empty")
  end
end

-- ----------------------------------------------------------- when it's safe
-- Only being dead stops you. Notoriety doesn't: your crib and a trunk are still yours with the
-- police after you. Police close by at a trunk are their own matter (trunk_step).
local function blocked(p)
  if rf(p + G.P.HEALTH) <= 0 then return "Not Right Now" end
end
L.blocked = blocked

-- ------------------------------------------------------------ shared screens
-- Which buttons to name: the keyboard if that's what you last used, otherwise the
-- pad. Every pad reaches the game as an Xbox pad; menu_overlay.dll looks at what's
-- plugged in and says so at mailbox +0x38 (loadout_buttons in mod.ini overrides it).
function L.device()
  if MENU.device() == "keys" then return "keys" end
  local style = tostring(wml.setting("loadout_buttons", "auto")):lower()
  if style == "xbox" or style == "playstation" then return style end
  return (r32(0x00F00038) & 1) ~= 0 and "playstation" or "xbox"
end

local function fonts(ctx)
  Y.use_fonts(function(font, s) return UI.width(ctx, font, s) end)
  Y.native = not UI.compacta
  Y.has_fx = UI.carfx ~= nil
  Y.device = L.device()
end

local function slot_of(name, rounds, reserve, tag)
  local melee = B.GROUP[name] == "melee"
  return { name = B.label(name), icon = Y.ICON[name], tag = tag, weight = string.format("%.1f kg", B.weight(name)),
    ammo = (not melee and rounds) and string.format("%d / %d", rounds, reserve) or nil }
end

-- The four carried slots, in order, whatever's in them.
local function carrying_slots(p)
  local inv = p ~= 0 and real_inventory(p) or {}
  local kinds = { sidearm = {}, primary = {}, melee = {} }
  for name, e in pairs(inv) do
    local kind = B.kind(name, e.class)
    if kind then table.insert(kinds[kind], name) end
  end
  for _, list in pairs(kinds) do table.sort(list) end
  local slots, names = {}, {}
  local function add(list, index, tag)
    local name = list[index]
    if name then
      slots[#slots + 1] = slot_of(name, inv[name].rounds, inv[name].reserve, tag)
      names[#slots] = name
    else
      slots[#slots + 1] = { tag = tag }
    end
  end
  if #kinds.primary >= 2 and #kinds.sidearm == 0 then
    -- (two long arms: the second where the sidearms go)
    add(kinds.primary, 2, "PRIMARY"); add(kinds.sidearm, 1, "SIDEARM"); add(kinds.primary, 1, "PRIMARY"); add(kinds.melee, 1, "MELEE")
  else
    add(kinds.sidearm, 1, "SIDEARM"); add(kinds.sidearm, 2, "SIDEARM"); add(kinds.primary, 1, "PRIMARY"); add(kinds.melee, 1, "MELEE")
  end
  return slots, names, inv
end

local function weight_view(p, inv)
  local weapons, ammo, food = load_of(p, inv)
  local kilos = weapons + ammo + food
  -- (the preset's seconds, undoing what's applied now; the game's ten if it's not been read yet)
  local base = rf(SPRINT_USE) / 1000 * factor_was
  if not (base > 0) then base = 10 end
  local seconds = base / B.stamina_factor(kilos)
  local endless = r8(UNLIMITED_SPRINT) ~= 0 or F.on("sprint")
  return { text = string.format("%.1f kg", kilos), fraction = kilos / B.FULL_LOAD,
    effect = endless and "Your sprint is unlimited right now." or string.format("Sprint lasts about %.1f seconds.", seconds),
    parts = string.format("Weapons %.1f kg   Ammo %.1f kg   Food %.1f kg", weapons, ammo, food) }
end
L.weight_view = weight_view

-- Left and right between the two columns: the row at the same height, or the nearest.
local function column_jump(pg, cursor, direction)
  local here = pg.rows[cursor]
  if not here or not here.side then return nil end
  local want = here.side == 1 and direction > 0 and 2 or (here.side == 2 and direction < 0 and 1 or nil)
  if not want then return nil end
  local best, gap
  for i, r in ipairs(pg.rows) do
    if r.side == want then
      local d = math.abs((r.height or 0) - (here.height or 0))
      if not gap or d < gap then best, gap = i, d end
    end
  end
  return best
end

local function finish(ops, status, x, y)
  if status and status ~= "" then Y.status(ops, status, x, y) end
  return ops
end

-- ----------------------------------------------------------------- the safe
local function safe_page()
  local pg = { title = "Crib Safe", closes = true, rows = {} }
  local function fill()
    local rows = {}
    local function moves(prefix, side, act)
      local list = { { "all", nil, "All" }, { "100", 100, "$100" }, { "1000", 1000, "$1,000" }, { "10000", 10000, "$10,000" } }
      for i, amount in ipairs(list) do
        rows[#rows + 1] = { id = "loadout_" .. prefix .. "_" .. amount[1], ui = prefix .. "_" .. amount[1], side = side, height = i,
          label = (side == 1 and "Deposit " or "Withdraw ") .. amount[3], kind = "action",
          run = function(c, pp) return act(c, pp, amount[2] and amount[2] * 100) end }
      end
    end
    moves("deposit", 1, function(ctx, pp, cents)
      local why = blocked(pp)
      if why then return why end
      local cash = cash_of(pp)
      local whole = cash - cash % 100               -- (whole dollars only: the change stays on you)
      local moved = B.deposit(state, whole, cents or whole)
      if moved <= 0 then return "No Cash On You" end
      L.save_file()                 -- (written down first: a crash can't lose it)
      add_cash(ctx, pp, -moved)
      return "Deposited " .. money(moved)
    end)
    moves("withdraw", 2, function(ctx, pp, cents)
      local why = blocked(pp)
      if why then return why end
      local moved = B.withdraw(state, cash_of(pp), cents or state.stash)
      if moved <= 0 then return "Nothing To Withdraw" end
      add_cash(ctx, pp, moved)      -- (paid first: a crash can't lose it)
      L.save_file()
      return "Withdrew " .. money(moved)
    end)
    pg.rows = rows
  end
  fill()
  pg.lr = function(cursor, direction) return column_jump(pg, cursor, direction) end
  pg.skin = function(ctx, cursor, status)
    fonts(ctx)
    local p = G.player()
    local row = pg.rows[cursor]
    return finish(Y.safe({ stash = plain(state.stash), cash = plain(p ~= 0 and cash_of(p) or 0), waiting = #state.cache,
      selected = row and row.ui }), status)
  end
  return pg
end

-- ------------------------------------------------- moving weapons in and out
-- A weapon comes to you; whatever has to make room goes to the same store.
local function take_from(ctx, p, store, index, room_check)
  preview_end(ctx, p)
  local w = store[index]
  local list, inv = carried_list(p)
  local room = B.make_room(list, w.name, 0)
  if room_check and not room_check(#room) then return false, "The Trunk Is Full" end
  table.remove(store, index)
  for _, name in ipairs(room) do
    if store == state.cache then B.add(store, entry_of(name, inv[name])) else store[#store + 1] = entry_of(name, inv[name]) end
    L.save_file()
    take_away(ctx, name)
  end
  if not give(ctx, p, w, true) then
    if store == state.cache then B.add(store, w) else store[#store + 1] = w end
    L.save_file()
    return false, "Couldn't Take It"
  end
  L.save_file()
  just_moved, real_hand = true, w.name
  return true     -- (no message: you can see it happen)
end
local function store_in(ctx, p, store, name)
  preview_end(ctx, p)
  local now = PROBE.inventory(p)[name]
  if not now then return false, "Try Again" end
  local at, was
  if store == state.cache then at, was = B.add(store, entry_of(name, now)) else store[#store + 1] = entry_of(name, now); at = #store end
  L.save_file()
  if not take_away(ctx, name) then
    B.unadd(store, at, was)
    L.save_file()
    return false, "Couldn't Store It"
  end
  just_moved = true
  if real_hand == name then real_hand = nil end
  return true
end

local function carried_rows(rows, store, refill, room_check)
  local slots, names = carrying_slots(G.player())
  for i = 1, #slots do
    local name = names[i]
    if name then
      rows[#rows + 1] = { id = "loadout_store_" .. name, ui = { "carrying", i }, side = 2, height = i, kind = "action", label = "Store " .. B.label(name), weapon = name,
        run = function(ctx, pp)
          local why = blocked(pp)
          if why then return why end
          if room_check and not room_check(0) then return "The Trunk Is Full" end
          local _, msg = store_in(ctx, pp, store(), name)
          refill()
          return msg
        end }
    end
  end
  return slots
end

-- Kinds of food you hold, in the wheel's order: { { name, count } ... }.
local function food_kinds(p)
  local kinds, at = {}, {}
  for _, name in ipairs(PROBE.consumables(p)) do
    if at[name] then kinds[at[name]].count = kinds[at[name]].count + 1
    else kinds[#kinds + 1] = { name = name, count = 1 }; at[name] = #kinds end
  end
  return kinds
end
-- No room for this food: every slot holds another kind.
local function food_full(p, name)
  local kinds = food_kinds(p)
  for _, k in ipairs(kinds) do if k.name == name then return false end end
  return #kinds >= FOOD_SLOTS
end
L.food_full = food_full

-- ---------------------------------------------------------------- the trunk
-- found: what this vehicle had in it (see loot_of); it stays in this vehicle till it's taken.
local function trunk_page(found)
  found = found or {}
  local pg = { title = "Vehicle Trunk", closes = true, rows = {}, linear = true, weapons = true }
  -- Food found when your food slots are full: which kind goes back in the trunk for it.
  local swap = nil   -- { index = its row in found, food = it }
  local fill
  local function swap_rows()
    local rows = {}
    for k, kind in ipairs(food_kinds(G.player())) do
      rows[#rows + 1] = { id = "loadout_swap_" .. kind.name, ui = { "swap", k }, side = 1, height = 10 + swap.index, kind = "action",
        label = "Swap " .. B.label(kind.name),
        run = function(ctx, pp)
          local why = blocked(pp)
          if why then return why end
          if found[swap.index] ~= swap.food then swap = nil; fill() return "Try Again" end
          local f = swap.food
          if not G.script(ctx, string.format('inv_item_remove("%s", %d, "#PLAYER#")', kind.name, kind.count)) then return "Couldn't Swap" end
          if not G.script(ctx, string.format('inv_item_add("%s", 1, "#PLAYER#")', f.name)) then
            G.script(ctx, string.format('inv_item_add("%s", %d, "#PLAYER#")', kind.name, kind.count))
            return "Couldn't Swap"
          end
          table.remove(found, swap.index)
          for _ = 1, kind.count do found[#found + 1] = { name = kind.name, food = true } end
          log("swapped %d %s for %s", kind.count, kind.name, f.name)
          swap = nil
          fill()
        end }
    end
    return rows
  end
  pg.back = function()
    if not swap then return false end
    swap = nil
    fill()
    return true
  end
  fill = function()
    if swap then pg.rows = swap_rows() return end
    local rows = {}
    for i, w in ipairs(state.trunk) do
      rows[#rows + 1] = { id = "loadout_take_" .. i, ui = { "trunk", i }, side = 1, height = i, kind = "action", label = "Take " .. B.label(w.name), stored = w,
        run = function(ctx, pp)
          local why = blocked(pp)
          if why then return why end
          if state.trunk[i] ~= w then fill() return "Try Again" end
          local _, msg = take_from(ctx, pp, state.trunk, i, function(coming) return B.trunk_has_room(state, coming, 1) end)
          fill()
          return msg
        end }
    end
    for i, f in ipairs(found) do
      rows[#rows + 1] = { id = "loadout_found_" .. i, ui = { "found", i }, side = 1, height = 10 + i, kind = "action", label = "Take " .. B.label(f.name),
        stored = not (f.food or f.pick or f.jim) and f or nil,
        run = function(ctx, pp)
          local why = blocked(pp)
          if why then return why end
          if found[i] ~= f then fill() return "Try Again" end
          local msg
          if f.food then
            -- (the way the stores hand it out: into the food slots on the wheel; with them
            -- all full of other kinds, you pick which goes back in the trunk for it)
            if food_full(pp, f.name) then
              swap = { index = i, food = f }
              fill()
              return nil
            end
            if G.script(ctx, string.format('inv_item_add("%s", 1, "#PLAYER#")', f.name)) then table.remove(found, i)
            else msg = "Couldn't Take It" end
          elseif f.jim then
            state.jims = (state.jims or 0) + 1
            L.save_file()
            table.remove(found, i)
          elseif f.pick then
            -- (it stays on your character, out of sight, until you need it)
            state.picks = (state.picks or 0) + 1
            L.save_file()
            table.remove(found, i)
          else
            local _
            _, msg = take_from(ctx, pp, found, i)
          end
          fill()
          return msg
        end }
    end
    carried_rows(rows, function() return state.trunk end, fill, function(_) return B.trunk_has_room(state) end)
    if #rows == 0 then rows[1] = { label = "Nothing To Move", kind = "header" } end
    pg.rows = rows
  end
  fill()
  pg.lr = function(cursor, direction) if swap then return nil end return column_jump(pg, cursor, direction) end
  pg.skin = function(ctx, cursor, status)
    fonts(ctx)
    local slots, _, inv = carrying_slots(G.player())
    local shown = {}
    for i = 1, B.TRUNK_CAPACITY do
      local w = state.trunk[i]
      shown[i] = w and slot_of(w.name, w.rounds, w.reserve) or {}
    end
    local row = pg.rows[cursor]
    local viewing = browsing and browsing.camera
    local found_view = {}
    for i, f in ipairs(found) do
      found_view[i] = (f.food and { name = B.label(f.name), icon = Y.ICON[f.name], square = true, tag = "FOOD", weight = string.format("%.1f kg", B.food_weight(f.name)) })
        or ((f.pick or f.jim) and { name = B.label(f.name), glyph = Y.PICK_ICON, fx = f.jim and Y.JIM_FX or nil })
        or slot_of(f.name, f.rounds, f.reserve)
    end
    local swap_view
    if swap then
      local kinds = {}
      for k, kind in ipairs(food_kinds(G.player())) do
        kinds[k] = { name = B.label(kind.name), icon = Y.ICON[kind.name], square = true, tag = "x" .. kind.count,
          weight = string.format("%.1f kg", B.food_weight(kind.name) * kind.count) }
      end
      swap_view = { index = swap.index, kinds = kinds, food = B.label(swap.food.name), selected = row and row.ui and row.ui[1] == "swap" and row.ui[2] }
    end
    return Y.trunk({ capacity = #state.trunk .. " / " .. B.TRUNK_CAPACITY, trunk = shown, carrying = slots, found = found_view,
      weight = weight_view(G.player(), inv), selected = swap and { "found", swap.index } or (row and row.ui), status = status,
      side = viewing and views[view_index].panel or "left", can_view = viewing, swap = swap_view })
  end
  return pg
end

-- --------------------------------------------------------- the weapon cache
-- What the crib offers (crib_weapons.xtbl as the game holds it): each row's
-- cribs needed at A+0 and weapon at A+4 (its name at +0); its unlocked byte at
-- B+4. The game's crib records say which cribs you have: 228 bytes each, 0x40
-- at +224 clear when it's yours.
function L.arsenal()
  local out = {}
  local count, A, Btab = r32(0x8370D818), r32(0x8370D820), r32(0x8370D824)
  if count == 0 or count > 256 or not G.pointer_ok(A) or not G.pointer_ok(Btab) then return out end
  local owned = 0
  local cribs, table_at = r32(0x8370D810), r32(0x8370D81C)
  if cribs <= 64 and G.pointer_ok(table_at) then
    for i = 0, cribs - 1 do
      if (r8(table_at + i * 228 + 224) & 0x40) == 0 then owned = owned + 1 end
    end
  end
  for i = 0, count - 1 do
    local info = r32(A + i * 8 + 4)
    local namep = G.pointer_ok(info) and r32(info) or 0
    if G.pointer_ok(namep) and r8(Btab + i * 8 + 4) ~= 0 and r32(A + i * 8) <= owned then
      out[#out + 1] = PROBE.cstring(namep)
    end
  end
  return out
end

local CACHE_SHOWN = 5
local function cache_page()
  local pg = { title = "Weapon Cache", closes = true, rows = {}, weapons = true }
  local entries = {}
  local function fill(p)
    entries = {}
    local inv = real_inventory(p or G.player())
    local seen_names = {}
    for i, w in ipairs(state.cache) do
      entries[#entries + 1] = { stored = i, w = w }
      seen_names[w.name] = true
    end
    for _, name in ipairs(L.arsenal()) do
      if not seen_names[name] and not inv[name] and B.kind(name, 0) and B.GROUP[name] then
        entries[#entries + 1] = { w = { name = name } }
        seen_names[name] = true
      end
    end
    local rows = {}
    for i, entry in ipairs(entries) do
      rows[#rows + 1] = { id = "loadout_cache_" .. i, ui = { "cache", i }, side = 1, height = i, kind = "action", label = "Take " .. B.label(entry.w.name), stored = entry.w,
        run = function(ctx, pp)
          local why = blocked(pp)
          if why then return why end
          local done, msg
          if entry.stored then
            if state.cache[entry.stored] ~= entry.w then fill(pp) return "Try Again" end
            done, msg = take_from(ctx, pp, state.cache, entry.stored)
          else
            -- From the crib's own list: whatever it replaces is what gets stored.
            local fake = { entry.w }
            done, msg = take_from(ctx, pp, fake, 1)
            for _, w in ipairs(fake) do
              if w.rounds then B.add(state.cache, w) end
            end
            L.save_file()
          end
          fill(pp)
          return msg
        end }
    end
    carried_rows(rows, function() return state.cache end, function() fill() end)
    if #rows == 0 then rows[1] = { label = "Nothing To Move", kind = "header" } end
    pg.rows = rows
  end
  fill()
  pg.lr = function(cursor, direction) return column_jump(pg, cursor, direction) end
  pg.skin = function(ctx, cursor, status)
    fonts(ctx)
    local slots, _, inv = carrying_slots(G.player())
    local row = pg.rows[cursor]
    local at = (row and row.side == 1) and row.height or (pg.cache_at or 1)
    pg.cache_at = at
    local first = math.max(1, math.min(at - 2, #entries - CACHE_SHOWN + 1))
    local shown = {}
    for i = first, math.min(first + CACHE_SHOWN - 1, #entries) do
      local w = entries[i].w
      shown[#shown + 1] = slot_of(w.name, w.rounds, w.reserve)
    end
    local selected = row and row.ui
    if row and row.side == 1 then selected = { "cache", row.height - first + 1 } end
    local after = #entries - (first + #shown - 1)
    return Y.cache({ cache = shown, carrying = slots, weight = weight_view(G.player(), inv), selected = selected, status = status,
      more = (first > 1 or after > 0) and string.format("%d More", (first - 1) + after) or nil })
  end
  return pg
end

-- -------------------------------------------------------------- what's near
local function pos_of(object) return rf(object + 20), rf(object + 24), rf(object + 28) end

-- A vehicle's name, from its info record: in the record itself on this build, a pointer on others.
function L.car_name(object)
  local info = r32(object + 50324)
  if not G.pointer_ok(info) then return "" end
  local inline = PROBE.cstring(info + 96)
  if #inline >= 3 then return inline end
  local at = r32(info + 96)
  return G.pointer_ok(at) and PROBE.cstring(at) or ""
end

local function nav_pos(ctx, name)
  local hash = G.call(ctx, G.NAME_HASH, { G.cstr(ctx, name, 1), 0 })
  local record = G.call(ctx, NAV_BY_HASH, { hash })
  if G.pointer_ok(record) then return { rf(record + 4), rf(record + 8), rf(record + 12) } end
end

local function crib_near(ctx, p)
  local px, py, pz = pos_of(p)
  local fx, fz = rf(p + 56), rf(p + 64)
  local facing_known = fx * fx + fz * fz > 0.01
  local best, best_d
  for _, crib in ipairs(CRIBS) do
    if tick % 100 == 0 then
      crib.safe_pos = crib.safe_pos or nav_pos(ctx, crib.safe)
      crib.cache_pos = crib.cache_pos or nav_pos(ctx, crib.cache)
    end
    for kind, spot in pairs({ safe = crib.safe_pos, cache = crib.cache_pos }) do
      local dx, dy, dz = spot[1] - px, spot[2] - py, spot[3] - pz
      local d = dx * dx + dy * dy + dz * dz
      -- Close, and in front of you: walking past it with your back to it isn't asking.
      if d < reach * reach and (not best_d or d < best_d) then
        local flat = math.sqrt(dx * dx + dz * dz)
        if not facing_known or flat < 0.5 or (dx * fx + dz * fz) / flat > 0.35 then best, best_d = kind, d end
      end
    end
  end
  return best
end

-- The game's own cache trigger makes way for ours, only where ours has a place.
local function cache_triggers(ctx)
  local want = on()
  if not want and not triggers_off then return end
  if want and tick < trigger_next then return end
  local any = false
  for _, crib in ipairs(CRIBS) do
    for _, spot in ipairs({ { crib.cache_pos, crib.cache }, { crib.safe_pos, crib.safe } }) do
      if spot[1] then
        any = true
        G.script(ctx, string.format('pcall(%s, "%s")', want and "trigger_disable" or "trigger_enable", spot[2]))
      end
    end
  end
  -- (again every so often: the game's scripts can turn a trigger back on)
  trigger_next = tick + (any and 500 or 100)
  triggers_off = want and any
end

-- A slice of the object table each update, so a whole sweep costs nothing you'd feel.
local function sweep(p)
  local px, _, pz = pos_of(p)
  for i = sweep_at, math.min(sweep_at + 255, 4095) do
    local object = r32(G.OBJECTS + 12 + i * 16)
    if object ~= 0 and G.pointer_ok(object) and r32(object + 72) == 5 then
      local x, _, z = pos_of(object)
      local dx, dz = x - px, z - pz
      if dx * dx + dz * dz < 100 then sweep_list[#sweep_list + 1] = { object = object, handle = r32(object + 68) } end
    end
  end
  sweep_at = sweep_at + 256
  if sweep_at >= 4096 then
    nearby, sweep_list, sweep_at = sweep_list, {}, 0
  end
end

-- Behind a parked vehicle: along its facing row (+56; proven to point forward).
local function trunk_near(p)
  local px, py, pz = pos_of(p)
  local found
  local now_seen = {}
  for _, c in ipairs(nearby) do
    if G.vehicle_alive(c.object, c.handle) then
      local x, y, z = pos_of(c.object)
      local before = seen[c.handle]
      now_seen[c.handle] = { x, z }
      if before and math.abs(before[1] - x) + math.abs(before[2] - z) < 0.1 then
        local fx, fz = rf(c.object + 56), rf(c.object + 64)
        local dx, dz = px - x, pz - z
        local along, side = dx * fx + dz * fz, math.abs(dx * fz - dz * fx)
        local rear, half = B.car_size(L.car_name(c.object))
        if along <= -(rear - 0.3) and along >= -(rear + 2.2) and side <= half + 0.9 and math.abs(py - y) <= 2.5 then found = c end
      end
    end
  end
  seen = now_seen
  return found
end

-- -------------------------------------------------------- dropping from the wheel
-- Through the game's own drop (what a swap does to the old weapon): the real weapon on the
-- floor with its glow, picked up the game's way. It drops what's in hand, so what's under
-- the stick goes in hand first.
local DROP_HELD, SET_HELD = 0x824739D8, 0x82446280
local WHEEL_DRAW, WHEEL_CLOSE, WHEEL_SELECTED, WHEEL_MODE, WHEEL_ITEMS = 0x8229E600, 0x8229DD58, 0x8370DE98, 0x82FFE654, 0x82FFE658

-- Something to tell you, in the prompt's place for a while (the game's notice without the font).
-- One at a time: the next waits till this one's had its turn (seen in play: "Someone Saw You"
-- on top of "The Alarm Is Going Off"), and words already showing or waiting aren't told twice.
local notices, last_told = {}, nil
local function next_notice()
  if banner and tick < banner_until then return end
  banner = nil
  local words = table.remove(notices, 1)
  if words then
    banner, banner_until = words, tick + 200
    if not UI.ok then G.hud(words) end
  end
end
local function tell(words)
  last_told = words
  if banner == words and tick < banner_until then return end
  for _, w in ipairs(notices) do if w == words then return end end
  if #notices >= 4 then table.remove(notices, 1) end
  notices[#notices + 1] = words
  next_notice()
end
function L.told() return last_told end
L.tell = tell

-- Our strip: what there is to tell, otherwise the button and the words. Hide HUD hides it.
local function show_strip(ctx, key, words, at)
  next_notice()
  if not UI.ok or F.on("hide_hud") then UI.prompt = nil return end
  if banner and tick < banner_until then
    fonts(ctx)
    UI.prompt = Y.banner(banner, at)
  elseif words then
    fonts(ctx)
    UI.prompt = Y.prompt(key, words, at)
  else
    UI.prompt = nil
  end
end

-- The wheel's up while the game is drawing it; its close says when it's gone.
local function wheel_up() return wheel_clock ~= nil and os.clock() - wheel_clock < 0.5 end
L.wheel_up = wheel_up
-- In a vehicle the wheel is only the game's: nothing to drop, and Y gets you out.
local function wheel_on_foot()
  local p = G.player()
  return p ~= 0 and not G.vehicle_object(p)
end
-- What's under the stick: the game's slot table holds each slot's item, -1 for fists and 0
-- for an empty one, and 0x82FFE654 is set on the food page. Returns the name, the item, and
-- whether it's food (one of the items in the food ring; anything else on that page isn't offered).
local function wheel_item()
  local food_page = r32(WHEEL_MODE) ~= 0
  local slot = r32(WHEEL_SELECTED)
  if slot > 7 then return nil end
  local item = r32(WHEEL_ITEMS + slot * 4)
  if not G.pointer_ok(item) then return nil end
  if food_page then
    for _, f in ipairs(PROBE.food_items(G.player())) do
      if f.item == item then return f.name, item, true end
    end
    return nil
  end
  local record = r32(item + 8)
  local namep = G.pointer_ok(record) and r32(record) or 0
  if not G.pointer_ok(namep) then return nil end
  return PROBE.cstring(namep), item, false
end
local WHEEL_STRIP = 634   -- (below every wheel)
local function wheel_strip(ctx)
  local p = G.player()
  local name, _, food
  if wheel_on_foot() then name, _, food = wheel_item() end
  local carried = name and (food or PROBE.inventory(p)[name])
  -- (what a mission gave you stays: it's given back when the mission ends)
  if carried and carried ~= true and carried.temporary then carried = nil end
  fonts(ctx)
  show_strip(ctx, Y.drop_glyph(drop_key), carried and ("Drop " .. B.label(name)) or nil, WHEEL_STRIP)
end
-- A spot a little way to your right, at your feet.
local function to_your_right(p, far)
  local x, y, z = pos_of(p)
  local THROW = far or THROW
  local rx, rz = rf(p + 32), rf(p + 40)
  local length = math.sqrt(rx * rx + rz * rz)
  if length < 0.01 then return x, y, z end
  return x + rx / length * THROW, y, z + rz / length * THROW
end

local function drop_step(ctx, p)
  local request = drop_request
  drop_request = nil
  if rf(p + G.P.HEALTH) <= 0 or G.in_cutscene() then tell("Not Right Now") return end
  if G.vehicle_object(p) then tell("Not In A Vehicle") return end
  -- Food has no model of its own in the world: it's put down where it would land, and the
  -- prompt there picks it up again.
  if request.food then
    local still = false
    for _, f in ipairs(PROBE.food_items(p)) do if f.item == request.item then still = true end end
    if not still then return end
    if not G.script(ctx, string.format('inv_item_remove("%s", 1, "#PLAYER#")', request.name)) then tell("Couldn't Drop It") return end
    local x, y, z = to_your_right(p)
    dropped_food[#dropped_food + 1] = { name = request.name, x = x, y = y, z = z, ["until"] = os.clock() + 600 }
    for i = 0, 7 do
      if r32(WHEEL_ITEMS + i * 4) == request.item then w32(WHEEL_ITEMS + i * 4, 0) end
    end
    UI.sound(ctx, "select")
    log("%s put down from the wheel", request.name)
    return
  end
  local e = PROBE.inventory(p)[request.name]
  if not e then return end
  if e.temporary then tell("You Need It For This") return end
  if r32(p + G.P.EQUIPPED) ~= request.item then G.call(ctx, SET_HELD, { p, request.item }) end
  dropping = e
  e.throw = B.LONG_WEAPONS[request.name] and LONG_THROW or WEAPON_THROW
  local ok, err = pcall(G.call, ctx, DROP_HELD, { p })
  dropping = nil
  if not ok then error(err) end
  if PROBE.inventory(p)[request.name] then tell("Couldn't Drop It") return end
  -- The wheel equips what's in its table when you let go: not this, it's gone.
  for i = 0, 7 do
    if r32(WHEEL_ITEMS + i * 4) == request.item then w32(WHEEL_ITEMS + i * 4, 0) end
  end
  UI.sound(ctx, "select")
  log("%s (%d / %d) dropped from the wheel", request.name, e.rounds, e.reserve)
end

local WORDS = { safe = "Open Safe", cache = "Open Weapon Cache", trunk = "Open Trunk" }
local PLAYSTATION = { RB = "R1", LB = "L1", RT = "R2", LT = "L2", RS = "R3", LS = "L3", A = "CROSS", B = "CIRCLE", X = "SQUARE", Y = "TRIANGLE", BACK = "SHARE", START = "OPTIONS" }
-- The button to press, as it's named on what you're holding.
function L.button_text()
  local device = L.device()
  if device == "keys" then return key_name end
  local words = {}
  for word in pad_name:gmatch("[^%+]+") do
    words[#words + 1] = device == "playstation" and PLAYSTATION[word] or word
  end
  return table.concat(words, " + ")
end

local function look_around(ctx, p)
  if tick % 5 ~= 0 then return end
  local was = target and target.kind
  target = nil
  if wheel_up() then return end     -- (the wheel has the strip while it's up)
  -- (somebody is talking to you: no prompt, and its button does nothing either)
  if not G.playing(p) or MENU.is_open() or screen or G.in_front_end() or FREECAM.flying() or UI.hushed() then UI.prompt = nil return end
  local kind = crib_near(ctx, p)
  -- Food you put down, within reach.
  local food
  if not kind then
    local px, _, pz = pos_of(p)
    local now = os.clock()
    for i = #dropped_food, 1, -1 do
      local f = dropped_food[i]
      if now > f["until"] then table.remove(dropped_food, i)
      elseif (f.x - px) ^ 2 + (f.z - pz) ^ 2 < 0.6 * 0.6 then food = f end   -- (step over to it: it's 0.9 m off)
    end
    if food then kind = "food" end
  end
  local car = not kind and trunk_near(p) or nil
  local shut = car and L.trunk_gate and not L.trunk_gate(ctx, car)
  if shut then car = nil end
  if car then kind = "trunk" end
  if kind then
    target = { kind = kind, car = car, food = food, words = food and ("Pick Up " .. B.label(food.name)) or WORDS[kind] }
  end
  if UI.ok then
    if shut and not F.on("hide_hud") then
      fonts(ctx)
      UI.prompt = Y.banner("The Trunk Is Locked")
    else
      show_strip(ctx, target and L.button_text(), target and target.words)
    end
  elseif target and not F.on("hide_hud") and (kind ~= was or tick >= hud_next) then
    -- (no font: the game's notice, again before it fades, for as long as you stay)
    hud_next = tick + 125
    G.hud(L.button_text() .. ": " .. target.words)
  end
end

-- ------------------------------------------------------------ at the trunk
-- Open or close the trunk: the last of the vehicle's doors. vehicle+50324 -> +16 ->
-- +4 lists them, the first word how many; the keep-open byte is 52308 + door * 108 + 104.
local function door_count(vehicle)
  local a = r32(vehicle + 50324)
  local b = G.pointer_ok(a) and r32(a + 16) or 0
  local c = G.pointer_ok(b) and r32(b + 4) or 0
  return G.pointer_ok(c) and r32(c) or 0
end
-- The door sounds of this very model: the game has no trunk of its own to play.
local CAR_SOUNDS, CAR_AUDIO = require("car_sounds"), require("car_audio")
local function car_sound(ctx, object, which)
  if CAR_AUDIO.trunk(L.car_name(object), which) then return end   -- (GTA's own, by the kind of car)
  local s = CAR_SOUNDS[(L.car_name(object) or ""):lower()]
  local name = s and s[which]
  if not name then return end
  local ok, id = pcall(UI.sound_id, ctx, name)
  if ok and id then pcall(G.call, ctx, 0x82287FC0, { id, 0, 0 }) end
end

local function trunk_door(ctx, vehicle, open)
  local count = door_count(vehicle)
  if count == 0 or count > 8 then log("this vehicle lists %d doors: its trunk stays shut", count) return nil end
  -- The doors listed are the side doors (seen in play: a 2-door lists 2 and the last is a
  -- side door), so none opens unless mod.ini names one.
  local index = wml.setting("loadout_trunk_door", -1)
  if index < 0 or index >= count then return nil end
  w8(vehicle + 52308 + index * 108 + 104, open and 1 or 0)
  local door = G.call(ctx, DOOR_FIND, { vehicle, index })
  if open and door and door ~= 0xFFFFFFFF then
    G.call(ctx, DOOR_MOVE, { vehicle, door, 0, 0, 1 }, { rf(0x820875E8), rf(0x820875EC), rf(0x820875EC) })
  end
  log("trunk door %d of %d %s", index, count, open and "open" or "shut")
  return index
end

-- The game's collision probe (waypoint.lua has it too): the first thing between two points.
local RAYCAST, RAYCAST_FREE, RAY_FILTER = 0x82251878, 0x820C7850, 0x828279D0
local function first_hit(ctx, a, b)
  local q = G.buffer(ctx, 3) + 0x100
  local out = q + 0x100
  for i = 0, 92, 4 do w32(q + i, 0) end
  for i = 1, 3 do wml.write_f32(q + (i - 1) * 4, a[i]); wml.write_f32(q + 8 + i * 4, b[i]) end
  wml.write_f32(q + 24, 0.15)
  w32(q + 76, r32(RAY_FILTER))
  w32(out, 0); w32(out + 4, 0); w32(out + 8, 0x80000000)
  local hit = (G.call(ctx, RAYCAST, { q, out, 1, 0 }) & 0xFF) == 1
  local point
  if hit then
    local record = r32(out)
    if G.pointer_ok(record) then point = { rf(record), rf(record + 4), rf(record + 8) } end
  end
  G.call(ctx, RAYCAST_FREE, { out })
  return point
end
-- The view you're on, from where you're standing. Over the trunk the camera goes up with the
-- car (a higher back end put it inside the closed lid), and in any view something solid between
-- you and the camera brings it in to just short of it.
local function show_view(ctx)
  local frame = browsing and browsing.frame
  if not frame then return false end
  if view_index > #views or (views[view_index].over and browsing.tall) then view_index = 1 end
  local v = views[view_index]
  local function at(o)
    return { frame.x + frame.fx * o[1] + frame.fz * o[2], frame.y + o[3], frame.z + frame.fz * o[1] - frame.fx * o[2] }
  end
  local from = { v.pos[1], v.pos[2], v.pos[3] }
  if v.over and browsing.height then from[3] = math.max(from[3], browsing.height - 0.05) end
  local pos, look = at(from), at(v.look)
  local head = { frame.x, frame.y + 1.55, frame.z }
  local ok, hit = pcall(first_hit, ctx, head, pos)
  if ok and hit then
    local dx, dy, dz = pos[1] - head[1], pos[2] - head[2], pos[3] - head[3]
    local whole = math.sqrt(dx * dx + dy * dy + dz * dz)
    local to_hit = math.sqrt((hit[1] - head[1]) ^ 2 + (hit[2] - head[2]) ^ 2 + (hit[3] - head[3]) ^ 2)
    -- (anything nearer than 0.6 m is taken to be you)
    if whole > 0.01 and to_hit > 0.6 and to_hit < whole - 0.05 then
      local k = math.max(0.6, to_hit - 0.25) / whole
      pos = { head[1] + dx * k, head[2] + dy * k, head[3] + dz * k }
      log("trunk view %d: something in the way at %.1f m, the camera's in at %.1f m", view_index, to_hit, whole * k)
    end
  end
  return FREECAM.shot(ctx, { pos = pos, look = look })
end

function L.at_trunk(ctx, p, car)
  browsing = { hud = F.items.hide_hud.v }
  -- Just you, the car and the panel: every HUD steps aside (the game's with hud_hide,
  -- the mod's own designs with the switch) and comes back after.
  F.items.hide_hud.v = true
  G.script(ctx, "hud_hide()")
  -- A weapon in hand: you stand with its idle while you go through the trunk.
  if not G.pointer_ok(r32(p + G.P.EQUIPPED)) then
    local slots, names = carrying_slots(p)
    for i = #slots, 1, -1 do
      if names[i] then G.script(ctx, string.format('inv_item_equip("%s", "#PLAYER#")', names[i])) break end
    end
  end
  if car and G.vehicle_alive(car.object, car.handle) then
    browsing.object, browsing.handle = car.object, car.handle
    -- Just behind it, facing it.
    local _, py = pos_of(p)
    local x, _, z = pos_of(car.object)
    local fx, fz = rf(car.object + 56), rf(car.object + 64)
    local length = math.sqrt(fx * fx + fz * fz)
    if length > 0.01 then
      fx, fz = fx / length, fz / length
      local rear, _, tall = B.car_size(L.car_name(car.object))
      browsing.tall, browsing.height = tall > 1.55, tall
      local stand_x, stand_z = x - fx * (rear + TRUNK_GAP), z - fz * (rear + TRUNK_GAP)
      F.step_to(ctx, p, stand_x, py, stand_z, { fz, 0, -fx, 0, 1, 0, fx, 0, fz })
      browsing.frame = { x = stand_x, y = py, z = stand_z, fx = fx, fz = fz }
      browsing.camera = show_view(ctx)
    end
    browsing.door = trunk_door(ctx, car.object, true)
    car_sound(ctx, car.object, "open")
  end
end

-- Police who can see you: this close, with the game's own line of sight between you clear.
-- It's asked again each time, so the answer is never older than the last look.
local function police_near(ctx, p, range)
  range = range or POLICE_RANGE
  if not police_team or police_team == 0xFFFFFFFF then
    police_team = G.call(ctx, G.TEAM_LOOKUP, { G.cstr(ctx, "Police", 1) })
  end
  local px, py, pz = pos_of(p)
  local me, seen = r32(p + 68), false
  for i = 0, 4095 do
    local o = r32(G.OBJECTS + 12 + i * 16)
    if o ~= 0 and o ~= p and G.pointer_ok(o) and r32(o + 72) == 1 and r32(o + 232) == police_team and rf(o + G.P.HEALTH) > 0 then
      local x, y, z = pos_of(o)
      local dx, dy, dz = x - px, y - py, z - pz
      if dx * dx + dy * dy + dz * dz < range * range then
        local them = r32(o + 68)
        local answer = G.call(ctx, G.LOS_STATE, { them, me })
        if answer == 2 then seen = true end
        if answer ~= 1 then G.call(ctx, G.LOS_ASK, { them, me, 0 }) end
      end
    end
  end
  return seen
end

L.police_near = police_near

local function trunk_step(ctx, p)
  -- (seen in play: the car sometimes goes when the police catch you at it; this says when)
  if watch_car and (tick == watch_car.at + 50 or tick >= watch_car.at + 250) then
    log("the %s, %d s after the police: %s", watch_car.model, (tick - watch_car.at) // 50,
      G.vehicle_alive(watch_car.object, watch_car.handle) and "still there" or "gone")
    if tick >= watch_car.at + 250 then watch_car = nil end
  end
  if not browsing then return end
  if screen and on() then
    -- (already wanted by the police: nothing new for them to see, so no notice)
    local wanted = r32(p + G.P.NOTORIETY + 4 * 24) > 0
    if tick % 25 == 0 and not wanted and police_near(ctx, p) then
      if browsing.object then watch_car = { object = browsing.object, handle = browsing.handle, model = L.car_name(browsing.object) or "car", at = tick } end
      F.set_notoriety(ctx, p, 4, 2)
      tell("The Police Saw What You're Carrying")
      log("police saw the trunk: 2 stars")
      L.close_screen(ctx)
    end
    return
  end
  if browsing.camera then FREECAM.shot(ctx, nil) end
  F.items.hide_hud.v = browsing.hud
  if not browsing.hud then G.script(ctx, "hud_show()") end
  if browsing.object and browsing.door and G.vehicle_alive(browsing.object, browsing.handle) then
    trunk_door(ctx, browsing.object, false)
    car_sound(ctx, browsing.object, "close")
  end
  browsing = nil
end

-- ------------------------------------------------------------- what's in a car
-- Gang members round it, up or down: it's theirs, whatever it is.
local function gang_near(ctx, object)
  if not gang_teams then
    gang_teams = {}
    for _, name in ipairs({ "Vice Lords", "Los Carnales", "Rollerz" }) do
      local team = G.call(ctx, G.TEAM_LOOKUP, { G.cstr(ctx, name, 1) })
      if team and team ~= 0xFFFFFFFF then gang_teams[team] = true end
    end
  end
  local x, y, z = pos_of(object)
  for i = 0, 4095 do
    local o = r32(G.OBJECTS + 12 + i * 16)
    if o ~= 0 and G.pointer_ok(o) and r32(o + 72) == 1 and gang_teams[r32(o + 232)] then
      local ox, oy, oz = pos_of(o)
      local dx, dy, dz = ox - x, oy - y, oz - z
      if dx * dx + dy * dy + dz * dz < 144 then return true end
    end
  end
  return false
end

-- Decided the first time it's opened, and the same after that.
local function loot_of(ctx, car)
  if not car then return {} end
  local found = loot[car.handle]
  if not found then
    local name = L.car_name(car.object)
    local kind = B.vehicle_kind(name)
    if kind == "regular" and gang_near(ctx, car.object) then kind = "gang" end
    found = B.roll_loot(kind, L.random, F.items.car_theft and F.on("car_theft"))
    loot[car.handle] = found
    log("%s (%s): %d things inside", name, kind, #found)
  end
  return found
end

local function open_target(ctx, p)
  request = false
  if not target then return end
  if target.kind == "food" then
    local f = target.food
    if food_full(p, f.name) then tell("Your Food Slots Are Full") return end
    if G.script(ctx, string.format('inv_item_add("%s", 1, "#PLAYER#")', f.name)) then
      for i, d in ipairs(dropped_food) do if d == f then table.remove(dropped_food, i) break end end
      UI.sound(ctx, "select")
    end
    target, UI.prompt = nil, nil
    return
  end
  local why = blocked(p)
  if why then G.hud(why) return end
  UI.prompt = nil
  if target.kind == "safe" then L.open_screen(ctx, safe_page())
  elseif target.kind == "cache" then L.open_screen(ctx, cache_page())
  else
    local car = target.car
    L.open_screen(ctx, trunk_page(loot_of(ctx, car)))
    L.at_trunk(ctx, p, car)
  end
end

-- ---------------------------------------------------------- its own screen
-- The safe, trunk and cache are the game's, not the menu's: they take the pad and
-- the keys themselves, draw themselves, and lock the Tweak Menu shut while they're up.
function L.open_screen(ctx, page)
  screen, screen_cursor, screen_status, status_until, screen_armed = page, 1, nil, 0, false
  held = {}
  local p = G.player()
  real_hand = p ~= 0 and PROBE.equipped(p) or nil
  if real_hand == "none" then real_hand = nil end
  browse_cursor, browse_delay, just_moved, preview = nil, 50, false, nil
  idle_due, idle_wait, idle_playing = nil, nil, nil
  target, UI.prompt = nil, nil
  MENU.locked = true
  for _, k in ipairs(MENU.TAKEN) do wml.take_key(k, true) end
  wml.take_key(view_key, true)
  if ctx then UI.sound(ctx, "pause") end
end

function L.close_screen(ctx)
  if not screen then return end
  -- Back to what you really have, and what you had in your hand.
  if screen.weapons then
    local p = G.player()
    preview_end(ctx, p)
    if ctx and p ~= 0 and real_hand and PROBE.equipped(p) ~= real_hand and PROBE.inventory(p)[real_hand] then
      G.script(ctx, string.format('inv_item_equip("%s", "#PLAYER#")', real_hand))
    end
  end
  screen, UI.screen = nil, nil
  MENU.locked = false
  for _, k in ipairs(MENU.TAKEN) do wml.take_key(k, false) end
  wml.take_key(view_key, false)
  if ctx then UI.sound(ctx, "resume") end
end

local function move_in_column(direction)
  local rows = screen.rows
  local here = rows[screen_cursor]
  if not here then return false end
  local i = screen_cursor
  for _ = 1, #rows do
    i = (i - 1 + direction) % #rows + 1
    if rows[i].kind ~= "header" and (screen.linear or rows[i].side == here.side) then
      if i == screen_cursor then return false end
      screen_cursor = i
      return true
    end
  end
  return false
end

-- Pressed now, and again while held after a moment.
local function repeating(name, down)
  if not down then held[name] = nil return false end
  local count = (held[name] or 0) + 1
  held[name] = count
  return count == 1 or (count > 18 and (count - 18) % 5 == 0)
end

-- After taking or storing, stay where you were in the list.
local function keep_place(old)
  local rows, best = screen.rows, nil
  for i, r in ipairs(rows) do
    if r.id == old.id then screen_cursor = i return end
  end
  for i, r in ipairs(rows) do
    if r.side == old.side and r.kind ~= "header" then
      best = i
      if (r.height or 0) >= (old.height or 0) then break end
    end
  end
  screen_cursor = best or math.min(screen_cursor, math.max(1, #rows))
end

-- The weapon idles you asked for, never the same one twice running.
local IDLES = { 1, 3, 5, 6 }
local function play_idle(ctx, p)
  local i = L.random(#IDLES)
  if IDLES[i] == idle_last then i = i % #IDLES + 1 end
  idle_last = IDLES[i]
  local n = F.action_number(ctx, "idle variant " .. idle_last)
  if not n then return end
  G.call(ctx, G.ACTION_PLAY, { p, n, 0, 1, 0, 0, 0, 0xFFFFFFFF }, { 0.0, 1.0, -1.0 })
  idle_playing = tick
end
-- (actions have their own track at human+760)
local function idle_over(ctx, p)
  local owner = r32(p + G.ANIM_OWNER)
  local ap = G.pointer_ok(owner) and r32(owner + G.OWNER_ANIM_PLAYER) or 0
  return ap == 0 or G.call(ctx, G.ANIM_TRACK_DONE, { ap, r32(p + 760) }) ~= 0
end

local function shows_weapon(row) return row and (row.weapon or row.stored) and true or false end

-- At a trunk or cache: whatever's under the cursor is in your hand, a stored one lent for the
-- moment. Settle on it and you show it off; ten seconds after that ends, again. Scrolling
-- starts it all over.
local function browse_step(ctx, p)
  if not screen or not screen.weapons then return end
  if screen_cursor ~= browse_cursor then
    browse_cursor = screen_cursor
    preview_end(ctx, p)
    local row = screen.rows[screen_cursor]
    if row and row.weapon then
      if PROBE.equipped(p) ~= row.weapon then G.script(ctx, string.format('inv_item_equip("%s", "#PLAYER#")', row.weapon)) end
    elseif row and row.stored and not PROBE.mission_flags() then
      preview_begin(ctx, p, row.stored)
    elseif real_hand and PROBE.equipped(p) ~= real_hand then
      G.script(ctx, string.format('inv_item_equip("%s", "#PLAYER#")', real_hand))
    end
    -- (only a weapon gets shown off: food and lockpicks are nothing to hold up)
    idle_due, browse_delay = shows_weapon(row) and tick + browse_delay or nil, 25
    idle_playing, idle_wait = nil, nil
  end
  if idle_playing then
    if tick - idle_playing >= 10 and (tick - idle_playing >= 900 or idle_over(ctx, p)) then
      idle_playing, idle_wait = nil, os.clock() + 10
    end
  elseif idle_due and tick >= idle_due then
    idle_due = nil
    play_idle(ctx, p)
  elseif idle_wait and os.clock() >= idle_wait then
    idle_wait = nil
    play_idle(ctx, p)
  end
end

-- Your own views: fly the free camera to the shot, standing where you'd open the trunk,
-- and save it. One line each: along, right, up for the camera and what it looks at, the panel's side.
local function read_views()
  local text = read_file(L.VIEWS_FILE)
  if not text then return nil end
  local out = {}
  for line in text:gmatch("[^\r\n]+") do
    local a, s, h, la, ls, lh, side = line:match("^(%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (%a+)$")
    a, s, h, la, ls, lh = tonumber(a), tonumber(s), tonumber(h), tonumber(la), tonumber(ls), tonumber(lh)
    if a and s and h and la and ls and lh and (side == "left" or side == "right") then
      out[#out + 1] = { pos = { a, s, h }, look = { la, ls, lh }, panel = side }
    end
  end
  return #out > 0 and out or nil
end

function L.save_view(p)
  local px, py, pz = pos_of(p)
  local best, best_d
  for _, c in ipairs(nearby) do
    if G.vehicle_alive(c.object, c.handle) then
      local x, _, z = pos_of(c.object)
      local d = (x - px) ^ 2 + (z - pz) ^ 2
      if not best_d or d < best_d then best, best_d = c, d end
    end
  end
  if not best then return "Stand By A Parked Vehicle First" end
  local x, _, z = pos_of(best.object)
  local fx, fz = rf(best.object + 56), rf(best.object + 64)
  local length = math.sqrt(fx * fx + fz * fz)
  if length < 0.01 then return "Try Again" end
  fx, fz = fx / length, fz / length
  local stand = (B.car_size(L.car_name(best.object))) + TRUNK_GAP
  local sx, sz = x - fx * stand, z - fz * stand
  local function from_car(wx, wy, wz)
    local dx, dz = wx - sx, wz - sz
    return { dx * fx + dz * fz, dx * fz - dz * fx, wy - py }
  end
  local CAM = 0x827D9778
  local cx, cy, cz = G.vec(CAM + 44)
  local ux, uy, uz = G.vec(CAM + 104)
  local pos, look = from_car(cx, cy, cz), from_car(cx + ux * 3, cy + uy * 3, cz + uz * 3)
  -- You on the right of the shot: the panel on the left.
  local side = pos[1] * (look[2] - pos[2]) - pos[2] * (look[1] - pos[1]) > 0 and "left" or "right"
  local list = views == TRUNK_VIEWS and {} or views
  if #list >= 10 then return "Ten Views Saved Already" end
  list[#list + 1] = { pos = pos, look = look, panel = side }
  local lines = {}
  for _, v in ipairs(list) do
    lines[#lines + 1] = string.format("%.3f %.3f %.3f %.3f %.3f %.3f %s", v.pos[1], v.pos[2], v.pos[3], v.look[1], v.look[2], v.look[3], v.panel)
  end
  local f = io.open(L.VIEWS_FILE, "wb")
  if not f then return "Couldn't Save It" end
  f:write(table.concat(lines, "\n"), "\n")
  f:close()
  views, view_index = list, 1
  return "Trunk View " .. #list .. " Saved"
end

function L.reset_views()
  os.remove(L.VIEWS_FILE)
  views, view_index = TRUNK_VIEWS, 1
  return "Back To The Default Views"
end

local function screen_step(ctx, p)
  local PAD = MENU.PAD
  -- The free camera has the pad and keys (its B and arrows aren't the screen's): nothing counts till it's off and
  -- what was held for it has been let go.
  if FREECAM.on then screen_armed = false return end
  local up = wml.key_down("UP") or (pad_now & PAD.UP) ~= 0
  local down = wml.key_down("DOWN") or (pad_now & PAD.DOWN) ~= 0
  local left = wml.key_down("LEFT") or (pad_now & PAD.LEFT) ~= 0
  local right = wml.key_down("RIGHT") or (pad_now & PAD.RIGHT) ~= 0
  local accept = wml.key_down("ENTER") or (pad_now & PAD.A) ~= 0
  local back = wml.key_down("BACKSPACE") or (pad_now & PAD.B) ~= 0
  -- Nothing counts until what opened it has been let go.
  if not screen_armed then
    if not (up or down or left or right or accept or back or pad_now ~= 0 or wml.key_down(key_name)) then screen_armed = true end
  else
    if repeating("back", back) and held.back == 1 then
      -- (a page with something open in it closes that first: the food swap)
      local here = screen.rows[screen_cursor]
      if screen.back and screen.back() then
        if here then keep_place(here) end
        UI.sound(ctx, "back")
      else
        L.close_screen(ctx)
        return
      end
    end
    -- Select or its key: the next view of you at the trunk.
    if repeating("view", wml.key_down(view_key) or (pad_now & PAD.BACK) ~= 0) and held.view == 1 and browsing and browsing.camera then
      repeat view_index = view_index % #views + 1 until not (views[view_index].over and browsing.tall)
      show_view(ctx)
      UI.sound(ctx, "scroll")
    end
    if repeating("up", up) and move_in_column(-1) then UI.sound(ctx, "scroll") end
    if repeating("down", down) and move_in_column(1) then UI.sound(ctx, "scroll") end
    if repeating("left", left) or repeating("right", right) then
      local to = screen.lr and screen.lr(screen_cursor, left and -1 or 1)
      if to then screen_cursor = to; UI.sound(ctx, "scroll") end
    end
    if repeating("accept", accept) and held.accept == 1 then
      local row = screen.rows[screen_cursor]
      if row and row.run then
        UI.sound(ctx, "select")
        preview_end(ctx, p)
        just_moved, browse_cursor = false, nil
        local ok, message = pcall(row.run, ctx, p)
        if not ok then log("%s: %s", tostring(row.id), tostring(message)); message = "Couldn't Do That" end
        if message then screen_status, status_until = message, tick + 150 end
        if not screen then return end
        keep_place(row)
        -- What you moved stays as it is: no lending the next one straight over it.
        if just_moved then
          local next_row = screen.rows[screen_cursor]
          browse_cursor, idle_due, idle_playing, idle_wait = screen_cursor, shows_weapon(next_row) and tick + 50 or nil, nil, nil
          if next_row and next_row.weapon and PROBE.equipped(p) == "none" then
            G.script(ctx, string.format('inv_item_equip("%s", "#PLAYER#")', next_row.weapon))
          end
        end
      end
    end
  end
  -- (a list can get shorter under you)
  if screen_cursor > #screen.rows then screen_cursor = math.max(1, #screen.rows) end
  local row = screen.rows[screen_cursor]
  if row and row.kind == "header" then
    for i, r in ipairs(screen.rows) do if r.kind ~= "header" then screen_cursor = i break end end
  end
  browse_step(ctx, p)
  fonts(ctx)
  UI.screen = screen.skin(ctx, screen_cursor, tick < status_until and screen_status or nil)
end
function L.screen() return screen end
function L.set_cursor(i) screen_cursor = i end
function L.cursor() return screen_cursor end

-- The baked Compacta, as px_thinvar. Without it: plain menu pages and no icons.
local font_tried = false
function L.load_font(ctx)
  if font_tried then return end
  font_tried = true
  local ok, index = pcall(G.call, ctx, LOAD_FONT, { G.cstr(ctx, "px_thinvar", 1), FONT_POOL, 0xFFFFFFFF })
  if ok and index and index < 64 then
    UI.compacta = index
    log("Compacta loaded as font %d", index)
  else
    log("Compacta didn't load (%s): plain menu pages, no money icons", tostring(index))
  end
  -- Use the same font-loading window as the other stock UI fonts.
  if wml.setting("inner_solo_pilot",false)==true then
    ok,index=pcall(G.call,ctx,LOAD_FONT,{G.cstr(ctx,"px_digital",1),FONT_POOL,0xFFFFFFFF})
    if ok and type(index)=="number" and index>=0 and index<64 then
      UI.phoneDigital=index
      log("Phone px_digital loaded as font %d", index)
    else
      log("Phone px_digital unavailable, using px_thin")
    end
  end
  if not wml.setting("car_theft_pictures", true) then return end
  ok, index = pcall(G.call, ctx, LOAD_FONT, { G.cstr(ctx, "ige_small", 1), FONT_POOL, 0xFFFFFFFF })
  if ok and index and index < 64 then
    UI.carfx = index
    log("the Locked Cars pictures loaded as font %d", index)
  else
    log("the Locked Cars pictures didn't load (%s): sparks instead of the glint", tostring(index))
  end
end
function L.font_reset() font_tried = false; UI.compacta = nil; UI.carfx = nil; UI.phoneDigital = nil end

-- --------------------------------------------------------------- each update
-- Whatever you've picked up or bought: no more than you can carry of what you throw.
local function thrown_step(p)
  if not on() or tick % 25 ~= 0 then return end
  local inv = PROBE.inventory(p)
  for name in pairs(B.THROWN_CAP) do
    local e = inv[name]
    if e and e.item then
      local rounds, reserve = B.thrown_over(name, e.rounds, e.reserve)
      local ammo = rounds and r32(e.item + 16)
      if ammo and G.pointer_ok(ammo) then
        wml.write_u32(ammo + 16, rounds)
        wml.write_u32(ammo + 20, reserve)
      end
    end
  end
end

local function step(ctx)
  tick = tick + 1
  local p = G.player()
  if p == 0 then
    if last_p and last_p ~= 0 then player_gone() end
    last_p = 0
    return
  end
  if p ~= last_p then
    player_back()
    last_p = p
  end
  if r8(G.MULTIPLAYER) ~= 0 or (package.loaded.hard_way and package.loaded.hard_way.shared) then
    if screen then L.close_screen(ctx) end
    if browsing then trunk_step(ctx,p) end
    if triggers_off then cache_triggers(ctx) end
    if factor_was~=1 then weight_step(p) end
    UI.prompt,target,request,drop_request,loss=nil,nil,false,nil,nil
    return
  end
  thrown_step(p)

  local health = rf(p + G.P.HEALTH)
  -- Hurt while at a trunk, the safe or the cache: out of it at once, no notice.
  if screen and health_was and health < health_was - 0.5 then L.close_screen(ctx) end
  cash_step(ctx, p, health)
  health_was = health
  new_game_step(p)
  weight_step(p)
  cache_triggers(ctx)
  trunk_step(ctx, p)
  if screen and not on() then L.close_screen(ctx) end

  if not on() then UI.prompt, target = nil, nil return end
  native_stash_step()
  L.load_font(ctx)
  if drop_request then drop_step(ctx, p) end
  if screen then screen_step(ctx, p) return end
  if G.playing(p) then sweep(p) end
  if tick % 10 == 0 then enforce_limit(ctx, p) end
  look_around(ctx, p)
  if target and key_name ~= "" and not wheel_up() and wml.key_pressed(key_name) then request = true end
  if request then open_target(ctx, p) end
end

function L.after(ctx)
  if broken then return end
  local ok, err = pcall(step, ctx)
  if not ok then
    broken = true
    UI.prompt = nil
    pcall(L.close_screen, ctx)
    -- (the HUD and the camera don't stay away because of it)
    if browsing then
      local was = browsing
      browsing = nil
      F.items.hide_hud.v = was.hud
      pcall(FREECAM.shot, ctx, nil)
      if not was.hud then pcall(G.script, ctx, "hud_show()") end
    end
    log("off after an error: %s", tostring(err))
  end
end

-- From the controller read. With a screen up the game sees nothing pressed (true);
-- otherwise the opening button is hidden from it, and only while a prompt is up.
function L.controller(buttons)
  pad_now = buttons
  if screen then pad_prev = buttons; return true, 0 end
  -- The wheel held open: Y, Triangle or the key drops what's under the stick, and the
  -- game doesn't see that Y (it would have you get in a car).
  if wheel_up() and wheel_on_foot() then
    local down = (buttons & MENU.PAD.Y) ~= 0 or wml.key_down(drop_key)
    if down and not drop_prev then
      local name, item, food = wheel_item()
      if name then drop_request = { name = name, item = item, food = food } end
    end
    drop_prev = down
    pad_prev = buttons
    return false, MENU.PAD.Y
  end
  drop_prev = false
  local mine = 0
  if target and pad_hold and (buttons & pad_hold) == pad_hold and (buttons & pad_press) ~= 0 then
    mine = pad_press
    if (pad_prev & pad_press) == 0 then request = true end
  end
  pad_prev = buttons
  return false, mine
end

-- ------------------------------------------------------------------ the menu
function L.setup(features)
  F = features
  local function fmt_int(v) return tostring(math.floor(v)) end
  F.add_rows("Weapons", nil, {
    { id = "loadout", label = "Enable Limited Loadout", kind = "toggle", needs = "none", v = S("loadout", false),
      help = "A pistol, an SMG, one big gun and one melee weapon. Trunks and crib caches hold the rest; the wheel drops them. A crib safe keeps your cash: what's on you goes if you die or get busted." },
    { id = "loadout_reset_views", label = "Reset Trunk Views", kind = "action", needs = "none",
      hidden = function() return not on() or views == TRUNK_VIEWS end,
      help = "Forgets the views you saved and goes back to the six default ones.",
      run = function() return L.reset_views() end },
    { id = "loadout_give_back", label = "Give Everything Back", kind = "action", needs = "player",
      hidden = function() return on() or B.is_empty(state) end,
      help = "With the switch off: this save's safe and stored weapons back to you. Whatever would replace a weapon you carry stays stored.",
      run = function(ctx, p)
        if package.loaded.hard_way and package.loaded.hard_way.shared then return "Switch to single player first" end
        local moved = B.withdraw(state, cash_of(p), state.stash)
        if moved > 0 then add_cash(ctx, p, moved) end
        local given = 0
        for _, store in ipairs({ state.trunk, state.cache }) do
          for i = #store, 1, -1 do
            if #B.make_room((carried_list(p)), store[i].name, 0) == 0 and give(ctx, p, store[i], false) then
              table.remove(store, i)
              given = given + 1
            end
          end
        end
        L.save_file()
        return string.format("%s and %d Weapons Back; %d Still Stored", money(moved), given, #state.trunk + #state.cache)
      end },
  })
end

function L.install(menu)
  MENU = menu
  key_name = tostring(S("loadout_key", "G")):upper()
  view_key = tostring(S("loadout_view_key", "V")):upper()
  drop_key = tostring(S("loadout_drop_key", "G")):upper()
  reach = math.max(0.5, math.min(5, tonumber(S("loadout_reach", 2)) or 2))
  Y.view_key = view_key
  views = read_views() or TRUNK_VIEWS
  pad_name = tostring(S("loadout_pad", "RB+LEFT")):upper()
  pad_hold, pad_press = MENU.parse_combo(pad_name)
  if not pad_hold then
    pad_name = "RB+LEFT"
    pad_hold, pad_press = MENU.parse_combo(pad_name)
  end
  L.load_file()
  -- The game's fonts load here, and ours has to go with them: once the game is
  -- running the loader can't find its file (seen in play: it returns -1).
  wml.hook(0x82184068, function(ctx)
    ctx:call_original()
    log("the game is loading its fonts")
    L.load_font(ctx)
  end)
  -- The wheel: only while the mode's on, and never in its way if anything here fails.
  -- Six circles (B.wheel_layout): the game fills its table of places (0x8229CD70), then the
  -- weapons are put where they go; it then picks the one in your hand from the table as it is.
  -- The two hidden places are drawn at nothing (their alpha, +8 of the game's place table at
  -- 0x827B0248, 20 bytes a place), put back after; the stick on one of them means the bottom.
  local WHEEL_FILL, WHEEL_PLACES = 0x8229CD70, 0x827B0248
  local function six() return not broken and F and on() and r8(G.MULTIPLAYER) == 0 and r32(WHEEL_MODE) == 0 end
  local function off_hidden()
    local sel = r32(WHEEL_SELECTED)
    if B.WHEEL_HIDDEN[sel] and r32(WHEEL_ITEMS + sel * 4) == 0 then w32(WHEEL_SELECTED, 4) end
  end
  G.hook(WHEEL_FILL, function(ctx)
    ctx:call_original()
    if not six() then return end
    local ok, err = pcall(function()
      local items = {}
      for i = 0, 9 do
        local item = r32(WHEEL_ITEMS + i * 4)
        if item ~= 0 and item ~= 0xFFFFFFFF and G.pointer_ok(item) then
          local record = r32(item + 8)
          local namep = G.pointer_ok(record) and r32(record) or 0
          local ammo = r32(item + 16)
          local info = G.pointer_ok(ammo) and r32(ammo + 8) or 0
          items[#items + 1] = { at = i, item = item, flag = i < 8 and r8(WHEEL_PLACES + i * 20 + 16) or 0,
            name = G.pointer_ok(namep) and PROBE.cstring(namep) or "", class = G.pointer_ok(info) and r32(info + 100) or -1 }
        end
      end
      local where = B.wheel_layout(items)
      for i = 0, 9 do w32(WHEEL_ITEMS + i * 4, 0) end
      for i = 0, 7 do w8(WHEEL_PLACES + i * 20 + 16, 0) end
      w32(WHEEL_ITEMS, 0xFFFFFFFF)   -- (fists, on top)
      for _, it in ipairs(items) do
        local to = where[it.at]
        if to then
          w32(WHEEL_ITEMS + to * 4, it.item)
          if to < 8 then w8(WHEEL_PLACES + to * 20 + 16, it.flag) end
        end
      end
    end)
    if not ok then log("six circles: %s", tostring(err)) end
  end)
  G.hook(WHEEL_DRAW, function(ctx)
    local hidden
    if not broken and F and on() and r8(G.MULTIPLAYER) == 0 then
      wheel_clock = os.clock()
      local ok, err = pcall(wheel_strip, ctx)
      if not ok then log("wheel: %s", tostring(err)); UI.prompt = nil end
      if six() then
        hidden = {}
        for i in pairs(B.WHEEL_HIDDEN) do
          hidden[i] = rf(WHEEL_PLACES + i * 20 + 8)
          wml.write_f32(WHEEL_PLACES + i * 20 + 8, 0)
        end
        pcall(off_hidden)
      end
    end
    ctx:call_original()
    if hidden then for i, a in pairs(hidden) do wml.write_f32(WHEEL_PLACES + i * 20 + 8, a) end end
  end)
  G.hook(WHEEL_CLOSE, function(ctx)
    if wheel_clock then wheel_clock = nil; UI.prompt = nil end
    if six() then pcall(off_hidden) end
    ctx:call_original()
  end)
  -- A dropped weapon keeps its rounds: 0x82408190 makes the thing on the floor, and +220 is
  -- its ammo, where the game copies them itself in multiplayer.
  G.hook(0x82408190, function(ctx)
    -- Thrown a little way to your right, so you don't walk straight back over it: its
    -- record's place (+8), a hand's height up, and +0x10 so it isn't taken for a moment.
    if dropping then
      pcall(function()
        local rec, p = ctx:r(3) & 0xFFFFFFFF, G.player()
        if not G.pointer_ok(rec) or p == 0 then return end
        local x, y, z = to_your_right(p, dropping.throw or WEAPON_THROW)
        wml.write_f32(rec + 8, x); wml.write_f32(rec + 12, y + 0.6); wml.write_f32(rec + 16, z)
        w8(rec, r8(rec) | 0x10)
      end)
    end
    ctx:call_original()
    if not dropping then return end
    pcall(function()
      local item = ctx:r(3)
      local ammo = G.pointer_ok(item) and r32(item + 220) or 0
      if G.pointer_ok(ammo) and dropping.rounds >= 0 then
        w32(ammo + 16, dropping.rounds)
        w32(ammo + 20, dropping.reserve)
      end
    end)
  end)
  wml.hook(0x82207428, function(ctx)
    ctx:call_original()
    pcall(function()
      local buffer = r32(0x82B2FC28)
      if not G.pointer_ok(buffer) then return end
      saved_crc, saved_at = r32(buffer), os.clock()
      if broken or not (on() or not B.is_empty(state)) then return end
      B.snapshot(state, saved_crc, os.time())
      L.save_file()
    end)
  end)
  wml.hook(0x82203ED8, function(ctx)
    local buffer = ctx:r(3)
    local crc
    pcall(function() if G.pointer_ok(buffer) then crc = r32(buffer) end end)
    ctx:call_original()
    -- (the one that always trails a save isn't a load)
    if crc and not (crc == saved_crc and os.clock() - saved_at < 3) then pending_load = { crc = crc, at = os.clock() } end
  end)
  wml.hook(0x82202358, function(ctx)
    pcall(function()
      local p = G.player()
      if p ~= 0 and ctx:r(3) == p and on() and r8(G.MULTIPLAYER) == 0 then
        loss = { kind = "busted", cash = cash_of(p), at = os.clock() }
      end
    end)
    ctx:call_original()
  end)
  -- (the money counter is each HUD's own: the stash is shown at the safe)
  require("hud_layout")
end

-- For Locked Cars.
L.fonts = fonts
function L.picks() return state.picks or 0 end
function L.add_pick() state.picks = (state.picks or 0) + 1; L.save_file() end
function L.use_pick() state.picks = math.max(0, (state.picks or 0) - 1); state.pick_uses = 0; L.save_file() end
function L.wear_pick() local gone = B.wear_pick(state); L.save_file(); return gone end
function L.pick_snap_at(rand) return B.snap_at(rand or math.random, B.PICK_BREAK) end
function L.jim_snap_at(rand) return B.snap_at(rand or math.random, B.JIM_BREAK) end
function L.slim_jims() return state.jims or 0 end
function L.add_slim_jim() state.jims = (state.jims or 0) + 1; L.save_file() end
function L.use_slim_jim() state.jims = math.max(0, (state.jims or 0) - 1); state.jim_uses = 0; L.save_file() end
-- A car opened with one: true when it broke (8 uses, or the 15% chance on any use).
function L.wear_slim_jim() local gone = B.wear_slim_jim(state); L.save_file(); return gone end
function L.slim_jim_uses_left() return (state.jims or 0) > 0 and B.JIM_USES - (state.jim_uses or 0) or 0 end
function L.near_crib(ctx, x, z, radius)
  for _, crib in ipairs(CRIBS) do
    crib.safe_pos = crib.safe_pos or nav_pos(ctx, crib.safe)
    local s = crib.safe_pos
    if s and (s[1] - x) ^ 2 + (s[3] - z) ^ 2 < radius * radius then return true end
  end
  return false
end
-- For the tests.
function L.state() return state end
function L.set_state(s) state = s end
function L.target() return target end
function L.reset()
  broken, last_p, pending_load, new_game_check, loss, health_was = false, nil, nil, nil, nil, nil
  saved_crc, saved_at = nil, -100
  settle_until, target, request, pad_prev, tick, factor_was = 0, nil, false, 0, 0, 1
  if browsing and F then F.items.hide_hud.v = browsing.hud end
  browsing, police_team, hud_next = nil, nil, 0
  L.close_screen()
  screen_cursor, screen_status, status_until, screen_armed, pad_now, held = 1, nil, 0, false, 0, {}
  triggers_off, trigger_next = false, 0
  removing, stuck, rank, rank_next = {}, {}, {}, 0
  nearby, sweep_list, sweep_at, seen = {}, {}, 0, {}
  for _, crib in ipairs(CRIBS) do crib.safe_pos, crib.cache_pos = nil, nil end
  income_total, income_next = 0, 0
  view_index, banner, banner_until = 1, nil, 0
  notices, last_told = {}, nil
  loot, gang_teams, idle_due, idle_wait, idle_last, idle_playing = {}, nil, nil, nil, 0, nil
  preview, real_hand, just_moved, browse_cursor, browse_delay = nil, nil, false, nil, 25
  views = read_views() or TRUNK_VIEWS
  wheel_clock, drop_request, drop_prev = nil, nil, false
  UI.prompt = nil
end

return L
