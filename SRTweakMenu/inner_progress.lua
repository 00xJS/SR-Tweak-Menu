-- hold is how long, in free roam, an unanswered retry or a stuck recovery may keep a result waiting.
-- calls is the same limit for a caller that passes no time: about ten minutes at 60 a second.
local P={names={"Julius","Lin","Gat","Dex","Troy","Aisha"},points={wr01=15},hold=90,calls=36000}
local windows={
 Julius=function(w) return w.julius==true and w.arrested==false and w.epilogue==false end,
 Lin=function(w) return w.linIntroduced==true and w.wr06=="unstarted" and w.wr07=="unstarted" and (w.wr08==nil or w.wr08=="unstarted") end,
 -- A failed or cancelled capture mission counts only when the adapter confirms he is free.
 Gat=function(w) return w.gatHeld~=true and (w.vk04a=="unstarted" or (w.vk04a=="complete" and w.gatRecovered==true)
  or (w.vk04a=="failed" or w.vk04a=="cancelled") and w.gatHeld==false) end,
 Dex=function(w) return w.dexAvailable==true end,
 Troy=function(w) return w.troy=="early" or w.troy=="remote" end,
 Aisha=function(w) return w.aishaPrivate==true end
}
P.gatFree=windows.Gat
-- The story lets this contact answer, whatever the player happens to be doing right now.
function P.work(w,name)
 if not w.intro then return true end
 local gate=({Julius="tss02",Troy="tss02",Lin="wr01",Dex="lc02",Gat="vk02",Aisha="vk02"})[name]
 return w.intro[name] and gate and w[gate]=="complete"
end
function P.story(w,name)
 if w.intro and (w.tss02~="complete" or not w.intro[name]) then return false end
 return w.tss01=="complete" and w.known~=nil and w.known[name]==true and windows[name](w)==true
end
function P.allowed(s,w,name)
 return s:unlocked() and P.ready(w,name) and not require("inner_shore").block(s,w,name)
end
-- Whether they come round at all. Only the story decides: a pause, a fall or a black screen sends nobody home.
function P.belongs(s,w,name)
 return s:unlocked() and P.story(w,name) and (name~="Troy" or w.troy=="early")
  and (name~="Aisha" or w.vk02=="unstarted" or w.vk02=="complete")
end
-- In person. Troy stops coming round once he is found out. Aisha is dead as far as the city knows
-- after vk02, but the Saints hide her, so she can be at the church as long as nobody is mid-story.
function P.present(s,w,name)
 return P.allowed(s,w,name) and (name~="Troy" or w.troy=="early")
  and (name~="Aisha" or w.vk02=="unstarted" or w.vk02=="complete")
end
function P.ready(w,name)
 if w.intro and (w.tss02~="complete" or not w.intro[name]) then return false end
 return not w.loading and windows[name] and w.single==true and w.free==true and w.replay==false
  and w.forced==false and not w.paused and w.tss01=="complete" and w.known
  and w.known[name]==true and windows[name](w)
end
function P.pointsFor(s,name)
 if name=="Lin" then return s.data.trust end
 return (s.data.contacts or {})[name] or 0
end
function P.set(s,name,points)
 if name=="Lin" then s.data.trust=points return end
 s.data.contacts=s.data.contacts or {}
 s.data.contacts[name]=points
end
local function award(s,name,key,amount)
 local d=s.data
 if d.awards[key] then return end
 d.awards[key]=true
 local have=P.pointsFor(s,name)
 P.set(s,name,have+require("inner_trust").gain(name,have,amount))
end
P.award=award
local function write(s,name,id,text,attempt)
 local d=s.data
 d.seen[id]=(d.seen[id] or 0)+1
 -- The player is in the conversation: that is not a text that waits to be read.
 table.insert(d.history,{who=name,id=id,text=text,channel=s.thread and s.thread.channel,read=s.thread and name~="Playa" or nil,attempt=attempt,
  contact=name=="Playa" and s.thread and s.thread.name or nil})
 return text
end
local roots=require("inner_roots")
local moments=require("inner_moments")
local stories=require("inner_stories")
local talks=require("inner_talks")
-- What this contact and the player say about one thing: a talk, a mission, how they grew up here, a moment.
function P.topic(s,name,index,visit)
 if index=="roots" then return roots.topic(s,name,visit) end
 if stories.is(index) then return stories.topic(s,name,index,visit) end
 if talks.is(index) then return talks.topic(s,name,index) end
 local t=moments.topic(s,name,index,visit)
 if not t then return end
 -- The player's own words come from inner_playa, so they open up with the level.
 t=require("inner_playa").voice(name,t,s:level(name))
 if visit then t[9],t[10],t[11]=t[2],t[name~="Lin" and s:level(name)>=2 and 4 or 3],t[7] end
 return t
