-- The story by text: what comes next and who wants the player for it, what the others say once it is done, and
-- the answer to "What's next?".
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P,F=require("inner_circle"),require("inner_progress"),require("inner_facts")
local B,Words,World,R=require("inner_briefs"),require("inner_brief_words"),require("inner_world"),require("inner_reminders")
local Ride=require("inner_rides")
local function new(points)
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",vk02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr01="complete",wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={},control=true,absent={},guests={},
  finished={tss01=true,tss02=true},open={},counts={}}
 for _,n in ipairs(P.names) do w.known[n]=true;w.absent[n]=true end
 local s=Core.new("t","save",{storySeed=31,random=function() return .5 end,release=function() end,valid=function() return true end})
 s.words=require("inner_words").new();s.words:now(s,w)
 s.data.seen.welcome,s.data.seen.invite=1,1
 for _,n in ipairs(P.names) do P.set(s,n,points or 0) end
 return s,w
end
local function has(list,t) for _,x in ipairs(list) do if type(x)=="table" and has and x~=t then for _,y in ipairs(x) do if y==t then return true end end elseif x==t then return true end end end
local function go(s,w,seconds) for _=1,seconds do s.data.clock=(s.data.clock or 0)+1;B.tick(s,w);Ride.post(s,w) end end
local function last(s) return s.data.history[#s.data.history] end
local OPEN={open=true,actionable=true}
do
 local s,w=new(95);B.tick(s,w)
 s.backupWitness={id="vk09",names={Aisha=true,Lin=true}}
 w.wr06="complete";w.finished.vk09=true;B.tick(s,w);B.tick(s,w)
 assert(not s.backupWitness and #s.data.mail==1 and s.data.mail[1].who=="Aisha" and s.data.mail[1].id=="after.backup.vk09")
end
-- ------------------------------------------------------------ the words
do
 local seen,n={},0
 local function check(who,text)
  n=n+1
  assert(#text<=100 and text:find("[%.%?!]$") and not text:find("[^\32-\126]") and not text:find("  ") and not text:find("Boss"),#text.." "..text)
  assert(not seen[text:lower()],"twice: "..text);seen[text:lower()]=true
  assert(not (who=="Gat" and (text:find("Aisha") or text:find("Eesh"))),text)
 end
 local ids={};for id in pairs(World.jobs) do ids[#ids+1]=id end;for _,id in ipairs(World.strongholds) do ids[#ids+1]=id end
 assert(#ids>=37,#ids)
 for _,id in ipairs(ids) do
  local who=World.jobs[id] or "Julius"
  local b=assert(Words.brief[id],id);assert(#b>=2,id);for _,t in ipairs(b) do check(who,t) end
  check(who,assert(Words.more[id],"more about "..id))
  local g=assert(Words.nag[id],id);assert(#g==2,id);for _,t in ipairs(g) do check(who,t) end
  local a=assert(Words.after[id],id);assert(#a>=2,id)
  for _,r in ipairs(a) do assert(#r>=2 and has(P.names,r[1]),id);for i=2,#r do check(r[1],r[i]) end end
 end
 -- What nobody could know before it happens.
 for id,words in pairs({lc03={"attack","invade"},lc07={"siege"},vk04a={"trap"},wr06={"dead"}}) do
  for _,t in ipairs(Words.brief[id] or {}) do for _,x in ipairs(words) do assert(not t:lower():find(x),t) end end
 end
 for _,k in ipairs({"short","quiet","through","here"}) do for who,l in pairs(Words[k]) do assert(#l>=2);for _,t in ipairs(l) do check(who,t) end end end
 for who,by in pairs(Words.go) do for _,l in pairs(who=="vk08" and {by} or by) do assert(#l>=2);for _,t in ipairs(l) do check(who,t) end end end
 -- Every way a mission can start has a yes and an answer from the one who gives it.
 for _,id in ipairs(ids) do for _,face in ipairs({false,true}) do
  local k=B.kind(id,face);assert(Words.yes[k] and (Words.go[id] or Words.go[World.jobs[id] or "Julius"][k]),id.." "..k)
 end end
 -- A stronghold is always named: by the place it is in.
 for id,place in pairs({saintsrow_stronghold={"Athos Bay","Row"},barrio_stronghold={"Cecil Park"},docks_sh_peninsula={"Stoughton"},docks_stronghold_ware={"Charlestown"},factory_sh_oil={"Black Bottom"},
  factory_sh_steel={"Fox Drive"},downtown_sh_parking={"Filmore"},projects_police={"police station"},projects_sh_loft={"Sunnyvale"},redlight_sh_rooftop={"Prawn Court"},vksuburb_sh_grocery={"Huntersfield"},
  wrsuburb_stronghold_price={"mansion"},wrsuburb_stronghold_apart={"Tidal Spring"},racetrack_stronghold_store={"Pleasant View"},truckyard_stronghold={"Copperton"}}) do
  for _,l in ipairs({Words.brief[id],Words.nag[id]}) do for _,t in ipairs(l) do assert(t:find(place[1],1,true) or place[2] and t:find(place[2],1,true),t) end end
 end
 for who,to in pairs(Words.point) do for _,l in pairs(to) do assert(#l>=2);for _,t in ipairs(l) do check(who,t) end end end
 assert(n>=300,n)
 -- Nothing said here is said anywhere else.
 for _,m in ipairs({"dialogue","talks","tags","spots","calls","ride_words","stories","banter","words_julius","words_gat","words_dex","words_troy","words_aisha","words_lin","favors","playa","job_words","homie","trust","gifts","hospital","wish_words","leads","theft","team_words"}) do
  local h=io.open("SRTweakMenu/inner_"..m..".lua","rb")
  if h then local t=h:read("a");h:close();for s in t:gmatch('"([^"\n]+)"') do if #s>14 then assert(not seen[s:lower()],m..": "..s) end end end
 end
end
-- ------------------------------------------------------------ what comes next
do
 local s,w=new(0)
 w.open.lc01=OPEN
 go(s,w,B.wait-10);assert(#s.data.history==0,"let the player breathe first")
 go(s,w,60);assert(#s.data.history==1 and last(s).who=="Dex" and last(s).id=="brief.lc01" and has(Words.brief.lc01,last(s).text) and not last(s).channel)
 go(s,w,3000);assert(#s.data.history==1,"once")
 -- Two at a time come one after the other.
 s,w=new(0);w.open.lc01,w.open.vk01=OPEN,OPEN
 go(s,w,B.wait+60);assert(#s.data.history==1);go(s,w,B.gap+60);assert(#s.data.history==2 and s.data.history[1].who~=s.data.history[2].who)
 -- Not enough respect yet: nobody calls the player in for nothing.
 s,w=new(0);w.open.lc01={open=true,actionable=false};go(s,w,2000);assert(#s.data.history==0)
 -- Done before anybody wrote.
 s,w=new(0);w.open.lc01=OPEN;go(s,w,20);w.open.lc01=nil;go(s,w,2000);assert(#s.data.history==0)
 -- Out of reach, in the middle of something: later.
 s,w=new(0);w.open.wr01=OPEN;w.known.Lin=false;w.linIntroduced=false;go(s,w,1000);assert(#s.data.history==0)
 s,w=new(0);w.open.lc01=OPEN;s:begin("ride_offer");go(s,w,1000);assert(#s.data.history==0);s:stop("x");go(s,w,60);assert(#s.data.history==1)
 -- A line about somebody the story has taken is not said.
 s,w=new(0);w.wr06="complete";w.open.racetrack_stronghold_store=OPEN;go(s,w,B.wait+60);assert(not last(s).text:find("Lin"))
end
-- ------------------------------------------------------------ afterwards
do
 local s,w=new(0);go(s,w,5)
 w.finished.lc02=true
 go(s,w,60);assert(#s.data.history==0,"the one who gave it speaks first")
 go(s,w,200);local m=last(s);assert(m and m.id=="after.lc02" and m.who~="Dex")
 local ok;for _,r in ipairs(Words.after.lc02) do if r[1]==m.who and (r[2]==m.text or r[3]==m.text) then ok=true end end;assert(ok)
 go(s,w,3000);assert(#s.data.history==1,"one of them, once")
 -- What was behind the player before the mod was there is not news.
 s,w=new(0);w.finished={tss01=true,tss02=true,lc01=true,lc02=true,barrio_stronghold=true};go(s,w,2000);assert(#s.data.history==0)
 -- While Gat is held nobody says his name, and he says nothing.
 s,w=new(0);go(s,w,5);w.finished.vk04a=true;w.vk04a="complete";w.gatHeld=true;go(s,w,300)
 assert(last(s).id=="after.vk04a" and last(s).who~="Gat" and not last(s).text:find("Johnny"))
 -- A stronghold, too.
 s,w=new(0);go(s,w,5);w.finished.factory_sh_oil=true;go(s,w,300);assert(last(s).id=="after.factory_sh_oil")
 -- Another world picture is not a new story: no table, no words.
 s,w=new(0);go(s,w,5);w.finished=nil;go(s,w,100);w.finished={tss01=true,tss02=true};go(s,w,300);assert(#s.data.history==0)
end
-- ------------------------------------------------------------ "What's next?"
do
 local say=require("inner_playa").say
 local function ask(s,w,name) local r=B.rows(s,w,name);s.briefAsk=nil;r=B.rows(s,w,name);assert(#r==1 and r[1][1]==say("next_ask",s:level(name)),name);local n=#s.data.history;local text=r[1][2]();assert(#s.data.history==n+2 and s.data.history[n+1].who=="Playa" and s.data.history[n+1].contact==name and last(s).who==name and last(s).text==text and last(s).read);return text end
 local s,w=new(0)
 w.open.lc02,w.open.vk01=OPEN,{open=true,actionable=false}
 local a,b=ask(s,w,"Dex"),ask(s,w,"Dex");assert(has(Words.brief.lc02,a) and has(Words.brief.lc02,b) and a~=b)
 -- Asked and answered: no text about the same thing afterwards.
 go(s,w,2000);for _,m in ipairs(s.data.history) do assert(m.id~="brief.lc02") end
 assert(has(Words.short.Gat,ask(s,w,"Gat")))
 -- Lin has nothing at the moment. Julius knows who has.
 assert(has(Words.quiet.Lin,ask(s,w,"Lin")))
 local t=ask(s,w,"Julius");assert(has(Words.point.Julius.Dex,t),t)
 t=ask(s,w,"Troy");assert(has(Words.point.Troy.Dex,t),t)
 assert(#B.rows(s,w,"Aisha")==0)
 -- His own come first.
 w.open.saintsrow_stronghold=OPEN;assert(has(Words.brief.saintsrow_stronghold,ask(s,w,"Julius")))
 do
  local test,world=new(95)
  for i=1,10 do world.finished[string.format("lc%02d",i)]=true end
  world.open.wr02=OPEN
  local reply=ask(test,world,"Dex")
  assert(reply:find("Lin") and reply:lower():find("cars"),reply)
  local town=require("inner_town")
  local ride={}
  world.war=true
  assert(town.fight(test,world,"Dex",ride) and not town.fight(test,world,"Dex",ride))
  test.backupWitness={id="lc02",names={Troy=true}}
  assert(B.companions(test,world,"lc02"))
  assert(test.data.mail[1].text==require("inner_backup_words").lc02.Troy)
  assert(not B.companions(test,world,"lc02"))
 end
 -- The Carnales are finished.
 for i=1,10 do w.finished[string.format("lc%02d",i)]=true end;w.open.lc02=nil
 assert(ask(s,w,"Dex"):find("Julius"))
 w.open.saintsrow_stronghold=nil;assert(has(Words.through.Dex,ask(s,w,"Dex")))
 s:begin("driving");assert(#B.rows(s,w,"Dex")==0)
 -- Told about a job: yes, what is it exactly, no. Nothing else until that is said, and only with the one who told.
 s,w=new(0);w.open.lc02=OPEN
 ask(s,w,"Dex");local r=B.rows(s,w,"Dex")
 assert(#r==3 and r[1].only and has(Words.yes.meet[1],r[1][1]) and r[2][1]==say("job_more",1,"Dex") and r[3][1]==say("later",1))
 assert(r[2][2]()==Words.more.lc02);r=B.rows(s,w,"Dex");assert(#r==2,"asked once")
 assert(#B.rows(s,w,"Julius")==1)
 assert(has(Words.go.Dex.meet,r[1][2]()) and s.wantRoute=="lc02" and not s.briefAsk)
 assert(#B.rows(s,w,"Dex")==1)
 ask(s,w,"Dex");r=B.rows(s,w,"Dex");s.wantRoute=nil;assert(type(r[3][2]())=="string" and not s.wantRoute and not s.briefAsk)
 -- Done or gone in the meantime.
 ask(s,w,"Dex");w.open.lc02=nil;assert(not B.rows(s,w,"Dex")[1].only)
end
-- ------------------------------------------------------------ the reminders name the thing
do
 local s,w=new(40)
 assert(R.assign(s,w,"lc05","Dex","mission"))
 local facts={lc05=OPEN};local text
 for day=1,2 do text=R.day(s,w,s.id,day,facts) or text end
 assert(text and has(Words.nag.lc05,text),tostring(text))
 assert(not text:find("That job"))
end
-- ------------------------------------------------------------ whoever sends for the player is there
do
 local H=require("inner_host")
 local s,w=new(0);w.open.lc01=OPEN;w.control=true
 go(s,w,B.wait+60);local text=last(s).text
 assert(H.invites(text) and H.of(s,w)=="Dex",text)
 s.words:now(s,w)
 assert(has(Words.here.Dex,s.words:greet("Dex",{hour=12})) and s.briefAsk.id=="lc01","that is what it is about")
 assert(not has(Words.here.Dex,s.words:greet("Dex",{hour=12})) and H.of(s,w)=="Dex","said once, and still waiting for an answer")
 local r=B.pending(s,w,"Dex",true);assert(#r==3 and has(Words.yes.here[1],r[1][1]));assert(has(Words.go.Dex.here,r[1][2]()) and last(s).channel=="in person")
 assert(not H.of(s,w) and s.wantRoute=="lc01")
 -- By phone it is somewhere to be soon.
 s.briefAsk={name="Dex",id="lc01"};assert(has(Words.yes.church[1],B.pending(s,w,"Dex")[1][1]))
 -- It is over, too long ago, or not on offer now.
 for i=1,3 do
  H.sent(s,"Dex","lc01","Come by the church.");assert(H.of(s,w)=="Dex")
  if i==1 then w.finished.lc01=true;assert(not H.of(s,w));w.finished.lc01=nil;assert(not s.data.summon)
  elseif i==2 then s.data.clock=s.data.clock+H.lives+1;assert(not H.of(s,w) and not s.data.summon)
  else w.open.lc01=nil;assert(not H.of(s,w));w.open.lc01=OPEN;assert(H.of(s,w)) end
 end
 H.sent(s,"Gat","vk01","The Vice Kings are still walking around.");assert(H.of(s,w)=="Dex","no invitation")
end
print("ok  the story by text")
