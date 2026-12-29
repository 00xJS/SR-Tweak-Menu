-- Crew work (2.6.181): somebody at the church has a job for the player and the Saints who hang around there.
package.path="SRTweakMenu/?.lua;"..package.path
local T,Words,Playa=require("inner_tasks"),require("inner_task_words"),require("inner_playa")
local Core,P,Trust=require("inner_circle"),require("inner_progress"),require("inner_trust")
local givers={"Julius","Gat","Dex","Troy","Lin"}
local function has(t,x) for _,v in ipairs(t) do if v==x then return true end end end
local function read(f) local h=io.open("SRTweakMenu/"..f,"rb");local t=h:read("a");h:close();return t end
-- ---------------------------------------------------------------- the words
do
 local others=read("inner_brief_words.lua")..read("inner_job_words.lua")..read("inner_orders.lua")..read("inner_call_words.lua")..read("inner_homie.lua")..read("inner_theft.lua")
 local seen={}
 local fill={kind="stash",where="by the Red Light district",foe=0,car="truck",to="the clothing store in the Projects"}
 local function line(n,t)
  assert(not seen[t] and not others:find('"'..t..'"',1,true),"twice: "..t);seen[t]=true
  assert(t:find("[%.%?!]$") and not t:find("[^\32-\126]") and not t:find("Boss"),t)
  if n=="Gat" then assert(not t:find("Aisha") and not t:find("Eesh"),t) end
  if n~="Lin" then assert(not t:find("%f[%a]Lin%f[%A]"),t) end
  for g=0,2 do fill.foe=g;local s=T.fill(fill,t);assert(#s<=112 and not s:find("%%"),#s.." "..s);assert(s:find("^[%u]"),s) end
 end
 for _,n in ipairs(givers) do
  local v=Words[n]
  local kinds=0
  for kind,k in pairs(v.kinds) do
   kinds=kinds+1;assert(T.kinds[kind],kind)
   for _,o in ipairs({k.offer,k.supply}) do assert(#o==2);for t=1,2 do assert(#o[t]>=2);for _,x in ipairs(o[t]) do line(n,x) end end end
   line(n,k.more)
  end
  assert(kinds>=2,n)
  for _,key in ipairs({"cut","no","off","team","alone","best","mid","low","none","solo","fail","night","along","drive","here"}) do assert(#v[key]>=2,n.." "..key);for _,x in ipairs(v[key]) do line(n,x) end end
 end
 for _,x in ipairs(Words.Troy.leave) do line("Troy",x) end
 for _,key in ipairs({"task_ask","task_cut","task_off"}) do for l=1,4 do local t=Playa.say(key,l);local _,c=t:gsub("%S+","");assert(c<=({3,6,14,99})[l] and #t<=70,t) end end
end
-- ---------------------------------------------------------------- a pretend city
local function shop(i,owner) return {id="shop"..i,name="the liquor store by place "..i,at={i*200,0,0},owner=owner,d=i*200} end
local function world()
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,control=true,confirmed=true,travel=true,tss01="complete",tss02="complete",vk02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",wr08="unstarted",wr01="complete",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true,tss02=true,vk02=true,wr01=true},hour=14,
  access=true,car=true,seat=true,actorSlot=true,modelSlot=true,unique=true,path=true,partySpace=true,vehicle=9,absent={},routes={},guests={},finished={},
  open={barrio_stronghold={actionable=true}},
  tasks={room=3,turf={{nav="a",label="the Barrio",at={400,0,0},owner=0},{nav="b",label="Downtown",at={500,0,0},owner=2}},
   stores={shop(1,"ours"),shop(2,"ours"),shop(3,0),shop(4,0),shop(5,0),shop(6,"ours")},
   check={{id="c",name="the liquor store by the Docks",where="by the Docks",at={300,0,0},owner="ours"}},
   stash={{where="in the Barrio",at={224,-4,992,0},foe=0},{where="in the Barrio",at={121,-4,964,0},police=true}},rivals={0,2}}}
 for _,n in ipairs(P.names) do w.known[n]=true;w.absent[n]=true;w.guests[n]="g" end
 return w
end
local dice
local function session(name,points)
 local paid=0
 local s=Core.new("t","save",{storySeed=7,random=function() if type(dice)=="table" then return table.remove(dice,1) or .5 end return dice or .5 end,
  reserve=function() end,release=function() end,pay=function(c) paid=paid+c end,say=function() end})
 s.data.seen.welcome,s.data.seen.invite=1,1
 s.data.clock=10000
 if name=="Lin" then s.data.trust=points else s.data.contacts={[name]=points} end
 local w=world();s:sync(w)
 return s,w,function() return paid end
end
local function step(s,w,seconds) for _=1,seconds*2 do s.data.clock=s.data.clock+.5;T.step(s,w,.5) end end
-- Asked: they say what it is, and then there are three answers and nothing else.
local function take(s,w,name,kind,opts)
 opts=opts or {}
 local rows=T.rows(s,w,name,opts)
 assert(#rows==1 and rows[1].work,name.." "..kind.." "..#rows)
 T.want=kind;local said=rows[1][2]();T.want=nil
 assert(type(said)=="string" and s.taskAsk and s.taskAsk.name==name and s.taskAsk.kind==kind,tostring(said))
 rows=T.rows(s,w,name,opts)
 assert(#rows==3 and rows[1].only and rows[2].only and rows[3].only,"yes, what is it exactly, no")
 return rows,said
end
for _,n in ipairs(givers) do for kind in pairs(Words[n].kinds) do
 dice=.4
 local s,w,paid=session(n,60)
 if n=="Lin" then w.hour=23 end
 local rows=take(s,w,n,kind)
 local more=rows[2][2]();assert(more==T.fill(s.taskAsk,s.taskAsk.task.hunt and Words[n].hunt.more or Words[n].kinds[kind].more),more)
 assert(#T.rows(s,w,n,{})==2,"asked once")
 local said=T.rows(s,w,n,{})[1][2]()
 assert(s.task and s.task.kind==kind and s.task.name==n and not s.taskAsk and #said>5)
 assert(#T.rows(s,w,n,{})==0,"one thing at a time")
 assert(T.status(s,w),"there is something to do")
end end
-- No, thanks. They do not ask again right away.
do local s,w=session("Dex",60);local rows=take(s,w,"Dex","turf");rows[3][2]();assert(not s.task and not s.taskAsk and #T.rows(s,w,"Dex",{})==0)
 s.data.clock=s.data.clock+T.rest;assert(#T.rows(s,w,"Dex",{})==1) end
-- Somebody who hardly knows the player has nothing for them. Cutting in on orders works sooner.
do local s,w=session("Dex",5);assert(#T.rows(s,w,"Dex",{})==0);assert(#T.rows(s,w,"Dex",{boss=true})==1)
 local rows,said=take(s,w,"Dex","turf",{boss=true});local cut;for _,x in ipairs(Words.Dex.cut) do cut=cut or said:sub(1,#x)==x end;assert(cut,said)
 rows[1][2]();assert(s.task.team==3,"the ones who were getting the orders go along") end
-- Turf: a place of the other side, its people, and how many came back.
local function turf(team,alive,name)
 dice=.4
 local s,w,paid=session(name or "Dex",60)
 take(s,w,name or "Dex","turf",{boss=true})[1][2]()
 local t=s.task;t.team=team
 assert(t.foe==0 or t.foe==2);assert(t.stage=="go")
 w.task={team=team,alive=team};step(s,w,2);assert(t.stage=="go")
 w.task={near=true,left=4,team=team,alive=team};step(s,w,2);assert(t.stage=="fight" and T.status(s,w).count:find("4"))
 w.task={near=true,left=0,team=team,alive=alive};step(s,w,1);assert(not s.task)
 return s,w,paid()
end
local before
for alive,key in pairs({[3]="best",[2]="mid",[1]="low",[0]="none"}) do
 local s,w,paid=turf(3,alive)
 local m=s.data.mail[#s.data.mail];assert(m.who=="Dex" and has(Words.Dex[key],m.text),key.." "..m.text)
 assert((alive==0)==(T.graded=="none"))
end
do local _,_,a=turf(3,3);local _,_,b=turf(3,2);local _,_,c=turf(3,1);local _,_,d=turf(3,0);assert(a>b and b>c and c>d and d>0) end
do local s=turf(0,0);assert(has(Words.Dex.solo,s.data.mail[1].text)) end
do local a=turf(3,3);local b=turf(3,0);assert(P.pointsFor(a,"Dex")>P.pointsFor(b,"Dex") and P.pointsFor(b,"Dex")<=60) end
-- Too long, too far away, or the player went down: it is off, and they say so.
for _,c in ipairs({{near=true,left=3},{far=true},{down=true}}) do
 local s,w=session("Dex",60);take(s,w,"Dex","turf")[1][2]()
 w.task={near=true,left=3,team=0,alive=0};step(s,w,1);w.task=c;c.team,c.alive=0,0;step(s,w,T.limit.fight+5)
 assert(not s.task and has(Words.Dex.fail,s.data.mail[1].text))
end
-- A stronghold: three Saints, the game's own fight, and only once it is really taken.
do
 local s,w=session("Julius",60);take(s,w,"Julius","hold")[1][2]()
 local t=s.task;assert(t.team==3 and t.id=="barrio_stronghold" and s.wantRoute==t.id)
 w.task={team=3,alive=3};step(s,w,30);s.phase="mission";w.task={team=3,alive=2};T.step(s,w,.5);assert(s.task==t)
 s.phase="idle";w.finished.barrio_stronghold=true;step(s,w,1);assert(not s.task and has(Words.Julius.mid,s.data.mail[#s.data.mail].text))
 s,w=session("Julius",60);w.open={};T.want="hold";assert(not T.pick(s,w,"Julius"));T.want=nil
 s,w=session("Julius",60);w.tasks.room=2;T.want="hold";assert(not T.pick(s,w,"Julius"),"no room for three");T.want=nil
end
-- Three stores before the clock runs out. Counted when the money from the safe is in the player's hands.
do
 local s,w,paid=session("Gat",60);take(s,w,"Gat","rob")[1][2]()
 local t=s.task;assert(#t.stores==3 and t.left>=240 and t.left<=900)
 local ids={};for _,v in ipairs(t.stores) do assert(not ids[v.id]);ids[v.id]=true end
 local st=T.status(s,w);assert(st.goal:find(t.stores[1].name,1,true) and st.timer and st.count:find("0/3"))
 for i=1,3 do w.task={got=t.stores[t.next].id,team=0,alive=0};step(s,w,1);if i<3 then assert(t.next==i+1 and s.task) end end
 assert(not s.task and has(Words.Gat.solo,s.data.mail[1].text));local day=paid()
 for count=4,6 do
  local a,b,pay=session("Julius",100);b.tasks.stores={}
  for i=1,count do b.tasks.stores[i]=shop(i,0) end
  dice={.1,.1,.1,.999}
  local rows,offer=take(a,b,"Julius","rob")
  local j=a.taskAsk.task
  assert(j.high and #j.stores==count and not offer:lower():find("three"),offer)
  rows[1][2]();j.with=true;j.stage="go"
  b.cops=true
  for i=1,count do b.task={got=j.stores[j.next].id,beside=true,team=0,alive=0,getaway={1609,0,0},passengers=count-3};step(a,b,1) end
  assert(j.stage=="switch" and pay()==0 and T.status(a,b).key=="getaway car")
  assert(j.model==(count==4 and "car_2dr_sports03" or "car_4dr_sports01"))
  if count==4 then b.task.unavailable=true elseif count==5 then b.task.switched=true end
  step(a,b,count==6 and 305 or 1)
  assert(not a.task and pay()==(75000+(count-3)*25000)//2,pay())
  dice=.4
 end
 for _,case in ipairs({{1,false,true},{0,true,true},{0,false,false}}) do
  local a,b=session("Gat",60);take(a,b,"Gat","rob")[1][2]();local j=a.task;j.owes=case[2]
  for i=1,3 do b.task={got=j.stores[i].id,team=2,alive=case[1],churchAvailable=true};step(a,b,1) end
  assert((a.task~=nil)==case[3])
  if a.task then
   assert(T.status(a,b).key=="church");b.task.atChurch=true;step(a,b,1);assert(not a.task)
  end
 end
 dice=.4;s,w,paid=session("Gat",60);w.hour=1;take(s,w,"Gat","rob")[1][2]();t=s.task
 for _=1,3 do w.task={got=t.stores[t.next].id,team=0,alive=0};step(s,w,1) end
 assert(paid()>day and has(Words.Gat.night,s.data.mail[1].text),"more for doing it at night")
 s,w=session("Gat",60);take(s,w,"Gat","rob")[1][2]();w.task={team=0,alive=0};step(s,w,s.task.left+2);assert(not s.task and has(Words.Gat.fail,s.data.mail[1].text))
 -- Not while the mod's menu or a pause has the game.
 s,w=session("Gat",60);take(s,w,"Gat","rob")[1][2]();local left=s.task.left;w.paused=true;step(s,w,5);assert(s.task.left==left)
 -- The reason: our street, or somebody else's supplier.
 s,w=session("Gat",60);w.tasks.stores={shop(1,0),shop(2,0),shop(3,0)};local _,said=take(s,w,"Gat","rob");assert(s.taskAsk.foe==0)
 local ok;for _,x in ipairs(Words.Gat.kinds.rob.supply[2]) do ok=ok or said==T.fill(s.taskAsk,x) end
 for _,x in ipairs(Words.Gat.kinds.rob.supply[1]) do ok=ok or said==T.fill(s.taskAsk,x) end;assert(ok,said)
end
-- A store in trouble: three different things may be going on.
do
 local kinds={}
 for i=0,9 do dice=i/10+.01;local s,w=session("Julius",60);take(s,w,"Julius","check")[1][2]();kinds[s.task.scene],s.task.stage=true,"go"
  w.task={near=true,left=3,team=0,alive=0};step(s,w,1);assert(T.status(s,w).goal:find("out of"));w.task.left=0;step(s,w,1);assert(not s.task) end
 assert(kinds.outside and kinds.inside and kinds.dead)
end
-- A stash: each of them wants it somewhere else. The police one comes from Troy, who only drives the player there.
do
 dice=.4
 local to={}
 for _,n in ipairs({"Gat","Dex","Troy","Lin"}) do
  local s,w=session(n,60);take(s,w,n,"stash")[1][2]();local t=s.task
  assert(not to[t.to.nav]);to[t.to.nav]=true
  assert((n=="Troy")==(t.police==true));if n=="Troy" then assert(t.ride and t.leaves and not t.with and t.team==0) end
  t.stage="go"
  w.task={inside=true,team=0,alive=0};step(s,w,1);assert(t.stage=="bring" and T.status(s,w).goal:find("Bring"))
  w.task={inside=true,there=true,hot=true};step(s,w,1);assert(s.task and T.status(s,w).goal:find("cops"))
  w.task={there=true,met=n=="Troy" or nil};step(s,w,1)
  if n=="Troy" then
   assert(s.task==t and t.stage=="handoff")
   w.task={handoff="unavailable"}
   step(s,w,1)
  end
  assert(not s.task)
  s,w=session(n,60);take(s,w,n,"stash")[1][2]();s.task.stage="go";w.task={inside=true};step(s,w,1);w.task={wrecked=true};step(s,w,1);assert(not s.task and has(Words[n].fail,s.data.mail[1].text))
 end
end
-- Who comes along: Gat and Dex often, the others hardly ever. Lin only in the dark, and nobody who is a cop goes near the police.
do
 local function share(n,hour) local c=0
  for i=1,400 do dice=nil;local s,w=session(n,60);s.api.random=math.random;w.hour=hour;local t=T.pick(s,w,n);if t and t.with then c=c+1;assert(t.kind~="hold" and t.team==0 and not t.police) end end return c/400 end
 math.randomseed(5)
 local gat,dex,julius,troy=share("Gat",14),share("Dex",14),share("Julius",14),share("Troy",14)
 assert(gat>.25 and dex>.2 and julius<.08 and troy<.12,gat.." "..dex.." "..julius.." "..troy)
 assert(share("Lin",14)==0 and share("Lin",23)>.05)
 -- By day she does not ask for a fight, at night against the other two gangs, never her own.
 for i=1,200 do local s,w=session("Lin",60);s.api.random=math.random;local t=T.pick(s,w,"Lin");assert(t.kind=="stash")
  w.hour=23;t=T.pick(s,w,"Lin");assert(t.foe~=2) end
end
-- One of them at the wheel: something is said before the player gets out.
do
 dice=.4
 local s,w=session("Troy",60);take(s,w,"Troy","stash")[1][2]();local t=s.task
 local said={};s.api.say=function(_,x) said[#said+1]=x end
 assert(t.stage=="car");w.task={seated=true};step(s,w,1);assert(t.stage=="riding" and has(Words.Troy.drive,said[1]))
 assert(T.status(s,w).goal:find("Ride"))
 w.task={seated=true,arrived=true};step(s,w,1);assert(t.stage=="out" and has(Words.Troy.leave,said[#said]) and T.status(s,w).goal:find("Get out"))
 w.task={seated=false};step(s,w,1);assert(t.stage=="go" and t.left_)
 -- Out of the car before they are there: they go on alone.
 s,w=session("Troy",60);take(s,w,"Troy","stash")[1][2]();t=s.task;w.task={seated=true};step(s,w,1);w.task={seated=false};step(s,w,1);assert(t.stage=="go")
 -- No car to be had: the player finds the way alone.
 s,w=session("Troy",60);take(s,w,"Troy","stash")[1][2]();local told;s.api.say=function(_,x) told=x end;w.task={noCar=true};step(s,w,1);assert(s.task.stage=="go" and has(Words.Troy.noride_alone,told))
end
-- Called off, and nothing else with them in the meantime.
do
 dice=.4;local s,w=session("Dex",60);take(s,w,"Dex","turf")[1][2]()
 assert(not require("inner_rides").open(s,w,"Dex") and T.busy(s));local rows=T.off(s,w,"Dex");assert(#rows==1);rows[1][2]();assert(not s.task and #T.off(s,w,"Dex")==0)
 s.phase="driving";assert(#T.rows(s,w,"Dex",{})==0)
end
print("ok")
