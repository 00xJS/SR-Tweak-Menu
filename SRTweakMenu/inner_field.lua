-- Inner Circle out in the world: rides with the Saints, her Rim Jobs favor, people who come when
-- called, visitors at the church, what they say about your clothes, tips and music.
-- sense() reads the game into the fields the offline rules already use; after() acts on the
-- rules' own tick. Everything made here belongs to inner_crew and leaves with it.
local P=require("inner_progress")
local Crew=require("inner_crew")
local Ride=require("inner_rides")
local Hall=require("inner_hall")
local Screen=require("inner_screen")
local Jobs=require("inner_jobs")
local M={}
M.__index=M
local ROUTE=0x822A9788 -- (from*, to*, 1, 0): what waypoint_add calls once it knows the place
local NAME_HASH,NAV,PARTY_MAX,IN_STORE=0x82637B58,0x824C12D0,0x824836E8,0x82494208
M.dome="demo_derby_$activate"
M.shops={"shops_sr_city_$bario_mech_out","shops_sr_city_$truck_mech_out","shops_sr_city_$fact_mech_out",
 "shops_sr_city_$china_mech_out","shops_sr_city_$sr_mech_out","shops_sr_city_$arena_mech_out","shops_sr_city_$burbs_mech_out"}
M.near={dome=45,shop=40,look=9,car=13}
M.idle={idle=true,opening=true,offer=true,ride_offer=true,checkin=true}
M.around=45           -- metres: somebody this near is there
M.grace=8             -- seconds out of the car before a ride counts as over
M.sit=90              -- the same, while the other one still sits in it and the player is near
local STAY=0x40       -- human+3696: does not get out when the leader does (the missions use it)
M.most=2000000        -- cents she will cover
M.tipGap=900          -- play seconds between two tips
M.tipRest=75          -- and that long after a ride or a job nobody writes out of the blue
local function flat(a,b) return math.sqrt((a[1]-b[1])^2+(a[3]-b[3])^2) end

