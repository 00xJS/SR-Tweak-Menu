local lines=require("inner_dialogue")
local Ride=require("inner_rides")
-- call: the trust it takes before somebody comes along because the player asked. again: seconds of play
-- before the same person can be called once more.
local M={call=3,again=600,duration=150, threshold={30,75}, chance={0,.65,.85,1}}
local S={}
S.__index=S
local function copy(t)
 if type(t)~="table" then return t end
 local out={}
 for k,v in pairs(t) do out[k]=copy(v) end
 return out
end
function M.new(session,save,adapter,snapshot)
 assert(session and save and adapter)
 if snapshot then assert(snapshot.version==1 and snapshot.save==save) end
 local data=snapshot and copy(snapshot) or {version=1,save=save,history={},seen={},awards={},trust=0}
 if not snapshot then data.storySeed=adapter.storySeed end
 return setmetatable({id=session,data=data,api=adapter,phase="idle",serial=0,cleanups=0},S)
end
function S:snapshot() return copy(self.data) end
function S:unlocked()
 return (self.data.seen.welcome or 0)>0
end
function S:level(name)
 if name and name~="Lin" then
  if (self.data.finales or {})[name]==true then return 4 end
  local points=(self.data.contacts or {})[name] or 0
  if points>=M.threshold[2] then return 3 end
  return points>=M.threshold[1] and 2 or 1
 end
 if self.data.finale then return 4 end
 if self.data.trust>=M.threshold[2] then return 3 end
 return self.data.trust>=M.threshold[1] and 2 or 1
end
local function free(w)
 return w and w.single==true and w.free==true and w.replay==false and w.forced==false and w.tss01=="complete"
end
local function Homie() return require("inner_homie") end
local function eligible(s,w)
 return require("inner_progress").allowed(s,w,"Lin")
end
-- One of a pair that fits the story, either one when the story has not been read yet.
local function told(self,who,id,pair)
 return self.world and require("inner_facts").pick(self,self.world,who,id,pair) or require("inner_variants").pick(self,id,pair[1],pair[2])
end
-- Whoever is on the line, for a call to somebody other than Lin.
local function phoned(self,key)
 local who=self.caller
 local pair=require("inner_calls")[who][key][self:level(who)]
 local id="call."..who.."."..key
 local d=self.data
 d.seen[id]=(d.seen[id] or 0)+1
 local text=told(self,who,id..self:level(who),pair)
 -- They are standing here: that is plain to see, and nothing pops up about it (2.6.183).
 if key=="joined" and self.api.say then return end
 table.insert(d.history,{id=id,who=who,text=text,attempt=self.attempt or self.token})
end
-- "Be there soon", before anybody is there.
local function coming(self,name,w)
 local pair=require("inner_calls")[name].coming[math.max(3,self:level(name))]
 if w.byChurch then
  pair=w.atChurch and w.atChurch[name] and {"I'm coming outside. Give me a second.","I'll be right outside in a minute."}
    or {"I'm close. Stay there.","I'm not far. Give me a minute."}
 end
 local id="call."..name..".coming"
 local d=self.data
 d.seen[id]=(d.seen[id] or 0)+1
 table.insert(d.history,{id=id,who=name,text=told(self,name,id..self:level(name),pair),attempt=self.token,channel="call",read=true})
