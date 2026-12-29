-- By itsMJQ (SR Tweak Menu 1.1 to 1.9.11).
-- SR Tweak Menu - drawing with the game's own interface.
--
-- The game draws its HUD and menus in one 2D pass (0x82200700: the HUD,
-- then its debug text). Hooked here, after that pass, the menu draws on top
-- with the same pieces the pause menu uses: its fonts (px_thin for lists,
-- px_giantvar for headings), the pictures on the HUD sheets (the gold
-- selection bar, the dark menu box, the fleur-de-lis ornaments, the scroll
-- bar, the A / B / LB / RB buttons), and its sounds (SYS_MENU_SCROLL ...).
--
-- menu.lua builds a list of things to draw each update (UI.frame); every
-- frame the pass draws the latest list. Positions are in 1280 x 720 units,
-- placed on screen the way the HUD places its own (the HUD's scale and
-- offset at 0x82FFB4E8..F4).
--
-- Text: 0x8264EAA8(r5 UTF-16 text, f1 x, f2 y, f3 size, r7 font, r8 clip),
-- in the colour 0x8263E7D8(r, g, b, a) set last; 0x8264EF48(&w, &h, text,
-- -1, font) measures. Fonts are numbers the game keeps at 0x827D6D10.. once
-- loaded (0x82184068), records at 0x832B61D0 (+20 line height).
-- Pictures: the HUD picture table (0x82FF5EC8, 20 bytes: sheet, x, y, w, h)
-- gives the sheet and rectangle; the sheet's texture (0x82FFAEC8 + 8 * sheet,
-- +4) and its size (texture records at *0x832B6024, 20 bytes, +4 -> +4/+6)
-- give the corners. Drawn the way 0x8227E720 does it: texture
-- (0x8263E960), clip (0x82641370), a quad from 0x82641418(4, 0) - four
-- vertices of 28 bytes: x, y at +0, colour (A R G B, 128 = as painted) at
-- +16, u, v at +20 - then 0x826414E8.

local G = require("game")
local UI = { frame = nil, overlay = nil, ok = true }

local read_u8, read_u16, read_u32, read_f32 = wml.read_u8, wml.read_u16, wml.read_u32, wml.read_f32
local write_u32, write_f32 = wml.write_u32, wml.write_f32

local PASS_2D = 0x82200700
local TEXT, MEASURE, COLOR = 0x8264EAA8, 0x8264EF48, 0x8263E7D8
local FONT_SLOT = { thin = 0x827D6D1C, thin_outline = 0x827D6D20, giant = 0x827D6D14, giant_outline = 0x827D6D10, giant2 = 0x827D6D18 }
local FONTS = 0x832B61D0
local BMP_INFO, BMP_COUNT = 0x82FF5EC8, 0x8370DD60
local SHEETS = 0x82FFAEC8
local TEX_TABLE, TEX_COUNT = 0x832B6024, 0x832B61CC
local SET_TEXTURE, PRIM_CLIP, PRIM_BEGIN, PRIM_END = 0x8263E960, 0x82641370, 0x82641418, 0x826414E8
local SCALE_X, SCALE_Y, OFFSET_X, OFFSET_Y = 0x82FFB4E8, 0x82FFB4EC, 0x82FFB4F0, 0x82FFB4F4
local BITMAP_FIND, BITMAP_TABLE = 0x82643430, 0x82816484
-- Where the pause menu keeps the ids it looked up for its sounds.
UI.SOUND = { scroll = 0x827B05B0, lr = 0x827B05B4, select = 0x827B05B8, back = 0x827B05BC, okay = 0x827B05C0,
             yes = 0x827B05C4, no = 0x827B05C8, purchase = 0x827B05CC, resume = 0x827B05D0, quit = 0x827B05D4,
             pause = 0x827B05D8, unpause = 0x827B05DC }
local PLAY_SOUND = 0x82287FC0

local function s32(v) return v >= 0x80000000 and v - 0x100000000 or v end

