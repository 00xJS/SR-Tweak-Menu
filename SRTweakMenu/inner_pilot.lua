-- The car stays on its road by itself while the player answers somebody (2.6.181), the way a car somebody else drives knows
-- where it goes. Nothing on the screen. The moment the player steers, it is theirs again (cruise.lua).
--
-- What it goes by is the game's own: its streets are lanes, curves with knots. 0x82514AF0 finds the ones near a spot
-- (the game's route finder asks it first), 0x825947F8 gives the point at a place along one, and the route on the map is a
-- ring of them (0x83005148 the first, +0 the next, +12 the lane). Lane: +12 u16 knots, +54 / +56 u16 how many it
-- leads to / comes from, +64 / +68 lists of those. Which of the two lists is which does not matter here: a lane that
-- goes on from this one has an end where this one ends.
-- The game does not say which way its steering turns a car (0x825872E0 turns the sign round), so the player shows it: while they
-- drive, p:learn compares their steering with how the car turns. Until that is known it keeps its hands off.
local P={near=25,far=9,gap=12,ahead=110,grip=4.5,brake=3.2,wide=2.4,behind=8,offset=3.6}
P.__index=P
local FIND,POINT,ROUTE=0x82514AF0,0x825947F8,0x83005148
local u16,u32,f32,wu32,wf32=wml.read_u16,wml.read_u32,wml.read_f32,wml.write_u32,wml.write_f32
local max,min,abs,sqrt=math.max,math.min,math.abs,math.sqrt
local function hyp(x,z) return sqrt(x*x+z*z) end
local function wrap(a) return (a+math.pi)%(2*math.pi)-math.pi end
function P.new(G) return setmetatable({G=G,others={},shapes={},rs=0,ss=0,rr=0},P) end
function P:reset() self.path,self.last,self.offset,self.yaw,self.shapes,self.others,self.scanned=nil,nil,nil,nil,{},{},nil end
local function pose(G,v)
 local body=u32(v+244)
 if not G.pointer_ok(body) then return end
 local m=u32(body+88)
 if not G.pointer_ok(m) then return end
 local fx,fz=f32(v+56),f32(v+64)
 return f32(v+20),f32(v+28),math.atan(fx,fz),f32(m+208)*fx+f32(m+216)*fz,f32(v+24)
end
-- The player's steering against how the car turned: which way, and how much.
function P:learn(dt,v,steer)
 local x,_,yaw,speed=pose(self.G,v)
 if not x then return end
 local was=self.yaw
 self.yaw=yaw
 if not was or dt<=0 or speed<5 or abs(steer)<.08 then return end
 local rate=wrap(yaw-was)/dt
 if abs(rate)>4 then return end
 local keep=1-dt*.05
 self.rs,self.ss,self.rr=self.rs*keep+rate*steer*dt,self.ss*keep+steer*steer*dt,self.rr*keep+rate*rate*dt
 if self.ss>.08 and abs(self.rs)>.5*sqrt(self.ss*self.rr) then
  self.sign=self.rs>0 and 1 or -1
  self.gain=max(.4,min(2,abs(self.rs)/self.ss))
 end
end
-- ------------------------------------------------------------ the streets
-- A lane as a list of points, x and z.
function P:shape(ctx,lane)
 local t=self.shapes[lane]
 if t then return t end
 local n=u16(lane+12)
 if n<2 or n>400 then return end
 local out=self.G.buffer(ctx,0)
 t={}
 local parts=n>60 and 1 or 3
 for i=0,(n-1)*parts do
  self.G.call(ctx,POINT,{lane,0,out},i/parts)
  local x,y,z=f32(out),f32(out+4),f32(out+8)
  if x~=x or z~=z or abs(x)>10000 or abs(z)>10000 then return end
  t[#t+1]={x,z,y}
 end
 self.shapes[lane]=t
 return t
end
local function nearest(t,x,z)
 local best,at,where
 for i=1,#t-1 do
  local a,b=t[i],t[i+1]
  local dx,dz=b[1]-a[1],b[2]-a[2]
  local l=dx*dx+dz*dz
  local k=l>0 and max(0,min(1,((x-a[1])*dx+(z-a[2])*dz)/l)) or 0
  local d=hyp(x-a[1]-dx*k,z-a[2]-dz*k)
  if not best or d<best then best,at,where=d,i,k end
 end
 return best,at,where
end
local function route(G)
 local first=u32(ROUTE)
 if not G.pointer_ok(first) then return end
 local set,list,node={},{},first
 for _=1,400 do
  local lane=u32(node+12)
  if G.pointer_ok(lane) then set[lane]=true;list[#list+1]=lane end
  node=u32(node)
  if node==first or not G.pointer_ok(node) then break end
 end
 return {set=set,list=list}
end
-- The lane the car is in, and the way it goes along it.
function P:find(ctx,x,z,yaw,y,way)
 local G=self.G
 local at=G.floats(ctx,{x,y,z})
 local q=G.buffer(ctx,0)
 local out=q+0x40
 wu32(q,at);wf32(q+4,P.near)
 for i,v in ipairs({1024,4,16,0,out}) do wu32(q+4+i*4,v) end
 G.call(ctx,FIND,{q})
 local n=min(16,u32(q+20))
 local lanes={}
 for i=0,n-1 do lanes[#lanes+1]=u32(out+i*4) end
 local fx,fz=math.sin(yaw),math.cos(yaw)
 local best,found
 for _,lane in ipairs(lanes) do
  local t=G.pointer_ok(lane) and self:shape(ctx,lane)
  if t then
   local d,i,k=nearest(t,x,z)
   local a,b=t[i],t[i+1]
   -- Another level of the street, under a bridge or on it, is not this one.
   if d and d<P.far and abs(a[3]+(b[3]-a[3])*k-y)<6 then
    local l=max(.001,hyp(b[1]-a[1],b[2]-a[2]))
    local dot=((b[1]-a[1])*fx+(b[2]-a[2])*fz)/l
    local score=d+(dot<0 and 2.5 or 0)-(way and way.set[lane] and 3 or 0)
    if abs(dot)>.75 and (not best or score<best) then best,found=score,{lane=lane,back=dot<0,i=i} end
   end
  end
 end
 return found
end
local function add(path,t,back,from)
 local first,last,step=from or 1,#t,1
 if back then first,last,step=from or #t,1,-1 end
 for i=first,last,step do
  local p,q=t[i],path[#path]
  local d=q and hyp(p[1]-q[1],p[2]-q[2]) or 0
  if not q or d>.2 then path[#path+1]={p[1],p[2],(q and q[3] or 0)+d} end
 end
end
-- What comes after the last lane of the path: the route's, or the straightest.
function P:follow(ctx,way)
 local path,last=self.path,self.last
 local e,f=path[#path],path[max(1,#path-1)]
 if e==f then return end
 local hx,hz=e[1]-f[1],e[2]-f[2]
 local h=hyp(hx,hz);hx,hz=hx/h,hz/h
 local seen,list={[last]=true},{}
 for _,v in ipairs({{54,64},{56,68}}) do
  local at=u32(last+v[2])
  if self.G.pointer_ok(at) then for i=0,min(12,u16(last+v[1]))-1 do list[#list+1]=u32(at+i*4) end end
 end
 if way then for i,lane in ipairs(way.list) do if lane==last then list[#list+1]=way.list[i-1];list[#list+1]=way.list[i+1] end end end
 local best,pick
 for _,lane in ipairs(list) do
  if not seen[lane] and self.G.pointer_ok(lane) then
   seen[lane]=true
   local t=self:shape(ctx,lane)
   if t then
    local a,b=t[1],t[#t]
    local da,db=hyp(a[1]-e[1],a[2]-e[2]),hyp(b[1]-e[1],b[2]-e[2])
    local back=db<da
    if min(da,db)<P.gap then
     local to=back and t[1] or t[#t]
     local gone=0
     for i=2,#t do
      local p,q=t[back and #t-i+2 or i-1],t[back and #t-i+1 or i]
      gone=gone+hyp(q[1]-p[1],q[2]-p[2])
      if gone>=15 then to=q break end
     end
     local d=hyp(to[1]-e[1],to[2]-e[2])
     local dot=d>.5 and ((to[1]-e[1])*hx+(to[2]-e[2])*hz)/d or -1
     local on=way and way.set[lane] and way.set[last]
     local score=dot+(on and 4 or 0)-(back and .15 or 0)
     if dot>-.2 and (not best or score>best) then best,pick=score,{lane=lane,shape=t,back=back} end
    end
   end
  end
 end
 if not pick then return end
 add(path,pick.shape,pick.back)
 self.last=pick.lane
 return true
end
-- ------------------------------------------------------------ the driving
local function along(path,s)
 for i=2,#path do
  if path[i][3]>=s then
   local a,b=path[i-1],path[i]
   local l=max(.001,b[3]-a[3])
   local k=max(0,(s-a[3])/l)
   return a[1]+(b[1]-a[1])*k,a[2]+(b[2]-a[2])*k,(b[1]-a[1])/l,(b[2]-a[2])/l
  end
 end
 local a,b=path[#path-1],path[#path]
 local l=max(.001,b[3]-a[3])
 return b[1],b[2],(b[1]-a[1])/l,(b[2]-a[2])/l
end
local function place(path,x,z)
 local d,i,k=nearest(path,x,z)
 local a,b=path[i],path[i+1]
 local l=max(.001,b[3]-a[3])
 local dx,dz=(b[1]-a[1])/l,(b[2]-a[2])/l
 return a[3]+l*k,(x-a[1])*dz-(z-a[2])*dx,dx,dz,d
end
-- opts: speed the player had, route the way on the map counts. Gives steer (-1..1) and the speed that is right here, or nil
-- when there is no street to go by.
function P:tick(ctx,v,dt,opts)
 if not self.sign then return end
 local x,z,yaw,speed,y=pose(self.G,v)
 if not x then return end
 local way=opts.route and route(self.G) or nil
 local s,side,dx,dz
 if self.path then
  s,side,dx,dz=place(self.path,x,z)
  if abs(side-self.offset)>6 or dx*math.sin(yaw)+dz*math.cos(yaw)<.3 then self.path=nil end
 end
 if not self.path then
  if self.retry and self.retry>0 then self.retry=self.retry-dt return end
  local f=self:find(ctx,x,z,yaw,y,way)
  if not f then self.retry=1 return end
  self.retry=nil
  self.path,self.last={},f.lane
  add(self.path,self.shapes[f.lane],f.back,f.back and f.i+1 or f.i)
  if #self.path<2 and not self:follow(ctx,way) or #self.path<2 then self.path=nil;self.retry=1 return end
  s,side,dx,dz=place(self.path,x,z)
  self.offset=max(-P.offset,min(P.offset,side))
 end
 local path=self.path
 for _=1,4 do if path[#path][3]-s>=P.ahead or not self:follow(ctx,way) then break end end
 -- What lies behind is dropped.
 while #path>4 and path[3][3]<s-20 do table.remove(path,1) end
 local left=path[#path][3]-s
 if left<4 then self.path=nil return end
 local function point(d)
  local px,pz,tx,tz=along(path,s+d)
  return px+tz*self.offset,pz-tx*self.offset,tx,tz
 end
 local look=max(6,min(22,speed*.7))
 local tx,tz=point(look)
 local d=max(1,hyp(tx-x,tz-z))
 local turn=wrap(math.atan(tx-x,tz-z)-yaw)
 local want=2*max(speed,2)*math.sin(turn)/d
 local steer=max(-1,min(1,want/(self.gain*max(.25,min(1,speed/7)))))*self.sign
 -- Slower for a bend, for the end of what is known, and for whoever is in the way.
 local limit=99
 for a=0,min(left-6,80),4 do
  local x1,z1=along(path,max(0,s+a-6));local x2,z2=along(path,s+a);local x3,z3=along(path,s+a+6)
  if hyp(x2-x1,z2-z1)>1 and hyp(x3-x2,z3-z2)>1 then
   local bend=abs(wrap(math.atan(x3-x2,z3-z2)-math.atan(x2-x1,z2-z1)))
   if bend>.05 then limit=min(limit,sqrt(max(9,P.grip*6/bend)+2*P.brake*a)) end
  end
 end
 if left<P.ahead then limit=min(limit,sqrt(2*P.brake*max(0,left-8))) end
 self.scanned=(self.scanned or 0)-dt
 if self.scanned<=0 then self.scanned=.25;self:scan(ctx,v,x,z,y) end
 for _,o in ipairs(self.others) do
  if hyp(o.x-x,o.z-z)<75 then
   local at,off,ox,oz=place(path,o.x,o.z)
   local gap=at-s
   if gap>1 and abs(off-self.offset)<P.wide then
    limit=min(limit,max(0,o.vx*ox+o.vz*oz)+sqrt(2*P.brake*max(0,gap-P.behind)))
   end
  end
 end
 return {steer=steer,limit=limit}
end
-- car: the one the player drives, or nil. on: somebody waits for an answer, or the phone is out.
function P:hold(ctx,car,dt,on,cruising)
 local C=require("cruise")
 if C.hands then C.hands=C.hands>dt and C.hands-dt or nil end
 local engine=car and self.G.engine_object(car) or nil
 C.mine=engine
 if not engine then C.auto,self.speed,self.rest=nil,nil,nil;if self.path or self.yaw then self:reset() end return end
 if self.cruising and not cruising then self.rest,self.speed=nil,nil end
 self.cruising=cruising
 -- Whoever answered needs a moment to take over.
 self.rest=on and 1.5 or self.rest and self.rest>dt and self.rest-dt or nil
 local _,_,_,speed=pose(self.G,car)
 if not self.rest or not speed or not C.auto and speed<C.least then
  if self.speed then self:reset() end
  C.auto,self.speed=nil,nil
  self:learn(dt,car,C.steer or 0)
  return
 end
 -- The speed the player had: the one cruise control was set to, or the one they drove.
 self.speed=self.speed or max(5,min(45,C.active and C.speed or speed))
 if C.handbrake then C.hands=C.rest end
 if C.hands then self.path=nil;C.auto=nil;self:learn(dt,car,C.steer or 0);return end
 if not self.sign then self:learn(dt,car,C.steer or 0) end
 if cruising then self.speed=max(5,min(45,C.speed)) end
 local o=self:tick(ctx,car,dt,{speed=self.speed,route=true})
 -- Where there is no street to go by, or the wheel is not known yet, it keeps the speed and the player steers.
 o=o or {limit=99}
 C.auto={engine=engine,cruising=cruising,steer=o.steer,limit=o.limit,speed=self.speed,at=C.clock and C.clock()}
end
-- Cars and people around, from the game's own list of what there is.
function P:scan(_,mine,x,z,y)
 local G,out=self.G,{}
 for i=0,4095 do
  local o=u32(0x830866D4+i*16)
  if o~=0 and o~=mine and G.pointer_ok(o) then
   local kind=u32(o+72)
   if kind==5 or kind==1 then
    local ox,oz=f32(o+20),f32(o+28)
    if abs(ox-x)<75 and abs(oz-z)<75 and abs(f32(o+24)-y)<5 then
     local e={x=ox,z=oz,vx=0,vz=0,car=kind==5}
     if kind==5 then
      local body=u32(o+244)
      local m=G.pointer_ok(body) and u32(body+88) or 0
      if G.pointer_ok(m) then e.vx,e.vz=f32(m+208),f32(m+216) end
     end
     out[#out+1]=e
    end
   end
  end
 end
 self.others=out
end
return P
