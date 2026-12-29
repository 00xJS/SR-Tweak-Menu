-- Developer-requested observation only. See sub_824D0860 in recomp.57.
local G=require("game")
local M={}
local hashName,findRecord=0x82637C18,0x822157C8
local names={"tss01","wr01","wr06","wr07","vk04a","tss02","wr02","wr03","wr04","wr08","lc02","lc07","vk01","vk02","vk07"}
function M.read(ctx)
 if not G.playing(G.player()) or wml.read_u8(G.MULTIPLAYER)~=0 then return nil end
 local flags,report={},{}
 for _,name in ipairs(names) do
  local hash=G.call(ctx,hashName,{G.cstr(ctx,name,0),0})
  local record=G.call(ctx,findRecord,{hash})
  local state="unknown"
  if G.pointer_ok(record) then
   state=(wml.read_u8(record+4)&0x40)~=0 and "complete" or "incomplete"
  end
  flags[name]=state
  report[#report+1]=name.."="..state
 end
 return flags,table.concat(report," ")
end
return M
