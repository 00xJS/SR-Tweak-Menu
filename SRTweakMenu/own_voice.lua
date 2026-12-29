-- The voice of a story character. When somebody joins the party the game may hand them the voice of any recruit of
-- their gang (sub_8244B268 writes a random one of the team's list to human+3552), and Johnny Gat talks like somebody
-- off the street. Each of the story's people has their own in their definition (character.xtbl), and only that one is
-- put back: a Saint of the street keeps what the game gave them.
local M={}
local function name(at)
 local out={}
 for i=0,23 do
  local c=wml.read_u8(at+i)
  if c<32 or c>126 then break end
  out[#out+1]=string.char(c)
 end
 return table.concat(out)
end
-- True when it was wrong and is right now.
function M.keep(G,o)
 local def=wml.read_u32(o+G.HUMAN_DEF)
 if not G.pointer_ok(def) then return false end
 local n=wml.read_u32(def+G.D.PERSONA_COUNT)
 if n<1 or n>32 then return false end
 local now,first=wml.read_u32(o+G.PERSONA_NOW),nil
 for i=0,n-1 do
  local at=wml.read_u32(def+G.D.PERSONAS+i*4)
  if at==now then return false end
  if not first and G.pointer_ok(at) and name(at):upper():sub(1,3)=="SP_" then first=at end
 end
 if not first then return false end
 wml.write_u32(o+G.PERSONA_NOW,first)
 return true,name(first)
end
return M
