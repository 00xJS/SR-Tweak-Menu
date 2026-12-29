-- The game's phone letters (px_digital) are cut 28 high, and under the small c the next row of letters starts one
-- line too early: two dots show below every c. It gets a copy of its own in the empty lower half of the picture.
-- No other letter changes. Nothing is changed when the files are not the ones this was measured on.
local M={shift=128,
 -- Where the 24 blocks with the c are. The same place 128 lines further down is always 65536 bytes on.
 blocks={42192,42224,42448,42480,45120,45152,45376,45408,45136,45168,45392,45424,
  46144,46176,46400,46432,46160,46192,46416,46448,49216,49248,49472,49504}}
local LEFT,TOP=4784,5680   -- the c's place in the picture, in the .vf3
local EMPTY="\0\0\0\0\0\0\0\0\0\1\0\0UUUU"
local function put(s,at,new) return s:sub(1,at)..new..s:sub(at+#new+1) end
-- Returns the two files with the c moved, or nil.
function M.fix(vf3,peg)
 if type(vf3)~="string" or type(peg)~="string" or #vf3~=6308 or #peg~=135168 then return end
 if string.unpack(">I4",vf3,LEFT+1)~=355 or string.unpack(">I4",vf3,TOP+1)~=28 then return end
 for _,at in ipairs(M.blocks) do if peg:sub(at+65537,at+65552)~=EMPTY then return end end
 for _,at in ipairs(M.blocks) do peg=put(peg,at+65536,peg:sub(at+1,at+16)) end
 return put(vf3,TOP,string.pack(">I4",28+M.shift)),peg
end
function M.apply()
 for _,pack in ipairs({"misc.vpp_xbox2","misc2.vpp_xbox2"}) do
  local ok,err=pcall(function()
   local vf3,peg=M.fix(wml.packfile_read(pack,"px_digital.vf3_xbox2"),wml.packfile_read(pack,"px_digital.peg_xbox2"))
   if not vf3 then return end
   wml.packfile_write(pack,"px_digital.vf3_xbox2",vf3)
   wml.packfile_write(pack,"px_digital.peg_xbox2",peg)
   wml.log(pack..": px_digital without the dots under the c")
  end)
  if not ok then wml.log("px_digital: "..tostring(err)) end
 end
end
return M
