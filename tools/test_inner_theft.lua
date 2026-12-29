-- Lin's two car jobs: she writes, the player comes to the church, a short talk, the tool, a locked car, Rim Jobs.
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P,Ride=require("inner_circle"),require("inner_progress"),require("inner_rides")
local T,Church=require("inner_theft"),require("inner_church")
local say=require("inner_playa").say
local paid,tools,locks,roll
local function world()
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",vk02="unstarted",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr01="complete",wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true,tss02=true},
  access=true,control=true,confirmed=true,here={0,0,0},churchSafe=true,absent={},guests={},counts={tags=0},theft={}}
 for _,n in ipairs(P.names) do w.known[n]=true;w.absent[n]=true end
 return w
end
local function new(points)
 paid,tools,locks,roll=0,{},true,0
 local api={storySeed=31,random=function() return roll end,pay=function(c) paid=paid+c end,locked=function() return locks end,
  tool=function(kind) tools[#tools+1]=kind end}
 local s,w=Core.new("t","save",api),world()
 s.words=require("inner_words").new()
 s.data.seen.welcome,s.data.seen.invite=1,1
 s.data.trust=points or 20
 s.data.awards["dome.half"]=true
 s.data.theftNext=0
 return s,w
end
local function last(s) return s.data.history[#s.data.history] end
local function step(s,w,seconds) for _=1,seconds*10 do T.step(s,w,.1) end end
-- Everything up to the yes.
local function take(s,w)
 assert(T.news(s,w));w.guests.Lin="g"
 local here=function() return true end
 local token=P.open(s,w,"Lin","favor",here);assert(token,"she has something to say in person")
 P.reply(s,w,token,1);assert(s.data.theftJob.stage=="go",s.data.theftJob.stage)
end

-- When she writes: she has been out with the player once, and there is nothing else on.
do
 local s,w=new();s.data.awards["dome.half"]=nil;assert(not T.news(s,w),"they hardly know each other")
 s,w=new();s.data.tagJob={who="Lin",base=0};assert(not T.news(s,w),"one thing at a time");s.data.tagJob=nil
 w.wr08="complete";assert(not T.news(s,w));w.wr08="unstarted"
 local n=#s.data.history
 assert(T.news(s,w) and #s.data.history==n+1 and last(s).who=="Lin" and last(s).text:lower():find("church"),last(s).text)
 assert(s.data.theftJob.kind=="pick" and s.data.theftJob.stage=="meet")
 assert(not T.news(s,w),"once")
 -- No way to put a car there in this session: she does not ask for one.
 do local a,b=new();b.theft={off=true};assert(not T.news(a,b));b.theft=nil;assert(not T.news(a,b))
  -- Nor when the player stands in the church, and she is not there.
  b.theft={near=true};assert(not T.news(a,b));b.theft={};assert(T.news(a,b)) end
 -- She waits there, whoever else is in.
 for slot=0,40 do
  local list=Church.roster(s,w,slot*90,{},{most=4,must=T.host(s)})
  local lin=0;for _,r in ipairs(list) do if r.name=="Lin" then lin=lin+1;assert(not r.scene,"with time for the player") end end
  assert(lin==1,"slot "..slot)
 end
end
-- Not in the minute after a ride: a while later, and never on top of another message that is on its way.
do
 local s,w=new();s.data.theftNext=nil
 assert(not T.news(s,w));s.data.clock=T.first-1;assert(not T.news(s,w))
 s.data.clock=T.first+1;s.data.mail={{}};assert(not T.news(s,w));s.data.mail=nil;assert(T.news(s,w))
end
-- What it is, only face to face. Then the tool, and where the car is.
do
 local s,w=new();T.news(s,w)
 assert(not T.available(s,w),"not before she is there")
 w.guests.Lin="g"
 assert(not P.ways(s,w,"Lin","favor",nil),"not in a text")
 local here=function() return true end
 local token=P.open(s,w,"Lin","favor",here);assert(token)
 local car=s.data.theftJob.car
 assert(s.data.history[#s.data.history-1].text==say("theft_ask",s:level()) and last(s).text:find(car,1,true),last(s).text)
 assert(#tools==0)
 local topic=P.topic(s,"Lin","favor",here)
 assert(topic[5][1]==say("theft_yes",s:level()) and topic[6][1]==say("theft_no",s:level()))
 P.reply(s,w,token,1)
 assert(#tools==1 and tools[1]=="pick","the lockpick is hers to give")
 local t=T.status(s,w);assert(t.goal=="Steal the "..car and t.key==car,t.goal)
 assert(#T.place(s.data.theftJob).at==4 and #T.place(s.data.theftJob).more>=2)
 -- Not now: she keeps it for another time.
 s,w=new();T.news(s,w);w.guests.Lin="g"
 P.reply(s,w,P.open(s,w,"Lin","favor",here),2)
 assert(s.data.theftJob==nil and #tools==0 and not T.news(s,w))
 s.data.clock=(s.data.clock or 0)+T.rest+1;assert(T.news(s,w),"later")
end
-- Locked Cars is switched off: nothing is locked, so nobody talks about a lock and there is no tool.
do
 for _,kind in ipairs({"pick","jim"}) do
  local s,w=new();locks=false
  if kind=="jim" then s.data.jobDone={["Lin.pick"]=1} end
  assert(T.news(s,w));w.guests.Lin="g";assert(s.data.theftJob.kind==kind)
  for level=0,100,25 do s.data.trust=level
   local t=T.topic(s)
   for _,v in ipairs({t[10],t[11],t[5][2],t[5][3],t[8][1]}) do assert(not v:lower():find("lock") and not v:lower():find("slim") and not v:find("pick%f[%A]"),v) end
  end
  T.answered(s,w,1);assert(#tools==0 and s.data.theftJob.stage=="go")
 end
end
-- Get in, drive it over, leave it there.
do
 local s,w=new();take(s,w)
 local before=P.pointsFor(s,"Lin")
 step(s,w,5);assert(s.data.theftJob.stage=="go")
 w.theft={here=true,inside=true};step(s,w,.2)
 local t=T.status(s,w);assert(s.data.theftJob.stage=="bring" and t.goal=="Take the "..s.data.theftJob.car.." to Rim Jobs" and t.key=="Rim Jobs",t.goal)
 w.theft={here=true,inside=true,shop=true};step(s,w,3);assert(T.status(s,w).goal=="Leave the car at Rim Jobs")
 w.theft={here=true,inside=true,shop=true,hot=true};step(s,w,.2);assert(T.status(s,w).goal=="Lose the cops first" and T.status(s,w).key=="cops")
 w.theft={here=true,shop=true,hot=true};step(s,w,.2);assert(s.data.theftJob,"not with the police behind it")
 w.theft={here=true,inside=false,shop=true};step(s,w,.2)
 assert(s.data.theftJob==nil and paid==T.kinds.pick.pay and P.pointsFor(s,"Lin")>before and s.data.jobDone["Lin.pick"]==1)
 assert(#s.data.mail==1 and s.data.mail[1].who=="Lin","a word about it a little later")
 assert(w.theft.done,"the car is hers now")
 -- The next one is the nicer car, and not right away.
 s.data.mail=nil
 assert(not T.news(s,w));s.data.clock=(s.data.clock or 0)+T.rest+1
 assert(T.news(s,w) and s.data.theftJob.kind=="jim")
 w.guests.Lin="g";P.reply(s,w,P.open(s,w,"Lin","favor",function() return true end),1);assert(tools[#tools]=="jim")
 w.theft={here=true,inside=true};step(s,w,.2);w.theft={here=true,shop=true,hurt=true};step(s,w,.2)
 assert(paid==T.kinds.pick.pay+T.kinds.jim.pay//2,"dents cost")
 assert(s.data.jobDone["Lin.jim"]==1)
 -- Both done: she does not ask again by herself, but the player can do them again, for less.
 s.data.mail=nil;s.data.clock=s.data.clock+10*T.rest;assert(not T.news(s,w))
 assert(T.again(s,w,"pick") and s.data.theftJob.stage=="meet" and s.data.theftJob.kind=="pick")
 paid=0;w.guests.Lin="g";local points=P.pointsFor(s,"Lin")
 P.reply(s,w,P.open(s,w,"Lin","favor",function() return true end),1)
 w.theft={here=true,inside=true};step(s,w,.2);w.theft={here=true,shop=true};step(s,w,.2)
 assert(paid>0 and paid<T.kinds.pick.pay and P.pointsFor(s,"Lin")==points)
end
-- Wrecked, or left somewhere.
do
 local s,w=new();take(s,w);w.theft={here=true,inside=true};step(s,w,.2)
 w.theft={here=true,wrecked=true};step(s,w,.2)
 assert(s.data.theftJob==nil and paid==0 and #s.data.mail==1 and not (s.data.jobDone or {})["Lin.pick"])
 s.data.mail=nil;assert(not T.news(s,w));s.data.clock=(s.data.clock or 0)+T.rest+1;assert(T.news(s,w) and s.data.theftJob.kind=="pick","she tries again")
 s,w=new();take(s,w);w.theft={here=true,inside=true};step(s,w,.2)
 w.theft={here=true,far=true};step(s,w,T.away-5);assert(s.data.theftJob)
 w.theft={here=true};step(s,w,1);w.theft={here=true,far=true};step(s,w,T.away-5);assert(s.data.theftJob,"it counts anew")
 step(s,w,10);assert(s.data.theftJob==nil and #s.data.mail==1)
 -- Another car stands there after a load.
 s,w=new();take(s,w);w.theft={here=true,inside=true};step(s,w,.2);w.theft={};step(s,w,.2)
 assert(s.data.theftJob.stage=="go")
 -- On a ride with somebody it waits.
 s.phase="driving";w.theft={here=true,inside=true};step(s,w,1);assert(s.data.theftJob.stage=="go" and not T.status(s,w));s.phase="idle"
 -- It cannot be put anywhere: she takes it back.
 s,w=new();take(s,w);local n=#s.data.history;assert(T.gone(s,w) and s.data.theftJob==nil and #s.data.history==n+1)
 s,w=new();take(s,w)
 -- The story takes her away.
 w.wr08="complete";step(s,w,.2);assert(s.data.theftJob==nil)
end
-- Called off on the phone.
do
 local s,w=new();assert(#T.rows(s,w)==0);T.news(s,w)
 local rows=T.rows(s,w);assert(#rows==1 and rows[1][1]==say("theft_off",s:level()))
 local text=rows[1][2]();assert(s.data.theftJob==nil and last(s).who=="Lin" and last(s).text==text)
 assert(rows[1][2]()=="Expired choice")
end
-- The lines: short enough, each only once, and only a car that has a roof can be locked.
do
 local seen,n={},0
 local function check(v)
  if type(v)=="table" then for _,x in pairs(v) do check(x) end return end
  n=n+1
  local long=v:gsub("%%s","Fer de Lance"):gsub("%%p","by the factories")
  assert(#long<=100 and v:find("[%.%?!]$") and not v:find("[^\32-\126]"),#long.." "..v)
  assert(not seen[v],"twice: "..v);seen[v]=true
 end
 check(T.words);assert(n>=50,n)
 for _,m in ipairs({"dialogue","talks","tags","spots","calls","ride_words","ride_more","wish_words","banter","words_lin","road_lin","playa","favors","lin","replay","status"}) do
  local h=assert(io.open("SRTweakMenu/inner_"..m..".lua","rb"));local t=h:read("a");h:close()
  for q in t:gmatch('"([^"\n]+)"') do if #q>14 then assert(not seen[q],m..": "..q) end end
 end
 -- vehicles.xtbl: no Hardtop_VIDs, so the game has no version of them without a roof.
 local roof={}
 for n in ("car_4dr_standard02 car_2dr_compact01 car_2dr_compact03 car_2dr_compact05 car_2dr_compact06 car_2dr_exoticsports02 car_2dr_muscle02 car_2dr_muscle03 car_4dr_luxury03 car_4dr_luxury05 car_4dr_standard05 suv_4dr_luxury06"):gmatch("%S+") do roof[n]=true end
 local names={};for _,v in ipairs(require("vehicles")) do if type(v)=="table" and v[1] then names[v[1]:lower()]=v[2] end end
 for kind,k in pairs(T.kinds) do
  assert(#k.cars>=2 and #k.places>=3,kind)
  for _,c in ipairs(k.cars) do assert(roof[c[1]],c[1].." has an open version");if next(names) then assert(names[c[1]:lower()]==c[2],c[1]) end end
 end
end
do
 local s,w=new();take(s,w)
 local j=s.data.theftJob;j.variant="wreck";j.targets=4;j.left=4
 for i=1,4 do
  w.theft={here=true,wrecked=true};step(s,w,.2);assert(j.left==5-i)
  w.theft.confirmed=true
  local left=j.seconds
  assert(T.status(s,w).goal:find("Destroy") and j.left==5-i and j.seconds==left and w.theft.confirmed)
  step(s,w,.2);assert(j.left==4-i)
 end
 assert(not s.data.theftJob)
 s,w=new();take(s,w);j=s.data.theftJob;j.variant="rush";w.theft={here=true,inside=true};step(s,w,.1)
 w.paused=true;step(s,w,1);assert(T.status(s,w).timer==240 and j.seconds==240)
 w.paused=false;j.seconds=.05;step(s,w,.1);assert(not s.data.theftJob)
 s,w=new();take(s,w);j=s.data.theftJob;j.variant="wired";w.theft={here=true,inside=true};step(s,w,.1)
 w.theft.damage=.6;step(s,w,.1);assert(not s.data.theftJob)
end
print("ok  Lin's lockpick and Slim Jim jobs")
