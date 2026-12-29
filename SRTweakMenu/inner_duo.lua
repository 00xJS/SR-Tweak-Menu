-- Shared progress is saved. The pitch belongs to one page, the crew and targets to one job.
local P=require("inner_progress")
local D={}
local names={"Gat","Aisha"}
local function ready(s,w)
 if s.phase~="idle" or s.result or s.task or s.job or s.data.tagJob or require("inner_theft").busy(s)
  or w.down or not w.tasks or w.tasks.off or (w.tasks.room or 0)<2 or require("inner_late").angry(w) then return false end
 local need=((w.guests or {}).Gat and 0 or 1)+((w.guests or {}).Aisha and 0 or 1)
 if need>(w.tasks.actorRoom or 4) or need>0 and w.modelSlot==false or require("inner_social").layingLow(s,w) then return false end
 for _,n in ipairs(names) do
  if not P.present(s,w,n) or not P.work(w,n) or require("inner_hospital").away(s,n) or require("inner_trust").mad(s,n)
   or (w.leaving or {})[n] or not ((w.guests or {})[n] or (w.absent or {})[n]) then return false end
 end
 return true
end
function D.tick(s,w)
 if s.data.duo or not w.tasks or require("inner_ledger").hung(s,"Aisha")<10 or not ready(s,w) then return end
 s.data.duo={done={}}
 require("inner_rides").mail(s,"Gat","duo.ask",s:level("Gat")>=3 and
  "Eesh says I can't teach her a damn thing. Come to church. She listens to you." or
  "Come by the church. I'm trying to talk Eesh into learning to shoot.")
end
local function site(c,foe,used)
 for _,list in ipairs({c.turf or {},c.former or {}}) do
  for _,v in ipairs(list) do
   if (v.owner==foe or v.owner=="ours" and v.former==foe) and not used[v.nav] then
    used[v.nav]=true
    return v
   end
  end
 end
end
local function choose(w,key)
 local c=w.tasks
 if key=="safe" then
  if w.hour and w.hour>=6 and w.hour<22 and #(c.stores or {})>=5 then return {kind="rob"} end
 elseif key=="kings" then
  local v=site(c,1,{})
  if v then return {kind="turf",place=v,foe=1} end
 elseif key=="block" then
  local pick
  for _,id in ipairs(require("inner_world").strongholds) do
   local v=(w.open or {})[id]
   if v and v.actionable then
    local foe=require("inner_tasks").holds[id:match("^%a+")]
    if foe and (not pick or id<pick.id) then pick={kind="hold",id=id,foe=foe} end
   end
  end
  if pick then return pick end
  if not w.open then return end
  local sites,used={},{}
  for i=0,2 do sites[i]=site(c,i,used);if not sites[i] then return end end
  return {kind="turf",sites=sites,place=sites[0],foe=0}
 end
end
local function start(s,w,key,plan)
 local d=s.data.duo
 if not ready(s,w) or d.done[key] then return "Expired choice" end
 local t=choose(w,key)
 if not t or t.kind~=plan.kind or t.id~=plan.id then return "Expired choice" end
 t.name,t.crew,t.team,t.duo,t.stage,t.time="Gat",{"Gat","Aisha"},0,key,"go",0
 t.left,t.round,t.count=900,1,0
 if t.kind=="rob" then t.stores=require("inner_tasks").route(s,w.tasks.stores,5);t.next,t.dark=1,0 end
 s.task,s.taskAsk=t,nil
 return "I'm coming. Johnny, you get in the back."
end
local prompts={
 {"Johnny thinks I'll freeze. What if he's right?","He says I'll freeze. You ever seen me freeze?","Remember my first show? I threw up twice. What if I freeze?","You know when I'm scared. What if I can't move?"},
 {"And who's gonna watch my back?","So I get to be the bait?","Which one of you two's watching my back?","When he takes off after somebody, who's staying with me?"},
 {"If I say stop, we stop?","And I get a say in when we leave?","If I say we're done, you gonna listen?","Promise you'll take me home if I've had enough?"}}
