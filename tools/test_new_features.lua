dofile("tools/test_menu.lua")

local F = require("features")
assert(#F.BODYGUARDS == 12, "existing bodyguard presets changed")
local group = F.items.homie_group
local homie = F.items.character_homie
local model_group = F.items.model_group
local model = F.items.player_model

local function select_group(row, target, dependent)
  for i, name in ipairs(row.options) do
    if name == target then
      row.v = i
      row.change(nil, 0, 0, row)
      assert(#dependent.items > 0, target .. " list is empty")
      return dependent.items
    end
  end
  error("missing group " .. target)
end

local function has(list, id)
  for _, entry in ipairs(list) do if entry[1] == id then return true end end
  return false
end

local saints = select_group(group, "Saints", homie)
assert(has(saints, "TS_B_M_Dex-01") and has(saints, "TS_A_M_JohnnyGat")
  and has(saints, "TS_B_M_Julius") and has(saints, "TS_A_F_Lin"))
local kings = select_group(group, "Vice Kings", homie)
assert(has(kings, "VK_B_F_Aisha") and has(kings, "VK_B_M_benjaminKing")
  and has(kings, "VK_B_M_WWilliams") and has(kings, "AC_A_F_TanyaWinters"))
assert(has(select_group(model_group, "Saints", model), "TS_A_M_JohnnyGat"))
assert(has(select_group(model_group, "Vice Kings", model), "VK_B_M_benjaminKing"))
-- Women are marked (F) in every group.
for _, group in ipairs({ "Saints", "Vice Kings", "Los Carnales", "Westside Rollerz" }) do
  local women = 0
  for _, c in ipairs(select_group(model_group, group, model)) do
    assert(not c[2]:find("woman"), c[2])
    if c[1]:find("_F_") then assert(c[2]:find(" %(F%)$"), group .. ": " .. c[2] .. " should be marked (F)"); women = women + 1 end
  end
  assert(women > 0, group .. " should have women")
end
assert(F.items.move_style.label == "Movement style" and #F.items.move_style.items == 19, "movement styles")
assert(#F.items.walk_variant.items == 18 and #F.items.run_variant.items == 5, "walk/run variants")
assert(F.items.walk_style == nil, "the old walk style row should be gone")
print("Character groups, homies, model choices, and movement styles OK")
