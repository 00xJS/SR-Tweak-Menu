-- Extras belong to the errand. Never borrow pedestrians or mission police.
local X={}
function X.stop(l)
 local d=l.on
 if not d or not d.extras then return end
 local left=l.field.jobs.left
 for _,v in ipairs(d.extras) do left[#left+1]=v.id end
 d.extras=nil
end
local function spawn(l,ctx,d,model,pt,role)
 local f=l.field
 local p=l.G.player()
 if not p or p==0 or f.crew:full(p) then return end
 local x,y,z=table.unpack(pt)
 local floor=f.body:floor(ctx,x,y,z)
 if not floor or math.abs(y-floor)>1 or not l.hall:unseen(ctx,p,x,floor,z) then return end
 local id,obj=f.jobs:person(ctx,p,model,{x,floor,z})
 if not id then return end
 local v={id=id,role=role}
 d.extras[#d.extras+1]=v
 return v
end
function X.begin(l,ctx,d,h)
 if not l.field.jobs or not l.field.body or not l.hall.unseen then return end
 d.extras={}
 if h.name=="Troy" and d.shop.id=="sr_gun_out" and l.random()<.4 then
  local at=d.shop.at
  local v=spawn(l,ctx,d,"LW_X_M_Officer_01",{at[1]+1.7,at[2],at[3]},"officer")
  if v then d.meeting=v end
 elseif #d.trip==1 and l.random()<.4 then
  local x,y,z=l.G.vec(h.o+20)
  for i,key in ipairs({"TS_X_M_Thug1-01","TS_X_M_Thug2-01"}) do
   local v=spawn(l,ctx,d,key,{x+(i==1 and -1.8 or 1.8),y,z+1},"saint")
   if v then v.offset=i==1 and -1.6 or 1.6 end
  end
 end
end
function X.step(l,ctx,d,dt)
 if not d.extras or #d.extras==0 then return end
 local h=l.hall.V:get(d.trip[1].id)
 if not h or not h.o or not h.out or h.mode=="listen" then return end
 local f,E=l.field,l.field.body
 local x,y,z=l.G.vec(h.o+20)
 for _,v in ipairs(d.extras) do
  local o=f.jobs:object(v.id)
  if o and wml.read_u32(o+68)==v.id and wml.read_u32(o+72)==1 and not E:down(o) and E:onFoot(o) then
   local a,b,c=l.G.vec(o+20)
   local dist=(x-a)^2+(z-c)^2
   if v.role=="saint" then
    v.wait=(v.wait or 0)-dt
    if v.wait<=0 and dist>9 and dist<2500 then
     E:walk(ctx,o,x+v.offset,y,z,dist>64 and 2 or 1)
     v.wait=2
    end
   elseif not v.gone and dist<16 and math.abs(b-y)<1.8 then
    if not v.time then E:halt(ctx,h.o);E:halt(ctx,o);v.time=0 end
    v.time=v.time+dt
    E:turn(ctx,o,x,z,dt);E:turn(ctx,h.o,a,c,dt)
    if (h.d or 99)<11 and not f.word then
     if not v.first then f.api.say("Officer","Didn't think you'd show up.");v.first=true
     elseif not v.second then f.api.say("Troy","I'm here. Make it quick.");v.second=true end
    end
    if v.time>=8 then
     v.gone=true
     E:walk(ctx,o,-721,-3.8,106,1)
     h.sent=nil
    else h.out.hold=true end
   end
  end
 end
end
return X
