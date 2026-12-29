-- Somebody who came along because the player called: what they say in a fight, being left behind,
-- going down, and the one call that somebody who does not trust the player that far owes them.
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P=require("inner_circle"),require("inner_progress")
local Homie,T,Hos=require("inner_homie"),require("inner_trust"),require("inner_hospital")
local function new(points)
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",vk02="unstarted",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr01="complete",wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={},control=true,counts={},absent={},guests={},
  churchSafe=true,actorSlot=true,modelSlot=true,partySpace=true,unique=true,hospital={10,0,20}}
 for _,n in ipairs(P.names) do w.known[n]=true;w.absent[n]=true end
 local roll={0}
 local s=Core.new("t","save",{storySeed=31,random=function() return roll[1] end,release=function() end,valid=function() return true end})
 s.words=require("inner_words").new();s.words:now(s,w)
 s.data.seen.welcome,s.data.seen.invite=1,1
 for _,n in ipairs(P.names) do P.set(s,n,points or 0) end
 return s,w,roll
end
local function has(list,t) for _,x in ipairs(list) do if x==t then return true end end end
-- The lines: enough of them, short, plain, no two alike, and nobody who must not know something says it.
do
 local need={fight=3,low=3,down=3,far=3,hit=2,clear=3,left=2,dropped=2,owe=2}
 local seen,n={},0
 for _,name in ipairs(P.names) do
  for kind,least in pairs(need) do
   local list=Homie.words[name][kind];assert(#list>=least,name.." "..kind)
   for _,t in ipairs(list) do
    n=n+1
    assert(#t<=100 and t:find("[%.%?!]$") and not t:find("[^\32-\126]") and not seen[t],t);seen[t]=true
    assert(not t:find("Boss") and not (name=="Gat" and (t:find("Aisha") or t:find("Eesh"))),t)
   end
  end
 end
 assert(n>=138)
 for _,k in ipairs({"mad","bed","ride","home"}) do for tier=1,2 do assert(#Hos.words.Lin[k][tier]>=2) end end;assert(#Hos.words.Lin.no>=2)
end
-- When they speak up. e: hot (somebody is after the player), low, down, far (metres), hit.
do
 local function watch() return {} end
 local function go(t,e,seconds) local out={};for _=1,seconds*10 do local k=Homie.watch(t,e,.1);if k then out[#out+1]=k end end;return table.concat(out," ") end
 local t=watch()
 assert(go(t,{far=3},20)=="","nothing going on")
 assert(go(t,{far=3,hot=true},2)=="" and go(t,{far=3,hot=true},30)=="fight","once a fight")
 assert(go(t,{far=3,hot=true,low=true},30)=="low" and go(t,{far=3,hot=true},1)=="" and go(t,{far=3,hot=true,low=true},.5)=="low","again when it happens again")
 assert(go(t,{far=3,hot=true},10)=="" and go(t,{far=3,hot=true,down=true},3)=="down" and go(t,{far=3,hot=true},25)=="")
 assert(go(t,{far=50,hot=true},1)=="" and go(t,{far=50,hot=true},30)=="far" and go(t,{far=5,hot=true},8)=="" and go(t,{far=50,hot=true},30)=="far")
 assert(go(t,{far=3,hot=true},8)=="" and go(t,{far=3,hot=true,hit=true},30)=="hit")
 assert(go(t,{far=3},10)=="clear" and go(t,{far=3},30)=="")
 -- A short scare is no fight, and nobody talks over themselves.
 t=watch();assert(go(t,{far=3,hot=true},1)=="" and go(t,{far=3},20)=="")
 t=watch();go(t,{far=3,hot=true},20);assert(go(t,{far=50,hot=true,low=true,down=true,hit=true},Homie.gap-1)~="" and true)
 t=watch();go(t,{far=3,hot=true},20);local said=go(t,{far=50,hot=true,low=true,down=true,hit=true},Homie.gap-1);assert(not said:find(" "),said)
 -- Sitting in the car with them, falling over is nothing. Tripping without trouble is nothing either.
 t=watch();assert(go(t,{far=3,down=true},10)=="")
end
-- Left behind: they get home and write. In the middle of a fight that is worse.
for _,n in ipairs(P.names) do
 local s,w=new(80)
 Homie.left(s,w,n,false);assert(#s.data.mail==1 and has(Homie.words[n].left,s.data.mail[1].text) and not T.mad(s,n) and T.weight(s,n)==0)
 s,w=new(80);Homie.left(s,w,n,true)
 assert(has(Homie.words[n].dropped,s.data.mail[1].text) and T.mad(s,n) and T.weight(s,n)==2 and P.pointsFor(s,n)==76,n)
 assert(not s:callable(w,n))
end
-- Going down: the hospital. They cannot be called or be at the church till they are out.
for _,n in ipairs(P.names) do for r,key in pairs({[0]="bed",[.9]="mad"}) do
 local s,w,roll=new(80);roll[1]=r
 local woke;s.api.wake=function() woke=true end
 Homie.fell(s,w,n)
 local m=s.data.mail[1]
 assert(not woke,"the player stays where they are")
 assert(has(Hos.words[n][key][2],m.text) and (m.bed==true)==(key=="bed"),n..key)
 assert(Hos.away(s,n) and not s:callable(w,n) and T.weight(s,n)==1)
 assert(not require("inner_church").can(s,w,n),"not at the church")
 -- Fetched: they are glad, and it makes up for it.
 if key=="bed" then
  s.data.clock=(s.data.clock or 0)+60;assert(require("inner_rides").post(s,w))
  assert(#Hos.rows(s,w,n)==2)
  s.rider,s.owned,s.bed=n,"x",true;s.phase="dropoff";s.token="t";Hos.finish(s,w)
  assert(not Hos.away(s,n) and T.weight(s,n)==0,n)
 end
 s.data.clock=(s.data.clock or 0)+Hos.wait+1;assert(not Hos.away(s,n) and require("inner_church").can(s,w,n))
end end
-- Shot on a ride: the same, and the ride is over.
do
 local s,w=new(40);s:begin("driving");s.rider,s.owned,s.score,s.elapsed="Dex","x",50,20
 w.car,w.path,w.fell=true,true,"x";s.api.valid=function() return false end
 s:step(w,.1,s.token)
 assert(s.phase=="idle" and Hos.away(s,"Dex") and s.data.mail and s.data.mail[1].id=="job.Dex.down")
end
-- One call, from somebody who would not come yet. It is offered once, and used up when they came.
for _,n in ipairs(P.names) do
 local s,w=new(40)
 assert(not s:callable(w,n))
 Homie.owe(s,w,n);assert(#s.data.mail==1 and has(Homie.words[n].owe,s.data.mail[1].text) and s:callable(w,n),n)
 Homie.owe(s,w,n);assert(#s.data.mail==1,"one at a time")
 s.api.random=function() return 1 end;s.data.storySeed=nil
 local id=0;s.api.reserve=function() id=id+1;return "r"..id end;s.api.joined=function() return true end;s.api.transfer=function() end
 assert(s:contact(w,true,n) and s.phase=="dialing","no maybe: "..s.phase)
 s:step(w,.1,s.token);assert(s.phase=="idle" and s.last=="joined" and not s:callable(w,n))
 s.data.callNext=nil;assert(not s:callable(w,n),"that was the one")
 -- Whoever comes anyway owes nothing.
 s,w=new(80);Homie.owe(s,w,n);assert(not s.data.mail and not s.data.owed)
end
-- Who earns it: a favor done, and the first time for a special one.
do
 local s,w=new(10);s.data.favors=nil
 local J=require("inner_jobs")
 s:begin("dropoff");s.rider,s.owned="Dex","x";s.job={name="Dex",kind="club",stage="home",time=0,calm=0,away=0,loose=true}
 s.api.pay=function() end;w.atDrop,w.speed,w.driver,w.seated,w.car,w.job,s.elapsed,s.wait=true,0,true,"x",true,{},100,5
 J.step(s,w,.1);assert(s.phase=="idle" and Homie.owed(s,"Dex"),"the first time: "..s.phase)
end
print("ok  a called companion")
