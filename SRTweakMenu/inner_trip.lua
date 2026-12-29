-- Transient ride effects. Game-script navpoint names come from the local route list.
-- A passenger has no script name, so only use the exact handle created for this ride.
local T={}
function T.destination(field,ctx,name)
 local code=[[local g=_UGGlobals
 local old=rawget(g,"SRT_IC_destination")
 if old then
  ingame_effect_remove_navpoint(old)
  rawset(g,"SRT_IC_destination",nil)
 end]]
 if name then
  code=code..string.format([[
 local n=%q
 ingame_effect_add_navpoint(n,"mission_complete")
 rawset(g,"SRT_IC_destination",n)]],name)
 end
 field.guard:run("mark",function()
  if field.G.script(ctx,code,true)==false then error("destination unavailable") end
 end)
end

function T.clear(crew,ctx,a)
 local handle=a.beacon
 a.beacon,a.checked=nil,nil
 if handle and a.handle==handle and crew:object(a.id) then
  crew.guard:run("unmark",function() crew.G.call(ctx,0x82403F58,{handle,0}) end)
 end
end
function T.passenger(crew,ctx,a)
 if a.checked or not crew.guard or not crew.guard:allowed("unmark") then return end
 if not a.handle or a.kind~="ride" or a.phase~="placed" or not crew:object(a.id) then return end
 a.checked=true
 local G=crew.G
 local id=crew.guard:run("icon",function()
  return G.call(ctx,0x8217ABE8,{G.cstr(ctx,"icon_green",0)})
 end)
 if not id or id<0 or id>=wml.read_u32(0x8370D664) then return end
 a.beacon=crew.guard:run("beacon",function()
  G.call(ctx,0x82403C38,{1,a.handle,4,id,0x828398C4})
  return a.handle
 end)
end

-- Somebody who has to be killed: what the missions' own add_marker_npc shows, icon_red over them and
-- the red square map_act_kill on the radar. By handle, because ours have no script name.
function T.target(field,ctx,handle)
 local G=field.G
 return field.guard:run("target",function()
  local effect=G.call(ctx,0x8217ABE8,{G.cstr(ctx,"icon_red",0)})
  local icon=G.call(ctx,0x822EE9D0,{G.cstr(ctx,"map_act_kill",0)})
  if effect>=wml.read_u32(0x8370D664) or icon>=142 then return false end
  G.call(ctx,0x822EC550,{1,handle,icon,0xFFFFFFFF,0,0},0.0)
  G.call(ctx,0x82403C38,{1,handle,4,effect,0x828398C4})
  return true
 end)==true
end
function T.untarget(field,ctx,handle)
 field.guard:run("untarget",function()
  local G=field.G
  local icon=G.call(ctx,0x822EC5D8,{1,handle})
  if icon~=0 then G.call(ctx,0x822EC350,{icon,4}) end
  G.call(ctx,0x82403F58,{handle,0})
 end)
end
-- A car on the map, by handle, the way the chop shop's and the escort's own code do it (kind 10). icon: 66 is what the
-- missions put on a car to be taken, 2 the dot of a news van.
function T.pin(field,ctx,handle,icon)
 return field.guard:run("pin",function()
  field.G.call(ctx,0x822EC550,{10,handle,icon,0xFFFFFFFF,0,0},0.0)
  return true
 end)==true
end
function T.unpin(field,ctx,handle)
 field.guard:run("pin",function()
  local G=field.G
  local icon=G.call(ctx,0x822EC5D8,{10,handle})
  if icon~=0 then G.call(ctx,0x822EC350,{icon,4}) end
 end)
end
-- Same request as vehicle_exit_do (824DF888), without resolving an actor by script name.
function T.exit(crew,ctx,obj)
 if not crew.guard then return end
 local G=crew.G
 local ready=crew.guard:run("seated",function() return G.call(ctx,0x82448010,{obj})&255~=0 end)
 if not ready then return end
 crew.guard:run("exit",function()
  local q=G.buffer(ctx,1)
  local put=wml.write_u32
  put(q,obj);put(q+4,0xffffffff);put(q+8,0);put(q+12,0)
  for i=0,8,4 do put(q+16+i,wml.read_u32(0x83710764+i)) end
  put(q+28,0);wml.write_u8(q+32,0)
  G.call(ctx,0x8257B8E0,{q})
 end)
end
return T
