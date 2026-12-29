-- Physical atlas pixels increase; native HUD/map marker geometry keeps its original size.
local G=require('game')
local D=require('map_4k_runtime_data')
local M={ids={},count=-1}
local r32,rf,wf=wml.read_u32,wml.read_f32,wml.write_f32
function M.marker(ctx,id)
 local count=r32(0x8370DD60)
 if count==0 or id>=count then return end
 if count~=M.count then
  M.ids={};M.count=count
  for _,row in ipairs(D.markers) do
   local n=G.call(ctx,0x82643430,{0x82816484,G.cstr(ctx,row.name,0)})&0xFFFF
   if n<count then
    local p=0x82FF5EC8+n*20;local v=row.new
    if r32(p+4)==v[1] and r32(p+8)==v[2] and r32(p+12)==v[3] and r32(p+16)==v[4] then M.ids[n]=row.scale end
   end
  end
 end
 return M.ids[id]
end
wml.hook(0x8227E2E0,function(ctx)
 local scale=M.marker(ctx,ctx:r(7)&0xFFFF)
 local width,height=ctx:r(5)&0xFFFFFFFF,ctx:r(6)&0xFFFFFFFF
 ctx:call_original()
 if scale and G.pointer_ok(width) and G.pointer_ok(height) then wf(width,rf(width)/scale);wf(height,rf(height)/scale) end
end)
function M.arc(ctx)
 local scale=M.marker(ctx,ctx:r(3)&0xFFFF)
 if not scale then return false end
 local size=ctx:f(4);ctx:set_f(4,size/scale)
 local ok,err=pcall(function() ctx:call_original() end)
 ctx:set_f(4,size)
 if not ok then error(err) end
 return true
end
return M
