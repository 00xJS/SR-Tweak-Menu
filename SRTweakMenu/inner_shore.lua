local P=require("inner_progress")
local M={}
local cell={256.7,-6.4,141.7}
local high={290,3.9,148.6}
local door={256,-3.9,127.8}
local home={-718.9,-3.99,54.5}
local bank={1122.2,3.8,-827.1}
local shore={1160.8,-5.7,-832.3}
local function flat(a,b) return math.sqrt((a[1]-b[1])^2+(a[3]-b[3])^2) end
local function near(a,b,r) return flat(a,b)<r and math.abs(a[2]-b[2])<3 end
local function roll(s,k) return require("inner_replay").roll(s,k) end
local function free(s,w)
 return w.single==true and w.replay==false and w.free and not w.paused and not w.forced and not w.down
  and s.phase=="idle" and not s.result and not s.task and not s.job and not s.rider and not s.data.theftJob and not s.data.tagJob
  and w.tasks and not w.tasks.off and (w.tasks.room or 0)>0
end
local function mail(s,n,k,text) require("inner_rides").mail(s,n,"station."..k,text) end
local function talk(s,n,text) if s.api.say then s.api.say(n,text) end end
-- Who is in there with them: a gang, the police, both at each other's throats, or both and some Saints who went in early.
-- (an offer from before 2.6.199 says nothing: a gang)
local function side(n) return n<45 and "gang" or n<65 and "police" or n<85 and "clash" or "war" end
M.side=side
local news={
 gang="They've got %s at the old police station in Shivington. Get back to me.",
 police="The cops are holding %s at the old police station in Shivington. Get back to me.",
 clash="Somebody grabbed %s. Old police station in Shivington, and the cops just showed up. Get back to me.",
 war="Somebody grabbed %s. A couple of ours already went in. Old police station in Shivington. Get back to me."}
local go={police=" It's all cops in there.",clash=" Let 'em shoot each other first.",war=" Watch who you shoot. Some of 'em are ours."}
-- What the one who sent the player says about it, by trust.
M.ends={
 Julius={
  dead={"We lost 'em. Come by the church.","They're gone. Get back here before we lose you, too.","I sent you in there. That's on me as much as you.","Come home. We'll bury our people together."},
  arrest={"They locked you up, too? Come see me when you're out.","You got arrested on a jailbreak? Lord. Come see me.","I'll send somebody else in. Keep your mouth shut till they let you out.","I got a lawyer on it. Don't say a word till he gets there."},
  death={"Heard they carried you out. Somebody else is going in.","Rest up. We'll get our people another way.","Listen to the doctor. I'll handle Shivington.","You scared me, playa. Stay in that bed. I'll handle Shivington."},
  left={"You walked out on our people. Think about that.","You left 'em in there. I had to send somebody else.","That ain't like you. Somebody else got 'em out.","I don't know what happened, but we don't leave our people. Come talk to me."},
  soon={"Our people are still in Shivington.","Clock's running on Shivington, playa.","They're still sitting in that station. I'd move today.","I know you got a lot going on. Shivington can't wait past today."},
  home={"They made it back. Good work.","Both feet back on the Row. Good work, playa.","They told me what you did in there. I'm proud of you.","I looked up and there they were. I knew it'd be you."},
  fast={"That was quick. Good work.","Already? Damn. Good work, playa.","You didn't waste a minute. Folks noticed.","I'd just hung up the phone. Nobody else moves like that for us."}},
 Dex={
  dead={"We lost them. Come back, and we'll talk.","It went bad. Get out of there.","That was my plan, too. Come back in one piece.","It's not on you. Just get back here."},
  arrest={"Great. Now I have two people to get out.","You got arrested breaking into a police station. Think about that one.","Don't say anything. I'm already on the phone.","Sit tight. Don't talk to anybody till I get there."},
  death={"Get patched up. I'll find another way in.","Doctors first. I'll get Julius out.","Stay put. I've got a second plan.","Don't get up. I mean it. I've got this one."},
  left={"You left Julius in there? I had to call in favors.","I covered for you with Julius. Once.","I told Julius you got held up. Don't make me lie for you again.","That wasn't like you. What happened in there?"},
  soon={"Julius is still in Shivington.","You've got till the end of the day to get Julius.","Julius is still in that station. Today's our last good shot.","I've been over it all night. It has to be today."},
  home={"Everybody's back. Good work.","They're home. Nice job.","All of them, in one piece. You make me look smart.","They're home. I can finally sit down."},
  fast={"That was fast. Good.","Back already? I hadn't finished the plan.","I was still drawing the floor plan. Nice work.","You beat my best guess by hours. I'm keeping this one."}}}
