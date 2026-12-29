local M = {}

function M.setup(F)
  F.items.aim_button.hidden = function() return F.items.aim_style.v == 1 end
  local function addon() return F.addon.gta end
  local function change(field, key)
    return function(_, _, _, item)
      local aim = addon()
      if not aim then return "GTA Inspired Precise Aim is unavailable" end
      aim.option(field, item.v)
      local value = item.v
      if type(value) == "boolean" then value = value and 1 or 0 end
      F.ADDONS.save_setting(aim.folder .. "/settings.ini", key, value)
    end
  end
  local function read(field)
    return function()
      local aim = addon()
      if aim then return aim.option(field) end
    end
  end
  local function toggle(id, label, field, key, help)
    return { id = id, label = label, kind = "choice", options = {"Off", "On"}, v = 2, needs = "none",
      read = function()
        local aim = addon()
        if aim then return aim.option(field) and 2 or 1 end
      end,
      change = function()
        local aim = addon()
        if aim then
          local enabled = F.items[id].v == 2
          aim.option(field, enabled)
          F.ADDONS.save_setting(aim.folder .. "/settings.ini", key, enabled and 1 or 0)
        end
      end, help = help }
  end
  local function value(id, label, field, key, default, min, max, step, help)
    return { id = id, label = label, kind = "value", default = default, min = min,
      max = max, step = step, live = true, oneshot = true, needs = "none",
      fmt = function(v) return string.format("%.2f", v) end,
      read = read(field), change = change(field, key), help = help }
  end
  F.register({
    { id = "gta_aim_options", label = "GTA Inspired Aim Options", kind = "page", needs = "none",
      hidden = function() return F.items.aim_style.v ~= 4 end,
      help = "Camera, lock-on, recoil, hitmarkers and Bullet Time for the GTA Inspired aim style.",
      open = function()
        local rows = {}
        for _, id in ipairs(M.ids) do
          local item = F.items[id]
          if item.kind == "choice" and item.read then item.v = item.read() or item.v end
          rows[#rows + 1] = item
        end
        return { title = "GTA Inspired Aim", rows = rows }
      end },
    { id = "gta_camera", label = "Camera Preset", kind = "list", needs = "none",
      items = M.presets,
      help = "Choose a GTA Inspired camera. Accept applies and remembers it.",
      run = function(_, _, _, item)
        local aim = addon()
        if aim and aim.apply(M.presets[item.v][1]) then return "Camera applied" end
        return "Camera unavailable"
      end },
    { id = "gta_lock", label = "Lock-On", kind = "choice", needs = "none",
      options = { "Off", "Soft", "Hard" }, v = 2,
      help = "Soft lock releases when you move the look. Hard lock follows the target. This mod does not check walls.",
      read = function()
        local aim = addon()
        local mode = aim and aim.option("lock_mode")
        return ({off=1,soft=2,hard=3})[mode]
      end,
      change = function(_, _, _, item)
        local aim = addon()
        if aim then
          local mode = ({"off","soft","hard"})[item.v]
          aim.option("lock_mode", mode)
          F.ADDONS.save_setting(aim.folder .. "/settings.ini", "lock_on", mode)
        end
      end },
    value("gta_range", "Lock Range", "lock_range", "lock_range", 30, 5, 100, 5, "Maximum target distance in metres."),
    value("gta_sensitivity", "Aim Sensitivity", "aim_sens", "aim_sensitivity", .5, .1, 3, .1, "Turn speed while aiming."),
    toggle("gta_recoil", "Recoil", "recoil", "recoil", "Camera recoil while aiming."),
    toggle("gta_hitmarker", "Hitmarkers", "hitmarker", "hitmarker", "Show hit and kill markers."),
    toggle("gta_police", "Police Aim Stance", "police_stance", "police_stance", "Use the police stance after standing still while aiming."),
    toggle("gta_slowmo", "Bullet Time", "slowmo", "slowmo", "Click the right stick (also while aiming) or press F10, on foot or in a vehicle. While aiming, melee is on LB."),
    value("gta_slowmo_speed", "Slow Motion Speed", "slowmo_speed", "slowmo_speed", .5, .3, .9, .1, "Game speed while Bullet Time is active."),
    value("gta_slowmo_time", "Slow Motion Duration", "slowmo_time", "slowmo_time", 10, 5, 15, 1, "Seconds of slow motion from a full meter."),
    toggle("gta_slowmo_infinite", "Infinite Bullet Time", "slowmo_infinite", "slowmo_infinite", "The meter never runs down: Bullet Time lasts until you turn it off."),
    { id = "gta_bt_layout", label = "Bullet Time Meter", kind = "choice", needs = "none",
      options = { "Vertical", "Horizontal" }, v = 1,
      help = "Standing up or lying on its side. It only shows while Bullet Time runs.",
      read = function()
        local aim = addon()
        return aim and (aim.option("slowmo_bar_layout") == "horizontal" and 2 or 1)
      end,
      change = function(_, _, _, item)
        local aim = addon()
        if aim then
          local layout = item.v == 2 and "horizontal" or "vertical"
          aim.option("slowmo_bar_layout", layout)
          F.ADDONS.save_setting(aim.folder .. "/settings.ini", "slowmo_bar_layout", layout)
        end
      end },
  })
  -- Where the meter sits and how big: sliders, like the HUD styles' own, with the meter shown
  -- where it'll go while one of these rows is highlighted. It's this mod's own piece, not part of
  -- the HUD: each HUD style (and each layout) keeps its own place, starting beside that HUD's
  -- respect meter.
  local BT = require("bullet_time")
  local function horizontal()
    local aim = addon()
    return aim ~= nil and aim.option("slowmo_bar_layout") == "horizontal"
  end
  local FIELD = {gta_bt_x = "dx", gta_bt_y = "dy", gta_bt_size = "size"}
  local function placed(id, label, default, min, max, step, help, fmt)
    return { id = id, label = label, kind = "value", bar = true, default = default, min = min, max = max, step = step,
      live = true, needs = "none", fmt = fmt,
      help = help .. " Each HUD style and layout keeps its own place.",
      read = function()
        local dx, dy, size = BT.placement(BT.hud(), horizontal())
        return ({dx = dx, dy = dy, size = size})[FIELD[id]]
      end,
      change = function(_, _, _, item) BT.set_placement(BT.hud(), horizontal(), FIELD[id], item.v) end }
  end
  local function offset(v)
    v = math.floor(v + .5)
    return v == 0 and "Default" or string.format("%+d", v)
  end
  F.register({
    placed("gta_bt_x", "Meter Across", 0, -400, 400, 4, "Moves the Bullet Time meter left or right.", offset),
    placed("gta_bt_y", "Meter Down", 0, -400, 400, 4, "Moves the Bullet Time meter up or down.", offset),
    placed("gta_bt_size", "Meter Size", 100, 50, 200, 5, "How big the Bullet Time meter is.",
      function(v) return string.format("%d%%", math.floor(v + .5)) end),
    { id = "gta_bt_reset", label = "Reset Meter Position", kind = "action", needs = "none",
      help = "Puts the Bullet Time meter back beside this HUD's respect meter.",
      run = function()
        BT.reset_placement(BT.hud(), horizontal())
        for _, id in ipairs({"gta_bt_x", "gta_bt_y", "gta_bt_size"}) do
          local it = F.items[id]
          if it then it.v = it.read() or it.default end
        end
        return "Bullet Time meter back in place for " .. (BT.HUD_NAMES[BT.hud()] or "this HUD") .. "."
      end },
  })
end

M.ids = {"gta_camera","gta_lock","gta_range","gta_sensitivity","gta_recoil",
  "gta_hitmarker","gta_police","gta_slowmo","gta_slowmo_speed","gta_slowmo_time","gta_slowmo_infinite","gta_bt_layout","gta_bt_x","gta_bt_y","gta_bt_size","gta_bt_reset"}
M.presets = {}
local file = io.open(wml.mod_folder .. "/addons/gta_aim/presets.ini", "r")
if file then
  for line in file:lines() do
    local name = line:match("^%s*%[(.-)%]")
    if name then M.presets[#M.presets + 1] = {name, name} end
  end
  file:close()
end
if #M.presets == 0 then M.presets[1] = {"GTAV", "GTA V"} end
return M
