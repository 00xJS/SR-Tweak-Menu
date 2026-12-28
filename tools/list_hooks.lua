-- Lists the game functions the menu hooks, for ports that must know them before the
-- game starts (xexrecomp/). Runs the offline test and notes every wml.hook.
--
--   python -I tools/run_lua.py tools/list_hooks.lua SRTweakMenu xexrecomp/hooks.txt

local folder, out = arg[1] or "SRTweakMenu", arg[2]
local here = debug.getinfo(1, "S").source:match("^@(.*)list_hooks") or "tools/"
local seen, sites = {}, {}
setmetatable(_G, { __newindex = function(t, k, v)
  if k == "wml" and v.hook then
    local hook = v.hook
    v.hook = function(addr, fn)
      seen[addr] = true
      for level = 2, 8 do
        local i = debug.getinfo(level, "Sl")
        if i then sites[i.short_src:match("[^/\\]*$") .. ":" .. i.currentline] = true end
      end
      return hook(addr, fn)
    end
  end
  rawset(t, k, v)
end })
dofile(here .. "test_menu.lua")

-- Hooks of choices the test leaves off.
for _, addr in ipairs({
    0x82481990,              -- features.lua NOTORIETY_PICK
    0x822E2848,              -- hud_layout.lua money_text
    0x82138AE8,              -- hud_reactions.lua explosion
    0x822826B0, 0x821FF480,  -- juiced.lua skip_intro
    0x822861F0, 0x822BCDD8,  -- juiced.lua load_last_save
    0x82533DA8,              -- juiced.lua BRAKE_INPUT
    0x82491388,              -- reborn_saves.lua, only where wml.host is set
    0x82475548, 0x82456550, 0x82629DE8, 0x82449708,  -- addons/fine_aim
  }) do seen[addr] = true end

local list = {}
for addr in pairs(seen) do list[#list + 1] = addr end
table.sort(list)
local lines = { "# The game functions the menu hooks, written by tools/list_hooks.lua. The loader has the port",
                "# compile the game code so that these can be hooked." }
for _, addr in ipairs(list) do lines[#lines + 1] = string.format("%08X", addr) end
if out then
  local f = assert(io.open(out, "wb")); f:write(table.concat(lines, "\n"), "\n"); f:close()
end
print(#list .. " functions")
-- Places in the menu's code that hook something and did not run in the test: check these by hand.
for _, name in ipairs({ "addons", "afterimage", "body_gender", "breast_physics", "bullet_time", "characters", "creator",
    "emotes", "extras", "face_react", "facial_attachments", "facial_expressions", "features", "freecam", "game", "gameui",
    "homies", "hud_death", "hud_font", "hud_layout", "hud_motion", "hud_reactions", "juiced", "juiced_player",
    "juiced_runtime", "main", "menu", "movement", "native_hud", "plate_text", "skins", "snapshot", "snow", "snow_ice",
    "stores", "talk_face", "tribal_hud", "tribal_wheel", "vehicle_cust", "vehicles", "voice_react", "voicelines", "waypoint" }) do
  local f, n = io.open(folder .. "/" .. name .. ".lua", "rb"), 0
  if f then
    for line in f:lines() do
      n = n + 1
      if line:match("[%.%s%(]hook%s*%(") and not line:match("^%s*%-%-") and not sites[name .. ".lua:" .. n] then
        print("not run: " .. name .. ".lua:" .. n .. ": " .. line:sub(1, 120))
      end
    end
    f:close()
  end
end
