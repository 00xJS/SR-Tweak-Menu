-- 2.6.199: riders the game unloads, turning right round, Troy's own walk, Aisha changing, rescues with other people in
-- them and an ending for each way out, Johnny's hunt, and somebody along on a theft.
package.path="SRTweakMenu/?.lua;"..package.path
local mem,fl,pos={},{},{}
wml={read_u32=function(a) return mem[a] or 0 end,write_u32=function(a,v) mem[a]=v end,read_u8=function(a) return mem[a] or 0 end,write_u8=function(a,v) mem[a]=v end,
 read_f32=function(a) return fl[a] or 100 end,write_f32=function(a,v) fl[a]=v end,read_u16=function() return 0 end,write_u16=function() end,log=function() end}
local P=require("inner_progress")
local C=require("inner_circle")
local function has(list,x) for _,v in ipairs(list) do if v==x then return true end end return false end
local function session(api)
 api=api or {};api.random=api.random or function() return .1 end
 local s=C.new(1,1,api);s.data.seen.welcome=1
 return s
end
local guard={run=function(_,_,f) return f() end,allowed=function() return true end,step=function() end}

-- Turning: right behind them the game may pick either side every time. It still ends, and always goes one way.
do
 local B=require("inner_body")
 local O=5000
 local yaw=0
 local function set(v) yaw=(v+math.pi)%(2*math.pi)-math.pi;fl[O+56],fl[O+64]=math.sin(yaw),math.cos(yaw) end
 local flip=1
 local G={P={},floats=function(_,t) return t end,vec=function() return 0,0,0 end}
 G.call=function(_,_,a)
  local t=a[2]
  local want=math.atan(t[1],t[3])
  local d=(want-yaw+math.pi)%(2*math.pi)-math.pi
  if math.abs(d)>2.9 then flip=-flip;set(yaw+flip*.05);return 0 end   -- the shaking
  if math.abs(d)<.05 then set(want);return 1 end
  set(yaw+(d>0 and .05 or -.05));return 0
 end
 local b=B.new(G,{},guard)
 for _,start in ipairs({math.pi,-3.1,3.1,2.95,-2.95,1,-1}) do
  set(start);local n=0
  while not b:turn({},O,0,4,.016) do n=n+1;assert(n<200,"never gets there from "..start) end
  assert(math.abs(yaw)<.1,yaw)
 end
end

