local P=require("inner_progress")
local M={days={2,3,7},loss={0,5,20},extra=5,cap=35,percent=100}
-- 0 keeps the reminders and turns the trust loss off.
function M.configure(value)
 value=tonumber(value)
 if not value or value~=value then return M.percent end
 M.percent=math.max(0,math.min(100,math.floor(value)))
 return M.percent
end
local voice={
 Lin={"I need a driver, not a pen pal.","Do I have to do this myself?","A fucking week. What is wrong with you?","I really thought you had my back."},
 Gat={"I'm loaded and I'm bored.","Get your ass over here already.","Seven days, man. What the fuck?","I vouched for you."},
 Julius={"Get on it when you can.","Don't make me ask twice.","That's a week, playa.","I thought I knew you better than that."},
 Dex={"I had it down for yesterday.","What are you, on salary?","A week, man. I could've walked there and back.","I put my name on you."},
 Troy={"Not to nag, but that job's still sitting there.","What, you lose the address?","It's been a week. What do I tell people?","I vouched for you, man."},
 Aisha={"And I'm not a patient woman.","I got dressed for this.","A week? Are you kidding me?","I told people you were reliable."}
}
-- One explicit assignment per stable campaign job, never a map discovery.
function M.assign(s,w,id,owner,kind)
 if type(id)~="string" or id=="" or not voice[owner] or not P.allowed(s,w,owner)
 or (kind~="mission" and kind~="stronghold") or w[id]=="complete" then return false end
 local d=s.data
 d.jobs=d.jobs or {}
 if d.jobs[id] then return false end
 d.jobs[id]={owner=owner,kind=kind,age=0,stage=0}
 return true
end
-- Finishing the late work repairs half of what the wait cost, once none is left.
local function settle(s,name)
 local d=s.data
 local lost=(d.lost or {})[name] or 0
 if lost<=0 then return end
 for _,j in pairs(d.jobs or {}) do
  if j.owner==name and not j.closed and j.stage>=2 then return end
 end
 d.lost[name]=nil
 lost=math.ceil(lost/2)
 P.set(s,name,P.pointsFor(s,name)+lost)
 require("inner_trust").ease(s,name,2)
end
function M.close(s,id)
 local j=(s.data.jobs or {})[id]
 if j and not j.closed then j.closed=true;settle(s,j.owner) end
end
-- One reconciled campaign-day event. Missing days are never backfilled.
-- facts[id] confirms continued availability throughout the interval.
function M.day(s,w,session,day,facts)
 local d=s.data
 if s.id~=session or type(day)~="number" or day%1~=0 or day<1 or day<=(d.jobDay or 0)
 or type(facts)~="table" or w.replay~=false or w.single~=true then return end
 d.jobDay=day
 if s.phase~="idle" or s.result or w.recovering or w.control~=true or w.paused or w.forced~=false or w.free~=true then return end
 local groups,counts={},{}
 for id,j in pairs(d.jobs or {}) do
  local f=facts[id]
  if w[id]=="complete" then M.close(s,id) end
  if not j.closed and type(f)=="table" and f.open==true and f.actionable==true and
     P.allowed(s,w,j.owner) and w[id]~="active" then
   j.age=j.age+1
   if j.kind=="stronghold" and j.age>=M.days[3] then counts[j.owner]=(counts[j.owner] or 0)+1 end
   local step=j.age>=M.days[3] and 3 or j.age>=M.days[2] and 2 or j.age>=M.days[1] and 1 or 0
   -- Whoever stands next to the player does not send a text about it. It comes the day after.
   if step>j.stage and not (w.blockedTalk or {})[j.owner] then
    local g=groups[j.owner]
    if not g or step>g.step or (step==g.step and id<g.id) then
     groups[j.owner]={id=id,step=step,j=j,f=f}
    end
   end
  end
 end
 local best
 for _,name in ipairs(P.names) do
  local g=groups[name]
  if g and (not best or g.step>best.step) then best=g end
 end
 if best then
  local name,g=best.j.owner,best
   local loss,holds=0,false
   for id,j in pairs(d.jobs) do
    local f=facts[id]
    if j.owner==name and not j.closed and type(f)=="table" and f.open==true and f.actionable==true and w[id]~="active" then
     for i=1,3 do
      if j.stage<i and j.age>=M.days[i] then
       j.stage=i
       loss=math.max(loss,M.loss[i])
       if i==3 and j.kind=="stronghold" then holds=true end
      end
     end
    end
   end
   if holds then loss=loss+math.max(0,(counts[name] or 0)-1)*M.extra end
   g.level=s:level(name)
   -- A week counts a lot, but one late job alone never takes a level (inner_trust.lua). The reminder is the warning.
   local points=math.floor(math.min(loss,M.cap)*M.percent/100)
   if points>0 then
    d.lost=d.lost or {}
    d.lost[name]=(d.lost[name] or 0)+require("inner_trust").lose(s,name,loss>M.loss[2] and "severe" or "mild",{points=points,calm=true,quiet=true})
   end
 end
 if not best then return end
 local j,f,i=best.j,best.f,best.step
 local who=j.owner
 local subject=j.kind=="mission" and "That job" or "That stronghold"
 local V=require("inner_variants")
 -- They say what it is about. The first time that is all.
 local own=require("inner_brief_words").nag[best.id]
 local more=i>1 and " "..voice[who][i] or ""
 local text=own and V.pick(s,"nag."..best.id,own[1]..more,own[2]..more) or V.pick(s,who..j.kind..i,subject.." is still waiting. "..voice[who][i],
    V.nag[who][i].." "..subject.."'s still open.")
 if i==3 and best.level>=3 then text=text.." "..voice[who][4] end
 if i==3 and who~="Julius" and not d.leader and f.juliusKnows==true and not (w.blockedTalk or {}).Julius and P.allowed(s,w,"Julius") then
  local name=who=="Gat" and "Johnny" or who
  text=V.pick(s,"leader."..who,name.."'s been waitin' on you a week. Go see about it.",
    "It's been a week, playa. "..name.." shouldn't have to ask me where you are.")
  who="Julius"
  d.leader=true
 elseif f.witnessed==true and f.confirmedComplete==true and voice[f.other] and f.other~=who and w.known[f.other]==true
  and P.allowed(s,w,f.other) and require("inner_facts").fits(w,who,f.other) then
  text="Heard you helped "..f.other..". "..text
 end
 local key="reminder."..best.id.."."..i
 table.insert(d.history,{id=key,text=text,who=who})
 if who==j.owner then require("inner_host").sent(s,who,best.id,text) end
 return text
end
return M
