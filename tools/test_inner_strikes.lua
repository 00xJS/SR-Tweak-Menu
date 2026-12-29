-- Trust: who gets close first on a fresh game, and how much it takes before a level is lost.
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P=require("inner_circle"),require("inner_progress")
local T=require("inner_trust")
local function new(points)
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",vk02="unstarted",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr01="complete",wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={},control=true,counts={},absent={},guests={}}
 for _,n in ipairs(P.names) do w.known[n]=true;w.absent[n]=true end
 local s=Core.new("t","save",{storySeed=31,random=function() return 0 end})
 s.words=require("inner_words").new()
 s.data.seen.welcome,s.data.seen.invite=1,1
 s.data.contacts={}
 for _,n in ipairs(P.names) do P.set(s,n,points or 0) end
 return s,w
end
-- A mission he sent the player on and one good ride: Julius is the first. Lin is next, with the truck and one ride.
do
 local s=new()
 for _,n in ipairs(P.names) do P.award(s,n,"a"..n,n=="Lin" and P.points.wr01 or require("inner_moments").points);P.award(s,n,"b"..n,10) end
 assert(s:level("Julius")==2 and s:level("Lin")==2)
 for _,n in ipairs({"Gat","Dex","Troy","Aisha"}) do assert(s:level(n)==1 and P.pointsFor(s,n)==20,n) end
 assert(P.pointsFor(s,"Julius")>=P.pointsFor(s,"Lin"))
 -- After that he is as hard to win over as anybody. She never has that much time.
 local a,b=P.pointsFor(s,"Julius"),P.pointsFor(s,"Lin")
 P.award(s,"Julius","c",10);P.award(s,"Lin","c2",10)
 assert(P.pointsFor(s,"Julius")==a+10 and P.pointsFor(s,"Lin")>b+10)
end
-- One thing is never a level, not even the worst.
do
 for _,n in ipairs(P.names) do for _,kind in ipairs({"mild","bad","severe"}) do
  local s=new(31);T.lose(s,n,kind);assert(s:level(n)==2 and P.pointsFor(s,n)==30 and T.weight(s,n)==T.kinds[kind][1],n..kind)
  s=new(60);T.lose(s,n,kind);assert(P.pointsFor(s,n)==60-T.kinds[kind][2])
 end end
end
-- A question that wants a snap answer has one answer nobody says to a friend. Then they do not want to talk for a while.
do
 local clean=function(x) return tostring(x) end
 for _,n in ipairs(P.names) do
  local file=require("inner_words_"..n:lower())
  local row for _,r in ipairs(file.asks) do if r.sore then assert(not row and r.quick and r.sore~=r.best,n);row=r end end
  assert(row,n.." has nothing that can go wrong")
  local W=require("inner_words")
  for _,c in ipairs({"in person","sms","in the car"}) do
   for pick=1,4 do
    local s,w=new(40);s.words:now(s,w)
    w.vk02="complete"
    local had=P.pointsFor(s,n)
    local text=s.words:settle(s,w,n,row.key,s:level(n),pick,c)
    assert(text,n..c..pick)
    if pick==row.sore then
     assert(T.mad(s,n) and P.pointsFor(s,n)<had and s:level(n)==2,n.." walks away from it")
     local angry=false
     for _,l in ipairs(require("inner_road_"..n:lower()).talk.angry) do for _,x in ipairs(l) do angry=angry or x==text end end
     assert(angry==(c=="in person"),n.." "..c..": "..clean(text))
    else assert(not T.mad(s,n) and P.pointsFor(s,n)>=had,n..pick) end
   end
  end
  -- Nobody answered in time: that is silence and no insult.
  local s,w=new(40);w.vk02="complete";s.words:now(s,w)
  s.words:settle(s,w,n,row.key,2,4,"in the car",true);assert(not T.mad(s,n))
 end
