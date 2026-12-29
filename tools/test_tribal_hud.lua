-- Runs inside test_menu's memory/function harness.
return function(E)
  local F, G, UI, H = require("features"), require("game"), require("gameui"), require("tribal_hud")
  require('hud_settings').values.design=1
  require('hud_settings').values.homies_placement=3
  local r32, w32, wf = wml.read_u32, wml.write_u32, wml.write_f32
  local P, hook, ctx = E.player, E.hooks, E.ctx
  assert(F.items.tribal_hud and not F.items.tribal_hud.v, "Tribal HUD starts off")
  local page = F.items.settings_ui_plus.open(ctx(), P)
  local found = false
  for _, row in ipairs(page.rows) do if row.id == "sr22_hud_settings" then found = true end end
  assert(found, "Tribal HUD belongs in Settings > UI+")
  assert(H.ratio(50, 0, 100) == .5 and H.ratio(35, 10, 60) == .5, "meter baselines")
  assert(H.ratio(-10, 0, 100) == 0 and H.ratio(120, 0, 100) == 1, "meter bounds")
  assert(H.ratio(0/0, 0, 100) == 0 and H.ratio(0, 0, 0, 1) == 1, "invalid meter data")

  local clip, reserve = H.ammo("3/42")
  assert(clip.text == "03" and reserve.text == "42", "gun clip/reserve")
  clip, reserve = H.ammo("12/0")
  assert(clip.text == "12" and reserve.text == "00", "zero reserve")
  clip, reserve = H.ammo("7")
  assert(clip.text == "07" and reserve == nil, "thrown/single-count ammo")
  clip, reserve = H.ammo("3/<img ui_hud_infinity>")
  assert(clip.text == "03" and reserve.infinite, "native infinity image in reserve")
  clip, reserve = H.ammo("<img ui_hud_infinity>")
  assert(clip.infinite and reserve == nil, "single infinite count")
  assert(H.ammo(nil) == nil and H.ammo("") == nil and H.ammo("<img unknown>") == nil, "no fake counts on melee")

  local function count(ops, tag)
    local n = 0
    for _, op in ipairs(ops) do if op.tag == tag then n = n + 1 end end
    return n
  end
  local full = H.build(nil, { health = 1, sprint = 1, ammo_text = "3/42" })
  assert(count(full, "sprint_empty") == 4 and count(full, "health_empty") == 4, "four segments per bar")
  assert(count(full, "sprint_fill") == 4 and count(full, "health_fill") == 4, "full meters")
  local partial = H.build(nil, { health = .5625, sprint = 0, alpha = .5 })
  assert(count(partial, "health_fill") == 3 and count(partial, "sprint_fill") == 0, "fractional/empty meters")
  local sy, hy, fractional
  for _, op in ipairs(partial) do
    if op.tag == "sprint_empty" then sy = op.y end
    if op.tag == "health_empty" then hy = op.y end
    if op.tag == "health_fill" and op.fraction < 1 then fractional = op end
    assert(op.x >= 930 and op.y >= 550 and op.x + (op.w or 0) <= 1250 and op.y + (op.h or 0) <= 700,
      "bottom-right safe area")
    assert(op.colour[4] <= 128, "native fade applies to every piece")
    if op.colours then for _, c in ipairs(op.colours) do assert(c[4] <= 128, "gradient follows fade") end end
  end
  assert(sy < hy and hy < H.LAYOUT.y + 53, "sprint, health, then weapon")
  assert(fractional and fractional.fraction == .25, "partial segment must preserve exact health")

  -- Real texture-readiness checks: names can exist before textures have loaded.
  local icon = 350
  local e = 0x82FF5EC8 + icon * 20
  local old = {}
  for i = 0, 4 do old[i] = r32(e + i * 4) end
  w32(0x8370DD60, 400)
  w32(e, 1); w32(e + 4, 0); w32(e + 8, 0); w32(e + 12, 84); w32(e + 16, 64)
  assert(UI.bitmap_ready(icon), "loaded weapon texture")
  local tex = r32(0x82FFAEC8 + 12)
  w32(0x82FFAEC8 + 12, 0xFFFFFFFF)
  assert(not UI.bitmap_ready(icon), "registered bitmap without texture must fail preflight")
  w32(0x82FFAEC8 + 12, tex)

  local actual_ready, actual_draw = H.ready, UI.draw
  local actual_dc, actual_colour = E.fake[0x8263D818], E.fake[G.DRAW_COLOR]
  local dc, restored = 0x5B400000
  E.fake[0x8263D818] = function(c) c.regs[3] = dc end
  for i, n in ipairs({ 40, 80, 120, 160 }) do wf(dc + 48 + i * 4, n / 255) end
  E.fake[G.DRAW_COLOR] = function(c)
    restored = { c.regs[3], c.regs[4], c.regs[5], c.regs[6] }
  end
  local screen, cut, front = G.screen_up, G.in_cutscene, G.in_front_end
  local pause, cinematic, frontend, assets = false, false, false, true
  G.screen_up = function() return pause end
  G.in_cutscene = function() return cinematic end
  G.in_front_end = function() return frontend end
  H.ready = function() return assets end
  local rendered, native, events = {}, {}, {}
  UI.draw = function(_, ops)
    rendered[#rendered + 1] = ops
    events[#events + 1] = "custom"
  end
  local function invoke(name, regs, original, fade)
    local c = ctx()
    for n, v in pairs(regs or {}) do c.regs[n] = v end
    c.fregs[1] = fade or 1
    c.call_original = original or function() native[name] = (native[name] or 0) + 1 end
    hook[H.ADDR[name]](c)
  end
  local buf = 0x5B300000
  local function wide(s)
    for i = 1, #s do wml.write_u16(buf + (i - 1) * 2, s:byte(i)) end
    wml.write_u16(buf + #s * 2, 0)
    return buf
  end
  local function frame(ammo, fade, show_health, weapon)
    invoke("pass", nil, function()
      if show_health ~= false then
        invoke("health", { [3] = P }, function()
          invoke("bitmap", { [3] = 11 }); invoke("arc", { [3] = 12 })
        end, fade)
        invoke("respect", { [3] = P }, function()
          invoke("respect_arc", { [3] = 12 })
          invoke("respect_text", { [3] = wide("") })
        end, fade)
        invoke("sprint", nil, function() invoke("arc", { [3] = 13 }) end, fade)
        invoke("icons", nil, function() invoke("bitmap", { [3] = 14 }) end, fade)
        if weapon ~= false then
          invoke("weapon", { [3] = P }, function()
            invoke("bitmap", { [3] = icon })
            if ammo then invoke("text", { [5] = wide(ammo) }) end
          end, fade)
        end
      end
      invoke("after_cluster", nil, function() events[#events + 1] = "remaining native HUD" end)
      invoke("bitmap", { [3] = 99 }) -- minimap/other HUD never suppressed
    end)
  end
  local health, max = wml.read_f32(P + G.P.HEALTH), r32(P + G.P.HEALTH_MAX)
  wf(P + G.P.HEALTH, 500); w32(P + G.P.HEALTH_MAX, 1000)
  wf(G.SPRINT_METER, 35); wf(0x8370E3F0, 10); wf(G.SPRINT_METER_MAX, 60)
  w32(P+G.P.RESPECT,200);w32(P+G.P.RESPECT_BAR,100)
  frame("3/42")
  assert(#rendered == 0 and native.bitmap == 4 and native.respect_text == 1, "off keeps the native cluster")
  F.items.tribal_hud.v = true
  native, events = {}, {}
  frame("3/42", .5)
  assert(#rendered == 1 and native.bitmap == 1 and not native.arc and not native.text
    and not native.respect_text and not native.respect_arc, "only the health cluster is replaced")
  assert(events[1] == "custom" and events[2] == "remaining native HUD", "custom HUD stays under subsequent HUD drawing")
  assert(count(rendered[1], "weapon") == 1 and count(rendered[1], "health_fill") == 2
    and count(rendered[1], "sprint_fill") == 2, "actual weapon bitmap and normalized meters")
  assert(restored[1] == 40 and restored[2] == 80 and restored[3] == 120 and restored[4] == 160,
    "custom drawing must restore the native draw context's colour")
  local texts = {}
  for _, op in ipairs(rendered[1]) do if op.number then texts[op.number] = true end end
  assert(texts["03"] and texts["42"] and texts["2"], "native ammo and respect are moved into the panel")
  frame(nil)
  texts = {}
  for _, op in ipairs(rendered[2]) do if op.number then texts[op.number] = true end end
  assert(not texts["03"] and not texts["42"], "melee never retains the previous gun's ammo")
  frame("3/42", 0)
  assert(#rendered == 2, "zero native alpha must hide custom HUD")
  frame("3/42", 1, false)
  assert(#rendered == 2, "HUD hidden by native logic must stay hidden")
  for _, mode in ipairs({ "pause", "cutscene", "frontend", "assets" }) do
    pause, cinematic, frontend, assets = mode == "pause", mode == "cutscene", mode == "frontend", mode ~= "assets"
    native = {}; frame("3/42")
    assert(#rendered == 2 and native.bitmap == 4, mode .. " keeps native control")
  end
  pause, cinematic, frontend, assets = false, false, false, true
  F.enabled = false
  frame("3/42")
  assert(#rendered == 2, "master-off restores native HUD")
  F.enabled = true
  UI.draw = function() error("simulated renderer failure") end
  frame("3/42")
  assert(H.failed, "render failure disables replacement")
  native = {}; frame("3/42")
  assert(native.bitmap == 4, "native HUD restored after a draw failure")
  F.items.tribal_hud.v = false; frame("3/42")
  assert(not H.failed, "off resets failed replacement")
  UI.draw, H.ready = actual_draw, actual_ready
  E.fake[0x8263D818], E.fake[G.DRAW_COLOR] = actual_dc, actual_colour
  G.screen_up, G.in_cutscene, G.in_front_end = screen, cut, front
  wf(P + G.P.HEALTH, health); w32(P + G.P.HEALTH_MAX, max)
  for i = 0, 4 do w32(e + i * 4, old[i]) end
  print("Tribal HUD: segments, partial fill, ammo, native capture, fades, visibility, toggle and fallback OK")
  dofile("tools/test_hud_polish.lua")(E)
  dofile("tools/test_hud_settings.lua")(E)
  dofile("tools/test_hud_recovery.lua")(E)
  dofile("tools/test_hud_bold.lua")(E)
  dofile("tools/test_hud_blend.lua")(E)
  dofile("tools/test_hud_live.lua")(E)
  dofile("tools/test_default_hud.lua")(E)
  dofile("tools/test_facial_expressions.lua")(E)
  dofile("tools/test_facial_attachments.lua")(E)
  -- (needs the converted faces, which are not in the repository)
  local faces = io.open("SRTweakMenu/juiced_runtime/hbear_5oclock_pc_facial.bin", "rb")
  if faces then
    faces:close()
    dofile("tools/test_juiced_private.lua")(E)
    -- (compares with the game's own face mesh, which is not in the repository)
    local reference = io.open("tools/facial_retarget_reference.lua", "rb")
    if reference then reference:close(); dofile("tools/test_retarget_geometry.lua")() end
  else print("Imported faces: skipped, no juiced_runtime folder") end
  dofile("tools/test_juiced_startup_recovery.lua")()
end
