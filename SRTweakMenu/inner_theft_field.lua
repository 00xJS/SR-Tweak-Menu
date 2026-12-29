-- The car Lin wants (inner_theft): put on one of the game's own parking spots while nobody looks, locked when Locked
-- Cars is on, watched on its way to Rim Jobs, and taken away there in the dark. One car, never saved: after a load it
-- stands there again.
local T=require("inner_theft")
local Chase=require("inner_pursuit")
local CrewTask=require("inner_task_field")
local W={near=95,sure=60,sight=45,shop=16,far=120,tries=8,bent=.75}
W.__index=W
local r32=function(a) return wml.read_u32(a) end
local function flat(a,b) return math.sqrt((a[1]-b[1])^2+(a[3]-b[3])^2) end
function W.new(field) return setmetatable({field=field,G=field.G,F=field.F,log=field.log,wait=0,tries=0},W) end
-- Left to itself: the parked cars' own cleaning takes it once nobody is in it or looking (inner_voxel).
function W:leave()
 local c=self.car
 if c then table.insert(self.field.voxel.left,{handle=c.handle,where="theft",name="Lin",id=0}) end
 if c and c.guards then
  local left=self.field.jobs.left
  for _,handle in ipairs(c.guards.crowd) do
   left[#left+1]=handle
  end
 end
 self.car=nil
end
function W:drop() self.said,self.joined,self.home=nil,nil,nil;self.car,self.was,self.off,self.job,self.wait,self.tries=nil,nil,nil,nil,0,0 end
local function spots(j)
 local place=T.place(j)
 local out={place.at}
 for _,v in ipairs(place.more) do out[#out+1]=v end
 return out
end
function W:park(ctx,p,s,w,at,j)
 local voxel=self.field.voxel
 local close,free=false,false
 for _,t in ipairs(spots(j)) do
  local d=flat(at,t)
  -- (further off the ground may not be loaded yet, and that looks the same)
  close=close or d<W.sure
  if d<W.near and d>8 then
   local floor=voxel:clear(ctx,t[1],t[2],t[3],t[4])
   free=free or floor~=nil
   if floor and (d>W.sight or self.field.hall:unseen(ctx,p,t[1],t[2],t[3])) then
    local handle=voxel:make(ctx,j.model,nil,t,floor)
    if not handle then
     self.off=true
     self.log("[IC] the car for Lin could not be parked")
     T.gone(s,w)
     return
    end
    self.car={handle=handle,at={t[1],floor,t[3]}}
    self.tries=0
    local o=self.field.jobs:object(handle)
    if j.locked and o then pcall(function() require("car_theft").lock(o) end) end
    self.log(string.format("[IC] the %s for Lin at %.1f %.1f%s",j.car,t[1],t[3],j.locked and ", locked" or ""))
    return
   end
  else free=true end
 end
 -- Something stands on every one of them.
 self.tries=close and not free and self.tries+1 or 0
 if self.tries>=W.tries then self.tries=0;T.move(s,w) end
end
-- Use the same placement and model limits as the other Inner Circle jobs.
-- Keep these actors on the car record so a world change drops all their handles.
function W:dealership(ctx,p,s,c,j,at,inside,dt,former)
 local distance=flat(at,c.at)
 if not c.guards and distance>12 and distance<60 and not c.started then
  local owner=self.field.jobs:owner(ctx,T.place(j).at)
  if owner=="ours" then
   owner=(s.api.random or math.random)()<.2 and former or nil
  end
  local group=CrewTask.new(self.field)
  group.crowd={}
  if owner~=nil and owner~="ours" then
   group:post(ctx,p,owner,CrewTask.around(c.at,4,1.5),2)
  end
  group.team=owner
  group.health={}
  for _,handle in ipairs(group.crowd) do
   local person=self.field.jobs:object(handle)
   if person and person~=0 then group.health[handle]=wml.read_f32(person+self.G.P.HEALTH) end
  end
  c.guards=group
 end
 local group=c.guards
 if not group then return false end
 group.order=(group.order or 0)-dt
 for _,handle in ipairs(group.crowd) do
  local person=self.field.jobs:object(handle)
  if person and person~=0 and group.health[handle] then
   local health=wml.read_f32(person+self.G.P.HEALTH)
   if health<group.health[handle] then group.alerted=true end
   group.health[handle]=health
  elseif group.health[handle] then
   group.health[handle]=nil
  end
 end
 if distance<75 and (inside or group.alerted or c.started) and group.order<=0 then
  group.order=4
  for _,handle in ipairs(group.crowd) do
   local person=self.field.jobs:object(handle)
   if person and person~=0 and (group.health[handle] or 0)>0 then
    self.field.jobs:attack(ctx,person,p)
   end
  end
 end
 return group.alerted==true
end
-- Whoever asked for the car and comes along. They join like somebody who helps with crew work.
function W:company(ctx,p,s,w,j,at,dt,free)
 if not j.with then self.said=nil;return end
 local a,o=self.field.tasks:person(ctx,s,j.with)
 self.said=(self.said or 0)+(free and dt or 0)
 if not a or wml.read_f32(o+self.G.P.HEALTH)<=0 then
  -- After loading a game they are not there any more, and somebody who went down does not come back for this one.
  if self.said>20 or self.joined then j.with,self.joined=nil,nil end
  return
 end
 if a.phase=="placed" and a.kind=="guest" then
  if free and self.said>2.5 and not self.field.talkTo then self.field.tasks:along(ctx,p,s,j.with) end
 elseif a.phase=="with" then
  self.joined=true
  if flat(at,{self.G.vec(o+20)})<15 then w.theft.with=j.with end
  local car=r32(p+self.G.P.VEHICLE)
  w.theft.withCar=car~=0 and car~=0xFFFFFFFF and r32(o+self.G.P.VEHICLE)==car or nil
 elseif a.phase=="leaving" then j.with,self.joined=nil,nil end
end
-- The car is where it belongs. At first they go their own way, later they want a ride back, and in the end they stay.
W.ride=900
function W:homeward(ctx,p,s,at,dt,free)
 local h=self.home
 if s.theftHome then h={who=s.theftHome.who,level=s.theftHome.level,time=0};self.home,s.theftHome,self.joined=h,nil,nil end
 if not h or not free then return end
 local a=self.field.tasks:person(ctx,s,h.who)
 if not a or a.phase~="with" then self.home=nil;return end
 h.time=h.time+dt
 local function go() a.farewell=true;self.field.crew:release(a.id);self.home=nil end
 if not h.asked then
  if h.time<6 or self.field.word then return end
  h.asked=true
  T.aside(s,h.who,"bye")
  if h.level>=4 then self.home=nil elseif h.level<2 then h.leave=h.time+4 end
 elseif h.leave then
  if h.time>=h.leave then a.rimFade=true;go() end
 elseif s.task or h.time>W.ride then self.home=nil -- something else came up: they simply stay
 elseif flat(at,require("inner_rooms").church)<45 and r32(p+self.G.P.NOTORIETY+4*24)==0 and (self.field.w and self.field.w.speed or 0)<2 then
  T.aside(s,h.who,"home")
  go()
 end
end
function W:tick(ctx,p,s,w,at,dt,free)
 local field=self.field
 local ok=not self.off and field.guard:allowed("car") and field.guard:allowed("probe") and not field.voxel.off
 local j=s.data.theftJob
 local was=self.was
 local church=require("inner_rooms").church
 w.theft={off=not ok or nil,near=flat(at,church)<require("inner_rooms").far or nil}
 self.was=w.theft
 -- Delivered: gone in the dark, or later when nobody looks.
 if was and was.done and self.car then
  local handle=self.car.handle
  self:leave()
  field.screen:start(ctx,{out=.5,hold=1,back=.7,run=function(c)
   local q=self.G.player()
   -- (whoever came along may still sit in it: then it goes later, when nobody looks)
   if self.F.people.alive(handle) and (q==0 or r32(q+self.G.P.VEHICLE)~=handle) and not field.voxel:occupied(handle) then self.F.people.destroy(c,handle) end
  end})
 end
 self:homeward(ctx,p,s,at,dt,free)
 if not j or j.stage=="meet" then self:leave();self.job=nil;return end
 self:company(ctx,p,s,w,j,at,dt,free)
 if self.job and self.job~=j then self:leave() end
 self.job=j
 local c=self.car
 local o=c and field.jobs:object(c.handle)
 if o then
  local t,G=w.theft,self.G
  local pos={G.vec(o+20)}
  local hp=r32(o+G.V.HP)
  if hp>=0x80000000 then hp=0 end
  c.at=pos
  t.here=true
  t.inside=r32(p+G.P.VEHICLE)==c.handle and r32(p+G.P.NOT_DRIVING)==0
  if t.inside then
   c.hp=c.hp or hp
   if j.variant=="wired" and c.hp>0 and c.previous and hp>0 and hp<c.previous then
    t.damage=(c.previous-hp)/c.hp
    -- Only the requested car, only damage observed while the Playa drives it.
    local buffer=math.floor((c.previous-hp)*.5)
    if buffer>0 and G.vehicle_alive(o,c.handle) then hp=hp+buffer;wml.write_u32(o+G.V.HP,hp) end
   end
   c.previous=hp
  else c.previous=nil end
  t.hurt=c.hp~=nil and hp<c.hp*W.bent or nil
  t.wrecked=hp==0 or nil
  if hp>0 then c.seenAlive=true end
  t.far=not t.inside and flat(at,pos)>W.far or nil
  local d,dy=Chase.distance(j,pos,field)
  if free and not t.wrecked and j.variant~="wreck" then
   local former=j.dealer and ({2,2,1})[j.dealer] or j.kind=="pick" and ({0,0,1})[j.place] or ({1,2,1})[j.place]
   local engaged=j.dealer and self:dealership(ctx,p,s,c,j,at,t.inside,dt,former)
   Chase.drive(self,ctx,p,s,w,c,dt,d,t.inside or engaged,T.place(j).at,former,engaged and c.guards.team or nil)
   t.pursued=c.pursuit and c.pursuit.base~=nil and not c.pursuit.over
  end
  local stars=r32(p+G.P.NOTORIETY+4*24)
  t.hot=t.pursued or stars>0 and stars<=5 or nil
  t.shop=d<W.shop and dy<6 or nil
  -- One that was wrecked before the player ever sat in it is only in the way.
  if t.wrecked and j.stage=="go" then t.confirmed=c.seenAlive;self:leave();self.wait=5 end
 elseif c then
  -- The game took it away. Next to the player that was no accident of the city.
  if j.stage=="bring" then
   if flat(at,c.at)<W.far then w.theft.here,w.theft.wrecked=true,true else w.theft.here,w.theft.far=true,true end
  else self:leave() end
 end
 self.wait=self.wait-dt
 if self.car or not ok or not free or j.stage~="go" or self.wait>0 then return end
 self.wait=1
 self:park(ctx,p,s,w,at,j)
end
-- Where the map leads: to the car, to its place, or to Rim Jobs.
function W:goal(s)
 local j=s.data.theftJob
 if not j or j.stage=="meet" or s.phase~="idle" then return end
 local t=self.was or {}
 if j.stage=="bring" and t.inside then
  local drop=require("inner_pursuit").drops[j.delivery]
  if drop then self.field.bare={drop[4],drop[5],drop[6]};return drop[1] end
  for _,v in ipairs(self.field.shopAt or {}) do if v[2]==self.field.rimJobs then return v[2] end end
  return
 end
 local to=self.car and self.car.at or T.place(j).at
 self.field.bare={to[1],to[2],to[3]}
 return self.car and "@theft.car."..j.stage or "@theft."..j.kind..j.place
end
return W
