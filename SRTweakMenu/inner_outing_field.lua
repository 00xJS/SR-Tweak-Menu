-- What inner_outing.lua needs from the city: the two who come along, everybody in one car, the walk up to a house and what
-- the black screen hides, a spot to stand and drink at, an ambush, the news van, and Johnny at the wheel once.
-- It borrows what crew work and the favors have proven: inner_task_field.lua (rivals), inner_job_field.lua (seats, the van).
-- Whatever cannot be used after a crash (inner_guard) is done without: then nobody walks, and it still goes on.
local O=require("inner_outing")
local Crew=require("inner_crew")
local Trip=require("inner_trip")
-- made: how many Vice Kings wait at the last house. mph: how Johnny drives in a neighborhood with lawns.
local W={near=20,high=10,home=26,still=1.5,full=16,made=9,ring={24,30,36},door={7,22},mph=42}
W.__index=W
local r32=function(a) return wml.read_u32(a) end
local HEALTH,LEADER=1912,4128
local function flat(a,b) return math.sqrt((a[1]-b[1])^2+(a[3]-b[3])^2) end
local function living(o) return o~=nil and wml.read_f32(o+HEALTH)>0 end
function W.new(tasks) return setmetatable({tasks=tasks,field=tasks.field,G=tasks.G,F=tasks.F,log=tasks.log},W) end
function W:one(name)
 for _,a in ipairs(self.field.crew.list) do
  if a.name==name and a.phase~="leaving" and a.kind~="vendor" then return a,a.handle and self.field.crew:object(a.id) or nil end
 end
end
-- Both of them: whoever stands at the church comes along from there, whoever does not is called in, in one dark moment.
function W:gather(ctx,p,t,c,dt,free)
 local field,u=self.field,self.now
 u.said=(u.said or 0)+dt
 local waits,who=0,nil
 for i,name in ipairs(t.crew) do
  if not (t.gone and t.gone[name]) then
   local a,o=self:one(name)
   if a and a.phase=="placed" and a.kind=="guest" then
    -- What was just said is heard first.
    if free and u.said>2 and o then
     field.body.who=name
     field.body:halt(ctx,o)
     local h=field.hall.V:get(a.id)
     if h then h.o=o;field.hall.V:ready(ctx,h) end
     field.hall:take(a.id)
     if t.duo then a.group=t end
     a.kind,a.free="call",true
     a.phase,a.time,a.sent,a.hold="joining",0,nil,W.full
    end
   elseif not a then
    if u.had and u.had[name] then c.lost=true
    elseif free and u.said>2 and (u.tries or 0)<6 and field.crew:absent(name) and #field.crew.list<4 then
     local id=field.crew:want(name,"call",nil,field:look(name))
     a=id and field.crew:get(id)
     if a then u.tries=(u.tries or 0)+1;a.due,a.group,a.free=3,t,true end
    end
   end
   if a and a.phase=="with" then u.had=u.had or {};u.had[name]=true
   elseif not a or a.phase=="wanted" or a.phase=="coming" then waits,who=waits+1,name end
  end
 end
 c.coming=waits==2 and 2 or waits==1 and who or nil
end
-- How far the player is from the one who is farthest away. Somebody the city has put away is where they were last seen.
function W:gap(p,t,at)
 local u,most=self.now,0
 u.seen=u.seen or {}
 local handle=r32(p+self.G.P.VEHICLE)
 for _,name in ipairs(t.crew) do
  if not (t.gone and t.gone[name]) and not (u.left and name=="Lin") then
   local _,o=self:one(name)
   if o then u.seen[name]=handle~=0 and r32(o+self.G.P.VEHICLE)==handle and {at[1],at[2],at[3]} or {self.G.vec(o+20)} end
   if u.seen[name] then most=math.max(most,flat(at,u.seen[name])) end
  end
 end
 return most