local function word(s,who,key)
 local list=(M.ends[who] or M.ends.Julius)[key]
 return list[s:level(who)]
end
function M.block(s,w,n)
 local d=s.data
 return d.station and d.station.person==n or d.stationQuiet and d.stationQuiet.name==n and w.calendar and w.calendar<d.stationQuiet.untilDay
end
function M.tick(s,w)
 if not w.calendar or not w.finished or not w.finished.projects_police or not free(s,w) then return end
 local d=s.data
 local j=d.station
 if j then
  if not P.story(w,j.caller) or j.person and not P.story(w,j.person) then d.station=nil;d.nextStation=w.calendar+2;return end
  if not d.seen["station."..j.key] then
   for _,m in ipairs(d.mail or {}) do if m.id=="station."..j.key then return end end
   d.station=nil;return
  end
  j.start=j.start or w.calendar
  -- Two days to go: a word about it on the second one.
  if j.days>1 and w.calendar-j.start==j.days-1 and not j.told then j.told=true;mail(s,j.caller,"soon",word(s,j.caller,"soon")) end
  if w.calendar-j.start>=j.days then
   d.station=nil;d.nextStation=w.calendar+4
   local n=j.person or j.caller
   local lv=s:level(n)
   if lv==4 then d.finales[n]=nil;P.set(s,n,75)
   elseif lv>1 then P.set(s,n,lv==3 and 74 or 29) end
   d.stationQuiet={name=n,untilDay=w.calendar+1}
   mail(s,j.caller,"late",j.person and j.person.." got out. Give it a day before you come around." or "Somebody else had to go get our people. Where were you?")
  end
  return
 end
 if not P.present(s,w,"Julius") or not w.absent or (d.nextStation or 0)>w.calendar then return end
 if d.checkStation==w.calendar then return end
 d.checkStation=w.calendar
 local k="rescue"..w.calendar
 if roll(s,k)>29 then return end
 local pool={"Saint","Saint","Saint"}
 for _,n in ipairs({"Aisha","Gat","Dex","Troy","Julius"}) do
  local busy=false
  for id,v in pairs(w.open or {}) do
   if v.actionable then for _,who in ipairs(require("inner_backup").busy[id] or {}) do if n==who then busy=true end end end
  end
  if not busy and w.absent[n] and P.present(s,w,n) and (n~="Julius" or P.present(s,w,"Dex")) and not require("inner_hospital").away(s,n) then pool[#pool+1]=n end
 end
 local n=pool[1+roll(s,k.."who")%#pool]
 local caller=n=="Julius" and "Dex" or "Julius"
 local count=math.min(w.tasks.room,1+roll(s,k.."number")%2)
 local person=n~="Saint" and n or nil
 d.station={key=k,caller=caller,person=person,count=count,days=1+roll(s,k.."days")%2,foe=roll(s,k.."gang")%3,high=roll(s,k.."floor")<30,side=side(roll(s,k.."side"))}
 local subject=person and (count==2 and n.." and one of ours" or n) or count==2 and "two of our people" or "one of our people"
 mail(s,caller,k,(news[d.station.side]:format(subject)))
end
function M.rows(s,w,n,visitor,add)
 if not free(s,w) then return end
 local j=s.data.station
 if j and j.caller==n and j.start and w.tasks.room>=j.count then
  add("I'll get them out of Shivington.",function()
   if not free(s,w) or s.data.station~=j or w.tasks.room<j.count then return "Expired choice" end
   s.task={name=n,kind="rescue",special=true,job=j,stage="go",time=0,team=0,foe=j.side~="police" and j.foe or nil,place={at=door}}
   return (j.high and "Top floor. Get 'em back to the church." or "Downstairs in the cells. Bring 'em home.")..(go[j.side] or "")
  end)
 end
 if n~="Gat" or not visitor or not (w.guests or {}).Gat or s.data.canalDone or w.wr08~="complete" or not P.present(s,w,n) then return end
 local after=(w.finished or {}).wr09 or (w.past or {}).wr09
 if not after and roll(s,"canal"..tostring(w.calendar))>=15 then return end
 add("Wanna see where I came up?",function()
  if not free(s,w) or not w.guests.Gat or s.data.canalDone or not P.present(s,w,n) then return "Expired choice" end
  s.task={name=n,kind="canal",special=true,after=after,stage="go",time=0,team=0,place={at=bank},with=true,guest=w.guests.Gat}
  return after and "Yeah. Just us. You drive." or "Yeah. And if I see one of Price's boys, you pull over."
 end)
end
function M.car(s,t)
 return {
 {"Gat",({"How far did you swim?","You remember which way the car went in?","You can pull over if you need to.","I kept driving out here. Never could bring myself to stop."})[s:level("Gat")]},
 {"Playa",({"Long way.","I lost track.","I just kept kicking till I got air.","First thing I did when I got out was look for her."})[s:level("Gat")]},
 {"Gat",({"She said you could drive. That's all she'd tell me.","She'd check on your car every time you came by.","She made me promise I'd look out for you. Like you needed it.","She'd call me after you dropped her off. Just to tell me what you two got up to."})[s:level("Lin")]},
 {"Playa",({"Didn't know.","She never said.","I wish I'd known that.","I keep thinking I should've gone back under."})[s:level("Lin")]},
 {"Gat",t.after and "I thought killing Price would shut me up about it." or "Price is still breathing. That part I can fix."},
 {"Gat",s:level("Gat")>=3 and "You got out. Don't you ever apologize to me for that." or "She'd have told you to keep swimming."}}
end
-- Stock exterior markers from the local city map. A flight of stairs or a
-- shop interior is not a valid spawn just because the route can reach it.
local stops={
 {label="Chinatown",at={428.8,-3.8,453.2}},
 {label="the Suburbs",at={145.7,21.2,-1547.6}},
 {label="the Ultor Dome",at={794.9,-3.8,70.2}}
}
local function finishRide(s)
 s.data.canalDone=true
 P.award(s,"Gat","canal",5)
end
local function propose(s,w,t)
 finishRide(s)
 if not w.tasks or w.tasks.off or w.modelSlot==false then return false end
 local site=stops[1+roll(s,"canal.stop")%#stops]
 t.stage,t.phaseTime,t.place="choice",0,site
 local before={
  "Price still has boys in "..site.label..". I'm going. You in?",
  "Some of Price's crew hang around "..site.label..". I want a word.",
  "I know where Price's boys go when they think nobody's looking. Come with me?",
  "I can't just drive back to church. I know where to find some of his boys."
 }
 local after={
  "A couple of Rollerz still hang around "..site.label..". You coming?",
  "Price is gone. A few of his boys never got the news. You up for one more stop?",
  "There's still a few Rollerz over by "..site.label..". I don't feel like going alone.",
  "I don't wanna go back yet. Couple of Rollerz are still out there. Ride with me?"
 }
 t.question={who="Gat",text=(t.after and after or before)[s:level("Gat")],canal=true}
 return true
end
function M.window(s)
 local t=s and s.task
 local q=t and t.kind=="canal" and t.stage=="choice" and t.reply==nil and t.question
 if not q then return end
 local function choose(go)
  if s.task==t and t.question==q and t.reply==nil then t.reply=go end
 end
 return q,{
  {label="I'm with you",run=function() choose(true) end},
  {label="Let's leave it here",run=function() choose(false) end}
 }
end
local function finish(s,w,t)
 s.task=nil
 if t.kind=="canal" then
  finishRide(s)
  if t.won then
   local lines=t.after and {"That's all of 'em. Let's go.","I thought that'd feel better.","Come on. I wanna get out of here.","Thanks for coming. I didn't want to do that alone."}
    or {"Few less guys for Price to hide behind.","That felt good. Price is gonna feel better.","I hope one of 'em calls Price. I want him to know.","I needed you on this one. Next time we find Price."}
   talk(s,"Gat",lines[s:level("Gat")])
  else
   talk(s,"Gat",t.after and "Come on. She'd kick my ass if she saw me standing here all day." or "We'll deal with Price when we find him.")
  end
 else
  local j=t.job
  if j~=s.data.station then return end
  s.data.station=nil;s.data.nextStation=w.calendar+4
  local fast=w.calendar==j.start
  P.award(s,j.person or j.caller,j.key,fast and 6 or 3)
  require("inner_gifts").money(s,j.caller,fast and 60000 or 30000)
  -- The same day: the street hears about it.
  if fast and s.api.gift then s.api.gift("respect") end
  if j.person then
   local lines=fast and {"Didn't figure they'd send you.","I had 'em figured for two more days. I owe you one.","I told those assholes you were coming. They laughed.",j.high and "I heard shots downstairs. Knew it was you." or "I heard you on the stairs. Knew it was you."}
    or {"Took you long enough.","You stop to eat on the way?","I started counting cracks in the wall. I know all of 'em.","I almost quit listening for you. Don't let me do that again."}
   talk(s,j.person,lines[s:level(j.person)])
  else mail(s,j.caller,"home",word(s,j.caller,fast and "fast" or "home")) end
 end
end
-- It went wrong: how, and what is said about it. Somebody else gets them out, and the one who sat there needs a day.
local function lost(s,w,t,why)
 local j=t.job
 s.task=nil
 if j~=s.data.station then return end
 s.data.station=nil
 s.data.nextStation=(w.calendar or 0)+(why=="left" and 2 or 1)
 if j.person and w.calendar then s.data.stationQuiet={name=j.person,untilDay=w.calendar+1} end
 local text=word(s,j.caller,why)
 if why=="dead" and j.person then text=j.person.." got hit bad in there. The doctor says to give it a day." end
 mail(s,j.caller,why,text)
end
M.away=45
function M.step(s,w,t,dt)
 if w.paused or s.phase~="idle" then return end
 local c=w.task or {}
 if t.fell then
  if t.job then return lost(s,w,t,t.fell) end
  s.task=nil
  return
 end
 if t.job and c.dead and w.calendar then return lost(s,w,t,"dead") end
 if w.down or c.lost or not P.story(w,t.name) or t.job and (not w.calendar or t.job.person and not P.story(w,t.job.person)) then
  if t.job then
   s.data.station=nil
   s.data.nextStation=(w.calendar or 0)+1
   -- Nobody could be put in there, or there was no room for them along with the player.
   if c.lost and P.story(w,t.name) then mail(s,t.job.caller,"blocked","No way in there today. We'll find another way.") end
  end
  s.task=nil
  return
 end
 if not w.free or w.forced or not w.single or w.replay then return end
 t.time=t.time+dt
 if t.time>1200 then
  if t.job then return lost(s,w,t,"left") end
  s.task=nil
  return
 end
 if t.kind=="canal" then
  if not c.joined then if t.time>35 then s.task=nil end;return end
  if t.stage=="go" then
   if not c.seated then return end
   t.lines=t.lines or M.car(s,t)
   t.wait=(t.wait or 1)-dt
   if t.wait<=0 and #t.lines>0 then
    local l=table.remove(t.lines,1);talk(s,l[1],l[2]);t.wait=3+#l[2]*.06
   elseif c.bank and #t.lines==0 and t.wait<=0 then
    t.stage="walk";t.place={at=shore};talk(s,"Gat","Show me where you got out.")
   end
  elseif t.stage=="walk" and c.shore then
   if not propose(s,w,t) then finish(s,w,t) end
  elseif t.stage=="choice" then
   t.phaseTime=t.phaseTime+dt
   if t.reply==true then
    t.stage,t.phaseTime,t.question="crew",0,nil
   elseif t.reply==false or t.phaseTime>=25 then finish(s,w,t) end
  elseif t.stage=="crew" then
   t.phaseTime=t.phaseTime+dt
   if c.crewDone then t.won=true;finish(s,w,t)
   elseif c.crewGone or t.phaseTime>=420 then
    s.task=nil
    if c.joined then talk(s,"Gat",c.crewGone=="empty" and "Nobody here. They must've heard we were coming." or "Forget it. They're long gone by now.") end
   end
  end
 else
  -- Drove off without them.
  t.away=c.far and (t.away or 0)+dt or 0
  if t.away>=M.away then return lost(s,w,t,"left") end
  if c.enter then t.stage="find";t.place={at=t.job.high and high or cell} end
  if c.joined then t.stage="home";t.place={at=home} end
  if t.stage=="home" and c.home and c.joined then finish(s,w,t) end
 end
end
function M.status(t,c)
 if t.kind=="canal" then
  local goal=t.stage=="walk" and "Walk down to the canal with Johnny" or not c.seated and "Get in a car with Johnny" or c.bank and "Stay with Johnny" or "Drive Johnny to the canals"
  if t.stage=="choice" then return end
  if t.stage=="crew" then
   goal=c.crewLive and "Take out the Rollerz with Johnny" or "Head to "..t.place.label.." with Johnny"
  end
  return {goal=goal,key="Johnny"}
 end
 local first=c.health and c.health[1] or nil -- (empty in the moment one of them goes down)
 local goal=t.stage=="go" and "Go to the Shivington police station" or t.stage=="home" and "Bring the Saints to the church" or t.job.high and "Find the Saints upstairs" or "Get the Saints out of the cells"
 return {goal=goal,key="Saints",health=first and c.health,part=first and first.part,label=first and first.name}
end
return M

