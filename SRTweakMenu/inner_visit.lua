-- What the people at the church do while they are there: stand at their own spot, lean, drink, smoke,
-- handle a gun, walk somewhere else, go over to each other and talk, and turn to the player who
-- walks up. All of it is decided here from positions and time. inner_body does the moving.
-- env, each tick: at={x,y,z} of the player, foot (on foot), open (a menu is up), talking (the id of
-- whoever the menu is open on), unseen(x,y,z) (nobody is looking there), words (inner_words), night.
local Rooms=require("inner_rooms")
local V={}
V.__index=V
V.greet,V.leave,V.hear,V.arrived,V.off=2.9,4.6,9,.75,1.25
V.shy={6,12}          -- seconds before somebody who was not talked to looks up at the player again
V.close=1.35          -- metres: this close the player means them, whatever they are doing
V.room=1.45           -- metres they keep from whoever stands in their way
V.quiet={35,80}       -- seconds between two talks among themselves
V.mutter={35,80}
local function flat(ax,az,bx,bz) return math.sqrt((ax-bx)^2+(az-bz)^2) end
function V.new(body,random,log)
 return setmetatable({E=body,random=random or math.random,log=log or function() end,people={},rest=6,mumble=25,lines=0},V)
end
function V:between(range) return range[1]+self.random()*(range[2]-range[1]) end
function V:any(list) return list[1+math.floor(self.random()*#list*.9999)] end
function V:get(id) for i,h in ipairs(self.people) do if h.id==id then return h,i end end end
function V:named(name) for _,h in ipairs(self.people) do if h.name==name then return h end end end
-- spot: {x,y,z,yaw,station}. partner: they start the visit in a talk.
function V:add(id,name,spot,partner)
 local h={id=id,name=name,spot=spot,mode="settle",t=0,failed=0,since=0,partner=partner}
 self.people[#self.people+1]=h
 return h
end
function V:remove(id)
 local h,i=self:get(id)
 if not h then return end
 if self.scene and (self.scene.a==h or self.scene.b==h) then self:finish("left") end
 self:without(h)
 table.remove(self.people,i)
end
function V:clear()
 self.waiting=nil self.people,self.scene,self.saying,self.second,self.rest={},nil,nil,nil,6 end
local function mode(h,m) h.mode,h.t,h.step=m,0,nil end
-- The third of a talk has something else to do. The other two can go on, unless the three were already at it.
function V:without(h)
 local s=self.scene
 if not s or s.third~=h then return end
 s.third=nil
 h.partner=nil
 if h.mode=="scene" then mode(h,"stay");h.stay=4 end
 if s.trio then self:finish("one of the three left") end
end
-- Limited: enough to see in the log what works, never a flood.
function V:note(h,text)
 self.lines=self.lines+1
 if self.lines<=60 then self.log("[IC church] "..h.name.." "..text) end
end

-- ---------------------------------------------------------------- moves
function V:relax(ctx,h)
 self:restore(ctx,h)
 local held=h.pose or h.move and h.move.held
 h.move,h.pose,h.prop,h.leaning,h.base=nil,nil,nil,nil,nil
 if held then self.E:free(ctx,h.o) end
end
local function clip(key)
 local m=Rooms.moves[key]
 local name=m.act or m.state
 return Rooms.clips[name] or name
end
-- One out of a list that nobody else is doing right now, and that they did not do just before.
function V:choose(h,list)
 local busy={}
 for _,o in ipairs(self.people) do if o~=h and o.move then busy[clip(o.move.key)]=true end end
 for pass=1,3 do
  local free={}
  for _,key in ipairs(list) do
   local c=clip(key)
   if not busy[c] and (pass>2 or c~=h.did) and (pass>1 or c~=h.before) then free[#free+1]=key end
  end
  if #free>0 then return self:any(free) end
 end
end
-- The first of a few that their body can do.
function V:gesture(ctx,h,list)
 for _=1,3 do
  local key=self:choose(h,list)
  if not key then return false end
  if self:play(ctx,h,key) then return true end
  h.before,h.did=h.did,clip(key)
 end
 return false
end
-- One of the ways to stand, and not the way the other one stands.
function V:stand(ctx,h,taken)
 local list={}
 for _,name in ipairs(Rooms.stands) do if name~=taken and not (h.name=="Gat" and h.gun and name=="stand b") then list[#list+1]=name end end
 local name=self:any(list)
 if not name then return false end
 local number=self.E:hold(ctx,h.o,name)
 if not number then return false end
 h.pose,h.base=number,name
 return name
end
-- A move by its short name. Props stay in the hand: somebody with a bottle only drinks.
-- Only borrow a church actor's own weapon for the duration of the gesture.
function V:restore(ctx,h)
 if h.stowed then
  local gun=h.stowed
  h.stowed=nil
  if h.gun==gun and not self.E:armed(h.o) and not self.E:arm(ctx,h.o,gun) then h.gun=nil end
 end
end
function V:play(ctx,h,key)
 if h.move then return false end
 if h.gun and self.E:armed(h.o) then
  self.E:disarm(ctx,h.o)
  if self.E:armed(h.o) then return false end
  h.stowed=h.gun
 end
 local ok=self:perform(ctx,h,key)
 if not ok then self:restore(ctx,h) end
 return ok
end
function V:perform(ctx,h,key)
 local m=Rooms.moves[key]
 if h.name=="Gat" and h.gun and m and m.act=="idle variant 8" then return false end
 if not m or h.move then return false end
 if h.prop and key~="drink" and key~="smoke" then return false end
 if h.leaning and key~="up" then return false end
 if m.act then
  local track=self.E:act(ctx,h.o,m.act,m.set,m.file)
  if not track and m.plain then return self:perform(ctx,h,m.plain) end
  if not track then return false end
  h.move={key=key,track=track,left=m.time+1.5,grace=.3}
 else
  if h.pose and not h.base then return false end
  if not self.E:hold(ctx,h.o,m.state) then return false end
  h.move={key=key,held=true,left=m.time}
 end
 h.before,h.did=h.did,clip(key)
 return true
end
function V:moving(ctx,h,dt)
 local m=h.move
 if not m then self:restore(ctx,h);return false end
 m.left=m.left-dt
 if m.held then
  if m.left<=0 then
   h.move=nil
   if h.base then h.pose=self.E:hold(ctx,h.o,h.base);if not h.pose then h.base=nil;self.E:free(ctx,h.o) end
   else self.E:free(ctx,h.o) end
  end
 else
  m.grace=m.grace-dt
  if m.left<=0 or m.grace<0 and not self.E:acting(ctx,h.o,m.track) then h.move=nil end
 end
 if not h.move then self:restore(ctx,h) end
 return h.move~=nil
end
-- The way they spend the next while at a spot.
function V:look(ctx,h,key)
 local station=Rooms.stations[h.spot.station]
 local list=station and station.looks or {stand=1}
 key=key or Rooms.weighted(list,self.random)
 local look=Rooms.looks[key]
 if h.name=="Gat" and h.gun and look.hold=="stand b" then key="stand";look=Rooms.looks.stand end
 if look.lean and not h.spot.lean then key="stand";look=Rooms.looks.stand end
 -- The same again: a gun or a bottle stays where it is.
 if key==h.lookKey and (h.pose or h.gun) and not h.move and self.random()<.6 then h.fresh=45+self.random()*50;return end
 self:relax(ctx,h)
 h.look,h.lookKey=look,key
 if look.armed then
  -- Another one than the last time.
  local rack={}
  for _,g in ipairs(Rooms.people[h.name].weapons or {"ak47"}) do if g~=h.lastGun then rack[#rack+1]=g end end
  h.gun=self:any(#rack>0 and rack or Rooms.people[h.name].weapons)
  h.lastGun=h.gun
  if not self.E:arm(ctx,h.o,h.gun) then h.gun=nil end
 elseif h.gun then self.E:disarm(ctx,h.o);h.gun=nil end
 if look.hold then
  local number=self.E:hold(ctx,h.o,look.hold)
  if number then h.pose,h.prop,h.leaning,h.kept=number,look.prop,look.lean,0
  else self:note(h,"cannot hold "..look.hold);h.look,h.lookKey=Rooms.looks.stand,"stand" end
 end
 h.next=2+self.random()*4
 h.fresh=45+self.random()*50
end
-- Hands empty and nothing held, before walking or talking.
function V:ready(ctx,h)
 self:relax(ctx,h)
 if h.gun then self.E:disarm(ctx,h.o);h.gun=nil end
end

-- -------------------------------------------------------------- walking
function V:go(ctx,h,spot)
 h.turning,h.turnLeft,h.viaCount,h.blockTime,h.wait=nil,nil,0,0,nil
 h.from,h.spot=h.spot,spot
 h.leaving=h.leaning
 h.sent,h.tries,h.watch,h.via,h.held2=nil,0,nil,nil,nil
 mode(h,"go")
end
-- Going home, by way of these points {x,y,z}. kind: "work" (no time) or "free" (time for the player, if asked).
-- They can still be stopped for a word. h.departed once they are at the last one.
function V:depart(ctx,h,points,kind)
 if self.scene and (self.scene.a==h or self.scene.b==h) then self:finish("one of them has to go") end
 self:without(h)
 h.out={list=points,n=0,kind=kind}
 h.home,h.rooted=nil,nil
 self:note(h,"is leaving, "..kind)
 if h.mode~="listen" and h.mode~="lost" then self:onward(ctx,h) end
end
function V:onward(ctx,h)
 local out=h.out
 local x,_,z=self.E:pos(h.o)
 local at=out.list[out.n]
 if not at or flat(x,z,at[1],at[3])<1.6 then out.n=out.n+1;at=out.list[out.n] end
 if out.trip and (not at or h.failed>=3) then mode(h,"gone");return end
 if not at or h.failed>=3 then h.departed=true;h.spot={x=x,y=select(2,self.E:pos(h.o)),z=z};mode(h,"gone");return end
 self:go(ctx,h,{x=at[1],y=at[2],z=at[3]})
end
function V.place(key)
 local s=Rooms.stations[key]
 return {x=s.x,y=s.y,z=s.z,yaw=s.yaw,station=key}
end
-- Only spots that were checked when the visit began, if anybody checked.
function V:open(key,h)
 if self.checked and self.checked[key]==false then return false end
 for _,o in ipairs(self.people) do if o~=h and o.spot.station==key then return false end end
 if key=="hercandles" or key=="candles" then
  local other=key=="candles" and "hercandles" or "candles"
  for _,o in ipairs(self.people) do if o~=h and o.spot.station==other then return false end end
 end
 return not (Rooms.stations[key].car and not self.car)
end
function V:spotFor(key)
 local s=self.places and self.places[key]
 if s then return {x=s.x,y=s.y,z=s.z,yaw=s.yaw,station=key,lean=s.lean} end
 return V.place(key)
end
-- A Saint who is around, on the same floor: a word with them on the way.
function V:saint(h,env)
 if not env or not env.saints or not env.words or not env.words.orders then return end
 for _,o in ipairs(self.people) do if o.spot.saint then return end end
 local x,y,z=self.E:pos(h.o)
 local list={}
 for _,s in ipairs(env.saints) do
  local d=flat(x,z,s.x,s.z)
  if math.abs(s.y-y)<1.2 and d>1.5 and d<30 and s.id~=h.lastSaint then list[#list+1]=s end
 end
 if #list==0 then return end
 local s=self:any(list)
 local d=flat(x,z,s.x,s.z)
 return {x=s.x+(x-s.x)/d*1.3,y=s.y,z=s.z+(z-s.z)/d*1.3,saint=s.id}
end
-- Not back to where they just were, as long as there is another place.
function V:wander(ctx,h,env)
 if not h.rooted and self.random()<.3 then
  local spot=self:saint(h,env)
  if spot then h.lastSaint=spot.saint;return self:go(ctx,h,spot) end
 end
 local list={}
 h.trail=h.trail or {}
 if h.spot.station and h.trail[#h.trail]~=h.spot.station then h.trail[#h.trail+1]=h.spot.station end
 for pass=1,3 do
  for key,w in pairs(Rooms.people[h.name].also) do
   if key~=h.spot.station and (pass>1 or key~=h.trail[#h.trail-1]) and (pass>2 or key~=h.trail[#h.trail]) and self:open(key,h) then list[key]=w end
  end
  if next(list) then break end
 end
 if h.rooted or next(list)==nil then self:look(ctx,h);h.stay=self:between(Rooms.people[h.name].stay);return end
 self:go(ctx,h,self:spotFor(Rooms.weighted(list,self.random)))
end
-- Who stands in the way to gx, gz: their x and z.
function V:blocker(h,env,x,y,z,gx,gz)
 local far=flat(x,z,gx,gz)
 if far<.05 then return end
 local fx,fz=(gx-x)/far,(gz-z)/far
 local function ahead(u,v,w,room)
  local d=flat(x,z,u,w)
  if d>room or d>far+.3 or math.abs(v-y)>1.5 then return false end
  return d<.05 or ((u-x)*fx+(w-z)*fz)/d>.55
 end
 if env.foot and ahead(env.at[1],env.at[2],env.at[3],V.room) then return env.at[1],env.at[3] end
 for _,o in ipairs(self.people) do
  if o~=h and o.o and o~=h.partner then
   local u,v,w=self.E:pos(o.o)
   if ahead(u,v,w,1.1) then return u,w end
  end
 end
end
-- A step to the free side of them. Nil when there is a wall on both.
function V:round(ctx,h,x,y,z,bx,bz)
 local far=flat(x,z,h.spot.x,h.spot.z)
 local fx,fz=(h.spot.x-x)/far,(h.spot.z-z)/far
 local rx,rz=fz,-fx
 local side=(bx-x)*rx+(bz-z)*rz>.05 and -1 or 1
 for _,k in ipairs({side,-side}) do
  local u,w=bx+rx*k*1.25,bz+rz*k*1.25
  if not self.E.hit or not self.E:hit(ctx,x,y+1,z,u,y+1,w) then return {u,y,w} end
 end
end
-- Which way to look at a place where they only stand around. With a wall in front of them they turn to where it is open:
-- until 2.6.182 whoever smoked at the side of the church looked at the bricks. Felt once for each place.
function V:outlook(ctx,h)
 local key=h.spot.station
 local s=key and Rooms.idle[key] and not h.spot.lean and Rooms.stations[key]
 if not s or not self.E.hit then return h.spot.yaw end
 self.open_yaw=self.open_yaw or {}
 if self.open_yaw[key] then return self.open_yaw[key] end
 local x,y,z=self.E:pos(h.o)
 local reach=s.out and 14 or 5
 local function free(yaw)
  local u,_,w=self.E:hit(ctx,x+math.sin(yaw)*.4,y+1.4,z+math.cos(yaw)*.4,x+math.sin(yaw)*reach,y+1.4,z+math.cos(yaw)*reach)
  return u and flat(x,z,u,w) or reach
 end
 local yaw,best=s.yaw,free(s.yaw)
 if best<(s.out and 10 or 2.5) then
  local was=best
  for _,turn in ipairs({math.pi,math.pi/2,-math.pi/2}) do
   local d=free(s.yaw+turn)
   if d>best+1 then yaw,best=s.yaw+turn,d end
  end
  if yaw~=s.yaw then self:note(h,string.format("at %s: a wall %.1f m ahead, turns to %.1f m",key,was,best)) end
 end
 self.open_yaw[key]=yaw
 return yaw
end
function V:walk(ctx,h,dt,env)
 local E=self.E
 local x,y,z=E:pos(h.o)
 local d=flat(x,z,h.spot.x,h.spot.z)
 if d<V.arrived and math.abs(y-h.spot.y)<1.2 then
  E:halt(ctx,h.o)
  if h.sent then self:note(h,string.format("walked to %s in %.0f s",h.spot.station or "a spot",h.t)) end
  h.failed=0
  mode(h,"settle")
  return
 end
 -- Off the wall first.
 if h.leaving then
  h.leaving=nil
  h.pose,h.leaning=nil,nil
  if self:play(ctx,h,"up") then E:free(ctx,h.o);h.wait=2.4;return end
 end
 if h.wait then h.wait=h.wait-dt;if h.wait>0 then return end;h.wait,h.move=nil,nil end
 -- Round whoever stands there: a moment to see whether they move, then a step to the side.
 if h.via then
  if flat(x,z,h.via[1],h.via[3])<.45 or h.t-h.via[4]>4 then E:halt(ctx,h.o);h.via,h.sent=nil,nil end
  return
 end
 local bx,bz=self:blocker(h,env,x,y,z,h.spot.x,h.spot.z)
 if bx then
  h.blockTime=(h.blockTime or 0)+dt
  if h.sent and h.blockTime<.28 then return end
  if h.sent then E:halt(ctx,h.o);h.sent=nil end
  if (h.viaCount or 0)>=2 or h.blockTime>5 then
   self:giveUp(ctx,h,env,"path blocked");return
  end
  h.tries,h.held2=0,(h.held2 or 0)+dt
  -- Somebody stands on that very spot: here will do.
  if h.held2>1 and flat(bx,bz,h.spot.x,h.spot.z)<.9 and d<2.2 and not h.out then
   h.spot={x=x,y=y,z=z,yaw=h.spot.yaw,station=h.spot.station,saint=h.spot.saint}
   h.held2=nil
   mode(h,"settle")
  elseif h.held2>.6 then
   local via=self:round(ctx,h,x,y,z,bx,bz)
   h.held2=0
   if via then
    self:ready(ctx,h)
    h.viaCount=(h.viaCount or 0)+1
    if E:walk(ctx,h.o,via[1],via[2],via[3],1) then via[4]=h.t;h.via=via end
   end
  end
  return
 end
 h.held2,h.blockTime=nil,0
 if not h.sent then
  self:ready(ctx,h)
  h.tries=h.tries+1
  if E:walk(ctx,h.o,h.spot.x,h.spot.y,h.spot.z,h.out and h.out.jog and h.out.n==2 and 2 or 1) then h.sent,h.watch,h.refused=true,{x,z,h.t},nil
  else
   -- Still in the middle of something: a move takes up to ten seconds. (Until 2.6.199 three tries in three seconds were it.)
   h.tries,h.refused=h.tries-1,(h.refused or 0)+1
   if h.refused>=V.refusals then h.refused=nil;self:giveUp(ctx,h,env,"took no order") else h.wait=1.5 end
  end
  return
 end
 local w=h.watch
 if h.t-w[3]>=3 then
  if flat(x,z,w[1],w[2])<.25 then
   E:halt(ctx,h.o)
   h.sent=nil
   if h.tries>=2 then self:giveUp(ctx,h,env,string.format("stopped %.1f m short",d)) end
   return
  end
  h.watch={x,z,h.t}
 end
 if h.t>90 then E:halt(ctx,h.o);self:giveUp(ctx,h,env,"took too long") end
end
-- They could not get there. Nobody looking: they are simply there. Else they stay where they are.
function V:giveUp(ctx,h,env,why)
 h.failed=h.failed+1
 self:note(h,"to "..(h.spot.station or "a spot").." "..why)
 local x,y,z=self.E:pos(h.o)
 if env.unseen(x,y,z) and env.unseen(h.spot.x,h.spot.y,h.spot.z) and self.E:put(ctx,h.o,h.spot.x,h.spot.y,h.spot.z,h.spot.yaw) then
  mode(h,"settle")
  return
 end
 if h.failed>=2 and not h.out then h.rooted=true end
 -- Never got going: still at the old spot, and it stays theirs.
 local from=h.from
 h.spot=from and flat(x,z,from.x,from.z)<V.off and from or {x=x,y=y,z=z,yaw=self.E:yaw(h.o)}
 mode(h,"settle")
end

-- -------------------------------------------------------------- the player
function V:tell(h,text,env,kind)
 if not text then return end
 self.saying={who=h.name,text=text,left=math.min(6.5,1.8+#text*.055),kind=kind,id=h.id}
 self.quietFor=self.saying.left+.4
end
-- Called on the phone from a few steps away: they leave what they are at, turn around and let the player hear it.
V.called=5
function V:beckon(h)
 if h.mode=="listen" or h.mode=="lost" or h.mode=="gone" or h.out then return end
 if self.scene and (self.scene.a==h or self.scene.b==h) then self:finish("the phone rang") end
 self:without(h)
 h.beckon,h.waved=V.called,nil
end
function V:answer(ctx,h,dt,env)
 h.beckon=h.beckon-dt
 if self.E:walking(h.o) then self.E:halt(ctx,h.o) end
 if h.pose and not h.prop and not h.leaning then self:relax(ctx,h) end
 self:moving(ctx,h,dt)
 if not self:toward(ctx,h,dt,env.at[1],env.at[3]) and not h.waved then
  h.waved=true
  if not h.prop then self:gesture(ctx,h,{"wave","nice"}) end
 end
 if h.beckon<=0 then h.beckon,h.waved=nil,nil;self:go(ctx,h,h.spot) end
end
-- Faces the player. True while still turning.
function V:toward(ctx,h,dt,x,z)
 local u,_,v=self.E:pos(h.o)
 -- A target under the actor has no stable bearing. Never turn against an active walk.
 if flat(x,z,u,v)<.52 or self.E:walking(h.o) then h.turning=nil;return false end
 local a=math.abs(self.E:angle(h.o,x,z))
 if h.leaning then
  if a<1.25 then return false end
  if not h.move then self:play(ctx,h,"up");h.pose,h.leaning=nil,nil;self.E:free(ctx,h.o) end
  return true
 end
 if h.move and h.move.key=="up" then return true end
 if a<.15 or not h.turning and a<.48 then h.turning,h.turnLeft=nil,nil;return false end
 if h.turnStop and flat(x,z,h.turnStop[1],h.turnStop[2])<.85 then return false end
 h.turnStop=nil
 h.turnLeft=(h.turnLeft or 1.6)-dt
 if h.turnLeft<=0 then h.turning,h.turnLeft,h.turnStop=nil,nil,{x,z};return false end
 h.turning=not self.E:turn(ctx,h.o,x,z,dt)
 if not h.turning then h.turnLeft=nil end
 return h.turning
end
local gesture={{"yes"},{"yes","nice"},{"yes","nice","wave"},{"nice","wave","sign"}}
function V:meet(ctx,h,env)
 self.E:halt(ctx,h.o)
 h.talked,h.interrupted,h.pendingQuestion,h.health,h.line,h.say=nil,nil,nil,nil,nil,nil
 h.hello=h.out and not h.out.told and env and env.words and env.words.leaving and "leaving" or h.unfinished and "resume" or h.cut and "walkin" or not h.met and "greet" or h.since>25 and "again" or nil
 h.other=h.cut
 h.cut,h.unfinished=nil,nil
 -- Where they go back to when somebody else is talked to. And a phone goes down for whoever comes up.
 if not h.spot.yaw then h.spot.yaw=self.E:yaw(h.o) end
 if h.lookKey=="phone" and h.pose then self:relax(ctx,h);h.look,h.lookKey=Rooms.looks.stand,"stand" end
 h.turnLeft,h.turnStop,h.sent,h.via=nil,nil,nil,nil
 h.since,h.gone=0,0
end
-- One at a time, and whoever is closest first.
function V:hello(ctx,h,env)
 if env.working or h.obstructed then h.hello=nil;return end
 if self.saying or env.open or not env.words then return end
 for _,o in ipairs(self.people) do if o~=h and o.hello and (o.d or 99)<(h.d or 99) then return end end
 local kind=h.hello
 local x,_,z=self.E:pos(h.o)
 local street=h.out and (h.out.n or 0)>1 or x and z and (x> -725 or z<49 or z>115) and not h.home and not h.spot.station
 h.hello=nil
 if kind=="greet" or kind=="leaving" then h.met=true end
 local text,plain
 -- Troy answers for both of them, and gets the player out of there. The other one covers for it.
 local two=h.secret and h.other
 h.secret=nil
 if kind=="walkin" and two and env.words.caught then
  local troy,rest=h,two
  if h.name~="Troy" then troy,rest=two,h end
  local line=troy.o and env.words:caught()
  if line then
   self:tell(troy,line,env,"greeting")
   troy.gesture=not troy.prop and "dunno" or nil
   self.second={h=rest,kind="secret"}
   h.other=nil
   return
  end
 end
 if kind=="walkin" then text,plain=env.words:walkin(h.name,"mid"),true
 elseif kind=="leaving" and street then h.out.told=true;text,plain=require("inner_street").outside(h),true
 elseif kind=="leaving" then h.out.told=true;text,plain=h.out.smokes and "Running to the store for smokes. Need anything?" or env.words:leaving(h.name,h.out.kind),true
 elseif street then text,plain=require("inner_street").outside(h),true
 else text,plain=env.words[kind](env.words,h.name,env) end
 self:tell(h,text,env,"greeting")
 -- And then the one they were talking to.
 if kind=="walkin" and h.other then self.second={h=h.other,kind="follow"} end
 h.other=nil
 if text then h.gesture=plain and "yes" or self:any(gesture[env.words:level(h.name)] or gesture[1]) end
end
-- Back to what they were doing.
function V:back(ctx,h)
 h.interrupted,h.pendingQuestion,h.health,h.line,h.say=nil,nil,nil,nil,nil
 h.turning,h.hello,h.gesture,h.other=nil,nil,nil,nil
 if h.out then return self:onward(ctx,h) end
 local x,_,z=self.E:pos(h.o)
 if flat(x,z,h.spot.x,h.spot.z)>V.off and not h.rooted then self:go(ctx,h,h.spot) else mode(h,"settle");h.keep=true end
end
-- What is said under the box is said with the hands as well, about every other time. In between they hardly move.
V.hands=.45
local hands={"long","respect","dunno","yes","firm","low"}
function V:speak(ctx,h,dt,env)
 -- Off the wall, that is no way to talk.
 if h.leaning then
  if not h.move then self:play(ctx,h,"up");h.pose,h.leaning=nil,nil;self.E:free(ctx,h.o) end
  return
 end
 if env.line~=h.line then
  h.line=env.line
  h.say=env.line and 1+#env.line*.055 or 0
  if env.line and not h.prop then
   if h.move then return end
   if self.random()<V.hands then self:gesture(ctx,h,hands) end
   h.next=self:between({14,26})
   return
  end
 end
 h.say=(h.say or 0)-dt
 h.next=(h.next or 2)-dt
 if h.move or h.next>0 then return end
 if h.prop then self:play(ctx,h,self:choose(h,h.look.acts));h.next=self:between(h.look.every)
 else self:gesture(ctx,h,h.look and h.look.own and h.look.acts or Rooms.looks.stand.acts);h.next=self:between({14,26}) end
end
function V:attend(ctx,h,dt,env)
 local near=not h.obstructed and h.d<V.leave and env.foot
 h.gone=near and 0 or h.gone+dt
 -- The player walked off in the middle of it. That gets an answer right away.
 if env.walked==h.id and env.words and not h.interrupted then
  h.unfinished=h.pendingQuestion or nil
  self:tell(h,env.words:interrupt(h.name,h.pendingQuestion and "leave" or "walk"),env,"leave")
  self:back(ctx,h)
  return
 end
 if env.talking==h.id then
  h.talked=true
  if near then h.gone=0 end
  h.pendingQuestion=env.question==h.name
  if env.health and h.health and env.health>0 and env.health<h.health and not h.interrupted and env.words and env.words.interrupt then
   h.interrupted=true
   h.pendingQuestion=false
   self:tell(h,env.words:interrupt(h.name,"hurt"),env,"hurt")
   local s=env.words.s
   if s and s.phase=="conversation" and s.thread and s.thread.visit and s.thread.name==h.name then s:stop("damage") end
  end
  h.health=env.health
 else
  h.health=nil
  if env.answered or near and not env.question then h.pendingQuestion=nil end
 end
 if h.gone>.6 then
  if h.talked and env.words and not h.interrupted then
   if h.pendingQuestion and env.words.interrupt then
    h.unfinished=true
    if h.d<16 then self:tell(h,env.words:interrupt(h.name,"leave"),env,"leave") end
   elseif h.d<16 then
    local t=env.working
    local lines={Gat={"Go give 'em hell.","Save a couple for me."},Lin={"Bring it back in one piece.","Watch your mirrors."},Julius={"Handle it, then come see me.","Watch your back out there."},Troy={"Don't get yourself caught.","Give me a shout when you're clear."},Aisha={"Call me when it's done, okay?","Be careful out there, baby."},Dex={"You know the plan. Stick to it.","Let me know how it goes."}}
    local job=type(t)=="table" and (t.name==h.name or t.giver==h.name)
    self:tell(h,job and lines[h.name] and self:any(lines[h.name]) or env.words:bye(h.name),env,"bye")
   end
  end
  self:back(ctx,h)
  return
 end
 if h.hello then self:hello(ctx,h,env) end
 self:moving(ctx,h,dt)
 if near and self:toward(ctx,h,dt,env.at[1],env.at[3]) then return end
 if env.talking==h.id then h.gesture=nil;return self:speak(ctx,h,dt,env) end
 if h.gesture and not h.move then
  local key=h.gesture
  h.gesture=nil
  if h.gun then key=nil end
  if key then self:play(ctx,h,key) end
 end
 -- A drink or a smoke goes on while they listen, and nobody is ever quite still.
 h.next=(h.next or 5)-dt
 if h.look and not h.leaning and not h.gun and not h.move and h.next<=0 then
  self:play(ctx,h,self:choose(h,h.look.acts))
  h.next=self:between(h.look.every)
 end
end

-- ------------------------------------------------------------ each other
function V:finish(why)
 local c=self.scene
 if not c then return end
 self.scene=nil
 self.rest=self:between(V.quiet)
 if self.saying and self.saying.kind=="banter" then self.saying=nil end
 for _,h in ipairs({c.a,c.b,c.third}) do
  h.partner=nil
  if h.mode=="scene" or h.mode=="gather" then
   -- After the talk a visit opens with, both go to their own place first.
   if c.opening and c.c.first and not h.home then h.home=self:spotFor(Rooms.people[h.name].home[1]) end
   h.stay=h.home and 4+self.random()*10 or 20+self.random()*40
   mode(h,"stay")
   h.next=3
  end
 end
end
-- Somebody goes over to somebody else.
function V:arrange(ctx,env)
 local free={}
 for _,h in ipairs(self.people) do
  if h.mode=="stay" and h.t>7 and h.o then free[#free+1]=h end
 end
 local best,rank
 for i=1,#free do
  for j=i+1,#free do
   local c=Rooms.scene(free[i].name,free[j].name)
   if c and (not c.night or env.night) then
    local a,b=free[i],free[j]
    if a.name~=c[1] then a,b=b,a end
    local host=c.host==1 and a or b
    local guest=host==a and b or a
    local station=host.spot.station and Rooms.stations[host.spot.station]
    local fit=false
    for _,key in ipairs(c.at) do if host.spot.station==key then fit=true end end
    -- Nobody walks between the graves and the rooms except Troy, who goes out for a smoke, and Lin.
    local across=station and guest.spot.station and Rooms.stations[guest.spot.station] and
     (station.out or false)~=(Rooms.stations[guest.spot.station].out or false)
    if fit and station.visitor and not guest.rooted and (not across or guest.name=="Troy" or guest.name=="Lin") then
     local n=c.w*(.3+self.random())*(self.last==c and .3 or 1)
     if not rank or n>rank then best,rank={c=c,a=a,b=b,host=host,guest=guest,station=station},n end
    end
   end
  end
 end
 if not best then return end
 local v=best.station.visitor
 best.meet={x=v[1],y=v[2],z=v[3],station=nil}
 self:begin(ctx,best,env)
end
-- Now and then somebody else in the room comes over, and there is a talk for three. The two go on until then.
V.joins,V.waits=.6,20
V.refusals=8
function V:gatherThird(ctx,s,env)
 if s.asked or not env.words or not env.words.trio then return end
 s.asked=true
 if (s.a.d or 99)>40 or self.random()>V.joins then return end
 local ax,ay,az=self.E:pos(s.a.o)
 local bx,_,bz=self.E:pos(s.b.o)
 local d=flat(ax,az,bx,bz)
 if d<.5 then return end
 local list={}
 for _,h in ipairs(self.people) do
  if h~=s.a and h~=s.b and h.o and h.mode=="stay" and h.t>3 and not h.partner and not h.rooted and not h.out and not h.beckon and not h.onCall and not h.home and not h.spot.saint and not h.summoned then
   local x,y,z=self.E:pos(h.o)
   if math.abs(y-ay)<1 and flat(x,z,ax,az)<26 then
    local row=env.words:trio(s.a.name,s.b.name,h.name)
    if row then list[#list+1]={h=h,row=row} end
   end
  end
 end
 if #list==0 then return end
 local v=self:any(list)
 local mx,mz=(ax+bx)/2,(az+bz)/2
 local px,pz=(bz-az)/d,-(bx-ax)/d
 local cx,_,cz=self.E:pos(v.h.o)
 local side=(cx-mx)*px+(cz-mz)*pz>=0 and 1 or -1
 for _,k in ipairs({side,-side}) do
  local x,z=mx+px*k*1.35,mz+pz*k*1.35
  local floor=ay
  if self.E.floor then floor=self.E:floor(ctx,x,ay,z) end
  local wall=self.E.hit and (self.E:hit(ctx,mx,ay+1,mz,x+px*k*.35,ay+1,z+pz*k*.35))
  if floor and math.abs(floor-ay)<.35 and not wall then
   s.third,s.trioRow,s.apex=v.h,v.row,{x,z}
   v.h.partner,v.h.home=s.a,v.h.spot
   self:go(ctx,v.h,{x=x,y=floor,z=z})
   self:note(v.h,"goes over to "..s.a.name.." and "..s.b.name)
   return
  end
 end
end
function V:begin(ctx,s,env)
 s.t,s.step,s.line=0,"gather",0
 s.a.partner,s.b.partner=s.b,s.a
 self.scene,self.last=s,s.c
 if s.guest and s.meet then
  local home=s.guest.spot
  s.guest.home=home
  self:go(ctx,s.guest,s.meet)
  s.guest.mode="go"
  s.host.mode="scene"
 else s.a.mode,s.b.mode="scene","scene" end
end
-- Both start the visit where they talk.
function V:pair(a,b,c)
 local s={c=c,a=a,b=b,t=0,step="gather",line=0,opening=true,rounds=1+math.floor(self.random()*2)}
 a.partner,b.partner=b,a
 self.scene,self.last=s,c
 mode(a,"scene");mode(b,"scene")
end
function V:converse(ctx,dt,env)
 local s=self.scene
 if not s then return end
 local a,b=s.a,s.b
 self.E.who=a.name.." with "..b.name
 s.t=s.t+dt
 if not a.o or not b.o then self:finish("gone");return end
 for _,h in ipairs({a,b}) do
  if h.mode~="scene" and h.mode~="go" and h.mode~="settle" then self:finish("broken off");return end
 end
 local c=s.third
 if c then
  if not c.o or c.mode~="scene" and c.mode~="go" and c.mode~="settle" then self:without(c);c=nil
  elseif c.mode=="settle" then
   local x,_,z=self.E:pos(c.o)
   if flat(x,z,s.apex[1],s.apex[2])<1.1 then mode(c,"scene") else self:without(c);c=nil end
  end
  if not self.scene then return end
 end
 if s.step=="gather" then
  if a.mode=="settle" then mode(a,"scene") end
  if b.mode=="settle" then mode(b,"scene") end
  local ax,_,az=self.E:pos(a.o)
  local bx,_,bz=self.E:pos(b.o)
  if a.mode=="scene" and b.mode=="scene" then
   if flat(ax,az,bx,bz)>3.2 then self:finish("too far apart");return end
   s.step,s.t="face",0
  elseif s.t>100 then self:finish("never met") end
  return
 end
 local ax,_,az=self.E:pos(a.o)
 local bx,_,bz=self.E:pos(b.o)
 if s.step=="face" then
  for _,h in ipairs({a,b}) do
   if h.gun then self.E:disarm(ctx,h.o);h.gun=nil end
  end
  -- No two alike: one smokes and the other one drinks, or they stand in two different ways.
  if not s.posed then
   s.posed=true
   for _,h in ipairs({a,b}) do if h.pose and not h.prop and not h.leaning or h.prop and h.lookKey=="phone" then self:relax(ctx,h) end end
   if a.prop and b.prop and a.lookKey==b.lookKey then self:relax(ctx,b) end
   if s.c.smoke then
    local first=a.prop and a.lookKey or b.prop and (b.lookKey=="smoke" and "drink" or "smoke") or self.random()<.5 and "smoke" or "drink"
    if not a.prop and not a.leaning then self:look(ctx,a,first) end
    if not b.prop and not b.leaning then self:look(ctx,b,first=="smoke" and "drink" or "smoke") end
   end
   local one
   if not a.prop and not a.leaning then one=self:stand(ctx,a) end
   if not b.prop and not b.leaning then self:stand(ctx,b,one or a.prop==nil and not a.leaning and false) end
  end
  self:moving(ctx,a,dt);self:moving(ctx,b,dt)
  local one,two
  if s.trio then
   -- All three to the middle.
   local cx,_,cz=self.E:pos(c.o)
   local mx,mz=(ax+bx+cx)/3,(az+bz+cz)/3
   one=self:toward(ctx,a,dt,mx,mz)
   two=self:toward(ctx,b,dt,mx,mz)
   self:moving(ctx,c,dt)
   if self:toward(ctx,c,dt,mx,mz) then one=true end
  else one,two=self:toward(ctx,a,dt,bx,bz),self:toward(ctx,b,dt,ax,az) end
  if not one and not two or s.t>4 then
   s.step,s.t,s.line,s.wait="talk",0,0,.4
   if s.trio then
    s.row=s.trioRow
    self:note(a,"and "..b.name.." and "..c.name.." talk")
    return
   end
   s.row=env.words and env.words:banter(a.name,b.name) or nil
   self:note(a,"and "..b.name.." talk"..(s.row and "" or " (nothing left to say)"))
   self:gatherThird(ctx,s,env)
  end
  return
 end
 self:moving(ctx,a,dt);self:moving(ctx,b,dt)
 if c and c.mode=="scene" then
  self:moving(ctx,c,dt)
  if not s.trio then self:toward(ctx,c,dt,(ax+bx)/2,(az+bz)/2) end
 end
 s.wait=s.wait-dt
 if s.wait>0 then return end
 local row=s.row
 local total=row and #row.lines or 4
 s.line=s.line+1
 if s.line>total then
  if row and s.heard and env.words then env.words:said(row);if s.trio then s.heard=nil end end
  -- The third one is here, or on the last few steps.
  if c and not s.trio then
   if c.mode=="scene" then
    s.trio,s.step,s.t,s.heard,s.row,s.rounds=true,"face",0,nil,nil,1
    return
   end
   s.late=(s.late or 0)+1
   if s.late<=V.waits then s.line,s.wait,s.heard=total,1,nil;return end
   self:without(c)
  end
  s.rounds=(s.rounds or 1)-1
  if s.rounds>0 then s.step,s.t,s.heard="face",0,nil;s.wait=6+self.random()*6;return end
  self:finish("done")
  -- They see who was standing there the whole time.
  local close=(a.d or 99)<=(b.d or 99) and a or b
  if row and s.heard and env.foot and not env.open and (close.d or 99)<6 then self.second={h=self.random()<.6 and close or close==a and b or a,kind="after"} end
  return
 end
 local line=row and row.lines[s.line]
 local who=line and line[1]==3 and c or line and line[1]==2 and b or line and a or (s.line%2==1 and a or b)
 if row and row.flip then who=who==a and b or a end
 local other=who==a and b or a
 local seconds=line and math.max(2.4,1.2+#line[2]*.055) or 3+self.random()*2
 s.wait=seconds
 local moves=Rooms.talk[row and row.mood or "warm"] or Rooms.talk.warm
 -- Somebody with a bottle or a smoke in the hand only has that. Not every line needs hands.
 if self.random()<V.hands then
  if who.prop then self:play(ctx,who,self:choose(who,who.look.acts)) else self:gesture(ctx,who,moves[1]) end
 elseif self.random()<.2 then
  if other.prop then self:play(ctx,other,self:choose(other,other.look.acts)) else self:gesture(ctx,other,moves[2]) end
 end
 if line and math.min(a.d or 99,b.d or 99,c and s.trio and c.d or 99)<V.hear and not env.open then
  s.heard=true
  self.saying={who=who.name,text=line[2],left=seconds,kind="banter",id=who.id}
 end
end

-- What has to be done, told to a Saint who hangs around. The player can walk in on it.
function V:order(ctx,h,dt,env)
 local s
 for _,v in ipairs(env.saints or {}) do if v.id==h.spot.saint then s=v end end
 local lines=h.orders
 if s and not lines then
  lines=env.words and env.words.orders and env.words:orders(h.name)
  h.orders,h.line2,h.pause=lines,0,1
 end
 self:moving(ctx,h,dt)
 if not s or not lines or h.line2>=#lines and h.pause<=0 then
  h.orders,h.spot.saint=nil,nil
  mode(h,"stay");h.look,h.lookKey=Rooms.looks.stand,"stand"
  h.stay,h.next,h.fresh=2+self.random()*6,4,60
  return
 end
 if self:toward(ctx,h,dt,s.x,s.z) then return end
 h.pause=h.pause-dt
 if h.pause>0 or h.line2>=#lines then return end
 h.line2=h.line2+1
 local line=lines[h.line2]
 h.pause=math.max(2.2,1.2+#line[2]*.055)
 if line[1]==1 and not h.move and self.random()<.6 then self:gesture(ctx,h,{"point","firm","long","low"}) end
 if (h.d or 99)<V.hear and not env.open then
  self.saying={who=line[1]==1 and h.name or "Saint",text=line[2],left=h.pause,kind="banter",id=h.id}
 end
end

-- ----------------------------------------------------------------- update
function V:person(ctx,h,dt,env)
 local E=self.E
 E.who=h.name
 local x,y,z=E:pos(h.o)
 local px,py,pz=env.at[1],env.at[2],env.at[3]
 h.d=math.sqrt((x-px)^2+(y-py)^2+(z-pz)^2)
 h.t,h.since=h.t+dt,h.since+dt
 if not E:onFoot(h.o) or E:down(h.o) then
  if h.mode~="lost" then
   h.move,h.pose,h.prop,h.leaning,h.turning=nil,nil,nil,nil,nil
   if self.scene and (self.scene.a==h or self.scene.b==h) then self:finish("fell") end
   self:without(h)
   mode(h,"lost")
  end
  h.t=0
  return
 end
 -- Whoever is not talked to goes on with their own business, however close the player stands.
 local onlooker=env.talking and env.talking~=h.id
 if env.talking==h.id and env.walked~=h.id and h.mode~="lost" and env.foot and not h.obstructed and h.d<V.leave then
  if h.mode~="listen" then mode(h,"listen");self:meet(ctx,h,env) end
  if E:walking(h.o) then E:halt(ctx,h.o) end
  h.sent,h.via,h.hello,h.beckon=nil,nil,nil,nil
  self:attend(ctx,h,dt,env)
  return
 end
 if onlooker then
  h.shy=h.shy or self:between(V.shy)
  local who=self:get(env.talking)
  if who and who.o and h.mode~="listen" and h.mode~="settle" then
   local u,v,r=E:pos(who.o)
   if u and flat(u,r,px,pz)<V.leave and math.abs(y-v)<1.6 and (h.d<2.8 or flat(x,z,u,r)<2.8) then
    if E:walking(h.o) then E:halt(ctx,h.o) end
    if not self.waiting and not h.obstructed and not env.working and (h.beckon or h.hello or h.sent) then
     self.waiting={id=h.id,left=12}
    end
    h.sent,h.via,h.hello=nil,nil,nil
    return
   end
  end
  if h.mode=="listen" then
   self:back(ctx,h)
   -- Some of them use the time to go somewhere else.
   if h.mode=="settle" and not h.out and not h.rooted and self.random()<.5 then self:wander(ctx,h,env) end
  end
 elseif h.shy then
  h.shy=h.shy-dt
  if h.shy<=0 or h.d>6 then h.shy=nil end
 end
 -- Use a short chest-height ray, stopping short of both bodies. Never greet through a wall.
 if h.d<V.leave and E.hit and dt>0 then
  h.rayDue=(h.rayDue or 0)-dt
  if h.rayDue<=0 then
   local r=math.min(.4,.48/math.max(.1,h.d))
   local wall=E:hit(ctx,x+(px-x)*r,y+1.2,z+(pz-z)*r,px+(x-px)*r,py+1.2,pz+(z-pz)*r)
   if wall then
    h.hits=(h.hits or 0)+1
    if h.mode~="listen" or h.hits>=2 then h.hiddenUntil=.24 end
   else h.hits,h.hiddenUntil=0,0 end
   h.rayDue=.08
  end
  h.hiddenUntil=math.max(0,(h.hiddenUntil or 0)-dt)
  h.obstructed=h.hiddenUntil>0
 else
  if h.d>=V.leave then h.obstructed,h.rayDue,h.hiddenUntil=nil,nil,nil end
 end
 if env.caller==h.name and not h.out and not h.partner and h.mode=="stay" and not h.beckon then
  if not h.onCall then
   h.onCall=true
   self:look(ctx,h,"phone")
  end
  return
 elseif h.onCall then
  h.onCall=nil
  if h.lookKey=="phone" then self:ready(ctx,h);h.look,h.lookKey=Rooms.looks.stand,"stand" end
 end
 local passing=h.mode=="go" and not h.beckon and env.talking~=h.id and h.d>V.close
 local near=not passing and not h.obstructed and not onlooker and env.foot and h.d<V.greet and math.abs(y-py)<1.5 and not (h.shy and h.d>=V.close and h.mode~="listen")
 if near and h.mode~="listen" and h.mode~="lost" and (h.mode~="settle" or h.t>.12) then
  local c=self.scene
  if c and (c.a==h or c.b==h) then
   -- They break off. One of them says so, and that is the hello for both.
   if c.step=="talk" then
    local near=(c.a.d or 99)<=(c.b.d or 99) and c.a or c.b
    near.cut,c.a.met,c.b.met=near==c.a and c.b or c.a,true,true
    near.secret=c.row and c.row.secret and (c.a.name=="Troy" or c.b.name=="Troy") or nil
    c.a.since,c.b.since=0,0
   end
   self:finish("the player walked up")
  elseif c and c.third==h then
   if c.trio and c.step=="talk" then
    h.cut,c.a.met,c.b.met,h.met=c.a,true,true,true
    c.a.since,c.b.since=0,0
   end
   self:without(h)
  end
  -- Walked in on while they were telling somebody what to do.
  h.boss=h.mode=="orders" or nil
  h.told=h.boss and h.spot.saint or nil
  h.orders,h.via,h.shy=nil,nil,nil
  if h.spot.saint then h.spot.saint=nil end
  mode(h,"listen")
  self:meet(ctx,h,env)
 end
 local m=h.mode
 if h.out and h.out.hold then h.out.hold=nil;if m~="listen" then return end end
 if h.beckon and (m=="listen" or m=="gone" or h.out) then h.beckon=nil end
 if h.beckon then return self:answer(ctx,h,dt,env) end
 if m=="listen" then self:attend(ctx,h,dt,env)
 elseif m=="gone" then return
 elseif h.out and (m=="stay" or m=="settle") then self:onward(ctx,h)
 elseif m=="orders" then self:order(ctx,h,dt,env)
 elseif m=="go" then self:walk(ctx,h,dt,env)
 elseif m=="lost" then
  if h.t>4 and not E:walking(h.o) then self:go(ctx,h,h.spot) end
 elseif m=="settle" then
  self:moving(ctx,h,dt)
  if h.t<.3 then return end
  if h.partner and self.scene and (self.scene.a==h or self.scene.b==h or self.scene.third==h) then return end
  if h.spot.saint then mode(h,"orders");return end
  if h.spot.yaw and not h.spot.felt then h.spot.felt,h.spot.yaw=true,self:outlook(ctx,h) end
  if h.leaning or not h.spot.yaw or E:face(ctx,h.o,h.spot.yaw,dt) or h.t>4 then
   -- Back to the same thing after a talk. Somebody new to the spot picks something to do.
   if h.keep and (h.pose or h.gun) then mode(h,"stay");h.stay=math.max(h.stay or 0,15)
   else
    self:look(ctx,h)
    mode(h,"stay")
    h.stay=h.home and 3 or self:between(Rooms.people[h.name].stay)
   end
   h.keep=nil
  end
 elseif m=="stay" then
  -- Pushed, scared off or walked off by the game.
  if flat(x,z,h.spot.x,h.spot.z)>V.off then
   if E:walking(h.o) then h.calm=0
   else
    h.calm=(h.calm or 0)+dt
    if h.calm>5 and not h.rooted then h.calm=nil;self:go(ctx,h,h.spot);return end
   end
  else h.calm=nil end
  -- For the log: whether they really stand and face the way they were told to.
  if h.t>3 and h.logged~=h.spot.station and h.spot.yaw then
   h.logged=h.spot.station
   self:note(h,string.format("at %s: %.2f m off, facing %.0f degrees off, %s",tostring(h.spot.station),flat(x,z,h.spot.x,h.spot.z),
    math.deg(math.abs((E:yaw(h.o)-h.spot.yaw+math.pi)%(2*math.pi)-math.pi)),tostring(h.lookKey)))
  end
  local busy=self:moving(ctx,h,dt)
  if h.pose and not busy and E:keep(ctx,h.o,h.pose) then
   h.kept=(h.kept or 0)+1
   if h.kept>12 then self:note(h,"will not hold "..tostring(h.lookKey));self:relax(ctx,h);h.look,h.lookKey=Rooms.looks.stand,"stand" end
  end
  h.next=(h.next or 5)-dt
  if not busy and h.next<=0 and h.look then
   h.next=self:between(h.look.every)
   if #h.look.acts>0 then self:play(ctx,h,self:choose(h,h.look.acts)) end
  end
  h.fresh=(h.fresh or 60)-dt
  h.stay=(h.stay or 60)-dt
  if busy then return end
  if h.stay>0 and h.fresh>0 then return end
  -- A bottle or a gun does not come and go in front of the player's eyes, if it can wait.
  local seen=h.d<16 and not env.unseen(x,y,z)
  local shy=(h.prop or h.gun) and seen
  if h.stay<=0 then
   if shy and (h.held or 0)<7 then h.stay,h.held=4,(h.held or 0)+1;return end
   h.held=nil
   if h.home then local home=h.home;h.home=nil;self:go(ctx,h,home) else self:wander(ctx,h,env) end
  else
   local station=Rooms.stations[h.spot.station]
   local key=Rooms.weighted(station and station.looks or {stand=1},self.random)
   local look=Rooms.looks[key]
   if shy or (look.prop or look.armed) and seen then h.fresh=5 else self:look(ctx,h,key) end
  end
 end
end
-- people: id -> object, for everybody who is standing in the world.
function V:tick(ctx,objects,dt,env)
 if self.saying then
  self.saying.left=self.saying.left-dt
  if self.saying.left<=0 then self.saying=nil end
 end
 if dt<=0 then return end
 for _,h in ipairs(self.people) do h.o=objects[h.id] end
 for _,h in ipairs(self.people) do if h.o then self:person(ctx,h,dt,env) end end
 -- One more word about it, when the first one is through.
 local more=self.second
 if more and not self.saying then
  self.second=nil
  if not env.working and not more.h.obstructed and more.h.o and (more.h.d or 99)<V.hear and not env.open and env.words and env.words.walkin then
   self:tell(more.h,env.words:walkin(more.h.name,more.kind),env,"greeting")
  end
 end
 local wait=self.waiting
 if wait then
  wait.left=wait.left-dt
  local h=self:get(wait.id)
  if not h or not h.o or h.obstructed or wait.left<=0 or env.working or env.talking==wait.id then self.waiting=nil
  elseif not env.talking and not env.open and not self.saying and h.d<4 and env.foot then
   local line={Gat="Hey, you got a second?",Lin="When you're done, come see me.",Dex="Got a minute when you're through?",Aisha="Baby, let me get a word in.",Troy="Catch me when you're free.",Julius="Come see me when you get a minute."}
   self:tell(h,line[h.name],env,"waiting")
   self.waiting=nil
  end
 end
 if not env.talking then self:converse(ctx,dt,env) end
 if not self.scene then
  self.rest=self.rest-dt
  if self.rest<=0 then self.rest=6;self:arrange(ctx,env) end
 end
 -- Now and then somebody says something to nobody.
 self.mumble=self.mumble-dt
 if self.mumble<=0 and not self.saying and not self.scene and env.words and not env.open then
  self.mumble=8
  for _,h in ipairs(self.people) do
   if h.o and h.mode=="stay" and h.d>V.greet+.6 and h.d<8 then
    local text=env.words:alone(h.name)
    if text then self:tell(h,text,env,"alone");self.mumble=self:between(V.mutter) end
    break
   end
  end
 end
end
return V
