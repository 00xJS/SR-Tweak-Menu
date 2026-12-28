-- SR Tweak Menu - characters saved in Saints Reborn, on a port without its character mod.
--
-- A save keeps the character's sliders as {index, value} pairs, one for every slider the game had, and how many
-- there are. Saints Reborn character adds sliders to the end of the Body page, so in its saves the three after them
-- (Hair length, Skin saturation, Skin luminosity) have higher numbers: 78 to 80 of 81, not 67 to 69 of 70. A game with
-- the original list takes the first added sliders for them, usually 0: black skin and no hair length.
--
-- The number of pairs tells which list a save was made with, whatever the values are. For a longer one the game
-- gets a copy with the last three where it looks for them and without the added ones. The save, in memory and on
-- disk, stays as it is. The other way round, a save with 70 opened in Saints Reborn, its character mod does the same.

local G = require("game")
local read_u32, write_u32 = wml.read_u32, wml.write_u32

local R = {}
local PAIRS_APPLY = 0x82491388          -- (pairs, how many, wardrobe record): the only way a saved face gets on
local ORIGINAL, LAST = 70, 3            -- the game's own list; the sliders after the Body page
local LONGER = { [71] = true, [78] = true, [81] = true }   -- the lists Saints Reborn character has had

function R.install()
  local logged = {}
  G.hook(PAIRS_APPLY, function(ctx)
    local from, n = ctx:r(3) & 0xFFFFFFFF, ctx:r(4) & 0xFFFFFFFF
    if LONGER[n] and read_u32(G.MORPH_COUNT) == ORIGINAL and G.pointer_ok(from) then
      local copy = (ctx:r(1) & 0xFFFFFFFF) - 0x1000   -- (stack nobody uses: the game's function needs none)
      local out = 0
      for i = 0, n - 1 do
        local index, value = read_u32(from + i * 8), read_u32(from + i * 8 + 4)
        if index >= n - LAST then index = index - (n - ORIGINAL)
        elseif index >= ORIGINAL - LAST then index = nil end
        if index then
          write_u32(copy + out * 8, index); write_u32(copy + out * 8 + 4, value)
          out = out + 1
        end
      end
      ctx:set_r(3, copy); ctx:set_r(4, out)
      if not logged[n] then
        logged[n] = true
        wml.log(string.format("a character saved in Saints Reborn (%d sliders, %d here): hair and skin put in their place", n, ORIGINAL))
      end
    end
    ctx:call_original()
  end)
end

return R