-- Screen placement of the 1280 x 720 layout: the HUD's scale, from the top
-- left corner (the two words after the scale aren't a top-left offset: with
-- them the menu sat at the bottom of the screen). Logged once to check.
local logged_screen = false
local function screen()
  local sx, sy = read_f32(SCALE_X), read_f32(SCALE_Y)
  local s = math.max(sx, sy)
  if not (s > 0.1 and s < 20) then s = 1 end
  if not logged_screen then
    logged_screen = true
    wml.log(string.format("menu (game look): HUD scale %.3f x %.3f, words after it %d, %d", sx, sy, s32(read_u32(OFFSET_X)), s32(read_u32(OFFSET_Y))))
  end
  return s, 0, 0
end

-- Pictures by name, once the HUD has them.
local bitmaps = {}
function UI.bitmap(ctx, name)
  local h = bitmaps[name]
  if h == nil then
    h = G.call(ctx, BITMAP_FIND, { BITMAP_TABLE, G.cstr(ctx, name, 0) }) & 0xFFFF
    if h == 0xFFFF or h >= read_u32(BMP_COUNT) then return nil end
    bitmaps[name] = h
  end
  return h
end

local function font(name)
  if type(name)=="number" then return name end
  -- (the baked Compacta font, loaded by loadout.lua; nothing drawn if it isn't there)
  if name == "compacta" then return UI.compacta end
  if name == "carfx" then return UI.carfx end
  local f = read_u32(FONT_SLOT[name] or FONT_SLOT.thin)
  if f >= 0x80000000 or f > 64 then return nil end
  return f
end
function UI.line_height(name)
  if name=="e3_white" then return 35 end
  local f = font(name)
  local rec = f and read_u32(FONTS + f * 4)
  if not rec or not G.pointer_ok(rec) then return 20 end
  local h = read_u16(rec + 20)
  return (h > 0 and h < 200) and h or 20
end

-- Widths of strings in a font (unscaled), remembered.
local widths = {}
function UI.width(ctx, name, s)
  if name=="e3_white" then return require("e3_font").width(s) end
  local key = tostring(name) .. "\0" .. s
  local w = widths[key]
  if w then return w end
  local f = font(name)
  if not f or not ctx then return #s * 9 end
  local out = G.buffer(ctx, 0)
  G.call(ctx, MEASURE, { out, out + 4, G.wstr(ctx, s), 0xFFFFFFFF, f })
  w = read_u32(out)
  if w > 4000 then w = #s * 9 end
  widths[key] = w
  return w
end

local function colour_byte(v,default)
 v=tonumber(v) or default or 0
 if v~=v then return 0 end
 return math.floor(math.max(0,math.min(255,v))+.5)
end
local function set_colour(ctx, c)
  G.call(ctx, COLOR, { colour_byte(c[1]), colour_byte(c[2]), colour_byte(c[3]), colour_byte(c[4],255) })
end

-- Native bitmap wrappers mutate the draw flags at 82839AA0. Never borrow
-- that mutable descriptor for custom pictures/text.
-- Use the original stock descriptor, before native wrappers set its 0x10 bit.
local function draw_descriptor(ctx)
  local p=G.buffer(ctx,1)+0x3E0
  write_u32(p,0x0FF00005);write_u32(p+4,0x20)
  return p
end

-- Save the engine's complete state touched by our 2D drawing. Restore through
-- the engine setters so its cached state and queued GPU commands agree.
function UI.with_state(ctx,fullscreen,draw)
  local dc=G.call(ctx,0x8263D818,{})
  if not G.pointer_ok(dc) then return draw() end
  local saved={}
  for _,off in ipairs({44,48,52,56,60,64,68,80,84,88,92}) do saved[off]=read_u32(dc+off) end
  if fullscreen then
    local width,height=read_u32(dc),read_u32(dc+4)
    if width>0 and height>0 then G.call(ctx,0x8263E210,{0,0,width,height}) end
  end
  local ok,err=pcall(draw)
  local p=G.buffer(ctx,1)+0x3D0
  write_u32(p,saved[44]);write_u32(p+4,saved[48])
  G.call(ctx,PRIM_CLIP,{p})
  G.call(ctx,SET_TEXTURE,{saved[68]})
  local colour={}
  for i=1,4 do
    local value=string.unpack('>f',string.pack('>I4',saved[48+i*4]))
    colour[i]=math.floor(math.max(0,math.min(1,value))*255+.5)
  end
  G.call(ctx,COLOR,colour)
  -- Keep the original float values, too; the setter accepts only integers.
  for _,off in ipairs({52,56,60,64}) do write_u32(dc+off,saved[off]) end
  G.call(ctx,0x8263E210,{saved[80],saved[88],saved[84],saved[92]})
  if not ok then error(err) end
end

local function draw_text(ctx, op, s, ox, oy)
  if type(op.text)~="string" or op.text=="" or op.text:find("%z") or not (op.size and op.size>0 and op.size<100)
    or not (op.x and op.y and math.abs(op.x)<16384 and math.abs(op.y)<16384) then return end
  if op.font=="e3_white" then UI.draw(ctx,require("e3_font").build(op));return end
  local f = font(op.font)
  if not f or op.text == "" then return end
  local x=op.x
  if op.tag=='obj_example' or op.tag=='obj_colour' then
    local left=UI.width(ctx,op.font,'This is an ')*op.size
    local right=UI.width(ctx,op.font,'example.')*op.size
    x=x-(left+right)/2+(op.tag=='obj_colour' and left or 0)
  end
  if op.align=="center" then x=x-UI.width(ctx,op.font,op.text)*op.size/2 end
  set_colour(ctx, op.colour)
  G.call(ctx, TEXT, { 0, 0, G.wstr(ctx, op.text), 0, f, draw_descriptor(ctx) }, { ox + x * s, oy + op.y * s, op.size * s })
end

-- A picture (or part of one) stretched over a rectangle, optionally flipped.
local function draw_quad(ctx, op, s, ox, oy)
  if op.tag and op.tag:find('shadow',1,true) and read_u32(0x835E0B5C)>30000 then return end
  local h = op.bitmap or (op.image and UI.bitmap(ctx, op.image))
  if not h then return end
  if h == 0xFFFF or h >= read_u32(BMP_COUNT) then return end
  local e = BMP_INFO + h * 20
  local sheet = read_u32(e)
  if sheet > 64 then return end
  local tex = read_u32(SHEETS + sheet * 8 + 4)
  if tex >= read_u32(TEX_COUNT) then return end
  local rec = read_u32(read_u32(TEX_TABLE) + tex * 20 + 4)
  if not G.pointer_ok(rec) then return end
  local tw, th = read_u16(rec + 4), read_u16(rec + 6)
  if tw == 0 or th == 0 then return end
  local bx, by, bw, bh = read_u32(e + 4), read_u32(e + 8), read_u32(e + 12), read_u32(e + 16)
  -- A part of the picture (op.part = { x, y, w, h } in its pixels).
  if op.part then bx, by, bw, bh = bx + op.part[1], by + op.part[2], op.part[3], op.part[4] end
  local u0, v0, u1, v1 = bx / tw, by / th, (bx + bw) / tw, (by + bh) / th
  if op.flip_v then v0, v1 = v1, v0 end
  if op.flip_h then u0, u1 = u1, u0 end
  local x0, y0 = ox + op.x * s, oy + op.y * s
  local x1, y1 = x0 + op.w * s, y0 + op.h * s
  local c = op.colour or { 128, 128, 128, 255 }
  local function argb_of(k) return (colour_byte(k[4],255) << 24) | (colour_byte(k[1]) << 16) | (colour_byte(k[2]) << 8) | colour_byte(k[3]) end
  local argb = argb_of(c)
  -- (op.colours: one per corner - top left, top right, bottom left, bottom
  -- right - for a gradient across the quad)
  local per = op.colours
  G.call(ctx, SET_TEXTURE, { tex })
  G.call(ctx, PRIM_CLIP, { draw_descriptor(ctx) })
  local vb = G.call(ctx, PRIM_BEGIN, { 4, 0 })
  if vb == 0 or not G.pointer_ok(vb) then
    if not UI.buffer_warning then
      UI.buffer_warning=true
      wml.log('UI allocation failed: queued bytes='..tostring(read_u32(0x835E0B5C))..'; commands='..tostring(read_u32(0x835CD2D8)))
    end
    return
  end
  local corners = { { x0, y0, u0, v0 }, { x1, y0, u1, v0 }, { x0, y1, u0, v1 }, { x1, y1, u1, v1 } }
  if op.points then
    for i, pt in ipairs(op.points) do
      corners[i][1], corners[i][2] = ox + pt[1] * s, oy + pt[2] * s
    end
  end
  -- Normalized coordinates within this bitmap, for clipping native circular
  -- ammo art to an angular fraction without changing the sprite's shape.
  if op.uv_points then
    for i,uv in ipairs(op.uv_points) do
      corners[i][3],corners[i][4]=u0+(u1-u0)*uv[1],v0+(v1-v0)*uv[2]
    end
  end
  for i, v in ipairs(corners) do
    local a = vb + (i - 1) * 28
    write_f32(a, v[1]); write_f32(a + 4, v[2])
    write_u32(a + 16, per and argb_of(per[i]) or argb)
    write_f32(a + 20, v[3]); write_f32(a + 24, v[4])
  end
  G.call(ctx, PRIM_END, {})
end

-- Used by optional HUD layouts as well as the menu. Preflight before hiding
-- any native HUD: a valid name alone does not mean its texture is loaded.
function UI.bitmap_ready(h)
  if not h or h < 0 or h == 0xFFFF or h >= read_u32(BMP_COUNT) then return false end
  local sheet = read_u32(BMP_INFO + h * 20)
  if sheet > 64 then return false end
  local tex = read_u32(SHEETS + sheet * 8 + 4)
  local table = read_u32(TEX_TABLE)
  if tex >= read_u32(TEX_COUNT) or not G.pointer_ok(table) then return false end
  local rec = read_u32(table + tex * 20 + 4)
  return G.pointer_ok(rec) and read_u16(rec + 4) > 0 and read_u16(rec + 6) > 0
end
-- 8264E440 rejects submissions at 3000 commands or 80000 bytes.
-- Leave space for the remaining native pass. Budget whole groups.
function UI.room(n,bytes,commands)
 return wml.read_u32(0x835E0B5C)+n*144 <= bytes and wml.read_u32(0x835CD2D8)+n*5 <= commands
end
-- What a list takes of that room, in pictures: a picture is 144 bytes and five commands. A text is two commands,
-- its colour and itself: up to 64 bytes and two for each letter (8264C570).
function UI.cost(list)
 local n=0
 for _,op in ipairs(list) do n=n+(op.text and math.ceil((66+2*#op.text)/144) or 1) end
 return n
end
-- What stays of the HUD while somebody talks to the player: "all" hides everything, "map" keeps the map,
-- nil hides nothing (inner_quiet.lua). It has to be said again all the time: if whoever asked for it
-- stops, the HUD is back within a second.
local hush, hush_at
function UI.hush(mode) hush, hush_at = mode, os.clock() end
function UI.hushed()
  if hush and math.abs(os.clock() - hush_at) > 1 then hush = nil end
  return hush
end

function UI.draw(ctx, list)
  local s, ox, oy = screen()
  for _, op in ipairs(list) do
    if op.text then draw_text(ctx, op, s, ox, oy) else draw_quad(ctx, op, s, ox, oy) end
  end
end

-- Called at the HUD pass boundary after native 2D setup, before any HUD.
function UI.draw_overlay(ctx)
  local m=package.loaded.gta6_mission
  if m and m.results() then return end
  -- The screen effects (low health, low sprint) first, so the game's HUD,
  -- its notices and subtitles are drawn over them; the menu last, on top.
  -- (low health's red first: Bullet Time's look goes over it)
  if UI.overlay_under and UI.ok then
    local ok, err = pcall(function()
      local s, ox, oy = screen()
      for _, op in ipairs(UI.overlay_under) do draw_quad(ctx, op, s, ox, oy) end
    end)
    if not ok then wml.log("screen effects: drawing failed: " .. tostring(err)); UI.overlay_under = nil end
  end
  if UI.bullet_time_overlay and UI.ok then
    UI.with_state(ctx,true,function() UI.draw(ctx,UI.bullet_time_overlay) end)
  end
  local ov = UI.overlay
  if ov and UI.ok then
    local ok, err = pcall(function()
      local s, ox, oy = screen()
      for _, op in ipairs(ov) do draw_quad(ctx, op, s, ox, oy) end
    end)
    if not ok then wml.log("screen effects: drawing failed: " .. tostring(err)); UI.overlay = nil end
  end
end

-- Our pictures in the world - a screen or pop-up, the theft prompt, a prompt or notice - never
-- cover one another, whatever they are. Each is measured; one that would land on any already
-- placed moves just clear of it, up if there's room above, else down. The first stays put.
local ARRANGE_GAP = 8
local function text_width(ctx, op)
  local ok, w = pcall(UI.width, ctx, op.font, op.text)
  if not ok or type(w) ~= "number" then w = #op.text * 0.5 end
  return w * (op.size or 1)
end
function UI.bounds(ctx, list)
  local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
  local function add(x, y)
    if x < x0 then x0 = x end
    if x > x1 then x1 = x end
    if y < y0 then y0 = y end
    if y > y1 then y1 = y end
  end
  for _, op in ipairs(list or {}) do
    if op.text then
      if op.text ~= "" and op.x and op.y then
        local w, h = text_width(ctx, op), 44 * (op.size or 1)
        local x = op.x
        if op.align == "center" then x = x - w / 2 elseif op.align == "right" then x = x - w end
        add(x, op.y); add(x + w, op.y + h)
      end
    elseif op.points then
      for _, pt in ipairs(op.points) do add(pt[1], pt[2]) end
    elseif op.x and op.y and op.w and op.h then
      add(op.x, op.y); add(op.x + op.w, op.y + op.h)
    end
  end
  if x0 > x1 then return nil end
  return { x0, y0, x1, y1 }
end
local function moved(list, dy)
  local out = {}
  for i, op in ipairs(list) do
    local c = {}
    for k, v in pairs(op) do c[k] = v end
    if op.y then c.y = op.y + dy end
    if op.points then
      c.points = {}
      for j, pt in ipairs(op.points) do c.points[j] = { pt[1], pt[2] + dy } end
    end
    out[i] = c
  end
  return out
end
-- lists: in order, the first staying where it is. Returns them as they're to be drawn.
-- A list keeps the place it was given while it's up and still clear of the others (ARRANGE_SLACK pixels of overlap
-- forgiven): a pop-up that shivers or turns (Y.lockpick, settle) changes its bounds every frame, and re-placing what's
-- under it each frame made a banner ("Someone Saw You") jump up and down.
local ARRANGE_SLACK = 14
UI.arranged = {}
function UI.arrange(ctx, lists, n)   -- (n: how many there are, nils included)
  local placed, out = {}, {}
  for i = 1, n or #lists do
    local list = lists[i]
    local b = list and UI.bounds(ctx, list)
    local dy = 0
    if not b then UI.arranged[i] = nil end
    if b then
      local function hit(d, slack)
        local sl = slack or 0
        local g = ARRANGE_GAP - sl
        for _, q in ipairs(placed) do
          if b[1] < q[3] - sl and b[3] > q[1] + sl and b[2] + d < q[4] + g and b[4] + d > q[2] - g then return q end
        end
      end
      local kept = UI.arranged[i]
      -- Up, clear of each one in the way, while it stays on the screen; else down.
      local up = 0
      for _ = 1, 8 do
        local q = hit(up)
        if not q then break end
        up = q[2] - ARRANGE_GAP - b[4]
      end
      if not hit(up) and b[2] + up >= 0 then dy = up
      else
        local down = 0
        for _ = 1, 8 do
          local q = hit(down)
          if not q then break end
          down = q[4] + ARRANGE_GAP - b[2]
        end
        dy = down
      end
      -- (where it was last frame, if that's still clear enough and on the screen)
      if kept and kept ~= dy and not hit(kept, ARRANGE_SLACK) and b[2] + kept >= 0 then dy = kept end
      UI.arranged[i] = dy
      placed[#placed + 1] = { b[1], b[2] + dy, b[3], b[4] + dy }
    end
    out[i] = (list and dy ~= 0) and moved(list, dy) or list
  end
  return out
end

-- The game's 2D pass, then the menu's picture list.
local failures = 0
function UI.retry()
  failures = 0
  UI.ok = true
end
local function draw_menu_contents(ctx)
  -- Things in the world drawn flat over it (features.lua sets UI.world: bullet trails),
  -- under the HUD previews and the menu.
  if UI.world and UI.ok and UI.room(#UI.world,53000,1900) then
    local ok, err = pcall(function()
      if not UI.bitmap_ready(UI.bitmap(ctx, "px_swatch_color")) then return end
      UI.draw(ctx, UI.world)
    end)
    if not ok then wml.log("bullet trails: drawing failed: " .. tostring(err)); UI.world = nil end
  end
  local m=package.loaded.gta6_mission
  local results=m and m.results()
  if UI.ok and UI.preview and not results and UI.room(#UI.preview,54500,2050) then
    local ok,err=pcall(UI.with_state,ctx,true,function() UI.draw(ctx,UI.preview) end)
    if not ok then UI.preview=nil;wml.log('HUD placement preview: '..tostring(err)) end
  end
  -- The safe, trunk or cache or a Locked Cars pop-up (UI.screen), the door's prompt
  -- (UI.theft) and a prompt or notice in the world (UI.prompt): this pass runs under every
  -- HUD design, and they're kept off each other.
  -- (not while the free camera / photo mode is up with the HUD hidden: a minigame or prompt never stays on a shot,
  -- unless the player keeps the HUD on; main.lua sets UI.script_ui_hidden)
  local hidden = UI.script_ui_hidden and UI.script_ui_hidden()
  if UI.ok and not hidden and not results and (UI.screen or UI.theft or UI.prompt or UI.message or UI.task or UI.talk or UI.goal or UI.alert) then
    local names = { 'loadout screen', 'locked cars prompt', 'prompt', 'message', 'task', 'talk', 'objective', 'notification' }
    local fields = { 'screen', 'theft', 'prompt', 'message', 'task', 'talk', 'goal', 'alert' }
    local lists = { UI.screen, UI.theft, UI.prompt, UI.message, UI.task, UI.talk, UI.goal, UI.alert }
    -- (nothing of Inner Circle's over the pause map or another screen of the game)
    if G.screen_up() or G.in_front_end() then for i = 4, 8 do lists[i] = nil end end
    -- (Inner Circle's own, the last four: a message, the mission panel, the talk prompt with what
    -- somebody says, and an objective. In that order, each sits out a frame that is already nearly full.)
    local pieces = 0
    for i = 4, 8 do
      if lists[i] then
        local more = pieces + UI.cost(lists[i])
        if UI.room(more, 76000, 2850) then pieces = more else lists[i] = nil end
      end
    end
    local okay, placed = pcall(UI.arrange, ctx, lists, 7)
    -- (the notification has found its own place, over the HUD's too: inner_alert.lua)
    if okay then placed[8] = lists[8]; lists = placed else wml.log('arranging: '..tostring(placed)) end
    for i = 1, 8 do
      if UI.ok and lists[i] and UI[fields[i]] then
        local prior=UI.innerDrawing
        UI.innerDrawing=i>=4
        local ok,err=pcall(UI.with_state,ctx,true,function() UI.draw(ctx,lists[i]) end)
        UI.innerDrawing=prior
        if not ok then UI[fields[i]]=nil;wml.log(names[i]..': '..tostring(err)) end
      end
    end
  end
  -- The plain text menu's box (menu.lua sets UI.backdrop): drawn here, in the
  -- game's own frame, so the overlay text lands on top of it.
  local bd = UI.backdrop
  if bd and UI.ok then
    local ok, err = pcall(function()
      local s, ox, oy = screen()
      draw_quad(ctx, bd, s, ox, oy)
    end)
    if not ok then wml.log("menu background: drawing failed: " .. tostring(err)); UI.backdrop = nil end
  end
  local fr = UI.frame
  if not fr or not UI.ok then return end
  -- Keep text and its background together when the native queue is almost full.
  if not UI.room(UI.cost(fr),76000,2850) then return end
  local ok, err = pcall(function()
    local s, ox, oy = screen()
    for _, op in ipairs(fr) do
      if op.text then draw_text(ctx, op, s, ox, oy) else draw_quad(ctx, op, s, ox, oy) end
    end
  end)
  if not ok then
    failures = failures + 1
    wml.log("menu (game look): drawing failed: " .. tostring(err))
    if failures >= 3 then UI.ok = false; wml.log("menu (game look): off after three failures; plain text menu instead") end
  end
end

UI.draw_menu_contents = draw_menu_contents   -- (for the tests)

-- The placement preview and the menu each own their state. A failed preview
-- cannot leave a texture, blend mode or a slot-sized scissor on the menu.
function UI.draw_menu(ctx)
  local result = UI.with_state(ctx,true,function() draw_menu_contents(ctx) end)
  if UI.frame and not UI.logged_menu_draw then
    UI.logged_menu_draw = true
    if wml.log then wml.log("Menu: native draw completed") end
  end
  return result
end

-- The pause menu's sounds, by name (SYS_MENU_SCROLL ...): the game hashes
-- the name (0x82637C18) and finds it in its sound list (pointers at
-- 0x8291EB78, each to a record starting with the hash; how many at
-- 0x8370CFD4); its position there is what 0x82287FC0 plays.
local HASH, SOUND_LIST, SOUND_COUNT = 0x82637C18, 0x8291EB78, 0x8370CFD4
local sound_ids = {}
function UI.sound_id(ctx, name)
  local id = sound_ids[name]
  if id ~= nil then return id end
  local hash = G.call(ctx, HASH, { G.cstr(ctx, name, 0), 0 })
  local n = math.min(read_u32(SOUND_COUNT), 20000)
  id = false
  for i = 0, n - 1 do
    local rec = read_u32(SOUND_LIST + i * 4)
    if rec ~= 0 and read_u32(rec) == hash then id = i break end
  end
  if n > 0 then sound_ids[name] = id end
  return id
end
local NAMES = { scroll = "SYS_MENU_SCROLL", lr = "SYS_MENU_LR", select = "SYS_MENU_SELECT", back = "SYS_MENU_BACK",
  okay = "SYS_MENU_OKAY", yes = "SYS_MENU_YES", no = "SYS_MENU_NO", purchase = "SYS_MENU_PURCHASE",
  resume = "SYS_MENU_RESUME", quit = "SYS_MENU_QUIT", pause = "SYS_MENU_PAUSE", unpause = "SYS_MENU_UNPAUSE",
  error = "SYS_ERROR_BEEP", popup = "SYS_POPUP", pop_down = "SYS_POP_DOWN" }
function UI.sound(ctx, name)
  if not ctx then return end
  -- The ids the pause menu looked up itself first, then by name.
  local id = UI.SOUND[name] and read_u32(UI.SOUND[name])
  if not id or id == 0xFFFFFFFF or id == 0 then id = NAMES[name] and UI.sound_id(ctx, NAMES[name]) end
  if not id or id == 0xFFFFFFFF then return end
  pcall(G.call, ctx, PLAY_SOUND, { id, 0, 0 })
end

-- Fonts load with the game's interface; until then the text menu stands in.
function UI.ready()
  return UI.ok and font("thin") ~= nil
end


-- Draw only inside the established 2D UI pass, never after the world renderer.
G.hook(PASS_2D,function(ctx)
 ctx:call_original()
 UI.draw_menu(ctx)
end)
return UI
