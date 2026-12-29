-- SR Tweak Menu - Limited Weapons & Cash Storage: how its screens look, built
-- only from the game's own menu art (the pinstripe tribals of the completion
-- screen, the tattoo scroll, the fleur-de-lis rule, the gold selection bar) with
-- Compacta: Bold with a baked gold gradient for headings, Light for everything else.
--
-- Pure: gives back a list of draw ops for gameui.lua (and for the offline
-- preview, tools/preview_loadout.py, which draws these same ops to a PNG).
-- Layout units are the HUD's 1280 x 720. colour 128 is a picture's own colour.
--
-- One game font holds it all (tools/build_compacta_font.py): codes 32-126 are
-- Light, 128-191 are Bold in gold (code - 96 is the character), 192 up Bold in
-- white, 240 and 241 the money icons, 242 to 246 PlayStation's cross, circle, Share, triangle and
-- square, 247 the lockpick.

local Y = {}
local WHITE, GREY, DIM, GOLD = { 255, 255, 255, 255 }, { 205, 205, 205, 255 }, { 140, 140, 140, 255 }, { 255, 196, 64, 255 }
Y.CASH_ICON, Y.STASH_ICON, Y.PICK_ICON = string.char(240), string.char(241), string.char(247)
Y.JIM_FX = "b"       -- the Slim Jim in the carfx font (build_carfx_font.py); PICK_ICON stands in without it
Y.device = "xbox"   -- which buttons to name: "xbox", "playstation" or "keys"

-- A weapon's picture on the wheel (items_inventory.xtbl Bitmap).
Y.ICON = {
  beretta = "beretta", glock = "glock", magnum = "magnum", ["desert eagle"] = "deseagle", desert_eagle_gold = "deserteagleb",
  tec9 = "tek9", tec9b = "tec9b", mac10 = "mak10",
  pump_action_shotgun = "shotgun", twelve_gauge = "dbshotgun", spas12 = "spas12", spas12b = "spas12b",
  ak47 = "ak47", m16 = "m32", sniper_rifle = "sniper", rpg_launcher = "rpg", rpg_laser = "lrpg",
  knife = "knife", nightstick = "nitestik", tire_iron = "tireiron", pimpcane = "pimpcane", baseball_bat = "bat", pimp_slap = "pimpslap",
  chicken_bazooms = "ui_hud_inv_chicken", burgera = "ui_hud_inv_double", the_fist = "ui_hud_inv_burger", large_softdrink = "ui_hud_inv_soda",
}

local measure
-- measure(font, text) -> unscaled width.
function Y.use_fonts(m) measure = m end

-- The cell is 44 tall with its capitals 29.5 tall, their top 5 down.
local CAP, TOP = 29.5, 5
local function bold_text(s)
  return (s:upper():gsub(".", function(c)
    local code = c:byte()
    return (code >= 32 and code < 96) and string.char(code + 96) or c
  end))
end
Y.bold_text = bold_text
local WHITE_SET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 /.,-+&'"
local function white_text(s)
  return (s:upper():gsub(".", function(c)
    local at = WHITE_SET:find(c, 1, true)
    return at and string.char(191 + at) or c
  end))
end
Y.white_text = white_text

