-- Only the car parked by this module. An absent handle is never evidence of damage.
local B={cost={Troy=7500,Lin=20000,Gat=22500,Dex=20000,Aisha=25000,Julius=30000}}
local thanks={Lin="You even parked it straight. Thanks.",Gat="Hey, both mirrors. I'm impressed.",Julius="Right where I left it. Appreciate that, playa.",Aisha="Thank you, baby. I hate looking for parking.",Troy="Hey, thanks for bringing it back.",Dex="Same number of doors and everything. Thanks."}
local offer={Lin="Take mine. I wanna see what you can do with it.",Gat="We're taking my car. You're driving.",Julius="Take my keys. Bring it back in one piece.",Aisha="We can take mine. Don't touch my seat.",Troy="My car's out front if you want it.",Dex="Take mine. I know it's got gas."}
function B.allow(s,c)
 return c.borrow~=nil or c.permission==s.token and s.token and s.rider==c.name or s:level(c.name)>=3
end
function B.invite(s,w,name)
 local c=s.api.parked and s.api.parked()
 if c and c.name==name and c.where=="church" and not c.drives and not c.moved and not c.wreck and w.guests and w.guests[name] and s.token and (s.api.random or math.random)()<.35 then
  c.permission=s.token
  return offer[name]
 end
end
function B.tick(f,p,s,w,at,handle)
 local v,G=f.voxel,f.G
 local c=v.car
 f.private=nil
 if not c or c.where~="church" or c.drives or not B.cost[c.name] then return end
 local o=v:object(c)
 if not o or wml.read_u32(o+68)~=c.handle or wml.read_u32(o+72)~=5 then return end
 local x,y,z=G.vec(o+20)
 local hp=wml.read_u32(o+G.V.HP)
 if hp==0 or hp>=0x80000000 then
  if c.borrow and not c.wreck then
   s.data.repairs=s.data.repairs or {}
   s.data.repairs[c.name]=true
   c.wreck=true;c.borrow=nil
  end
  return
 end
 local allow=B.allow(s,c)
 f.private={handle=c.handle,locked=not allow}
 if not c.borrow and handle==c.handle and allow and wml.read_u32(p+G.P.NOT_DRIVING)==0 then
  c.borrow={hp=hp,x=c.origin and c.origin[1] or c.x or x,z=c.origin and c.origin[3] or c.z or z}
 end
 local b=c.borrow
 if b then
  if not handle and (x-at[1])^2+(z-at[3])^2>22500 then c.borrow=nil;return end
  local distance=(x-b.x)^2+(z-b.z)^2
  if distance>144 then b.away=true end
  if b.away and distance<16 and handle~=c.handle then
   c.borrow=nil
   if hp>=b.hp and not c.thanked then
    c.thanked=true
    require("inner_rides").mail(s,c.name,"car.return",thanks[c.name])
   end
  end
 end
 if not allow and not handle and wml.read_u32(p+G.P.VEHICLE)~=c.handle and math.abs(y-at[2])<1.9 then
  local dx,dz=at[1]-x,at[3]-z
  local fx,fz=wml.read_f32(o+56),wml.read_f32(o+64)
  local side=math.abs(dx*fz-dz*fx)
  f.private.near=side>.4 and side<2.75 and math.abs(dx*fx+dz*fz)<2.15
 end
end
function B.settle(s,w,name,cash,charge)
 local cost=B.cost[name]
 if not cost or not (s.data.repairs or {})[name] or s.phase~="idle" or not require("inner_progress").allowed(s,w,name) or cash<cost or cash>0x7fffffff then return end
 if not charge(cost) then return end
 s.data.repairs[name]=nil
 local here=require("inner_street").near(w,name)
 table.insert(s.data.history,{who="Playa",contact=name,id="car.wreck",text="I wrecked your car. I'll cover it.",channel=here and "in person" or "sms",read=true})
 require("inner_rides").mail(s,name,"car.paid",({Lin="You're riding shotgun for a while.",Gat="Fuck. At least you walked away.",Julius="We can replace a car. Be careful out there.",Aisha="Baby, are you hurt? Forget the car.",Troy="I'll call the shop. You okay?",Dex="I'll get an estimate. You got a ride home?"})[name])
 return true
end
return B
