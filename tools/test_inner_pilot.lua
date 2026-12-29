-- The car stays on its road by itself while the player answers somebody (2.6.181): inner_pilot.lua against a small town of
-- lane curves and a car that only knows gas and steering.
package.path="SRTweakMenu/?.lua;"..package.path
local mem,fl={},{}
local function u(a) return mem[a] or 0 end
wml={read_u8=u,read_u16=u,read_u32=u,read_f32=function(a) return fl[a] or 0 end,write_u32=function(a,v) mem[a]=v end,write_f32=function(a,v) fl[a]=v end,log=function() end}
local lanes={}
local nextAt=0x40000000
-- A lane: a list of points. The game keeps knots and gives points between them.
local function lane(pts)
 local a=nextAt;nextAt=nextAt+0x1000
 mem[a]=a+0x100;mem[a+12]=#pts
 lanes[a]=pts
 return a
end
local function join(a,b)
 local n=mem[a+54] or 0
 if n==0 then mem[a+64]=a+0x800 end
 mem[a+0x800+n*4]=b;mem[a+54]=n+1
end
local queries=0
local G={pointer_ok=function(v) return v>=0x10000 and v<0xC0000000 end,P={},floats=function(_,t) local a=0x7000;for i,v in ipairs(t) do fl[a+i*4-4]=v end return a end,buffer=function(_,n) return 0x6000 end}
function G.call(_,fn,args,f)
 if fn==0x825947F8 then
  local pts,t=lanes[args[1]],f
  local i=math.max(0,math.min(#pts-2,math.floor(t)));local k=math.max(0,math.min(1,t-i))
  local p,q=pts[i+1],pts[i+2]
  for j=1,3 do fl[args[3]+j*4-4]=p[j]+(q[j]-p[j])*k end
  return 0
 elseif fn==0x82514AF0 then
  queries=queries+1
  local q=args[1]
  local at,r,max,out=mem[q],fl[q+4],mem[q+16],mem[q+24]
  local x,z=fl[at],fl[at+8]
  local n=0
  local keys={};for a in pairs(lanes) do keys[#keys+1]=a end;table.sort(keys)
  for _,a in ipairs(keys) do
   for _,p in ipairs(lanes[a]) do if n<max and (p[1]-x)^2+(p[3]-z)^2<r*r*9 then mem[out+n*4]=a;n=n+1;break end end
  end
  mem[q+20]=n
  return 0
 end
 error(string.format("%X",fn))
end
local function arc(cx,cz,r,from,to,n) local t={} for i=0,n do local a=from+(to-from)*i/n;t[#t+1]={cx+r*math.cos(a),0,cz+r*math.sin(a)} end return t end
local function line(x0,z0,x1,z1,n) local t={} for i=0,n do t[#t+1]={x0+(x1-x0)*i/n,0,z0+(z1-z0)*i/n} end return t end
package.loaded.game=G
local Pilot=require("inner_pilot")
-- North, a corner to the east, east. And a way straight on.
local north=lane(line(0,0,0,200,8))
local corner=lane(arc(20,200,20,math.pi,math.pi/2,4))
local east=lane(line(20,220,320,220,8))
local on=lane(line(0,200,0,500,8))
join(north,corner);join(corner,east);join(north,on)
local V=0x20000000
mem[V+244]=0x21000000;mem[0x21000000+88]=0x22000000
-- sign: which way the game's steering turns, seen from above. The pilot has to find that out.
local function car(x,z,yaw,v,sign)
 local c={x=x,z=z,yaw=yaw,v=v,sign=sign,steer=0,gas=0}
 function c:put()
  fl[V+20],fl[V+24],fl[V+28]=self.x,0,self.z
  fl[V+56],fl[V+60],fl[V+64]=math.sin(self.yaw),0,math.cos(self.yaw)
  local m=0x22000000+208
  fl[m],fl[m+4],fl[m+8]=math.sin(self.yaw)*self.v,0,math.cos(self.yaw)*self.v
 end
 function c:go(dt)
  local want=self.steer*self.sign*math.min(1.4,self.v/2.7*math.tan(.5))
  self.yaw=self.yaw+want*dt
  self.v=math.max(0,self.v+self.gas*(self.gas<0 and 9 or 5)*dt)
  self.x,self.z=self.x+math.sin(self.yaw)*self.v*dt,self.z+math.cos(self.yaw)*self.v*dt
  self:put()
 end
 c:put()
 return c
end
local function teach(p,c)
 -- The player drives for a moment: a little left, a little right.
 for i=1,60 do c.steer=(i%30<15) and .3 or -.3;c:go(.033);p:learn(.033,V,c.steer) end
 c.steer=0
end
local function drive(p,c,seconds,opts,each)
 local dt=.033
 for _=1,math.floor(seconds/dt) do
  local o=p:tick("ctx",V,dt,opts)
  if not o then return false end
  c.steer,c.gas=o.steer,require("cruise").keep(c.v,math.min(o.limit,opts.speed))
  c:go(dt);if each then each(c,o) end
 end
 return true
end
for _,sign in ipairs({1,-1}) do
 local p,c=Pilot.new(G),car(3,20,0,14,sign)
 assert(p:tick("ctx",V,.033,{speed=14})==nil,"it does not steer before it knows which way that goes")
 teach(p,c)
 assert(p.sign==sign,"found out")
 -- Straight on, in the lane it was in, not on top of the line.
 c=car(3,20,0,14,sign);p:reset()
 local far=0
 assert(drive(p,c,9,{speed=14},function(k) far=math.max(far,math.abs(k.x-3)) end))
 assert(far<1.5 and c.z>130 and math.abs(c.v-14)<2,far.." "..c.z.." "..c.v)
 -- No route: the straightest way on.
 assert(drive(p,c,8,{speed=14}) and c.z>230 and math.abs(c.x)<5,c.x.." "..c.z)
 -- A route round the corner: slower for it, and then along the new street.
 c=car(0,60,0,20,sign);p:reset()
 local ring={0x50000000,0x50000100,0x50000200}
 for i,a in ipairs(ring) do mem[a]=ring[i%3+1];mem[a+4]=ring[(i-2)%3+1];mem[a+12]=({north,corner,east})[i] end
 mem[0x83005148],mem[0x82FFE744]=ring[1],ring[1]
 local slow,off=99,0
 assert(drive(p,c,22,{speed=20,route=true},function(k)
  if k.z>195 and k.x<25 then slow=math.min(slow,k.v) end
  if k.x>40 then off=math.max(off,math.abs(k.z-220)) end
 end))
 assert(c.x>60 and off<4 and slow<14,"round the corner: "..c.x.." "..c.z.." "..off.." "..slow)
 mem[0x83005148],mem[0x82FFE744]=0,0
 -- Somebody stands in the way.
 c=car(0,20,0,15,sign);p:reset()
 p.others={{x=0,z=120,vx=0,vz=0}};p.scan=function() end
 assert(drive(p,c,14,{speed=15}) and c.z<116 and c.z>95 and c.v<1.5,"stops behind it: "..c.z.." "..c.v)
 -- On the other side of the street, that is nobody's business.
 c=car(0,20,0,15,sign);p:reset();p.others={{x=-6,z=120,vx=0,vz=-10}}
 assert(drive(p,c,9,{speed=15}) and c.z>130,c.z)
 -- No street here, or across it: hands off.
 c=car(90,60,0,14,sign);p:reset();p.others={};assert(p:tick("ctx",V,.033,{speed=14})==nil)
 c=car(0,60,1.5,14,sign);p:reset();assert(p:tick("ctx",V,.033,{speed=14})==nil)
end
-- It does not ask the game for its streets on every update.
do local p,c=Pilot.new(G),car(0,20,0,14,1);teach(p,c);c=car(0,20,0,14,1);p:reset();queries=0;drive(p,c,6,{speed=14});assert(queries<=8,queries) end
-- While somebody waits for an answer, and only then.
do
 local C=require("cruise")
 G.engine_object=function(v) return v==V and 0x23000000 or nil end
 local p,c=Pilot.new(G),car(0,20,0,14,1)
 p.scan=function() end
 for i=1,60 do C.steer=(i%30<15) and .3 or -.3;c.steer=C.steer;c:go(.033);p:hold("ctx",V,.033,false) end
 assert(C.mine==0x23000000 and C.auto==nil and p.sign==1)
 c=car(0,20,0,14,1)
 p:hold("ctx",V,.033,true);assert(C.auto and C.auto.engine==0x23000000 and C.auto.speed==14)
 c.v=5;c:put();p:hold("ctx",V,.033,true);assert(C.auto.speed==14,"the speed it had")
 -- The player's hands: the car is theirs, and it looks for its place again afterwards.
 C.hands=1;p:hold("ctx",V,.033,true);assert(not p.path and C.hands<1)
 C.hands=nil;p:hold("ctx",V,.033,true);assert(p.path)
 -- Answered: a moment to take over, and then it is over.
 p:hold("ctx",V,.033,false);assert(C.auto);for _=1,60 do p:hold("ctx",V,.033,false) end;assert(not C.auto)
 -- Slow, and with cruise control on: the speed the player had set. No street, or a wheel not known yet: the speed stays.
 c.v=3.4;c:put();p:hold("ctx",V,.033,true);assert(C.auto and C.auto.speed==5);p:hold("ctx",nil,.033,true)
 C.active,C.speed=true,20;c.v=14;c:put();p:hold("ctx",V,.033,true);assert(C.auto.speed==20);p:hold("ctx",nil,.033,true);p:hold("ctx",V,.033,true,true);assert(C.auto.cruising);C.stop();assert(not C.auto)
 p.sign=nil;p:hold("ctx",V,.033,true);assert(C.auto and C.auto.speed==14 and not C.auto.steer and C.turn(0x23000000,0)==0);p.sign=1;p:hold("ctx",nil,.033,true)
 -- A car that stands is left alone. So is nobody's.
 c.v=1;c:put();p:hold("ctx",V,.033,true);assert(not C.auto)
 c.v=14;c:put();p:hold("ctx",V,.033,true);assert(C.auto);p:hold("ctx",nil,.033,true);assert(not C.auto and not C.mine)
end
-- Who has the wheel: the player, the moment they touch it.
do
 local C=require("cruise")
 local E=0x23000000
 C.auto={engine=E,steer=.4,limit=9,speed=12}
 assert(C.turn(E,0)==.4 and C.turn(E,.05)==.4 and C.turn(E+4,0)==0)
 assert(C.turn(E,.5)==.5 and C.hands and C.hands>0,"theirs")
 assert(C.turn(E,0)==0,"and for a moment after it")
 C.hands=nil
 assert(C.keep(5,9)>.3 and C.keep(14,9)<0 and C.keep(9,9)>=0)
 C.auto=nil;assert(C.turn(E,0)==0)
end
print("ok  the car stays on the road while the player answers")
