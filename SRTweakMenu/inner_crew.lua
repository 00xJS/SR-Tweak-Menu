-- The people Inner Circle puts in the world, and nobody else. Each one is made for one
-- reason, is checked by handle before every use, and leaves through one door: release().
-- Requests are only noted here. The work is done in tick(), which has the game's context.
local M={}
local Trip=require("inner_trip")
local Voice=require("own_voice")
M.__index=M
local DISMISS=0x82449030      -- (leader, follower): one follower goes, with their own stats back
local LEADER,HEALTH=4128,1912
M.near,M.lost=75,190    -- metres from a pick-up spot to be put there, and to be taken back
M.join,M.leave,M.gone=6,45,60 -- seconds to join, seconds to walk off, metres to be out of sight
M.away={9,18}  -- seconds on the way after a call
M.patience=60  -- after that they turn up without waiting for a quiet moment
M.models={
 RollerContact={{"WR_X_M_Thug1-01"},"unarmed"},
 Julius={{"TS_B_M_Julius"},"magnum"},Gat={{"TS_A_M_JohnnyGat"},"desert_eagle_gold"},
 Troy={{"TS_W_M_Troy-01"},"glock"},Dex={{"TS_B_M_Dex-01"},"beretta"},Lin={{"TS_A_F_Lin"},"beretta"},
 -- After vk02 the city thinks she is dead, so she does not go out as herself.
 Aisha={{"VK_B_F_Aisha","VK_B_F_Aisha-Disguise"},"beretta"}
}
function M.new(G,F,log)
 return setmetatable({G=G,F=F,log=log or function() end,list={},serial=0,seen={},cursor=0,defs={}},M)
end
local function object(self,handle)
 if handle and self.F.people.alive(handle) then
  return wml.read_u32(self.G.OBJECTS+12+(handle&0xFFFF)*16)
 end
end
function M:get(id)
 for i,a in ipairs(self.list) do if a.id==id then return a,i end end