end
-- What this contact may say here right now. Nil when the topic has nothing that fits.
function P.ways(s,w,name,index,visit)
 if visit and not P.present(s,w,name) then return end
 -- What she wants stolen is nothing for a text.
 if index=="favor" and not visit and require("inner_theft").host(s)==name then return end
 if index=="roots" and not roots.ready(s,w,name,visit) then return end
 if stories.is(index) and not stories.ready(s,w,name,index) then return end
 if talks.is(index) and not talks.ready(s,w,name,index,visit) then return end
 local topic=P.topic(s,name,index,visit)
 if not topic then return end
 -- Mourning intentionally names Lin after WR08. Its own availability checks
 -- confirm the loss, the witness and (for Aisha) Johnny's availability.
 if index=="lin" then
  if moments.available(s,w,name,index) then return {topic=topic} end
  return
 end
 local F,level=require("inner_facts"),s:level(name)
 local open=visit and {topic[10],topic[11]} or {topic[name~="Lin" and level>=2 and 4 or 3],topic[7]}
 if index=="favor" and name=="Aisha" and level==3 and not P.gatFree(w) then
  open[2]="Three CDs. Pick something I can sing in the car without losing my breath."
  topic[7]=open[2]
 end
 local way={topic=topic,open=F.only(w,name,open),reply={}}
 if #way.open==0 or not F.fits(w,name,visit and topic[9] or topic[2]) then return end
 for i=1,2 do
  local choice=topic[4+i]
  way.reply[i]=F.only(w,name,{choice[2],topic[8][i]})
  if #way.reply[i]==0 or not F.fits(w,name,choice[1]) then return end
 end
 return way
end
-- What there is to talk about now. question: whether they have something to ask as well.
function P.hand(s,w,name,visit,question)
 return talks.hand(s,w,name,visit,function(i) return P.ways(s,w,name,i,visit)~=nil end,question)
