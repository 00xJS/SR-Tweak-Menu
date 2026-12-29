-- The church in the running game: who comes, where they are put, and when they go home.
-- inner_church says who, inner_visit what they do there, inner_body how. inner_crew owns them.
-- Nobody appears or disappears in view: people are placed while the player is on the way or
-- looking elsewhere, and the group only changes after the player has been gone for a while.
local Rooms=require("inner_rooms")
local Church=require("inner_church")
local P=require("inner_progress")
-- sweep: metres from the church its street Saints are sent home from. here: how close the player has to be.
local M={sweep=45,here=40,talk=2.8,apart=6,sight=45,scoutAt=105,fall=.5,held=60,inside=40,odd=1.1}
M.__index=M
local HALL,OUT,ALTAR,IN=2.045,-2.667,-1.097,.475
local function flat(ax,az,bx,bz) return math.sqrt((ax-bx)^2+(az-bz)^2) end
function M.new(field)
 local self=setmetatable({field=field,G=field.G,crew=field.crew,log=field.log or function() end,places={},checked={},wait=0},M)
 self.guard,self.E=field.guard,field.body
 self.V=require("inner_visit").new(self.E,nil,self.log)
 self.V.places,self.V.checked=self.places,self.checked
 self.leave=require("inner_leave").new(self)
 return self
end
-- The worst of the police and the gangs, in stars.
function M:trouble(p)
 local n=0
 for g=0,4 do
  if g~=3 then
   local v=wml.read_u32(p+self.G.P.NOTORIETY+g*24)
   if v<=5 then n=math.max(n,v) end
  end
 end
 return n
end

-- ---------------------------------------------------------- somewhere to lean
-- From a free point: solid on the right at shoulder and hip, a floor, room in front and behind.
function M:lean(ctx,x,y,z,yaw,reach)
 local E=self.E
 local rx,rz,fx,fz=math.cos(yaw),-math.sin(yaw),math.sin(yaw),math.cos(yaw)
 local function right(h)
  local hx,_,hz=E:hit(ctx,x,y+h,z,x+rx*reach,y+h,z+rz*reach)
  return hx and (hx-x)*rx+(hz-z)*rz
 end
 local shoulder=right(1.3)
 if not shoulder or shoulder<.3 then return end
 local hip=right(.9)
 if not hip or math.abs(hip-shoulder)>.16 then return end
 local px,pz=x+rx*(shoulder-.36),z+rz*(shoulder-.36)
 local floor=E:floor(ctx,px,y,pz)
 if not floor or math.abs(floor-y)>.35 then return end
 if E:hit(ctx,px,y+1,pz,px+fx*1.3,y+1,pz+fz*1.3) or E:hit(ctx,px,y+1,pz,px-fx*.35,y+1,pz-fz*.35) then return end
 return {x=px,y=floor,z=pz,yaw=yaw}