end
function M:object(id) local a=self:get(id);return a and object(self,a.handle) end
-- kind: "call" is on the way for a while, then the screen goes black for a moment and they are with you, "ride" waits at a spot until you pick them up,
-- "guest" stands at a spot to talk. at={x,y,z}. Returns an id, or nil when refused.
function M:want(name,kind,at,look)
 if not M.models[name] or (kind~="call" and not at) then return end
 if #self.list>=4 or not self:absent(name) then return end
 self.serial=self.serial+1
 local a={id="crew"..self.serial,name=name,kind=kind,at=at,look=look or 1,phase="wanted",time=0}
 -- How long they are on the way.
 if kind=="call" then a.due=M.away[1]+(M.away[2]-M.away[1])*math.random() end
 self.list[#self.list+1]=a
 return a.id
end
function M:valid(id)
 local a=self:get(id)
 return a~=nil and (a.phase=="enroute" or a.phase=="wanted" or a.phase=="coming" or a.phase=="placed" or a.phase=="joining" or a.phase=="with" or a.phase=="away")
end
function M:joined(id) local a=self:get(id);return a~=nil and a.phase=="with" end
-- The player stopped for them: from now on they follow.
function M:pickup(id)
 local a=self:get(id)
 if a and a.phase=="placed" then a.phase,a.time,a.sent="joining",0,nil end
end
-- A called companion is an ordinary follower from here on. We only remember who they are.
function M:transfer(id) local a=self:get(id);if a then a.free=true end end
function M:release(id)
 local a,i=self:get(id)
 if not a or a.phase=="leaving" then return end
 -- (gone: the dark moment they were coming in may still be ahead)
 -- Called off while the screen goes dark for them: the picture comes straight back.
 if a.phase=="coming" and a.dark then self.callOff=a.dark end
 if not a.handle then a.phase="gone";table.remove(self.list,i) else a.phase,a.time="leaving",0 end
end
-- Let go, but still standing there: they stay after all.
function M:keep(id)
 local a=self:get(id)
 if a and a.phase=="leaving" and a.handle then a.phase,a.time,a.left,a.start,a.exitAsked="placed",0,nil,nil,nil end
end
-- Model slots, party room. Reasons, or nil when somebody can be brought in.
function M:full(p,joining)
 local n=self.F.people.models()
 if self.F.model and self.F.model.ref then n=n+1 end
 if n>=self.F.people.most then return "too many people around" end
 if joining and wml.read_u32(p+self.G.PARTY_COUNT)>=math.min(10,self.limit and self.limit(p) or 10) then return "party full" end
end

-- Who of the six is already in the world, ours or the game's. A few hundred slots at a time.
function M:look(ctx)
 local G=self.G
 if not self.ready then
  for name,m in pairs(M.models) do
   for _,model in ipairs(m[1]) do
    local def=G.call(ctx,G.MODEL_LOOKUP,{G.cstr(ctx,model,0),0})
    if G.pointer_ok(def) then self.defs[def]=name else self.log("[IC] unknown model "..model) end
   end
  end
  self.ready=true
 end
 for _=1,256 do
  local obj=wml.read_u32(G.OBJECTS+12+self.cursor*16)
  if obj~=0 and G.pointer_ok(obj) and wml.read_u32(obj+72)==1 and obj~=G.player() then
   local name=self.defs[wml.read_u32(obj+G.HUMAN_DEF)]
   if name and wml.read_f32(obj+HEALTH)>0 then
    self.pass=self.pass or {};self.pass[name]=wml.read_u32(obj+68)
    -- The mission brings in its own one after all: the one who was called makes room.
    for _,a in ipairs(self.list) do
     if a.backup and a.name==name and a.handle and a.handle~=wml.read_u32(obj+68) then a.double=true end
    end
   end
  end
  self.cursor=self.cursor+1
  if self.cursor>=4096 then
   self.cursor=0
   self.seen,self.pass,self.known=self.pass or {},nil,true
  end
 end
end
-- Nobody by that name is loaded anywhere, as far as a full look can tell.
function M:absent(name)
 if not self.known or self.seen[name] or self.pass and object(self,self.pass[name]) then return false end
 for _,a in ipairs(self.list) do if a.name==name then return false end end
 return true
end
local function team(self,ctx,obj,p)
 local G=self.G
 local id=p and wml.read_u32(p+232) or G.call(ctx,G.TEAM_LOOKUP,{G.cstr(ctx,"Civilian",1)})
 if id~=0xFFFFFFFF then wml.write_u32(obj+232,id) end
end
-- The same way Spawn Person makes somebody: a scripted character.
local function place(self,ctx,p,a)
 local G=self.G
 local def=G.call(ctx,G.MODEL_LOOKUP,{G.cstr(ctx,M.models[a.name][1][a.look] or M.models[a.name][1][1],0),0})
 if not G.pointer_ok(def) then return end
 local px,_,pz=G.vec(p+20)
 local yaw=a.at[4] or math.atan(px-a.at[1],pz-a.at[3])
 local s,c=math.sin(yaw),math.cos(yaw)
 -- A place that was measured is used as it is.
 local pos=G.floats(ctx,{a.at[1],a.at[2]+(a.at[4] and .06 or .2),a.at[3],0},0)
 local rows=G.floats(ctx,{c,0,-s,0,1,0,s,0,c},16)
 if not a.at[4] then G.call(ctx,G.NUDGE_SPOT,{pos}) end
 local obj=G.call(ctx,G.HUMAN_CREATE,{0,2,def,pos,rows,255,0,0},nil,{{84,4,0},{94,2,8},{103,1,0}})
 if not G.pointer_ok(obj) or obj==p or not self.F.people.alive(wml.read_u32(obj+68)) then return end
 -- One of the Saints is on the player's side from the first moment, or homies shoot at them.
 team(self,ctx,obj,a.name~="RollerContact" and p or nil)
 return self.F.people.keep(ctx,obj)
end
local function distance(G,p,obj)
 local x,y,z=G.vec(p+20)
 local u,v,w=G.vec(obj+20)
 return math.sqrt((x-u)^2+(y-v)^2+(z-w)^2)
end
M.distance=distance
local function forget(self,i,why)
 local a=table.remove(self.list,i)
 -- A partial scan can otherwise re-publish a dismissed backup after the next checkpoint.
 if a.backup and a.handle and not object(self,a.handle) then
  if self.seen and self.seen[a.name]==a.handle then self.seen[a.name]=nil end
  if self.pass and self.pass[a.name]==a.handle then self.pass[a.name]=nil end
 end
 if a.transport then require("inner_backup").release(self,a) end
 for j=#self.F.guards_joining,1,-1 do
  if self.F.guards_joining[j].handle==a.handle then table.remove(self.F.guards_joining,j) end
 end
 if why then self.log("[IC] "..a.name.." "..why) end
end
local function dismiss(self,ctx,p,obj)
 if wml.read_u32(obj+LEADER)==wml.read_u32(p+68) and wml.read_u32(p+68)~=0 then
  self.G.call(ctx,DISMISS,{p,obj})
 end
end
M.part=dismiss -- for a special favor: out of the party for a moment, and still ours (phase "away")
-- Somebody who was called. o={still,stars,car}: how the player is doing (inner_field).
local function arrive(self,ctx,p,a)
 local F=self.F
 if a.backup then a.phase="failed";return end
 local before=#F.guards_joining
 local m=M.models[a.name]
 F.spawn_guard(ctx,p,{m[1][a.look] or m[1][1],a.name,m[2]})
 local j=F.guards_joining[before+1]
 a.time=0
 if j then a.handle,a.phase,a.sent=j.handle,"joining",true;j.quiet=true
 else a.phase="failed" end
end
-- She keeps her head down: no gun, and she goes for nobody, whoever the player is after.
M.calmOnes={Aisha=true}
M.women={Lin=true,Aisha=true}
local function lowKey(self,ctx,a,obj)
 local was=wml.read_u8(obj+3697)
 if was&0x70~=0 then wml.write_u8(obj+3697,was&~0x70) end
 if self.body then self.body:strip(ctx,obj) end
end
local function onFoot(G,obj)
 local h=wml.read_u32(obj+G.P.VEHICLE)
 return h==0 or h==0xFFFFFFFF or wml.read_u8(obj+G.P.VEHICLE_BYTE)&16~=0
end
-- Gone at once, without a farewell: somebody who ended up in a wrong place.
function M:remove(ctx,id,why)
 local a,i=self:get(id)
 if not a then return end
 Trip.clear(self,ctx,a)
 if a.handle then self.F.people.destroy(ctx,a.handle) end
 forget(self,i,why)
end
-- busy: a mission, a scene or a menu screen has the game. Nobody is made then.
-- (Troy's is this mod's own set: patch.lua, TROY_SET)
local churchStyles={Aisha="PFL1",Lin="GFL1",Gat="GML1",Dex="GML1",Julius="GHL1",Troy="SRT_Troy"}
local function guestStyle(self,ctx,a,o)
 local G,F=self.G,self.F
 if not o or not F.style_entry or not G.ANIM_OWNER or not G.OWNER_SET or not self.body or not self.body.guard then return end
 local code=churchStyles[a.name]
 if not code or a.phase=="placed" and a.kind=="guest" and a.walkSet then return end
 if self.body.lent and self.body.lent[o] then return end
 local owner=wml.read_u32(o+G.ANIM_OWNER)
 if not G.pointer_ok(owner) then return end
 local addr=owner+G.OWNER_SET
 local current=wml.read_u32(addr)
 if a.kind=="guest" and a.phase=="placed" and not a.walkSet and G.pointer_ok(current) then
  self.body.guard:run("stroll",function()
   local set=F.style_entry(ctx,code)
   if not G.pointer_ok(set) then return false end
   a.walkSet={owner=owner,old=current,set=set,handle=a.handle}
   wml.write_u32(addr,set)
   return true
  end)
 elseif a.walkSet then
  local b=a.walkSet
  if owner==b.owner and b.handle==a.handle and current==b.set then wml.write_u32(addr,b.old) end
  a.walkSet=nil
 end
end
-- Aisha was at the church as herself. Nobody outside may see her, so she changes first: a word, a few steps towards the
-- armory, and after a dark moment she is back in the hat. True while that goes on.
M.changing={start=2.6,most=12}
M.changeWords={"Give me a minute. I gotta change.","Hold on. I can't go out there like this.",
 "One minute, baby. Let me find the hat.","Don't leave without me. I gotta go be nobody again."}
local function change(self,ctx,p,a,obj,dt,busy)
 local c=a.change
 if busy then return true end
 if not c.time then
  c.time=0
  a.sent,a.time=nil,0
  if self.say then self.say(a.name,M.changeWords[c.level or 1]) end
  if self.body then
   self.body.who=a.name
   local to=require("inner_rooms").stations.gunrug
   local x,y,z=self.G.vec(obj+20)
   if math.abs(y-to.y)<1.2 and (x-to.x)^2+(z-to.z)^2<900 then self.body:walk(ctx,obj,to.x,to.y,to.z,1) end
  end
 end
 c.time=c.time+dt
 a.time=0
 if c.done or c.time>M.changing.most then
  if not c.done and not c.dark then self.log("[IC] Aisha comes along as she is: the screen was busy") end
  if c.dark and not c.done and c.time<=M.changing.most+4 then return true end
  a.change=nil
  return false
 end
 if c.dark or c.time<M.changing.start or not self.screen then return true end
 c.dark=self.screen:start(ctx,{out=.5,hold=1.2,back=.6,run=function(k)
  local q=self.G.player()
  local o=object(self,a.handle)
  if a.phase~="joining" or a.change~=c or q==0 or not o then return end
  c.done=true
  if self:full(q) then return end
  local x,y,z=self.G.vec(o+20)
  local old,at,look=a.handle,a.at,a.look
  a.at,a.look={x,y,z},2
  local made=place(self,k,q,a)
  a.at=at
  if made then
   a.handle,a.voiced,a.walkSet=made,nil,nil
   self.F.people.destroy(k,old)
   self.log("[IC] Aisha changed clothes")
  else a.look=look;self.log("[IC] Aisha could not change clothes") end
 end}) or nil
 return true
end
function M:tick(ctx,p,dt,busy)
 local G,F=self.G,self.F
 if p==0 then return end
 self:look(ctx)
 if self.callOff then
  if self.screen and self.screen.on==self.callOff then self.screen:finish(ctx) end
  self.callOff=nil
 end
 for i=#self.list,1,-1 do
  local a=self.list[i]
  a.time=a.time+dt
  local obj=object(self,a.handle)
  if obj and a.kind~="vendor" then
   if not busy and (a.kind=="guest" or a.walkSet) then guestStyle(self,ctx,a,obj) end
   local wrong,whose=Voice.keep(G,obj)
   if wrong and not a.voiced then a.voiced=true;self.log("[IC] "..a.name.." has their own voice back: "..whose) end
  end
  if a.beacon and (a.phase~="placed" or not obj or wml.read_f32(obj+HEALTH)<=0) then Trip.clear(self,ctx,a) end
  if a.kind=="ride" and (a.phase=="wanted" or a.phase=="placed") then
   -- Somebody waiting far away is not put there until the street around them is loaded.
   local x,_,z=G.vec(p+20)
   local d=math.sqrt((x-a.at[1])^2+(z-a.at[3])^2)
   if a.phase=="wanted" and d>M.near then a.time=0;goto next end
   if a.phase=="placed" and d>M.lost then
    Trip.clear(self,ctx,a)
    F.people.destroy(ctx,a.handle)
    a.handle,a.phase,a.time=nil,"wanted",0
    goto next
   end
   -- The game unloaded them, after a jump across the city for one. Dead people are still there to be looked at: this is
   -- nobody's loss, so they are put back (log of 2026-12-28: "Troy, pickup: lost actor (0 s)").
   if a.phase=="placed" and a.handle and not obj and (a.vanished or 0)<3 then
    a.vanished=(a.vanished or 0)+1
    Trip.clear(self,ctx,a)
    F.people.release(ctx,a.handle)
    a.handle,a.phase,a.time,a.voiced,a.walkSet=nil,"wanted",0,nil,nil
    self.log("[IC] "..a.name.." was unloaded while waiting: put back")
    goto next
   end
  end
  if a.backup and (self.resetBackup or self.separate and a.backup=="wr06" and a.name=="Gat") then
   if obj then dismiss(self,ctx,p,obj);self:remove(ctx,a.id,self.resetBackup and "retry" or "separated")
   else if a.handle then F.people.release(ctx,a.handle) end;forget(self,i,"retry") end
  elseif a.double then
   if obj then dismiss(self,ctx,p,obj) end
   self:remove(ctx,a.id,"is in the mission already")
  elseif a.handle and (not obj or wml.read_f32(obj+HEALTH)<=0) then
   if not obj then F.people.release(ctx,a.handle) end
   self.fell=a.id
   if obj and a.kind~="vendor" and a.kind~="guest" then self.downed={name=a.name,handle=a.handle,free=a.free} end
   forget(self,i,"is gone")
  elseif a.phase=="enroute" then
   if not self.fight and self.running==a.backup then
    a.time=a.time-dt
    a.pause=(a.pause or 0)+dt
    if a.pause>60 then self:remove(ctx,a.id,"arrival timeout") end
   elseif not require("inner_backup").drive(self,ctx,p,a,obj) then self:remove(ctx,a.id,"arrival interrupted") end
  elseif a.phase=="wanted" then
   if a.time>(a.backup and require("inner_backup").patience or a.kind=="call" and M.patience+40 or 30) then forget(self,i,"was never placed")
   elseif a.backup then
    if self.fight and a.time>=a.due and not self:full(p,true) then
     a.due=a.time+2
     if self.seen[a.name] or self.pass and object(self,self.pass[a.name]) then forget(self,i,"already present")
     elseif not require("inner_backup").dispatch(self,ctx,p,a,place) and a.transport then self:remove(ctx,a.id,"arrival failed") end
    elseif not self.fight and not self.running then forget(self,i,"mission ended") end
   elseif not busy and (a.kind~="call" or a.time>=a.due and (self.calm or a.time>=M.patience)) then
    local why=self:full(p,a.kind=="call")
    if why then forget(self,i,"not placed: "..why)
    elseif a.kind=="call" then
     a.phase,a.time="coming",0
     -- Black, and when the picture is back they are there: in the car, if the player sits in one.
     local dark=self.calm and self.screen and self.screen:start(ctx,{out=.5,hold=2.2,back=.6,run=function(c)
      local q=G.player()
      if a.phase=="coming" and q~=0 then a.board=(G.vehicle_object(q));arrive(self,c,q,a) end
      -- Two who come together come in the same dark moment.
      for _,b in ipairs(self.list) do
       if q~=0 and a.group and b~=a and b.group==a.group and b.phase=="wanted" and not self:full(q,true) then b.phase,b.time="coming",0;arrive(self,c,q,b) end
      end
     end})
     if not dark then arrive(self,ctx,p,a) else a.dark=self.screen.on or true end
    else
     a.handle=place(self,ctx,p,a)
     if a.handle then a.phase,a.time="placed",0;self.log("[IC] "..a.name.." placed for "..a.kind)
     else forget(self,i,"could not be placed") end
    end
   end
  elseif a.phase=="coming" then
   if a.time>5 then arrive(self,ctx,p,a) end
  elseif a.phase=="failed" then forget(self,i,"could not be placed")
  elseif a.phase=="placed" and not busy then
   Trip.passenger(self,ctx,a)
  elseif a.phase=="joining" and a.change and change(self,ctx,p,a,obj,dt,busy) then goto next
  elseif a.phase=="joining" then
   if busy then a.time=a.time-dt end   -- nobody can be let in meanwhile
   if not a.sent then
    a.sent=true
    team(self,ctx,obj,p)
    F.guards_joining[#F.guards_joining+1]={handle=a.handle,tries=0,name=a.name,quiet=true}
   end
   if wml.read_u32(obj+LEADER)==wml.read_u32(p+68) then
    a.phase,a.time="with",0
    self.log("[IC] "..a.name.." joined")
    -- Still dark: they are in the seat next to the player when it is not.
    if a.board and self.board and wml.read_u32(p+self.G.P.VEHICLE)~=0 then self.board(ctx,obj,a.board) end
    a.board=nil
   elseif a.time>(a.hold or M.join) then self:release(a.id) end
  elseif a.phase=="with" then
   if M.calmOnes[a.name] and not busy then
    if a.group and a.group.duo or a.trained then
     if not a.armedOnce and self.body and not self.body:armed(obj) then
      a.armedOnce=true
      self.body:arm(ctx,obj,M.models[a.name][2])
     end
    else lowKey(self,ctx,a,obj) end
   end
   -- Sent home by the player, or by the game.
   if wml.read_u32(obj+LEADER)~=wml.read_u32(p+68) then
    if a.free then self.lostOne={name=a.name,d=distance(G,p,obj)} end
    self:release(a.id)
   end
  elseif a.phase=="leaving" then
   if not a.left then
    a.left=true
    for j=#F.guards_joining,1,-1 do
     if F.guards_joining[j].handle==a.handle then table.remove(F.guards_joining,j) end
    end
    dismiss(self,ctx,p,obj)
    team(self,ctx,obj,a.name~="RollerContact" and p or nil)
   -- The button that sends the party home also takes along a Saint who stands close (clip 6 of 2026-12-25: sent home,
   -- she got back in, twice).
   elseif wml.read_u32(p+68)~=0 and wml.read_u32(obj+LEADER)==wml.read_u32(p+68) then
    dismiss(self,ctx,p,obj)
    a.exitAsked,a.back=nil,a.time
   end
   if a.cancelFade and not busy and not self.fade and onFoot(G,obj) then
    a.cancelFade=nil
    if distance(G,p,obj)<35 then self.fade={id=a.id,time=0} end
   end
   if a.farewell and not busy and not a.exitAsked and a.time-(a.back or 0)<2 and not onFoot(G,obj) then
    a.exitAsked=true
    Trip.exit(self,ctx,obj)
   end
   local far=distance(G,p,obj)
   if a.farewell and not busy and a.time<10 and far<14 and onFoot(G,obj) then
    local x,y,z=G.vec(obj+20)
    if not a.start then
     local u,_,v=G.vec(p+20)
     a.start={x,z,a.time}
     local len=math.max(.5,math.sqrt((x-u)^2+(z-v)^2))
     if self.body and M.women[a.name] then self.body:stroll(ctx,obj) end
     if self.body then self.body:walk(ctx,obj,x+6*(x-u)/len,y,z+6*(z-v)/len,1) end
    elseif a.time-a.start[3]>1.2 and ((x-a.start[1])^2+(z-a.start[2])^2>1 or a.time-a.start[3]>3) then
     a.farewell=nil
     if (a.rimFade or self:visible(p,obj)) and not self.fade then
      self.fade={id=a.id,time=0}
     end
    end
   end
   -- Whoever goes home from the church on foot or by car (inner_leave.lua) does it for as long as anybody looks.
   local gone=far>M.gone or a.time>M.leave and not self:visible(p,obj)
   if a.out then gone=far>M.lost*.65 or far>(a.drives and 45 or 25) and not self:visible(p,obj) end
   if gone and not (a.rimFade and a.time<9) then
    F.people.destroy(ctx,a.handle)
    forget(self,i,"left")
   end
  end
  ::next::
 end
 self.resetBackup,self.separate=nil,nil
end
-- Begin only from a clear screen. inner_fade.lua owns both halves of the fade.
function M:transition(ctx,dt,safe)
 local f=self.fade
 if not f then return end
 if not safe then self.fade=nil;return end
 if f.time==0 then
  if dt<=0 then return end
  if not self.screen or not self.screen:start(ctx,{out=.5,hold=.4,back=.45}) then self.fade=nil;return end
 end
 f.time=f.time+dt
 -- A script can return successfully without doing anything. Require a visible
 -- transition and the game's own black frame. Otherwise leave the normal walk-off alone.
 local amount=wml.read_f32(0x8370D1A4)
 if amount>0 and amount<1 then f.started=true end
 if f.time>1.5 then self.fade=nil;return end
 if f.started and amount>=1 then
  self.fade=nil
  local a,i=self:get(f.id)
  local obj=a and self:object(a.id)
  if obj and a.phase=="leaving" and onFoot(self.G,obj) then
   self.F.people.destroy(ctx,a.handle);forget(self,i,"departed")
   -- Both passengers are leaving together. Only take the other one on the same black frame.
   if a.departure then
    for j=#self.list,1,-1 do
     local b=self.list[j]
     if b.phase=="leaving" and b.departure==a.departure then
      local other=self:object(b.id)
      if other and onFoot(self.G,other) then self.F.people.destroy(ctx,b.handle);forget(self,j,"departed") end
     end
    end
   end
  end
 end
end
-- In front of the camera, near enough to notice.
function M:visible(p,obj)
 local G=self.G
 local x,_,z=G.vec(p+20)
 local u,_,w=G.vec(obj+20)
 return self:ahead(x,z,u,w)
end
function M:ahead(x,z,u,w)
 local fx,fz=wml.read_f32(self.G.CAMERA+104),wml.read_f32(self.G.CAMERA+112)
 local dx,dz=u-x,w-z
 local d,n=math.sqrt(dx*dx+dz*dz),math.sqrt(fx*fx+fz*fz)
 if d<4 or n<.01 then return true end
 return d<120 and (dx*fx+dz*fz)/(d*n)>.35
end
-- A mission or a scene is starting: everybody we made goes at once, so the story never
-- meets a second copy of its own cast. keep: whoever was called during this one stays (inner_backup.lua).
function M:others(keep)
 for _,a in ipairs(self.list) do if not a.backup or a.backup~=keep then return true end end
 return false
end
function M:clear(ctx,p,keep)
 self.fade=nil
 for i=#self.list,1,-1 do
  local a=self.list[i]
  if a.backup and a.backup==keep then goto kept end
  local obj=object(self,a.handle)
  Trip.clear(self,ctx,a)
  if obj then
   if p and p~=0 then dismiss(self,ctx,p,obj) end
   self.F.people.destroy(ctx,a.handle)
  elseif a.handle then self.F.people.release(ctx,a.handle) end
  forget(self,i,"cleared")
  ::kept::
 end
end
-- The world itself is gone. Nothing can be called on it; the handles are simply dropped.
function M:drop()
 self.fade=nil
 for i=#self.list,1,-1 do self.list[i].transport=nil;forget(self,i) end
 self.seen,self.pass,self.known,self.cursor={},nil,false,0
end
return M
