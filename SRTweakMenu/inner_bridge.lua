-- Consume observed edges on the existing update thread. No native calls in the sink.
local Live=require("inner_live")
local P=require("inner_progress")
local World=require("inner_world")
local M={}
M.__index=M
function M.new(store,log,world)
 return setmetatable({live=Live.new(store),queue={},log=log,world=world},M)
end
function M:clear()
 self.shore,self.lights=nil,nil
 self.suspended,self.recovery=nil,nil
 self.live:reset()
 self.queue,self.crc,self.token,self.retry,self.ready,self.last,self.owed={},nil,nil,nil,nil,nil,nil
 self.tag,self.next,self.linked,self.parent,self.saved=nil,nil,nil,nil,nil
 if self.world then self.world:reset() end
 if self.onclear then self.onclear() end
end
-- Somebody joined, or events were lost: nothing runs until the next load. A save made
-- meanwhile still gets the record of the save it came from.
function M:part()
 local from=self.saved or self.crc or self.parent
 self:clear()
 self.apart,self.parent=true,from
end
local function key(crc) return string.format("%08X",crc) end
-- Write the relationship for a game save. A finished job whose message is still waiting
-- keeps its reward here; the record is written again once its contact has spoken.
function M:write(crc)
 local l=self.live
 local data=l.s:snapshot()
 local e=l.s.result
 self.owed,self.owedId=nil,nil
 if e and e.result=="complete" then
  self.owed,self.owedId=crc,e.id
  local name,points=P.reward(e.id)
  if name and e.informed and not data.awards[e.id] then
   data.awards[e.id]=true
   data.contacts=data.contacts or {}
   local gain=require("inner_trust").gain
   if name=="Lin" then data.trust=data.trust+gain(name,data.trust,points)
   else data.contacts[name]=(data.contacts[name] or 0)+gain(name,data.contacts[name] or 0,points) end
  end
 end
 data.save=key(crc)
 local ok=l.store.put(crc,data)
 if ok then self.saved=crc end
 self.log("[IC] revision "..data.save.." stored="..tostring(ok).." trust="..data.trust)
end
-- Texts were not linked yet: the loaded save's record belongs to the new save too.
function M:carry(crc)
 local from=self.saved or self.crc or self.parent
 local data=from and from~=crc and self.live.store.get(from)
 if not data then return end
 data.save=key(crc)
 local ok=self.live.store.put(crc,data)
 self.log("[IC] carried "..key(from).." to "..data.save.." stored="..tostring(ok))
 if ok then self.saved=crc end
end
-- Keep only validated, serializable relationship data when a live adapter fails.
-- No native operations, borrowed handles or world events survive the boundary.
function M:quarantine()
 local from=self.saved or self.crc or self.parent
 local s=self.live.s
 local pending=self.queue
 local ok,data=pcall(function()
  if not s or not from or self.apart then return end
  local codec=require("inner_save")
  return codec.unpack(codec.pack(s:snapshot()))
 end)
 self:clear()
 self.parent,self.suspended=not self.apart and from or nil,true
 if ok and data then self.recovery=data end
 for _,event in ipairs(pending) do
  if event[1]=="save" then self:enqueue("save",event[2]) end
 end
 self.log("[IC] paused until load, recovery "..(self.recovery and "snapshot" or "previous revision"))
