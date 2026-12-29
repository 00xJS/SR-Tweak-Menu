-- One session per verified revision. Only accept facts from the current solo session.
local Baseline,P,Card=require("inner_baseline"),require("inner_progress"),require("inner_card")
local Live={}
Live.__index=Live
function Live.new(store)
 return setmetatable({store=store,card=Card.new(),generation=0},Live)
end
-- What was said before an older save is loaded was still heard: the turns and the overheard talks never go backwards.
-- Everything else (trust, jobs, story) belongs to the save.
local function remember(self)
 local d=self.s and self.s.data
 if not d or not d.storySeed then return end
 local m=self.told
 if not m or m.seed~=d.storySeed then m={seed=d.storySeed,rotations={},heard={}};self.told=m end
 for k,n in pairs(d.rotations or {}) do if type(n)=="number" then m.rotations[k]=math.max(m.rotations[k] or n,n) end end
 for k,at in pairs(d.heard or {}) do m.heard[k]=at end
end
local function remind(self)
 local d,m=self.s.data,self.told
 if not m or m.seed~=d.storySeed then return end
 d.rotations,d.heard=d.rotations or {},d.heard or {}
 for k,n in pairs(m.rotations) do d.rotations[k]=math.max(d.rotations[k] or n,n) end
 -- (their clock may be ahead of this save)
 for k,at in pairs(m.heard) do d.heard[k]=type(at)=="number" and math.min(at,d.clock or 0) or at end
end
function Live:reset()
 remember(self)
 self.generation=self.generation+1
 if self.s then self.s:stop("world exit") end
 self.s,self.w,self.cause,self.injury=nil,nil,nil,nil
 self.card:clear()
end
function Live:load(crc,facts)
 self:reset()
 if facts.solo~=true or facts.replay~=false or not facts.verified or not math.tointeger(crc) or crc<=0 or crc>0xffffffff then return end
 local snapshot=self.store.get(crc)
 self.s,self.w=Baseline.load("live"..self.generation,facts,snapshot)
 if not self.s then return end
 remind(self)
 local d=self.s.data
 self.addressed=#d.history
 if not d.jobDay and math.type(facts.day)=="integer" and facts.day>0 then d.jobDay=facts.day end
 return self.generation
end
function Live:save(gen,crc)
 local s=self.s
 if gen~=self.generation or not s or s.phase~="idle" or s.result or not math.tointeger(crc) or crc<=0 or crc>0xffffffff then return false end
 return self.store.put(crc,s:snapshot())
end
function Live:start(gen,id)
 if gen~=self.generation or not self.s then return end
 if self.s.phase~="idle" then self.s:stop("new mission") end
 return P.start(self.s,self.w,id)
end
-- Everybody who hears how this one went. Cleared first, so an old answer never carries over.
function Live:tell(names)
 for _,name in ipairs(P.names) do self.w[name:lower().."Informed"]=nil end
 for _,name in ipairs(names or {}) do self.w[name:lower().."Informed"]=true end
end
-- Who has something to say about a result: whoever the line was written for, else the giver.
function Live:contact(id,result,reason,names)
 local list={}
 for _,row in ipairs(require("inner_exits").options(id)) do
  if row[2]==reason and row[3]==result then list[#list+1]=row[1] end
 end
 if #list>0 and not self.injury then
  return list[1+require("inner_replay").roll(self.s,"exit/"..id.."/"..(self.s.data.clock or 0))%#list]
 end
 return names and names[1]
end
function Live:event(gen,token,kind,value,names)
 local s,w=self.s,self.w
 if not s or gen~=self.generation or not token then return end
 if s.phase=="mission" and token==s.token then
  if kind=="death" or kind=="arrest" then
   self.injury=self.injury or kind
   w.recovering=true
  elseif kind=="failed" or kind=="cancelled" then
   self.cause=self.cause or {kind,value}
  elseif kind=="end" and type(value)=="boolean" then
   local cause=self.cause or {"failed"}
   if value then self.injury=nil;w.recovering=false end
   self.cause=nil
   return P.finish(s,w,token,value and "complete" or cause[1],cause[2],"alive",
    self:contact(s.mission,value and "complete" or cause[1],cause[2],names))
  end
 elseif s.result and s.result.token==token then
  if kind=="retry" then
   local nextToken=P.retry(s,w,token)
   if nextToken then self.injury=nil end
   return nextToken
  elseif kind=="decline" then return P.decline(s,token)
  elseif kind=="respawn" and self.injury and value==self.injury and s.result.choice=="decline" then
   if P.condition(s,token,value=="death" and "hospital" or "arrest") then
    self.injury,w.recovering=nil,false
    return true
   end
  end
 end
end
function Live:tick(gen,f,dt)
 if not self.s or gen~=self.generation then return end
 if f.solo~=true or f.replay~=false or f.loading or f.teardown or f.levelReset then self:reset();return end
 local s,w=self.s,self.w
 if f.canonized~=nil then w.tss01=f.canonized and "complete" or "unknown" end
 if f.introduced~=nil then w.linIntroduced=f.introduced==true end
 for _,id in ipairs({"wr06","wr07","wr08"}) do
  if f[id] then w[id]=f[id] end
 end
 w.paused,w.forced,w.free=f.paused,f.forced,f.free==true and f.control==true
 if f.informed~=nil then w.linInformed=f.informed end
 local n=#s.data.history
 if not f.menu then require("inner_introductions").tick(s,w,dt) end
 P.tick(s,w,f.day,f.facts,dt)
 if self.after then self.after(s,w,dt,#s.data.history>n) end
 local Street=require("inner_street")
 if not f.menu and not w.paused then
  if (w.past or {}).wr09 and not s.data.priceAt then s.data.priceAt=s.data.clock or 0 end
  if #s.data.history==n then Street.price(s,w) end
 end
 local count=#s.data.history
 local first=(self.addressed or n)+1
 if count>=first then require("inner_address").history(s,w,first) end
 Street.route(s,w,first)
 self.addressed=count
 if not s.result and s.phase~="mission" then self.injury=nil;w.recovering=false end
 self.card:keep(function(who) return P.story(w,who) end)
 for i=math.min(first,n+1),#s.data.history do
  local h=s.data.history[i]
  if (i>n or h.spokenNow) and not h.saidHere and h.who~="Playa" and P.story(w,h.who) then
   local function same(c) return c and c.who==h.who and c.text==h.text end
   local queued=same(self.card:now())
   for _,c in ipairs(self.card.queue) do if same(c) then queued=true end end
   if not queued then self.card:push(h.who,h.text) end
  end
  h.spokenNow=nil
 end
 self.shown=nil
 self.card:tick(dt,f.menu or w.paused or not w.free or w.forced~=false or w.recovering)
 return self.card:now()
end
return Live