local function quad(ops, image, x, y, w, h, colour, extra)
  local op = { image = image, x = x, y = y, w = w, h = h, colour = colour }
  if extra then for k, v in pairs(extra) do op[k] = v end end
  ops[#ops + 1] = op
end
-- y is where the capitals' top goes; height is how tall they are.
-- kind: "bold", "white" or nil (light). Without the baked font (Y.native) the same
-- layout uses the game's own px_giant and px_thin, and the icons are left out.
local function shape(kind, s, height)
  if Y.native then
    local big = kind == "bold" or kind == "white"
    return big and "giant" or "thin", big and s:upper() or s, height / (big and 26 or 20), 4
  end
  local text = kind == "bold" and bold_text(s) or (kind == "white" and white_text(s) or s)
  return "compacta", text, height / CAP, TOP
end
local function width_of(kind, s, height)
  local font, text, size = shape(kind, s, height)
  return measure(font, text) * size
end
local function draw(ops, s, height, x, y, colour, align, kind)
  if Y.native and kind == "icon" then return 0 end
  local font, text, size, top = shape(kind ~= "icon" and kind or nil, s, height)
  local width = measure(font, text) * size
  if align == "center" then x = x - width / 2 elseif align == "right" then x = x - width end
  ops[#ops + 1] = { text = text, font = font, size = size, x = x, y = y - top * size, colour = colour or WHITE }
  return width
end
-- Compacta Bold and its gradient: headings. White leaves the baked colours alone.
local function bold(ops, s, height, x, y, align) return draw(ops, s, height, x, y, WHITE, align, "bold") end
-- Compacta Bold in white: the labels over things.
local function white(ops, s, height, x, y, align) return draw(ops, s, height, x, y, WHITE, align, "white") end
-- Compacta Light, flat: everything you read.
local function light(ops, s, height, x, y, colour, align) return draw(ops, s, height, x, y, colour or GREY, align) end
local function faint(a) return { 128, 128, 128, a } end

-- The big screens at 80%, around a point, so they don't take up the whole screen.
local SHRINK = 0.8
local function shrink(ops, cx, cy)
  for _, op in ipairs(ops) do
    op.x = cx + (op.x - cx) * SHRINK
    op.y = cy + (op.y - cy) * SHRINK
    if op.w then op.w, op.h = op.w * SHRINK, op.h * SHRINK end
    if op.size then op.size = op.size * SHRINK end
  end
  return ops
end

-- The frame every screen shares: the world dimmed, big pinstripe tribals either
-- side, the tattoo scroll behind the box, the menu's own box, edges and fleur.
local function chrome(ops, title, x, y, w, h)
  local cx = x + w / 2
  local fw, fh = 212 * 2.15, 150 * 2.15
  local fy = y + h / 2 - fh / 2
  quad(ops, "ui_comp_ornate_5", x - fw * 0.72, fy, fw, fh, faint(120))
  quad(ops, "ui_comp_ornate_5", x + w - fw * 0.28, fy, fw, fh, faint(120), { flip_h = true })
  quad(ops, "ui_menu_box_base_c", x, y, w, h, faint(232))
  local sw = math.min(w - 24, 252 * 2.6)
  local sh = sw * 96 / 252
  quad(ops, "px_menu_bg_ornate", cx - sw / 2, y + h / 2 - sh / 2, sw, sh, faint(120))
  quad(ops, "ui_menu_box_edge", x, y, w, 3)
  quad(ops, "ui_menu_box_edge", x, y + h - 3, w, 3, nil, { flip_v = true })
  quad(ops, "ui_menu_ornate_0", cx - 150, y - 28, 300, 56)
  quad(ops, "ui_menu_ornate_0", cx - 150, y + h - 28, 300, 56, nil, { flip_v = true })
  bold(ops, title, 36, cx, y + 32, "center")
  quad(ops, "ui_menu_hr", x + 24, y + 78, w - 48, 2)
  return cx
end

local function header(ops, s, cx, y, width)
  bold(ops, s, 22, cx, y - 1, "center")
  quad(ops, "ui_menu_hr", cx - width / 2, y + 26, width, 2)
end
local function white_header(ops, s, cx, y, width)
  white(ops, s, 22, cx, y - 1, "center")
  quad(ops, "ui_menu_hr", cx - width / 2, y + 26, width, 2)
end

local function row(ops, x, y, w, h, label, selected)
  if selected then quad(ops, "ui_menu_text_selected", x, y + 2, w, h - 4) end
  -- (white on the gold bar: the letters have black ink round them, so black would blot)
  light(ops, label, 21, x + 10, y + (h - 21) / 2, selected and WHITE or GREY)
end

-- The buttons at the foot of a screen, named for what you're playing with.
local function hint_set(accept, back)
  if Y.device == "keys" then return { { nil, "ENTER " .. accept }, { nil, "BACKSPACE " .. back }, { nil, "ARROWS MOVE" } } end
  if Y.device == "playstation" then
    if Y.native then return { { nil, "CROSS " .. accept }, { nil, "CIRCLE " .. back }, { "control_dpad", "MOVE" } } end
    return { { string.char(242), accept, true }, { string.char(243), back, true }, { "control_dpad", "MOVE" } }
  end
  return { { "a_button", accept }, { "b_button", back }, { "control_dpad", "MOVE" } }
end

-- The button that changes the view at the trunk.
local function view_hint()
  if Y.device == "keys" then return { nil, (Y.view_key or "V") .. " CHANGE VIEW" } end
  if Y.device == "playstation" then
    if Y.native then return { nil, "SHARE CHANGE VIEW" } end
    return { string.char(244), "CHANGE VIEW", true }
  end
  return { "control_back", "CHANGE VIEW" }
end
-- What smashes a window, for Y.prompts.
function Y.smash_glyph(key)
  if Y.device == "keys" then return key end
  if Y.device == "playstation" then
    if Y.native then return "SQUARE" end
    return { icon = string.char(246) }
  end
  return { picture = "x_button" }
end
-- What drops a weapon from the wheel, for Y.prompt: the button itself, or the key by name.
function Y.drop_glyph(key)
  if Y.device == "keys" then return key end
  if Y.device == "playstation" then
    if Y.native then return "TRIANGLE" end
    return { icon = string.char(245) }
  end
  return { picture = "y_button" }
end

-- On one line, or more if max_w says it won't fit.
local function button_hints(ops, hints, cx, y, max_w)
  local lines, line, total = {}, {}, 0
  for _, h in ipairs(hints) do
    local w = (h[1] and 28 or 0) + width_of(nil, h[2], 16) + 24
    if max_w and #line > 0 and total + w - 24 > max_w then
      lines[#lines + 1] = { line, total }
      line, total = {}, 0
    end
    line[#line + 1] = h
    total = total + w
  end
  lines[#lines + 1] = { line, total }
  for i, l in ipairs(lines) do
    local x, hy = cx - (l[2] - 24) / 2, y + (i - 1) * 26
    for _, h in ipairs(l[1]) do
      if h[3] then draw(ops, h[1], 19, x, hy + 1, WHITE, nil, "icon"); x = x + 28
      elseif h[1] then quad(ops, h[1], x, hy, 24, 25); x = x + 28 end
      x = x + light(ops, h[2], 16, x, hy + 4, GREY) + 24
    end
  end
end

local function footer(ops, accept, back, cx, x, y, w, h)
  quad(ops, "ui_menu_hr", x + 24, y + h - 66, w - 48, 2)
  button_hints(ops, hint_set(accept, back), cx, y + h - 56)
end

-- ----------------------------------------------------------------- the safe
-- view = { stash, cash, waiting, selected = "deposit_all" ... } (amounts as text, no $)
function Y.safe(view)
  local ops = {}
  local x, y, w, h = 300, 104, 680, 512
  local cx = chrome(ops, "Crib Safe", x, y, w, h)
  -- The two balances, each on a pinstripe, each with its own icon.
  local left, right = x + w * 0.27, x + w * 0.73
  local by = y + 88
  quad(ops, "ui_comp_ornate_3", left - 130, by + 2, 260, 84, faint(150))
  quad(ops, "ui_comp_ornate_3", right - 130, by + 2, 260, 84, faint(150))
  white(ops, "Stashed", 20, left, by + 4, "center")
  white(ops, "On Hand", 20, right, by + 4, "center")
  local function balance(cx2, icon, amount)
    local icon_w, amount_w = Y.native and 0 or width_of(nil, icon, 28), width_of("bold", amount, 28)
    local start = cx2 - (icon_w + 6 + amount_w) / 2
    draw(ops, icon, 28, start, by + 36, WHITE, nil, "icon")
    draw(ops, amount, 28, start + icon_w + 6, by + 36, WHITE, nil, "bold")
  end
  balance(left, Y.STASH_ICON, view.stash)
  balance(right, Y.CASH_ICON, view.cash)
  quad(ops, "ui_menu_hr", x + 24, by + 84, w - 48, 2)
  -- Deposit and withdraw, side by side.
  local cy = by + 98
  local col_w = (w - 76) / 2
  for _, col in ipairs({ { "Deposit", "deposit", x + 24 }, { "Withdraw", "withdraw", x + 52 + col_w } }) do
    header(ops, col[1], col[3] + col_w / 2, cy, col_w - 20)
    for i, amount in ipairs({ { "All", "all" }, { "$100", "100" }, { "$1,000", "1000" }, { "$10,000", "10000" } }) do
      row(ops, col[3], cy + 32 + (i - 1) * 32, col_w, 32, amount[1], view.selected == col[2] .. "_" .. amount[2])
    end
  end
  local ry = cy + 32 + 4 * 32 + 6
  quad(ops, "ui_menu_hr", x + 24, ry, w - 48, 2)
  -- (recovered weapons are the cache's business, not the safe's: not shown here)
  footer(ops, "ACCEPT", "CLOSE", cx, x, y, w, h)
  return shrink(ops, 640, 360)
end

-- ---------------------------------------------------------------- the slots
local function weapon_slot(ops, x, y, w, h, slot, selected)
  if selected then quad(ops, "ui_menu_text_selected", x, y + 2, w, h - 4)
  else quad(ops, "ui_menu_box_base_c", x, y + 2, w, h - 4, faint(150)) end
  local ink = selected and WHITE or nil
  local small = h <= 50
  if slot.tag then light(ops, slot.tag, small and 14 or 15, x + w - 10, y + (small and 5 or 9), ink or DIM, "right") end
  if not slot.name then
    quad(ops, "ui_comp_ornate_3", x + 8, y + (h - 28) / 2, 80, 28, faint(90))
    light(ops, "Empty", small and 17 or 20, x + 100, y + (h - (small and 17 or 20)) / 2, ink or DIM)
    return
  end
  local icon_h = h - 14
  -- (a weapon's picture is wide; food's is square, centred in the same space)
  local icon_w = icon_h * 84 / 64
  if slot.fx and Y.has_fx then
    -- (a picture of our own, from the carfx font: the Slim Jim's)
    ops[#ops + 1] = { text = slot.fx, font = "carfx", size = icon_h / 124, x = x + 6 + (icon_w - icon_h) / 2, y = y + 7, colour = WHITE }
  elseif slot.glyph then
    draw(ops, slot.glyph, icon_h * 0.72, x + 6 + (icon_w - icon_h) / 2, y + 7 + icon_h * 0.1, WHITE, nil, "icon")
  elseif slot.icon then
    if slot.square then quad(ops, slot.icon, x + 6 + (icon_w - icon_h) / 2, y + 7, icon_h, icon_h)
    else quad(ops, slot.icon, x + 6, y + 7, icon_w, icon_h) end
  end
  local tx = x + 14 + icon_w
  if small then
    light(ops, slot.name, 21, tx, y + 4, ink or WHITE)
    if slot.ammo then light(ops, slot.ammo, 17, tx, y + h - 21, ink or GOLD) end
    if slot.weight then light(ops, slot.weight, 16, x + w - 10, y + h - 20, ink or GREY, "right") end
    return
  end
  light(ops, slot.name, 22, tx, y + 8, ink or WHITE)
  if slot.ammo then light(ops, slot.ammo, 18, tx, y + h - 26, ink or GOLD) end
  if slot.weight then light(ops, slot.weight, 16, x + w - 10, y + h - 24, ink or GREY, "right") end
end

-- The weight you're carrying and what it costs your sprint.
local function weight_meter(ops, x, y, w, weight)
  bold(ops, "Carry Weight", 18, x, y)
  light(ops, weight.text, 20, x + w, y - 1, WHITE, "right")
  local by = y + 24
  quad(ops, "ui_menu_slide_base_deselected", x, by, w, 8)
  quad(ops, "ui_menu_slide_base_selected", x, by, w * math.max(0, math.min(1, weight.fraction)), 8)
  light(ops, weight.effect, 15, x, by + 15, GREY)
  if weight.parts then light(ops, weight.parts, 15, x, by + 33, GREY) end
end

-- ---------------------------------------------------------------- the trunk
-- view = { trunk = { slot ... }, carrying = { slot ... }, capacity = "2 / 4",
--          weight = { text, fraction, effect }, selected = { "trunk" | "carrying", index } }
-- slot = { name, ammo, icon, tag, weight } (no name: an empty slot)
local function two_columns(view, title, left_title, left_key)
  local ops = {}
  local x, y, w, h = 150, 66, 980, 588
  local cx = chrome(ops, title, x, y, w, h)
  local col_w = (w - 76) / 2
  local top = y + 90
  local slot_h = 66
  local left_x, right_x = x + 24, x + 52 + col_w
  white_header(ops, left_title, left_x + col_w / 2, top, col_w - 20)
  white_header(ops, "You Are Carrying", right_x + col_w / 2, top, col_w - 20)
  for i, slot in ipairs(view[left_key]) do
    local on = view.selected and view.selected[1] == left_key and view.selected[2] == i
    weapon_slot(ops, left_x, top + 32 + (i - 1) * (slot_h + 2), col_w, slot_h, slot, on)
  end
  for i, slot in ipairs(view.carrying) do
    local on = view.selected and view.selected[1] == "carrying" and view.selected[2] == i
    weapon_slot(ops, right_x, top + 32 + (i - 1) * (slot_h + 2), col_w, slot_h, slot, on)
  end
  weight_meter(ops, right_x + 4, top + 32 + 4 * (slot_h + 2) + 14, col_w - 8, view.weight)
  footer(ops, "TAKE / STORE", "CLOSE", cx, x, y, w, h)
  return ops, left_x, top, col_w, slot_h
end

-- A panel down one side (view.side: "left", or "right" for the views that have you on the
-- left), so the world stays in view. view.status is what just happened.
function Y.trunk(view)
  local ops = {}
  local right = view.side == "right"
  -- (taller with something found in this vehicle; centred, so it still fits)
  local found = view.found and #view.found or 0
  local w, h = 500, 704 + (found > 0 and 36 + found * 52 or 0)
  local y = 360 - h / 2
  local x = right and 1280 - 28 - w or 28
  local cx = x + w / 2
  quad(ops, "ui_menu_box_base_c", x, y, w, h, faint(205))
  local sw = w - 24
  quad(ops, "px_menu_bg_ornate", x + 12, y + h / 2 - sw * 48 / 252, sw, sw * 96 / 252, faint(100))
  quad(ops, "ui_menu_box_edge", x, y, w, 3)
  quad(ops, "ui_menu_box_edge", x, y + h - 3, w, 3, nil, { flip_v = true })
  quad(ops, "ui_menu_ornate_0", cx - 130, y - 22, 260, 48)
  quad(ops, "ui_menu_ornate_0", cx - 130, y + h - 26, 260, 48, nil, { flip_v = true })
  bold(ops, "Vehicle Trunk", 32, cx, y + 26, "center")
  quad(ops, "ui_menu_hr", x + 16, y + 64, w - 32, 2)
  local slot_h, gap = 50, 2
  local inner_x, inner_w = x + 16, w - 32
  local function section(title, key, top)
    white_header(ops, title, cx, top, inner_w - 20)
    for i, slot in ipairs(view[key]) do
      local on = view.selected and view.selected[1] == key and view.selected[2] == i
      weapon_slot(ops, inner_x, top + 30 + (i - 1) * (slot_h + gap), inner_w, slot_h, slot, on)
    end
    return top + 30 + #view[key] * (slot_h + gap)
  end
  local next_top = section("In The Trunk  " .. view.capacity, "trunk", y + 72)
  local found_top = next_top + 6
  if found > 0 then next_top = section("Found In This Vehicle", "found", next_top + 6) end
  next_top = section("You Are Carrying", "carrying", next_top + 6)
  weight_meter(ops, inner_x + 4, next_top + 6, inner_w - 8, view.weight)
  if view.status and view.status ~= "" then light(ops, view.status, 19, cx, next_top + 5, GOLD, "center") end
  local hints = hint_set("TAKE / STORE", "CLOSE")
  if view.can_view then hints[#hints + 1] = view_hint() end
  button_hints(ops, hints, cx, y + h - 64, w - 30)
  -- Your food slots are full: a small panel beside the food you found, level with it, to
  -- choose which kind goes back in the trunk for it. On the open side of the trunk panel.
  local sw_view = view.swap
  if sw_view then
    local pw = 340
    local rows = #sw_view.kinds
    local ph = 96 + rows * (slot_h + gap) + 58
    local px = right and x - 18 - pw or x + w + 18
    local row_y = found_top + 30 + (sw_view.index - 1) * (slot_h + gap)
    local py = math.max(24, math.min(720 - 24 - ph, row_y - 84))
    local pcx = px + pw / 2
    quad(ops, "ui_menu_box_base_c", px, py, pw, ph, faint(220))
    quad(ops, "ui_menu_box_edge", px, py, pw, 3)
    quad(ops, "ui_menu_box_edge", px, py + ph - 3, pw, 3, nil, { flip_v = true })
    quad(ops, "ui_menu_ornate_0", pcx - 90, py - 17, 180, 34)
    white_header(ops, "Food Slots Full", pcx, py + 16, pw - 40)
    light(ops, "Swap one for " .. sw_view.food, 17, pcx, py + 52, GREY, "center")
    for k, slot in ipairs(sw_view.kinds) do
      weapon_slot(ops, px + 12, py + 82 + (k - 1) * (slot_h + gap), pw - 24, slot_h, slot, sw_view.selected == k)
    end
    button_hints(ops, { hint_set("SWAP", "BACK")[1], hint_set("SWAP", "BACK")[2] }, pcx, py + ph - 44, pw - 24)
  end
  return shrink(ops, right and x + w or x, 360)
end

-- --------------------------------------------------------- the weapon cache
-- view = { cache = { slot ... (what's shown of the list) }, carrying, weight, selected,
--          more = "3 More" or nil }
function Y.cache(view)
  local ops, left_x, top, col_w, slot_h = two_columns(view, "Weapon Cache", "In The Cache", "cache")
  if view.more then
    light(ops, view.more, 16, left_x + col_w / 2, top + 32 + 5 * (slot_h + 2) + 4, GREY, "center")
  end
  -- (only when something went wrong: what went right, you can see)
  if view.status and view.status ~= "" then
    light(ops, view.status, 19, left_x + col_w / 2, top + 32 + 5 * (slot_h + 2) + 26, GOLD, "center")
  end
  return shrink(ops, 640, 360)
end

-- ---------------------------------------------------------------- the prompt
-- A strip of the menu's own box, with its edges and the fleur on top.
local function strip(ops, cx, y, w)
  quad(ops, "ui_menu_box_base_c", cx - w / 2, y, w, 40, faint(215))
  quad(ops, "ui_menu_box_edge", cx - w / 2, y, w, 3)
  quad(ops, "ui_menu_box_edge", cx - w / 2, y + 37, w, 3, nil, { flip_v = true })
  quad(ops, "ui_menu_ornate_0", cx - 100, y - 26, 200, 37)
end

-- In the world, low and centred where no HUD design puts anything. y: lower for the wheel.
-- list: { { key, words }, ... } side by side; key: its name, or { picture = the game's button }
-- or { icon = a baked one }.
function Y.prompts(list, at)
  local ops = {}
  local cx, y = 640, at or 566
  local cap, gap, apart = #list > 2 and 19 or 21, 10, #list > 2 and 24 or 34
  local total = 0
  for i, e in ipairs(list) do
    local glyph = type(e[1]) == "table" and e[1] or nil
    e.glyph, e.key_w, e.words_w = glyph, glyph and 28 or width_of("bold", e[1], cap), width_of("bold", e[2], cap)
    total = total + e.key_w + gap + e.words_w + (i > 1 and apart or 0)
  end
  strip(ops, cx, y, math.max(total + 72, 280))
  local x = cx - total / 2
  for _, e in ipairs(list) do
    if e.glyph and e.glyph.picture then quad(ops, e.glyph.picture, x, y + 6, 28, 28)
    elseif e.glyph then draw(ops, e.glyph.icon, 22, x + 2, y + 9, WHITE, nil, "icon")
    else bold(ops, e[1], cap, x, y + 11) end
    bold(ops, e[2], cap, x + e.key_w + gap, y + 11)
    x = x + e.key_w + gap + e.words_w + apart
  end
  return ops
end
function Y.prompt(key, words, at) return Y.prompts({ { key, words } }, at) end

-- The same strip with something to tell you, and no button.
function Y.banner(words, at)
  local ops = {}
  local cx, y = 640, at or 566
  local cap = 21
  local total = width_of("bold", words, cap)
  strip(ops, cx, y, math.max(total + 72, 280))
  bold(ops, words, cap, cx - total / 2, y + 11)
  return ops
end

-- ----------------------------------------------------------- the HUD's money
-- ------------------------------------------------- the lock and the ignition
-- A small pop-up, not a menu, made of the weapon wheel's own art: its disc, its LS stud (which
-- slides with your stick) and its ammo arcs, whose orange-yellow is the game's own gradient.
-- Two of the arc's quarters make a U that fills from left to right. The strip under it sits
-- where the door's prompt was, so the prompt seems to open into it.
local SWATCH = { 10, 8, 26, 14 }
local MINE, INK = { 128, 128, 128, 255 }, { 0, 0, 0, 225 }
-- Low in the middle, the same place on foot and in a car: enough to read and out of the way of the game.
local POP_X, POP_Y, RING, STRIP_Y = 640, 530, 100, 612
local CAR_POP_Y, CAR_STRIP_Y = POP_Y, STRIP_Y
local ARC_LEFT, ARC_BOTTOM = -3.15026641, -1.56204355   -- where the art's quarter starts and ends
local function poly(ops, a, b, c, d, colour)
  local x0, y0 = math.min(a[1], b[1], c[1], d[1]), math.min(a[2], b[2], c[2], d[2])
  local x1, y1 = math.max(a[1], b[1], c[1], d[1]), math.max(a[2], b[2], c[2], d[2])
  ops[#ops + 1] = { image = "px_swatch_color", part = SWATCH, x = x0, y = y0, w = x1 - x0, h = y1 - y0, colour = colour, points = { a, b, c, d } }
end
local function beam(ops, a, b, width, colour)
  local dx, dy = b[1] - a[1], b[2] - a[2]
  local length = math.sqrt(dx * dx + dy * dy)
  if length < 0.001 then return end
  local nx, ny = -dy / length * width / 2, dx / length * width / 2
  poly(ops, { a[1] + nx, a[2] + ny }, { b[1] + nx, b[2] + ny }, { a[1] - nx, a[2] - ny }, { b[1] - nx, b[2] - ny }, colour)
end
local function at_angle(cx, cy, degrees, r)
  local a = math.rad(degrees)
  return { cx + math.sin(a) * r, cy - math.cos(a) * r }
end
-- A triangular notch at an angle on the disc: its point in at radius tip, its base out at radius base,
-- half wide across. (The hotwire's marker: a slim bar read as a rectangle, not a notch.)
local function notch(ops, cx, cy, degrees, tip, base, half, colour)
  local a = math.rad(degrees)
  local px, py = math.cos(a), math.sin(a)               -- across the disc at that angle
  local t, b = at_angle(cx, cy, degrees, tip), at_angle(cx, cy, degrees, base)
  poly(ops, t, t, { b[1] - px * half, b[2] - py * half }, { b[1] + px * half, b[2] + py * half }, colour)
end
Y.notch = notch
-- A stretch of the arc, as triangles from its middle: the wheel's own way of showing part of it.
-- mirror draws the same stretch of the picture on the other side of the disc.
local function arc_part(ops, cx, cy, from, to, mirror)
  local slices = math.max(1, math.ceil(8 * math.abs(to - from) / (ARC_BOTTOM - ARC_LEFT)))
  local sign = mirror and -1 or 1
  for j = 0, slices - 1 do
    local a0, a1 = from + (to - from) * j / slices, from + (to - from) * (j + 1) / slices
    local u0, v0 = 0.5 + 0.5 * math.cos(a0), 0.5 - 0.5 * math.sin(a0)
    local u1, v1 = 0.5 + 0.5 * math.cos(a1), 0.5 - 0.5 * math.sin(a1)
    ops[#ops + 1] = { image = "radial_bar_fill", x = cx, y = cy, w = 1, h = 1, colour = { 128, 128, 128, 255 },
      points = { { cx, cy }, { cx, cy }, { cx + sign * (u0 - 0.5) * RING, cy + (v0 - 0.5) * RING }, { cx + sign * (u1 - 0.5) * RING, cy + (v1 - 0.5) * RING } },
      uv_points = { { 0.5, 0.5 }, { 0.5, 0.5 }, { u0, v0 }, { u1, v1 } } }
  end
end
-- The same art over the top of the disc, for the hotwire: from one angle to another (0 straight up,
-- 90 to the right), each side a mirror of the picture's quarter.
local function arc_over(ops, cx, cy, from, to)
  from, to = math.max(-89, from), math.min(89, to)
  local stops = { from }
  local n = math.max(2, math.ceil((to - from) / 8))
  for j = 1, n do
    local d = from + (to - from) * j / n
    if stops[#stops] < 0 and d > 0 then stops[#stops + 1] = 0 end
    stops[#stops + 1] = d
  end
  local function at(d)
    local a = math.rad(math.abs(d))
    local sign = d < 0 and -1 or 1
    -- (the picture's quarter runs from the bottom round to the left)
    return { cx + sign * math.sin(a) * RING / 2, cy - math.cos(a) * RING / 2 }, { 0.5 - 0.5 * math.sin(a), 0.5 + 0.5 * math.cos(a) }
  end
  for j = 1, #stops - 1 do
    local p0, uv0 = at(stops[j])
    local p1, uv1 = at(stops[j + 1])
    ops[#ops + 1] = { image = "radial_bar_fill", x = cx, y = cy, w = 1, h = 1, colour = { 128, 128, 128, 255 },
      points = { { cx, cy }, { cx, cy }, p0, p1 }, uv_points = { { 0.5, 0.5 }, { 0.5, 0.5 }, uv0, uv1 } }
  end
end
-- The disc, the U with so much of it filled, and the stud where your stick is. A stick needs no
-- telling which way it goes; the keyboard's A and D do.
-- o: progress, stick, strain, jitter.
local function pop_ring(ops, cx, cy, o)
  quad(ops, "radial_circle", cx - 47, cy - 47, 94, 94, faint(245))
  quad(ops, "radial_bar_empty", cx - RING / 2, cy - RING / 2, RING, RING)
  quad(ops, "radial_bar_empty", cx - RING / 2, cy - RING / 2, RING, RING, nil, { flip_h = true })
  local f = math.max(0, math.min(1, o.progress or 0))
  if f > 0 then arc_part(ops, cx, cy, ARC_LEFT, ARC_LEFT + (ARC_BOTTOM - ARC_LEFT) * math.min(1, f * 2), false) end
  if f > 0.5 then arc_part(ops, cx, cy, ARC_BOTTOM, ARC_BOTTOM + (ARC_LEFT - ARC_BOTTOM) * (f - 0.5) * 2, true) end
  local s = o.stick or 0
  local keys = Y.device == "keys"
  if keys then
    for side = -1, 1, 2 do
      draw(ops, side < 0 and "A" or "D", 18, cx + side * 68, cy - 9, s * side > 0.1 and WHITE or GREY, "center", "white")
    end
  end
  -- It reddens as it goes wrong, and shivers as you get close.
  local hot = math.floor(128 - 78 * math.max(0, math.min(1, o.strain or 0)) + 0.5)
  -- (o.under draws on the disc under the stick; o.knob = { dx, dy } puts the stick anywhere, not just side to side)
  if o.under then o.under(ops) end
  local kx, ky = o.knob and o.knob[1] or s * 20, o.knob and o.knob[2] or 0
  quad(ops, keys and "radial_stick_empty" or "hud_radial_stick_ls", cx - 29 + kx + (o.jitter or 0), cy - 29 + ky, 58, 58, { 128, hot, hot, 255 })
end
local GLINT_FRAMES = { 2, 3, 4, 5, 6, 7, 6, 5, 4, 3 }
-- The user's glint, if its font loaded.
local function glint(ops, x, y, size, t, alpha)
  if not Y.has_fx then return end
  -- (the star as it opens and closes: the first and last frames of it are all but empty)
  local frame = GLINT_FRAMES[math.floor((t or 0) * 12) % #GLINT_FRAMES + 1]
  ops[#ops + 1] = { text = string.char(65 + frame), font = "carfx", size = size / 124, x = x - size / 2, y = y - size / 2, colour = { 255, 255, 255, alpha or 255 } }
end
-- A button, named for what you're playing with. kind: "a", "b" or "x"; key is the keyboard's.
local PS_GLYPH, PS_NAME = { a = 242, b = 243, x = 246 }, { a = "CROSS", b = "CIRCLE", x = "SQUARE" }
local function pad_hint(kind, words, key)
  if Y.device == "keys" then return { nil, key .. " " .. words } end
  if Y.device == "playstation" then
    if Y.native then return { nil, PS_NAME[kind] .. " " .. words } end
    return { string.char(PS_GLYPH[kind]), words, true }
  end
  return { kind .. "_button", words }
end
-- The strip under it, as the prompts have: what you're doing, then its buttons.
local function pop_strip(ops, cx, y, left_w, left, hints)
  local hints_w = 0
  for _, h in ipairs(hints) do hints_w = hints_w + (h[1] and 28 or 0) + width_of(nil, h[2], 16) + 24 end
  hints_w = hints_w - 24
  local total = left_w + 26 + hints_w
  strip(ops, cx, y, math.max(total + 56, 200))
  left(cx - total / 2)
  if #hints > 0 then button_hints(ops, hints, cx - total / 2 + left_w + 26 + hints_w / 2, y + 8) end
end

-- How a pop-up leaves. The strip of words goes first, and then the ring has it to itself. Failed: it
-- shakes left and right, goes smoothly black and fades away. Started: it turns to the right like a
-- key, then the same. ops up to ring_end is the ring; text in it can't turn (the game's text call has
-- no angle), only move.
local STRIP_GONE = 0.15
Y.END_SECONDS = { started = 1.65, failed = 1.4 }
function Y.end_ticks(result) return math.ceil((Y.END_SECONDS[result] or 1) * 50) end
local function ramp(t, from, to) return math.max(0, math.min(1, (t - from) / (to - from))) end
local function settle(ops, ring_end, result, t, cx, cy, still)
  if not result then return ops end
  local strip_alpha = 1 - ramp(t, 0, STRIP_GONE)
  local r = math.max(0, t - STRIP_GONE)
  local dx, angle, black, alpha = 0, 0, 0, 1
  if result == "failed" then
    dx = 9 * math.sin(r * 38) * math.max(0, 1 - r / 0.6)
    black, alpha = ramp(r, 0.5, 0.85), 1 - ramp(r, 0.85, 1.2)
  else
    local k = math.min(1, r / 0.45)
    k = k * k * (3 - 2 * k)
    angle, dx = math.rad(24 * k), 6 * k
    black, alpha = ramp(r, 0.85, 1.15), 1 - ramp(r, 1.15, 1.45)
  end
  -- A plain bar (the search) doesn't shake or turn: it only goes black and fades.
  if still then dx, angle = 0, 0 end
  local c, s = math.cos(angle), math.sin(angle)
  local function moved(p)
    local ox, oy = p[1] - cx, p[2] - cy
    return { cx + ox * c - oy * s + dx, cy + ox * s + oy * c }
  end
  local function dim(k)
    local function f(v) return math.floor(v * (1 - black) + 0.5) end
    return { f(k[1]), f(k[2]), f(k[3]), math.floor(k[4] * alpha + 0.5) }
  end
  local out = {}
  for i, op in ipairs(ops) do
    if i > ring_end then
      if strip_alpha > 0 then
        local k = op.colour or { 128, 128, 128, 255 }
        op.colour = { k[1], k[2], k[3], math.floor(k[4] * strip_alpha + 0.5) }
        out[#out + 1] = op
      end
    else
      op.colour = dim(op.colour or { 128, 128, 128, 255 })
      if op.text then
        op.x = op.x + dx
      else
        local p = op.points or { { op.x, op.y }, { op.x + op.w, op.y }, { op.x, op.y + op.h }, { op.x + op.w, op.y + op.h } }
        op.points = { moved(p[1]), moved(p[2]), moved(p[3]), moved(p[4]) }
      end
      out[#out + 1] = op
    end
  end
  return out
end

-- view = { progress (0 to 1), strain (0 to 1), feel (0 to 1), stick (-1 to 1), t, picks, kick, result, status, fx }
-- (fx: the carfx picture in the strip, "a" the lockpick by default; the Slim Jim's is Y.JIM_FX)
function Y.lockpick(v)
  local ops = {}
  local t = v.t or 0
  local started = v.result == "started"
  local jitter = v.result and 0 or ((v.feel or 0) * 1.2 + (v.strain or 0) * 2.2) * math.sin(t * 70) + (v.kick and 3 or 0)
  pop_ring(ops, POP_X, POP_Y, { progress = started and 1 or v.progress, stick = v.stick, strain = v.strain, jitter = jitter })
  if started then glint(ops, POP_X, POP_Y, 160, 0.5 + t * 0.9) end
  local ring_end = #ops
  local words, count = v.status or "Pick Lock", tostring(v.picks or 0)
  local icon_w = Y.native and 0 or 36
  local count_w, words_w = width_of(nil, count, 20), width_of("bold", words, 20)
  local y = STRIP_Y
  pop_strip(ops, POP_X, y, icon_w + count_w + 12 + words_w, function(x)
    if Y.has_fx then ops[#ops + 1] = { text = v.fx or "a", font = "carfx", size = 38 / 124, x = x - 3, y = y + 1, colour = WHITE }
    else draw(ops, Y.PICK_ICON, 24, x, y + 6, WHITE, nil, "icon") end
    light(ops, count, 20, x + icon_w, y + 11, WHITE)
    bold(ops, words, 20, x + icon_w + count_w + 12, y + 11)
  end, { pad_hint("b", "CANCEL", "BACKSPACE") })
  return settle(ops, ring_end, v.result, t, POP_X, POP_Y)
end

-- The Slim Jim's own pop-up (2.6.120, look 2.6.121): the stick goes anywhere in the circle. At either end of the
-- stroke you're working along sits an arrow cut from the progress bar's own art (radial_bar_fill: the same orange,
-- two faces sampled from its bright and deep sides for a bevelled, chrome-like finish, a dark rim and a highlight
-- down the ridge). Round the disc, a soft white halo (carfx "c") goes from faint to full as you close in on the
-- spot and hold it (2.6.122), and stays full once locked. view = { progress, feel, sx, sy (the stick, up is +),
-- line (-1 to 1 is half a turn: 0 side to side, .5 up and down), touching, hover (0-1 to the lock), locked, t,
-- picks, kick, result, status, fx }
local JIM_ARROW_R, JIM_ARROW_LEN, JIM_ARROW_HALF = 33, 15, 7.5
-- a point of the bar's art: r across its band (.36 inner to .46 outer), at an angle round the picture's quarter
local function bar_uv(r, degrees)
  local a = math.rad(degrees)
  return { 0.5 + r * math.cos(a), 0.5 - r * math.sin(a) }
end
local function face(ops, p1, p2, p3, uv1, uv2, uv3, colour)
  ops[#ops + 1] = { image = "radial_bar_fill", x = p1[1], y = p1[2], w = 1, h = 1, colour = colour,
    points = { p1, p1, p2, p3 }, uv_points = { uv1, uv1, uv2, uv3 } }
end
-- an arrowhead at (x, y) pointing along (ux, uy), notched at the back as the radar's own arrow is
local function chrome_arrow(ops, x, y, ux, uy, alpha)
  local rx, ry = -uy, ux
  local function at(along, side, grow)
    local l, w = JIM_ARROW_LEN * (grow or 1), JIM_ARROW_HALF * (grow or 1)
    side = side or 0
    return { x + ux * along * l + rx * side * w, y + uy * along * l + ry * side * w }
  end
  local tip, left, right, notch = at(0.55), at(-0.45, -1), at(-0.45, 1), at(-0.2)
  -- the dark rim: the same shape a little bigger, behind
  local g = 1.28
  local rim = { 0, 0, 0, math.floor(alpha * 0.8) }
  poly(ops, at(0.58, 0, g), at(0.58, 0, g), at(-0.47, -1, g), at(-0.2, 0, g), rim)
  poly(ops, at(0.58, 0, g), at(0.58, 0, g), at(-0.2, 0, g), at(-0.47, 1, g), rim)
  -- the lit face (bright side of the band) and the shaded one (its deep side)
  face(ops, tip, left, notch, bar_uv(0.42, 200), bar_uv(0.37, 200), bar_uv(0.40, 205), { 150, 140, 128, alpha })
  face(ops, tip, notch, right, bar_uv(0.41, 250), bar_uv(0.43, 250), bar_uv(0.455, 248), { 112, 106, 100, alpha })
  -- the shine down the ridge
  poly(ops, tip, tip, at(-0.05, -0.12), at(-0.2), { 128, 128, 128, math.floor(alpha * 0.45) })
end
function Y.slimjim(v)
  local ops = {}
  local t = v.t or 0
  local started = v.result == "started"
  local jitter = v.result and 0 or ((v.feel or 0) * 1.2 * math.sin(t * 70) + (v.kick and 3 or 0))
  local sx, sy = v.sx or 0, v.sy or 0
  local r = math.sqrt(sx * sx + sy * sy)
  if r > 1 then sx, sy = sx / r, sy / r end
  local a = (v.line or 0) * math.pi / 2
  local ux, uy = math.cos(a), -math.sin(a)
  local under = nil
  if not v.result then
    under = function(o)
      -- feeling for it: faint far off, fuller as you close in, and filling to full over the hold that locks it;
      -- locked: full, breathing a little
      local near = math.max(0, math.min(1, v.feel or 0))
      local glow = v.locked and (0.88 + 0.12 * math.sin(t * 4))
        or math.max(0.06 + 0.5 * near, v.touching and (0.56 + 0.44 * (v.hover or 0)) or 0)
      if glow > 0.02 and Y.has_fx then
        o[#o + 1] = { text = "c", font = "carfx", size = 104 / 124, x = POP_X - 52, y = POP_Y - 52,
          colour = { 255, 255, 255, math.floor(255 * glow + 0.5) } }
      end
      local alpha = (v.locked or v.touching) and 255 or math.floor(190 + 65 * near)
      for side = -1, 1, 2 do
        chrome_arrow(o, POP_X + ux * side * JIM_ARROW_R, POP_Y + uy * side * JIM_ARROW_R, ux * side, uy * side, alpha)
      end
    end
  end
  pop_ring(ops, POP_X, POP_Y, { progress = started and 1 or v.progress, jitter = jitter, knob = { sx * 22, -sy * 22 }, under = under })
  if started then glint(ops, POP_X, POP_Y, 160, 0.5 + t * 0.9) end
  local ring_end = #ops
  local words, count = v.status or "Slim Jim", tostring(v.picks or 0)
  local icon_w = Y.native and 0 or 36
  local count_w, words_w = width_of(nil, count, 20), width_of("bold", words, 20)
  local y = STRIP_Y
  pop_strip(ops, POP_X, y, icon_w + count_w + 12 + words_w, function(x)
    if Y.has_fx then ops[#ops + 1] = { text = v.fx or Y.JIM_FX, font = "carfx", size = 38 / 124, x = x - 3, y = y + 1, colour = WHITE }
    else draw(ops, Y.PICK_ICON, 24, x, y + 6, WHITE, nil, "icon") end
    light(ops, count, 20, x + icon_w, y + 11, WHITE)
    bold(ops, words, 20, x + icon_w + count_w + 12, y + 11)
  end, { pad_hint("b", "CANCEL", "BACKSPACE") })
  return settle(ops, ring_end, v.result, t, POP_X, POP_Y)
end

local function glyph_of(kind, key)
  if Y.device == "keys" then return key end
  if Y.device == "playstation" then
    if Y.native then return PS_NAME[kind] end
    return { icon = string.char(PS_GLYPH[kind]) }
  end
  return { picture = kind .. "_button" }
end

-- In the driver's seat of a car that isn't started: whatever's left to try. (Y gets you out, as ever.)
-- view = { can_hotwire, can_search, status }
function Y.ignition(v)
  local list = {}
  if v.can_hotwire then list[#list + 1] = { glyph_of("a", "ENTER"), "Hotwire" } end
  if v.can_search then list[#list + 1] = { glyph_of("x", "X"), "Search For Keys" } end
  local ops = #list > 0 and Y.prompts(list, CAR_STRIP_Y) or Y.banner("You Can't Start This Car", CAR_STRIP_Y)
  if v.status then light(ops, v.status, 19, 640, CAR_STRIP_Y - 50, GOLD, "center") end
  return ops
end

-- view = { x, centre, width (-1 to 1), progress, slip (0 to 1), touching, t, stick, result, status }
function Y.hotwire(v)
  local ops = {}
  local cx, cy, t = POP_X, CAR_POP_Y, v.t or 0
  local slip = v.slip or 0
  local started = v.result == "started"
  local jitter = v.result and 0 or ((v.touching and math.sin(t * 70) * 0.8 or 0) + slip * 1.6 * math.sin(t * 60))
  pop_ring(ops, cx, cy, { progress = started and 1 or v.progress, stick = v.stick, strain = v.result == "failed" and 1 or slip, jitter = jitter })
  quad(ops, "radial_bar_empty", cx - RING / 2, cy - RING / 2, RING, RING, nil, { flip_v = true })
  quad(ops, "radial_bar_empty", cx - RING / 2, cy - RING / 2, RING, RING, nil, { flip_v = true, flip_h = true })
  if started then
    -- All the way round, and the glint over the whole of it.
    arc_over(ops, cx, cy, -89, 89)
    glint(ops, cx, cy, 160, 0.5 + t * 0.9)
  else
    -- The bar to keep on: the game's own orange, where the live wire is.
    local half, centre = (v.width or 0.2) * 80, (v.centre or 0) * 80
    arc_over(ops, cx, cy, centre - half, centre + half)
    for _, edge in ipairs({ centre - half, centre + half }) do
      if edge > -88 and edge < 88 then beam(ops, at_angle(cx, cy, edge, 40), at_angle(cx, cy, edge, 51), 2, INK) end
    end
    -- Yours, and the glint when it's on.
    local mine = (v.x or 0) * 80
    notch(ops, cx, cy, mine, 36, 57, 8, INK)
    notch(ops, cx, cy, mine, 39, 55, 5.5, MINE)
    if v.touching and not v.result then
      local at = at_angle(cx, cy, mine, 46)
      glint(ops, at[1], at[2], 96, t)
    end
  end
  local ring_end = #ops
  local words = v.status or "Hotwire"
  local y = CAR_STRIP_Y
  local icon_w = (v.fx and Y.has_fx) and 40 or 0     -- (the Slim Jim shows its picture: carfx "b")
  pop_strip(ops, cx, y, icon_w + width_of("bold", words, 20), function(x)
    if icon_w > 0 then ops[#ops + 1] = { text = v.fx, font = "carfx", size = 38 / 124, x = x - 3, y = y + 1, colour = WHITE } end
    bold(ops, words, 20, x + icon_w, y + 11)
  end, {})
  return settle(ops, ring_end, v.result, t, cx, cy)
end

-- The search: a bar in the menu's own slider art, filling from left to right, 0 to 100.
-- view = { progress, t, result, status }
function Y.search(v)
  local ops = {}
  local t = v.t or 0
  local f = math.max(0, math.min(1, v.progress or 0))
  local y = CAR_STRIP_Y
  local bw, bh = 240, 10
  local bx, by = POP_X - bw / 2, y - 40
  quad(ops, "ui_menu_slide_base_border", bx - 2, by - 2, bw + 4, bh + 4)
  quad(ops, "ui_menu_slide_base_deselected", bx, by, bw, bh)
  quad(ops, "ui_menu_slide_base_selected", bx, by, bw * f, bh)
  bold(ops, string.format("%d%%", math.floor(f * 100 + 0.5)), 20, POP_X, by - 25, "center")
  if v.result == "started" then glint(ops, bx + bw * f, by + bh / 2, 130, 0.5 + t * 0.9) end
  local ring_end = #ops
  local words = v.status or "Searching For Keys"
  local icon_w = (v.fx and Y.has_fx) and 40 or 0     -- (the Slim Jim shows its picture: carfx "b")
  pop_strip(ops, POP_X, y, icon_w + width_of("bold", words, 20), function(x)
    if icon_w > 0 then ops[#ops + 1] = { text = v.fx, font = "carfx", size = 38 / 124, x = x - 3, y = y + 1, colour = WHITE } end
    bold(ops, words, 20, x + icon_w, y + 11)
  end, {})
  return settle(ops, ring_end, v.result, t, POP_X, by + bh / 2, true)
end

-- A message on a screen ("Deposited $100"), above the buttons.
function Y.status(ops, text, x, y)
  light(ops, text, 15, x or 640, y or 490, GOLD, "center")
end

return Y
