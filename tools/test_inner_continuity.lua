-- Mission outcomes must survive the per-tick sync, every contact needs a
-- recovery check-in, and every trust level must be reachable by playing.
package.path="SRTweakMenu/?.lua;"..package.path
local C,P=require("inner_circle"),require("inner_progress")
local function world()
 local w={single=true,free=true,paused=false,replay=false,forced=false,tss01="complete",
  julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",
  vk04a="unstarted",dexAvailable=true,troy="early",aishaPrivate=true,known={}}
 for _,n in ipairs(P.names) do w.known[n]=true;w[n:lower().."Informed"]=true end
 return w
end
local failed={}
local function check(name,fn)
 local ok,err=pcall(fn)
 print((ok and "ok   " or "FAIL ")..name..(ok and "" or ": "..tostring(err)))
 if not ok then failed[#failed+1]=name end
end
local function fresh(w)
 local s=C.new("test","save",{storySeed=7})
 s:sync(w)
 return s
end
check("sync keeps an active mission",function()
 local w=world();local s=fresh(w)
 local t=P.start(s,w,"wr01")
 for _=1,5 do s:sync(w) end
 assert(s.phase=="mission" and s.token==t,"mission token lost")
 assert(P.finish(s,w,t,"complete"),"finish rejected")
end)
check("sync keeps a pending result",function()
 local w=world();local s=fresh(w)
 local t=P.start(s,w,"wr01")
 assert(P.finish(s,w,t,"complete"))
 s:sync(w)
 w.free=true
 s:sync(w)
 assert(P.resume(s,w),"completion message lost")
 assert(not P.resume(s,w) and s.data.trust==18)
end)
check("sync still drops a mission on replay or multiplayer",function()
 for field,value in pairs({replay=true,single=false}) do
  local w=world();local s=fresh(w)
  local t=P.start(s,w,"wr01")
  w[field]=value
  s:sync(w)
  assert(s.phase=="idle" and not s.mission,field)
  w[field]=not value
  assert(not P.finish(s,w,t,"complete"),field)
 end
end)
local owner={Julius="tss02",Lin="wr01",Gat="vk01",Dex="lc02",Troy="lc02",Aisha="vk02"}
for _,name in ipairs(P.names) do
 for _,condition in ipairs({"hospital","arrest"}) do
  check(condition.." check-in from "..name,function()
   local w=world();local s=fresh(w)
   local t=P.start(s,w,owner[name])
   assert(P.finish(s,w,t,"failed",name=="Lin" and "wr01_truck_destroyed" or "any",condition,name))
   assert(P.decline(s,t))
   w.free=true;w.recovering=true
   assert(not P.resume(s,w),"spoke before recovery")
   w.recovering=false
   local text=P.resume(s,w)
   assert(text and s.data.history[#s.data.history].who==name,"no check-in")
   assert(not P.resume(s,w),"repeated")
   s:sync(w)
   assert(s.phase=="checkin","sync dropped the check-in")
   local token,n=s.token,#s.data.history
   assert(s:reply(w,"reassure",token) and not s:reply(w,"reassure",token),"double input")
   assert(#s.data.history==n+2 and s.data.history[n+2].who==name and s.phase=="idle")
  end)
 end
 check("retry stays silent for "..name,function()
  local w=world();local s=fresh(w)
  local n=#s.data.history
  local t=P.start(s,w,owner[name])
  assert(P.finish(s,w,t,"failed","any","hospital",name))
  w.free=true
  assert(not P.resume(s,w) and #s.data.history==n)
 end)
 check("trust levels reachable for "..name,function()
  local w=world();local s=fresh(w)
  -- Talk alone gets there, but not in one evening: each talk pays once a level.
  w.vk02="complete"
  w.past={vk02=true}
  local T=require("inner_talks")
  local rounds=0
  while P.pointsFor(s,name)<C.threshold[2] and rounds<12 do
   rounds=rounds+1
   for _,p in ipairs({"here","text"}) do for _,r in ipairs(T.rows[name][p]) do
    local t=P.open(s,w,name,"talk."..r[1],p=="here" and function() return true end or nil)
    if t then P.reply(s,w,t,r.best) end
   end end
   P.award(s,name,"question."..rounds,4)
   s.data.clock=(s.data.clock or 0)+T.again
  end
  assert(rounds>2,"too fast")
  assert(P.pointsFor(s,name)>=C.threshold[2],name.." tops out at "..P.pointsFor(s,name))
 end)
end
check("recovery lines are clean and distinct",function()
 local R=require("inner_recovery")
 local seen,count={},0
 local function line(x)
  assert(#x>0 and #x<=100 and not x:find("[^ -~]") and not seen[x],x)
  seen[x]=true;count=count+1
 end
 for _,set in pairs(R.lines) do for _,c in ipairs({"hospital","arrest"}) do
  assert(#set[c]==4)
  for _,pair in ipairs(set[c]) do assert(#pair==2);line(pair[1]);line(pair[2]) end
 end end
 for _,set in pairs(R.answers) do for _,k in ipairs({"reassure","later"}) do
  assert(#set[k]==2);line(set[k][1]);line(set[k][2])
 end end
 assert(count==100,count)
end)
local Mo=require("inner_moments")
for _,name in ipairs(P.names) do
 check("one agreed finale for "..name,function()
  local w=world();local s=fresh(w);w.vk02="complete"
  assert(not P.open(s,w,name,"finale"),"offered below level three")
  if name=="Lin" then s.data.trust=75 else s.data.contacts={[name]=75} end
  local t=assert(P.open(s,w,name,"finale"))
  assert(P.reply(s,w,t,2) and s:level(name)==3,"not yet changed the level")
  local text
  if name=="Aisha" then
   assert(not P.open(s,w,name,"finale"),"immediate repeat")
   s.data.clock=(s.data.clock or 0)+1800
  end
  t,text=P.open(s,w,name,"finale")
  assert(t and text==Mo.finale[name][2],"the offer was replaced by the old answer")
  local n=P.pointsFor(s,name)
  assert(P.reply(s,w,t,1) and s:level(name)==4 and P.pointsFor(s,name)==n)
  assert(not P.open(s,w,name,"finale"),"offered twice")
  assert(C.new("again","save",{},s:snapshot()):level(name)==4,"lost on reload")
 end)
 check("grief needs wr08 and knowledge: "..name,function()
  local w=world();local s=fresh(w)
  w.wr06,w.wr07,w.vk02="complete","complete","complete"
  w.knowsLin={[name]=true,Gat=true}
  assert(not P.open(s,w,name,"lin"),"spoke before wr08")
  w.wr08="complete";w.knowsLin={}
  assert(not P.open(s,w,name,"lin"),"spoke without knowing")
  w.knowsLin={[name]=true,Gat=true}
  if name=="Lin" then assert(not P.open(s,w,name,"lin"));return end
  local n,t=P.pointsFor(s,name),P.open(s,w,name,"lin")
  assert(t and P.reply(s,w,t,1) and P.pointsFor(s,name)==n,"grief paid trust")
  assert(not P.open(s,w,name,"lin"),"repeated")
 end)
end
check("completed missions speak and pay once",function()
 for id,row in pairs(Mo.done) do
  local name=row[1]
  local w=world();w.gatRecovered=true
  local s=fresh(w)
  local t=P.start(s,w,id);assert(P.finish(s,w,t,"complete"));w.free=true
  assert(P.resume(s,w),id.." silent")
  assert(s.data.history[#s.data.history].who==name and P.pointsFor(s,name)==require("inner_trust").gain(name,0,Mo.points),id)
  assert(not P.resume(s,w) and not P.start(s,w,id),id.." repeated")
  w=world();w.gatRecovered=true;w[name:lower().."Informed"]=false
  s=fresh(w);t=P.start(s,w,id);P.finish(s,w,t,"complete");w.free=true
  assert(not P.resume(s,w),id.." spoke uninformed")
 end
end)
check("moment and topic lines are clean and distinct",function()
 local used,count={},0
 local function walk(x,path)
  if type(x)=="table" then for k,v in pairs(x) do walk(v,path.."."..tostring(k)) end
  elseif type(x)=="string" and x:find("[ .?!]") and x~="About Lin." then
   assert(#x<=100 and not x:find("[^ -~]") and not used[x],path..": "..x)
   used[x]=true;count=count+1
  end
 end
 for _,part in ipairs({"done","lin","finale"}) do walk(Mo[part],part) end
 print("     "..count.." lines checked")
end)
local function ride(broken,event)
 local w=world()
 for _,k in ipairs({"access","car","seat","actorSlot","modelSlot","unique","path","partySpace"}) do w[k]=true end
 w.vehicle="car1"
 local released=0
 local api={reserve=function() return "lin" end,valid=function() return true end,joined=function() return true end,
  transfer=function() end,random=function() return 0 end,release=function() released=released+1 end}
 if broken then api[broken]=function() error("injected") end end
 local s=C.new("test","save",api)
 s:sync(w)
 s.data.trust=75
 s:stop("reset")
 local t=s:contact(w,true)
 if t and s.phase=="dialing" then s:step(w,.1,t) end
 return s,released
end
check("adapter failures stop cleanly and release once",function()
 for name,expected in pairs({random=0,reserve=0,valid=1,joined=1,transfer=1}) do
  local s,released=ride(name)
  assert(s.phase=="idle" and not s.owned and released==expected,name.." released "..released)
  assert(s.last==name.." error",name..": "..tostring(s.last))
  s:stop("again")
 end
 local s,released=ride()
 assert(s.last=="joined" and released==0,"a joined homie belongs to the player")
end)
check("seeded calls repeat and never touch gameplay random",function()
 local function run()
  local w=world()
  local s=C.new("test","save",{storySeed=11,random=function() error("gameplay random used") end})
  s:sync(w)
  local out={}
  for i=1,60 do out[i]=s:answers(.65) and 1 or 0 end
  return table.concat(out)
 end
 local a=run()
 assert(a==run() and a:find("1") and a:find("0"))
end)
check("Julius steps in once and trust loss is adjustable",function()
 local D=require("inner_reminders")
 local function week(percent)
  D.configure(percent)
  local w=world();local s=fresh(w)
  w.control=true;s.data.contacts={Gat=60,Dex=60}
  local leader,day,low=0,0,{}
  for _,owner in ipairs({"Gat","Dex"}) do
   local id="job"..owner
   assert(D.assign(s,w,id,owner,"mission"))
   for _=1,7 do
    day=day+1
    D.day(s,w,s.id,day,{[id]={open=true,actionable=true,juliusKnows=true}})
   end
   low[owner]=s.data.contacts[owner]
   D.close(s,id)
   assert(s.data.contacts[owner]==low[owner]+math.ceil((60-low[owner])/2),"late work was not half repaired")
  end
  for _,h in ipairs(s.data.history) do if h.who=="Julius" and h.id:match("^reminder") then leader=leader+1 end end
  return leader,low.Gat,low.Dex
 end
 local n,gat,dex=week(100)
 assert(n==1,"Julius spoke "..n.." times")
 assert(gat<60 and dex<60)
 local _,half=week(50)
 local _,none=week(0)
 D.configure(100)
 assert(none==60 and half>gat and half<60)
 assert(D.configure("junk")==100 and D.configure(900)==100 and D.configure(-5)==0);D.configure(100)
end)
check("a failed capture mission needs proof that Gat is free",function()
 local w=world();local s=fresh(w)
 w.vk04a="failed";assert(not P.allowed(s,w,"Gat"))
 w.gatHeld=true;assert(not P.allowed(s,w,"Gat"))
 w.gatHeld=false;assert(P.allowed(s,w,"Gat"))
 w.vk04a="complete";assert(not P.allowed(s,w,"Gat"))
 w.gatRecovered=true;assert(P.allowed(s,w,"Gat"))
end)
check("Aisha keeps quiet about public life after vk02",function()
 local w=world();w.vk02="unstarted";local s=fresh(w)
 local here=function() return true end
 assert(P.open(s,w,"Aisha","talk.famous",here));s:stop("next")
 assert(P.open(s,w,"Aisha","talk.show"));s:stop("next")
 assert(not P.open(s,w,"Aisha","talk.hiding"))
 w.vk02="complete";w.past={vk02=true}
 for _,i in ipairs({"studio","show"}) do assert(not P.open(s,w,"Aisha","talk."..i),i) end
 for _,i in ipairs({"contract","famous","why"}) do assert(not P.open(s,w,"Aisha","talk."..i,here),i) end
 assert(P.open(s,w,"Aisha","talk.hiding"))
end)
check("one ordered tick",function()
 local w=world();local s=fresh(w)
 local t=P.start(s,w,"wr01")
 for _=1,3 do assert(not P.tick(s,w)) end
 assert(P.finish(s,w,t,"complete"))
 assert(not P.tick(s,w),"spoke while busy")
 w.free=true
 assert(P.tick(s,w) and not P.tick(s,w))
 t=P.start(s,w,"wr02")
 w.loading=true;P.tick(s,w);w.loading=false
 assert(not P.finish(s,w,t,"complete"),"stale mission survived a load")
end)
check("store needs the exact campaign and revision",function()
 local store=require("inner_store").new()
 local w=world();local s=fresh(w)
 s.data.contacts={Gat=30}
 assert(store.put("save","r1",s))
 assert(store.get("save","r1").contacts.Gat==30)
 for _,k in ipairs({{"save","r2"},{"other","r1"},{"save"},{}}) do assert(not store.get(k[1],k[2])) end
 assert(not store.put("other","r1",s) and not store.put("save",nil,s))
 P.start(s,w,"wr01");assert(not store.put("save","r3",s),"stored mid mission")
end)
check("rehearsal reaches rescue and mourning",function()
 local w=world();local s=fresh(w)
 local page=require("inner_scenarios").page(s,w,function() return true end)
 local function press(label)
  for _,row in ipairs(page.rows) do if row.label==label then return row.run() end end
  error("no row "..label)
 end
 for _,id in ipairs({"vk04a","vk05","wr06","wr07","wr08"}) do
  press("Start "..id);press("Simulate complete")
  if id=="vk05" then
   assert(not P.allowed(s,w,"Gat"))
   press("Confirm Gat recovered")
  end
  press("Resume free roam")
 end
 assert(P.allowed(s,w,"Gat") and s.data.seen["vk05.done"]==1)
 assert(not P.open(s,w,"Gat","lin"))
 press("Confirm the crew heard about Lin")
 assert(P.open(s,w,"Gat","lin") and not P.allowed(s,w,"Lin"))
end)
local Fa=require("inner_favors")
for name,job in pairs(Fa.jobs) do
 check("one counted favor for "..name,function()
  local function begin(points)
   local w=world();w.counts={[job.stat]=5}
   local s=fresh(w);s.data.contacts={[name]=points}
   return w,s
  end
  local w,s=begin(0);assert(not P.open(s,w,name,"favor"),"offered to a stranger")
  w,s=begin(30);w.counts={};assert(not P.open(s,w,name,"favor"),"offered without a counter")
  w,s=begin(30)
  local t=assert(P.open(s,w,name,"favor"));assert(P.reply(s,w,t,2) and not Fa.state(s,name))
  local text;t,text=P.open(s,w,name,"favor");assert(text==job.again)
  assert(P.reply(s,w,t,1) and P.pointsFor(s,name)==30,"accepting paid")
  assert(not P.open(s,w,name,"favor"))
  s=C.new("later","save",{},s:snapshot())
  w.counts[job.stat]=5+job.need-1;assert(not P.tick(s,w),"paid early")
  w.counts[job.stat]=0;assert(not P.tick(s,w),"paid on an older save")
  w.counts[job.stat]=5+job.need;w.known[name]=false;assert(not P.tick(s,w),"unreachable contact spoke")
  w.known[name]=true;assert(not P.tick(s,w),"the player may say it first");s.data.clock=(s.data.clock or 0)+Fa.tell;assert(P.tick(s,w) and P.pointsFor(s,name)==45)
  w.counts[job.stat]=50;assert(not P.tick(s,w) and P.pointsFor(s,name)==45,"paid twice")
  assert(not P.open(s,w,name,"favor"))
  if job.max then w,s=begin(30);w.counts[job.stat]=job.max-job.need+1;assert(not P.open(s,w,name,"favor"),"impossible favor") end
 end)
end
check("Troy withdraws by degrees",function()
 local w=world();local s=fresh(w)
 local here=function() return true end
 assert(P.open(s,w,"Troy","talk.joined",here));s:stop("next")
 assert(P.open(s,w,"Troy","talk.home"));s:stop("next")
 w.troy="remote"
 assert(not P.open(s,w,"Troy","talk.joined",here),"he does not come round any more")
 assert(P.open(s,w,"Troy","talk.home"),"he still answers");s:stop("next")
 w.troy="gone";assert(not P.open(s,w,"Troy","talk.home"))
end)
check("favor lines are clean and distinct",function()
 local used={}
 for name,job in pairs(Fa.jobs) do
  local function line(x) assert(#x<=100 and not x:find("[^ -~]") and not used[x],x);used[x]=true end
  for _,k in ipairs({"offer","done"}) do assert(#job[k]==3);for _,p in ipairs(job[k]) do line(p[1]);line(p[2]) end end
  line(job.yes);line(job.no);line(job.again)
 end
end)
check("pausing never ends an interaction",function()
 local w=world();local s=fresh(w)
 local t=assert(P.open(s,w,"Gat","talk.good"))
 w.paused=true;P.tick(s,w,nil,nil,.1);P.tick(s,w)
 w.paused=false;assert(P.reply(s,w,t,1),"conversation lost")
 w.vk01="failed"
 s:begin("driving");s.owned="lin";w.paused=true;P.tick(s,w)
 assert(s.phase=="driving" and s.owned=="lin","ride lost")
end)
check("a ride outcome survives the hospital",function()
 local w=world();local s=fresh(w)
 local token=s:begin("driving")
 s:signal(token,"hospital");w.free=false;w.recovering=true
 for _=1,5 do P.tick(s,w,nil,nil,.1) end
 assert(s.phase=="resolving","outcome dropped")
 w.free=true;w.recovering=false;w.confirmed=true
 P.tick(s,w,nil,nil,.1)
 assert(s.phase=="checkin","no check-in")
end)
check("an ignored message expires through the tick",function()
 local w=world();local s=fresh(w)
 s.data.seen.invite=1;s:begin("opening");w.access,w.car=true,true
 for _=1,250 do P.tick(s,w,nil,nil,1) end
 assert(s.phase=="idle","still waiting")
 assert(P.open(s,w,"Gat","talk.good"))
 for _=1,100 do P.tick(s,w,nil,nil,1) end
 assert(s.phase=="conversation","conversation cut short on foot")
 for _=1,150 do P.tick(s,w,nil,nil,1) end
 assert(s.phase=="idle","conversation never expired")
end)
check("stepping never ends a mission",function()
 local w=world();local s=fresh(w)
 local t=P.start(s,w,"wr01")
 s:step(w,.1,t);assert(s.phase=="mission" and P.finish(s,w,t,"complete"))
end)
check("browsing contacts keeps an unread result",function()
 local w=world();local s=fresh(w)
 local t=P.start(s,w,"wr01");P.finish(s,w,t,"complete")
 local page=require("inner_contacts").page(s,w,function() return true end)
 page.rows[1].run();assert(s.result,"result deleted")
 w.free=true;assert(P.tick(s,w) and s.data.trust==18)
end)
check("nothing starts over an unread result",function()
 local w=world();local s=fresh(w)
 s.result={id="vk01",result="failed",token="x"}
 w.access,w.car,w.shopOpen,w.rollerzShop,w.wr01=true,true,true,true,"complete"
 assert(not s:contact(w,false) and s.phase=="idle","call started")
 assert(not require("inner_lin").offer(s,w) and s.phase=="idle","favor started")
end)
check("finishing late work repairs half the trust it cost",function()
 for _,name in ipairs(P.names) do
  local w=world();w.control=true;local s=fresh(w)
  s.data.trust=90;s.data.contacts={[name]=90}
  local R=require("inner_reminders")
  R.assign(s,w,"a",name,"stronghold");R.assign(s,w,"b",name,"stronghold")
  local f={a={open=true,actionable=true},b={open=true,actionable=true}}
  for d=1,8 do R.day(s,w,s.id,d,f) end
  local low=P.pointsFor(s,name);assert(low<90)
  s=C.new("later","save",{},s:snapshot())
  R.close(s,"a");assert(P.pointsFor(s,name)==low,"repaired with work outstanding")
  local back=low+math.ceil((90-low)/2)
  w.b="complete";R.day(s,w,s.id,9,f);assert(P.pointsFor(s,name)==back,name.." "..P.pointsFor(s,name))
  R.close(s,"b");R.day(s,w,s.id,10,f);assert(P.pointsFor(s,name)==back,"repaired twice")
 end
end)
check("Playa says little until level three and most at level four",function()
 local Y=require("inner_playa")
 local cap,total,n={3,6,14,99},{0,0,0,0},{0,0,0,0}
 local talked={}
 local function words(x) local c=0;for _ in x:gmatch("[%w']+") do c=c+1 end;return c end
 local function look(id,row)
  for slot=1,3 do
   for l=1,4 do
    local x=row[slot] and row[slot][l]
    if x~=false then
     assert(type(x)=="string" and #x>0 and #x<=70 and not x:find("[^ -~]"),id.." "..slot.."/"..l..": "..tostring(x))
     assert(words(x)<=cap[l],id.." says too much at level "..l..": "..x)
     total[l]=total[l]+words(x);n[l]=n[l]+1
    end
   end
  end
  for l=1,4 do assert(not row[2][l] or row[2][l]~=row[3][l],id.." same choice twice at "..l) end
 end
 for _,name in ipairs(P.names) do
  local w=world();local s=fresh(w)
  for l,points in ipairs({0,30,75,100}) do
   s.data.trust=points;s.data.contacts={[name]=points};s.data.finale=l==4;s.data.finales={[name]=l==4}
   -- The talks of inner_talks follow the same rule: hardly a word to a stranger, whole sentences to family.
   for _,p in ipairs({"here","text"}) do for _,r in ipairs(require("inner_talks").rows[name][p]) do
    for _,x in ipairs({r[2][l],r[4][1][l],r[5][1][l]}) do
     assert(words(x)<=({5,11,16,99})[l],name.." "..r[1].." at level "..l..": "..x)
     talked[l]=(talked[l] or 0)+words(x)
    end
   end end
  end
  for key,row in pairs(Y.lines[name]) do look(name.."."..key,row) end
 end
 for key,row in pairs(Y.small) do
  for l=1,4 do
   local x=row[l]
   assert(#x<=70 and not x:find("[^ -~]") and words(x)<=cap[l],key.." level "..l..": "..x)
   assert(Y.say(key,l)==x)
  end
 end
 for name,own in pairs(Y.own) do for key,row in pairs(own) do for l=1,4 do
  assert(Y.small[key] and #row[l]<=70 and words(row[l])<=cap[l] and Y.say(key,l,name)==row[l],name.." "..key..l)
 end end end
 for id,by in pairs(require("inner_brief_words").yes) do for l=1,4 do
  assert(#by[l]==2 and by[l][1]~=by[l][2]);for _,x in ipairs(by[l]) do assert(#x<=70 and words(x)<=cap[l],id..l..": "..x) end
 end end
 local T=require("inner_tips")
 for _,r in ipairs(T.tracks) do for i=1,3 do assert(T.said(fresh(world()),r[1],i)) end end
 local avg={}
 for l=1,4 do avg[l]=total[l]/n[l] end
 assert(avg[1]<=2.4 and avg[2]>avg[1] and avg[3]>avg[2]*1.4 and avg[4]>avg[3]*1.2,table.concat(avg," "))
 assert(talked[2]>talked[1] and talked[3]>talked[2]*1.2 and talked[4]>talked[3],table.concat(talked," "))
 print(string.format("     Playa words per line: %.1f %.1f %.1f %.1f",avg[1],avg[2],avg[3],avg[4]))
end)
check("one late job never locks level three",function()
 for _,name in ipairs(P.names) do
  local w=world();w.troy="remote";w.vk02="complete"
  local most=Mo.points+15
  -- Two rounds of talk by phone, and their questions.
  for _,r in ipairs(require("inner_talks").rows[name].text) do most=most+6 end
  most=most+24
  local w2=world();w2.control=true;local s=fresh(w2);s.data.trust=most;s.data.contacts={[name]=most}
  local R=require("inner_reminders");R.assign(s,w2,"a",name,"stronghold")
  for d=1,7 do R.day(s,w2,s.id,d,{a={open=true,actionable=true}}) end
  R.close(s,"a")
  local low,rounds=P.pointsFor(s,name),0
  assert(low<most)
  -- Hours of talk always make up for it.
  while s:level(name)<3 and rounds<30 do
   rounds=rounds+1;s.data.clock=(s.data.clock or 0)+require("inner_talks").again
   for _,r in ipairs(require("inner_talks").rows[name].text) do
    local t=P.open(s,w2,name,"talk."..r[1]);if t then P.reply(s,w2,t,r.best) end
   end
  end
  assert(s:level(name)==3 and rounds<20,name.." "..rounds)
  print("     "..name.." can earn at least "..most..", "..P.pointsFor(s,name).." after one late job")
 end
end)
check("Lin checks in without a named failure",function()
 for _,reason in ipairs({"none","wr01_other","wr03_lin_died"}) do
  local w=world();local s=fresh(w)
  local id=reason:sub(1,4)=="wr03" and "wr03" or "wr01"
  local t=P.start(s,w,id);P.finish(s,w,t,"failed",reason~="none" and reason or nil,"hospital")
  P.decline(s,t);w.free=true
  assert((P.tick(s,w)~=nil)==(reason~="wr03_lin_died"),reason)
 end
end)
check("Aisha's private talks wait for her story",function()
 local M=require("inner_moments")
 local w=world();local s=fresh(w)
 s.data.contacts={Aisha=80};w.wr08="complete";w.knowsLin={Aisha=true,Gat=true}
 assert(not M.available(s,w,"Aisha","lin") and not M.available(s,w,"Aisha","finale"))
 w.vk02="complete";assert(M.available(s,w,"Aisha","lin") and M.available(s,w,"Aisha","finale"))
 w.vk04a="complete";assert(not M.available(s,w,"Aisha","lin"),"Gat is held")
 w.gatRecovered=true;w.knowsLin.Gat=nil;assert(not M.available(s,w,"Aisha","lin"),"Gat has not heard")
end)
check("nobody names a person out of story order",function()
 local states={
  {bad={"Ben","Aisha"},set={}},
  {bad={"Johnny"},set={vk02="complete",vk04a="complete",vk07="complete"},held=true},
  {bad={"Lin"},set={vk02="complete",vk07="complete",wr06="complete",wr07="complete"}}}
 local lines=0
 for i,state in ipairs(states) do for _,name in ipairs(P.names) do for level=1,3 do for visit=0,1 do
  local w=world();for k,v in pairs(state.set) do w[k]=v end
  w.past={vk02=w.vk02=="complete" or nil}
  local s=fresh(w);local opened=0
  for _,r in ipairs(require("inner_talks").rows[name][visit==1 and "here" or "text"]) do for choice=1,2 do for _=1,2 do
   local index="talk."..r[1]
   s.data.talked=nil
   local points=({0,30,75})[level]
   s.data.trust=points;s.data.contacts={[name]=points}
   local n=#s.data.history
   local t=P.open(s,w,name,index,visit==1 and function() return true end or nil)
   if t then opened=opened+1;P.reply(s,w,t,choice);s:stop("next") end
   for j=n+1,#s.data.history do local h=s.data.history[j];lines=lines+1
    for _,who in ipairs(state.bad) do
     if not (i==1 and who=="Aisha" and name~="Gat") then
      assert(not h.text:find("%f[%a]"..who.."%f[%A]"),name.." state "..i..": "..h.text)
     end
    end
   end
  end end end
  if visit==0 and P.allowed(s,w,name) then assert(opened>=2*4,name.." state "..i.." has only "..opened/4) end
 end end end end
 print("     "..lines.." lines checked in three story states")
 local A=require("inner_style")
 for level=1,3 do for _,name in ipairs(P.names) do for _,event in ipairs(A.events) do for _=1,3 do
  local w=world();w.wr06="complete";w.vk04a="complete"
  local s=fresh(w);local points=({0,30,75})[level]
  s.data.trust=points;s.data.contacts={[name]=points}
  local x,id=A.line(s,name,event,w);s.data.seen[id]=(s.data.seen[id] or 0)+1
  for _,who in ipairs({"Lin","Ben","Johnny"}) do assert(not x:find("%f[%a]"..who.."%f[%A]"),x) end
 end end end end
end)
check("an answer during a pause waits",function()
 local w=world();local s=fresh(w)
 local t=assert(P.open(s,w,"Gat","talk.good"))
 w.paused=true;assert(not P.reply(s,w,t,1) and s.token==t,"conversation ended")
 w.paused=false;assert(P.reply(s,w,t,1))
 s:begin("offer");t=s.token;w.access,w.car,w.paused=true,true,true
 assert(not s:reply(w,"later",t) and s.token==t,"offer ended")
 w.paused=false;assert(s:reply(w,"later",t))
end)
check("a slow frame does not end a conversation",function()
 local w=world();local s=fresh(w)
 local t=assert(P.open(s,w,"Gat","talk.good"))
 P.tick(s,w,nil,nil,1.2);assert(s.token==t,"cut off")
 P.tick(s,w,nil,nil,-1);assert(s.token==nil,"a broken clock was accepted")
end)
check("one voice per tick, and Lin's ending respects the story",function()
 for seed=1,12 do
  local w=world();w.vk04a="complete";w.wr01="complete"
  w.access,w.car,w.shopOpen,w.rollerzShop=true,true,true,true
  w.vehicle,w.driver,w.seated,w.speed,w.control,w.atDome="c",true,"lin",0,true,true
  w.counts={hijacking=1}
  local s=C.new("s","save",{storySeed=seed,valid=function() return true end,release=function() end})
  s:sync(w);s.data.trust=80;s.data.seen.invite=1
  s.data.favors={Dex={base=0}}
  s:begin("rim_drop");s.owned="lin";s.rim={time=180,wait=0,pace=0,score=90,car="c"}
  local n=#s.data.history
  local text=P.tick(s,w,nil,nil,.1)
  assert(text and #s.data.history==n+1 and s.data.history[n+1].who=="Lin","two voices or a lost ending")
  assert(not text:find("Johnny"),text)
  assert(not P.tick(s,w,nil,nil,.1),"Dex waits a while, the player may say it first")
  s.data.clock=(s.data.clock or 0)+Fa.tell
  assert(P.tick(s,w,nil,nil,.1) and s.data.history[n+2].who=="Dex")
 end
end)
check("CD talk leaves Johnny out while he is held",function()
 local T=require("inner_tips")
 local sent=0
 for seed=1,12 do
  local w=world();w.vk04a="complete";w.control=true
  local s=C.new("s","save",{storySeed=seed});s:sync(w)
  local x=T.music(s,w,s.id,{informed=true,confirmed=true,count=40})
  if x then sent=sent+1;assert(not x:find("Johnny"),x) end
 end
 assert(sent==12,"sent "..sent)
end)
check("Aisha favors and closings while Johnny is held",function()
 local R=require("inner_replay")
 for _,held in ipairs({true,false}) do
  local w=world()
  w.control=true;w.counts={cds=0};w.vk02="complete"
  w.vk04a="complete";w.gatRecovered=not held
  local s=fresh(w)
  s.data.contacts={Aisha=75}
  s.data.seen["Aisha.favor.answer.L3"]=1
  local token,line=P.open(s,w,"Aisha","favor")
  assert(token and line and (line:find("Johnny")~=nil)==not held,line)
  assert(P.reply(s,w,token,1))
  s.data.rotations=s.data.rotations or {}
  s.data.rotations["parting.Aisha"]=0
  local out=R.close(s,w,s.id,"Aisha",true)
  assert(out and (out:find("Johnny")~=nil)==not held,out)
  assert(not R.close(s,w,s.id,"Aisha",true))
 end
end)
check("missing contacts stay out of cross-job reminders",function()
 local D=require("inner_reminders")
 local w=world();w.control=true;w.vk04a="complete"
 local s=fresh(w)
 assert(D.assign(s,w,"job","Dex","mission"))
 local facts={job={open=true,actionable=true,other="Gat",witnessed=true,confirmedComplete=true}}
 D.day(s,w,s.id,1,facts)
 local line=assert(D.day(s,w,s.id,2,facts))
 assert(not line:find("Gat"))
end)
check("a retry decision outlives free roam",function()
 local w=world();local s=fresh(w)
 local n, trust = #s.data.history, s.data.trust
 local attempt=assert(P.start(s, w, "wr01"))
 assert(P.finish(s, w, attempt, "failed", "wr01_truck_destroyed", "alive", "Lin"))
 w.free = true
 assert(not P.resume(s, w))
 assert(#s.data.history == n)
 assert(P.decline(s, attempt), "Lost the pending retry decision")
 assert(P.resume(s, w))
 assert(not P.resume(s, w))
 assert(#s.data.history == n + 1 and s.data.trust == trust)
 assert(s.data.history[n + 1].attempt == attempt)
end)
assert(#failed==0,#failed.." continuity checks failed")
print("IC mission continuity, recovery and reachable trust passed")
