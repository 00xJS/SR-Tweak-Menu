-- CONTINUE, as in Saints Row 2: the newest save, straight from the main menu, the first row. It goes
-- in right before the list is finished (0x8228CAD8, called from the main menu's builder) and is moved
-- to the top once the host has put its own rows in (JOIN CO-OP third, QUIT GAME last). The game and
-- the host keep their row numbers, so on A they are shown the row the way they know it. The text is
-- the game's own (CONTROL_CONTINUE).
local G = require("game")
local read_u8, read_u16, read_u32 = wml.read_u8, wml.read_u16, wml.read_u32
local write_u8, write_u16, write_u32 = wml.write_u8, wml.write_u16, wml.write_u32
local ADD_ROW, SELECT_ROW = 0x8228BAB0, 0x8228BE98
local LIST_MENU, STRING_OF, CONFIRM = 0x8370DDC4, 0x8251EBC8, 0x8216FCA0
-- The page of the main menu (its table is 0x8205ECB0) keeps the game's row at +8. 0x82816CC0 is the
-- logo over the list, with its height at +8: writing a row there put the list on top of the logo.
local PAGE, PAGE_TABLE, GAME_ROWS = 0x8281650C, 0x8205ECB0, 7
local function note_row(row) if read_u32(PAGE) == PAGE_TABLE then write_u16(PAGE + 8, row) end end
-- What the game's own A looks at: two bytes for each of the four pads.
local PAD_BYTES, PAD_STRIDE, PAD_A = 0x832BAAE8, 584, { 24, 360 }
local had_save = wml.mod_folder .. "/continue.saved"
local more = { row = nil, first = true, built = 0 }
-- Whether the last load list had something to load (the front end does not know before it opens).
local function note_saves(found)
  if more.found == found then return end
  more.found = found
  if found then local f = io.open(had_save, "w") if f then f:write("1\n"); f:close() end
  else os.remove(had_save) end
end
local function add_continue(ctx)
  more.row = nil
  local menu = read_u32(LIST_MENU)
  if not G.pointer_ok(menu) then return end
  local text = G.call(ctx, STRING_OF, { G.cstr(ctx, "CONTROL_CONTINUE"), 0 })
  if not G.pointer_ok(text) then return end
  local row = read_u16(menu + 58)
  G.call(ctx, ADD_ROW, { text, 0, 0, 0xFFFFFFFF, 1, 0 })
  if read_u16(menu + 58) == row + 1 then more.row = row end
end
-- The list while Continue is its first row, and how many rows it has.
local function list_menu()
  local menu = more.top and read_u32(LIST_MENU) or 0
  if not G.pointer_ok(menu) then return nil end
  local rows = read_u16(menu + 58)
  if rows ~= more.top then return nil end
  return menu, rows
end
-- A row as the host counts them (it put them in with Continue still further down), and the game's own number.
local function host_row(row, rows) return row == rows - 1 and row or row - 1 end
local function game_row(row, rows)
  if row == 0 then return 0 end
  local r = host_row(row, rows)
  if rows == GAME_ROWS + 3 then
    if r == 2 then return 0xFFFF end
    return r > 2 and r - 1 or r
  end
  return r
end
-- Rows follow each other through node +4, node +0 points back, menu +0 is the first (sub_8228BAB0).
local function to_top(ctx)
  more.top, more.built = nil, more.built + 1
  local menu = more.row and read_u32(LIST_MENU) or 0
  if not G.pointer_ok(menu) then return end
  local rows = read_u16(menu + 58)
  local at = more.row + (rows == GAME_ROWS + 3 and 1 or 0)
  local head = read_u32(menu)
  if rows < GAME_ROWS + 1 or rows > GAME_ROWS + 3 or not G.pointer_ok(head) then return end
  local node = head
  for _ = 1, at do node = read_u32(node + 4); if not G.pointer_ok(node) then return end end
  local before, after, last = read_u32(node), read_u32(node + 4), read_u32(head)
  if not (G.pointer_ok(before) and G.pointer_ok(after) and G.pointer_ok(last)) then return end
  write_u32(before + 4, after); write_u32(after, before)
  if last == node then last = before end
  write_u32(last + 4, node); write_u32(node, last)
  write_u32(node + 4, head); write_u32(head, node)
  write_u32(menu, node)
  local mine = read_u8(menu + 64 + at)
  for i = at, 1, -1 do write_u8(menu + 64 + i, read_u8(menu + 63 + i)) end
  write_u8(menu + 64, mine)
  more.top = rows
  -- Where the cursor was, or on Continue: the first time when there is something to continue, as in
  -- Saints Row 2, and when it was left there.
  local row = read_u16(menu + 62)
  row = row < at and row + 1 or row
  if more.first then
    more.first = false
    local f = io.open(had_save, "r")
    if f then f:close(); more.on = true end
  end
  if more.on then row = 0 end
  G.call(ctx, SELECT_ROW, { row })
  note_row(game_row(row, rows))
end
local function on_continue()
  local menu = list_menu()
  return menu ~= nil and read_u16(menu + 62) == 0
end
local function pad_a()
  for i = 0, 3 do
    for _, o in ipairs(PAD_A) do if read_u8(PAD_BYTES + i * PAD_STRIDE + o) ~= 0 then return true end end
  end
  return false
end
-- A on it: a pad, or Enter and the mouse.
local function pressed(ctx) return pad_a() or (G.call(ctx, CONFIRM) & 255) ~= 0 end
-- The menu's own update, with the rows numbered the way the game and the host know them.
local function menu_update(ctx)
  local menu, rows = list_menu()
  if not menu then return ctx:call_original() end
  local row, built = read_u16(menu + 62), more.built
  local a = pad_a()
  if row == 0 then
    -- A belongs to Continue here: the game would take it for its first row, New Game.
    local held = {}
    if a then
      for i = 0, 3 do for _, o in ipairs(PAD_A) do
        local at = PAD_BYTES + i * PAD_STRIDE + o
        held[at] = read_u8(at); write_u8(at, 0)
      end end
    end
    ctx:call_original()
    for at, v in pairs(held) do write_u8(at, v) end
  elseif row < rows and (a or (G.call(ctx, CONFIRM) & 255) ~= 0) then
    local shown = host_row(row, rows)
    write_u16(menu + 62, shown); note_row(game_row(row, rows))
    ctx:call_original()
    if more.built == built and read_u32(LIST_MENU) == menu and read_u16(menu + 62) == shown then write_u16(menu + 62, row) end
  else ctx:call_original() end
  menu, rows = list_menu()
  if not menu then return end
  row = read_u16(menu + 62)
  if row >= rows then return end
  more.on = row == 0
  note_row(game_row(row, rows))
end
return { note_saves = note_saves, add = add_continue, to_top = to_top, on = on_continue, pressed = pressed, update = menu_update }
