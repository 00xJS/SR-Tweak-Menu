-- The special favors: what each of the five asks for, how it goes well, how it goes wrong and still
-- ends with a ride home, what it pays, and every line there is to say about it.
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P,Ride,Words=require("inner_circle"),require("inner_progress"),require("inner_rides"),require("inner_words")
local Jobs,File=require("inner_jobs"),require("inner_job_words")
local Facts,Screen=require("inner_facts"),require("inner_screen")
local who={"Julius","Gat","Dex","Troy","Aisha"}
-- ------------------------------------------------------------ the words
do
 local seen,count={},0
 local function check(name,where,text,cap,words)
  count=count+1
  assert(type(text)=="string" and #text>1 and #text<=cap,name.." "..where.." length "..#tostring(text)..": "..tostring(text))
  assert(not text:find("[^\32-\126]") and not text:find("  ") and text:find("[%.%?!]$"),where..": "..text)
  assert(not seen[text:lower()],"twice: "..text);seen[text:lower()]=true
  assert(not text:find("%f[%a]Lin%f[%A]") and not text:find("%f[%a]Ben%f[%A]") and not text:find("Vegas") and not text:find("Boss"),text)
  if name=="Gat" then assert(not text:find("Aisha") and not text:find("Eesh"),text) end
  if words then local n=select(2,text:gsub("%S+",""));assert(n<=words,where.." words: "..text) end
 end
 local shape={offer={3,2},go={2,3},arrive={2,2},back={2,2},fail={2,2},done={3,2}}
 for _,name in ipairs(who) do
  local f=assert(File[name],name)
  for i=1,3 do check(name,"ask",f.ask[i],70,({6,14,99})[i]) end
  for _,k in ipairs({"no","sour"}) do for i=1,3 do assert(#f[k][i]>=2);for _,t in ipairs(f[k][i]) do check(name,k,t,100) end end end
  local h=require("inner_hospital").words[name]
  for _,k in ipairs({"mad","bed","ride","home"}) do assert(#h[k]==2);for _,l in ipairs(h[k]) do assert(#l>=2);for _,t in ipairs(l) do check(name,"fell "..k,t,100) end end end
  for _,t in ipairs(h.no) do check(name,"fell no",t,100) end
  for kind,row in pairs(Jobs.kinds) do
   if row.name==name then
    local g=assert(f.kinds[kind],kind)
    for k,v in pairs(shape) do
     if not (kind=="sweep" and k=="arrive") then
      assert(#g[k]==v[1],kind.." "..k)
      for _,l in ipairs(g[k]) do assert(#l>=v[2],kind.." "..k);for _,t in ipairs(l) do check(name,kind.." "..k,t,100) end end
     end
    end
    for _,k in ipairs({"what","close","wait","shout","empty"}) do for _,t in ipairs(g[k] or {}) do check(name,kind.." "..k,t,100) end end
    for _,k in ipairs({"foot","his","yours"}) do for _,l in ipairs(g[k] or {}) do for _,t in ipairs(l) do check(name,k,t,100) end end end
    assert(#g.what>=2 and #g.close>=3,kind)
   end
  end
 end
 for _,k in ipairs({"start","close","fail","lost"}) do for _,t in ipairs(File.Aisha.press[k]) do check("Aisha","press "..k,t,100) end end
 for _,k in ipairs({"fight","lose"}) do for _,l in ipairs(File.Gat[k]) do for _,t in ipairs(l) do check("Gat",k,t,100) end end end
 -- Nothing said here is said anywhere else.
 for _,m in ipairs({"dialogue","talks","tags","spots","calls","ride_words","stories","banter","words_julius","words_gat","words_dex","words_troy","words_aisha","words_lin","favors","playa","replay","moments"}) do
  local h=assert(io.open("SRTweakMenu/inner_"..m..".lua","rb"));local t=h:read("a");h:close()
  for s in t:gmatch('"([^"\n]+)"') do if #s>14 then assert(not seen[s:lower()],m..": "..s) end end
 end
 assert(count>380,count)
end
-- ------------------------------------------------------------ the rules
local roll,paid,farewells
local function world()
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",vk02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true,tss02=true,vk02=true},
  access=true,car=true,seat=true,actorSlot=true,modelSlot=true,unique=true,path=true,partySpace=true,vehicle=9,
  absent={},routes={},guests={},control=true,confirmed=true,driver=true,speed=0,travel=true,jobs={},job={}}
 for _,n in ipairs(P.names) do w.known[n]=true;w.absent[n]=true;w.routes[n]={name="spot",at={0,0,0},pickup={0,0,0}} end
 for kind in pairs(Jobs.kinds) do
  w.jobs[kind]={{nav=kind.."1",label="Downtown",foe=1},{nav=kind.."2",label="the Docks",foe=1},{nav=kind.."3",label="the Barrio",foe=1}}
 end
 return w
end
local function session(name,points)
 roll,paid,farewells=.99,0,0
 local api={storySeed=31,random=function() return roll end,release=function() end,valid=function() return true end,
  reserve=function() return "id" end,joined=function() return true end,transfer=function() end,
  farewell=function() farewells=farewells+1 end,follow=function() end,pay=function(n) paid=paid+n end}
 local s=Core.new("t","save",api)
 s.words=Words.new()
 s.data.seen.welcome,s.data.seen.invite=1,1
 s.data.contacts={[name]=points or 40}
 return s,world()
end
local function has(t,text) if type(t)=="table" then for _,v in pairs(t) do if has(v,text) then return true end end return false end return t==text end
local function last(s) return s.data.history[#s.data.history] end
local function pick(s,w,text) for _,c in ipairs(Ride.choices(s,w)) do if c[1]==text then return c[2]() end end error("no choice "..text) end
local say=require("inner_playa").say
local function only(w,kind) for k,row in pairs(Jobs.kinds) do if k~=kind then w.jobs[k]=nil end end end
-- Asked, taken, picked up: on the way to the place.
local function go(kind,points,press)
 local name=Jobs.kinds[kind].name
 local s,w=session(name,points)
 only(w,kind)
 assert(Jobs.open(s,w,name),kind)
 roll=press and 0 or .99
 Jobs.offer(s,w,name)
 assert(s.phase=="ride_offer" and s.job.kind==kind and s.rider==name,kind)
 local level=s:level(name)
 assert(has(File[name].kinds[kind].offer[level-1],last(s).text),kind)
 pick(s,w,say("details",level));assert(has(File[name].kinds[kind].what,last(s).text))
 pick(s,w,say("accept",level));assert(s.phase=="pickup",kind)
 w.seated="id";s:step(w,.1,s.token)
 assert(s.phase=="driving" and s.job.stage=="go" and s.rideLine and #s.data.history>0,kind)
 return s,w,name,level
end
local function run(s,w,seconds,each)
 for _=1,seconds*10 do if s.phase=="idle" then return end;if each then each() end;s:step(w,.1,s.token) end
end
local function arrive(s,w) w.speed=0;w.job.near=true;s:step(w,.1,s.token);w.job.near=false end
-- What they think of it comes as a text, 10 to 30 seconds after they got out.
local function posted(s,w)
 local n=#s.data.history
 s.data.clock=(s.data.clock or 0)+5;assert(not Ride.post(s,w) and #s.data.history==n,"not that quickly")
 s.data.clock=s.data.clock+26;assert(Ride.post(s,w) and #s.data.history==n+1,"no text")
 return s.data.history[#s.data.history]
end
local function home(s,w,name,kind,level)
 assert(s.phase=="dropoff",kind.." "..tostring(s.phase).." "..tostring(s.job and s.job.stage))
 w.speed,w.atDrop=0,true
 s:step(w,.1,s.token)
 assert(s.phase=="idle" and s.job==nil and farewells==1,kind)
end
-- Every one of them, done right, at every level it is offered on.
for kind,row in pairs(Jobs.kinds) do
 for _,points in ipairs({30,75}) do
  local s,w,name,level=go(kind,points)
  local g=File[name].kinds[kind]
  run(s,w,60,function() w.speed=15 end)
  assert(s.job.stage=="go" and not s.job.failed,kind)
  if row.scout then
   local a,b,c=table.unpack(s.job.places);assert(a~=b and b~=c and a~=c,"three different places")
   for i=1,3 do
    assert(s.job.leg==i and s.job.place==s.job.places[i])
    arrive(s,w);assert(s.job.stage=="look",kind)
    w.job.near=true;run(s,w,8,function() w.speed=0 end);w.job.near=false
   end
  elseif row.visit then
   arrive(s,w);assert(s.job.stage=="inside" and s.job.loose,kind)
   run(s,w,5);assert(s.job.stage=="inside");w.job.returned=true;s:step(w,.1,s.token)
  elseif row.fight then
   arrive(s,w);assert(s.job.stage=="fight" and s.job.peak==3)
   w.cops,w.job.stars=true,3
   run(s,w,60);assert(s.job.stage=="fight","not that quickly")
   run(s,w,20);assert(s.job.stage=="lose" and s.job.loose)
   run(s,w,30);assert(s.job.stage=="lose","still wanted")
   -- On foot when it is over: time to climb in, not a ride that was left.
   w.driver,w.separated=false,true
   w.cops,w.job.stars=false,0;run(s,w,9);assert(s.phase=="dropoff" and Jobs.status(s,w).goal:find("Get back in"))
   w.driver,w.separated=true,false;run(s,w,.2);assert(Jobs.status(s,w).goal:find("Bring Gat back"))
  elseif row.sweep then
   arrive(s,w);assert(s.job.stage=="clear" and s.job.style)
   w.job.left=3;run(s,w,20);assert(s.job.stage=="clear");w.job.left=0;s:step(w,.1,s.token)
  end
  home(s,w,name,kind,level)
  assert(has(g.done[level-1],posted(s,w).text) and last(s).id=="job."..name..".done",kind)
  assert(paid==row.pay and P.pointsFor(s,name)==points+Jobs.points,kind)
  -- Not again straight away. Later on they will, for less money and no more trust.
  Jobs.offer(s,w,name);assert(s.phase=="idle" and has(File[name].no[level-1],last(s).text),kind)
  s.data.clock=(s.data.clock or 0)+Ride.rest+1
  Jobs.offer(s,w,name);assert(s.phase=="ride_offer");s:stop("x")
  assert(s.job==nil)
 end
end
-- Level one is not asked for favors, nor is Lin, whose favor is Rim Jobs.
do
 local s,w=session("Dex",10);assert(not Jobs.open(s,w,"Dex") and not Jobs.open(s,w,"Lin"))
 s,w=session("Aisha",40);w.vk02="unstarted";assert(not Jobs.open(s,w,"Aisha"),"she still has a public life")
 s,w=session("Dex",40);w.jobs={};assert(not Jobs.open(s,w,"Dex"),"nowhere to go")
 w.jobs=nil;assert(not Jobs.open(s,w,"Dex"))
end
-- A rough ride: a warning first, then it is off. They still have to be brought back, for next to
-- nothing, and it costs trust. Doing it properly later returns half of that.
do
 local s,w,name,level=go("club",60)
 local warned,off
 w.speed=15
 for i=1,40 do
  w.impact=i;run(s,w,1)
  if has(File.Dex.kinds.club.fail,s.rideLine) then off=true end
  if has(File.Dex.kinds.club.close,s.rideLine) then warned=true end
  if s.job.failed then break end
 end
 assert(warned and s.job.failed and s.phase=="dropoff",tostring(s.job.nerve))
 assert(off)
 assert(Jobs.status(s,w).goal:find("Bring Dex back"))
 home(s,w,name,"club",level)
 assert(has(File.Dex.sour[1],posted(s,w).text) and last(s).id=="job.Dex.sour")
 assert(paid>0 and paid<=Jobs.kinds.club.pay*.2 and P.pointsFor(s,"Dex")==60-Jobs.loss)
 s.data.clock=99999;w.jobs=world().jobs;only(w,"scout");w.atDrop,w.impact=false,nil
 Jobs.offer(s,w,"Dex");pick(s,w,say("accept",2));w.seated="id";s:step(w,.1,s.token)
 for _=1,3 do arrive(s,w);w.job.near=true;run(s,w,8);w.job.near=false end
 w.atDrop=true;s:step(w,.1,s.token)
 assert(P.pointsFor(s,"Dex")==60-Jobs.loss+Jobs.points+Jobs.loss//2,P.pointsFor(s,"Dex"))
 assert(s.data.jobLost.Dex==nil)
end
do
 local s,w=go("scout",60)
 w.speed=12;w.impact=1;Jobs.step(s,w,.2);assert(s.job.nerve==100)
 w.cops=true;w.job.stars=1;Jobs.step(s,w,1);assert(math.abs(s.job.nerve-99.45)<.001)
 w.job.stars=2;Jobs.step(s,w,1);assert(math.abs(s.job.nerve-96.95)<.001)
 w.cops=false;w.job.stars=0;w.speed=32;Jobs.step(s,w,1);assert(s.job.nerve<95)
 arrive(s,w);w.job.near=true;w.speed=.8;Jobs.step(s,w,2);assert(s.job.time==2)
 w.speed=6;Jobs.step(s,w,.2);assert(math.abs(s.job.time-2)<.001)
 w.speed=1;Jobs.step(s,w,4);assert(s.job.leg==2)
end
for _,open in ipairs({true,false}) do
 local s,w=go("scout",60)
 s.api.random=function() return .05 end
 s.job.leg=3;w.job.safe=true;arrive(s,w);w.job.near=true;w.speed=0
 Jobs.step(s,w,6);assert(s.job.stage=="bonus" and Jobs.status(s,w).timer)
 w.job.opened=open;Jobs.step(s,w,open and 1 or 91);assert(s.job.stage=="home")
end
-- Lost trust never takes a level away.
do
 local s,w=session("Dex",31);Jobs.dock(s,"Dex");assert(P.pointsFor(s,"Dex")==30 and s:level("Dex")==2)
 s.data.contacts.Dex=76;Jobs.dock(s,"Dex");assert(s:level("Dex")==3)
end
-- Nobody walks into a meeting with the police behind the car.
do
 local s,w=go("club",40)
 w.cops,w.job.stars=true,1;w.speed=0;w.job.near=true;s:step(w,.1,s.token)
 assert(s.job.stage=="go" and Jobs.status(s,w).goal:find("Lose the police"))
end
-- The press. The bar fills while the van is close and drains when it is not.
do
 local s,w,name,level=go("clothes",40,true)
 assert(s.job.press)
 run(s,w,40,function() w.speed=15 end)
 assert(s.job.press=="on","the field is asked for a van")
 w.job.van=15;run(s,w,1)
 assert(has(File.Aisha.press.start,s.rideLine))
 run(s,w,8)
 local t=Jobs.status(s,w);local part=t.part;assert(t.label=="Footage" and part>.1 and part<1)
 w.job.van=60;run(s,w,4);local less=Jobs.status(s,w).part;assert(less<part)
 w.job.van=15
 local warned,seen
 run(s,w,60,function() if has(File.Aisha.press.close,s.rideLine) then warned=true end if has(File.Aisha.press.fail,s.rideLine) then seen=true end end)
 assert(warned and seen and s.job.failed,"the whole city sees her")
 home(s,w,name,"clothes",level)
 -- Shaken off instead.
 s,w=go("food",40,true);run(s,w,40,function() w.speed=15 end)
 w.job.van=15;run(s,w,3);w.job.van,w.job.vanGone=nil,true;s:step(w,.1,s.token)
 assert(s.job.press=="lost" and has(File.Aisha.press.lost,s.rideLine) and not s.job.failed)
 -- No van could be made: no press, and nothing is said about one.
 s,w=go("food",40,true);w.job.noPress=true;run(s,w,40,function() w.speed=15 end);assert(not s.job.press)
end
do
 local s,w=go("records",40,true)
 w.calendar=120
 assert(s.job.recognized and not s.job.press)
 arrive(s,w);w.job.returned=true;s:step(w,.1,s.token)
 assert(s.job.press=="tip")
 run(s,w,6);assert(s.job.press=="on")
 w.job.van=10;run(s,w,50)
 assert(s.job.filmed and not s.job.failed and not s.job.press)
 home(s,w,"Aisha","records",2)
 local social=require("inner_social")
 assert(s.data.jobDone["Aisha.records"] and social.layingLow(s,w))
 w.calendar=122;assert(not social.layingLow(s,w) and social.back(s,w) and not social.back(s,w))
 s,w=go("records",40,true)
 arrive(s,w);w.job.returned=true;s:step(w,.1,s.token)
 w.job.safeDistance=true;run(s,w,7)
 assert(not s.job.press and not s.job.filmed)
end
-- The first time Johnny wants three stars. Then four, then five, and never more.
do
 for n,peak in ipairs({3,4,5,5}) do
  local s,w=session("Gat",40);only(w,"carnage");s.data.jobDone={["Gat.carnage"]=n-1}
  Jobs.offer(s,w,"Gat");assert(s.job.peak==peak,peak)
 end
 local s,w=go("carnage",40)
 arrive(s,w);w.cops,w.job.stars=true,3
 run(s,w,2);w.job.hurt=true;s.rideLine=nil;run(s,w,1)
 assert(has(File.Gat.kinds.carnage.close,s.rideLine),"he is nearly down")
 -- He goes down: the doctor's, and it is the player's fault.
 s.api.valid=function() return false end
 w.fell=s.owned
 s:step(w,.1,s.token)
 assert(s.phase=="idle" and P.pointsFor(s,"Gat")==40-Jobs.loss)
 local H=require("inner_hospital")
 assert(has(H.words.Gat.mad[1],posted(s,w).text) and last(s).id=="job.Gat.down" and #H.rows(s,w,"Gat")==0)
end
-- Julius: too slow and they are gone. Nobody there at all is fine, for half.
do
 local s,w,name,level=go("sweep",40)
 arrive(s,w);w.job.left=2;local warned
 run(s,w,Jobs.kinds.sweep.limit+5,function() if s.job and has(File.Julius.kinds.sweep.close,s.rideLine) then warned=true end end)
 assert(warned and s.job.failed);home(s,w,name,"sweep",level)
 s,w,name,level=go("sweep",40)
 arrive(s,w);run(s,w,40);assert(not s.job.failed);home(s,w,name,"sweep",level)
 assert(paid==Jobs.kinds.sweep.pay//2)
 for r,style in pairs({[0]="foot",[.5]="his",[.99]="yours"}) do
  s,w=session("Julius",40);only(w,"sweep");roll=r;Jobs.offer(s,w,"Julius");assert(s.job.style==style,style)
 end
end
-- A drive-by does not stop first, police or not. And whoever was shot on the way in counts.
do
 for r,stops in pairs({[0]=true,[.5]=false,[.99]=false}) do
  local s,w=session("Julius",40);only(w,"sweep");roll=r;Jobs.offer(s,w,"Julius");pick(s,w,say("accept",2))
  w.seated="id";s:step(w,.1,s.token)
  w.job.near,w.speed,w.cops=true,12,true;s:step(w,.1,s.token)
  assert((s.job.stage=="go")==stops)
  if not stops then w.job.left=0;s:step(w,.1,s.token);assert(s.phase=="dropoff" and not s.job.empty) end
 end
end
-- Too far away: the panel says so first. Calling it off after it went wrong is no way out.
do
 local s,w=go("carnage",40);arrive(s,w);w.job.far=true
 assert(Jobs.status(s,w).goal=="Get back to Gat")
 s,w=go("club",60);s.job.failed=true;s.job.stage,s.phase="home","dropoff"
 pick(s,w,say("letout",s:level("Dex")));assert(s.phase=="idle" and P.pointsFor(s,"Dex")==60-Jobs.loss)
 assert(has(require("inner_status").lines.Dex.letout,last(s).text),"put out on the way home")
end
-- Troy: too close to his call and it is over, but he still wants to go home.
do
 local s,w,name,level=go("call",40)
 arrive(s,w);w.job.crowd=true
 run(s,w,3);assert(has(File.Troy.kinds.call.close,s.rideLine) and not s.job.failed)
 run(s,w,12);assert(s.job.failed and s.job.stage=="inside","he has to get back in first")
 w.job.crowd,w.job.returned=false,true;s:step(w,.1,s.token)
 home(s,w,name,"call",level)
end
-- Left behind on foot: a warning, then he finds his own way, and it costs the same as any failure.
do
 local s,w=go("carnage",40)
 arrive(s,w);w.cops,w.job.stars=true,3;w.job.far=true
 run(s,w,30)
 assert(s.phase=="idle" and P.pointsFor(s,"Gat")==40-Jobs.loss);posted(s,w);assert(last(s).id:find("abandoned"))
end
-- The hospital, an arrest, a story mission, calling it off: nothing is left behind.
for _,event in ipairs({"hospital","arrest","abandoned"}) do
 local s,w=go("jewelry",40);s:signal(s.token,event);s:step(w,.1,s.token)
 assert(s.job==nil and P.pointsFor(s,"Aisha")==40-Jobs.loss,event)
end
do
 local s,w=go("guns",40);w.free=false;s:sync(w);assert(s.phase=="idle" and s.job==nil and P.pointsFor(s,"Gat")==40)
 s,w=go("guns",40);w.free,w.paused=false,true;s:sync(w);s:step(w,.1,s.token);assert(s.job)
 s,w=go("guns",40);pick(s,w,say("scrap",s:level("Gat")));assert(s.phase=="idle" and s.job==nil and has(require("inner_status").lines.Gat.scrap,last(s).text))
 -- Across town takes longer than an ordinary ride home.
 s,w=go("guns",40);arrive(s,w);w.job.returned=true;s:step(w,.1,s.token);run(s,w,500,function() w.speed=15 end);assert(s.phase=="dropoff")
end
-- Everybody asks for something else the next time, when they have something else.
do
 local s,w=session("Aisha",80);local got={}
 for i=1,8 do s.data.clock=i*9999;roll=(i%4)*.24;Jobs.offer(s,w,"Aisha");local k=s.job.kind;assert(k~=got.last);got[k]=true;got.last=k;s.data.jobLast={Aisha=k};s:stop("x") end
 local n=0;for k in pairs(got) do n=n+1 end;assert(n>=4)
end
-- A long line still fits the panel's own words, and the record can be saved.
do
 local s,w=go("carnage",80);assert(#require("inner_save").pack(s:snapshot())>10)
 -- One thing is blue, never half a sentence.
 local short={["Forgive and Forget"]=true,["Freckle Bitch's"]=true,["On Thin Ice"]=true,["Friendly Fire"]=true}
 for kind,row in pairs(Jobs.kinds) do for _,st in ipairs({"go","look","inside","fight","lose","clear","home"}) do for _,style in ipairs({"foot","his","yours"}) do
  if (st~="look" or row.scout) and (st~="fight" and st~="lose" or row.fight) and (st~="clear" or row.sweep) and (st~="inside" or row.visit) then
   local t=Jobs.status({job={kind=kind,name=row.name,stage=st,nerve=100,time=0,leg=1,style=style,peak=3,place={label="the Red Light district"},footage=0}},{job={left=2}})
   local n=select(2,t.key:gsub("%S+",""))
   assert(t.goal:find(t.key,1,true) and (short[t.key] or n<=3) and not t.key:find("^the ") and not t.key:find("^[Ww]a?i?t? ?by "),kind.." "..st..": "..t.key)
   for _,bad in ipairs({"Hold still","clear the","from the","by the","Drive past"}) do assert(not t.key:find(bad,1,true),t.key) end
  end
 end end end
 for _,k in ipairs({"go","fight","lose","home"}) do s.job.stage=k;local t=Jobs.status(s,w);assert(#t.goal<60 and t.goal:find(t.key,1,true),t.goal);assert(not t.goal:find("%d+s"));assert(k~="fight" or t.timer:find("^%d:%d%d$")) end
 local ops=Screen.panel({title=Screen.title("favor","Aisha"),part=.5,label="Footage"},function() return 10 end)
 assert(has(ops,"FAVOR (AISHA)") and has(ops,"Footage"))
end
print("inner jobs ok")
