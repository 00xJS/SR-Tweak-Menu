-- Read-only trace. No engine calls other than the original function.
-- The one place the version is written for the log and for inner_guard. mod.ini has to match.
local M={version="2.6.201"}
local events={
 {0x82212728,"start"},{0x82212BB0,"end"},{0x82211FC0,"decision"},
 {0x822101D8,"cancel"},{0x824D2D58,"failure"},{0x824D2E88,"checkpoint"},{0x824C6A30,"objective"},
 {0x8221B3F8,"death"},{0x82202358,"arrest"},{0x82200D98,"respawn"},
 {0x82201D30,"teardown"},{0x822141A0,"reset"},{0x82207428,"save"},
 {0x82208C48,"load"},{0x82208640,"restore"}
}
function M.install(G,api,sink,quiet,profileOnly)
 if M.installed then return end
 M.installed=true
 local word,byte=api.read_u32,api.read_u8
  -- Argument n of a game script call: its text, or its number.
 local function argument(ctx,n)
  local L=ctx:r(3)
  if not G.pointer_ok(L) then return end
  local base=word(L+12)
  if not G.pointer_ok(base) then return end
  local at=base+(n-1)*8
  if at>=word(L+8) then return end
  local kind,value=word(at),word(at+4)
  if kind==3 then return string.unpack(">f",string.pack(">I4",value)) end
  if kind~=4 or not G.pointer_ok(value) then return end
  local out={}
  for i=0,63 do
   local c=byte(value+16+i)
   if c==0 then return table.concat(out) end
   if c<32 or c>126 then return end
   out[#out+1]=string.char(c)
  end
 end
 local function read(ctx,name)
  local mission=word(0x82B3106C)
  local label="-"
  if mission>=0x82B313A8 and (mission-0x82B313A8)%100==0 and
    (mission-0x82B313A8)//100<math.min(word(0x82B31084),1024) then
   label=""
   for i=4,34 do
    local c=byte(mission+i)
    if c==0 then break end
    if c<32 or c>126 then label="?";break end
    label=label..string.char(c)
   end
  end
  local value,tag,key="-",nil,nil
  if name=="lights" then value="wr06_scene02"
  elseif name=="failure" then
   key=argument(ctx,2)
   value=key or "-"
  elseif name=="objective" then tag=argument(ctx,1)
  -- A nag line is not a new objective.
  elseif name=="checkpoint" and argument(ctx,2)==1 then tag=argument(ctx,1) end
  if tag then value=tag end
  if name=="decision" or name=="cancel" then value=ctx:r(3)&255
  elseif name=="end" then value=ctx:r(4)&255
  elseif name=="arrest" then value=tostring(ctx:r(3)==word(0x8309ABEC))
  elseif name=="load" then
   local ptr=word(0x82B2FD94)
   if G.pointer_ok(ptr) then value=string.format("%08X",word(ptr)) end
  end
  return {tag=tag,key=key,cancelled=byte(0x82B30F3A)~=0,pending=word(0x827E6980),state=word(0x82B31080),label=label,value=value,player=word(0x8309ABEC),
   clock=word(0x827AA6E0),replay=byte(0x8370DB31),mp=byte(0x8370E9F6)}
 end
 local function after(name,b)
  local extra=""
  if name=="failure" then
   -- The game takes only the first reason. It then starts the delay before the screen.
   b.accepted=b.key~=nil and b.pending>=0x80000000 and word(0x827E6980)<0x80000000
   extra=" accepted="..tostring(b.accepted)
  elseif name=="respawn" then
   if not G.pointer_ok(b.player) or b.player~=word(0x8309ABEC) or word(b.player+4024)~=0xffffffff then return end
   extra=" finished"
  elseif name=="start" then b.active=read(nil,"active").label;extra=" active="..b.active
  elseif name=="save" then
   local buffer=word(0x82B2FC28)
   if G.pointer_ok(buffer) then b.crc=word(buffer);extra=string.format(" candidate=%08X",b.crc) end
  end
  if name=="save" or name=="load" or name=="teardown" or name=="reset" then require("playa_identity").event(name,b) end
  if sink then sink:enqueue(name,b) end
  if quiet then return end
  api.log(string.format("[IC probe] %s ms=%d mission=%s state=%d>%d value=%s replay=%d mp=%d%s",
   name,b.clock,b.label,b.state,word(0x82B31080),b.value,b.replay,b.mp,extra))
 end
 for _,entry in ipairs(events) do
  local addr,name=entry[1],entry[2]
  local failed=false
  local function hook(ctx)
   if failed then return ctx:call_original() end
   local ok,b=pcall(read,ctx,name)
   ctx:call_original()
   if ok then ok,b=pcall(after,name,b) end
   if not ok then
    failed=true
    if sink then sink.failed=true end
    pcall(api.log,"[IC probe] disabled "..name.." "..tostring(b))
   end
  end
  if (not profileOnly or name=="save" or name=="load" or name=="teardown" or name=="reset") and not G.hook(addr,hook) then if sink then sink.failed=true end;api.log("[IC probe] unavailable "..name) end
 end
 if profileOnly then return end
 -- Local script registration pair at stack offsets 408/40c in the 824E2690 block.
 -- Only observe cutscene_play_do on this build. Never let this optional hook disable the probe.
 local function supported()
  return sink and api.read_u32(0x824CB790)==0x7D8802A6 and api.read_u32(0x824CB7B4)==0x4802429D
    and api.read_u32(0x824E2694)==0x3BBDA494 and api.read_u32(0x824E2798)==0x396BB790
 end
 local ok,match=pcall(supported)
 if ok and match then
  local failed=false
  local function scene(ctx)
   local good,b
   if not failed then
    good,b=pcall(function()
     if argument(ctx,1)~="wr06_scene02" then return end
     return read(ctx,"lights")
    end)
   end
   ctx:call_original()
   if failed then return end
   if good and b then good=pcall(after,"lights",b) end
   if not good then failed=true;api.log("[IC] Lights Out observer disabled") end
  end
  if G.hook(0x824CB790,scene) then api.log("[IC] Lights Out observer ready") end
 elseif sink then api.log("[IC] Lights Out observer unavailable") end
 api.log("[IC probe] ready "..M.version)
end
return M
