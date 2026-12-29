-- What inner_wish.lua needs from the city: where the places are, whose corner is near, what the game has counted,
-- and the visit itself: both get out, black, a while later, both in the car again. What can be switched off after a
-- crash (inner_guard) is done without: they walk in and out themselves, and it still counts.
local Wish=require("inner_wish")
local W={}
W.__index=W
local FADE=0x8370D1A4
local HEALTH_MAX,HEALTH=1908,1912
local ENEMIES=0x40            -- human+3697: goes for whoever is an enemy
local GUN={Julius=true,Gat=true,Dex=true,Troy=true,Lin=true,Aisha=true}
-- What the game counts by itself: Los Carnales, Vice Kings, Rollerz, law enforcement killed.
W.stat={[0]=11,[1]=12,[2]=10,cops=14}
W.near,W.far,W.high=20,60,10  -- metres: there, left behind, not on the bridge above
W.fightFar=120                -- the same in the middle of a fight
W.stars={first=3,least=2}     -- cops: the first one down brings this many, and it stays at this many until it is done
W.corner=700                  -- metres: "that corner" is not across the river
W.sit=8                       -- seconds until it goes on for somebody who stays in the car
local r32,w32=function(a) return wml.read_u32(a) end,function(a,v) wml.write_u32(a,v) end
local function flat(a,b) return math.sqrt((a[1]-b[1])^2+(a[3]-b[3])^2) end
function W.new(field) return setmetatable({field=field,G=field.G,F=field.F,log=field.log},W) end
-- By the game's own name where that is loaded, else by where it is known to be: then only the route leads there.
function W:find(ctx,nav)
 self.places={}
 local named,all=0,0
 for kind,list in pairs(Wish.places) do
  local t={}
  for i,v in ipairs(list) do
   local at=nav(self.field,ctx,v.nav)
   all=all+1;if at then named=named+1 end
   t[i]={nav=at and v.nav or "@wish."..kind..i,at=at or v.at}
  end
  self.places[kind]=t
 end
 self.log("[IC] places for wishes: "..named.." of "..all.." by name")
end
function W:count()
 local world,out=self.field.world,{}
 for foe,id in pairs(W.stat) do out[foe]=world.stat and world:stat(id) or nil end
 return out
end
-- Gang corners somewhere near. Looked over by the favors' survey while nothing else is going on.
function W:turf(at)
 local out={}
 for _,v in ipairs(self.field.jobs.places or {}) do
  if type(v.owner)=="number" and flat(at,v.at)<W.corner then out[#out+1]=v end
 end
 return out
end
-- Black, a while later on the clock, and back.
function W:black(ctx,minutes)
 local world=self.field.world
 local m=world.minute and world:minute()
 local clock
 if m and minutes then m=(m+minutes)%1440;clock=string.format("set_time_of_day(%d,%d)",m//60,m%60) end
 return self.field.screen:start(ctx,{out=.6,hold=1.6,back=.8,code=clock})
end
function W:visit(ctx,p,s,w,o,at,dt)
 local v,wish,jobs=self.scene,s.wish,self.field.jobs
 if not v then v={step="out",time=0,foot=0};self.scene=v end
 v.time=v.time+dt
 local foot=r32(p+self.G.P.VEHICLE)==0
 local theirs=r32(o+self.G.P.VEHICLE)==0
 if v.step=="out" then
  v.foot=foot and v.foot+dt or 0
  -- Both of them on the curb, or one who takes their time.
  if v.foot>1.2 and theirs or v.foot>6 or not foot and v.time>W.sit then
   v.dark=self:black(ctx,wish.minutes)
   v.step,v.time="dark",0
  end
 elseif v.step=="dark" then
  if not v.cut and (v.dark and wml.read_f32(FADE)>=1 or not v.dark and v.time>1) then
   v.cut=true
   if Wish.kinds[wish.kind].heal then
    for _,q in ipairs({p,o}) do wml.write_f32(q+HEALTH,math.max(wml.read_f32(q+HEALTH),r32(q+HEALTH_MAX))) end
   end
   -- Straight back into the car, unless somebody would be seen jumping there.
   local car=v.dark and jobs:object(self.field.with)
   if car and flat({self.G.vec(car+20)},at)<W.far then
    if foot then jobs:seat(ctx,p,car,0) end
    if theirs then jobs:seat(ctx,o,car,1) end
   end
  end
  if v.time>(v.dark and 3 or 5) then v.step,v.time="back",0 end
 end
 if v.step=="back" then w.wishBack=true;wish.back=foot or theirs or nil end
end
-- Somebody to go after: not empty handed, and not down after ten seconds.
function W:fight(ctx,s,o)
 local jobs=self.field.jobs
 if not self.armed then
  self.armed=true
  if GUN[s.rider] then jobs:armed(ctx,o,s.rider) end
  jobs:flag(o,3697,ENEMIES)
 end
 self:heat(ctx,s.wish)
end
-- Only while cops are what they asked for: three stars with the first one, and never less than two before the last.
function W:heat(ctx,v)
 if v.foe~="cops" or v.got<1 or v.got>=v.need then return end
 local p=self.G.player()
 if p==0 then return end
 local have=r32(p+self.G.P.NOTORIETY+4*24)
 if have>5 then have=0 end
 local want=v.heated and W.stars.least or W.stars.first
 v.heated=true
 if have<want then self.F.set_notoriety(ctx,p,4,want) end
end
-- After M:ride: that has worked out who sits where.
function W:tick(ctx,p,s,w,at,dt)
 w.wishes,w.wishNear,w.wishFar,w.wishBack=self.places,false,false,false
 if s.phase~="driving" or s.job then return self:clean() end
 local m=self.field.world.minute and self.field.world:minute()
 w.hour=m and m//60%24 or nil
 local v=s.wish
 if not s.wished or v then w.tally=self:count() end
 if not s.wished then w.turf=self:turf(at) end
 if not v or v.stage=="ask" then return self:clean() end
 local place=v.place
 if v.stage=="go" then w.wishNear=flat(at,place.at)<W.near and math.abs(at[2]-place.at[2])<W.high end
 local o=self.field.crew:object(s.owned)
 if not o then return end
 if v.loose then
  -- Nobody counts the seconds outside. Leaving somebody behind is another matter.
  self.field.apart=0
  w.wishFar=flat(at,{self.G.vec(o+20)})>(v.need and W.fightFar or W.far)
 end
 if v.stage=="inside" then self:visit(ctx,p,s,w,o,at,dt)
 elseif v.stage=="act" and v.need then self:fight(ctx,s,o) end
end
function W:goal(s)
 local v=s.wish
 if not v or not v.place or v.stage=="ask" or v.need and v.got>=v.need then return end
 if v.place.nav:sub(1,1)=="@" then self.field.bare=v.place.at end
 return v.place.nav
end
function W:clean()
 self.scene=nil
 if self.armed then
  self.armed=nil
  local jobs=self.field.jobs
  jobs:unflag();jobs.gun,jobs.stood=nil,nil
 end
end
function W:drop() self.scene,self.armed,self.places=nil,nil,nil end
return W