local answers={
 {{"Then we wait.","Nobody's rushing you.","Let him run his mouth. You just breathe.","You still went out there and sang, didn't you?"},"Make him eat it."},
 {{"Johnny.","Johnny. I'm driving.","Me. Johnny gets distracted.","Hell, I was counting on you to watch mine."},"I got you."},
 {{"Your call.","You say when.","One word and we're gone.","I'll even let you pick the station on the way home."},"Take that up with Johnny."}}
local function options(s,w,name,page,add)
 local q=page.practice
 local lv=s:level("Aisha")
 if q.key then
  local i=q.i
  for j=1,2 do
   local a=answers[i][j]
   add(type(a)=="table" and a[lv] or a,function()
    if page.practice~=q or q.i~=i or not ready(s,w) then page.practice=nil;return "Expired choice" end
    q.points=q.points+(j==(i==2 and 2 or 1) and 1 or 0)
    q.i=i+1
    if i<3 then return "Done" end
    page.practice,page.close_after=nil,true
    if q.points<2 then return lv<3 and "Y'all can go without me." or "I trust you. I just don't trust this. Not today." end
    return start(s,w,q.key,q.plan)
   end,prompts[i][lv])
  end
  return
 end
 local ask=w.female and "Girl, you heard him. What'd you have in mind?" or "You heard Johnny. Where do you think we oughta go?"
 if next(s.data.duo.done) then ask=name=="Gat" and "Where we headed?" or "My turn to drive?" end
 for _,id in ipairs({"safe","kings","block"}) do
  if not s.data.duo.done[id] then
   local plan=choose(w,id)
   local label=id=="safe" and "Five safes by daylight" or id=="kings" and (plan and plan.place.owner=="ours" and "Find the Kings left over" or "Go after the Kings") or plan and plan.id and "Take a stronghold" or "Twenty from each gang"
   add(label..(plan and "" or " (unavailable)"),function()
    if not ready(s,w) or page.practice~=q then page.practice=nil;return "Expired choice" end
    if not plan then return "Unavailable" end
    q.left=nil
    if not next(s.data.duo.done) then q.key,q.plan,q.i,q.points=id,plan,1,0;return "Done" end
    page.practice,page.close_after=nil,true
    local text=start(s,w,id,plan)
    if text~="Expired choice" and name=="Gat" then page.answerBy="Gat";return "Eesh gets shotgun. You drive." end
    return text
   end,ask)
  end
 end
 add("Maybe later.",function() page.practice=nil;page.close_after=true;return "All right. I'll be here." end,ask)
end
function D.rows(s,w,name,page,visitor,add)
 local d=s.data.duo
 if not d or d.ready or name~="Gat" and name~="Aisha" or not ready(s,w) then page.practice=nil;return end
 local first=not next(d.done)
 if first and (not visitor or name=="Gat" and not require("inner_street").near(w,"Aisha")) then page.practice=nil;return end
 if page.practice then options(s,w,name,page,add);return true end
 add(first and "About teaching Aisha..." or "The three of us again?",function()
  if not ready(s,w) then return "Expired choice" end
  page.practice={left=first and 15 or nil}
  page.answerBy=first and "Aisha" or name
  return "Done"
 end)
end
function D.complete(s,w,t)
 local d=s.data.duo
 if not d or d.done[t.duo] then return end
 d.done[t.duo]=true
 d.ready=d.done.safe and d.done.kings and d.done.block or nil
 P.award(s,"Aisha","practice."..t.duo,4)
 local line=d.ready and "Next time you need somebody watching your back, call me. I mean it." or
  t.duo=="safe" and "Five safes. And he still won't let me touch the cash." or
  t.duo=="kings" and "Johnny, you can quit asking if I'm all right. I am." or "Next time, I'm picking where we go."
 if s.api.say then s.api.say("Aisha",line) end
end
return D