end
function S:record(key,player)
 if not player and self.caller and (key=="joined" or key=="missed") then return phoned(self,key) end
 local d=self.data
 local n=(d.seen[key] or 0)+1
 d.seen[key]=n
 local line=lines[key]
 local text=player or require('inner_lin').voice(self,key,n) or line[2+(n-1)%(#line-1)]
 local V=require("inner_variants")
 if not player and V.favor[key] and #line==2 then
  text=V.pick(self,key..self:level(line[1]),text,V.favor[key])
 end
 if key=="joined" and not player and self.api.say then return end
 table.insert(d.history,{id=key,who=player and "Playa" or line[1],text=text,attempt=self.attempt or self.token,
  contact=player and (self.checkin or "Lin") or nil})
end
function S:stop(reason)
 -- Why it ended is worth a line: "left" alone does not tell a play test anything.
 if self.api.ended and self.phase~="idle" then
  pcall(self.api.ended,self.rider or self.caller or self.checkin or self.thread and self.thread.name,self.phase,reason,self)
 end
 Ride.clear(self)
 self.beforeMission=nil
 self.thread,self.mission,self.result=nil,nil,nil
 self.rim,self.checkin,self.attempt,self.caller=nil,nil,nil,nil
 local owned=self.owned
 self.owned,self.token,self.pending,self.phase,self.last=nil,nil,nil,"idle",reason
 self.elapsed,self.wait,self.stopped,self.choice,self.question=0,0,0,nil,nil
 if owned then
  self.cleanups=self.cleanups+1
  local ok=pcall(self.api.release,owned)
  if not ok then self.last="release failed" end
 end
end
-- An offer that waits for an answer: whose it is, and whether they made it standing in front of the player.
function S:offered()
 local f=self.phase
 if f=="ride_offer" then return self.rider,self.face==true end
 if f=="opening" or f=="offer" or f=="rim_offer" then return "Lin",false end
 if f=="checkin" then return self.checkin or "Lin",false end
end
-- The player talks to somebody: what was asked on the phone waits until that is over. What the same person asked
-- does not, now that they are standing here.
local kept={"phase","attempt","rider","named","job","bed","asked","spot","checkin","question","rim","wait"}
function S:shelve(name)
 local who,face=self:offered()
 if not who then return end
 local keep
 if who~=name and not face then keep={};for _,k in ipairs(kept) do keep[k]=self[k] end end
 self:stop("shelved")
 self.shelf=keep
end
function S:unshelve()
 local o=self.shelf
 self.shelf=nil
 if not o or self.phase~="idle" or self.result then return end
 self:begin(o.phase,o.attempt)
 for _,k in ipairs(kept) do self[k]=o[k] end
end
-- An adapter error ends the interaction. stop() then releases what we own, once.
function S:try(name,...)
 local fn=self.api[name]
 if type(fn)~="function" then self:stop(name.." missing");return nil,true end
 local ok,value=pcall(fn,...)
 if not ok then self:stop(name.." error");return nil,true end
 return value
end
function S:answers(chance)
 if self.api.alwaysAnswers==true then return true end
 if self.data.storySeed then
  self.data.calls=(self.data.calls or 0)+1
  return require("inner_replay").roll(self,"call/"..self.data.calls)<chance*100
 end
 local value,bad=self:try("random")
 if bad then return nil end
 return type(value)=="number" and value<chance
end
-- The token validates buttons. A follow-up also carries the attempt it is about, for history.
function S:begin(phase,attempt)
 self.serial=self.serial+1
 self.attempt=attempt
 self.token=self.id.."/"..self.serial
 self.phase,self.wait=phase,0
 return self.token
end
-- After a crash or arrest the ride waits for the player to recover.
local function waiting(s,w)
 return s.phase=="resolving" and w.recovering and w.single and w.replay==false
  and require("inner_progress").story(w,s.rider or "Lin")
end
function S:sync(w)
 self.world=w or self.world
 -- A running mission and its unread result outlive the world being busy.
 -- Only replay or multiplayer makes that evidence worthless.
 if (self.phase=="mission" or self.result) and w and w.single==true and w.replay==false then return end
 if w and w.single==true and w.replay==false and (w.paused or waiting(self,w)) then return end
 if not free(w) then self.shelf=nil;self:stop("world unavailable");return end
 if w.intro and not w.intro.Julius then return end
 if not self:unlocked() then
  if require("inner_progress").ready(w,"Julius") then self:record("welcome") end
  return
 end
 if self.phase=="conversation" then
  local P=require("inner_progress")
  if not P.allowed(self,w,self.thread.name) or
   (self.thread.visit and not P.present(self,w,self.thread.name)) then self:stop("story hold") end
  return
 end
 if self.checkin then
  if not require("inner_progress").allowed(self,w,self.checkin) then self:stop("story hold") end
  return
 end
 if self.caller then
  if not require("inner_progress").allowed(self,w,self.caller) then self:stop("story hold") end
  return
 end
 if self.rider then
  if not Ride.allowed(self,w,self.rider) then self:stop("story hold") end
  return
 end
 if not eligible(self,w) then self:stop("story hold");return end
 if self.phase=="idle" and not self.data.seen.invite and require("inner_progress").work(w,"Lin") and w.access and w.car then
  self:begin("opening")
  self:record("invite")
 end
end
local function ready(w)
 return w.access and w.car and w.seat and w.actorSlot and w.modelSlot and w.unique and w.path and w.partySpace and w.vehicle
end
-- A call needs nothing but room for one more person.
local function callable(w,name)
 return w.actorSlot and w.modelSlot and w.partySpace and (w.absent and w.absent[name]==true or not w.absent and w.unique)
end
function S:reserve(w,kind)
 local name=self.rider or self.caller or "Lin"
 if kind=="ride" then
  if not Ride.ready(self,w,name) then return self:stop("capacity or route") end
  self.rider=name
  self.guest=w.guests and w.guests[name]
  self.withGuest=self.guest~=nil or nil
 elseif not (ready(w) or callable(w,name)) then return self:stop("capacity or route") end
 self.phase,self.wait="preparing",0
 self.vehicle=w.vehicle
 if not self.guest then
  local owned,bad=self:try("reserve",self.token,kind,name,self.spot)
  if bad then return end
  self.owned=owned
  if not owned then return self:stop("reservation failed") end
 end
 self.chain,self.total,self.window,self.near,self.flashAge=0,0,0,nil,0
 self.pausePoint,self.impact=nil,nil
 self.phase=kind=="call" and "dialing" or "pickup"
 self.score,self.elapsed,self.stopped=35,0,0
 self.streak,self.flash,self.bonus,self.impact,self.sideways,self.cool,self.lastHit=0,0,nil,nil,0,0,nil
end
function S:reply(w,key,token)
 if not token or token~=self.token or w.paused and w.single==true and w.replay==false then return false end
 if self.rider and (self.rider~="Lin" or self.rideQ) then return false end
 local other=self.checkin
 local Y=require("inner_playa")
 local function said(k) return Y.small[k] and Y.say(k,self:level(other or "Lin")) end
 if not require("inner_progress").allowed(self,w,other or "Lin") then self:stop("story hold");return false end
 if other then
  if key~="reassure" and key~="later" then return false end
  require("inner_recovery").reply(self,other,key,said(key))
  self:stop("replied")
  return true
 end
 local phase=self.phase
 if phase=="opening" or phase=="offer" then
  if not w.access or not w.car then self:stop("expired");return false end
  if phase=="opening" and (key=="which" or key=="wreck" or key=="ride") then
   self:record(key,said(key));self:record(key)
   self.data.wreck=key=="wreck"
   if self.data.wreck then self:stop("deferred") else self.phase="offer" end
  elseif phase=="offer" and key=="accept" then
   self:record(key,said(key));self:reserve(w,"ride")
  elseif phase=="offer" and key=="details" and not self.question then
   self.question=true;self:record(key,said(key));self:record(key)
  elseif key=="later" then self:record(key,said(key));self:stop("deferred")
  else return false end
 elseif phase=="driving" and self.pausePoint and not self.choice and (key=="quiet" or key=="talk") then
  self.choice=key;self:record(key,said(key));self:record(key=="talk" and self:level()>=2 and "trust" or key)
 elseif phase=="checkin" and (key=="reassure" or key=="later") then
  self:record(key,said(key));self:record(key);self:stop("replied")
 else return false end
 return true
end
-- Everybody who can be reached can be called from level two, if there is room for them.
-- They were just along.
function S:called(name) return ((self.data.callNext or {})[name] or 0)>(self.data.clock or 0) end
function S:callable(w,name)
 return self.phase=="idle" and not self.result and not require("inner_late").off(self,name) and require("inner_progress").allowed(self,w,name)
  and (self:level(name)>=M.call or Homie().owed(self,name)) and not require("inner_hospital").away(self,name)
  and not require("inner_trust").mad(self,name) and not self:called(name) and not (w.guests and w.guests[name])
  and (callable(w,name) or name=="Lin" and ready(w)) and true or false
end
function S:contact(w,call,name)
 name=name or "Lin"
 if self.phase~="idle" or self.result or not require("inner_progress").allowed(self,w,name) then return end
 if call then
  if not self:callable(w,name) then return end
  self:begin("call")
  self.caller=name~="Lin" and name or nil
  local answered=Homie().owed(self,name) or self:answers(M.chance[self:level(name)])
  if answered==nil then return end
  if not answered then self:record("missed");self:stop("no answer");return end
  self:reserve(w,"call")
  if self.phase=="dialing" then coming(self,name,w) end
 elseif name~="Lin" then
  Ride.offer(self,w,name)
 elseif w.access and w.car then
  self:begin("opening");self:record(self.data.wreck and "callback" or "invite")
 end
 return self.token
end
function S:signal(token,event)
 if not token or token~=self.token then return end
 if event=="retry" or event=="abort" or event=="cancel" then self:stop(event);return end
 if self.rim and (self.phase=="rim_drive" or self.phase=="rim_pickup" or self.phase=="rim_drop") then
  if event=="hospital" or event=="arrest" or event=="abandoned" then
   self.rim=nil
   self.phase="resolving"
   self.pending=event
   self.wait=0
  end
  return
 end
 if self.phase~="pickup" and self.phase~="driving" and self.phase~="dropoff" and self.phase~="resolving" then return end
 if event=="failure" or event=="hospital" or event=="arrest" or event=="abandoned" then
  if self.phase~="resolving" then self.wait=0 end
  if not self.pending or self.pending=="failure" then self.pending=event end
  self.phase="resolving"
 end
end
function S:step(w,dt,token)
 if not token or token~=self.token or w.paused then return end
 if self.rim then return require("inner_lin").step(self,w,token,dt) end
 if not (dt>=0 and dt<=1) then self:stop("clock");return end
 if self.phase=="mission" then return end
 if self.phase=="conversation" then
  self.wait=self.wait+dt
  if self.wait>240 then self:stop("expired") end
  return
 end
 if waiting(self,w) then
  self.wait=self.wait+dt
  if self.wait>90 then self:stop("recovery timeout") end
  return
 end
 if self.rider then
  if not Ride.allowed(self,w,self.rider) then self:stop("interrupted");return end
 elseif not require("inner_progress").allowed(self,w,self.checkin or self.caller or "Lin") then self:stop("interrupted");return end
 self.wait=self.wait+dt
 -- Out in the world the drive to her takes as long as it takes, up to ten minutes.
 local late=w.travel and self.phase=="pickup"
 -- What they asked for on the way (inner_wish.lua) comes on top.
 if self.wait>(late and 600 or 240+(self.extra or 0)) then
  if late then self:signal(token,"abandoned") else self:stop("expired") end
  return
 end
 if self.phase=="resolving" then
  if not w.confirmed then return end
  local result,attempt,rider=self.pending,self.token,self.rider
  local sent=true
  if rider then sent=Ride.outcome(self,w,result) else self:record(result) end
  self:stop(result)
  if sent and (result=="hospital" or result=="arrest") then
   self:begin("checkin",attempt)
   if rider and rider~="Lin" then self.checkin=rider end
  end
  return
 end
 if self.phase=="ride_offer" or self.guest then return end
 if not self.owned then
  if self.phase~="checkin" and not (w.access and w.car) then self:stop("expired") end
  return
 end
 local valid,bad=self:try("valid",self.owned)
 if bad then return end
 if not valid then
  if self.job and self.phase~="pickup" then require("inner_jobs").lost(self,w)
  else
   -- Shot down on a ride.
   local who=self.rider and w.fell==self.owned and (self.phase=="driving" or self.phase=="dropoff") and self.rider
   if who then Homie().fell(self,w,who);Ride.later(self,who,Ride.sulk) end
   self:stop("lost actor")
  end
  return
 end
 if self.phase=="dialing" then
  local joined,broken=self:try("joined",self.owned)
  if broken then return end
  if joined then
   local _,lost=self:try("transfer",self.owned)
   if lost then return end
   local who=self.caller or "Lin"
   self.data.callNext=self.data.callNext or {}
   self.data.callNext[who]=(self.data.clock or 0)+M.again
   Homie().used(self,who)
   self.owned=nil;self:record("joined");self:stop("joined")
  -- On the way, and then as long as it takes the player to stop somewhere.
  elseif self.wait>110 then self:stop("join timeout") end
  return
 end
 -- A special favor has its own idea of who has to be in which car.
 if self.job and self.phase~="pickup" then return require("inner_jobs").step(self,w,dt) end
 -- Somewhere to go in, or trouble the two of them went looking for: nobody has to be in the car.
 local Wish=self.wish and self.phase=="driving" and require("inner_wish")
 if Wish and self.wish.loose then
  if self.rideLine and self.elapsed>=(self.lineUntil or 0) then self.rideLine=nil end
  if Wish.step(self,w,dt) then self.elapsed=self.elapsed+dt;return end
 end
 if w.separated then self:signal(token,"abandoned");return end
 -- Any car will do until the rider is in it.
 if w.travel and self.phase=="pickup" then self.vehicle=w.vehicle end
 -- The two of them got into another car together: the ride goes on in that one.
 if self.rider and self.phase~="pickup" and w.car and w.driver and w.seated==self.owned and not w.apart then self.vehicle=w.vehicle end
 if not w.car or w.vehicle~=self.vehicle or not w.path then self:stop("vehicle lost");return end
 if self.phase=="pickup" then
  if w.driver and w.seated==self.owned then
   self.phase,self.wait="driving",0
   if self.rider then Ride.start(self,w) end
  end
  return
 end
 if not w.driver or w.seated~=self.owned then self:stop("separated");return end
 if self.phase=="driving" then
  local speed=w.speed
  if not (type(speed)=="number" and speed>=0 and speed<150 and type(w.control)=="boolean") then self:stop("telemetry");return end
  Ride.drive(self,w,dt)
  if self.phase=="driving" and not self.out and not self.wish and self.elapsed>=M.duration+(self.extra or 0)-1e-6 then Ride.over(self,w) end
 elseif self.phase=="dropoff" then
  -- Ride time stops at the destination leg. Let the last subtitle finish independently.
  if self.rideLine then
   self.lineUntil=(self.lineUntil or 0)-dt
   if self.lineUntil<=self.elapsed then self.rideLine=nil end
  end
  Ride.homeward(self,w,dt)
  if w.atDrop and w.speed==0 and not w.apart then Ride.finish(self,w) end
 end
end
return M
