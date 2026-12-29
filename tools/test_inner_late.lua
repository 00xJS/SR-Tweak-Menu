-- The last stretch with Lin, the Troy secret and everything after her (inner_late.lua, 2.6.182).
package.path="SRTweakMenu/?.lua;"..package.path
local L,W=require("inner_late"),require("inner_late_words")
local Core,P,F=require("inner_circle"),require("inner_progress"),require("inner_facts")
local Words,Theft,Tasks,Tags=require("inner_words"),require("inner_theft"),require("inner_tasks"),require("inner_tags")
-- ---------------------------------------------------------------- the words
do
 local all={}
 for _,f in ipairs({"task_words","banter","job_words","wish_words","call_words","orders","outing_words","moments","theft","tags","walkin","facts","stories","dialogue","words_lin","words_gat","words_aisha","words_troy","words_dex","words_julius","road_gat","road_lin","road_troy"}) do
  local h=io.open("SRTweakMenu/inner_"..f..".lua","rb");if h then all[#all+1]=h:read("a");h:close() end
 end
 local others=table.concat(all)
 local seen,n={},0
 local function line(t,most)
  n=n+1
  assert(#t<16 or not seen[t] and not others:find('"'..t..'"',1,true),"twice: "..t);seen[t]=true
  assert(t:find("[%.%?!]$") and not t:find("[^\32-\126]") and not t:find("Boss") and not t:find("purple"),t)
  local s=t:gsub("%%s","Fer de Lance"):gsub("%%p","by the factories"):gsub("%%c","truck"):gsub("%%d","the church")
  assert(#s<=(most or 112),#s.." "..s)
 end
 local function said(list,most) for l=1,4 do local a=list[l];local _,c=a:gsub("%S+","");assert(c<=({3,6,14,99})[l] and #a<=(most or 70),l..": "..a);line(a) end end
 for _,t in ipairs(W.talks) do
  said(t.open);assert(#t.first==2);line(t.first[1]);line(t.first[2])
  for _,st in ipairs(t.steps) do for i=1,2 do said(st.say[i]);assert(#st.back[i]==2);line(st.back[i][1]);line(st.back[i][2]) end end
 end
 for _,v in pairs(W.bye) do said(v.say[1][1],99);said(v.say[1][2],99);line(v.prompt) end
 local function walk(v) if type(v)=="string" then line(v) elseif type(v)=="table" then for k,x in pairs(v) do if k~="after" and k~="before" and k~="mood" then walk(x) end end end end
 walk(W.edge);walk(W.caught);walk(W.follow);walk(W.summon);walk(W.angry);walk(W.cars);walk(W.stone.any);walk(W.stone.whole);walk(W.stone.last)
 for _,k in ipairs({"secret","banter"}) do for _,r in ipairs(W[k]) do for i=3,#r do assert(r[i][1]==1 or r[i][1]==2);line(r[i][2]) end end end
 for _,r in ipairs(W.secret) do assert(#r>=14,"a long one: "..#r);for i=3,#r do assert(not r[i][2]:lower():find("%f[%a]cop") and not r[i][2]:lower():find("police"),"never said outright") end end
 assert(n>400,n)
 -- The same shape as her own list.
 for k,v in pairs(Theft.words) do
  assert(W.cars[k],k)
  if type(v)=="table" and (k=="pick" or k=="jim") then for x,y in pairs(v) do assert(#W.cars[k][x]==#y and #W.cars[k][x][2]==#y[2],k.."."..x) end
  elseif type(v)=="table" then assert(#W.cars[k]==2 and #W.cars[k][1]==2) end
 end
 for k in pairs(Tasks.kinds) do assert(#W.angry[k]==2 and #W.angry[k][1]==2,k) end
end
-- ---------------------------------------------------------------- a pretend city
local function world(o)
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,control=true,confirmed=true,travel=true,tss01="complete",tss02="complete",vk02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr01="complete",wr05="complete",wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true,tss02=true,vk02=true,wr01=true,wr04=true,wr05=true},hour=21,
  access=true,car=true,seat=true,actorSlot=true,modelSlot=true,unique=true,path=true,partySpace=true,vehicle=9,absent={},guests={},finished={},open={},churchSafe=true,shopOpen=true,rollerzShop=true,
  tasks={room=3,turf={{nav="a",label="the Barrio",at={400,0,0},owner=0},{nav="b",label="Downtown",at={500,0,0},owner=2}},rivals={0,1,2}},walls={all=9,vk=4,lc=4,wr=4},counts={tags=0},theft={}}
 for _,n in ipairs(P.names) do w.known[n]=true;w.absent[n]=true end
 for k,v in pairs(o or {}) do w[k]=v end
 for _,id in ipairs({"wr06","wr07","wr08"}) do if w[id]=="complete" then w.past[id]=true end end
 return w
end
local seed=3
local function random() seed=(seed*1103515245+12345)%2147483648;return seed/2147483648 end
local lines
local function session(points,w,storySeed)
 lines={}
 local s=Core.new("t","save",{storySeed=storySeed or 7,random=random,reserve=function() end,release=function() end,pay=function() end,say=function(who,text) lines[#lines+1]={who,text} end,locked=function() return true end,tool=function() end})
 s.data.seen.welcome,s.data.seen.invite=1,1
 s.data.clock=10000
 s.data.trust=points;s.data.contacts={Gat=points,Aisha=points,Julius=points,Dex=points,Troy=points}
 s:sync(w);s.words=Words.new(random);s.words:now(s,w);L.w=w
 return s
end
local dead={wr06="complete",wr07="complete",wr08="complete"}
local function has(list,text) for _,v in ipairs(list) do if type(v)=="table" and has and (function() for _,x in ipairs(v) do if x==text then return true end end end)() or v==text then return true end end return false end
-- ---------------------------------------------------------------- on edge
for _,points in ipairs({0,40,80}) do
 local w=world();local s=session(points,w);local lv=s:level("Lin")
 assert(L.edge(w) and has({W.edge.hi[lv]},(s.words:greet("Lin",{hour=12}))))
 assert(has({W.edge.bye[lv]},s.words:bye("Lin")) and has({W.edge.again[lv]},(s.words:again("Lin"))))
 local a={};for _=1,3 do a[s.words:greet("Lin",{hour=12})]=true end;local n=0;for _ in pairs(a) do n=n+1 end;assert(n==3,"three different ones "..n)
 assert(not has({W.edge.hi[lv]},(s.words:greet("Gat",{hour=12}))))
 local heard={};for _=1,20 do local t=s.words:alone("Lin");if not t then break end;assert(not heard[t] and has(W.edge.alone,t));heard[t]=true end
 local before=world({wr05="unstarted",past={tss01=true,wr01=true}});assert(not L.edge(before) and not L.line(s,before,"Lin","hi"))
 for _,name in ipairs(P.names) do
  local rows=L.rows(s,w,name);assert(#rows==1 and not rows[1].only,name)
  local t=L.talk["edge."..name]
  assert(rows[1][1]==t.open[s:level(name)])
  assert(has(t.first,rows[1][2]()))
  for i=1,#t.steps do L.rows(s,w,name=="Gat" and "Dex" or "Gat");local r=L.rows(s,w,name);assert(#r==2 and r[1].only and r[2].only,name);assert(has(t.steps[i].back,r[1+i%2][2]())) end
  assert(#L.rows(s,w,name)==0,"once")
 end
end
-- ---------------------------------------------------------------- the secret
do
 local w=world();local s=session(60,w)
 local got,first={},0
 for i=1,40 do local r=s.words:banter("Lin","Troy");if r then if r.secret then got[r.lines[1][2]]=true end;s.words:said(r) end end
 local n=0;for _ in pairs(got) do n=n+1 end;assert(n==3,"all three get said: "..n)
 local r=world({wr05="unstarted",past={tss01=true,wr01=true}});s.words:now(s,r);for _=1,30 do local b=s.words:banter("Lin","Troy");if b then assert(not b.secret);s.words:said(b) end end
 -- Everybody he can send the player to, until all four have been asked.
 s=session(60,w)
 local who={}
 for _=1,4 do
  local text=s.words:caught();local name=s.data.late.sought
  assert(name and text:find(name,1,true) and not text:find("%%") and not who[name]);who[name]=true
  for _,n in ipairs(L.names) do local rows=L.rows(s,w,n);local mine=false;for _,x in ipairs(rows) do if x[1]==L.talk["sought."..n].open[s:level(n)] then mine=true end end
   if n~=name then assert(not mine,n) end end
  L.rows(s,w,name)[1][2]();L.rows(s,w,name)[1][2]();L.rows(s,w,name)[2][2]()
  assert(not s.data.late.sought and s.data.late.asked)
 end
 local rows=L.rows(s,w,"Troy");assert(rows[1][1]==L.talk["sought.Troy"].open[s:level("Troy")]);rows[1][2]();L.rows(s,w,"Troy")[1][2]()
 assert(not s.data.late.asked and L.rows(s,w,"Troy")[1][1]==L.talk["edge.Troy"].open[s:level("Troy")])
 assert(s.words:caught() and not s.data.late.sought,"he still says it, nobody is asked twice")
 -- Nobody there to be sent to: the usual words.
 local alone=world();for _,n in ipairs(L.names) do alone.known[n]=false end;assert(not L.caught(s,alone))
end
-- ---------------------------------------------------------------- busy after her last night
do
 local Call,Lin,Favors=require("inner_call"),require("inner_lin"),require("inner_favors")
 local w=world();local s=session(80,w);assert(s:callable(w,"Lin"),table.concat({s.phase,tostring(s.result),tostring(P.allowed(s,w,"Lin")),s:level("Lin"),tostring(s:called("Lin")),tostring(L.off(s,"Lin"))}," "))
 s.data.linLast={at=1,level=3}
 local busy=L.responses.call
 local collected={}
 for _,kind in ipairs({"call","work","ride"}) do
  for i=1,7 do local text=L.busy(s,kind);assert(not collected[text]);collected[text]=true end
 end
 local c=Call.start(s,w,"Lin");assert(c.over and has(busy,c.text),c.text)
 assert(not s:callable(w,"Lin") and s:callable(w,"Gat"))
 assert(not Lin.available(s,w) and not Favors.available(s,w,"Lin") and #Tasks.rows(s,w,"Lin")==0 and not Tags.available(s,w,"Lin"))
 s.data.awards.dome=true;s.data.theftNext=0;assert(not Theft.news(s,w))
 assert(P.present(s,w,"Lin"),"still at the church")
end
-- ---------------------------------------------------------------- after her
do
 local w=world({wr06="complete",wr07="active"});local s=session(60,w)
 assert(L.dead(s,w) and not P.allowed(s,w,"Lin") and not L.edge(w) and not L.angry(w))
 local function run(world_,seconds,e) for _=1,seconds do s.data.clock=s.data.clock+1;L.w=world_;L.tick(s,world_,1,true,e) end end
 run(w,200);assert(not L.window(s),"not before Sharp is dead")
 w=world({wr06="complete",wr07="complete"});assert(L.angry(w));L.tick(s,w,1,false)
 run(w,20);assert(not L.window(s));run(w,30)
 assert(not L.window(s),"no automatic goodbye")
 local ph=require("inner_phone").new()
 ph.owner,ph.api=s,{w=w,calling={}}
 ph:inbox();assert(ph.view.rows[1].label=="Text Lin")
 ph.view.rows[1].run();assert(#ph.view.rows==3);local chosen=ph.view.rows[2].label;ph.view.rows[2].run()
assert(s.data.late.first==2 and not L.window(s));local h=s.data.history[#s.data.history];assert(h.who=="Playa" and h.contact=="Lin" and h.text==chosen)
 run(w,400);assert(not L.window(s))
 local angry;for _,m in ipairs(s.data.mail or {}) do if m.id=="late.angry" then angry=m end end;assert(angry and angry.who=="Gat" and has(W.angry.text,angry.text));s.data.mail=nil
 -- One gang only, and he says it like that.
 for _=1,12 do
  s.taskAsk,s.data.taskNext=nil,nil
  local r=Tasks.rows(s,w,"Gat");assert(#r==1);local text=r[1][2]();assert(s.taskAsk.foe==2 and s.taskAsk.task.angry and not text:find("%%"),text)
 end
 s.taskAsk=nil
 w.walls={all=9,vk=4,lc=5,wr=0};local any=false
 for i=1,60 do s.data.clock=s.data.clock+1800;any=any or Tags.available(s,w,"Gat") end;assert(not any,"no Rollerz walls left")
 w.walls.wr=3;for i=1,60 do s.data.clock=s.data.clock+1800;any=any or Tags.available(s,w,"Gat") end;assert(any and has(W.angry.tags,Tags.topic(s,"Gat")[3]))
 -- The nephew is dead.
 w=world(dead);assert(not L.angry(w) and not L.mourning(s,w))
 s.data.mail=nil;L.tick(s,w,1,false);run(w,50);assert(not L.window(s) and not L.goodbye(s,w),"one last message only")
 run(w,90);local m=s.data.mail and s.data.mail[1];assert(m and m.id=="late.summon" and L.host(s,w)=="Gat");s.data.mail=nil
 -- He waits where she used to stand, whatever hour it is.
 local Church=require("inner_church")
 for slot=0,40 do local list=Church.roster(s,w,slot*90,{},{must=L.host(s,w),stone="wait"});local at;for _,r in ipairs(list) do if r.name=="Gat" then at=r.at end end;assert(at=="linstone",slot) end
 assert(not Theft.news(s,w),"not before that talk")
 assert(#L.rows(s,w,"Gat")==1);L.rows(s,w,"Gat")[1][2]();for _=1,3 do L.rows(s,w,"Gat")[1][2]() end
 assert(L.mourning(s,w) and not L.host(s,w) and L.heir(s,w))
 local visits,other,gat=0,0,0
 for slot=0,200 do
  local atStone=0
  for _,r in ipairs(Church.roster(s,w,slot*90,{},{stone="visit"})) do
   if r.at=="linstone" then
    atStone=atStone+1
    assert(r.name~="Lin")
    if r.name=="Gat" then gat=gat+1 else other=other+1 end
   end
  end
  assert(atStone<=1,"the headstone has only one host position")
  visits=visits+atStone
 end
 assert(visits>5 and visits<200 and gat>0 and other>0,visits)
 -- Her stone.
 local at=L.stone
 run(w,3,{at={at[1]+20,at[2],at[3]},foot=true});assert(not L.window(s))
 run(w,3,{at=at,foot=true,crowd=true});assert(not L.window(s),"somebody is there");run(w,3,{at=at,foot=false});assert(not L.window(s))
 run(w,1,{at=at,foot=true});q,rows=L.window(s);assert(q and #rows==4)
 rows[1].run();assert(s.lateAct and #lines==0 and not L.window(s));run(w,5,{at=at,foot=true});assert(not L.window(s));run(w,6,{at=at,foot=true})
 for _=1,3 do q,rows=L.window(s);assert(q);rows[4].run();run(w,14,{at=at,foot=true}) end
 assert(#lines==3 and has(W.stone.last,lines[3][2]) and not L.window(s),"enough for one visit");run(w,60,{at=at,foot=true});assert(not L.window(s))
 run(w,1,{at={0,0,0},foot=true});run(w,1,{at=at,foot=true});assert(L.window(s))
 -- What happened since is told once, and only that.
 s.data.late.known,s.data.late.told={vk05=true},{};w.past.vk05,w.past.vk09=true,true
 local a=L.respects(s,w,4);assert(has({W.stone.news[1][1]},a) or a:find("King"),a);assert(has(W.stone.any,L.respects(s,w,4)))
 w.past.lc10=true;w.past.wr09=true;L.respects(s,w,4);a=L.respects(s,w,4);assert(a:find("city") or a:find("Stilwater"),a);assert(has(W.stone.whole,L.respects(s,w,4)))
 -- Her list is his now, from the first word to the money.
 s.data.theftNext=0;s.lateAsk=nil
 local who,_,text=Theft.news(s,w)
 local j=s.data.theftJob;assert(j and j.who=="Gat" and Theft.host(s)=="Gat")
 local last=s.data.history[#s.data.history];assert(last.who=="Gat" and has(W.cars.pick.call,last.text),last.text)
 w.guests.Gat=1;assert(Theft.available(s,w) and require("inner_favors").available(s,w,"Gat"))
 local topic=require("inner_favors").topic(s,"Gat");assert(topic and not topic[3]:find("%%"),topic[3])
 require("inner_favors").answered(s,w,"Gat",1);assert(j.stage=="go" and Theft.status(s,w))
 local before=P.pointsFor(s,"Gat")
 w.theft={here=true,inside=true};Theft.step(s,w,1);w.theft={here=true,shop=true};Theft.step(s,w,1)
 assert(not s.data.theftJob and s.data.jobDone["Gat.pick"]==1 and not s.data.jobDone["Lin.pick"] and P.pointsFor(s,"Gat")>before)
 local done;for _,x in ipairs(s.data.mail or {}) do if x.who=="Gat" and has(W.cars.pick.done,x.text) then done=true end end;assert(done)
end
-- Nothing was sent after Sharp: one text for all of it. And nobody who is not in this far hears about any of it.
do
 local w=world(dead);local s=session(60,w)
 for _=1,60 do s.data.clock=s.data.clock+1;L.tick(s,w,1,true,{}) end
 assert(not L.window(s))
 local ph=require("inner_phone").new()
 ph.owner,ph.api=s,{w=w,calling={}}
 ph:callUp("Lin",function() end);assert(ph.view.ringing);ph.view.pick()
 assert(ph.view.body=="No answer.");ph.view.ok();ph.view.rows[1].run()
 assert(s.data.late.last==1 and not L.goodbye(s,w))
 local fresh=world();local t=session(60,fresh);for _=1,100 do L.tick(t,fresh,1,true,{at=L.stone,foot=true}) end;assert(not L.window(t))
end
-- Her number: nobody there.
do
 local w=world(dead);local s=session(60,w)
 local page=require("inner_contacts").page(s,w,function() return true end)
 local found;for _,r in ipairs(page.rows) do if r.label=="Lin" then found=r end end;assert(found and found.gone and found.run():find("not in service"))
 w=world();s=session(60,w);page=require("inner_contacts").page(s,w,function() return true end);for _,r in ipairs(page.rows) do assert(not r.gone) end
end
print("late: ok")

do
 local O=require("inner_outing")
 for _,v in ipairs({{0,"Right now?"},{8,"This morning?"},{13,"This afternoon?"},{18,"This evening?"},{22,"Tonight?"}}) do
  assert(O.timed({kind="last"},{hour=v[1]},"Tonight?")==v[2])
 end
 for _,joined in ipairs({true,false}) do
  local w=world({wr06="active"})
  local s=session(0,w)
  local f={crew={list={},absent=function() return true end}}
  local B=require("inner_backup")
  assert(not B.can(f,s,w,"Gat","wr06"))
  s.data.linLast={gat=joined}
  assert(B.can(f,s,w,"Gat","wr06"))
  assert(not B.can(f,s,w,"Gat","wr05"))
  w.wr06,w.wr07="complete","active"
  local n=#s.data.history
  assert(L.shore(s,w) and L.shore(s,w) and #s.data.history==n+1)
  assert(s.data.late.shore==(joined and "garage" or "meet"))
  local ph=require("inner_phone").new()
  ph.owner,ph.api=s,{w=w}
  ph:inbox();assert(ph.view.rows[1].label=="Reply to Gat")
  ph.view.rows[1].run();local reply=ph.view.rows[1].run;reply();reply()
  assert(#s.data.history==n+3 and s.data.late.replied)
  assert(not L.search(s,w,10) and L.search(s,w,16) and not L.search(s,w,30))
 end
end

do
 local w=world({wr06="complete",wr07="complete"})
 local s=session(100,w)
 w.past.vk05=true
 L.know(s,w,true)
 w.past.vk09=true
 L.know(s,w,true)
 assert(s.data.late.known.vk05 and not s.data.late.known.vk09)
 assert(L.respects(s,w,4)==W.stone.news[1][1][s:level("Lin")])
 local old=session(100,w)
 L.know(old,w,false)
 assert(has(W.stone.any,L.respects(old,w,4)))
end

do
 local probe=dofile("SRTweakMenu/inner_probe.lua")
 local bridge=require("inner_bridge").new({},function() end)
 bridge.live.s={}
 local m={[0x824CB790]=0x7D8802A6,[0x824CB7B4]=0x4802429D,[0x824E2694]=0x3BBDA494,[0x824E2798]=0x396BB790,
 [0x82B3106C]=0x82B313A8,[0x82B31084]=1,[112]=200,[108]=216,[200]=4,[204]=300}
 local hooks={}
 local function str(a,s) for i=1,#s do m[a+i-1]=s:byte(i) end;m[a+#s]=0 end
 local function read(a) return m[a] or 0 end
 str(0x82B313AC,"wr06")
 probe.install({hook=function(a,f) hooks[a]=f;return true end,pointer_ok=function() return true end},
 {read_u32=read,read_u8=read,log=function() end},bridge,true)
 local calls=0
 local ctx={r=function() return 100 end,call_original=function() calls=calls+1 end}
 for _,v in ipairs({"wr06_scene01","wr06_ambush","wr07_scene01","wr06_scene02"}) do
  str(316,v);hooks[0x824CB790](ctx)
  assert((bridge.lights==true)==(v=="wr06_scene02"))
 end
 assert(calls==4)
end

do
 local at=L.stone
 assert(math.abs(at[1]+730.02)<.1 and math.abs(at[3]-113.52)<.1)
 local w=world(dead)
 local s=session(60,w)
 L.tick(s,w,1,true,{at={-734.6,-3.86,103.2},foot=true})
 assert(not L.window(s),"Rollerz start must be clear")
 L.tick(s,w,1,true,{at={-730,-3.85,111},foot=true})
 assert(L.window(s),"memorial path")
end
