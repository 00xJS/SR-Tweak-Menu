-- Three of them out together (2.6.182): house hunting with Gat and Aisha, Gat and Lin against a corner or out for an hour,
-- and Lin's last night before "Merry Christmas, Mr. Sharp".
package.path="SRTweakMenu/?.lua;"..package.path
local O,Words,Playa,T=require("inner_outing"),require("inner_outing_words"),require("inner_playa"),require("inner_tasks")
local Core,P=require("inner_circle"),require("inner_progress")
-- ---------------------------------------------------------------- the words
do
 local all={}
 for _,f in ipairs({"inner_task_words","inner_banter","inner_job_words","inner_wish_words","inner_call_words","inner_orders","inner_words_lin","inner_words_gat","inner_words_aisha","inner_road_gat","inner_road_lin","inner_road_aisha"}) do
  local h=io.open("SRTweakMenu/"..f..".lua","rb");if h then all[#all+1]=h:read("a");h:close() end
 end
 local others=table.concat(all)
 local seen,n={},0
 local function line(t)
  n=n+1
  assert(#t<16 or not seen[t] and not others:find('"'..t..'"',1,true),"twice: "..t);seen[t]=true
  assert(t:find("[%.%?!]$") and not t:find("[^\32-\126]") and not t:find("Boss"),t)
  local s=t:gsub("%%g","Los Carnales");assert(#s<=112,#s.." "..s)
 end
 local people={Gat=true,Aisha=true,Lin=true}
 local function walk(v,crew)
  if type(v)=="string" then return line(v) end
  if v.text then
   assert(crew[v.who]);line(v.text)
   for i=1,2 do for l=1,4 do
    local a=v.say[i][l];local _,c=a:gsub("%S+","");assert(c<=({3,6,14,99})[l] and #a<=70,l..": "..a);assert(a:find("[%.%?!]$"))
   end end
   walk(v.back[1],crew);walk(v.back[2],crew);walk({v.late},crew);return
  end
  if #v==2 and people[v[1]] then assert(crew[v[1]],v[1].." is not there: "..v[2]);return line(v[2]) end
  for k,x in pairs(v) do if k~="after" and k~="level" and k~="who" and k~="quick" and type(x)~="number" then walk(x,crew) end end
 end
 for kind,W in pairs(Words) do
  local crew={};for _,c in ipairs(O.kinds[kind]) do crew[c]=true end
  for k,v in pairs(W) do if not (k=="room" and kind~="houses" and kind~="roll") then walk(v,crew) end end
 end
 assert(n>380,"plenty to say: "..n)
 for _,key in ipairs({"out_ask","out_yes","out_no","out_off"}) do for l=1,4 do local t=Playa.say(key,l);local _,c=t:gsub("%S+","");assert(c<=({3,6,14,99})[l] and #t<=70,t) end end
end
-- ---------------------------------------------------------------- a pretend city
local function world()
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,control=true,confirmed=true,travel=true,tss01="complete",tss02="complete",vk02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr05="unstarted",wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true,tss02=true,vk02=true,wr01=true},hour=21,
  access=true,car=true,seat=true,actorSlot=true,modelSlot=true,unique=true,path=true,partySpace=true,vehicle=9,absent={},guests={},finished={},open={},here={-700,-4,80},
  tasks={room=3,turf={{nav="a",label="the Barrio",at={400,0,0},owner=0},{nav="b",label="Downtown",at={500,0,0},owner=2},{nav="c",label="Downtown",at={600,0,0},owner=1}},rivals={0,1,2}}}
 for _,n in ipairs(P.names) do w.known[n]=true;w.absent[n]=true end
 return w
end
local seed=3
local function random() seed=(seed*1103515245+12345)%2147483648;return seed/2147483648 end
local lines
local function session(points)
 lines={}
 local s=Core.new("t","save",{storySeed=7,random=random,reserve=function() end,release=function() end,pay=function() end,say=function(who,text) lines[#lines+1]={who,text} end})
 s.data.seen.welcome,s.data.seen.invite=1,1
 s.data.clock=10000
 s.data.trust=points;s.data.contacts={Gat=points,Aisha=points}
 local w=world();s:sync(w)
 return s,w
end
local function step(s,w,seconds) for _=1,seconds*2 do s.data.clock=s.data.clock+.5;T.step(s,w,.5) end end
local function take(s,w,name,kind)
 O.want=kind
 local rows=O.rows(s,w,name);assert(#rows==1,name.." "..kind.." "..#rows)
 local said=rows[1][2]();assert(s.outAsk and s.outAsk.task.kind==kind and not said:find("%%"),said)
 rows=O.rows(s,w,name);assert(#rows==2 and rows[1].only)
 rows[1][2]();O.want=nil
 assert(s.task and s.task.outing and T.busy(s));return s.task
end
local function spoke(who) for _,l in ipairs(lines) do if l[1]==who then return true end end end
-- House hunting, all three ways it can go.
local kinds,wheel={},false
for n=1,40 do
 local s,w=session(60)
 local t=take(s,w,n%2==0 and "Gat" or "Aisha","houses")
 kinds[t.twist or "none"]=(kinds[t.twist or "none"] or 0)+1
 assert(#t.stops>=2 and #t.stops<=3)
 for i=1,#t.stops do for j=i+1,#t.stops do assert(math.abs(t.stops[i].at[1]-t.stops[j].at[1])+math.abs(t.stops[i].at[3]-t.stops[j].at[3])>60) end end
 w.task={coming=2};step(s,w,3);assert(T.status(s,w).goal=="Wait for Gat and Aisha")
 w.task={short=true};step(s,w,3);assert(#lines>0 and T.status(s,w).goal:find("room for three"))
 w.task={all=true};step(s,w,60);assert(t.stage=="drive" and spoke("Gat") and spoke("Aisha") and T.status(s,w).goal=="Drive to the first house")
 for i=1,#t.stops do
  if t.press=="on" then
   w.task={all=true,van=40};step(s,w,4);assert(t.shown and T.status(s,w).goal=="Lose the news van")
   w.task={all=true,near=true,van=40};step(s,w,4);assert(t.stage=="drive","not with a camera behind them")
   w.task={all=true,vanGone=true};step(s,w,14)
  end
  for _=1,60 do if t.stage~="drive" then break end;w.task={all=true,near=true};step(s,w,1) end
  assert(t.stage=="visit" and T.status(s,w).goal:find("Look at the house"))
  w.task={walking=true};step(s,w,8);w.task={back=true};step(s,w,.5);w.task={all=true}
  if t.wheel then wheel=true end
 end
 if t.twist=="ambush" then
  assert(t.stage=="ambush" and t.foe==1);w.task={left=6};step(s,w,4);assert(T.status(s,w).count=="6 left")
  if n%3==0 then w.task={left=6,far=true};step(s,w,5) else w.task={left=0};step(s,w,2) end
 end
 assert(t.stage=="home");w.task={all=true};step(s,w,40);assert(s.task==t and T.status(s,w).key=="church")
 w.task={all=true,home=true};for _=1,60 do if not s.task then break end;step(s,w,1) end
 assert(not s.task and #O.rows(s,w,"Gat")==0,"not again right away")
end
assert(kinds.press and kinds.ambush and kinds.none and wheel)
-- Before she plays dead there is nothing to look for, and with one of them away neither.
do local s,w=session(60);w.vk02,w.past.vk02="unstarted",nil;O.want="houses";assert(#O.rows(s,w,"Gat")==0);w=world();w.absent.Aisha=false;assert(#O.rows(s,w,"Gat")==0);O.want=nil end
-- Every ride with something else in it: over six of them no talk comes twice before the others have been heard.
do
 local s,w=session(60);local heard,twice={},0
 for _=1,3 do
  s.data.outNext=nil;local t=take(s,w,"Gat","hang");w.task={all=true};lines={};step(s,w,45)
  for _,l in ipairs(lines) do if heard[l[2]] then twice=twice+1 end;heard[l[2]]=true end;s.task=nil
 end
 assert(twice==0,twice)
end
-- Gat and Lin: a corner of Los Carnales or the Vice Kings, never the Rollerz.
for n=1,12 do
 local s,w=session(60)
 local t=take(s,w,n%2==0 and "Gat" or "Lin","roll");assert(t.foe==0 or t.foe==1)
 w.task={all=true};step(s,w,20);w.task={all=true,near=true,left=5};step(s,w,1);assert(t.stage=="fight")
 w.task={left=0};step(s,w,3);assert(t.stage=="home");w.task={all=true,home=true};for _=1,60 do step(s,w,1) end;assert(not s.task)
end
do local s,w=session(60);w.tasks.rivals={2};O.want="roll";assert(#O.rows(s,w,"Lin")==0);O.want=nil end
-- An answer, and none: something comes back for both, and the clock runs only where it is urgent.
do
 local s,w=session(60);local t=take(s,w,"Gat","houses");w.task={all=true};local n=0
 for _=1,1200 do
  step(s,w,.5);local q,rows,left=O.window(s)
  if q and not q.seen then q.seen=true;n=n+1;assert(#rows==3 and rows[3].label=="Stay Quiet" and (left~=nil)==(q.most~=nil))
   if n%2==0 then local i=1+n//2%2;rows[i].run();assert(not t.q and t.lines) end end
 end
 assert(n>=3 and #t.answers>=2,n)
end
-- Somebody goes down, or the player does: off, and it is not held against the player for long.
for _,at in ipairs(O.houses) do
 local d=math.sqrt((at[1]-at.door[1])^2+(at[3]-at.door[3])^2)
 assert(d>8 and d<21 and math.abs(at[2]-at.door[2])<2)
end
for _,who in ipairs({"Gat","Aisha"}) do
 local s,w=session(60);local t=take(s,w,who,"houses");t.busted=true
 w.task={lost=true,gap=400};step(s,w,2);assert(s.task and #(s.data.mail or {})==0)
 t.released=true;step(s,w,1);assert(not s.task and #s.data.mail==1 and s.data.mail[1].id=="out.houses.busted")
end
for _,c in ipairs({{down=true},{lost=true}}) do local s,w=session(60);take(s,w,"Aisha","houses");w.task=c;step(s,w,1);assert(not s.task and #s.data.mail==1) end
do local s,w=session(60);take(s,w,"Aisha","houses");local r=T.off(s,w,"Gat");assert(#r==1 and #T.off(s,w,"Lin")==0);r[1][2]();assert(not s.task) end
-- ---------------------------------------------------------------- Lin's last night
local function late(points) local s,w=session(points);w.wr05,w.past.wr05="complete",true;return s,w end
do local s,w=session(60);O.want="last";assert(#O.rows(s,w,"Lin")==0,"not before it is time");O.want=nil end
local places={}
for n=1,60 do
 local points=({5,40,80,80})[1+n%4]
 local s,w=late(points)
 if n%4==3 then local L=s.level;s.level=function(self,name) return name=="Lin" and 4 or L(self,name) end end
 local lv=s:level("Lin")
 local t=take(s,w,"Lin","last");places[t.stops[1].kind]=true
 w.task={all=true};step(s,w,60);w.task={all=true,near=true}
 for _=1,60 do if t.stage~="drive" then break end;step(s,w,1) end
 if t.stops[1].walk then
  assert(t.stage=="spot");w.task={};step(s,w,3);assert(T.status(s,w).goal:find("walk with"))
  w.task={here=true};step(s,w,200);assert(t.stage=="rise","drunk up");w.task={all=true};step(s,w,1)
 else assert(t.stage=="visit");w.task={back=true};step(s,w,.5) end
 assert(t.stage=="home" or t.stage=="call",t.stage);w.task={all=true};step(s,w,45);assert(t.stage=="drop","she has to go: "..t.stage)
 if lv==4 then
  assert(not t.leave and T.status(s,w).goal=="Take Lin to Rim Jobs");step(s,w,20);w.task={all=true,near=true};step(s,w,40);assert(t.leave)
 end
 assert(t.leave and T.status(s,w).goal=="Pull over and let Lin out");w.task={dropped=true};step(s,w,1)
 assert(t.stage=="home" and O.busy(s) and s.data.linLast.level==lv and T.status(s,w).goal=="Get back in the car with Gat")
 lines={};w.task={all=true};step(s,w,60)
 for _,l in ipairs(lines) do assert(l[1]=="Gat","she is gone: "..l[2]) end
 w.task={all=true,home=true};for _=1,60 do if not s.task then break end;step(s,w,1) end
 assert(not s.task);s.data.outNext=nil
 for _,who in ipairs({"Lin","Gat"}) do for _,k in ipairs(O.can(s,w,who)) do assert(k=="houses",who.." "..k) end end
end
for _,k in ipairs({"food","club","show","gun","park"}) do assert(places[k],k) end
-- Her quiet place is the lot with the hole in the wall by the Ultor Dome: a spot to stand on, and the water to look at.
do
 local s,w=late(60);local v
 for _,x in ipairs(O.spots(s,w,"last")) do if x.walk then v=x end end
 assert(v and v.what:find("water") and v.stand and v.look);assert(math.abs(v.at[1]-1113)<8 and math.abs(v.at[3]+820)<10 and v.stand[3]<v.at[3] and v.look[3]<v.stand[3])
end
-- ---------------------------------------------------------------- leaving them behind
-- Out of earshot nobody talks, and there is one thing to do. Close again, it goes on where it was.
do
 local s,w=session(60);local t=take(s,w,"Lin","hang");w.task={all=true,gap=1};step(s,w,12);assert(t.stage=="drive" and #lines>0)
 lines={};w.task={gap=40};step(s,w,60);assert(s.task==t and #lines==0,"nobody talks from there")
 assert(T.status(s,w).goal=="Get back to Gat and Lin" and not O.window(s))
 w.task={all=true,gap=1};step(s,w,60);assert(#lines>0 and T.status(s,w).goal:find("^Drive to"))
end
-- Gone for good: it is over, and they text about just that. One text, in every part of the evening.
for _,kind in ipairs({"houses","roll","hang","last"}) do for _,stage in ipairs({"drive","visit","spot","rise","home","drop"}) do for _,gap in ipairs({80,900}) do
 local s,w;if kind=="last" then s,w=late(60) else s,w=session(60) end
 local name=O.kinds[kind][1];local t=take(s,w,name,kind);w.task={all=true,gap=1};step(s,w,10)
 t.stage,t.time,t.q,t.lines=stage,0,nil,nil;lines={}
 w.task={gap=gap};step(s,w,gap>500 and 4 or 8);assert((s.task==nil)==(gap>500),kind.." "..stage.." "..gap)
 step(s,w,4);assert(not s.task and #lines==0 and #s.data.mail==1,kind.." "..stage);local said=false
 for _,x in ipairs(Words[kind].apart[name]) do said=said or s.data.mail[1].text==x end
 assert(said,"about being left: "..tostring(s.data.mail[1].text))
end end end
-- The game sent them home because of it: the same text. Sent home by the player next to them: the other one.
for _,gap in ipairs({2,200}) do
 local s,w=session(60);local t=take(s,w,"Lin","hang");w.task={all=true};step(s,w,10);w.task={lost=true,gap=gap};step(s,w,.5);assert(not s.task and #s.data.mail==1)
 local said=false;for _,x in ipairs(Words.hang[gap>40 and "apart" or "fail"].Lin) do said=said or s.data.mail[1].text==x end;assert(said)
end
do
 local s,w=session(85)
 for i=1,3 do
  s.data.outNext=nil
  local t=take(s,w,"Aisha","lessons")
  w.task={all=true};w.control=true;w.speed=26;step(s,w,12)
  w.speed=0;w.task.near=true;step(s,w,1);assert(t.stage=="home",t.stage)
  w.task.home=true;step(s,w,40);assert(not s.task and s.data.outDone.lessons==i)
 end
end
do
 local s,w=late(60)
 local ask={name="Gat",task={kind="houses"},at=s.data.clock or 0}
 s.outAsk=ask
 assert(#O.phone(s,w,"Lin")==0 and s.outAsk==ask)
 s.outAsk=nil
 local rows=O.phone(s,w,"Lin");assert(#rows==1);rows[1][2]()
 rows=O.phone(s,w,"Lin");assert(#rows==2)
 w.wr06="active";assert(rows[1][2]()=="Expired choice" and not s.task)
end
do
 local clear=require("inner_outing_field").clearRear
 assert(clear({},0,0))
 assert(not clear({{x=4,z=0,vx=0,vz=0}},0,0))
 assert(not clear({{x=0,z=-30,vx=0,vz=18}},0,0))
 assert(clear({{x=0,z=-30,vx=0,vz=-18}},0,0))
end
do
 local s,w=session(85)
 s.task={name="Gat",with=true}
 w.company="Gat"
 local page=require("inner_contacts").page(s,w,function() return true end,"Lin",true)
 assert(page.rows[1].label=="[Let Gat talk]")
 local text=page.rows[1].run()
 assert(text and page.answerBy=="Gat" and page.close_after and s.task.greeting)
end
print("ok  three in a car: houses, corners, an hour off, and Lin's last night")