end
-- Who sits where. short: somebody stands next to a car that has no room left.
function W:seats(p,t,c,at,dt)
 local u=self.now
 local handle=r32(p+self.G.P.VEHICLE)
 local car=self.G.vehicle_object(p)
 local all,left=car~=nil,false
 for _,name in ipairs(t.crew) do
  if not (t.gone and t.gone[name]) then
   local a,o=self:one(name)
   if not a or not o or r32(o+self.G.P.VEHICLE)~=handle then
    all=false
    if a and o and a.phase=="with" and car and self.field.body:onFoot(o) and flat(at,{self.G.vec(o+20)})<18 then left=true end
   end
  end
 end
 u.short=left and (u.short or 0)+dt or 0
 c.all,c.short=all or nil,u.short>9 or nil
 if all then u.car=handle end
end
-- A wall to walk up to, some way from the curb: that is where the house is. Not across a drop.
function W:doorway(ctx,at)
 local E,best,d=self.field.body,nil,nil
 for i=0,15 do
  local x,z=math.sin(i*math.pi/8),math.cos(i*math.pi/8)
  local hx,_,hz=E:hit(ctx,at[1]+x*3,at[2]+1.2,at[3]+z*3,at[1]+x*W.door[2],at[2]+1.2,at[3]+z*W.door[2])
  if hx then
   local e=flat(at,{hx,0,hz})
   if e>W.door[1] and (not d or e<d) then
    local q={at[1]+x*(e-1.6),at[2],at[3]+z*(e-1.6)}
    local y=E:floor(ctx,q[1],q[2],q[3])
    if y and math.abs(y-at[2])<1.3 then q[2]=y;best,d=q,e end
   end
  end
 end
 if best then return best end
 for i=0,7 do
  local x,z=at[1]+math.sin(i*math.pi/4)*8,at[3]+math.cos(i*math.pi/4)*8
  local y=E:floor(ctx,x,at[2],z)
  if y and math.abs(y-at[2])<1.3 then return {x,y,z} end
 end
end
-- Out of the party for a moment, and still ours. They get out by themselves.
function W:loose(ctx,p,t)
 for _,name in ipairs(t.crew) do
  local a,o=self:one(name)
  if a and o and not (t.gone and t.gone[name]) then
   a.phase,a.time="away",0
   Crew.part(self.field.crew,ctx,p,o)
   if not self.field.body:onFoot(o) then Trip.exit(self.field.crew,ctx,o) end
  end
 end
end
function W:rejoin(t,but)
 for _,name in ipairs(t.crew) do
  local a=self:one(name)
  if a and a.phase=="away" and name~=but then a.phase,a.time,a.sent,a.hold,a.free="joining",0,nil,25,true end
 end
end
-- One traffic check during the fade. A swept segment includes cars that will
-- pass behind us before the picture comes back. Never move traffic or change flags.
function W.clearRear(traffic,x,z)
 for _,v in ipairs(traffic) do
  local dx,dz=v.x-x,v.z-z
  local speed=v.vx*v.vx+v.vz*v.vz
  local time=math.max(0,math.min(3,-(dx*v.vx+dz*v.vz)/math.max(.001,speed)))
  if (dx+time*v.vx)^2+(dz+time*v.vz)^2<5.5^2 then return false end
 end
 return true
