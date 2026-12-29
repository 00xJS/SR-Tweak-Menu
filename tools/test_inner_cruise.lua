-- Small talk on a ride (2.6.180): enough of it that a week of rides does not repeat itself, stories the player says something
-- to, a word about the part of town they are really in, and one more about the place they were just at.
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P,Ride,Words,Facts=require("inner_circle"),require("inner_progress"),require("inner_rides"),require("inner_words"),require("inner_facts")
local Cruise,Lines,Town,Places=require("inner_cruise"),require("inner_cruise_words"),require("inner_town"),require("inner_town_words")
local Wish=require("inner_wish")
local names=P.names
local function has(t,text) if type(t)=="table" then for _,v in pairs(t) do if has(v,text) then return true end end return false end return t==text end
local function text(v) return type(v)=="table" and v[1] or v end
local function read(f) local h=io.open("SRTweakMenu/"..f,"rb");local t=h:read("a");h:close();return t end
-- ------------------------------------------------------------ the words
do
 local others=""
 for _,n in ipairs(names) do others=others..read("inner_words_"..n:lower()..".lua")..read("inner_road_"..n:lower()..".lua") end
 for _,f in ipairs({"talks","ride_words","ride_more","wish_words","radio_words","call_words","calls","banter","status","brief_words","job_words"}) do others=others..read("inner_"..f..".lua") end
 local seen={}
 local function theirs(n,t)
  assert(#t<=100 and t:find("[%.%?!]$") and not t:find("[^\32-\126]") and not t:find("Boss"),n..": "..t)
  assert(#t<16 or not seen[t] and not others:find('"'..t..'"',1,true),"said elsewhere: "..t);seen[t]=true
  if n=="Gat" then assert(not t:find("Aisha") and not t:find("Eesh"),t) end
 end
 for _,n in ipairs(names) do
  local f=Lines[n]
  assert(#f.chat[1]>=12 and #f.chat[2]>=18 and #f.yarns>=7,n)
  for tier=1,2 do for _,v in ipairs(f.chat[tier]) do theirs(n,text(v)) end end
  -- What is added to the older lists.
  local m=require("inner_cruise_more")[n]
  assert(#m.chat>=10 and (m.nudge~=nil)==(Wish.tastes[n].slide~=nil or Wish.tastes[n].fast~=nil or Wish.tastes[n].crash~=nil),n)
  for _,t in ipairs(m.chat) do theirs(n,t) end
  for _,key in ipairs({"start","full","home","nudge"}) do for tier=1,2 do for _,t in ipairs(m[key] and m[key][tier] or {}) do theirs(n,t) end end end
  local keys={}
  for _,y in ipairs(f.yarns) do
   assert(not keys[y[1]] and (y.best==1 or y.best==2) and y.from>=1 and y.from<=3,n..y[1]);keys[y[1]]=true
   theirs(n,y[2]);theirs(n,y[3][3]);theirs(n,y[4][3]);theirs(n,y[5])
   for i=3,4 do for k,most in ipairs({3,14}) do
    local t=y[i][k]
    assert(#t<=70 and select(2,t:gsub("%S+",""))<=most and t:find("[%.%?!]$"),n..": "..t)
   end end
  end
  for kind,list in pairs(f.after) do assert(Wish.tastes[n][kind],n.." does not go there: "..kind);for _,t in ipairs(list) do theirs(n,t) end end
  for kind in pairs(Wish.tastes[n]) do assert(f.after[kind] and #f.after[kind]>=1,n.." after "..kind) end
  -- Every part of town the game has, three lines each.
  for _,area in pairs(Town.areas) do assert(#Places[n][area]==3,n.." "..area);for _,t in ipairs(Places[n][area]) do if not seen[t] then theirs(n,t) end end end
 end
 local n=0;for _ in pairs(Town.areas) do n=n+1 end;assert(n==36,"neighborhoods: "..n)
end
-- ------------------------------------------------------------ rides
local function world()
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",vk02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr01="complete",wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true,tss02=true,vk02=true,wr01=true},
  access=true,car=true,seat=true,actorSlot=true,modelSlot=true,unique=true,path=true,partySpace=true,vehicle=9,
  absent={},routes={},guests={},control=true,confirmed=true,driver=true,speed=0,travel=true}
 for _,n in ipairs(names) do w.known[n]=true;w.absent[n]=true;w.routes[n]={name="spot",at={0,0,0},pickup={0,0,0}} end
 return w
end
local function session(name,points)
 local seed=9
 local function rnd() seed=(seed*1103515245+12345)&0x7fffffff;return seed/0x7fffffff end
 local s=Core.new("t","save",{storySeed=31,random=rnd,release=function() end,valid=function() return true end,reserve=function() return "id" end,joined=function() return true end,
  transfer=function() end,farewell=function() end,follow=function() end})
 s.words=Words.new();s.data.seen.welcome,s.data.seen.invite=1,1
 P.set(s,name,points)
 return s,world()
end
local say=require("inner_playa").say
local pace={Lin=20,Gat=25,Julius=14,Dex=16,Troy=12,Aisha=14}
local function start(s,w,name)
 s.data.clock=(s.data.clock or 0)+4000
 s.data.rideNext,s.data.anger=nil,nil
 Ride.offer(s,w,name);assert(s.phase=="ride_offer",name)
 for _,c in ipairs(Ride.choices(s,w)) do if c[1]==say("accept",s:level(name)) then c[2]();break end end
 w.seated,w.atDrop="id",false;w.speed=0;s:step(w,.1,s.token);assert(s.phase=="driving")
end
-- each(t) after every tenth of a second. Gives what was said, with its time.
local function drive(s,w,name,seconds,each)
 local out,last={},s.rideLine
 for i=1,seconds*10 do
  if s.phase~="driving" then break end
  w.speed=pace[name]*.8
  s:step(w,.1,s.token)
  if s.rideLine and s.rideLine~=last then out[#out+1]={i/10,s.rideLine} end
  last=s.rideLine or last
  if each then each(i/10) end
 end
 return out
end
local function finish(s) s:stop("x");s.rider,s.owned,s.wish=nil,nil,nil end
for _,name in ipairs(names) do for _,points in ipairs({0,40,80}) do
 -- Six rides in a row: hardly a line that was heard before, and nobody falls silent for long.
 local s,w=session(name,points)
 local heard,old,all={},0,0
 for ride=1,6 do
  P.set(s,name,points)
  start(s,w,name)
  local at=0
  for _,v in ipairs(drive(s,w,name,148,function(t) if s.rideQ and not s.rideQ.done and t%6<.1 then Ride.choices(s,w)[1][2]() end end)) do
   if v[1]-at>45 then error(name..points.." silent from "..at.." to "..v[1]) end
   at=v[1];all=all+1
   if heard[v[2]] then old=old+1 end
   heard[v[2]]=true
  end
  finish(s)
 end
 assert(old<=all*.2,name..points.." repeats "..old.." of "..all)
end end
-- ------------------------------------------------------------ the part of town
for _,name in ipairs(names) do
 local s,w=session(name,0);start(s,w,name)
 local function town(list) local n=0;for _,v in ipairs(list) do if has(Places[name],v[2]) then n=n+1 end end return n end
 assert(town(drive(s,w,name,60))==0,"nobody names a place without knowing where they are")
 finish(s);start(s,w,name);w.area="docks"
 local said=drive(s,w,name,60)
 assert(town(said)==1,name.." says one thing about it: "..town(said))
 for _,v in ipairs(said) do if has(Places[name],v[2]) then assert(has({Places[name].docks[1],Places[name].docks[2]},v[2]),v[2]) end end
 -- Another part of town, another word. Just crossing one is not worth any, and there is an end to it.
 w.area="museum";drive(s,w,name,1);w.area="docks";assert(town(drive(s,w,name,10))==0)
 finish(s)
 s,w=session(name,80);start(s,w,name)
 local areas={"docks","barrio","row","downtown","museum","arena","airport"}
 -- A ride of full length: a good one may be over sooner.
 local n=town(drive(s,w,name,148,function(t) s.score=50;w.area=areas[1+math.floor(t/21)] end))
 assert(n>=2 and n<=Town.most,name.." "..n)
 finish(s)
 -- Two rides through the same streets are not the same talk, and then it is enough for a while.
 s,w=session(name,0);w.area="row"
 local lines={}
 for ride=1,4 do start(s,w,name);for _,v in ipairs(drive(s,w,name,60)) do if has(Places[name],v[2]) then lines[#lines+1]=v[2] end end;finish(s) end
 assert(#lines==2 and lines[1]~=lines[2],name.." about the Row: "..#lines)
end
-- Sunnyvale Gardens is one neighborhood of the Projects, not the other one.
do
 local s,w=session("Julius",0);w.area="projects"
 for hood,want in pairs({vk_projects01=true,vk_projects02=false}) do
  w.hood=hood
  local found=false
  for _=1,6 do local t=Town.line(s,w,"Julius",{});if t and t:find("Sunnyvale") then found=true end;s.data.town=nil end
  assert(found==want,hood)
 end
end
-- The record the game keeps for a neighborhood starts with its name.
do
 local mem={}
 wml={read_u8=function(a) return mem[a] or 0 end}
 for i,c in ipairs({("vk_projects01"):byte(1,-1)}) do mem[0x83A00000+i-1]=c end
 local rec,asked=0x83A00000,0
 local G={call=function(_,fn) assert(fn==0x82120280);asked=asked+1;return rec end,floats=function(_,t) assert(t[1]==5 and t[3]==7);return 1 end,pointer_ok=function(v) return v>=0x82000000 end}
 local log={}
 local t=Town.new(G,{run=function(_,_,fn,...) return fn(...) end},function(v) log[#log+1]=v end)
 local area,hood=t:look({},{5,6,7},.1);assert(area=="projects" and hood=="vk_projects01" and #log==1)
 t:look({},{5,6,7},.1);assert(asked==1,"not every frame")
 rec=0;area,hood=t:look({},{5,6,7},5);assert(area==nil and hood==nil and asked==2)
end
-- ------------------------------------------------------------ something they start
for _,name in ipairs(names) do
 for _,points in ipairs({0,80}) do
  local s,w=session(name,points)
  -- Everything they wanted to know was answered already.
  for _,r in ipairs(require("inner_words_"..name:lower()).asks) do s.data.asked=s.data.asked or {};s.data.asked[name.."."..r.key]=1 end
  local told={}
  for ride=1,3 do
   P.set(s,name,points);start(s,w,name)
   local q,choices,before,answer,moving
   local out=drive(s,w,name,148,function(t)
    s.score=50
    if s.rideQ and s.rideQ.yarn and not q then
     q=s.rideQ
     choices=Ride.choices(s,w);before=P.pointsFor(s,name)
     assert(#choices==4 and choices[3][1]=="Stay Quiet",name.." "..#choices)
     local k=points>=75 and 2 or 1
     assert(choices[1][1]==q.yarn[3][k] and choices[2][1]==q.yarn[4][k])
     assert(w.speed>5,"asked and answered while driving")
     answer=choices[q.yarn.best][2]()
     assert(answer==q.yarn[2+q.yarn.best][3] and s.rideLine==answer)
     assert(P.pointsFor(s,name)>before and #Ride.choices(s,w)==1)
    end
   end)
   assert(q and not told[q.yarn[1]] and (q.yarn.from==1 or points>=75),name.." starts something");told[q.yarn[1]]=true
   local late;for _,v in ipairs(out) do if v[2]==q.yarn[5] then late=true end end
   assert(late,name.." comes back to it")
   finish(s)
  end
 end
end
-- The ride is over before they came back to it: then they do so on the way home. Not when the ride went wrong.
for _,name in ipairs(names) do for _,how in ipairs({"full","empty"}) do
 -- At level 1 they may want out at the curb instead of home, so somebody they know a little.
 local s,w=session(name,40)
 for _,r in ipairs(require("inner_words_"..name:lower()).asks) do s.data.asked=s.data.asked or {};s.data.asked[name.."."..r.key]=1 end
 start(s,w,name)
 local q
 drive(s,w,name,148,function()
  if s.rideQ and s.rideQ.yarn and not q then
   q=s.rideQ;Ride.choices(s,w)[q.yarn.best][2]();s.score=how=="full" and 100 or -1 -- calm driving adds a little before it is looked at
  end
 end)
 assert(q and s.phase=="dropoff",name.." "..s.phase)
 local n,last=0,nil
 for _=1,600 do
  s:step(w,.1,s.token)
  if s.rideLine and s.rideLine~=last and s.rideLine==q.yarn[5] then n=n+1 end
  last=s.rideLine
 end
 assert(n==(how=="full" and 1 or 0),name.." on the way home, "..how..": "..n);finish(s)
end end
-- Nothing said to it: they let it go, and do not come back to it. The worse answer neither.
do
 for _,how in ipairs({"quiet","none","worse"}) do
  local s,w=session("Dex",0)
  for _,r in ipairs(require("inner_words_dex").asks) do s.data.asked=s.data.asked or {};s.data.asked["Dex."..r.key]=1 end
  start(s,w,"Dex")
  local q
  local before=P.pointsFor(s,"Dex")
  local out=drive(s,w,"Dex",148,function()
   if s.rideQ and s.rideQ.yarn and not q then
    q=s.rideQ
    if how=="quiet" then Ride.choices(s,w)[3][2]() elseif how=="worse" then Ride.choices(s,w)[3-q.yarn.best][2]() end
   end
  end)
  assert(q and q.done,how)
  for _,v in ipairs(out) do assert(v[2]~=q.yarn[5],how) end
  if how~="worse" then assert(P.pointsFor(s,"Dex")==before) end
 end
end
-- Kept with what was said face to face, not with the texts.
do
 local s,w=session("Troy",0)
 for _,r in ipairs(require("inner_words_troy").asks) do s.data.asked=s.data.asked or {};s.data.asked["Troy."..r.key]=1 end
 start(s,w,"Troy");local n=#s.data.history
 local done
 drive(s,w,"Troy",148,function() if s.rideQ and s.rideQ.yarn and not done then done=true;Ride.choices(s,w)[1][2]() end end)
 assert(#s.data.history==n+2);for i=n+1,n+2 do assert(s.data.history[i].channel=="in the car") end
end
-- Before she is gone, Aisha has nothing to say about being gone.
do
 local s,w=session("Aisha",80);w.vk02,w.past.vk02="unstarted",nil
 for _=1,60 do local t=Cruise.chat(s,w,"Aisha") or "";for tier=1,2 do for _,v in ipairs(Lines.Aisha.chat[tier]) do if type(v)=="table" then assert(v[1]~=t,t) end end end end
 for _=1,20 do local y=Cruise.yarn(s,w,"Aisha");if not y then break end;assert(not y.after,y[1]);s.data.yarns["Aisha."..y[1]]=1 end
end
-- ------------------------------------------------------------ back from somewhere
for _,name in ipairs(names) do for kind in pairs(Wish.tastes[name]) do
 local s,w=session(name,80);start(s,w,name)
 Cruise.been(s,kind)
 local found=0
 for _,v in ipairs(drive(s,w,name,70)) do if has(Lines[name].after[kind],v[2]) then found=found+1 end end
 assert(found>=1,name.." has something to say about "..kind);finish(s)
end end
-- The player said yes to a slide and drives on straight: they say something before they lose patience, once.
for _,name in ipairs({"Gat","Dex","Lin"}) do
 local s,w=session(name,0);start(s,w,name);drive(s,w,name,20)
 s.wished=true;s.wish={kind="slide",stage="act",time=0}
 local n=0
 local more=require("inner_cruise_more")[name].nudge
 for _,v in ipairs(drive(s,w,name,44)) do if has(more,v[2]) then n=n+1 end end
 assert(n==1,name.." waits: "..n);finish(s)
end
print("ok")
