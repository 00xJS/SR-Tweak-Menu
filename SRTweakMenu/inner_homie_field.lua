-- The world half of inner_homie.lua: who is along because they were called, how the fight goes for the
-- player and for them, what they say about it, and what happens to somebody who goes down.
local Homie=require("inner_homie")
local Crew=require("inner_crew")
local W={near=15,wait=1.2,away=35,low=.3,sturdy=1.5}
W.__index=W
local MAX,HEALTH,RAGDOLL=1908,1912,780
local AIM=0x20 -- human+217: the steady aim the missions give their own people (set_perfect_aim)
function W.new(field) return setmetatable({field=field,G=field.G,F=field.F,state={}},W) end
function W:drop() self.state,self.body={},nil end
local function part(o)
 local most=wml.read_u32(o+MAX)
 return most>0 and most<1000000 and wml.read_f32(o+HEALTH)/most or 1
end
function W:stars(p)
 for g=0,4 do
  local n=g~=3 and wml.read_u32(p+self.G.P.NOTORIETY+g*24) or 0
  if n>0 and n<=5 then return true end
 end
 return false
end
-- Harder to put down than the game's own people, and a better shot. Once each.
function W:ready(a,o)
 if a.stood then return end
 a.stood=true
 local most=wml.read_u32(o+MAX)
 if most>0 and most<100000 then
  wml.write_u32(o+MAX,math.floor(most*W.sturdy))
  wml.write_f32(o+HEALTH,wml.read_f32(o+HEALTH)*W.sturdy)
 end
 wml.write_u8(o+217,wml.read_u8(o+217)|AIM)
end
-- Somebody went down. Close by the screen goes black and they are gone when it is back; further off
-- they are taken away as soon as nobody is looking.
function W:fallen(ctx,p,dt,free)
 local b=self.body
 if not b then return end
 local crew=self.field.crew
 if not self.F.people.alive(b.handle) then self.body=nil;return end
 b.time=b.time+dt
 local o=wml.read_u32(self.G.OBJECTS+12+(b.handle&0xFFFF)*16)
 local function gone(c) self.F.people.destroy(c,b.handle);if self.body==b then self.body=nil end end
 if b.dark then if b.time>b.dark+6 then gone(ctx) end;return end
 local d=Crew.distance(self.G,p,o)
 local car=self.G.vehicle_object(p)
 local moving=car and self.field.w and (self.field.w.speed or 0)>3
 if d<W.near and not moving and not self.field.failed and wml.read_f32(p+HEALTH)>0 then
  if free and b.time>=W.wait and self.field.screen:start(ctx,{out=.6,hold=1.2,back=.6,run=gone}) then b.dark=b.time end
  if b.time>8 then gone(ctx) end
 elseif b.time>3 or not crew:visible(p,o) then gone(ctx) end
end
-- speak: a stronghold. Nothing goes dark there, but they have something to say.
function W:tick(ctx,p,s,w,dt,free,speak)
 local crew=self.field.crew
 local hot=self:stars(p)
 local lost,down=crew.lostOne,crew.downed
 crew.lostOne,crew.downed=nil,nil
 -- Sent home by the player is one thing, out of sight another.
 -- An evening with two of them texts about that itself, once.
 local out=s.task and s.task.outing or s.outOver and (s.data.clock or 0)-s.outOver<20
 if lost and lost.d>W.away and not out then Homie.left(s,w,lost.name,hot) end
 if down then
  if down.free then Homie.fell(s,w,down.name) end
  self.body={handle=down.handle,time=0}
 end
 self:fallen(ctx,p,dt,free)
 local near,far
 for _,a in ipairs(crew.list) do
  local o=a.free and a.phase=="with" and crew:object(a.id)
  if o then
   self:ready(a,o)
   local d=Crew.distance(self.G,p,o)
   if not near or d<near.d then near={a=a,o=o,d=d} end
   if not far or d>far.d then far={a=a,o=o,d=d} end
  end
 end
 if not near then self.state={} return end
 if not (free or speak) or wml.read_f32(p+HEALTH)<=0 then return end
 local kind=Homie.watch(self.state,{hot=hot,low=part(p)<W.low,down=wml.read_u32(p+RAGDOLL)~=0,far=far.d,hit=part(near.o)<W.low},dt)
 if not kind or self.field.word or self.field.talkTo then return end
 local who=(kind=="far" and far or near).a.name
 local text=Homie.line(s,w,who,kind)
 if text then s.api.say(who,text) end
end
return W