function M.new(G,F,world,log)
 local self=setmetatable({G=G,F=F,world=world,log=log,serial=0,impacts=0},M)
 self.traceGarage=wml.setting("inner_probe",false)==true
 self.crew=Crew.new(G,F,log)
 local crew=self.crew
 -- Calls into the game that have not been proven in play go through the guard, one by one.
 local folder=wml.mod_folder
 local Guard=require("inner_guard")
 self.guard=Guard.new(type(folder)=="string" and folder.."/"..Guard.file or nil,require("inner_probe").version,log)
 self.body=require("inner_body").new(G,F,self.guard)
 crew.body=self.body
 crew.field=self
 crew.guard=self.guard
 self.screen=require("inner_fade").new(G,self.guard)
 crew.screen=self.screen
 self.hall=Hall.new(self)
 self.words=require("inner_words").new()
 self.voxel=require("inner_voxel").new(self)
 self.favors=require("inner_favors").tracker()
 self.tags=require("inner_tags").new(self)
 self.jobs=require("inner_job_field").new(self)
 self.wishes=require("inner_wish_field").new(self)
 self.theft=require("inner_theft_field").new(self)
 self.tasks=require("inner_task_field").new(self)
 self.homies=require("inner_homie_field").new(self)
 self.rimJobs=M.shops[6]
 crew.limit=function() return self.cap or 10 end
 -- Into the passenger seat, when nobody sits in it.
 crew.say=function(name,text) self.api.say(name,text) end
 crew.board=function(ctx,o,car)
  local handle=wml.read_u32(car+68)
  for i=0,4095 do
   local q=wml.read_u32(G.OBJECTS+12+i*16)
   if q~=0 and q~=G.player() and G.pointer_ok(q) and wml.read_u32(q+72)==1 and wml.read_u32(q+G.P.VEHICLE)==handle then return end
  end
  self.jobs:seat(ctx,o,car,1)
 end
 -- What inner_circle and inner_lin ask for. No call into the game happens here.
 self.gifts={}
 self.api={
  parked=function() return self.voxel.car end,
  reserve=function(_,kind,name,spot)
   if kind=="call" then return crew:want(name or "Lin","call",nil,self:look(name,"call")) end
   local route=self.routes and self.routes[name or "Lin"]
   return route and crew:want(name or "Lin","ride",(spot or route).pickup,self:look(name))
  end,
  -- They were shot down on a favor: it is over, and the player wakes up at the church.
  wake=function(name) self.failed={name=name,left=9,ask=true} end,
  -- Said by somebody who is right here, on foot or in the car.
  say=function(who,text) text=require("inner_address").fix(text,who~="Playa" and self.w and self.w.female);self.word={who=who,text=text,left=2+#text*.06} end,
  cancelWaiting=function(id)
   local a=crew:get(id)
   if a and a.handle and a.phase=="placed" and a.kind=="ride" then a.cancelFade=true end
  end,
  release=function(id) crew:release(id) end,
  valid=function(id) return crew:valid(id) end,
  joined=function(id) return crew:joined(id) end,
  transfer=function(id) crew:transfer(id) end,
  farewell=function(id) local a=crew:get(id);if a then a.farewell=true end end,
  pay=function(cents) self.jobs.due=self.jobs.due+cents end,
  gift=function(kind) self.gifts[#self.gifts+1]=kind end,
  follow=function(id,vehicle) self.follow={id=id,vehicle=vehicle,time=0} end,
  -- Lin's car jobs (inner_theft): whether parked cars are locked at all, and what she hands over for it.
  locked=function() return self.F.items and self.F.items.car_theft~=nil and self.F.on("car_theft")==true end,
  tool=function(kind)
   local L=require("loadout")
   if kind=="jim" and L.add_slim_jim then L.add_slim_jim() elseif L.add_pick then L.add_pick() end
  end,
  ended=function(name,phase,reason,s)
   if phase=="conversation" or phase=="ride_offer" then return end
   log(string.format("[IC] ended: %s, %s: %s (%.0f s, bar %.0f%s)",tostring(name),phase,tostring(reason),s.elapsed or 0,s.score or 0,s.wish and ", "..s.wish.kind.." "..tostring(s.wish.got or s.wish.stage) or ""))
  end,
  random=math.random
 }
 return self
end
-- What somebody gave the player (inner_gifts.lua) goes into their hands here.
function M:handOver(ctx,p)
 local list=self.gifts
 if #list==0 then return end
 self.gifts={}
 local G,F=self.G,self.F
 for _,kind in ipairs(list) do
  if kind=="ammo" then if F.refill_all then F.refill_all(p) end
  elseif kind=="respect" then
   local bar,have=wml.read_u32(p+G.P.RESPECT_BAR),wml.read_u32(p+G.P.RESPECT)
   local most=99*bar
   if bar>0 and bar<=0x7fffffff//99 and have<most then wml.write_u32(p+G.P.RESPECT,math.min(most,have+math.max(1,bar//5))) end
  elseif F.give_drug then F.give_drug(ctx,{kind}) end
 end
end
function M:look(name,occasion)
 if name~="Aisha" or not self.w or self.w.vk02~="complete" then return 1 end
 if occasion=="church" and math.random()<.15 or occasion=="call" and math.random()<.035 then return 1 end
 return 2
end
-- Who has something new to say, and so turns up more often.
function M:waiting(s,w)
 local out={}
 if s.data.duo and not next(s.data.duo.done) then out.Aisha,out.Gat=true,true end
 for _,n in ipairs(P.names) do
  local id=require("inner_stories").next(s,w,n)
  if id or self.words:question(s,w,n,function() return true end) then out[n]=true end
 end
 return out
end
function M:beside(at) return {at[1]+1.5,at[2],at[3]+1.5} end
-- Whether these words are on the screen already, or were a moment ago.
function M:saying(text)
 local _,hall=self.hall:saying()
 return hall==text or self.word and self.word.text==text or self.subtitle and self.subtitle.text==text or false
end
function M:link(s) s.api,s.words=self.api,self.words end
-- The world is gone, or the session is.
function M:resetDrive()
 if self.pilot then self.pilot:hold(nil,nil,0,false) end
 self.pilot,self.passes,self.musicGuest,self.backupWheel=nil,nil,nil,nil
end
function M:drop()
 self:resetDrive()
 require("inner_repayment").reset(self)
 self.F.innerDots=nil;self.follow=nil;self.repay=nil;self.mechanic=nil
 self.hall.wasOff,self.sat=nil,nil
 self.visitBroken,self.visitPage,self.talkTo=nil,nil,nil
 self.hall:drop()
 self.tipRoute,self.lead=nil,nil
 self.homies:drop()
 self.gifts={}
 self.musicGuest=nil
 self.fixedGoal=nil
 self.newsSession,self.newsState=nil,nil
 self.voxel:drop()
 self.jobs:drop()
 self.wishes:drop()
 self.pinned=nil
 self.theft:drop()
 self.tasks:drop()
 self.tags:drop()
 self.favor,self.notice=nil,nil
 self.crew:drop()
 self.talk,self.failed,self.spots,self.word=nil,nil,nil,nil
 self.routes,self.tracking=nil,nil
 self.domeAt,self.shopAt,self.asked,self.marked,self.w,self.apart=nil,nil,nil,nil,nil,nil
 self.cash,self.bill,self.look0,self.inside,self.entry,self.original,self.sample=nil,nil,nil,nil,nil,nil,nil
end
local function nav(self,ctx,name)
 local G=self.G
 -- G.call also returns f1. NAV takes only the integer hash in r3.
 local hash=G.call(ctx,NAME_HASH,{G.cstr(ctx,name,1),0})
 local at=G.call(ctx,NAV,{hash})
 if not G.pointer_ok(at) then return end
 local p={G.vec(at+4)}
 if p[1]==p[1] and math.abs(p[1])<10000 and math.abs(p[3])<10000 and (p[1]~=0 or p[3]~=0) then return p end
end
-- The parts on a car and their colors, as one string to compare.
local Garage=require("inner_garage")
local Deal=require("inner_deal")
local function speed(self,car,telemetry)
 local ok=self.G.pointer_ok
 local body=wml.read_u32(car+244)
 local motion=ok(body) and wml.read_u32(body+88) or 0
 if wml.read_u8(car+50300)~=1 or not ok(motion) then return 0 end
 local x,y,z=self.G.vec(motion+208)
 local v=math.sqrt(x*x+y*y+z*z)
 if telemetry and v>=6 and v<75 and math.abs(y)<4 then
  local fx,fz=wml.read_f32(car+56),wml.read_f32(car+64)
  local along,side=fx*x+fz*z,math.abs(fz*x-fx*z)
  telemetry.slide=math.abs(fx*fx+fz*fz-1)<.15 and require("inner_drive").sliding(along,side,telemetry.pulled)
 end
 return v==v and v<150 and v>=.5 and v or 0
end
local function carName(self,car)
 local ok,name=pcall(function() return require("loadout").car_name(car) end)
 return ok and name or ""
end
-- The square goes on the map twice: a glowing icon goes dark between two pulses, so a plain one that
-- stays blue lies over it. The game draws the newest first and takes one off for each removal.
-- One GPS mark of ours, and only while no mission could own it.
-- story: a mission is up, and may have put its own route in the same place. Ours is taken
-- off afterwards. Activities never set one.
local function mark(self,ctx,name,idle,story)
 if self.marked==name or story or name and not idle then return end
 -- A place without a name of the game's own: only the route leads there.
 local bare=name and name:sub(1,1)=="@" and self.bare
 require("inner_trip").destination(self,ctx,not bare and name or nil)
 -- Only nav names resolved from the local list. Keep our route handle private.
 local code=[[local g=_UGGlobals
 local old=rawget(g,"SRT_IC_radar")
 if old then
  if old.route and old.route~=-1 then waypoint_remove(old.route) end
  if old.icon then minimap_icon_remove_navpoint(old.name);minimap_icon_remove_navpoint(old.name) end
  rawset(g,"SRT_IC_radar",nil)
 end]]
 if bare then code=code..[[
 rawset(g,"SRT_IC_radar",{route=0})]]
 elseif name then
  code=code..string.format([[
 local a={name=%q}
 rawset(g,"SRT_IC_radar",a)
 a.route=waypoint_add(a.name)
 minimap_icon_add_navpoint(a.name,"map_act_location")
 minimap_icon_add_navpoint(a.name,"map_act_location",true,"map_act_location_glow")
 a.icon=true]],name)
 end
 self.guard:run("route",function()
  if self.G.script(ctx,code,true)==false then error("route unavailable") end
  local G,p=self.G,self.G.player()
  if bare and p~=0 then G.call(ctx,ROUTE,{p+20,G.floats(ctx,{bare[1],bare[2],bare[3],0},0),1,0}) end
 end)
 self.fixedGoal=bare or name and nav(self,ctx,name) or nil
 self.marked=name
end
function M:unmark(ctx) mark(self,ctx,nil,false,false) end

-- ctx is this update's context. free: the player is in the open world with control.
-- open: the mod's menu is up. idle: no mission, activity or its screens.
function M:sense(ctx,p,s,w,dt,free,open,idle,story)
 free=free and not w.down
 local G,crew=self.G,self.crew
 if p==0 then return end
 self.w=w
 self.payReady=free and idle and not story
 if not self.asked then
  self.asked=true
  self.domeAt=nav(self,ctx,M.dome)
  self.routes={}
  if self.domeAt then self.routes.Lin={name=M.dome,at=self.domeAt,pickup=self:beside(self.domeAt)} end
  local n="saintsrow_church_gps"
  local front=nav(self,ctx,n)
  if not front then n="saintsrow_church1_gps";front=nav(self,ctx,n) end
  if front then
   for _,who in ipairs({"Gat","Julius","Troy","Dex"}) do self.routes[who]={name=n,at=front,pickup=self:beside(front)} end
   -- She stays off the street: by the parked car at the side, ten metres from the front.
   local q=require("inner_rooms").stations.car
   self.routes.Aisha={name=n,at={q.x,q.y,q.z},pickup={q.x,q.y,q.z,q.yaw}}
  else self.log("[IC] no church pickup spot, church rides are off") end
  if front then self.jobs:find(ctx,nav,front) end
  self.wishes:find(ctx,nav)
  self.tasks:find(ctx,nav)
  self.spots={}
  for who,list in pairs(require("inner_spots").list) do
   self.spots[who]={}
   for _,v in ipairs(list) do
    local n=v.nav
    local at=nav(self,ctx,n)
    if not at and v.alt then n=v.alt;at=nav(self,ctx,n) end
    if at then table.insert(self.spots[who],{nav=n,name=n,where=v.where,come=v.come,drop=v.drop,when=v.when,at=at,pickup=self:beside(at)})
    else self.log("[IC] no spot "..n.." for "..who) end
   end
  end
  self.shopAt={}
  self.counter=nav(self,ctx,"shops_sr_city_$arena_mech_fol2")
  self.insideAt=nav(self,ctx,"garage_sr_city_arena_mech_inside")
  for _,n in ipairs(M.shops) do local at=nav(self,ctx,n);if at then self.shopAt[#self.shopAt+1]={at,n} end end
  if not self.domeAt then self.log("[IC] no Dome spot, rides with Lin are off") end
 end
 if free then
  self.beat=(self.beat or 0)-dt
  if self.beat<=0 then self.beat=1;self.cap=G.call(ctx,PARTY_MAX,{p}) end
 end
 local at={G.vec(p+20)}
 local car,handle=G.vehicle_object(p)
 -- The car keeps to its road while the player answers somebody.
 self.wheel=car~=nil
 if self.lastOwner~=s then self.lastOwner,self.lastRide=s,nil end
 if car and handle and wml.read_u32(p+G.P.NOT_DRIVING)==0 then self.lastRide=handle end
 if self.lastRide and not self.F.people.alive(self.lastRide) then self.lastRide=nil end
 w.hasRide=car~=nil or self.lastRide~=nil
 if handle~=self.inCar then self.inCar,self.carFor=handle,car and 0 or nil elseif self.carFor then self.carFor=self.carFor+dt end
 self.pilot=self.pilot or require("inner_pilot").new(G)
 local cruise=require("cruise")
 local cruising=cruise.active and free and not open and car and wml.read_u32(p+G.P.NOT_DRIVING)==0
 local phone=require("inner_answers").active~=nil or self.phoneOut
 local asked=phone or cruising
 self.phoneOut=nil
 if not (asked and car and self.guard:run("pilot",function() self.pilot:hold(ctx,car,dt,true,cruising) return true end)) then self.pilot:hold(ctx,car,dt,false) end
 -- Room for one more, and who is already out there.
 local full=crew:full(p)
 w.female=self.F.body_gender and type(self.F.body_gender.value)=="number" and self.F.body_gender.value< -10 or false
 w.company=nil
 w.rooms={}
 w.snow=self.F.items and self.F.items.christmas_snow and self.F.items.christmas_snow.v or false
 w.casual,w.atStone,w.outdoors=nil,{},{}
 w.routes,w.guests,w.leaving=self.routes,{},self.hall.leave and self.hall.leave.names
 for _,a in ipairs(crew.list) do
  if a.kind=="guest" and a.phase=="placed" and self.hall.V:get(a.id) then
   w.guests[a.name]=a.id
   if a.name=="Aisha" and a.look==1 then w.casual=a.id end
   local guest=self.hall.V:get(a.id)
   local human=crew:object(a.id)
   if human and human~=0 then
    local x,y,z=G.vec(human+20)
    w.outdoors[a.name]=y< -3 or (x+752)^2+(z-83)^2>45^2
    w.atStone[a.name]=(x+731.65)^2+(z-112.65)^2<6 and math.abs(y+3.85)<2
   end
   local station=guest.spot and require("inner_rooms").stations[guest.spot.station]
   if station and guest.mode=="listen" and guest.o and guest.o~=0 and guest.o==crew:object(a.id) then
    local x,y,z=G.vec(guest.o+20)
    if (x-station.x)^2+(y-station.y)^2+(z-station.z)^2<9 then w.rooms[a.name]=station.room end
   end
  end
 end
 -- Who is around right now, and how far off. They do not write to the player or ring.
 w.byChurch=(at[1]+752)^2+(at[3]-83)^2<150^2
 w.atChurch={}
 if w.byChurch and self.hall and self.hall.V then
  for _,h in ipairs(self.hall.V.people or {}) do
   if h.o and not h.out and h.mode~="gone" then w.atChurch[h.name]=true end
  end
 end
 w.close={}
 w.blockedTalk={}
 for _,a in ipairs(crew.list) do
  local o=a.handle and crew:object(a.id)
  local d=o and Crew.distance(G,p,o)
  if d and d<M.around and a.name then
   local visitor=self.hall.V:get(a.id)
   if visitor and (visitor.obstructed or visitor.mode=="lost" or visitor.mode=="gone") then w.blockedTalk[a.name]=true
   elseif a.kind~="vendor" then w.close[a.name]=math.min(d,w.close[a.name] or 99) end
  end
  if d and d<8 and a.phase=="with" and s.task and (s.task.name==a.name or s.task.crew and (s.task.crew[1]==a.name or s.task.crew[2]==a.name)) then
   w.company=a.name
  end
 end
 -- The game and the bodyguard menu can own a contact too.
 for name,id in pairs(crew.seen or {}) do
  if not w.close[name] and not w.blockedTalk[name] and self.F.people.alive(id) then
   local obj=wml.read_u32(G.OBJECTS+12+(id&0xffff)*16)
   if G.pointer_ok(obj) and obj~=p and wml.read_u32(obj+68)==id and wml.read_u32(obj+72)==1 and crew.defs[wml.read_u32(obj+G.HUMAN_DEF)]==name and wml.read_f32(obj+G.P.HEALTH)>0 then
    local d=Crew.distance(G,p,obj)
    if d<=3.65 then w.close[name]=d end
   end
  end
 end
 local route=self:route(s)
 w.spots,w.here=self.spots,at
 local minute=self.world and self.world.minute and self.world:minute()
 w.hour=minute and minute//60%24 or nil
 if (self.bedAt or 0)<=0 then self.bedAt=5;w.hospital=require("inner_hospital").nearest(G,at) end
 self.bedAt=self.bedAt-dt
 self:wake(ctx,p,dt,free and idle)
 w.travel,w.car,w.seat,w.path=true,true,true,route~=nil
 w.access=w.tss02=="complete" and self.domeAt~=nil
 w.actorSlot=#crew.list<4
 w.modelSlot=full==nil
 w.partySpace=wml.read_u32(p+G.PARTY_COUNT)<math.min(10,self.cap or 0)
 w.absent={}
 for _,n in ipairs(P.names) do w.absent[n]=crew:absent(n) end
 w.unique=w.absent.Lin
 w.confirmed=free and not w.recovering
 w.shopOpen,w.rollerzShop=false,false
 for _,v in ipairs(self.shopAt) do
  if v[2]==M.shops[6] then w.shopOpen,w.rollerzShop=true,true;break end
 end
 w.atDome=self.domeAt~=nil and flat(at,self.domeAt)<M.near.dome
 w.atDrop=route~=nil and flat(at,route.at)<((s.drop or s.rider and s.rider~="Lin") and require("inner_spots").near or M.near.dome)
 if free and idle and s.guest and s.phase=="pickup" then Ride.take(self,ctx,p,s,w) end
 local shop,best
 for _,v in ipairs(self.shopAt) do
  local d=flat(at,v[1])
  if not best or d<best then shop,best=v,d end
 end
 w.atShop=best~=nil and best<M.near.shop
 if s.shopBack then w.atDrop=shop and shop[2]==M.shops[6] and best<14 end
 if s.rim and shop then
  for _,v in ipairs(self.shopAt) do
   if v[2]==M.shops[6] and shop[2]~=v[2] then w.atShop=false end
  end
 end
 self:ride(ctx,p,s,w,dt,car,handle)
 w.near=nil
 if free and not open and s.phase=="driving" and (not s.rider or s.rider=="Lin" or s.rider=="Gat") then
  self.passes=require("inner_drive").observe(self.passes,G,car,handle,w,dt)
 else self.passes=nil end
 if car and free and not open and not story and not s.task and not s.job and s.phase=="idle" and not s.result then
  local guest
  for _,a in ipairs(crew.list) do
   local o=a.phase=="with" and crew:object(a.id)
   if o and wml.read_u32(o+G.P.VEHICLE)==handle then
    if not guest or a.name=="Gat" or a.name=="Aisha" then guest=a.name end
    if guest=="Aisha" then break end
   end
  end
  if guest then
   self.radio=self.radio or require("inner_radio_field").new(G,self.guard,self.log)
   local radio=self.radio:look(car,dt)
   local text
   self.musicGuest,text=require("inner_radio").passenger(self.musicGuest,s,w,guest,handle,radio,dt,not self.word and not phone)
   if text then self.api.say(guest,text) end
  else self.musicGuest=nil end
 elseif not car or s.phase~="idle" then self.musicGuest=nil end
 self.jobs:tick(ctx,p,s,w,at,dt,free and idle and not story,handle)
 self.wishes:tick(ctx,p,s,w,at,dt)
 self:shop(ctx,p,s,w,car,handle,best,free and idle)
 self.tags:tick(ctx,s,w,at,dt,free and idle and not story)
 self.theft:tick(ctx,p,s,w,at,dt,free and idle and not story)
 self.tasks:tick(ctx,p,s,w,at,dt,free and idle and not story)
 self:late(ctx,p,s,w,at,dt,free and idle and not story and not open,car)
 local job=s.rim and (s.phase=="rim_find" or s.phase=="rim_shop") and idle and shop and shop[2]==M.shops[6] and best<55
 if job and self.mechanic==nil and free and self.counter and self.insideAt and #crew.list<4 and not full and
    flat(self.counter,self.insideAt)<16 and math.abs(self.counter[2]-self.insideAt[2])<2 and flat(self.counter,at)>3 then
  self.mechanic=crew:want("RollerContact","vendor",self.counter)
  if not self.mechanic and crew.known then self.mechanic=false end
 elseif not job and self.mechanic~=nil then
  if self.mechanic then crew:release(self.mechanic) end;self.mechanic=nil
 end
 if self.word then self.word.left=self.word.left-dt;if self.word.left<=0 then self.word=nil end end
 crew.calm=free and idle and not w.recovering and (not car or speed(self,car)<1) and wml.read_u32(p+G.P.NOTORIETY+4*24)==0
 crew.fight=self.fight
 crew.speed=crew.speed or function(o) return speed(self,o) end
 require("inner_backup").tick(self,s)
 for _,a in ipairs(crew.list) do
  if a.name=="Aisha" and a.kind=="call" then a.trained=require("inner_homie").trained(s,a.name) end
  -- From the church, dressed as herself: not out of the door like that.
  if a.name=="Aisha" and a.look==1 and a.phase=="placed" and a.kind=="guest" then a.inside=true end
  if a.inside and a.phase=="joining" and not a.sent and w.vk02=="complete" then a.inside=nil;a.change={level=s:level("Aisha")} end
 end
 crew:tick(ctx,p,dt,not free)
 w.fell=crew.fell
 self.homies:tick(ctx,p,s,w,dt,free,self.fight and not story)
 if free then self:handOver(ctx,p) end
 if self.mechanic and free then
  local a=crew:get(self.mechanic)
  local o=a and a.phase=="placed" and crew:object(a.id)
  -- A bottle in the hand, and a drink from it now and then.
  if o and a.time>1 then
   if a.bottle==nil then a.bottle=self.body:hold(ctx,o,"forty drinking") or false;a.drink=a.time+4
   elseif a.bottle then
    self.body:keep(ctx,o,a.bottle)
    if a.time>=a.drink then a.drink=a.time+14;self.body:act(ctx,o,"drink action") end
   end
  end
 end
 crew:transition(ctx,dt,free and idle and not open and not story)
 local dots={}
 for _,a in ipairs(crew.list) do
  if a.kind~="vendor" and a.handle and a.phase~="wanted" then dots[a.handle]=crew:object(a.id) end
 end
 self.F.innerDots=next(dots) and dots or nil
 if idle then self.hall:tick(ctx,p,s,w,at,dt,{free=free,idle=idle and free,open=open,car=car,talkTo=self.talkTo,line=self.talkLine,walked=self.walked})
 -- Refresh after movement and wall tests, including both visitors in a shared room.
 for _,h in ipairs(self.hall.V.people or {}) do
  if h.o and h.d and h.d<=3.65 and (h.mode=="lost" or h.mode=="gone") then
   w.blockedTalk[h.name]=true
  elseif h.o and h.d and h.d<=3.65 then
   w.blockedTalk[h.name]=h.obstructed or nil
   if not h.obstructed then w.close[h.name]=h.d end
  end
 end
 self.walked=nil
 else self.hall:empty("a job started") end
 if self.visitPage and self.talkTo then
  local h=self.hall.V:get(self.talkTo)
  self.visitBroken=not h or not h.o or h.interrupted or (h.d or 99)>=5
 end
 self.voxel:tick(ctx,p,at,dt,free and idle and not story)
 if free and idle and not story and not open and G.V and G.V.HP and w.single==true and w.replay==false then
  require("inner_keys").tick(self,p,s,w,at,handle)
 end
 self:watch(ctx,p,s,w,dt,free,open,car)
 self:pins(ctx,p)
 local tip=require("inner_routes").tick(self,s,w,at,dt,idle and not story,free)
 local own=self:goal(s,shop,at)
 local car=not own and idle and not story and (self.tasks:goal(s) or self.theft:goal(s)) or nil
 local goal=own or car or tip
 mark(self,ctx,goal,idle and free,story)
 self.goalToken=goal and goal==self.marked and (s.token or car and (s.task or s.data.theftJob) or self.tipRoute) or nil
end
-- The cars that matter right now are on the map: the one to steal, and the news van.
function M:pins(ctx,p)
 local want={}
 local inside=wml.read_u32(p+self.G.P.VEHICLE)
 local function add(c,icon)
  local h=c and (c.handle or c.car)
  if h and h~=inside and self.F.people.alive(h) then want[h]=icon end
 end
 add(self.tasks.car,66);add(self.theft.car,66)
 local van=self.jobs.news
 if van and not van.over and not van.dead then add(van,2) end
 self.pinned=self.pinned or {}
 local Trip=require("inner_trip")
 for h in pairs(self.pinned) do if not want[h] then self.pinned[h]=nil;Trip.unpin(self,ctx,h) end end
 for h,icon in pairs(want) do if not self.pinned[h] and Trip.pin(self,ctx,h,icon) then self.pinned[h]=true end end
end
function M:unpin(ctx)
 for h in pairs(self.pinned or {}) do if ctx then require("inner_trip").unpin(self,ctx,h) end end
 self.pinned=nil
end
-- Where the one the player is out with waits, or wants to go.
function M:route(s)
 local r=self.routes and self.routes[s.rider or "Lin"]
 if not r then return end
 if s.phase=="driving" or s.phase=="dropoff" then return s.drop or r end
 return s.spot or r
end
-- After a favor that ended in a hospital: black, the front of the church, nobody after the player.
function M:wake(ctx,p,dt,free)
 local f=self.failed
 if not f then return end
 f.left=f.left-dt
 if f.left<=0 then self.failed=nil;return end
 -- The player went down, too, or was arrested: the game has its own black screen for that.
 if not f.ask or not free then return end
 f.ask=nil
 local front=self.routes and self.routes.Gat
 if not front then return end
 self.screen:start(ctx,{out=.6,hold=2.6,back=.8,run=function(c)
  local q=self.G.player()
  if q==0 or wml.read_f32(q+1912)<=0 then return end
  self.F.set_notoriety_all(c,q,0)
  self.F.teleport_to(c,q,front.at[1],front.at[2],front.at[3])
 end})
end
-- Where the GPS should lead right now.
function M:goal(s,shop,at)
 local f=s.phase
 if s.job and f=="driving" then return self.jobs:goal(s,at) end
 if f=="driving" and s.wish then return self.wishes:goal(s) end
 if s.shopBack and f=="dropoff" then return M.shops[6] end
 if f=="pickup" or f=="dropoff" then
  if f=="pickup" and s.walkOut then return end
  local name=s.rider or "Lin"
  -- Somebody who is inside right now is fetched there, Lin too.
  if f=="pickup" and s.withGuest and name=="Lin" then name="Julius" end
  local route=self:route(s)
  if f=="pickup" and s.withGuest or not route then route=self.routes and self.routes[name] end
  if route and route.name:sub(1,1)=="@" then self.bare=route.at end
  return route and route.name
 end
 if f=="rim_pickup" or f=="rim_drop" then return M.dome end
 if f=="rim_find" then
  local nearest,dist
  for _,v in ipairs(self.shopAt or {}) do
   if v[2]==M.shops[6] then return v[2] end
   local d=self.domeAt and flat(v[1],self.domeAt)
   if d and (not dist or d<dist) then nearest,dist=v[2],d end
  end
  return nearest or shop and shop[2]
 end
end
-- They keep their seat when the player gets out. Only where shooting starts do they come along.
function M:stay(o,on)
 local h=on and o and wml.read_u32(o+68) or nil
 if self.sat and self.sat~=h then
  if self.F.people.alive(self.sat) then
   local q=wml.read_u32(self.G.OBJECTS+12+(self.sat&0xFFFF)*16)
   if self.G.pointer_ok(q) then wml.write_u8(q+3696,wml.read_u8(q+3696)&~STAY) end
  end
  self.sat=nil
 end
 if h then self.sat=h;wml.write_u8(o+3696,wml.read_u8(o+3696)|STAY) end
end
function M:ride(ctx,p,s,w,dt,car,handle)
 w.vehicle=handle or "on foot"
 w.driver,w.seated=car~=nil,nil
 local r=s.rim
 -- A short stop on foot does not lose the car.
 if r and r.car and not car and type(r.car)=="number" and self.F.people.alive(r.car) then w.vehicle=r.car end
 local owned=s.owned
 w.apart,w.separated,w.cops,w.gang=false,false,false,false
 if s.phase=="driving" or s.job and s.phase=="dropoff" or s.task then
  for g=0,4 do
   local stars=g~=3 and wml.read_u32(p+self.G.P.NOTORIETY+g*24) or 0
   if stars>0 and stars<=5 then if g==4 then w.cops=true else w.gang=true end end
  end
 end
 if self.tracking~=owned then self.tracking,self.apart,self.with=owned,nil,nil end
 local her=owned and self.crew:object(owned)
 if her then
  local actor=self.crew:get(owned)
  if actor.phase=="placed" and (s.phase=="pickup" or s.phase=="rim_pickup") and car
   and Crew.distance(self.G,p,her)<M.near.car and speed(self,car)<3 and (not r or handle==r.car) then
   self.crew:pickup(owned)
  end
  if car and wml.read_u32(her+self.G.P.VEHICLE)==handle and self.crew:joined(owned) then
   self.apart,self.with=0,handle
   w.seated=owned
  elseif self.with then
   local sits=wml.read_u32(her+self.G.P.VEHICLE)==self.with and Crew.distance(self.G,p,her)<60
   -- With shooting going on nobody counts the seconds.
   if not (Crew.distance(self.G,p,her)<40 and (w.cops or w.gang)) then self.apart=self.apart+dt end
   if self.apart<(sits and M.sit or M.grace) then w.driver,w.seated,w.vehicle,w.apart=true,owned,self.with,true
   elseif s.rider then w.separated=true end
  end
 end
 self:stay(her,her and self.with and (s.phase=="driving" or s.phase=="dropoff") and not s.out and not (s.job and s.job.loose) and not (s.wish and s.wish.loose) and not w.cops and not w.gang)
 w.bump=false
 w.slide=false
 self.pulledFor=require("cruise").handbrake and .8 or math.max(0,(self.pulledFor or 0)-dt)
 w.pulled=self.pulledFor>0
 w.speed=car and speed(self,car,w) or 0
 w.cruise=car and require("cruise").active or nil
 w.ride,w.radio,w.area,w.hood,w.war=nil,nil,nil,nil,nil
 if car then
  if s.phase=="driving" or s.phase=="dropoff" then
   self.town=self.town or require("inner_town").new(self.G,self.guard,self.log)
   w.area,w.hood=self.town:look(ctx,{self.G.vec(p+20)},dt)
   w.war=self.town.war
   self.radio=self.radio or require("inner_radio_field").new(self.G,self.guard,self.log)
   w.radio=self.radio:look(car,dt)
  end
  if handle~=self.known then
   local model=carName(self,car):lower()
   self.known,self.sports=handle,model:find("sports")~=nil
   self.bodyKind=self.sports and "sports" or model:find("truck") and "truck" or model:find("suv") and "suv" or model:find("4dr_std") and "sedan" or nil
  end
  local parked=self.voxel and self.voxel.car
  w.ride={kind=self.bodyKind,own=parked and parked.handle==handle and parked.name or nil}
  w.sports=self.sports
  -- Whole numbers, both of them (2.6.179: read as floats before, so no crash was ever noticed).
  local hp=wml.read_u32(car+self.G.V.HP)
  if hp>=0x80000000 then hp=0 end
  w.bump=self.hpCar==handle and self.hp and hp<self.hp or false
  local now=self.hitAt or 0
  self.hitAt=now+dt
  -- What the game itself reports. The damage alone misses every crash of a car that cannot be damaged.
  local told=self.F.player_events
  w.hurt=told and told.hurt or nil
  local struck=told and self.crashes and told.crash~=self.crashes
  self.crashes=told and told.crash
  if self.hp and self.hpCar==handle and (struck or self.hp-hp>math.max(8,.01*wml.read_u32(car+self.G.V.HP_MAX))) and self.hitAt>.7 then
   self.impacts,self.hitAt=self.impacts+1,0
   w.impact=self.impacts
  end
  self.hp,self.hpCar=hp,handle
 end
end
-- The favor's visit to the garage. She pays for what is bought between arriving and leaving.
function M:shop(ctx,p,s,w,car,handle,distance,canLend)
 local G=self.G
 w.paintable,w.rims=nil,nil
 if s.phase~="rim_find" and s.phase~="rim_shop" then
  self.cash,self.bill,self.look0,self.inside,self.entry,self.original,self.sample=nil,nil,nil,nil,nil,nil,nil
  return
 end
 if s.phase=="rim_find" then
  if canLend and w.free and not w.paused and car and (not s.rim.expected or handle==s.rim.expected) and not s.rim.checked and
    require("inner_lin").available(s,w) then
   s.rim.checked=true
   local cash=wml.read_u32(p+G.P.CASH)
   local loan=Deal.advance(s.data,cash)
   if loan>0 then
    wml.write_u32(p+G.P.CASH,cash+loan)
    self.log("[IC] Lin advance cents="..loan)
    table.insert(s.data.history,{id="lin.loan",who="Lin",attempt=s.token,
     text="I put in "..Deal.money(loan)..". That gets you to $1,200. Pay me back."})
   end
  end
  w.paintDone,w.rimsDone,w.nitrousDone,w.cost,w.garageVerified=nil,nil,nil,nil,nil
  if s.rim and s.rim.expected and car and s.rim.expected~=handle then s:stop("vehicle changed");return end
  if car and w.atShop then
   local state=wml.read_u32(car+G.CUST_STATE)
   local cust=G.pointer_ok(state) and wml.read_u32(state+8) or 0
   if G.pointer_ok(cust) then
    local n,slots,types=wml.read_u32(cust),wml.read_u32(cust+4),wml.read_u32(G.SLOT_TYPES)
    w.nitrous=false
    if n<=64 and G.pointer_ok(slots) and G.pointer_ok(types) then
     for i=0,n-1 do
      local t=wml.read_u32(slots+i*16)
      local kind=t~=0 and (t-types)//16
      if wml.read_u32(slots+i*16+8)>0 then
       if kind==46 then w.paintable=true elseif kind==1 then w.rims=true elseif kind==9 then w.nitrous=true end
      end
     end
    end
   end
   self.look0=Garage.read(G,wml.read_u32,car)
   self.bill,self.inside,self.entry={},nil,nil
   self.original=self.look0
   if not self.look0 then w.paintable=nil end
   self.name=carName(self,car)
  end
  self.cash=wml.read_u32(p+G.P.CASH)
  return
 end
 local open=(G.call(ctx,IN_STORE,{})&255)~=0
 local cash=wml.read_u32(p+G.P.CASH)
 local r=s.rim
 local function trace(event,look)
  if not self.traceGarage then return end
  self.log(string.format("[IC garage] %s cash=%d delta=%d distance=%.1f match=%s paint=%s rims=%s nitrous=%s",
   event,cash,cash-(self.cash or cash),distance or -1,tostring(handle==r.car),
   look and look.paint or "?",look and look.rims or "?",look and look.nitrous or "?"))
 end
 if car and (handle~=r.car or self.name=="" or (open~=(self.inside==true) and carName(self,car)~=self.name)) then
  trace("vehicle changed");s:stop("vehicle changed");return
 end
 if w.garageVerified then return end
 if not self.look0 or not self.bill then s:stop("missing garage baseline");return end
 if open and not self.inside then
  if not w.atShop or not car then trace("unverified entry");s:stop("unverified garage entry");return end
  self.inside=true
  self.entry=self.look0
  self.sample=self.entry
  trace("entry",self.entry)
 end
 if not self.inside then
  if cash~=self.cash then trace("outside") end
  self.cash=cash
  return
 end
 if cash~=self.cash then
  if cash>self.cash then self.bill={} end
  local sample=car and Garage.read(G,wml.read_u32,car)
  trace("cash",sample)
  local change
  if r.chain then change=Garage.purchase(self.sample,sample) else change=Garage.changes(self.sample,sample) end
  if change and cash<self.cash and w.atShop and self.cash-cash<=M.most then
   self.bill[#self.bill+1]={amount=self.cash-cash,change=change,fit=sample}
   if #self.bill>64 then s:stop("too many transactions");return end
  end
  self.sample,self.cash=sample,cash
 end
 if open or not car or not canLend or w.paused or not w.free then return end
 self.inside=nil
 if not w.atShop then trace("away");s:stop("garage lost");return end
 if not require("inner_lin").available(s,w) then s:stop("shop hold");return end
 local fit=Garage.read(G,wml.read_u32,car)
 trace("exit",fit)
 if not fit then s:stop("unknown fit");return end
 local changed=Garage.changes(self.entry,fit,true) or {}
 self.look0=fit
 -- Retire receipts as soon as a fitted option is removed, including a return to stock.
 for i=#self.bill,1,-1 do
  local receipt=self.bill[i]
  for k in pairs(receipt.change) do
   if Garage.value(receipt.fit,k)~=Garage.value(fit,k) then table.remove(self.bill,i);break end
  end
 end
 r.paintDone=fit.paint~=self.original.paint and fit.paint~="" and (changed.paint or r.paintDone) or false
 r.rimsDone=fit.rims~=self.original.rims and fit.rims>=0 and (changed.rims or r.rimsDone) or false
 r.nitrousDone=not r.nitrous or fit.nitrous==0
 w.paintDone,w.rimsDone,w.nitrousDone=r.paintDone,r.rimsDone,r.nitrousDone
 if not r.chain and not (r.paintDone and r.rimsDone and r.nitrousDone) then return end
 -- Only count a debit accompanied by a matching fitted change. No inferred repair refund.
 local back,used,names=0,{},{}
 for i=1,#self.bill do
  local item=self.bill[i]
  local eligible=true
  for k in pairs(item.change) do
   if used[k] or Garage.value(item.fit,k)~=Garage.value(fit,k) or Garage.value(self.original,k)==Garage.value(fit,k) then eligible=false end
  end
  if eligible and (not r.chain or #names<3) then
   for k,label in pairs(item.change) do
    used[k]=true
    if r.chain then names[#names+1]=label end
   end
   back=back+item.amount
  end
 end
 if r.chain then
  -- Only a confirmed debit at the counter sets rimPaid. Never credit it again at the door.
  if r.counter then r.paid=r.counter.saved end
  r.items=names
  r.purchase=(used.paint and 1 or 0)+(used.rims and 2 or 0)+(used.nitrous and 4 or 0)
 end
 back=math.floor((back*Deal.percent+50)/100)
 if back>0 and not s.data.rimPaid and back<=M.most and cash+back<=0x7fffffff then
  s.data.rimPaid=true
  wml.write_u32(p+G.P.CASH,cash+back)
  self.cash=cash+back
  r.paid=back
  self.log("[IC] Rim Jobs discount "..back.." cents")
 end
 self.bill={}
 w.garageVerified=true
end
-- Somebody who is mad says one thing and that is it: no box, nothing to pick. True when that is how it went.
function M:brush(s,w)
 local h=self.talk and self.hall.V:get(self.talk.id)
 local text=h and require("inner_trust").brush(s,w,h.name)
 if not text then return false end
 self.hall.V:tell(h,text,nil,"mad")
 self.talk=nil
 return true
end
-- Called while they stand next to the player: said out loud, under the picture. What they said, or nil.
M.earshot=3.65
function M:called(s,w,name)
 local h=self.hall.V:named(name)
 if not require("inner_street").near(w,name) and
    (not h or not h.o or h.obstructed or (h.d or 99)>M.earshot or h.mode=="lost" or h.mode=="gone" or (w.blockedTalk or {})[name]) then return end
 local text=require("inner_call").beside(s,w,name)
 if text and (not h or not h.o) then self.api.say(name,text);return text end
 if text then self.hall.V:tell(h,text,nil,"beside");self.hall.V:beckon(h) end
 return text
end
-- Whoever is close enough to talk to, or to notice what the player is wearing.
function M:watch(ctx,p,s,w,dt,free,open,car)
 self.talk,w.witness=nil,nil
 if not free then return end
 local close
 for _,a in ipairs(self.crew.list) do
  local obj=a.kind~="vendor" and (a.phase=="placed" or a.phase=="with") and self.crew:object(a.id)
  if obj then
   local d=Crew.distance(self.G,p,obj)
   if d<M.near.look and (not close or d<close) and P.present(s,w,a.name) then close,w.witness=d,a.name end
  end
 end
 -- A text still waiting for an answer does not keep anybody from talking face to face.
 local h=not car and not open and not s.result and M.idle[s.phase] and self.hall:closest(function(name) return P.present(s,w,name) end)
 if h and P.present(s,w,h.name) then self.talk={id=h.id,name=h.name} end
 w.committed,w.preview=true,open
 self.looked=(self.looked or 0)-dt
 self.outfit=nil
 if w.witness and not self.outfitFailed and self.looked<=0 and not open then
  self.looked=2
  local ok,look=pcall(function()
   local A=require("inner_style")
   local parts=self.F.inner_worn(ctx,p)
   if not parts then return end
   local v=A.describe(parts)
   local function date(a) return {wml.read_u16(a),wml.read_u8(a+2),wml.read_u8(a+3),wml.read_u32(a+12)} end
   v.stale=A.expired(date(0x82B2EF30),date(p+3992))
   return v
  end)
  if ok then self.outfit=look else self.outfitFailed=true;self.log("[IC] outfit reader off: "..tostring(look)) end
 end
end
-- Local unlockables.xtbl: vk09_3 JGat, vk09_2 Aisha, lc10_3 Dex, wr09_3 Little.
-- wr09_2 Lin is beyond her living story window. Never backfill on an existing save.
local news={
 {"vk09","Gat"},
 {"vk09","Aisha",{"My car's in your garage. Leave the radio where it is.","You got my keys. If you find a tape in there, that's mine."}},
 {"lc10","Dex",{"Check your garage. First tank's on me. That's it.","My car's yours. Get the plates changed before you take it out."}},
 {"wr09","Julius",{"Left you the keys to my ride. Take care of it.","Go look in your garage. Don't have me regrettin' this."}}
}
function M:carNews(s,w,clock)
 if not self.world or not self.world.flags or w.single~=true or w.replay~=false or w.loading or w.paused
  or w.free~=true or w.control~=true or s.phase~="idle" or s.result or w.recovering then return end
 if self.newsSession~=s then self.newsSession=s;self.newsState={};self.nextNews=0 end
 if clock<self.nextNews then return end
 self.nextNews=clock+1
 for _,row in ipairs(news) do
  local id,name=row[1],row[2]
  local flag=self.world:flags(id)
  local key="car."..id.."."..name
  if flag==true and self.newsState[key]==false and not s.data.seen[key] and P.allowed(s,w,name) then
   local text=require("inner_facts").pick(s,w,name,key,row[3] or require("inner_road_gat").unlocked)
   if text then
    self.newsState[key]=true
    s.data.seen[key]=1
    table.insert(s.data.history,{who=name,id=key,text=text})
    self.nextNews=clock+45
    return text
   end
  end
  if flag~=nil then self.newsState[key]=flag end
 end
end
-- Runs inside the session's own tick, after missions, favors and reminders had their turn.
function M:after(s,w,dt,spoke)
 local count=#s.data.history
 if w.free==true and w.control==true and not w.recovering and not spoke then Ride.post(s,w) end
 if w.free==true then self.favor=self.favors:tick(s,w,dt) end
 require("inner_repayment").step(self,s,w)
 if #s.data.history>count then return end
 if spoke or w.free~=true or w.control~=true then return end
 local n=#s.data.history
 local L=require("inner_lin")
 if self.follow then
  local f=self.follow
  f.time=f.time+dt
  if f.id~=s.id or s.result or s.phase~="idle" or w.recovering or f.time>22 or not L.available(s,w) then self.follow=nil
  elseif f.time>=7 and w.driver and w.vehicle==f.vehicle then
   self.follow=nil
   s:begin("rim_find")
   s.rim={time=0,wait=0,pace=0,score=0,chain=true,expected=f.vehicle}
   table.insert(s.data.history,{id="lin.nextshop",who="Lin",attempt=s.token,
    text=s:level()<3 and "Rim Jobs by the Ultor Dome. You're my friend trying to get into racing." or
    "I told my guy you're a friend looking to race. Rim Jobs by the Ultor Dome."})
   return
  end
 end
 if s.phase=="rim_find" and w.atShop and w.paintable and w.rims then L.act(s,w,s.token,"arrive")
 elseif s.phase=="rim_shop" and w.garageVerified then L.act(s,w,s.token,"checkout") end
 local d=s.data
 local clock=d.clock or 0
 if s.phase~="idle" or s.result or w.recovering then self.over=nil;self.tipFrom=clock+M.tipRest;return end
 if #d.history>n then return end
 if self.outfit and w.witness then
  if require("inner_style").observe(s,w,w.witness,self.outfit,clock) then return end
 end
 -- The end of a finished job, a little while after its own last word.
 local last=d.history[#d.history]
 local who=last and last.who~="Playa" and not last.archived and
  ((last.id=="success" or tostring(last.id):match("^ride%.%a+%.success$") or tostring(last.id):match("^ride%.%a+%.fine$")) and last.who or tostring(last.id):match("^lin%.ending%.") and "Lin" or tostring(last.id):match("^favor%.(%a+)%.done$"))
 if who then
  if self.over~=last then self.over,self.overAt=last,clock+20
  elseif clock>=self.overAt then
   self.overAt=math.huge
   if require("inner_replay").close(s,w,s.id,who,true) then return end
  end
  if self.overAt~=math.huge then return end
 end
 if self:carNews(s,w,clock) then return end
 local T=require("inner_tips")
 local cds=w.counts and w.counts.cds
 if cds and P.allowed(s,w,"Aisha") then
  if d.cdHigh==nil then
   T.music(s,w,s.id,{confirmed=true,informed=true,count=cds,baseline=true})
   if cds>=10 then d.seen["song.AISHA_DFM.wma"]=d.seen["song.AISHA_DFM.wma"] or 1 end
  elseif cds>=10 and not d.seen["song.AISHA_DFM.wma"] then
   if T.music(s,w,s.id,{confirmed=true,informed=true,file="AISHA_DFM.wma",source="reward",owned=true}) then return end
  elseif T.music(s,w,s.id,{confirmed=true,informed=true,count=cds}) then return end
 end
 d.nextTip=d.nextTip or clock+240
 -- Not right behind somebody who just got out, and not into what two others are saying next to the player.
 if clock>=d.nextTip and clock>=(self.tipFrom or 0) and not self.hall:saying() then
  local World=require("inner_world")
  for i,r in ipairs(T.routes) do
   local id=World.tips[i]
   if self.world:open(id) and T.tip(s,w,s.id,i,{scene=r[2],available=true,finished=false,pastTutorial=w.tss02=="complete"}) then
    break
   end
  end
  d.nextTip=clock+M.tipGap
 end
end
-- What the player can answer while something other than a talk is going on.
function M:choices(s,w)
 local say=require("inner_playa").say
 local L=require("inner_lin")
 local token,level=s.token,s:level()
 local function reply(k,label) return {label or say(k,level),function() if not s:reply(w,k,token) then return "Expired choice" end end} end
 local function act(e,label) return {label,function() return L.act(s,w,token,e) end} end
 local f=s.phase
 local quit=s.token and Ride.quit(s,w,s.rider or s.caller or "Lin")
 if f=="opening" then return {reply("which"),reply("wreck"),reply("ride"),{"Leave It There",function() s:stop("left") return "Left it there" end}},"Lin" end
 if f=="offer" then
  local list={reply("accept")}
  if not s.question then list[2]=reply("details") end
  list[#list+1]=reply("later")
  return list,"Lin"
 end
 if f=="ride_offer" or f=="driving" and s.rider or s.job and f=="dropoff" then return Ride.choices(s,w) end
 if f=="driving" then
  local list={}
  if s.pausePoint and not s.choice then list={reply("talk"),reply("quiet","Stay Quiet")} end
  list[#list+1]=quit
  return list,"Lin | Ride"
 end
 if f=="rim_offer" then
  local list={}
  if not s.rim.asked then list[1]=act("ask",say("rim_ask",level)) end
  list[#list+1]=act("accept",say("rim_accept",level))
  list[#list+1]=act("later","Later")
  return list,"Lin | Rim Jobs"
 end
 if f=="pickup" or f=="dropoff" or f=="resolving" or f:match("^rim_") then return {quit},s.rider or "Lin" end
 if f=="dialing" or f=="preparing" then return {quit},(s.caller or "Lin").." | Calling" end
end
-- The goodbyes and the stone behind the church (inner_late.lua), and what the player's body does there.
function M:late(ctx,p,s,w,at,dt,free,car)
 local L=require("inner_late")
 L.w=w
 local V,crowd=self.hall.V,nil
 for _,h in ipairs(V and V.people or {}) do if h.o and h.d and h.d<L.crowd and h.mode~="gone" then crowd=true end end
 L.tick(s,w,dt,free,{at=at,foot=not car,crowd=crowd})
 if self.posed then
  self.posed=self.posed-dt
  if self.posed<=0 then self.posed=nil;self.guard:run("respects",self.F.stop_pose,ctx,p) end
 end
 local act=s.lateAct
 s.lateAct=nil
 if not act or car or not self.F.emote then return end
 -- Whatever this character has in memory right now, the best one first.
 for _,e in ipairs(M.respects[act]) do
  local ok=self.guard:run("respects",function() return self.F.emote(ctx,p,e[1],e[2],"done")=="done" or (self.F.posing or self.F.looping)~=nil end)
  if ok then
   if act=="pour" and self.F.looping and self.F.looping.name==e[2] then self.F.looping.once=true;return end
   self.posed=e[3];return
  end
 end
end
M.respects={stand={{"pose","mourn",9},{"pose","stand b",9}},kneel={{"pose","crouch",9},{"pose","mourn",9}},
 pour={{"action","react pour out",4},{"pose","forty drinking",7},{"pose","crouch",7}}}
-- Asking them along. face: they are standing here.
function M:rides(s,w,name,face)
 -- Somebody in a hospital bed wants one thing.
 if not face and require("inner_hospital").waiting(s,name) then return require("inner_hospital").rows(s,w,name) end
 if not Ride.open(s,w,name) then return {} end
 local Late=require("inner_late")
 if name=="Gat" and Late.angry(w) or (s.data.calledOff or {})[name] and s.data.calledOff[name]>(s.data.clock or 0) then return {{Ride.ask(s,name),function() return Late.noRide(s,w,name) end,does=face and "leave" or nil}} end
 if Late.off(s,name) then return {{Ride.ask(s,name),function() return Late.busy(s,"ride") end,does=face and "leave" or nil}} end
 -- On the way to something: they say so (inner_leave.lua).
 if face and w.leaving and w.leaving[name]=="work" and self.words then
  return {{Ride.ask(s,name),function() return self.words:refuse(name) end,does="leave"}}
 end
 local list={{Ride.ask(s,name),function() return Ride.offer(s,w,name,face) end,does="ride"}}
 if Jobs.open(s,w,name) then list[2]={Jobs.ask(s,name),function() return Jobs.offer(s,w,name,face) end,does="favor",work=true} end
 return list
end
-- What they know about work, face to face.
function M:leads(s,w,name)
 local rows={}
 require("inner_routes").rows(self,s,w,name,rows,true)
 return rows
end
-- Work for the crew, face to face: asked for, or cut in on while they were telling somebody else.
function M:crewWork(s,w,name)
 local T,h=require("inner_tasks"),self.hall.V:named(name)
 local rows=T.off(s,w,name)
 if #rows==0 then
  rows=T.rows(s,w,name,{boss=h and h.boss})
  if h and h.told then self.tasks.told=h.told end
  -- Or going out, the three of them. One thing is asked at a time.
  local O=require("inner_outing")
  if not s.taskAsk and not (h and h.boss) then
   local out=O.rows(s,w,name)
   if s.outAsk then rows=out else for _,r in ipairs(out) do rows[#rows+1]=r end end
  end
 end
 return rows
end
-- Extra rows on a contact's own page.
function M:extras(s,w,name)
 local rows={}
 local T=require("inner_tips")
 for _,row in ipairs(require("inner_briefs").rows(s,w,name)) do rows[#rows+1]=row end
 require("inner_routes").rows(self,s,w,name,rows)
 for _,row in ipairs(require("inner_favors").rows(s,w,name,P.award)) do row.work=true;rows[#rows+1]=row end
 local song=name=="Aisha" and s.data.askTrack
 if song then
  for i=1,3 do rows[#rows+1]={T.said(s,song,i),function() return T.reply(s,w,s.id,song,i) end} end
 end
 if name==require("inner_theft").who(s,w) then
  for _,row in ipairs(require("inner_theft").rows(s,w)) do row.work=true;rows[#rows+1]=row end
 end
 if name=="Lin" then
  for _,row in ipairs(require("inner_outing").phone(s,w,name)) do rows[#rows+1]=row end
  for _,row in ipairs(require("inner_repayment").rows(self,s,w,false)) do rows[#rows+1]=row end
  if require("inner_lin").available(s,w) then rows[#rows+1]={require("inner_playa").say("rim_ask",level),function() return require("inner_lin").offer(s,w) end} end
 end
 for _,row in ipairs(require("inner_tasks").off(s,w,name)) do rows[#rows+1]=row end
 for _,row in ipairs(self:rides(s,w,name)) do rows[#rows+1]=row end
 -- The phone makes a talk of it (inner_call.lua). Without the phone it only asks them to come along.
 local Call=require("inner_call")
 if Call.can(s,w,name) then rows[#rows+1]={"Call "..name,function() return Call.come(s,w,name) end} end
 return rows
end
-- What the outing in progress asks for now, or nil: goal and key are told once, low on the screen
-- (inner_notice.lua). part and label, timer and count stay in the panel, slot keeps room for a bonus.
function M:status(s)
 local f=s.phase
 if s.job and (f=="driving" or f=="dropoff") then return Jobs.status(s,self.w) end
 local r=s.rim
 local clock=Screen.clock
 if f=="rim_shop" then
  if r.chain then return {goal="Get up to three things done, 30% off",key="30% off"} end
  local needs={}
  if not r.paintDone then needs[#needs+1]="paint" end
  if not r.rimsDone then needs[#needs+1]="rims" end
  if r.nitrous and not r.nitrousDone then needs[#needs+1]="nitrous" end
  local todo=table.concat(needs," and ",math.max(1,#needs-1))
  if #needs==3 then todo=needs[1]..", "..todo end
  return #needs>0 and {goal="Get the "..todo.." done",key=needs} or {goal="Leave Rim Jobs",key="Rim Jobs"}
 end
 local name=s.rider or "Lin"
 local where=Ride.where(s)
 if f=="pickup" then
  if s.walkOut then return {goal="Get in a car with "..name,key=name} end
  return {goal="Pick up "..name.." at "..(s.withGuest and "the church" or where),key=name}
 end
 if f=="rim_find" then return {goal="Take the car to Rim Jobs",key="Rim Jobs"} end
 if f=="rim_pickup" then return {goal="Pick up Lin at the Ultor Dome",key="Lin"} end
 if f=="dropoff" and s.back then
  if s.shopBack then where="Rim Jobs" end
  return {goal="Bring "..name..(s.drop and " to " or " back to ")..where,key=Screen.keyword(where),part=not s.bed and 0 or nil}
 end
 if f=="dropoff" then return {goal="Bring "..name..(s.drop and " to " or " back to ")..where,key=Screen.keyword(where),part=(s.score or 0)/100} end
 if f=="rim_drop" then return {goal="Bring Lin back to the Ultor Dome",key="Ultor Dome",part=(r.score or 0)/100} end
 local keep={goal="Keep "..name.." entertained",key=name,slot=true}
 if f=="driving" then
  keep.part=s.score/100
  local wish=require("inner_wish").status(s,self.w)
  if wish then return wish end
  keep.timer=clock(require("inner_circle").duration+(s.extra or 0)-s.elapsed)
  if s.back then keep.goal,keep.key,keep.timer,keep.slot="Bring "..name.." back to "..where,Screen.keyword(where),nil,nil
  elseif s.out then keep.timer,keep.slot=nil,nil;keep.goal,keep.key="Pull over and let "..name.." out",name end
  return keep
 elseif f=="rim_drive" then
  keep.goal,keep.key="Keep Lin entertained","Lin"
  keep.part,keep.timer=r.score/100,clock(require("inner_lin").seconds-r.time)
  return keep
 end
 -- Work for the crew. A panel only when there is something to count.
 local task=s.task and require("inner_tasks").status(s,self.w)
 if task then
  task.name=s.task.name
  task.bare=not (task.timer or task.count or task.part) or nil
  return task
 end
 -- Lin's car: only the objective, there is nothing to count.
 local theft=s.data and self.w and require("inner_theft").status(s,self.w)
 if theft then
  local j=s.data.theftJob
  theft.name=require("inner_theft").who(s)
  theft.timer=j.seconds and clock(j.seconds)
  theft.bare=not theft.timer
  if j.variant=="wired" and j.seconds then theft.part=math.min(1,(j.strain or 0)/100);theft.label="Bomb" end
 end
 return theft
end
-- Whether the panel is up now, also behind the menu: the health bars of the GTA VI HUD make room for it.
function M:outing(s)
 local t=s~=nil and self:status(s)
 return t and not t.bare or s~=nil and self.favor~=nil
end
-- Three lists for the screen (inner_screen.lua), each of them nil when there is nothing: the mission
-- panel, low in the middle whoever can be talked to with what is being said, and an objective.
-- button is the key or pad button that talks. taken: the game shows a notice of its own right now.
-- look: what kind of buttons those are (inner_choice.lua). talk: a talk is on, {who, what is said}.
function M:hud(s,measure,button,dt,taken,look,talk)
 local who,said=self.hall:saying()
 if s.rider and s.rideLine and (s.phase=="driving" or s.phase=="dropoff" or s.back or s.job) and s.elapsed<(s.lineUntil or 0) then who,said=s.rider,s.rideLine
 -- What was asked stays under its answers.
 elseif s.phase=="driving" and s.rideQ and not s.out and not (self.w and self.w.apart) and Ride.window(s) then who,said=s.rider,s.rideQ.text end
 if self.word and not said then who,said=self.word.who,self.word.text end
 local q=not said and (require("inner_outing").window(s) or require("inner_late").window(s) or require("inner_shore").window(s))
 if q then who,said=q.who,q.text end
 -- While somebody is talked to, nobody else puts words in between.
 local other=self.visitPage and self.talkTo and self.hall.V and self.hall.V:get(self.talkTo)
 if other and who~=other.name then who,said=nil,nil;if self.subtitle and self.subtitle.who~=other.name then self.subtitle:clear() end end
 if talk and talk[2] then who,said=talk[1],talk[2] end
 self.subtitle=self.subtitle or require("inner_subtitle").new()
 local solid
 who,said,solid=self.subtitle:tick(who,said,dt)
 local low=Screen.low(self.talk and button and {name=self.talk.name,button=button,look=look},who,said,measure,solid)
 local t=self:status(s)
 local down=not t and self.failed
 self.notice=self.notice or require("inner_notice").new()
 local c=self.notice:tick(t and t.goal or down and down.name.." went down. The favor is off." or nil,t and t.key or down and down.name or nil,dt or 0,taken,t and t.once)
 local goal=c and Screen.notice(c.text,c.key,c.alpha,measure)
 if not t or t.bare then
  -- A favor just taken, or one more of what somebody asked for.
  local f=self.favor
  return f and Screen.panel({title=Screen.title("favor",f.name),count=f.text},measure) or nil,low,goal
 end
 local now=s.rim or s
 local left=now.flash or 0
 return Screen.panel({title=Screen.title((s.job or t.name or s.phase:sub(1,4)=="rim_") and "favor" or "ride",t.name or s.rider or "Lin"),
  part=t.part,label=t.label,health=t.health,timer=t.timer,count=t.count,slot=t.slot,
  bonus=left>0 and now.bonus and {text=now.bonus,alpha=math.min(1,left/.6,(now.flashAge or 1)/.15)} or nil},measure),low,goal
end
-- A mission or a scene takes over: our people go before its cast arrives.
function M:clear(ctx,p,keep)
 self:resetDrive()
 self.activeCaller=nil
 self.tipRoute=nil
 require("inner_repayment").reset(self)
 self.F.innerDots=nil;self.follow=nil;self.mechanic=nil;self.repay=nil
 self.hall:clear()
 self.crew:clear(ctx,p,keep)
 self.tags:clear(ctx)
 self.screen:finish(ctx)
 self:unpin(ctx)
 self.theft:leave()
 self.tasks:leave(ctx)
 self.voxel:leave(ctx,p)
 self.jobs:leave(ctx,p)
 self.favor,self.notice=nil,nil
 self.talk=nil
end
function M:stop()
 self:resetDrive()
 self.tipRoute=nil
 require("inner_repayment").reset(self)
 self.crew.fade=nil
 self.theft:leave()
 self.tasks:leave()
 self.voxel:leave()
 self.jobs:leave()
 self.favor=nil
 self.F.innerDots=nil;self.follow=nil;self.mechanic=nil;self.repay=nil
 self.hall:pause()
 for i=#self.crew.list,1,-1 do self.crew:release(self.crew.list[i].id) end
 self.talk=nil
end
return M