end
function W:rear(ctx,t)
 local G,E=self.G,self.field.body
 local h=self.now.car
 local car=h and self.field.jobs:object(h)
 local p=G.player()
 if not car or not G.vehicle_alive or not G.vehicle_alive(car,h) or r32(car+72)~=5 or p==0 or not living(p) or not E:onFoot(p) then return false end
 local actors={p}
 for _,name in ipairs(t.crew) do
  local a,o=self:one(name)
  if not a or a.phase~="away" or not living(o) or not E:onFoot(o) then return false end
  actors[#actors+1]=o
 end
 local x,y,z=G.vec(car+20)
 local fx,fz=wml.read_f32(car+56),wml.read_f32(car+64)
 if not (math.abs(fx*fx+fz*fz-1)<.1) or flat({G.vec(p+20)},{x,y,z})>35 then return false end
 local u,b=x-4.2*fx,z-4.2*fz
 local scan=require("inner_pilot").new(G)
 scan:scan(ctx,car,u,b,y)
 -- Passengers and the Playa may be on the curb. Only other traffic blocks this test.
 local traffic={}
 for _,v in ipairs(scan.others) do if v.car then traffic[#traffic+1]=v end end
 if not W.clearRear(traffic,u,b) then return false end
 local spots={}
 for i=1,#actors do
  local side=({0,-1.35,1.35})[i]
  local a,c=u+side*fz,b-side*fx
  local floor=E:floor(ctx,a,y,c)
  if not floor or math.abs(floor-y)>1.1 or E:hit(ctx,u,y+.8,b,a+.05,floor+.8,c)
   or E:hit(ctx,a,floor+.15,c,a,floor+2,c) then return false end
  spots[i]={a,floor,c,math.atan(fx,fz)}
 end
 for i,o in ipairs(actors) do
  if i>1 then E:halt(ctx,o) end
  if not E:put(ctx,o,table.unpack(spots[i])) then return false end
 end
 return true
end
-- In the dark: everybody back in the car they came in, or right next to it.
function W:board(ctx,t,swap)
 local J,u=self.field.jobs,self.now
 local car=u.car and J:object(u.car)
 local q=self.G.player()
 if not car or q==0 or wml.read_f32(q+HEALTH)<=0 then return end
 local order={q}
 for _,name in ipairs(t.crew) do
  local _,o=self:one(name)
  if living(o) then order[#order+1]=o end
 end
 if swap then order[1],order[2]=order[2],order[1] end
 local ok=true
 for i,o in ipairs(order) do
  -- Free the seat first: whoever is still inside keeps it otherwise.
  ok=J:seat(ctx,o,car,i-1) and ok
 end
 return ok
end
-- Walking up to it, black, and back in the car. minutes: how much later it is then.
function W:visit(ctx,p,s,t,c,at,dt,free)
 local field,u,stop=self.field,self.now,t.stops[t.n]
 local v=u.scene
 if not v then v={step="out",time=0};u.scene=v end
 if not free and v.step~="dark" then return end
 v.time=v.time+dt
 local foot=r32(p+self.G.P.VEHICLE)==0
 c.exitCar=t.kind=="houses" and not foot and v.step~="dark" or nil
 local function step(n) v.step,v.time=n,0 end
 if v.step=="out" then
  local porch=stop.at and stop.at.door
  if porch then
   local d=flat(stop.at,porch)
   for _,offset in ipairs({1.9,3.5,5}) do
    local x,z=porch[1]+(stop.at[1]-porch[1])*offset/d,porch[3]+(stop.at[3]-porch[3])*offset/d
    local y=field.body:floor(ctx,x,porch[2],z)
    if y and math.abs(y-porch[2])<1.25 then v.door={x,y,z};break end
   end
  else v.door=self:doorway(ctx,at) end
  self:loose(ctx,p,t)
  step("leave")
 elseif v.step=="leave" then
  if v.time<.8 then return end
  local waits=false
  v.sent=v.sent or {}
  for i,name in ipairs(t.crew) do
   local a,o=self:one(name)
   if a and o and not v.sent[name] then
    if field.body:onFoot(o) then
     v.sent[name]=true
     if v.door then
      field.body.who=name
      if Crew.women[name] then field.body:stroll(ctx,o) end
      field.body:walk(ctx,o,v.door[1]+(i==1 and -.7 or .7),v.door[2],v.door[3]+(i==1 and -.5 or .5),1)
     end
    else waits=true end
   end
  end
  if not waits or v.time>6 then step("walk") end
 elseif v.step=="walk" then
  c.walking=true
  local close
  for _,name in ipairs(t.crew) do
   local _,o=self:one(name)
   if o and v.door and flat({self.G.vec(o+20)},v.door)<2.6 then close=true end
  end
  -- The player goes along. Whoever stays in the car is waited for a good while.
  if foot and v.time>3.5 and (close or v.time>10) or not foot and t.kind~="houses" and v.time>25 then
   local minutes=stop.minutes and math.random(stop.minutes[1],stop.minutes[2])
   local m=minutes and field.world.minute and field.world:minute()
   local code
   if m then m=(m+minutes)%1440;code=string.format("set_time_of_day(%d,%d)",m//60,m%60) end
   local last=t.n==#t.stops
   local swap=t.johnny and t.n==#t.stops-1
   v.dark=field.screen:start(ctx,{out=.7,hold=1.8,back=.9,code=code,run=function(k)
    if s.task~=t or t.busted or u.scene~=v then return end
    v.cut=true
    local behind=t.kind=="houses" and not swap and not (t.twist=="ambush" and last) and field.guard:run("rear",function() return self:rear(k,t) end)
    local sat=not behind and self:board(k,t,swap)
    if swap and sat then u.driver="Gat" end
    self:rejoin(t,u.driver)
    if t.twist=="ambush" and last then self:ambush(k,self.G.player()) end
   end})
   step("dark")
  end
 elseif v.step=="dark" then
  if not v.dark and not v.cut and v.time>2 then v.cut=true;self:rejoin(t) if t.twist=="ambush" and t.n==#t.stops then self:ambush(ctx,p) end end
  if v.time>(v.dark and 1 or 3) and not field.screen.on then
   if not v.cut then self:rejoin(t);v.cut=true end
   c.back=true
   u.scene=nil
  end
 end
end
-- Vice Kings in a ring around the car, on ground that can be walked on and with nothing in between.
function W:ambush(ctx,p)
 if p==0 then return end
 local tasks=self.tasks
 local at={self.G.vec(p+20)}
 tasks.crowd={}
 local spots={}
 for i=0,15 do
  local d=W.ring[1+i%#W.ring]
  spots[#spots+1]={at[1]+math.sin(i*math.pi/8)*d,at[2],at[3]+math.cos(i*math.pi/8)*d}
 end
 for i=#spots,2,-1 do local j=math.random(i);spots[i],spots[j]=spots[j],spots[i] end
 local n=tasks:post(ctx,p,1,spots,W.made,at)
 self.log("[IC] ambush: "..n.." Vice Kings")
 -- Two of their stars, and never more than three while it lasts.
 tasks.hot=true
 local now=r32(p+self.G.P.NOTORIETY+24)
 if now>5 or now<2 then self.F.set_notoriety(ctx,p,1,2) end
end
function W:calm(ctx,p)
 local now=r32(p+self.G.P.NOTORIETY+24)
 if now<=5 and now>3 then self.F.set_notoriety(ctx,p,1,3) end
end
-- All three on a patch of open ground next to the car, looking at each other. A bottle, a smoke.
function W:spot(ctx,p,t,c,at,dt,free)
 local E,u=self.field.body,self.now
 u.scene=u.scene or {time=0}
 local v=u.scene
 c.here=nil
 if not free then return end
 local foot=E:onFoot(p)
 local ready=0
 -- Keep native followers. No dismissal, second boarding order or forced arrival.
 for i,name in ipairs(t.crew) do
  local a,o=self:one(name)
  if not a or not living(o) then c.lost=true;return end
  E.who=name
  local m=v[name] or {}
  v[name]=m
  local pos={self.G.vec(o+20)}
  local close=foot and E:onFoot(o) and flat(pos,at)<5 and math.abs(at[2]-pos[2])<1.8
  if not close or m.anchor and flat(at,m.anchor)>1.45 then
   if m.pose then E:free(ctx,o) end
   m.pose,m.anchor,m.still,m.round=nil,nil,nil,nil
   if foot and not E:onFoot(o) and not m.sent then Trip.exit(self.field.crew,ctx,o);m.sent=true end
  elseif not E:walking(o) then
   m.anchor=m.anchor or {at[1],at[2],at[3]}
   m.still=(m.still or 0)+dt
   if m.still>.6 then ready=ready+1 end
   if m.still<1.2 and flat(pos,at)>.65 then E:turn(ctx,o,at[1],at[3],dt) end
  else
   if m.pose then E:free(ctx,o) end
   m.pose,m.still,m.round=nil,nil,nil
  end
 end
 if ready~=#t.crew or #t.crew<2 then return end
 c.here=true
 v.time=v.time+dt
 local round=math.floor(v.time/12)
 for i,name in ipairs(t.crew) do
  local m=v[name]
  local _,o=self:one(name)
  local drink=(name=="Gat")== (round%2==0)
  if m.round~=round then
   if m.pose then E:free(ctx,o) end
   m.round,m.next=round,v.time+2+i
   m.pose=E:hold(ctx,o,drink and "forty drinking" or "blunt smoking")
  elseif m.pose then
   E:keep(ctx,o,m.pose)
   if v.time>=m.next then E:act(ctx,o,drink and "drink action" or "smoke action");m.next=v.time+12 end
  end
 end
end
function W:rise(ctx,t)
 local u=self.now
 if u.up then return end
 u.up,u.scene=true,nil
 for _,name in ipairs(t.crew) do
  local _,o=self:one(name)
  if o then self.field.body:free(ctx,o) end
 end
 self:rejoin(t)
end
-- Johnny drives to the next one. The player sits next to him. Whoever gets out ends that.
function W:drive(ctx,p,t,c,at,dt)
 local u,field=self.now,self.field
 local car=u.car and field.jobs:object(u.car)
 local _,o=self:one("Gat")
 self.wheel=self.wheel or require("inner_wheel").new(self.G,field.guard)
 local to=t.stops[t.n].at
 local sits=car and o and r32(p+self.G.P.VEHICLE)==u.car and r32(o+self.G.P.VEHICLE)==u.car
 local d=flat(at,to)
 if not sits or t.stage~="drive" or d<W.near or (u.stuck or 0)>14 or (u.gone or 0)>4 then
  if car then self.wheel:free(car);self.wheel:idle(ctx,car) end
  -- He gets out, and the player can have the wheel back.
  u.driver,c.riding=nil,nil
  if t.stage=="drive" and d>=W.near then self:rejoin(t) end
  return
 end
 c.riding=true
 if not u.still or flat(at,u.still)>4 then u.still,u.stuck=at,0 else u.stuck=(u.stuck or 0)+dt end
 if not u.under or u.stuck>7 and not u.again then
  u.again=u.under
  u.gone=(u.gone or 0)+1
  u.under=self.wheel:go(ctx,car,{to},true)
  if u.under then self.wheel:limit(car,W.mph) else u.gone=9 end
 end
end
-- Lin gets out where she is. The rest of the evening goes on without her.
function W:drop(ctx,p,t,c,car,speed)
 local u=self.now
 if u.left then c.dropped=true;return end
 local a,o=self:one("Lin")
 if not a or not o then c.dropped=true;return end
 if not car or speed<W.still then
  u.left=true
  a.rimFade,a.farewell=true,true
  self.field.api.farewell(a.id)
  self.field.crew:release(a.id)
 end
end
function W:tick(ctx,p,s,w,c,at,dt,free)
 local t=s.task
 local G,field=self.G,self.field
 if not self.now or self.now.t~=t then self.now={t=t} end
 local u=self.now
 local car=G.vehicle_object(p)
 local speed=car and w.speed or 0
 c.down=w.down or nil
 if t.busted then return end
 if t.stage=="gather" then self:gather(ctx,p,t,c,dt,free)
 elseif not c.down and t.stage~="visit" and t.stage~="spot" and not (t.stage=="drop" and u.left) then
  for _,name in ipairs(t.crew) do
   if not (t.gone and t.gone[name]) then local a,o=self:one(name);if not a or not living(o) then c.lost=true end end
  end
 end
 self:seats(p,t,c,at,dt)
 if t.stage~="gather" then c.gap=self:gap(p,t,at) end
 if t.twist=="ambush" and (t.stage=="ambush" or t.stage=="home") then self:calm(ctx,p) end
 local stop=t.stops[t.n]
 if t.stage=="drive" then
  if u.driver then self:drive(ctx,p,t,c,at,dt) end
  if stop.fight then
   if free then
    self.tasks:stand(ctx,p,at,stop.at,dt,function() return self.tasks:post(ctx,p,t.foe,self.tasks.around(stop.at,2.5,1.6),math.random(5,7),stop.at) end)
    c.near=self.tasks.crowd~=nil and flat(at,stop.at)<self.tasks.near
    self.tasks:fight(ctx,p,s,c,at,dt,c.near)
    if (self.tasks.empty or 0)>=6 then c.near,c.left=true,0 end
   end
  else
   local arrived=flat(at,stop.at)<(stop.at.door and 8 or W.near) and math.abs(at[2]-stop.at[2])<W.high
   c.near=arrived and (not car or speed<W.still) and (c.all or c.riding~=nil or u.arrived) and not w.cops and not w.gang or nil
  end
  if t.press then
   field.jobs:van(ctx,p,{job={press=t.press}},c,at,dt,r32(p+G.P.VEHICLE)~=0 and r32(p+G.P.VEHICLE) or nil)
  end
 elseif t.press and field.jobs.news then field.jobs:scrap() end
 if t.stage=="visit" then self:visit(ctx,p,s,t,c,at,dt,free)
 elseif t.stage=="spot" then self:spot(ctx,p,t,c,at,dt,free)
 elseif t.stage=="rise" then self:rise(ctx,t)
 elseif t.stage=="fight" or t.stage=="ambush" then
  self.tasks:fight(ctx,p,s,c,at,dt,true)
  c.far=flat(at,stop.at)>O.limit.far
 elseif t.stage=="drop" then
  if t.leave then self:drop(ctx,p,t,c,car,speed)
  else c.near=flat(at,O.rim.at)<W.near+4 and speed<W.still or nil end
 elseif t.stage=="home" then
  local front=field.routes and field.routes.Gat
  c.home=front and flat(at,front.at)<W.home and (not car or speed<W.still) or nil
 end
end
-- Where the map leads.
function W:goal(t)
 local v
 if t.stage=="drive" then v=t.stops[t.n]
 elseif t.stage=="drop" and not t.leave then v=O.rim
 elseif t.stage=="home" then local r=self.field.routes and self.field.routes.Gat;v=r and {nav=r.name,at=r.at} end
 if not v then return end
 self.field.bare={v.at[1],v.at[2],v.at[3]}
 return v.nav or "@outing."..t.kind.."."..t.n
end
-- Over, one way or another: everybody gets out and goes their own way, at the church or wherever it ended.
function W:over(ctx,t)
 local crew=self.field.crew
 for _,name in ipairs(t.crew) do
  local a,o=self:one(name)
  if a then
   if a.phase=="away" then a.phase,a.time="placed",0;if o and ctx then self.field.body:free(ctx,o) end end
   if a.handle then a.farewell,a.departure=true,t
    if t.cancelled then a.rimFade=true end
    if self.now and self.now.scene and t.stage=="spot" and o and ctx then self.field.body:free(ctx,o) end
   end
   crew:release(a.id)
  end
 end
 if self.now and self.now.driver and self.wheel then
  local car=self.field.jobs:object(self.now.car)
  if car and ctx then self.wheel:free(car);self.wheel:idle(ctx,car) end
 end
 if self.field.jobs.news then self.field.jobs:scrap() end
 self.now=nil
end
return W