end
function M:enqueue(name,b)
 local replay=b.replay~=0 or b.state>=7 and b.state<=9
 if name=="reset" or name=="teardown" or name=="load" or b.mp~=0 then
  self:clear()
  self.apart=b.mp~=0 or nil
  if name=="load" and b.mp==0 and not replay then self.crc=tonumber(b.value,16) end
  return
 end
 if self.suspended then
  if name=="save" and not replay and b.state==0 and b.crc and b.crc>0 and self.parent then
   local store=self.live.store
   if store.get(b.crc) then return end
   local data=self.recovery or store.get(self.parent)
   if data then
    data.save=key(b.crc)
    local ok=store.put(b.crc,data)
    self.log("[IC] recovery revision "..data.save.." stored="..tostring(ok))
   end
  end
  return
 end
 -- A replay is not the story. The game returns to where it was without loading a save,
 -- and a save made meanwhile holds the state from before the replay.
 if replay then
  if name=="save" and b.crc and b.crc>0 and b.crc~=self.crc then
   if self.live.s then self:write(b.crc) else self:carry(b.crc) end
  end
  return
 end
 -- The last objective the script put up, for a mission that is quit part way.
 if name=="lights" then
  if self.live.s and b.label=="wr06" and b.value=="wr06_scene02" then self.lights=true end
  return
 end
 if name=="checkpoint" or name=="objective" then
  if name=="checkpoint" and b.tag=="wr07_intro" then self.shore=true end

  if b.tag then self.tag=b.tag end
  return
 end
 if name=="start" then self.tag=nil end
 b.tag=self.tag
 if not self.live.s then
  if name=="save" and b.crc and b.crc>0 then
   if self.crc or self.parent then self:carry(b.crc)
   -- The first save of a new game. A game somebody else joined keeps waiting for a load.
   elseif not self.apart then self.crc=b.crc end
  end
  return
 end
 if name=="restore" then return end
 if name=="save" and (not b.crc or b.crc==self.crc) then return end
 if #self.queue>=32 then self:part();self.log("[IC] overflow, reload required");return end
 if name~="save" then self.ready=false end
 self.queue[#self.queue+1]={name,b}
end
function M:activate(flags)
 if self.live.s or not self.crc then return end
 local f
 if flags then
  if flags.tss01~="complete" then return end
  local missions={}
  for k,v in pairs(flags) do missions[k]=v=="incomplete" and "unstarted" or v end
  f={solo=true,replay=false,verified=true,campaign=key(self.crc),missions=missions}
 elseif self.world then
  f=self.world:baseline(self.crc,self.live.store.get(self.crc))
  if not f or f.missions.tss01~="complete" then return end
 end
 local gen=f and self.live:load(self.crc,f)
 if gen then
  self.linked=true
  self.log("[IC] linked "..f.campaign.." trust="..self.live.s.data.trust)
 end
 return gen
end
function M:edge(name,b)
 local l=self.live
 local gen,t=l.generation,self.token
 if name=="decision" and b.value==1 then
  if self.field and self.field.crew then self.field.crew.resetBackup=true end
  self.lights=nil
  l.s.backupWitness=nil
  if self.job=="wr06" and l.s.data.linLast then l.s.data.linLast.gat=nil end
 end
 if name=="end" and b.label=="wr06" and b.value==1 and l.s and l.w and l.w.single and l.w.replay==false then
  require("inner_late").know(l.s,l.w,true)
 end
 if name=="respawn" then l.w.down=nil end
 local job=l.s and l.s.task
 if not t and job and job.outing and job.kind=="houses" then
  if name=="arrest" and b.value=="true" then job.busted=true
  elseif name=="respawn" and job.busted then job.released=true end
 end
 -- Crew work and rescues own no token, so nobody told them (until 2.6.198 a job went on after the hospital).
 if not t and job and not job.outing and (name=="death" or name=="arrest" and b.value=="true") then job.fell=name end
 if name=="save" then
  if b.crc and b.crc>0 and b.state==0 and l.s.phase~="mission" then self:write(b.crc) end
 elseif name=="start" then
  local id=b.active
  if id~="wr07" then self.shore=nil end
  self.lights=nil
  l.card:clear()
  if id=="wr06" then l.s.data.wr06Seen=true elseif id=="vk02" then l.s.data.vk02Seen=true end
  if id=="wr06" or id=="wr07" or id=="wr08" then
   l.w[id]="active"
  end
  if self.retry and id==self.retry then self.retry=nil;return end
  self.token,self.retry,l.cause,l.injury,l.w.recovering=nil,nil,nil,nil,false
  if id=="wr06" or id=="wr07" or id=="wr08" then l.w[id]="unstarted" end
  self.token=l:start(gen,id)
  if self.token then self.job=id
  else
   if id=="wr06" or id=="wr07" or id=="wr08" then l.w[id]="active" end
  end
  -- An unrelated job leaves a finished one waiting for its message, and who heard about it.
  if self.token or not l.s.result then l:tell(nil) end
  -- The outing with a passenger, when it ends at the hospital or the station.
 elseif not t and l.s.token and (l.s.owned or l.s.phase=="resolving") then
  if name=="death" then l.s:signal(l.s.token,"hospital");l.w.down=0
  elseif name=="arrest" and b.value=="true" then l.s:signal(l.s.token,"arrest");l.w.down=0 end
 elseif t then
  if name=="decision" then
   if b.value==1 then
    local nextToken=l:event(gen,t,"retry")
    if nextToken then self.token,self.retry=nextToken,self.job end
   elseif b.value==0 then l:event(gen,t,"decline") end
  elseif name=="respawn" and l.injury then l:event(gen,t,"respawn",l.injury)
  elseif b.label==self.job then
   if name=="end" and (b.value==0 or b.value==1) then
    local names=World.informed[self.job]
    l:tell(names)
    -- The game's own mark, in case the end arrives before the dialog's answer.
    if b.value==0 and b.cancelled and not l.cause and not l.injury then l:event(gen,t,"cancelled",b.tag) end
    l:event(gen,t,"end",b.value==1,names)
   elseif name=="death" or name=="arrest" and b.value=="true" then l:event(gen,t,name)
   elseif name=="failure" then
    -- A key the game did not act on is not the reason.
    if b.accepted~=false then l:event(gen,t,"failed",b.key) end
   elseif name=="cancel" and b.value==1 then l:event(gen,t,"cancelled",b.tag) end
  end
 end
end
-- player is the player object, for counters and respect.
function M:update(now,free,busy,player)
 local l=self.live
 if not l.s then return end
 local dt=self.last and math.min(.25,(now-self.last)%1800000000/1000) or 0
 self.last=now
 local moved=#self.queue>0
 for _,e in ipairs(self.queue) do self:edge(e[1],e[2]) end
 if moved then self.queue={} end
 local s,w=l.s,l.w
 -- Dead or in handcuffs: nothing goes on until the game hands the player back.
 if w.down then
  w.down=w.down+dt
  if w.down>60 then w.down=nil else free=false end
 end
 self.ready=free
 local f={solo=true,replay=false,free=free,control=free,forced=not free,menu=busy,paused=not free}
 w.control=free
 if self.world then
  self.next=(self.next or 0)-dt
  if moved or self.next<=0 or free and not self.wasFree then
   self.next=1
   self.world:refresh(s,w,player)
   if free and s.phase=="idle" and not s.result and not w.recovering then
    f.facts=self.world:facts(player)
    w.open=f.facts
    w.free,w.forced,w.paused,w.loading=true,false,false,nil
    self.world:assign(s,w,f.facts)
    f.day=self.world:day()
    w.calendar=f.day
    -- The calendar can step back with an older save. Days count again from there.
    if f.day and s.data.jobDay and f.day<s.data.jobDay then s.data.jobDay=f.day end
   end
  end
 end
 self.wasFree=free
 local n=#s.data.history
 l:tick(l.generation,f,dt)
 if not l.s then return end
 if self.owed and s.phase=="mission" then self.owed=nil end
 if self.owed and not s.result then
  if s.data.awards[self.owedId] or not P.reward(self.owedId) then self:write(self.owed) else self.owed=nil end
 end
 if not s.result and s.phase~="mission" then self.token=nil end
 if #s.data.history>n then
  local h=s.data.history[#s.data.history]
  self.log("[IC] "..tostring(h.who).." "..tostring(h.id).." trust="..P.pointsFor(s,P.trustOf(h)))
 end
 if free and not busy and l.card:now() then return l.card end
end
function M:stop()
 local l=self.live
 if l.s then
  P.bank(l.s,l.w)
  l.s:stop("manual")
  l.w.recovering,l.cause,l.injury=false,nil,nil
  l.card:clear()
 end
 self.token,self.retry,self.queue=nil,nil,{}
end
function M:waiting(s)
 return s.phase=="checkin" or self.field and self.field:choices(s,self.live.w)~=nil
end
-- One reply list for whatever is waiting on the player.
function M:choices(current,list,title,safe)
 local s=self.live.s
 local rows,token,phase={},s.token,s.phase
 local last=s.data.history[#s.data.history]
 local page={title=title,rows=rows}
 for _,c in ipairs(list) do
  rows[#rows+1]={kind="action",needs="none",label=c[1],help=c[3] or last and last.text or c[1],run=function()
   if not current() or token~=s.token or phase~=s.phase then return "Expired choice" end
   local n=#s.data.history
   local said=c[2]()
   local h=s.data.history[#s.data.history]
   -- Stay on the page while the talk goes on. Close it when there is nothing left to pick.
   local on=current() and self:waiting(s) and self:page(safe)
   if type(on)=="table" then page.rows,page.title,page.focus=on.rows,on.title,1 else page.close_after=1 end
   if #s.data.history>n and h.who~="Playa" then return h.text end
   return said or "Done"
  end}
 end
 return page
end
function M:page(safe)
 local l=self.live
 local s,w=l.s,l.w
 local function current() return not self.failed and self.ready and s==l.s and safe()==true end
 if not s or not current() then return "No available contact" end
 if s.result then return "Waiting on the last mission" end
 if s.phase=="checkin" then
  local who=s.checkin or "Lin"
  if not P.allowed(s,w,who) then return "No available contact" end
  local list,token={},s.token
  for _,k in ipairs({"reassure","later"}) do
   list[#list+1]={require("inner_playa").say(k,s:level(who)),function() if not s:reply(w,k,token) then return "Expired choice" end end}
  end
  return self:choices(current,list,who,safe)
 end
 if self.field then
  local list,title=self.field:choices(s,w)
  if list then return self:choices(current,list,title,safe) end
 end
 local any=false
 for _,name in ipairs(P.names) do any=any or P.allowed(s,w,name) end
 if not any then return "No available contact" end
 return require("inner_contacts").page(s,w,current,nil,true,self.field)
end
return M