end
-- The points to try for a station, best first: {x, z, yaw, reach}.
local function tries(s)
 local list={}
 if s.trunk then
  for i=0,7 do
   local yaw=s.yaw+(i%2==0 and 1 or -1)*math.ceil(i/2)*math.pi/4
   list[#list+1]={s.trunk[1]-math.cos(yaw)*1.5,s.trunk[2]+math.sin(yaw)*1.5,yaw,1.6}
  end
 else
  for _,at in ipairs(s.lean) do for _,yaw in ipairs({HALL,OUT,ALTAR,IN}) do list[#list+1]={at[1],at[2],yaw,1.8} end end
 end
 return list
end
-- One try an update. True once every leaning place has been felt for.
function M:scout(ctx,dt,d)
 self.skips=self.skips or {}
 local keys={}
 for key,s in pairs(Rooms.stations) do if (s.trunk or s.lean) and self.checked[key]==nil then keys[#keys+1]=key end end
 table.sort(keys,function(a,b)
  local x,y=self.skips[a] or 0,self.skips[b] or 0
  if x~=y then return x<y end
  return a<b
 end)
 if self.job and self.checked[self.job.key]==nil then keys[1]=self.job.key end
 for _,key in ipairs(keys) do
  local s=Rooms.stations[key]
  do
   if not self.guard:allowed("probe") then self.checked[key]=false;return false end
   local job=self.job
   if not job or job.key~=key then
    self.scoutIn=(self.scoutIn or 0)-dt
    if self.scoutIn>0 then return false end
    self.scoutIn=1
    -- Not loaded around there yet.
    if not self.E:floor(ctx,s.x,s.y,s.z) then
     -- The next one gets its turn. Close by and still nothing: they stand there instead.
     self.skips[key]=(self.skips[key] or 0)+1
     if self.skips[key]>=3 and (d or math.huge)<M.inside then
      self.checked[key]=false
      self.log("[IC church] "..key..": no floor to feel, they stand")
     end
     return false
    end
    job={key=key,list=tries(s),n=0}
    self.job=job
   end
   job.n=job.n+1
   local t=job.list[job.n]
   local spot=t and self:lean(ctx,t[1],s.y,t[2],t[3],t[4])
   if spot then
    spot.lean=true
    self.places[key],self.checked[key],self.job=spot,true,nil
    self.log(string.format("[IC church] %s: room to lean at %.1f, %.1f",key,spot.x,spot.z))
   elseif not t then
    self.checked[key],self.job=false,nil
    self.log("[IC church] "..key..": nothing to lean on, they stand")
   end
   return false
  end
 end
 return true
end

-- --------------------------------------------------------------- out of sight
-- Behind the camera, far off, or with something solid between it and all of them.
function M:unseen(ctx,p,x,y,z)
 local fade=self.field.screen and self.field.screen.on
 if fade and fade.church and fade.black and wml.read_f32(0x8370D1A4)==1 then return true end
 local px,_,pz=self.G.vec(p+20)
 if not self.crew:ahead(px,pz,x,z) then return true end
 local cx,cy,cz=self.G.vec(self.G.CAMERA+44)
 local whole=math.sqrt((x-cx)^2+(y-cy)^2+(z-cz)^2)
 if whole<4 or whole>90 then return whole>90 end
 for _,h in ipairs({.5,1.65}) do
  local hx,_,hz=self.E:hit(ctx,cx,cy,cz,x,y+h,z)
  -- The player's own back is not a wall.
  if not hx or flat(hx,hz,px,pz)<1.2 or flat(hx,hz,x,z)<.8 then return false end
 end
 return true
end

-- --------------------------------------------------------------- the group
local function spotFor(self,row)
 if row.spot then return {x=row.spot[1],y=row.spot[2],z=row.spot[3],yaw=row.spot[4]} end
 local key=row.at
 local s=Rooms.stations[key]
 if (s.lean or s.trunk) and not self.checked[key] then key=s.instead end
 key=s.put or key
 return self.V:spotFor(key)
end
function M:names(list)
 local out={}
 for _,row in ipairs(list) do out[#out+1]=row.name..(row.with and " with "..row.with or "").." ("..row.place..")" end
 return #out>0 and table.concat(out,", ") or "nobody"
end
-- Everybody goes home. why is for the log.
function M:empty(why)
 local g=self.group
 if not g then return end
 for _,row in ipairs(g.list) do
  if row.id then self.crew:release(row.id);row.id=nil end
 end
 self.V:clear()
 self.leave:clear()
 if not g.away then self.log("[IC church] empty: "..why.." | "..self.guard:tally()) end
 g.away=true
end
-- Left with the player, or not ours any more.
function M:take(id)
 self.V:remove(id)
 for _,row in ipairs(self.group and self.group.list or {}) do if row.id==id then row.id,row.gone=nil,true end end
end
-- Saints who only stand around here: not with the player, not one of ours, on foot. The game puts
-- others there by itself. near: only around this spot, within that many metres.
function M:clearSaints(ctx,p,at,near)
 local G,F=self.G,self.field.F
 local team=wml.read_u32(p+232)
 local me=wml.read_u32(p+68)
 if team==0xFFFFFFFF then return 0 end
 local n=0
 for i=0,4095 do
  local q=wml.read_u32(G.OBJECTS+12+i*16)
  if q~=0 and q~=p and G.pointer_ok(q) and wml.read_u32(q+72)==1 and wml.read_u32(q+232)==team then
   local handle=wml.read_u32(q+68)
   local car=wml.read_u32(q+G.P.VEHICLE)
   local x,y,z=G.vec(q+20)
   if (car==0 or car==0xFFFFFFFF) and wml.read_u32(q+4128)~=me and not (F.our_people and F.our_people[handle]~=nil)
    and math.abs(y-at[2])<6 and flat(x,z,at[1],at[3])<near and F.people.alive(handle) then
    F.people.destroy(ctx,handle);n=n+1
   end
  end
 end
 return n
end
-- Switched off and on again at the church: once for every save while the game runs, the screen goes black,
-- the Saints standing around are others, and other friends may be in. After that the same people are
-- simply back.
function M:refresh(ctx,p,s,w,slot,minute)
 local screen=self.field.screen
 local key=s.data.storySeed or s.id
 self.used=self.used or {}
 self.wasOff=nil
 if self.used[key] or not screen then return end
 if not screen:start(ctx,{out=.35,hold=1.8,back=.5,run=function(c)
  local q=self.G.player()
  if q~=0 then
   for i=#self.crew.list,1,-1 do
    local a=self.crew.list[i]
    if a.kind=="guest" and a.phase=="leaving" then self.crew:remove(c,a.id,"went home") end
   end
   self.log("[IC church] "..self:clearSaints(c,q,Rooms.church,M.sweep).." Saints sent home")
  end
 end}) then return end
 screen.on.church=true
 self.used[key]=true
 self.recent={}
 for _,row in ipairs(self.group and self.group.list or {}) do self.recent[row.name]=true end
 self.group=nil
 self:invite(s,w,slot,minute,true)
end
function M:invite(s,w,slot,minute,again)
 local room=math.min(Church.most,4-#self.crew.list,self.field.F.people.most-self.field.F.people.models())
 if room<1 then return end
 local Late=require("inner_late")
 -- He has a place out there from then on.
 Rooms.people.Gat.also.linstone=Late.mourning(s,w) and 2 or nil
 local list=Church.roster(s,w,minute,self.recent,{most=room,again=again,waiting=self.field.waiting and self.field:waiting(s,w),must=require("inner_host").of(s,w),
  stone=Late.host(s,w) and "wait" or Late.mourning(s,w) and "visit" or nil})
 if #list==0 then return end
 self.group={slot=slot,list=list}
 self.recent={}
 for _,row in ipairs(list) do self.recent[row.name]=true end
 self.log("[IC church] visit: "..self:names(list))
end
-- Somebody asked the player to come: they are there, whoever it was a minute ago, and whoever else is in (2.6.183).
-- Returns the group to go on with, nil for a new one.
function M:expect(ctx,p,s,w,g)
 local host=g and require("inner_host").of(s,w)
 if g and not require("inner_late").host(s,w) then
  local h=self.V:named("Gat")
  if h and h.summoned then h.rooted,h.summoned=nil,nil end
 end
 if not host then return g end
 local mine
 for _,row in ipairs(g.list) do if row.name==host then mine=row end end
 if g.away then
  if not mine then return nil end
  g.host=host
  g.done,mine.gone,mine.failed=nil,nil,nil
  return g
 end
 g.host=host
 if self.leave.on and self.leave.on.name==host and mine and mine.id then
  local h=self.V:get(mine.id)
  if h and not self.leave.on.boarding and h.mode~="gone" then
   h.out,h.departed=nil,nil
   require("inner_driveout").finish(self.leave,ctx,self.leave.on)
   self.leave:over()
   if h.mode~="listen" then self.V:go(ctx,h,self.V:spotFor(Rooms.people[host].home[1])) end
  end
 end
 if mine and host=="Gat" and require("inner_late").host(s,w) then
  local h=mine.id and self.V:get(mine.id)
  if not h and not mine.id then mine.at,mine.spot,mine.place="linstone",nil,Church.rooms.graves
  elseif h and h.o and not h.partner and h.mode~="listen" and h.mode~="lost" and not h.summoned then
   h.summoned,h.rooted,h.home=true,true,nil
   if h.spot.station~="linstone" then self.V:go(ctx,h,self.V:spotFor("linstone")) end
  end
 end
 if mine and (mine.id or not mine.gone) or not self.crew:absent(host) or not Church.can(s,w,host) then return g end
 if mine then mine.gone,mine.failed,mine.waited=nil,nil,nil;return g end
 -- Room for one more.
 local n=0
 for _,row in ipairs(g.list) do if row.id then n=n+1 end end
 if #self.crew.list>=4 and n>0 then
  for i=#g.list,1,-1 do
   local row=g.list[i]
   local h=row.id and self.V:get(row.id)
   if row.id and not row.scene and not (h and (h.partner or h.mode=="listen")) then
    self.V:remove(row.id);self.crew:release(row.id);table.remove(g.list,i)
    break
   end
  end
 end
 local at=require("inner_late").host(s,w) and "linstone" or Rooms.people[host].home[1]
 table.insert(g.list,1,{name=host,at=at,place=Church.rooms[Rooms.stations[at].room],slot=g.slot})
 self.log("[IC church] "..host.." asked the player to come, and comes in")
 return g
end
-- Nowhere to put them unseen for too long: the screen goes black for a moment, once.
M.patience=16
function M:dark(ctx,g,row)
 local screen=self.field.screen
 if g.host~=row.name or g.faded or (row.waited or 0)<M.patience or not screen or screen.on or self.driving then return end
 if screen:start(ctx,{out=.35,hold=1.2,back=.5,run=function() end}) then
  g.faded,screen.on.church=true,true
  self.log("[IC church] the screen goes dark for "..row.name)
 end
end
-- One person at a time, where nobody is looking.
function M:place(ctx,p,at,g)
 local crew=self.crew
 for _,row in ipairs(g.list) do
  if not row.id and not row.gone then
   if #crew.list>=4 or crew:full(p) then return end
   -- Another one of them is still out there. The others need not wait for that.
   if not crew:absent(row.name) then goto next end
   local spot=spotFor(self,row)
   local d=flat(at[1],at[3],spot.x,spot.z)
   local probe=self.guard:allowed("probe")
   local wall=row.at and Rooms.stations[row.at]
   -- A leaning place that has not been felt for yet can wait a moment.
   local dark=self.field.screen and self.field.screen.on
   local black=dark and dark.church and dark.black and wml.read_f32(0x8370D1A4)==1
   local why=not (d>M.apart or d>3 and black) and "the player stands there"
    or not black and g.host~=row.name and probe and wall and (wall.lean or wall.trunk) and self.checked[row.at]==nil and "the wall there is not measured yet"
    or not (d>M.sight or self:unseen(ctx,p,spot.x,spot.y,spot.z)) and "the player would see it"
   if not why and probe then
    local floor=self.E:floor(ctx,spot.x,spot.y,spot.z)
    if floor and math.abs(floor-spot.y)>.45 then
     why=string.format("the floor is %.2f off",floor-spot.y)
     -- Something stands on that spot. No reason to wait there.
     row.waited=math.max(row.waited or 0,row.scene and 39 or 11)
    elseif floor then spot.y=floor
    -- No floor to feel. With the player at the building the level's own height is good, and they
    -- are held there until the floor carries them (M:hold).
    elseif g.crib or d>M.inside then why="that part of the church is not loaded"
    else row.trusted=true end
   end
   if g.crib and not probe then why="no floor probe" end
   if not why then
    for _,other in ipairs(g.list) do
     if other~=row and other.id then
      local q=crew:object(other.id)
      if q and q~=0 then
       local x,y,z=self.G.vec(q+20)
       if math.abs(y-spot.y)<2 and flat(x,z,spot.x,spot.z)<1.25 then why="another guest is there";break end
      end
     end
    end
   end
   local ready=not why
   if why and row.why~=why then
    row.why=why
    self.log(string.format("[IC church] %s waits (%s, %.0f m): %s",row.name,row.at or "spot",d,why))
   end
   if ready then
    -- A Saint of the street stands right there: it is their place now.
    if not g.crib then self:clearSaints(ctx,p,{spot.x,spot.y,spot.z},1.1) end
    local id=crew:want(row.name,"guest",{spot.x,spot.y,spot.z,spot.yaw or self:facing(row)},self.field:look(row.name,not g.crib and wall and not wall.out and "church" or nil))
    if id then row.id,row.at0,row.born=id,spot,nil;return end
   else
    row.waited=(row.waited or 0)+1
    if g.crib then return end
    self:dark(ctx,g,row)
    -- In view for a while: somewhere else will do. Two who belong together wait longer.
    if row.waited%(row.scene and 40 or 12)==0 then
     if row.scene then
      for _,o in ipairs(g.list) do
       if o.scene then o.scene=nil;if not o.id then o.spot,o.at=nil,o.at or Rooms.people[o.name].home[1] end end
      end
     end
     local list={}
     for key,n in pairs(Rooms.people[row.name].also) do if key~=row.at and self.V:open(key) then list[key]=n end end
     row.at=next(list) and Rooms.weighted(list,self.V.random) or Rooms.people[row.name].home[1]
    end
   end
  end
  ::next::
 end
end
-- Whoever was let go and still stands around here belongs to the visit again, where they are now.
function M:adopt(p,g)
 for _,a in ipairs(self.crew.list) do
  local o=a.kind=="guest" and a.phase=="leaving" and not a.farewell and not a.out and self.crew:object(a.id)
  if o and wml.read_u32(o+4128)~=wml.read_u32(p+68) then
   local mine
   for _,row in ipairs(g.list) do if row.name==a.name then mine=row end end
   if mine and not mine.id then
    local x,y,z=self.G.vec(o+20)
    self.crew:keep(a.id)
    mine.id,mine.gone,mine.born=a.id,nil,1
    mine.at0={x=x,y=y,z=z,yaw=self.E:yaw(o)}
    self.V:add(a.id,a.name,mine.at0)
    self.log("[IC church] "..a.name.." stays")
   end
  end
 end
end
-- Somebody who sinks before the floor carries them goes back up to it. False: it never did.
function M:hold(ctx,row,obj)
 -- Until 2.6.199 they were let go after a while, floor or no floor: the rooms only load once the player comes near the door.
 if row.solid~=false then
  row.held=(row.held or 0)+1
  if row.held>M.held then return false end
 end
 local x,_,z=self.G.vec(obj+20)
 return self.E:put(ctx,obj,x,row.at0.y,z,self.E:yaw(obj))
end
-- The one of a pair without a station looks at the other.
function M:facing(row)
 for _,o in ipairs(self.group.list) do
  if o~=row and o.scene and o.scene==row.scene then
   local a,b=spotFor(self,row),spotFor(self,o)
   return math.atan(b.x-a.x,b.z-a.z)
  end
 end
end
-- o: free, idle (no mission or activity), open (a menu is up), car, talkTo.
function M:tick(ctx,p,s,w,at,dt,o)
 local C=Rooms.church
 local d=flat(at[1],at[3],C[1],C[3])
 local stars=self:trouble(p)
 w.churchSafe=stars==0
 local g=self.group
 -- Between the clothing, weapon and save markers at the first crib. Probe before placing.
 local home=flat(at[1],at[3],-655,-156)
 if g and g.crib and (home>55 or stars>=2) then self:empty("left the crib");self.group,g=nil,nil end
 if d>Rooms.far then self.travelled=true end
 if d>=M.here then self.wasOff=nil end
 if g and not g.crib and not g.away then
  if d>Rooms.far then self:empty("the player left")
  elseif stars>=2 then self:empty("trouble outside");g.done=true end
 end
 if d<M.scoutAt and o.free then self:scout(ctx,dt,d) end
 self.wait=self.wait-dt
 local minute=self.field.world:minute()
 local slot=minute and minute//Church.minutes
 if self.wait<=0 and home<36 and slot and stars==0 and o.idle and not o.open and self.crew.known and s.phase=="idle" and not s.task and not s.rider and not s.result then
  self.wait=1
  if (not g or g.away) and not require("inner_host").of(s,w) and #self.crew.list<4 and self.field.F.people.models()<self.field.F.people.most then
   local name=slot%2==0 and "Lin" or "Gat"
   if not Church.can(s,w,name) then name=name=="Lin" and "Gat" or "Lin" end
   if Church.can(s,w,name) and not require("inner_late").off(s,name) then
    g={crib=true,slot=slot,list={{name=name,spot={-655,-3.6,-156,1.5},place="Saints Row crib"}}}
    self.group=g
   end
  end
  if g and g.crib then self:place(ctx,p,at,g) end
 end
 if self.wait<=0 and d<Rooms.near and slot and stars==0 and o.idle and self.crew.known and s.phase~="mission" and not s.result then
  self.wait=.5
  if self.wasOff and s.phase=="idle" and not o.open then
   self:refresh(ctx,p,s,w,slot,minute)
   g=self.group
  end
  g=self:expect(ctx,p,s,w,g)
  self.driving=o.car
  if g and g.away and not g.done and g.slot==slot then g.away=nil
  -- Other people only when the player has really been gone.
  elseif not g or g.away and g.slot~=slot and self.travelled then
   self.travelled=nil
   self:invite(s,w,slot,minute)
   if self.group==g then self.wait=5 end
  end
  g=self.group
  if g and not g.away then
   self:adopt(p,g)
   local screen=self.field.screen
   if screen and screen.on and screen.on.church then self.wait=.1 end
   self:place(ctx,p,at,g)
  end
 end
 if not g or g.away then return end
 local objects={}
 for _,row in ipairs(g.list) do
  local a=row.id and self.crew:get(row.id)
  if row.id and not a then
   -- Never placed, dead, or taken away by the game.
   self.V:remove(row.id)
   row.failed=(row.failed or 0)+1
   if row.born or row.failed>3 then row.gone=true end
   row.id,row.born=nil,nil
  elseif a and a.phase~="placed" and a.phase~="wanted" then self:take(row.id)
  -- (the story, not the moment: until 2.6.179 a pause let everybody go, and they stood there without a prompt)
  elseif a and not P.belongs(s,w,row.name) then self.crew:release(row.id);self:take(row.id)
  elseif a and a.phase=="placed" then
   local obj=self.crew:object(row.id)
   if not row.born then
    row.born=0
    local h=self.V:add(row.id,row.name,row.at0)
    local put=row.at and not row.spot and Rooms.stations[row.at].put
    if put and row.at0.station==put then h.home=self.V:spotFor(row.at) end
   elseif not self.V:get(row.id) then
    self.V:add(row.id,row.name,row.at0)
    self.log("[IC church] "..row.name.." put right")
   end
   if g.crib then self.V:get(row.id).rooted=true end
   row.born=row.born+dt
   local _,y=self.G.vec(obj+20)
   -- Put there without a floor: is there one by now? (where nothing can be felt, standing still for a while will do)
   if row.trusted and not row.solid then
    row.solid=false
    row.feel=(row.feel or 0)-dt
    row.level=y>=row.at0.y-.2 and (row.level or 0)+dt or 0
    if row.feel<=0 then
     row.feel=.5
     local floor=self.E:floor(ctx,row.at0.x,row.at0.y,row.at0.z)
     if floor and math.abs(floor-row.at0.y)<.45 or row.level>4 then
      row.solid,row.born=true,math.min(row.born,1)
      if y<row.at0.y-.1 then self:hold(ctx,row,obj) end
      self.log(string.format("[IC church] %s: the floor is there",row.name))
     end
    end
   end
   if (row.born<4 or row.trusted and (not row.solid or row.born<30)) and y<row.at0.y-M.fall and not self:hold(ctx,row,obj) then
    self.log(string.format("[IC church] %s fell through at %.1f, %.1f",row.name,row.at0.x,row.at0.z))
    self.V:remove(row.id)
    self.crew:remove(ctx,row.id,"fell")
    row.id,row.born,row.held,row.failed=nil,nil,nil,(row.failed or 0)+1
    row.trusted,row.solid,row.feel,row.level=nil,nil,nil,nil
    if row.failed>2 then row.gone=true end
   else objects[row.id]=obj end
  end
 end
 self:start(g)
 local hour=minute and minute//60%24 or 12
 local words=self.field.words
 if words then words:now(s,w) end
 local hp,full=wml.read_f32(p+self.G.P.HEALTH),wml.read_u32(p+self.G.P.HEALTH_MAX)
 self.V:tick(ctx,objects,o.free and dt or 0,{at=at,foot=not o.car,working=s.task or s.job or s.rider,caller=self.field.activeCaller,open=o.open,talking=o.talkTo,line=o.line,walked=o.walked,words=words,
  health=hp,answered=s.phase=="idle" and (s.last=="answered" or s.last=="conversation complete"),question=s.phase=="conversation" and s.thread and s.thread.visit and s.thread.name or s.phase=="ride_offer" and s.face and s.rider,
  hour=hour,hurt=full>0 and hp>0 and hp<full*.5,armed=self.E:armed(p),
  saints=self:saints(p,at,dt),
  night=hour>=22 or hour<5,unseen=function(x,y,z) return self:unseen(ctx,p,x,y,z) end})
 if not g.crib then self.leave:tick(ctx,s,w,dt,g,o) end
end
-- The Saints who hang around here by themselves: {id,x,y,z}. Looked for now and then, the places kept up to date.
function M:saints(p,at,dt)
 local G,F=self.G,self.field.F
 self.saintsIn=(self.saintsIn or 0)-dt
 local list=self.street or {}
 if self.saintsIn<=0 then
  self.saintsIn=4
  list={}
  local team,me=wml.read_u32(p+232),wml.read_u32(p+68)
  if team~=0xFFFFFFFF then
   for i=0,4095 do
    local q=wml.read_u32(G.OBJECTS+12+i*16)
    if q~=0 and q~=p and G.pointer_ok(q) and wml.read_u32(q+72)==1 and wml.read_u32(q+232)==team and wml.read_u32(q+4128)~=me then
     local handle,car=wml.read_u32(q+68),wml.read_u32(q+G.P.VEHICLE)
     local x,_,z=G.vec(q+20)
     if (car==0 or car==0xFFFFFFFF) and flat(x,z,Rooms.church[1],Rooms.church[3])<M.sweep and wml.read_f32(q+G.P.HEALTH)>0 and
      not (F.our_people and F.our_people[handle]~=nil) and not self:ours(handle) then list[#list+1]={id=handle,o=q} end
    end
   end
  end
  self.street=list
 end
 for i=#list,1,-1 do
  local v=list[i]
  if not F.people.alive(v.id) or self.E:down(v.o) then table.remove(list,i) else v.x,v.y,v.z=G.vec(v.o+20) end
 end
 return list
end
function M:ours(handle) for _,a in ipairs(self.crew.list) do if a.handle==handle then return true end end return false end
-- Both of a pair are in: they are already talking when the player walks in.
function M:start(g)
 if self.V.scene then return end
 for _,row in ipairs(g.list) do
  if row.scene and row.side==1 and row.id then
   for _,o in ipairs(g.list) do
    if o.scene==row.scene and o.side==2 and o.id then
     local a,b=self.V:get(row.id),self.V:get(o.id)
     if a and b and row.born>.5 and o.born>.5 and a.mode~="listen" and b.mode~="listen" then
      self.V:pair(a,b,Rooms.scenes[row.scene])
      row.scene,o.scene=nil,nil
      return
     end
    end
   end
  end
 end
end
-- Whoever is close enough to talk to, and has turned to the player.
function M:closest(valid)
 local best
 for _,h in ipairs(self.V.people) do
  if h.o and not h.obstructed and (h.mode=="listen" or h.mode~="lost" and h.mode~="gone" and h.d and h.d<M.talk and self.V.E:onFoot(h.o) and not self.V.E:down(h.o)) and h.d and h.d<M.talk and (not valid or valid(h.name)) and (not best or h.d<best.d) then best=h end
 end
 return best
end
-- A line somebody is saying out loud right now: who, text.
function M:saying()
 local s=self.V.saying
 if s then return s.who,s.text end
end
function M:clear() self.V:clear();self.leave:clear();self.street=nil;self.group,self.wait=nil,3 end
-- Switched off: they go, and the same ones are back when it is on again.
function M:pause()
 self:empty("switched off")
 self.V:clear()
 self.wait=1
end
function M:drop()
 self:clear()
 self.recent,self.job,self.skips=nil,nil,nil
 for k in pairs(self.places) do self.places[k]=nil end
 for k in pairs(self.checked) do self.checked[k]=nil end
end
return M