-- Troy's walk: one small set, well formed, added once, with a clip that is already there.
do
 local f=assert(io.open("SRTweakMenu/patch.lua","rb"));local src=f:read("a"):gsub("\r\n","\n");f:close()
 local a=assert(src:find("local TROY_SET",1,true));local b=assert(src:find("-- Locked Cars' Slim Jim: sets",a,true))
 local c=assert(src:find("local function patch_anim_sets",1,true));local d=assert(src:find("\nend\n",c,true))
 local fn=assert(load("local JIM_MOVES,PLAYER_SET,JIM_SET=true,'\\t<Name>SRT_Player</Name>\\n','\\t<Name>SRT_SlimJim</Name>\\n'\n"..src:sub(a,b-1)..src:sub(c,d+4).."return patch_anim_sets"))()
 local out,n=fn("<root>\n<Table>\n\t</Table>\n</root>\n")
 assert(n==1 and select(2,out:gsub("SRT_Troy",""))==1)
 assert(out:find("<ID>walk</ID>.-gml1_bs_ewalk_a%.animx"))
 local depth={}
 for close,tag in out:match("<Skeleton_Set>.*</Skeleton_Set>"):gmatch("<(/?)([%w_]+)>") do
  if close=="" then depth[#depth+1]=tag else assert(table.remove(depth)==tag,tag) end
 end
 assert(#depth==0)
 local again,k=fn(out);assert(k==0 and again==out,"not twice")
end

-- The people themselves.
do
 local Crew=require("inner_crew")
 local objects,made,destroyed,released,said={}, 0,{},{},{}
 local P1=1000;mem[P1+68]=7
 local alive=function(h) return objects[h]~=nil end
 local G={P={VEHICLE=1,VEHICLE_BYTE=2,HEALTH=1912},OBJECTS=900000,HUMAN_DEF=9,ANIM_OWNER=10,OWNER_SET=4,vec=function(a) return table.unpack(pos[a-20] or {0,0,0}) end,
  player=function() return P1 end,pointer_ok=function(v) return v~=nil and v~=0 end,cstr=function(_,t) return t end,floats=function() return 1 end,
  vehicle_object=function() end,PARTY_COUNT=30,NUDGE_SPOT="nudge",MODEL_LOOKUP="model",HUMAN_CREATE="create",TEAM_LOOKUP="team",ANIM_SET_FIND="set"}
 local models={}
 G.call=function(_,what,a)
  if what=="model" then models[#models+1]=a[1];return 77 end
  if what=="create" then made=made+1;local h=0x100+made;local o=20000+made*5000;objects[h]=o;mem[G.OBJECTS+12+h*16]=o;mem[o+68]=h;mem[o+72]=1;return o end
  return 0
 end
 local F={people={alive=alive,most=8,models=function() return 1 end,keep=function(_,o) return mem[o+68] end,release=function(_,h) released[#released+1]=h end,
  destroy=function(_,h) destroyed[#destroyed+1]=h;objects[h]=nil end},guards_joining={},spawn_guard=function() end}
 local crew=Crew.new(G,F)
 crew.known=true;crew.look=function() end
 crew.say=function(n,t) said[#said+1]=n..": "..t end
 local dark
 crew.screen={start=function(self,_,o) if self.on then return end;self.on=o;dark=o.run;return true end}
 -- Unloaded while waiting: put back, three times at most. Dead is dead.
 local id=crew:want("Troy","ride",{5,0,5,0})
 crew:tick({},P1,.1);local a=crew:get(id);assert(a.phase=="placed")
 for i=1,3 do
  objects[a.handle]=nil
  crew:tick({},P1,.1);assert(crew:valid(id) and a.phase=="wanted" and #released==i,"put back "..i)
  crew:tick({},P1,.1);assert(a.phase=="placed")
 end
 objects[a.handle]=nil;crew:tick({},P1,.1);assert(not crew:get(id),"not for ever")
 id=crew:want("Troy","ride",{5,0,5,0});crew:tick({},P1,.1);a=crew:get(id)
 fl[objects[a.handle]+1912]=0;crew:tick({},P1,.1);assert(not crew:get(id),"he died")
 -- Aisha as herself: a word, the dark, the hat, and only then she joins.
 id=crew:want("Aisha","guest",{5,0,5,0},1);crew:tick({},P1,.1);a=crew:get(id)
 local old=a.handle
 a.kind,a.phase,a.time,a.sent,a.change="call","joining",0,nil,{level=2}
 crew:tick({},P1,.1);assert(#said==1 and said[1]=="Aisha: "..Crew.changeWords[2] and #F.guards_joining==0)
 for _=1,30 do crew:tick({},P1,.1) end
 assert(dark and #F.guards_joining==0 and a.handle==old)
 dark({});crew.screen.on=nil
 assert(a.handle~=old and a.look==2 and has(destroyed,old) and models[#models]=="VK_B_F_Aisha-Disguise")
 crew:tick({},P1,.1);crew:tick({},P1,.1)
 assert(not a.change and #F.guards_joining==1 and F.guards_joining[1].handle==a.handle and a.phase=="joining")
 -- The screen never gets free: she comes as she is, and does not stand there for ever.
 crew:remove({},id);F.guards_joining={}
 id=crew:want("Aisha","guest",{5,0,5,0},1);crew:tick({},P1,.1);a=crew:get(id)
 crew.screen.on={};a.kind,a.phase,a.time,a.sent,a.change="call","joining",0,nil,{level=1}
 for _=1,140 do crew:tick({},P1,.1) end
 assert(not a.change and #F.guards_joining==1 and a.look==1)
end

-- Dead or arrested during a job: it is over, and somebody says so.
do
 local Bridge=require("inner_bridge")
 for _,e in ipairs({{"death",{}},{"arrest",{value="true"}}}) do
  local s=session();s.task={name="Dex",kind="turf"}
  Bridge.edge({live={s=s,w={},generation=1}},e[1],e[2]);assert(s.task.fell==e[1])
  s.task={name="Dex",kind="houses",outing=true};Bridge.edge({live={s=s,w={},generation=1}},"death",{});assert(not s.task.fell,"outings have their own")
 end
end

-- Rescues.
local function world() return {single=true,replay=false,free=true,forced=false,tss01="complete",known={Gat=true,Aisha=true,Julius=true,Dex=true,Lin=true,Troy=true},vk04a="unstarted",
 vk02="complete",aishaPrivate=true,julius=true,arrested=false,epilogue=false,dexAvailable=true,calendar=5,finished={projects_police=true},tasks={room=2},absent={},guests={},wr08="complete",task={}} end
do
 local M=require("inner_shore")
 local count={}
 for i=0,99 do count[M.side(i)]=(count[M.side(i)] or 0)+1 end
 assert(count.gang==45 and count.police==20 and count.clash==20 and count.war==15)
 for who,v in pairs(M.ends) do for key,list in pairs(v) do
  assert(#list==4,who..key)
  for _,x in ipairs(list) do assert(#x<=100 and not x:find("Boss") and not x:find("%-%-"),x) end
 end end
 local function rescue(person,start,level)
  local gifts={}
  local s=session({gift=function(k) gifts[#gifts+1]=k end,pay=function() end,say=function() end});local w=world()
  P.set(s,"Julius",({5,35,60,90})[level or 1])
  local j={key="k",caller="Julius",person=person,count=1,days=2,foe=0,side="war",start=start or 5}
  s.data.station=j
  s.task={name="Julius",kind="rescue",special=true,job=j,stage="find",time=0,team=0,place={at={0,0,0}}}
  return s,w,gifts
 end
 local function mail(s) local m=s.data.mail and s.data.mail[#s.data.mail];return m and m.text end
 for _,why in ipairs({"arrest","death"}) do
  local s,w=rescue();s.task.fell=why
  w.paused=true;M.step(s,w,s.task,1);assert(s.task,"not while the game has them");w.paused=nil
  M.step(s,w,s.task,1);assert(not s.task and not s.data.station and mail(s)==M.ends.Julius[why][s:level("Julius")],mail(s))
 end
 local s,w=rescue("Gat");w.task={lost=true,dead=true};M.step(s,w,s.task,1)
 assert(not s.task and mail(s):find("^Gat got hit bad") and s.data.stationQuiet.name=="Gat")
 s,w=rescue();w.task={lost=true};M.step(s,w,s.task,1);assert(not s.task and mail(s):find("^No way in"))
 s,w=rescue();w.task={far=true}
 for _=1,30 do M.step(s,w,s.task,1) end;assert(s.task);w.task={};M.step(s,w,s.task,1)
 w.task={far=true};for _=1,44 do M.step(s,w,s.task,1) end;assert(s.task,"coming back counts")
 M.step(s,w,s.task,1);assert(not s.task and has(M.ends.Julius.left,mail(s)))
 -- Quick: cash and Respect. Late: cash.
 for start,n in pairs({[5]=1,[4]=0}) do
  local s,w,gifts=rescue(nil,start);w.task={joined=true,home=true};M.step(s,w,s.task,1)
  assert(not s.task and #gifts==n and (n==0 or gifts[1]=="respect") and has(M.ends.Julius[n==1 and "fast" or "home"],mail(s)),mail(s))
 end
 -- A word on the second day, once.
 s,w=rescue(nil,4);s.task=nil;s.data.seen["station.k"]=1
 M.tick(s,w);M.tick(s,w);assert(#s.data.mail==1 and has(M.ends.Julius.soon,mail(s)))
end
-- Who is in there, and nobody shoots before the player is close.
do
 local W=require("inner_task_field")
 local function run(side)
  local orders,made,near={}, {},40
  local handles={}
  local G={P={NOTORIETY=100,HEALTH=1912,HEALTH_MAX=1908,VEHICLE=1},PARTY_COUNT=30,vec=function(a) return table.unpack(pos[a-20] or {0,0,0}) end}
  local n=0
  local function person(_,_,_,model,at) n=n+1;local o=60000+n*4000;handles[n]=o;pos[o]={at[1],at[2],at[3]};made[#made+1]=model;return n,o end
  local field={G=G,cap=10,F={people={models=function() return 1 end,most=8},set_notoriety=function() end,guards_joining={},
    spawn_guard=function(_,_,m,at) return (person(nil,nil,nil,"captive",at)) end},
   log=function() end,look=function() return 1 end,crew={list={},absent=function() return true end},
   body={floor=function(_,_,_,y) return y end,hit=function() end,arm=function() end},
   jobs={left={},object=function(_,h) return handles[h] end,person=person,squares=function() end,attack=function(_,_,o,target) orders[#orders+1]={o,target} end}}
  local f=W.new(field)
  local s={phase="idle",task={kind="rescue",special=true,stage="find",job={count=1,side=side,high=false},foe=side~="police" and 0 or nil,place={at={256.7,-6.4,141.7}}}}
  local w={}
  local function tick(at) local c={};pos[1000]=at;f:special({},1000,s,w,s.task,c,at,.5,true);return c end
  tick({256,-3.9,100});tick({256,-3.9,106});tick({256,-3.9,106})
  return f,s,orders,made,handles,tick,field
 end
 local f,s,orders,made,_,tick=run("gang")
 assert(s.task.made and #f.crowd==4 and #orders==0,"quiet until then")
 local c=tick({256,-3.9,120});assert(#orders==4 and not c.lost)
 for _,o in ipairs(orders) do assert(o[2]==1000,"at the player, never at whoever sits in the cell") end
 f,s,orders,made=run("police")
 local cops=0;for _,m in ipairs(made) do if m:find("Officer") then cops=cops+1 end end;assert(cops==4 and #f.crowd==4)
 for _,side in ipairs({"clash","war"}) do
  local field
  f,s,orders,made,_,tick,field=run(side)
  assert(f.mixed and #orders>0 and #f.allies==(side=="war" and 2 or 0),side)
  local which={};for h,v in pairs(f.sides) do which[field.jobs:object(h)]=v end
  for _,o in ipairs(orders) do assert(o[2]~=1000 and which[o[1]]~=which[o[2]],"at each other") end
  for i=#orders,1,-1 do orders[i]=nil end
  f.order=0;tick({256,-3.9,120})
  local me=0;for _,o in ipairs(orders) do if o[2]==1000 then me=me+1;assert(which[o[1]]~="saints") end end
  assert(me>0 and me<#orders)
  f:clean();assert(#field.jobs.left==#made-1 and not f.allies,"everybody is cleared away")
 end
end

-- Johnny's hunt.
do
 local T,Words=require("inner_tasks"),require("inner_task_words")
 local s=session();local w=world()
 w.tasks={room=3,rivals={2},turf={{nav="a",label="the Truck Yard",at={1,0,0},owner=2}},former={{nav="b",label="the Barrio",at={2,0,0},owner="ours",former=0},{nav="c",label="the Suburbs",at={2,0,0},owner="ours",former=2}}}
 w.wr08="complete";w.finished.wr09=true
 T.want="turf"
 local list=T.options(s,w,"Gat","turf");assert(#list==2 and list[2].left and list[2].owner==0,"what is left of a gang without streets")
 assert(#T.options(s,w,"Dex","turf")==1,"his idea alone")
 local seen={}
 for i=0,60 do
  local n=i;s.api.random=function() n=n*7+3;return (n%61)/61 end
  local t=T.pick(s,w,"Gat")
  if t.hunt then assert(t.with and t.want>=3 and t.want<=7 and t.team==0 and (t.hunt=="left")==(t.foe==0));seen[t.want]=true;seen[t.hunt]=true end
 end
 assert(seen.left and seen.turf and seen[3])
 for _,k in ipairs({"turf","left"}) do for _,l in ipairs(Words.Gat.hunt[k]) do for _,x in ipairs(l) do
  for foe=0,2 do for _,where in ipairs({"in the Barrio","Downtown","on the Row"}) do
   local text=T.fill({foe=foe,where=where},x);assert(not text:find("%%") and #text<=130,text)
  end end
 end end end
 w.tasks.room=0;assert(#T.options(s,w,"Gat","turf")==1,"no room for him: no hunt for what is left")
 T.want=nil
 -- He stood next to it: he does not say he heard it from here.
 local said
 s=session({say=function(_,t) said=t end,pay=function() end});s.data.contacts={Gat=60}
 s.task={name="Gat",kind="turf",hunt="turf",with=true,stage="fight",time=0,team=0,foe=2,place={label="x",at={0,0,0}}}
 w=world();w.task={near=true,left=0,team=0,alive=0,beside=true}
 T.step(s,w,1);assert(not s.task and has(Words.Gat.together,said),said)
end

-- Along on a theft.
do
 local T,Field,Along=require("inner_theft"),require("inner_theft_field"),require("inner_theft_words")
 local Save=require("inner_save")
 for who,v in pairs(Along) do for key,list in pairs(v) do for i=key=="home" and 2 or 1,key=="home" and 3 or 4 do
  assert(type(list[i])=="string" and #list[i]<=100 and not list[i]:find("Aisha"),who..key..i) end end end
 local said={}
 local function start(roll,level)
  for i=#said,1,-1 do said[i]=nil end
  local s=session({random=function() return roll end,say=function(n,t) said[#said+1]=t end,pay=function() end});s.data.trust=({5,35,60,90})[level]
  s.data.finale=level==4 or nil
  local w=world();w.wr01,w.wr06,w.wr07,w.wr08,w.linIntroduced,w.troy="complete","unstarted","unstarted","unstarted",true,"early";w.guests.Lin="g";w.partySpace=true;w.theft={}
  s.data.theftJob={kind="pick",stage="meet",model="m",car="Jackrabbit",place=1}
  T.answered(s,w,1)
  return s,w
 end
 assert(not start(.5,1).data.theftJob.with)
 for level=1,4 do
  local s,w=start(.1,level)
  local j=s.data.theftJob;assert(j.with=="Lin")
  local lv=s:level("Lin")
  assert(Save.unpack(Save.pack(s.data)),"it can be saved")
  w.theft={with="Lin"};T.step(s,w,1);T.step(s,w,1);assert(#said==1 and said[1]==Along.Lin.start[lv])
  w.theft={with="Lin",withCar=true,here=true,inside=true};for _=1,40 do T.step(s,w,1) end
  assert(#said==2 and said[2]==Along.Lin.road[lv],"once")
  w.theft={with="Lin",here=true,shop=true};T.step(s,w,1)
  assert(not s.data.theftJob and said[3]==Along.Lin.done[lv] and not s.data.mail and s.theftHome.who=="Lin")
  -- And after that.
  local a={id="c",name="Lin",phase="with"}
  local out
  local f=Field.new({G={P={NOTORIETY=100}},tasks={person=function() return a,1 end},crew={release=function(_,id) out=id;a.phase="leaving" end}})
  for _=1,30 do f:homeward({},1000,s,{5000,0,0},1,true) end
  assert(said[4]==Along.Lin.bye[lv] and (out~=nil)==(lv==1),"level "..lv)
  if lv==2 or lv==3 then
   f:homeward({},1000,s,{-752,-2,83},1,true);assert(out=="c" and said[5]==Along.Lin.home[lv] and a.farewell)
  elseif lv==4 then f:homeward({},1000,s,{-752,-2,83},1,true);assert(not out,"stays") end
 end
 -- Alone, everything is as it was.
 local s,w=start(.5,1);w.theft={here=true,inside=true};T.step(s,w,1);w.theft={here=true,shop=true};T.step(s,w,1)
 assert(#said==0 and #s.data.mail==1 and not s.theftHome)
end
print("2.6.199 open items passed")
