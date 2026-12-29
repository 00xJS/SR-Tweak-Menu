-- A phone call with one of the six (2.6.180): they pick up, there is something to talk about that is not said by text or
-- face to face, they come along when they are asked, and somebody hangs up. The phone draws it (inner_phone.lua).
-- Friends only: from the level on where they pick up, or once for somebody who owes the player one (inner_homie.lua).
local P=require("inner_progress")
local F=require("inner_facts")
local Words=require("inner_call_words")
-- again: seconds of play before the same talk is worth having again.
local C={again=14400}
C.__index=C
local function clock(s) return s.data.clock or 0 end
local function core() return require("inner_circle") end
local function owed(s,name) return require("inner_homie").owed(s,name) end
-- Whether their number works.
function C.can(s,w,name)
 return P.allowed(s,w,name) and (s:level(name)>=core().call or owed(s,name))
end
-- One of a list that fits the story, all of them before one comes again.
local function pick(s,w,name,key,list)
 local ok=F.only(w,name,list)
 if #ok==0 then return end
 s.data.rotations=s.data.rotations or {}
 local id="phone."..key.."."..name
 local n=s.data.rotations[id] or require("inner_replay").roll(s,id)
 s.data.rotations[id]=n+1
 return ok[1+n%#ok]
end
local function gates(w,r)
 local past=w.past or {}
 for _,id in ipairs(r.after or {}) do if not past[id] then return false end end
 for _,id in ipairs(r.before or {}) do if past[id] or w[id] and w[id]~="unstarted" then return false end end
 return true
end
-- shelf: a talk the player has passed over that often is put away for a while (2.6.183: Lin asked about the same engine on every call).
C.passes,C.shelf=2,7200
local function ready(s,w,name,r,level)
 if not gates(w,r) then return false end
 local d=(s.data.dealt or {})[name.."."..r[1]]
 if d and d.n>=C.passes then
  if clock(s)-d.at<C.shelf then return false end
  s.data.dealt[name.."."..r[1]]=nil
 end
 local t=(s.data.talked or {})[name..".call."..r[1]]
 if t and s:level(name)<=t.level and clock(s)-t.at<C.again then return false end
 for _,text in ipairs({r[2][level],r[3][level],r[4][1][level],r[4][2][level],r[5][1][level],r[5][2][level]}) do
  if not F.fits(w,name,text) then return false end
 end
 return true
end
-- What was said on the phone was heard: it is kept, but not as a text that waits.
function C:write(who,id,text)
 text=require("inner_address").fix(text,who~="Playa" and self.w and self.w.female)
 local h=self.s.data.history
 h[#h+1]={who=who,id="call."..id,text=text,channel="call",read=true,contact=who=="Playa" and self.name or nil}
 return text
end
function C:say(id,text) self.text=self:write(self.name,id,text);return self.text end
-- What somebody says out loud who is called from a few steps away. Nothing is written down: it is no call.
function C.beside(s,w,name)
 return require("inner_late").line(s,w,name,"beside") or require("inner_trust").hello(s,w,name) or pick(s,w,name,"beside",Words[name].beside)
end
-- The call. over: nobody is on the line any more, text is the last that was heard.
function C.start(s,w,name)
 if not C.can(s,w,name) then return end
 local c=setmetatable({s=s,w=w,name=name,level=s:level(name)>=4 and 2 or 1},C)
 if s.phase~="idle" or s.result or require("inner_hospital").away(s,name) then c.over,c.text=true,"Nobody picks up.";return c end
 local cross=require("inner_trust").hello(s,w,name)
 if cross then c.over=true;c:say("cross",cross);return c end
 local Late=require("inner_late")
 -- After her last night she has no time for anybody.
 local decline=Late.noRide(s,w,name)
 if decline then c.over=true;c:say("busy",decline);return c end
 if Late.off(s,name) then c.over=true;c:say("busy",Late.busy(s,"call"));return c end
 if name=="Lin" then
  local text,over,mission=require("inner_lin_calls").answer(s,w)
  if text then
   c:say("shift",text)
   c.over=over or nil
   if over then return c end
   -- (up there with the two of them she does not come along)
   c.deck,c.shift={},true
   s.briefAsk={name=name,id=mission}
   return c
  end
 end
 local Talks=require("inner_talks")
 if Talks.joke(s,name) then
  s.data.joked=s.data.joked or {};s.data.joked[name]=s.data.met[name]
  c:say("just",pick(s,w,name,"just",Words[name].just))
 else c:say("up",Late.line(s,w,name,"up") or pick(s,w,name,"up"..c.level,Words[name].up[c.level])) end
 -- What there is to talk about, in another order on every call.
 c.deck={}
 if s:level(name)>=core().call then
  local n=(s.data.seen["call.deal"] or 0)+1
  s.data.seen["call.deal"]=n
  for i,r in ipairs(Words[name].talk) do
   if ready(s,w,name,r,c.level) then c.deck[#c.deck+1]={r,require("inner_replay").roll(s,"call/"..n.."/"..r[1]),i} end
  end
  -- What has not been on the table yet comes first.
  local dealt=s.data.dealt or {};s.data.dealt=dealt
  for _,v in ipairs(c.deck) do v[2]=v[2]+1000*((dealt[name.."."..v[1][1]] or {}).n or 0) end
  table.sort(c.deck,function(a,b) if a[2]~=b[2] then return a[2]<b[2] end return a[3]<b[3] end)
 end
 return c
end
-- fn runs only while the line is up. Whatever it writes was said on the phone.
function C:row(label,fn,more)
 local r=more or {}
 r.label=label
 r.run=function()
  local s=self.s
  if self.over then return self.text end
  if s.phase~="idle" then self.over,self.text=true,"The line went dead.";return self.text end
  local h=s.data.history
  local n=#h
  local text=fn()
  for i=n+1,#h do h[i].channel,h[i].read="call",true end
  self.text=text or self.text
  return self.text
 end
 return r
end
function C:answer(r,i)
 local s,name=self.s,self.name
 self:write("Playa",r[1].."."..i,r[3+i][1][self.level])
 local level=s:level(name)
 local key=name..".call."..r[1]
 s.data.talked=s.data.talked or {}
 s.data.talked[key]={level=level,at=clock(s)}
 P.award(s,name,key..".L"..level,r.best==i and 3 or 1)
 self.topic=nil
 for k,v in ipairs(self.deck) do if v[1]==r then table.remove(self.deck,k);break end end
 return self:say(r[1].."."..i..".reply",r[3+i][2][self.level])
end
-- They are asked to come along. What they say to that.
function C.come(s,w,name)
 local h=s.data.history
 if not s:callable(w,name) then
  -- Not now, and why.
  local Status=require("inner_status")
  local kind=s:called(name) and Status.left(w) or w.guests and w.guests[name] and "here" or w.absent and not w.absent[name] and "away" or not w.partySpace and "full" or "away"
  local text=Status.line(s,w,name,kind)
  h[#h+1]={who=name,id="call."..name.."."..kind,text=text,channel="call",read=true}
  return text
 end
 local n=#h
 s:contact(w,true,name)
 return h[#h] and #h>n and h[#h].text or nil
end
-- What the player can say now: {label, run, talk or come or bye}.
function C:rows()
 if self.over then return {} end
 local s,w,name=self.s,self.w,self.name
 local out={}
 local r=self.topic
 if r then
  for i=1,2 do out[i]=self:row(r[3+i][1][self.level],function() return self:answer(r,i) end) end
  return out
 end
 local briefs=s:level(name)>=core().call and require("inner_briefs").rows(s,w,name) or {}
 -- They told the player about a job: that is answered first.
 if briefs[1] and briefs[1].only then
  for i,b in ipairs(briefs) do out[i]=self:row(b[1],b[2],{work=true}) end
  return out
 end
 if name=="Lin" and not self.shift then
  local offer=require("inner_outing").phone(s,w,name)
  for _,item in ipairs(offer) do
   out[#out+1]=self:row(item[1],function()
    local text=item[2]()
    if s.task or item.only then self.over=true end
    return text
   end,{work=true})
  end
  if offer[1] and offer[1].only then return out end
 end
 local next_=briefs[1]
 for i=1,math.min(#self.deck,next_ and 2 or 3) do
  local t=self.deck[i][1]
  if not self.shown then self.shown={} end
  if not self.shown[t[1]] then
   self.shown[t[1]]=true
   local key=name.."."..t[1]
   local all=s.data.dealt or {};s.data.dealt=all
   all[key]={n=((all[key] or {}).n or 0)+1,at=clock(s)}
  end
  out[#out+1]=self:row(t[2][self.level],function()
   if s.data.dealt then s.data.dealt[name.."."..t[1]]=nil end
   self.topic=t
   self:write("Playa",t[1]..".open",t[2][self.level])
   return self:say(t[1],t[3][self.level])
  end,{talk=true})
 end
 if next_ then out[#out+1]=self:row(next_[1],next_[2]) end
 local ask=require("inner_playa").say(s:level(name)<core().call and not require("inner_homie").trained(s,name) and "call_owed" or "call_come",s:level(name),name)
 if not self.shift then out[#out+1]=self:row(ask,function()
  self:write("Playa","come",ask)
  local text=C.come(s,w,name)
  -- On the way, or not picking up anybody today: either way there is no more to say.
  if s.phase~="idle" then self.over=true end
  return text
 end,{come=true}) end
 out[#out+1]=self:row("Hang Up",function() self.over=true;return self:say("bye",pick(s,w,name,"bye"..self.level,Words[name].bye[self.level])) end,{bye=true})
 return out
end
return C
