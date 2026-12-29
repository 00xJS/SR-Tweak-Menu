-- Somebody goes home from the church while the player is there: out the front on foot, or to their car and off. Until 2.6.181
-- they only ever vanished when nobody looked. The player can stop them for a word (inner_visit: h.out). "work": they have
-- to handle something and will not come along. "free": the player caught them at the right time, and the rest is as always.
local Rooms=require("inner_rooms")
local L={first={100,220},rest={220,420},drive=.85,work=.55,board=9,speed=32}
L.__index=L
-- Out to the street and down it. Both ways, and from behind the church. Points of the game's own around the church.
L.ways={
 front={{{-727.2,-3.86,67.8},{-718.9,-3.99,54.5},{-753,-4,37.7},{-784.9,-3.99,60.7}},
  {{-727.2,-3.86,67.8},{-715.4,-3.99,84.8},{-721,-3.8,106}}},
 back={{{-730.3,-3.86,103.3},{-721,-3.8,106},{-715.4,-3.99,84.8}}}}
-- On streets some way off, for the ones who drive.
L.far={{-818.3,-4,370.9},{-513.3,-4,339.6},{-878.4,-2.8,-184.9},{-1004.9,4,-32.9},{-782.1,-4,290.2}}
local function flat(ax,az,bx,bz) return math.sqrt((ax-bx)^2+(az-bz)^2) end
function L.new(hall)
 return setmetatable({hall=hall,field=hall.field,G=hall.G,names={},random=math.random,wheel=require("inner_wheel").new(hall.G,hall.guard)},L)
end
function L:between(t) return t[1]+self.random()*(t[2]-t[1]) end
function L:clear() require("inner_extras").stop(self);self.on,self.wait,self.next=nil,nil,nil;for k in pairs(self.names) do self.names[k]=nil end end
-- Their own car, still where they left it.
function L:car(a)
 local x=self.field.voxel
 local c=x and x.car
 if c and c.id==a.id and c.where=="church" and x:drives(a) then
  local o=x:object(c)
  if o and wml.read_u32(self.G.player()+self.G.P.VEHICLE)~=c.handle and (not c.x or flat(c.x,c.z,wml.read_f32(o+20),wml.read_f32(o+28))<3) then return c.handle,o end
 end
end
-- Beside the driver's door.
local function door(G,o)
 local x,y,z=G.vec(o+20)
 local s,c=wml.read_f32(o+56),wml.read_f32(o+64)
 return {x-c*1.7,y,z+s*1.7}