end
function P.open(s,w,name,index,visit)
 local past=index=="roots" or stories.is(index) or talks.is(index)
 if not past and not moments.available(s,w,name,index) then return end
 if visit and not visit() then return end
 if s.result then return end
 if s.phase~="idle" or not P.allowed(s,w,name) then return end
 local way=P.ways(s,w,name,index,visit)
 if not way then return end
 local topic=way.topic
 local key=name.."."..topic[1]
 local token=s:begin("conversation")
 s.thread={name=name,key=key,index=index,visit=visit,channel=visit and "in person" or "sms"}
 write(s,"Playa",key..".open",visit and topic[9] or topic[2])
 local prior=(s.data.memory or {})[key]
 if index=="finale" or topic[1]=="tags" or topic[1]=="theft" or talks.is(index) or (s.data.topicLevels or s.data.linLevels or {})[key]~=s:level(name) then prior=nil end
 local id=key..(prior and ".callback"..prior or ".answer")..".L"..s:level(name)
 -- Keep the first remembered response. Rotate between callback, alternate and original thereafter.
 local turn=s.data.seen[id] or 0
 local later=prior and turn%6==3 and topic[prior][4]
 local text=later or prior and topic[prior][3] or topic[name~="Lin" and s:level(name)>=2 and 4 or 3]
 if prior and turn%3==2 then text=topic[name~="Lin" and s:level(name)>=2 and 4 or 3] end
 if (prior and turn%3==1) or (not prior and turn%2==1) then
  text=topic[7]
 end
 if visit and not prior then
  id=id..".church"
  text=topic[10]~=topic[11] and require("inner_variants").pick(s,id,topic[10],topic[11]) or topic[10]
 end
 if not visit and stories.is(index) then text=require("inner_variants").pick(s,id,topic[4],topic[7]) end
 if way.open and not require("inner_facts").fits(w,name,text) then text=way.open[1+turn%#way.open] end
 return token,write(s,name,id,text)
end
function P.reply(s,w,token,index)
 local t=s.thread
 if not t or token~=s.token or s.phase~="conversation" or w.paused and w.single==true and w.replay==false then return end
 if (t.visit and (not t.visit() or not P.present(s,w,t.name))) or not P.allowed(s,w,t.name) then s:stop("story hold");return end
 if index~=1 and index~=2 then return end
 if t.index~="roots" and not stories.is(t.index) and not talks.is(t.index) and not moments.available(s,w,t.name,t.index) then s:stop("story hold");return end
 local way=P.ways(s,w,t.name,t.index,t.visit)
 if not way then s:stop("story hold");return end
 local topic=way.topic
 local choice=topic[4+index]
 local key=t.key.."."..index
 write(s,"Playa",key..".choice",choice[1])
 s.data.memory=s.data.memory or {}
 s.data.memory[t.key]=4+index
 s.data.topicLevels=s.data.topicLevels or s.data.linLevels or {}
 s.data.topicLevels[t.key]=s:level(t.name)
 -- Talk earns a little at each level of trust, more for the answer they think more of, and hours later one more point.
 local had=s:level(t.name)
 if talks.is(t.index) then
  local paid=t.key..".L"..had
  if s.data.awards[paid] then award(s,t.name,paid.."/"..(s.data.clock or 0)//talks.again,1)
  else award(s,t.name,paid,talks.points(t.name,t.index,index)) end
 end
 local V=require("inner_variants")
 local level=s.data.topicLevels[t.key]
 local other=topic[8][index]
 -- A one-time answer has no second version to rotate.
 local said=other==choice[2] and other or V.pick(s,key..".reply.L"..level,choice[2],other)
 if way.reply and not require("inner_facts").fits(w,t.name,said) then said=way.reply[index][1] end
 local answer=write(s,t.name,key..".reply",said)
 if t.index=="roots" then s.data.seen["roots."..t.name]=1
 elseif stories.is(t.index) then stories.answered(s,t.name,t.index)
 elseif talks.is(t.index) then talks.answered(s,t.name,t.index,had)
 else moments.answered(s,w,t.name,t.index,index) end
 if t.visit then talks.met(s,t.name) end
 s:stop("conversation complete")
 return answer
end
-- Only a confirmed attempt on the current timeline may produce a result.
local missions={vk07=true,lc07=true,vk05=true,wr08=true,tss02=true,lc02=true,vk01=true,vk02=true,tss01=true,wr01=true,wr02=true,wr03=true,wr04=true,wr05=true,wr06=true,wr07=true,vk04a=true}
function P.undecided(e) return e~=nil and (e.result=="failed" or e.result=="cancelled") and not e.choice end
-- Who a finished mission counts with, and for how much.
function P.reward(id)
 if id=="wr01" then return "Lin",P.points.wr01 end
 local row=moments.done[id]
 if row then return row[1],moments.points end
end
function P.trustOf(h) return h.who~="Playa" and h.who or h.contact or "Lin" end
-- The next mission may start before a finished one could be mentioned. The trust still
-- counts if the contact heard; the message does not arrive late.
local function bank(s,w)
 local e=s.result
 if not e or e.result~="complete" or w[e.id]~="complete" then return end
 local name=e.id=="wr01" and "Lin" or (moments.done[e.id] or {})[1]
 local soon=setmetatable({free=true,forced=false,paused=false},{__index=w})
 if name and w[name:lower().."Informed"]==true and P.allowed(s,soon,name) then
  award(s,name,e.id,e.id=="wr01" and P.points.wr01 or moments.points)
 end
end
P.bank=bank
function P.start(s,w,id)
 s.backupWitness=nil
 if id~="tss01" and not s:unlocked() then return end
 -- A mission we do not follow still replaces the last one's retry or comment, never its reward.
 if not missions[id] and w.single==true and w.replay==false and s.result and s.result.result~="complete" then s.result=nil end
 if not missions[id] or w.single~=true or w.replay~=false or w[id]=="complete" then return end
 bank(s,w)
 s:stop("mission")
 w.free=false
 s.beforeMission={data=s:snapshot(),day=w.day,status=w[id]}
 w[id]="active"
 s.mission=id
 return s:begin("mission")
end
function P.finish(s,w,token,result,reason,condition,contact)
 if s.phase~="mission" or s.token~=token or not s.mission or w.replay~=false or w.single~=true then return false end
 if result~="complete" and result~="failed" and result~="cancelled" then return false end
 local id=s.mission
 if result~="complete" then s.backupWitness=nil end
 if not contact and id:match("^wr0[1-5]$") then contact="Lin" end
 if type(contact)~="string" then contact=nil end
 if result=="complete" then require("inner_reminders").close(s,id) end
 w[id]=result
 local before=s.beforeMission
 s:stop(result)
 s.result={before=before,id=id,result=result,token=token,reason=reason,condition=condition,contact=contact,informed=contact and w[contact:lower().."Informed"]==true}
 return true
end
function P.retry(s,w,token)
 local e=s.result
 if not P.undecided(e) or e.token~=token or not e.before or w.single~=true or w.replay~=false
  or w.loading or w[e.id]~=e.result then return end
 s.data,w.day,w[e.id]=e.before.data,e.before.day,e.before.status
 s:stop("retry")
 w.recovering=false
 return P.start(s,w,e.id)
end
function P.decline(s,token)
 local e=s.result
 if not e or e.token~=token or not P.undecided(e) then return false end
 e.choice,e.wait,e.calls="decline",0,0
 return true
end
-- Once free roam has returned, a later hospital trip or arrest is its own event.
function P.condition(s,token,value)
 local e=s.result
 if not e or e.token~=token or e.returned or (e.result~="failed" and e.result~="cancelled") or
    (value~="hospital" and value~="arrest") or
    (e.condition and e.condition~="alive") then return false end
 e.condition=value
 return true
end
-- Free roam can return before the player answers the retry screen. The result waits for
-- P.decline, a retry or a load. An answer that never comes is dropped without a word.
-- A finished mission waits too while it is unknown whether its contact heard. After the
-- same limit it is settled with whatever is known, which may mean no message or reward.
local function unheard(s,w,e)
 if e.result~="complete" or e.id=="tss01" then return false end
 local name=e.id=="wr01" and "Lin" or (moments.done[e.id] or {})[1]
 return name~=nil and (w[name:lower().."Informed"]==nil or not w.known or w.known[name]==nil)
end
function P.resume(s,w,dt)
 local event=s.result
 if not event or s.phase~="idle" or w.free~=true or w.forced~=false or w.paused or w.loading then return end
 if w.replay~=false or w.single~=true or w[event.id]~=event.result then s.result=nil;return end
 if P.undecided(event) or w.recovering or unheard(s,w,event) then
  if not w.recovering then event.returned=true end
  local ok=dt==nil or dt>=0
  if ok then event.wait=(event.wait or 0)+(dt or 0) end
  if not dt or dt==0 then event.calls=(event.calls or 0)+1 end
  local over=(event.wait or 0)>P.hold or (event.calls or 0)>P.calls
  if event.result~="complete" then
   if over or not ok then s.result=nil end
   return
  end
  if not over then return end
 end
 s.result=nil
 if event.result~="complete" then return require("inner_exits").deliver(s,w,event) end
 if event.id=="tss01" then
  if event.result=="complete" and not s:unlocked() and P.ready(w,"Julius") then
   s:sync(w)
   local h=s.data.history[#s.data.history]
   h.attempt=event.token
   return h.text
  end
  return
 end
 if event.id=="tss02" and w.intro and not w.intro.Julius then return end
 if event.id~="wr01" then
  local name,key,text=moments.complete(s,w,event.id,award)
  return name and write(s,name,key,text,event.token)
 end
 if event.id~="wr01" or not P.allowed(s,w,"Lin") or w.linInformed~=true then return end
 if event.result=="complete" then
  local level=s:level()
  award(s,"Lin","wr01",P.points.wr01)
  if not s.data.seen["wr01.done"] then
   local V=require("inner_variants")
   return write(s,"Lin","wr01.done",V.pick(s,"wr01.done",({"Truck's in. Don't get a big head. I got something else for you.",
    "You got the truck home and it's still got doors. I'm shocked.",
    "Truck's here. I had twenty bucks on you wrecking it, asshole.",
    "Truck's in one piece and so are you. Fine. I'm impressed. Shut up."})[level],V.favor.done),event.token)
  end
 end
end
-- The one ordered entry point for a live update, so nothing needs its own hook.
-- Loading drops everything; a mission holds; its result speaks before anything else.
-- dt is unpaused seconds since the last call. It expires messages nobody answered, and
-- runs the play clock in s.data.clock that keeps exit comments apart.
function P.tick(s,w,day,facts,dt)
 if type(w)~="table" or w.loading then s:stop("loading");return end
 if dt and dt>=0 and w.single==true and w.replay==false and not w.paused then
  s.data.clock=(s.data.clock or 0)+math.min(dt,1)
 end
 if s.phase=="mission" then s:sync(w);return end
 local text=P.resume(s,w,dt and math.min(dt,1))
 -- Sync may send Lin's first invite. It waits a tick when a result has just spoken.
 if not text then s:sync(w) end
 if dt and dt>=0 then require("inner_theft").step(s,w,math.min(dt,1));require("inner_tasks").step(s,w,math.min(dt,1)) end
 if dt and s.token then
  -- A slow frame counts as one second. S:step still rejects a broken clock.
  local n=#s.data.history
  s:step(w,math.min(dt,1),s.token)
  if not text and #s.data.history>n then text=s.data.history[#s.data.history].text end
 end
 if not text then
  local name,key,said=require("inner_favors").check(s,w,award)
  text=name and write(s,name,key,said)
 end
 if not text then text=require("inner_theft").news(s,w) end
 if not text and dt then require("inner_briefs").tick(s,w) end
 if not text and day then text=require("inner_reminders").day(s,w,s.id,day,facts) end
 return text
end
return P
