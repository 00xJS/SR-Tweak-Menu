-- What somebody gives the player for a favor, and the pages that show how it stands with each of them:
-- trust, standing, times out together, their own missions, activities, places, and what came from them.
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P=require("inner_circle"),require("inner_progress")
local Gifts,Ledger,Homie,T=require("inner_gifts"),require("inner_ledger"),require("inner_homie"),require("inner_trust")
local Jobs,Favors,Ride=require("inner_jobs"),require("inner_favors"),require("inner_rides")
local got,paid
local function new(points)
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",vk02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr01="complete",wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={},control=true,absent={},guests={},routes={},
  counts={tags=5,vandalism=1,hijacking=1,fraud=1,cds=10},access=true,shopOpen=true,rollerzShop=true,car=true,seat=true,path=true,
  churchSafe=true,actorSlot=true,modelSlot=true,partySpace=true,unique=true,vehicle=9,jobs={},job={},theft={}}
 for _,n in ipairs(P.names) do w.known[n]=true;w.absent[n]=true;w.routes[n]={name="spot",at={0,0,0},pickup={0,0,0}} end
 for kind in pairs(Jobs.kinds) do w.jobs[kind]={{nav=kind.."1",label="Downtown"},{nav=kind.."2",label="the Docks"},{nav=kind.."3",label="the Barrio"}} end
 got,paid={},0
 local s=Core.new("t","save",{storySeed=31,random=function() return .99 end,release=function() end,valid=function() return true end,
  reserve=function() return "id" end,joined=function() return true end,transfer=function() end,farewell=function() end,follow=function() end,
  pay=function(n) paid=paid+n end,gift=function(k) got[#got+1]=k end,tool=function(k) got[#got+1]="tool "..k end,locked=function() return true end})
 s.words=require("inner_words").new();s.words:now(s,w)
 s.data.seen.welcome,s.data.seen.invite=1,1
 for _,n in ipairs(P.names) do P.set(s,n,points or 0) end
 return s,w
end
local function has(list,t) for _,x in ipairs(list) do if x==t then return true end end end
local function find(rows,text) for _,r in ipairs(rows) do if r.label:find(text,1,true) then return r end end end
local function posts(s,w) s.data.clock=(s.data.clock or 0)+100;while Ride.post(s,w) do end end
-- ------------------------------------------------------------ what they give
do
 local seen={}
 for _,name in ipairs(P.names) do
  assert(#Gifts.words[name]>=3)
  for _,t in ipairs(Gifts.words[name]) do
   assert(#t<=100 and t:find("[%.%?!]$") and not t:find("[^\32-\126]") and not seen[t] and not t:find("Boss"),t);seen[t]=true
   assert(not (name=="Gat" and (t:find("Aisha") or t:find("Eesh"))),t)
  end
 end
 -- Low trust: they owe one call. That is the thanks, and there is only one text about it.
 local s,w=new(40)
 Gifts.thank(s,w,"Dex");assert(Homie.owed(s,"Dex") and #s.data.mail==1 and #got==0)
 -- It still stands: something else this time. It is there when the text about it is, not before.
 Gifts.thank(s,w,"Dex");assert(#s.data.mail==2 and paid==0)
 posts(s,w);assert(paid==Gifts.cash,"Dex pays")
 assert(Gifts.recent(s,"Dex")[1].what=="$"..Gifts.cash//100)
 local want={Julius="respect",Gat="ammo",Troy="40oz",Aisha="krystal"}
 local label={Julius="Respect",Gat="Ammo",Troy="40 oz.",Aisha="Bubbly"}
 for name,kind in pairs(want) do
  s,w=new(80);Gifts.thank(s,w,name);assert(not Homie.owed(s,name) and has(Gifts.words[name],s.data.mail[1].text))
  posts(s,w);assert(#got==1 and got[1]==kind and Gifts.recent(s,name)[1].what==label[name],name)
 end
 -- Lin: what opens cars, when the player has a use for it.
 s,w=new(80);Gifts.thank(s,w,"Lin");posts(s,w);Gifts.thank(s,w,"Lin");posts(s,w)
 assert(got[1]=="tool pick" and got[2]=="tool jim" and Gifts.recent(s,"Lin")[1].what=="Slim Jim" and Gifts.recent(s,"Lin")[2].what=="Lockpick")
 s,w=new(80);s.api.locked=function() return false end;Gifts.thank(s,w,"Lin");posts(s,w)
 assert(#got==0 and paid==Gifts.cash and not has(Gifts.words.Lin,s.data.history[#s.data.history].text),"no word about a tool")
 -- The list stays short.
 s,w=new(80);for i=1,60 do Gifts.log(s,"Gat","$"..i) end
 assert(#s.data.gifts==Gifts.keep and Gifts.recent(s,"Gat")[1].what=="$60" and #Gifts.recent(s,"Dex")==0)
end
-- ------------------------------------------------------------ where they come from
do
 -- A favor: a thank-you.
 local s,w=new(80);s.data.favors={Gat={base=0}}
 s.data.clock=0;Favors.check(s,w,P.award);s.data.clock=100
 assert(Favors.check(s,w,P.award)=="Gat");posts(s,w);assert(got[1]=="ammo")
 -- A special one: money every time, a gift the first time.
 s,w=new(80)
 local function finish(kind)
  s:begin("dropoff");s.rider,s.owned="Gat","x";s.job={name="Gat",kind=kind,stage="home",time=0,calm=0,away=0,loose=true}
  w.atDrop,w.speed,w.driver,w.seated,w.job,s.elapsed,s.wait=true,0,true,"x",{},100,5
  Jobs.step(s,w,.1);assert(s.phase=="idle")
 end
 finish("burger");posts(s,w)
 assert(paid==Jobs.kinds.burger.pay and #got==1 and Ledger.hung(s,"Gat")==1)
 assert(Gifts.recent(s,"Gat")[2].what=="$200")
 finish("burger");posts(s,w);assert(#got==1 and Ledger.hung(s,"Gat")==2)
end
-- ------------------------------------------------------------ the pages
do
 local s,w=new(40)
 local function current() return true end
 local titles={}
 for _,name in ipairs(P.names) do
  local list=Ledger.missions(s,w,name)
  assert(#list==({Julius=2,Gat=4,Dex=3,Troy=2,Lin=4,Aisha=6})[name],name.." "..#list)
  for _,m in ipairs(list) do
   assert(m.title and not titles[m.title] and #m.title<=24 and m.what and #m.what>10 and m.done==0 and not m.again,m.title);titles[m.title]=true
  end
 end
 local page=Ledger.page(s,w,current)
 assert(#page.rows==6 and find(page.rows,"Julius").label=="Julius: Level 2")
 local dex=find(page.rows,"Dex").open()
 assert(dex.title=="Dex" and find(dex.rows,"Trust: Level 2, 40 of 75") and find(dex.rows,"Standing: Good") and find(dex.rows,"Hung Out: 0 times"))
 assert(find(dex.rows,"Unique Missions: 0 of 3") and find(dex.rows,"Activities: 0 of 9") and find(dex.rows,"Places: 0 of 7") and not find(dex.rows,"Recent Rewards"))
 assert(find(dex.rows,"Trust").fixed and find(dex.rows,"Standing").fixed and not find(dex.rows,"Standing").help)
 for part,title in pairs({["Unique Missions"]="Dex's Unique Missions",Activities="Dex's Activities",Places="Dex's Places"}) do
  local pg=find(dex.rows,part).open();assert(pg.title==title);for _,r in ipairs(pg.rows) do assert(r.fixed and (part=="Unique Missions" or not r.help)) end
 end
 do local g=new(40);Gifts.log(g,"Dex","$50");local pg=find(Ledger.person(g,w,"Dex",current)().rows,"Recent Rewards").open();assert(pg.title=="Dex's Recent Rewards" and #pg.rows==1) end
 -- Lin's last night is not told before it has happened.
 do local m=Ledger.missions(s,w,"Lin")[4];assert(m.title=="?????" and not m.what:find("last"));s.data.outDone={last=1};m=Ledger.missions(s,w,"Lin")[4];assert(m.title=="One More Night" and m.done==1 and not m.again);s.data.outDone=nil end
 -- What happened shows up.
 s.data.jobDone={["Dex.club"]=2};s.data.favors={Dex={base=0,done=true}}
 s.data.acts={Dex={lc_racing01=3}};s.data.went={Dex={strip=1,gang=2}};s.data.hung={Dex=1};s.data.awards={rim=true}
 T.lose(s,"Dex","mild",{quiet=true})
 dex=find(Ledger.page(s,w,current).rows,"Dex").open()
 assert(find(dex.rows,"Unique Missions: 2 of 3") and find(dex.rows,"Activities: 1 of 9") and find(dex.rows,"Places: 1 of 7"),"counts")
 assert(find(dex.rows,"Hung Out: 1 time") and not find(dex.rows,"Hung Out: 1 times") and find(dex.rows,"Standing: "..T.standing(s,"Dex")))
 local acts=find(dex.rows,"Activities").open().rows;assert(#acts==9 and find(acts,"Racing at the airport").label:find("3"))
 -- An old save knows about rides from before the count.
 s.data.hung=nil;s.data.awards={["ride.Dex.half"]=true};assert(Ledger.hung(s,"Dex")==3)
 Ledger.out(s,"Dex");assert(Ledger.hung(s,"Dex")==4)
 -- The last two levels.
 P.set(s,"Dex",80);assert(find(find(Ledger.page(s,w,current).rows,"Dex").open().rows,"Trust: Level 3"))
 s.data.finales={Dex=true};assert(find(find(Ledger.page(s,w,current).rows,"Dex").open().rows,"Trust: Level 4"))
 -- Somebody the player has not met has no page. Somebody who is gone keeps theirs.
 s,w=new(0);w.known.Lin=false;w.linIntroduced=false;assert(not find(Ledger.page(s,w,current).rows,"Lin"))
 s,w=new(40);s.data.jobDone={["Lin.pick"]=1};w.wr06,w.wr07,w.wr08="complete","complete","complete"
 assert(find(Ledger.page(s,w,current).rows,"Lin"))
 for _,m in ipairs(Ledger.missions(s,w,"Lin")) do assert(not m.again) end
end
-- ------------------------------------------------------------ once more
do
 local s,w=new(80)
 s.data.jobDone={["Gat.burger"]=1};s.data.favors={Gat={base=0,done=true}}
 local function mission(name,id) for _,m in ipairs(Ledger.missions(s,w,name)) do if m.id==id then return m end end end
 local m=mission("Gat","burger");assert(m.done==1 and m.again and not mission("Gat","carnage").again)
 -- On foot there is nothing to start: the page says what is missing.
 w.vehicle=nil;assert(m.again()=="Get in a car with a free seat first." and s.phase=="idle");w.vehicle=9
 local text=m.again()
 assert(type(text)=="string" and s.phase=="pickup" and s.job.kind=="burger" and s.rider=="Gat","off they go: "..s.phase)
 -- Not while something else is going on.
 assert(not mission("Gat","favor").again);s:stop("x")
 m=mission("Gat","favor");text=m.again();assert(type(text)=="string" and s.data.favors.Gat.base==1 and not s.data.favors.Gat.done)
 -- It counts as done all the while. The thanks for a second time is never a call.
 assert(mission("Gat","favor").done==1)
 P.set(s,"Gat",40);w.counts.vandalism=2;s.data.clock=0;Favors.check(s,w,P.award);s.data.clock=200
 assert(Favors.check(s,w,P.award)=="Gat" and not Homie.owed(s,"Gat") and s.data.mail[#s.data.mail].gift)
 -- No place for it in the city right now: nothing to choose.
 s,w=new(80);s.data.jobDone={["Dex.club"]=1};w.jobs.club=nil;assert(not mission("Dex","club").again)
 -- Lin's: another car, and Rim Jobs once more.
 s,w=new(80);s.data.jobDone={["Lin.pick"]=1,["Lin.jim"]=1};s.data.awards.rim=true
 m=mission("Lin","pick");assert(m.done==1);m.again();assert(s.data.theftJob and s.data.theftJob.kind=="pick")
 s.data.theftJob=nil
 m=mission("Lin","rim");assert(m.done==1 and m.again);m.again();assert(s.phase=="rim_offer" and s.rim.again)
 local L=require("inner_lin");L.act(s,w,s.token,"accept")
 assert(s.phase=="rim_find","she goes along with it: "..s.phase.." "..tostring(s.last))
end
print("ok  gifts and the pages about everybody")