end
-- Street, shop front, then the store marker from shops_sr_city.
L.smokes={{-727.2,-3.86,67.8},{-718.9,-3.99,54.5},{-715,-3.6,32.8},{-704.9,-3.5,36.5},{-705.2,-3.5,39.6}}
function L:way(h)
 local st=Rooms.stations[h.spot.station]
 local list=st and st.out and L.ways.back or L.ways.front
 return list[1+math.floor(self.random()*#list*.9999)]
end
function L:pick(s,w,g)
 local list,n={},0
 local host=require("inner_host").of(s,s.lateWorld)
 for _,row in ipairs(g.list) do
  local h=row.id and self.hall.V:get(row.id)
  if h and h.o then
   n=n+1
   if row.name~="Aisha" and (h.mode=="stay" or h.mode=="go") and not h.partner and not h.home and not (s.task and s.task.name==row.name) and row.name~=host and s.rider~=row.name then list[#list+1]=row end
  end
 end
 if n<2 or #list==0 then return end
 if self.next then for _,r in ipairs(list) do if r.name==self.next then return r end end end
 return list[1+math.floor(self.random()*#list*.9999)]
end
function L:begin(ctx,s,w,g)
 local row=self:pick(s,w,g)
 self.next=nil
 if not row then return end
 local h,a=self.hall.V:get(row.id),self.field.crew:get(row.id)
 local kind=self.random()<L.work and "work" or "free"
 local handle,o=self:car(a)
 if handle and self.random()>=L.drive then handle=nil end
 local smoke=row.name=="Troy" and kind=="free" and self.random()<.6
 if smoke then handle=nil end
 if kind=="free" and not handle and self.field.tasks and (smoke or self.random()<.45) then
  local id=(smoke and self.random()<.65 or not smoke and self.random()<.5) and "sr_liquor_out" or "sr_gun_out"
  for _,shop in ipairs(self.field.tasks.list or {}) do
   if shop.id==id then
    local route=id=="sr_liquor_out" and {L.smokes[1],L.smokes[2],L.smokes[3],L.smokes[4],shop.at}
      or {L.smokes[1],L.ways.front[2][2],L.ways.front[2][3],shop.at}
    return require("inner_errand").start(self,ctx,s,g,h,route,shop)
   end
  end
 end
 self.on={id=row.id,name=row.name,kind=kind,car=handle,smoke=smoke}
 self.names[row.name]=kind
 self.hall.V:depart(ctx,h,smoke and L.smokes or handle and {door(self.G,o)} or self:way(h),kind)
 if handle then require("inner_driveout").plan(self,ctx,g,self.on,o,door(self.G,o)) end
 if smoke then h.out.smokes=true end
 self.hall.log("[IC church] "..row.name.." goes home"..(handle and " by car, " or " on foot, ")..kind)
end
-- They are out of the building and out of our hands. The crew takes them off the street once nobody sees it.
function L:let(d,a)
 self.hall:take(d.id)
 a.out=true
 self.field.crew:release(d.id)
 self:over()
end
function L:over()
 require("inner_extras").stop(self)
 if self.on then self.names[self.on.name]=nil end
 self.on=nil
 self.wait=self:between(L.rest)
end
function L:tick(ctx,s,w,dt,g,o)
 local d=self.on
 if d and d.trip then return require("inner_errand").tick(self,ctx,s,w,dt,o) end
 if not d then
  if not self.wait then self.wait=self:between(L.first) end
  if o.free and o.idle and not o.open and not o.talkTo then self.wait=self.wait-dt end
  if self.wait<=0 then
   self.wait=20
   if s.phase=="idle" and not o.open and not o.talkTo then self:begin(ctx,s,w,g) end
  end
  return
 end
 local h,a=self.hall.V:get(d.id),self.field.crew:get(d.id)
 -- An accepted job takes priority over an earlier walk home.
 if d.friends and (not h or not a or a.phase~="placed" or not d.boarding and (s.task or s.rider)) then
  require("inner_driveout").finish(self,ctx,d)
 end
 if h and a and a.phase=="placed" and not d.boarding and (s.task and s.task.name==d.name or s.rider==d.name) then
  h.out,h.departed=nil,nil
  if h.mode~="listen" then self.hall.V:back(ctx,h) end
  return self:over()
 end
 -- Along with the player after all, or gone some other way.
 if not h or not a or a.phase~="placed" then return self:over() end
 local handle,car
 if d.car then
  handle,car=self:car(a)
  if not handle then
   -- Somebody took it. Then on foot.
   require("inner_driveout").finish(self,ctx,d)
   d.car,d.boarding=nil,nil
   h.departed=nil
   self.hall.V:depart(ctx,h,self:way(h),d.kind)
   return
  end
 end
 if d.friends and not d.boarding and (not o.free or o.open or o.talkTo or not require("inner_driveout").ready(self,ctx,d,car,dt,h)) then return end
 if h.mode~="gone" and not (d.boarding and h.mode=="lost") then d.boarding=nil;return end
 if not d.car then return self:let(d,a) end
 if not o.free then return end
 local obj=h.o
 if not d.boarding then
  d.boarding=0
  if not self.wheel:enter(ctx,obj,car,0) then d.boarding=L.board end
  return
 end
 d.boarding=d.boarding+dt
 if self.wheel:inside(obj,car) then
  local first=math.floor(self.random()*#L.far*.9999)
  for i=0,#L.far-1 do
   if self.wheel:go(ctx,car,{L.far[1+(first+i)%#L.far]},false) then self.wheel:limit(car,L.speed);break end
  end
  require("inner_driveout").finish(self,ctx,d,car)
  a.drives=handle
  if self.field.voxel.car then self.field.voxel.car.drives=true end
  self.hall.log("[IC church] "..d.name.." drives off")
  return self:let(d,a)
 elseif d.boarding>L.board then
  require("inner_driveout").finish(self,ctx,d,car)
  d.car=nil;h.departed=nil
  self.hall.V:depart(ctx,h,self:way(h),d.kind)
 end
end
return L
