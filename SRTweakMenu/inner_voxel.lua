-- Their own cars, parked wherever they are waiting: beside the church, or for Lin at the Ultor Dome.
-- Model and look are the ones the game itself has for them: Lin's white Voxel in wr03, Julius' Zenith
-- in wr08, and the variants named Dex, JGat and Aisha in the vehicle table. The game has none for
-- Troy, so he drives a plain Capshaw. Lin always has hers. The others have theirs about every second
-- time. One car at a time. It comes and goes out of sight, stays as long as its owner does, and is
-- never taken from under the player.
local M={often=.5,near=95,sight=45,gone=70,long=2.7,wide=1.4}
M.church={-720.07,-3.86,88.78,2.018}
-- Where the game's own missions leave cars at the church: at the side, and in the lot across from where the first one starts.
M.lots={M.church,{-758.24,-3.86,57.64,-1.886},{-751.22,-3.86,56.91,2.494},{-755.63,-3.86,57.25,.160}}
function M.pick() return math.random()<.4 and 1 or 1+math.random(#M.lots-1) end
M.cars={Lin={"car_4dr_sports01","Lin"},Dex={"car_2dr_sports03","Dex"},Gat={"car_2dr_sports04","JGat"},
 Aisha={"car_4dr_luxury01","Aisha"},Julius={"car_2dr_exoticsports03","Little"},Troy={"car_4dr_std01"}}
M.__index=M
function M.new(field) return setmetatable({field=field,G=field.G,log=field.log,wait=0,left={},saved={}},M) end
local function flat(ax,az,bx,bz) return math.sqrt((ax-bx)^2+(az-bz)^2) end
function M:object(c)
 if self.field.F.people.alive(c.handle) then return wml.read_u32(self.G.OBJECTS+12+(c.handle&0xFFFF)*16) end
end
-- Level ground under all of it and nothing standing in it. The measured height, or nil.
function M:clear(ctx,x,y,z,yaw)
 local E=self.field.body
 local s,c=math.sin(yaw),math.cos(yaw)
 local floor=E:floor(ctx,x,y,z)
 if not floor or math.abs(floor-y)>1 then return end
 local corner={}
 for i,v in ipairs({{1,1},{1,-1},{-1,-1},{-1,1}}) do
  local u,w=x+s*v[1]*M.long+c*v[2]*M.wide,z+c*v[1]*M.long-s*v[2]*M.wide
  local f=E:floor(ctx,u,floor,w)
  if not f or math.abs(f-floor)>.35 then return end
  corner[i]={u,w}
 end
 for _,h in ipairs({.5,1.1}) do
  for i,a in ipairs(corner) do
   local b,o=corner[i%4+1],corner[(i+1)%4+1]
   if E:hit(ctx,a[1],floor+h,a[2],b[1],floor+h,b[2]) or E:hit(ctx,a[1],floor+h,a[2],o[1],floor+h,o[2]) then return end
  end
 end
 return floor
end
-- Whether this one came by car. Johnny's Venom is the player's after the end of the Vice Kings.
local vehicleReward={Gat="vk09",Aisha="vk09",Dex="lc10",Julius="wr09"}
function M:drives(a)
 if not M.cars[a.name] then return false end
 if a.drives==nil then
  local world=self.field.world
  a.drives=a.name=="Lin" or math.random()<M.often and not (vehicleReward[a.name] and world.done and world:done(vehicleReward[a.name]))
 end
 return a.drives
end
-- Whose car it is about: the one that is parked, as long as its owner is there. Then Lin.
function M:owner()
 local first
 for _,a in ipairs(self.field.crew.list) do
  if a.phase~="wanted" and a.phase~="leaving" and self:drives(a) then
   if self.car and self.car.id==a.id then return a end
   if not first or a.name=="Lin" then first=a end
  end
 end
 return first
end
-- Where they are: "church", "dome", and the spots to try there.
function M:wanted(a)
 if not a then return end
 if a.kind=="guest" or a.kind=="ride" and a.phase=="placed" and a.name~="Lin" then
  a.lot=a.lot or M.pick()
  local list={M.lots[a.lot]}
  for i,v in ipairs(M.lots) do if i~=a.lot then list[#list+1]=v end end
  return "church",list
 end
 local r=self.field.routes and self.field.routes.Lin
 if a.kind=="ride" and r and a.at and flat(a.at[1],a.at[3],r.at[1],r.at[3])<20 then
  local list={}
  for _,d in ipairs({4.5,6.5,9}) do
   for i=0,7 do
    local t=i*math.pi/4
    list[#list+1]={r.pickup[1]+math.sin(t)*d,r.pickup[2],r.pickup[3]+math.cos(t)*d,t+math.pi/2}
   end
  end
  return "dome",list
 end
 return "with them"
end
-- One car on a spot {x,y,z,yaw}: its handle, or nil. look: the name of a variant of the game's own.
function M:make(ctx,model,look,spot,floor)
 local G=self.G
 return self.field.guard:run("car",function()
  local index=G.call(ctx,G.VEHICLE_INDEX,{G.cstr(ctx,model,0)})
  if index==0xFFFFFFFF then return end
  local s,c=math.sin(spot[4]),math.cos(spot[4])
  local pos=G.floats(ctx,{spot[1],floor+.6,spot[3],0},0)
  local rows=G.floats(ctx,{c,0,-s,0,1,0,s,0,c},16)
  local h=G.call(ctx,G.VEHICLE_CREATE,{7,2,index,pos,rows,0,0,look and G.cstr(ctx,look,1) or 0},0.0,{{84,4,0},{95,1,0},{100,4,0}})
  if h==0 then return end
  local car=G.call(ctx,G.VEHICLE_FROM_HANDLE,{h})
  if not G.pointer_ok(car) then return end
  G.call(ctx,G.VEHICLE_MODEL_REF,{car,5})
  G.call(ctx,G.VEHICLE_PLACE,{car,pos,rows,0})
  return h
 end)
end
function M:park(ctx,a,where,spot,floor)
 local own=M.cars[a.name]
 local handle=self:make(ctx,own[1],own[2],spot,floor)
 if not handle then self.off=true;self.log("[IC] "..a.name.."'s car could not be parked");return end
 self.car={origin={spot[1],floor,spot[3]},handle=handle,where=where,id=a.id,name=a.name,
  moved=where=="church" and flat(spot[1],spot[3],M.church[1],M.church[3])>3 or nil}
 self.saved[where.."."..a.name]={spot[1],floor,spot[3],spot[4]}
 self.log(string.format("[IC] %s's car at the %s, %.1f %.1f",a.name,where,spot[1],spot[3]))
end
-- Everything we parked that nobody needs any more goes once the player is not in it and not looking.
function M:occupied(handle,except)
 local G=self.G
 -- Only when a car would actually be removed. Include passengers and non-player drivers.
 for i=0,4095 do
  local o=wml.read_u32(G.OBJECTS+12+i*16)
  if o~=0 and o~=except and G.pointer_ok(o) and wml.read_u32(o+72)==1 and wml.read_u32(o+G.P.VEHICLE)==handle then return true end
 end
 return false
end
-- Only remember a stable, empty, intact vehicle. Never serialize a handle.
function M:remember(c,o,x,y,z)
 local G=self.G
 local hp=G.V and G.V.HP and wml.read_u32(o+G.V.HP) or 0
 if hp==0 or hp>=0x80000000 then return end
 local fx,fz=wml.read_f32(o+56),wml.read_f32(o+64)
 if math.abs(fx*fx+fz*fz-1)<.08 and math.abs(x)<10000 and math.abs(z)<10000 and math.abs(y)<1000 then
  self.saved[c.where.."."..c.name]={x,y,z,math.atan(fx,fz)}
 end
end
function M:tidy(ctx,p,at,now)
 local G=self.G
 for i=#self.left,1,-1 do
  local c=self.left[i]
  local o=self:object(c)
  if not o then table.remove(self.left,i)
  elseif wml.read_u32(p+G.P.VEHICLE)~=c.handle then
   local x,y,z=G.vec(o+20)
   local d=flat(at[1],at[3],x,z)
   if now or d>M.gone or d>12 and self.field.hall:unseen(ctx,p,x,y,z) then
    if not self:occupied(c.handle) then
     if not now and not c.drives and c.sample and flat(x,z,c.sample[1],c.sample[3])<.15 and math.abs(y-c.sample[2])<.15 then
      self:remember(c,o,x,y,z)
     end
     self.field.F.people.destroy(ctx,c.handle)
     table.remove(self.left,i)
    end
   end
   c.sample={x,y,z}
  else c.sample=nil end
 end
end
function M:tick(ctx,p,at,dt,free)
 local a=self:owner()
 local where,spots=self:wanted(a)
 local c=self.car
 local o=c and self:object(c)
 if c and not o then self.car,c=nil,nil;self.over=true end
 if c then
  -- Somebody drove it off: then it is not theirs to stand beside.
  local x,y,z=self.G.vec(o+20)
  if dt>0 then
   c.sampleAge=(c.sampleAge or 0)+dt
   if c.sampleAge>=.5 then
    c.sampleAge=0
    c.sample,c.previous=c.previous,{x,y,z}
   end
  end
  c.x,c.z=c.x or x,c.z or z
  c.moved=c.moved or flat(x,z,c.x,c.z)>3
 end
 if c and not c.borrow and (not where or c.id~=a.id or where~="with them" and where~=c.where) then
  if wml.read_u32(p+self.G.P.VEHICLE)==c.handle then c.sample=nil end
  self.left[#self.left+1]=c
  self.car,c=nil,nil
 end
 if not a or self.last~=a.id then self.over,self.last=nil,a and a.id end
 self.field.hall.V.car=c~=nil and c.name=="Lin" and c.where=="church" and not c.moved or nil
 self.tidyWait=(self.tidyWait or 0)-dt
 if self.tidyWait<=0 then self:tidy(ctx,p,at);self.tidyWait=.5 end
 self.wait=self.wait-dt
 if c or self.off or self.over or not spots or not free or self.wait>0 or #self.left>1 or self.left[1] and (not self.left[1].drives or self.left[1].name==a.name) then return end
 self.wait=1
 if not self.field.guard:allowed("car") or not self.field.guard:allowed("probe") then return end
 local saved=self.saved[where.."."..a.name]
 if saved then
  -- Do not substitute a nearby duplicate when the original spot is distant or occupied.
  for _,t in ipairs(spots) do
   if flat(saved[1],saved[3],t[1],t[3])<.1 then saved=nil;break end
  end
  if saved then spots={saved} end
 end
 for _,t in ipairs(spots) do
  local d=flat(at[1],at[3],t[1],t[3])
  if d<M.near and d>8 and (d>M.sight or self.field.hall:unseen(ctx,p,t[1],t[2],t[3])) then
   local floor=self:clear(ctx,t[1],t[2],t[3],t[4])
   if floor then return self:park(ctx,a,where,t,floor) end
  end
 end
end
-- A story mission is starting: at once, unless the player is sitting in it.
function M:leave(ctx,p)
 if self.car then self.car.borrow=nil;self.left[#self.left+1]=self.car;self.car=nil end
 self.field.hall.V.car=nil
 if p and p~=0 then self:tidy(ctx,p,{self.G.vec(p+20)},true) end
end
-- The world is gone, and the cars with it.
function M:drop() self.saved={};self.last=nil;self.car,self.over,self.off,self.left,self.wait=nil,nil,nil,{},0 end
return M