end
-- It adds up: first they say something, then the level is gone, and that starts over.
do
 local s,w=new(80)
 local n=0
 while s:level("Dex")==3 do n=n+1;T.lose(s,"Dex","mild");assert(n<50) end
 assert(n==T.limit,"many small things")
 assert(s:level("Dex")==2 and P.pointsFor(s,"Dex")<75 and P.pointsFor(s,"Dex")>=60 and T.weight(s,"Dex")==0)
 local ids={};for _,m in ipairs(s.data.mail) do ids[#ids+1]=m.id;assert(m.who=="Dex") end
 assert(table.concat(ids," ")=="trust.warn trust.drop",table.concat(ids," "))
 s=new(40);T.lose(s,"Gat","severe");assert(s:level("Gat")==2);T.lose(s,"Gat","severe");assert(s:level("Gat")==1)
 -- The first level cannot be lost. Whoever was let in all the way is not that close any more.
 s=new(5);for _=1,20 do T.lose(s,"Troy","severe") end;assert(s:level("Troy")==1 and P.pointsFor(s,"Troy")==0)
 s=new(120);s.data.finales={Troy=true};s.data.finale=true;assert(s:level("Troy")==4 and s:level("Lin")==4)
 T.lose(s,"Troy","severe");T.lose(s,"Troy","severe");assert(s:level("Troy")==3 and s:level("Lin")==4)
 T.lose(s,"Lin","severe");T.lose(s,"Lin","severe");assert(s:level("Lin")==3)
end
-- Time heals.
do
 local s=new(40);T.lose(s,"Gat","severe");assert(T.weight(s,"Gat")==4)
 s.data.clock=T.heal*2+1;assert(T.weight(s,"Gat")==2)
 T.lose(s,"Gat","mild");assert(T.weight(s,"Gat")==3)
 s.data.clock=T.heal*20;assert(T.weight(s,"Gat")==0)
end
-- Too mad to talk. Asking about it helps, once.
do
 local s,w=new(40);T.lose(s,"Gat","mild");assert(not T.mad(s,"Gat"))
 T.lose(s,"Gat","severe");assert(T.mad(s,"Gat") and not T.mad(s,"Dex"))
 assert(not s:callable(w,"Gat"))
 local left=T.mad(s,"Gat")
 local text=T.ask(s,w,"Gat");assert(text and T.mad(s,"Gat")<left);local half=T.mad(s,"Gat")
 assert(T.ask(s,w,"Gat") and T.mad(s,"Gat")==half)
 -- Walked up to, they say it by themselves. The player says nothing, and it counts as asking.
 local quiet=new(40);T.lose(quiet,"Gat","severe");left=T.mad(quiet,"Gat")
 local rows=#quiet.data.history
 text=T.brush(quiet,w,"Gat");assert(text and #quiet.data.history==rows+1 and quiet.data.history[rows+1].who=="Gat" and T.mad(quiet,"Gat")<left)
 left=T.mad(s,"Gat")
 s.data.clock=(s.data.clock or 0)+left;assert(not T.mad(s,"Gat"))
 -- What the player gets to say to them is that and nothing else, face to face and by phone.
 s=new(40);s,w=s,w;T.lose(s,"Gat","severe")
 for _,visitor in ipairs({false,true}) do
  local page={name="Gat"}
  local rows=T.rows(s,w,"Gat")
  assert(#rows==1 and rows[1][1]==T.asking(s,"Gat"));if visitor then assert(rows[1][2]()) end
 end
end
-- A ride that went wrong never ends with more than before.
do
 local Ride=require("inner_rides")
 for _,n in ipairs(P.names) do
  local s,w=new(20)
  s.api.release=function() end;s.api.valid=function() return true end
  s:begin("dropoff");s.rider,s.owned,s.score,s.back=n,"x",0,true
  Ride.finish(s,w)
  assert(P.pointsFor(s,n)<20 and s.pending=="failure" and T.weight(s,n)==2,n.." "..P.pointsFor(s,n).." "..s.phase.." "..T.weight(s,n))
 end
end
-- Left standing somewhere: that counts against the player. A friend asks what happened, anybody else does not want to talk.
do
 local Ride=require("inner_rides")
 for _,n in ipairs(P.names) do for _,points in ipairs({40,80}) do
  local s,w=new(points)
  s:begin("driving");s.rider,s.owned,s.score=n,"x",50
  Ride.outcome(s,w,"abandoned")
  assert(P.pointsFor(s,n)<points and T.weight(s,n)==2,n.." "..P.pointsFor(s,n).." "..T.weight(s,n))
  assert((T.mad(s,n)~=nil)==(points<75),n.." "..points)
  assert(s.data.rideNext[n]-(s.data.clock or 0)>=Ride.sulk,"nobody comes along right after that")
  assert(#s.data.mail==1 and s.data.mail[1].id=="ride."..n..".abandoned",n.." says it once")
  -- Hurt or arrested is nobody's fault.
  for _,how in ipairs({"hospital","arrest"}) do
   s,w=new(points);s:begin("driving");s.rider,s.owned,s.score=n,"x",50
   Ride.outcome(s,w,how);assert(P.pointsFor(s,n)==points and T.weight(s,n)==0,n..how)
  end
 end end
end
-- What it cost on a favor and is given back goes to the right place for Lin, too.
do
 local J=require("inner_jobs")
 for _,n in ipairs({"Lin","Dex"}) do local s=new(50);J.dock(s,n);assert(P.pointsFor(s,n)==50-J.loss and s.data.jobLost[n]==J.loss) end
end
-- A week of waiting counts a lot and still takes no level by itself. Doing the work late helps.
do
 local D=require("inner_reminders")
 for _,n in ipairs(P.names) do
  local s,w=new(80);s:sync(w);P.set(s,n,80)
  assert(D.assign(s,w,"a",n,"stronghold") and D.assign(s,w,"b",n,"stronghold"))
  local f={open=true,actionable=true}
  for d=1,8 do D.day(s,w,s.id,d,{a=f,b=f}) end
  assert(s:level(n)==3 and P.pointsFor(s,n)==75 and T.weight(s,n)==5 and not T.mad(s,n),n.." "..T.weight(s,n))
  D.close(s,"a");assert(T.weight(s,n)==5);D.close(s,"b")
  assert(T.weight(s,n)==3 and P.pointsFor(s,n)==78,n.." "..P.pointsFor(s,n))
 end
 D.configure(0)
 local s,w=new(80);s:sync(w);P.set(s,"Gat",80);D.assign(s,w,"a","Gat","mission")
 for d=1,8 do D.day(s,w,s.id,d,{a={open=true,actionable=true}}) end
 assert(P.pointsFor(s,"Gat")==80 and T.weight(s,"Gat")==0,"switched off")
 D.configure(100)
end
-- A good ride makes up for something. Walking off in the middle and being put out of the car are small things.
do
 local Ride=require("inner_rides")
 local s,w=new(40)
 s.api.release=function() end;s.api.valid=function() return true end
 T.lose(s,"Dex","bad",{calm=true});T.lose(s,"Dex","mild")
 s:begin("dropoff");s.rider,s.owned,s.score,s.back="Dex","x",100,true
 Ride.finish(s,w);assert(s.phase=="idle" and T.weight(s,"Dex")==1)
 s:begin("driving");s.rider,s.owned,s.score="Dex","x",50
 Ride.quit(s,w,"Dex")[2]();assert(s.phase=="idle" and T.weight(s,"Dex")==2)
 -- Before they are in the car, or on the way home, nobody minds.
 s:begin("pickup");s.rider,s.owned="Dex","x";Ride.quit(s,w,"Dex")[2]();assert(T.weight(s,"Dex")==2)
 s:begin("dropoff");s.rider,s.owned,s.score,s.back="Dex","x",80,true;Ride.quit(s,w,"Dex")[2]();assert(T.weight(s,"Dex")==2)
 local W=s.words;W:now(s,w)
 assert(W:interrupt("Dex","walk") and T.weight(s,"Dex")==3)
 assert(W:interrupt("Dex","leave") and T.weight(s,"Dex")==4)
 assert(W:interrupt("Dex","hurt") and T.weight(s,"Dex")==4 and W:resume("Dex") and T.weight(s,"Dex")==4)
end
-- Mad, and the player walks up anyway.
do
 local s,w=new(40);local W=s.words;W:now(s,w)
 local function has(list,t) for _,x in ipairs(list) do if x==t then return true end end end
 assert(not has(T.words.Lin.still,W:greet("Lin",{})))
 T.lose(s,"Lin","severe");assert(has(T.words.Lin.still,W:greet("Lin",{})))
end
-- In a word, for the menu.
do
 local s=new(80);assert(T.standing(s,"Dex")=="Good")
 T.lose(s,"Dex","bad",{calm=true});assert(T.standing(s,"Dex")=="A little annoyed")
 T.lose(s,"Dex","bad",{calm=true});T.lose(s,"Dex","mild");assert(T.standing(s,"Dex")=="Losing patience")
 T.lose(s,"Gat","severe");assert(T.standing(s,"Gat")=="Not talking to you")
end
do
 local seen,n={},0
 local function check(v)
  if type(v)=="table" then for _,x in pairs(v) do check(x) end return end
  n=n+1;assert(#v<=100 and v:find("[%.%?!]$") and not v:find("[^\32-\126]") and not seen[v],v);seen[v]=true
 end
 check(T.words);assert(n==72,n)
end
print("ok  trust is won and lost in steps")
