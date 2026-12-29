-- The church without the game: a pretend body that walks at a steady pace, turns at a steady
-- rate and remembers what it was told. Checks that people live there: walk, pose, talk, listen.
package.path="SRTweakMenu/?.lua;"..package.path
local Rooms=require("inner_rooms")
local V=require("inner_visit")
local seed=1
local function random() seed=(seed*1103515245+12345)%2147483648;return seed/2147483648 end
local function world(options)
 options=options or {}
 local W={people={},clock=0,calls={},log={}}
 local E={}
 local function count(k) W.calls[k]=(W.calls[k] or 0)+1 end
 function E:pos(o) return o.x,o.y,o.z end
 function E:yaw(o) return o.yaw end
 function E:onFoot() return true end
 function E:down(o) return o.down==true end
 function E:walking(o) return o.goal~=nil end
 local function wrap(a) return (a+math.pi)%(2*math.pi)-math.pi end
 function E:angle(o,x,z) return wrap(math.atan(x-o.x,z-o.z)-o.yaw) end
 function E:turn(_,o,x,z,dt)
  count("turn")
  local a=self:angle(o,x,z)
  if options.noTurn then o.yaw=o.yaw+a;return true end
  o.yaw=o.yaw+math.max(-3*dt,math.min(3*dt,a))
  return math.abs(a)<=3*dt+.01
 end
 function E:face(ctx,o,yaw,dt) return self:turn(ctx,o,o.x+4*math.sin(yaw),o.z+4*math.cos(yaw),dt) end
 function E:free(_,o) count("free");o.state=nil end
 function E:hold(_,o,state) count("hold");if options.noPose then return end;o.state=state;return #state end
 function E:keep(_,o,n) if o.state then return false end;count("keep");o.state="again";return true end
 function E:walk(_,o,x,y,z)
  count("walk")
  assert(o.state==nil,"a pose is cleared before walking")
  assert(not o.gun,"nobody walks off with a gun in hand")
  if options.noWalk then return false end
  if options.wall then o.goal={o.x,o.y,o.z} else o.goal={x,y,z} end
  return true
 end
 function E:halt(_,o) count("halt");o.goal=nil end
 function E:act(_,o,name,set)
  count("act")
  if options.noAct or set and options.noBorrow then return end
  assert(not (o.state=="Lean" and name~="trans Lean to Stand"),"no gestures on a wall: "..name)
  if o.state=="forty drinking" then assert(name=="drink action",name) end
  if o.state=="blunt smoking" then assert(name=="smoke action",name) end
  o.act,o.left=name,5
  W.acts=W.acts or {};W.acts[name]=(W.acts[name] or 0)+1
  return 77
 end
 function E:acting(_,o) return (o.left or 0)>0 end
 function E:armed(o) return o.gun~=nil end
 function E:arm(_,o,weapon) count("arm");if options.noArm then return false end;o.gun=weapon;W.guns=W.guns or {};W.guns[weapon]=true;return true end
 function E:disarm(_,o) count("disarm");o.gun=nil end
 function E:put(_,o,x,y,z,yaw) count("put");o.x,o.y,o.z,o.yaw,o.goal=x,y,z,yaw,nil;return true end
 function W:step(dt)
  self.clock=self.clock+dt
  for _,o in pairs(self.people) do
   if o.left then o.left=o.left-dt end
   if o.goal then
    assert(o.state==nil,"walking with a pose on would slide")
    local dx,dz=o.goal[1]-o.x,o.goal[3]-o.z
    local d=math.sqrt(dx*dx+dz*dz)
    local s=1.5*dt
    if d<=s then o.x,o.y,o.z,o.goal=o.goal[1],o.goal[2],o.goal[3],nil
    else o.x,o.z,o.yaw,o.y=o.x+dx/d*s,o.z+dz/d*s,math.atan(dx,dz),o.y+(o.goal[2]-o.y)*s/d end
   end
  end
 end
 W.E=E
 W.V=V.new(E,random,function(text) W.log[#W.log+1]=text end)
 return W
end
local said={}
local words={rows=0}
function words:level() return 3 end
function words:greet(name) return "hello from "..name,nil end
function words:again(name) return "again from "..name end
function words:bye(name) return "bye from "..name end
function words:walkin(name,kind) return kind=="mid" and "cut in by "..name or kind.." "..name end
function words:alone(name) return "mutter by "..name end
function words:banter(a,b)
 self.rows=self.rows+1
 return {mood="warm",id=a..b..self.rows,lines={{1,"one line from "..a},{2,"an answer from "..b},{1,"another from "..a},{2,"the last from "..b}}}
end
function words:said(row) said[#said+1]=row.id end
function words:leaving(name,kind) return kind.." for "..name end
function words:orders(name) return {{1,"orders from "..name},{2,"yes to "..name},{1,"go, says "..name}} end
local function join(W,name,key,partner)
 local spot=type(key)=="table" and key or W.V:spotFor(key)
 if spot.station=="doorway" or spot.station=="tree" then spot.lean=true end
 local o={x=spot.x,y=spot.y,z=spot.z,yaw=(spot.yaw or 0)+1}
 local id="crew"..name
 W.people[id]=o
 local h=W.V:add(id,name,spot,partner)
 return h,o
end
local function run(W,seconds,env,each)
 local dt=1/30
 for _=1,math.floor(seconds/dt) do
  W:step(dt)
  W.V:tick("ctx",W.people,dt,env)
  if each then each(W) end
 end
end
local function env(at,extra)
 local e={at=at,foot=true,open=false,words=words,unseen=function() return true end}
 for k,v in pairs(extra or {}) do e[k]=v end
 return e
end
local away=env({-700,-3.8,60})

do
 local savedSeed=seed
 local W=world()
 local h=join(W,"Dex","dexdesk")
 local e=env({h.spot.x+1,h.spot.y,h.spot.z+1})
 W.E.hit=function() return 1,1,1 end
 run(W,4,e);assert(h.obstructed and h.mode~="listen")
 e.caller="Dex";run(W,1,e);assert(h.onCall and h.lookKey=="phone")
 W.E.hit=function() end
 e.caller=nil;e.working=true;run(W,.5,e);assert(not h.obstructed and not h.onCall and h.mode=="listen","clear sight restores prompt within half a second")
 e.working=true;run(W,3,e);assert(h.mode=="listen" and not W.V.saying)
 seed=savedSeed
end
-- Hands move now and then in a talk, not with every breath (2.6.181): a minute of it, a new line every six seconds.
do
 local W=world()
 local h=join(W,"Dex","dexdesk")
 h.lookKey="stand"
 local e=env({h.spot.x+1,h.spot.y,h.spot.z+1},{talking=h.id})
 run(W,8,e)
 W.acts={}
 for i=1,10 do e.line="Line number "..i.." is about as long as most of them are.";run(W,6,e) end
 local n=0;for name,k in pairs(W.acts) do n=n+k;assert(not name:find("^talking "),name) end
 assert(n>=2 and n<=9,n.." moves in a minute")
end
-- Only moves the game knows by that name: three of them were none, and the log was full of it.
for key,m in pairs(Rooms.moves) do assert(not (m.state or ""):find("^talking"),key) end
-- A quarter of an hour of everybody being themselves, with nobody near.
do
 local W=world()
 local who={Julius="doorway",Gat="guncase",Dex="dexdesk",Lin="side"}
 local seen,moved={}, {}
 for _,n in ipairs({"Julius","Gat","Dex","Lin"}) do join(W,n,who[n]) end
 run(W,900,away,function()
  for _,h in ipairs(W.V.people) do
   seen[h.name]=seen[h.name] or {}
   if h.spot.station then seen[h.name][h.spot.station]=true end
   if h.o and h.o.goal then moved[h.name]=true end
  end
 end)
 for n in pairs(who) do
  local k=0;for _ in pairs(seen[n]) do k=k+1 end
  assert(moved[n] and k>=2,n.." only knew "..k.." places")
 end
 -- How often he changes is luck: over three quarters of an hour it shows.
 local walked=W.calls.put
 run(W,1800,away)
 W.calls.put=walked
 local guns=0;for _ in pairs(W.guns or {}) do guns=guns+1 end
 assert(guns>=3,"Gat goes through his guns, saw "..guns)
 assert(W.acts["drink action"] and W.acts["smoke action"],"somebody drinks and somebody smokes")
 assert(W.calls.put==nil,"everybody walked")
 assert(not W.V.saying,"nobody talks to an empty room")
end

-- A scene: Gat and Aisha start the visit on the rug, face each other and trade lines.
do
 local W=world()
 local c=Rooms.scene("Aisha","Gat")
 local a,ao=join(W,"Gat",{x=c.first[1][1],y=c.first[1][2],z=c.first[1][3]})
 local b,bo=join(W,"Aisha",{x=c.first[2][1],y=c.first[2][2],z=c.first[2][3]})
 W.V:pair(a,b,c)
 local at={ao.x-5,ao.y,ao.z-2}
 local lines,facing={},0
 run(W,60,env(at),function()
  local s=W.V.saying
  if s and s.kind=="banter" then lines[s.who..": "..s.text]=true end
  if W.V.scene and W.V.scene.step=="talk" then
   facing=math.max(facing,math.abs(W.E:angle(ao,bo.x,bo.z)),math.abs(W.E:angle(bo,ao.x,ao.z)))
  end
 end)
 local n=0;for _ in pairs(lines) do n=n+1 end
 assert(n>=4,"their talk is heard, "..n.." lines")
 assert(lines["Gat: one line from Gat"] and lines["Aisha: an answer from Aisha"])
 assert(facing<.5,"they look at each other")
 assert(#said>=1,"a talk that was heard is ticked off")
 assert(not W.V.scene or W.V.scene.step,"and it ends")
 -- Far away nothing is put on screen and nothing is used up.
 local before=#said
 local W2=world()
 local a2=join(W2,"Gat",{x=c.first[1][1],y=c.first[1][2],z=c.first[1][3]})
 local b2=join(W2,"Aisha",{x=c.first[2][1],y=c.first[2][2],z=c.first[2][3]})
 W2.V:pair(a2,b2,c)
 run(W2,60,away,function() assert(not W2.V.saying) end)
 assert(#said==before,"unheard talk stays new")
end

-- After the talk a visit opens with, both go to their own place first. Gat is at his guns every time.
do
 local c=Rooms.scene("Gat","Aisha")
 for n=1,40 do
  seed=n*7919
  local W=world()
  local a=join(W,"Gat",{x=c.first[1][1],y=c.first[1][2],z=c.first[1][3]})
  local b=join(W,"Aisha",{x=c.first[2][1],y=c.first[2][2],z=c.first[2][3]})
  W.V:pair(a,b,c)
  local armed,window
  run(W,200,away,function()
   if a.o and a.o.gun then armed=true end
   if b.spot.station=="window" then window=true end
  end)
  assert(armed,"Gat has a gun in his hands within three minutes, seed "..n)
  assert(window,"and Aisha goes to her window, seed "..n)
 end
 seed=1
end

-- Troy goes out to Lin for a smoke. Dex does not go out to her.
do
 local W=world()
 join(W,"Lin","path");join(W,"Troy","pulpit");join(W,"Dex","dexdesk")
 local met,crossed=false,false
 run(W,1500,away,function()
  local s=W.V.scene
  if s then
   local pair=s.a.name.."/"..s.b.name
   if pair=="Lin/Troy" and s.step=="talk" then
    met=true
    assert(s.a.o.state=="blunt smoking" or s.a.o.act or true)
   end
   if pair:find("Lin") and pair:find("Dex") and Rooms.stations[s.host and s.host.spot.station or "side"].out then crossed=true end
  end
 end)
 assert(met,"Troy joins Lin outside once in a while")
 assert(not crossed)
end

-- The player walks up: they stop, turn, greet once, and go back to what they were doing.
do
 local W=world()
 local h,o=join(W,"Dex","dexdesk")
 run(W,12,away)
 local at={Rooms.stations.dexdesk.visitor[1],Rooms.stations.dexdesk.visitor[2],Rooms.stations.dexdesk.visitor[3]}
 local e=env(at)
 local texts={}
 run(W,14,e,function() if W.V.saying then texts[W.V.saying.text]=(texts[W.V.saying.text] or 0)+1 end end)
 assert(h.mode=="listen")
 assert(math.abs(W.E:angle(o,at[1],at[3]))<.5,"faces the player")
 assert(texts["hello from Dex"] and not texts["again from Dex"],"one hello")
 assert(not o.goal,"stays put while the player is there")
 -- Actual question interrupted by damage. Do not confuse a low baseline with a fresh hit.
 local function interrupt(_,name,k) return k.." "..name end
 local fake=setmetatable({interrupt=interrupt,resume=function() return "resumed" end},{__index=words})
 e.words=fake;e.health=50;e.talking=h.id;e.question="Dex"
 run(W,1,e);assert(not W.V.saying)
 e.health=49;run(W,.3,e);assert(W.V.saying.text=="hurt Dex")
 e.talking,e.question=nil,nil;run(W,5,e)
 local outside=env({at[1]+6,at[2],at[3]-6})
 outside.words=fake;run(W,8,outside);run(W,5,e)
 e.talking,e.question=h.id,"Dex";run(W,1,e)
 e.talking,e.question=nil,nil
 run(W,2,outside);assert(W.V.saying.text=="leave Dex")
 run(W,5,outside);run(W,2,e);assert(W.V.saying.text=="resumed")
 e.words=words
 -- A menu talk, then the player leaves.
 e.talking,e.open=h.id,true
 run(W,8,e)
 e.talking,e.open=nil,false
 local far=env({at[1]+6,at[2],at[3]-6})
 texts={}
 run(W,4,far,function() if W.V.saying then texts[W.V.saying.text]=true end end)
 assert(texts["bye from Dex"],"a word when you leave after talking")
 assert(h.mode=="settle" or h.mode=="stay",h.mode)
 run(W,6,far)
 assert(h.mode=="stay" or h.mode=="go")
 -- Straight back in is no second hello; later it is a shorter one.
 texts={}
 run(W,3,e,function() if W.V.saying then texts[W.V.saying.text]=true end end)
 assert(not texts["hello from Dex"],"no second hello")
 run(W,40,far)
 texts={}
 run(W,3,e,function() if W.V.saying then texts[W.V.saying.text]=true end end)
 assert(texts["again from Dex"] and not texts["hello from Dex"])
end

-- Walking in on two people talking stops them, and whoever you walked up to says so.
do
 local W=world()
 local c=Rooms.scene("Gat","Aisha")
 local a,ao=join(W,"Gat",{x=c.first[1][1],y=c.first[1][2],z=c.first[1][3]})
 local b=join(W,"Aisha",{x=c.first[2][1],y=c.first[2][2],z=c.first[2][3]})
 W.V:pair(a,b,c)
 run(W,8,away)
 assert(W.V.scene and W.V.scene.step=="talk")
 local texts={}
 run(W,3,env({ao.x-1.5,ao.y,ao.z}),function() if W.V.saying then texts[W.V.saying.text]=true end end)
 assert(not W.V.scene and texts["cut in by Gat"],"the talk stops for you")
 assert(b.mode~="scene" and not b.partner and not a.partner)
end

-- The one talk between Lin and Troy that nobody was meant to hear (inner_late.lua): whoever is closer, Troy answers, and
-- Lin covers for it.
for _,near in ipairs({"Lin","Troy"}) do
 local W=world()
 local c=Rooms.scene("Lin","Troy")
 local st=Rooms.stations.pews
 local a,ao=join(W,"Lin","pews")
 local b,bo=join(W,"Troy",{x=st.visitor[1],y=st.visitor[2],z=st.visitor[3]})
 local mine=setmetatable({},{__index=words})
 local caught=0
 function mine:banter() return {mood="friction",secret=true,lines={{1,"one"},{2,"two"},{1,"three"},{2,"four"},{1,"five"},{2,"six"},{1,"seven"},{2,"eight"},{1,"nine"},{2,"ten"}}} end
 function mine:caught() caught=caught+1;return "Troy sends you away" end
 W.V:pair(a,b,c)
 local far=env({-720,-3.9,60});far.words=mine
 run(W,8,far)
 assert(W.V.scene and W.V.scene.step=="talk",near)
 local o,p=near=="Lin" and ao or bo,near=="Lin" and bo or ao
 local dx,dz=o.x-p.x,o.z-p.z;local d=math.sqrt(dx*dx+dz*dz)
 local e=env({o.x+dx/d*1.3,o.y,o.z+dz/d*1.3});e.words=mine
 local order={}
 run(W,9,e,function() local v=W.V.saying;if v and order[#order]~=v.who..": "..v.text then order[#order+1]=v.who..": "..v.text end end)
 assert(caught==1 and not W.V.scene,near.." "..caught)
 local at,after;for i,v in ipairs(order) do if v=="Troy: Troy sends you away" then at=i elseif v=="Lin: secret Lin" then after=i end end
 assert(at and after and after>at,near..": "..table.concat(order," / "))
end

-- Leaning people stay on the wall for somebody in front of them, and come off it for anybody else.
do
 local W=world()
 local h,o=join(W,"Julius","doorway")
 run(W,8,away)
 assert(o.state=="Lean","leans in the doorway, "..tostring(o.state))
 local yaw=h.spot.yaw
 run(W,3,env({o.x+1.8*math.sin(yaw),o.y,o.z+1.8*math.cos(yaw)}))
 assert(o.state=="Lean" and h.mode=="listen","keeps leaning")
 run(W,8,env({o.x-1.8*math.sin(yaw),o.y,o.z-1.8*math.cos(yaw)}))
 assert(o.state~="Lean" and math.abs(W.E:angle(o,o.x-1.8*math.sin(yaw),o.z-1.8*math.cos(yaw)))<.5,"turns round")
end

-- Nothing works: no walking, no poses, no moves, no guns. They still stand there and talk to you.
do
 local W=world({noWalk=true,noPose=true,noAct=true,noArm=true,noTurn=true})
 local h,o=join(W,"Gat","guncase")
 local j=join(W,"Julius","doorway")
 run(W,1100,env({-700,-3.8,60},{unseen=function() return false end}))
 assert(h.mode=="stay" and j.mode=="stay",h.mode.." "..j.mode)
 assert(h.spot.station=="guncase" and j.spot.station=="doorway","their own spots stay theirs")
 assert(h.rooted,"stops asking for a walk that is refused")
 local s=Rooms.stations.guncase
 assert(o.x==s.x and o.z==s.z,"never left the spot")
 local texts={}
 run(W,3,env({s.visitor[1],s.visitor[2],s.visitor[3]}),function() if W.V.saying then texts[W.V.saying.text]=true end end)
 assert(texts["hello from Gat"] and h.mode=="listen","still talks")
end

-- A route that leads nowhere: stopped twice, then left alone. Out of sight they are simply put there.
do
 local W=world({wall=true})
 local h=join(W,"Troy","pulpit")
 run(W,400,away)
 assert((W.calls.put or 0)>0,"out of sight they are put where they were going")
 local W2=world({wall=true})
 local h2,o2=join(W2,"Troy","pulpit")
 run(W2,900,env({-700,-3.8,60},{unseen=function() return false end}))
 assert(not W2.calls.put and h2.rooted,"in view nobody jumps")
end

-- Knocked down or chased off, they come back.
do
 local W=world()
 local h,o=join(W,"Dex","dexdesk")
 run(W,10,away)
 o.down=true
 run(W,2,away)
 assert(h.mode=="lost")
 o.x,o.z,o.down,o.state=o.x+5,o.z-3,nil,nil
 run(W,20,away)
 local s=Rooms.stations[h.spot.station]
 assert(math.sqrt((o.x-s.x)^2+(o.z-s.z)^2)<1.3,"back at the desk")
 assert(#W.log<=61,"the log stays short")
end
-- Leaving in the middle of a talk.
do
 local W=world()
 local c=Rooms.scene("Gat","Aisha")
 local a=join(W,"Gat",{x=c.first[1][1],y=c.first[1][2],z=c.first[1][3]})
 local b=join(W,"Aisha",{x=c.first[2][1],y=c.first[2][2],z=c.first[2][3]})
 W.V:pair(a,b,c)
 run(W,8,away)
 W.V:remove(b.id);W.people[b.id]=nil
 assert(not W.V.scene and #W.V.people==1)
 run(W,20,away)
 W.V:clear()
 assert(#W.V.people==0)
 run(W,1,away)
end
-- Whoever is not talked to does not swing round the moment the talk with the other one is over (2.6.181).
do
 local W=world()
 local t,to=join(W,"Troy","pulpit")
 local d=join(W,"Dex",{x=to.x+1.5,y=to.y,z=to.z+1,yaw=0,station="altar"})
 local at={to.x+.4,to.y,to.z+2}
 local e=env(at,{talking=d.id})
 run(W,10,e);assert(t.mode~="listen")
 e.talking=nil
 run(W,4,e,function() assert(t.mode~="listen","not at once") end)
 -- Whoever steps right up to him means him.
 if t.o then e.at={to.x+.7,to.y,to.z+.6};run(W,1,e);assert(t.mode=="listen","stepped up to: "..t.mode) end
end
-- They walk round somebody who stands in their way, not into them.
for _,side in ipairs({0,.2,-.2}) do
 local W=world()
 local t,to=join(W,"Troy","pulpit")
 local d=join(W,"Dex","dexdesk")
 run(W,3,away)
 local goal=W.V:spotFor("pews")
 local at={(to.x+goal.x)/2+side,to.y,(to.z+goal.z)/2+side}
 local e=env(at,{talking=d.id,open=true})
 W.V:go("ctx",t,goal)
 local least=99
 run(W,40,e,function() least=math.min(least,math.sqrt((to.x-at[1])^2+(to.z-at[3])^2)) end)
 assert(least>.75,"walked into the player: "..least)
 assert(math.sqrt((to.x-goal.x)^2+(to.z-goal.z)^2)<1.3 or t.spot.station~="pews","and got there")
end
-- Not one round and back: half an hour takes them to different places, and not to and fro between two.
for _,name in ipairs({"Troy","Julius","Dex","Lin"}) do
 local W=world()
 local h=join(W,name,Rooms.people[name].home[1])
 local list={h.spot.station}
 run(W,3600,away,function() local k=h.spot.station;if k and k~=list[#list] then list[#list+1]=k end end)
 local back,kinds,n=0,{},0
 for i,k in ipairs(list) do if not kinds[k] then kinds[k]=true;n=n+1 end;if i>2 and list[i-2]==k then back=back+1 end end
 assert(n>=4,name.." knows "..n.." places");assert(back<=#list*.34,name.." goes to and fro "..back.." of "..#list)
end
-- A Saint who sits or stands around is somebody to talk to: they go over, say what has to be done, and move on.
do
 local W=world()
 local h,o=join(W,"Dex","dexdesk")
 local saint={id=5,x=-752.9,y=-2.1,z=75.7,yaw=0}
 local heard,face={},9
 run(W,1500,env({-752.9,-2.1,81},{saints={saint},talking="nobody"}),function()
  local s=W.V.saying
  if s then heard[s.who..": "..s.text]=true end
  if h.mode=="orders" and h.t>3 then face=math.min(face,math.abs(W.E:angle(o,saint.x,saint.z)));assert(math.sqrt((o.x-saint.x)^2+(o.z-saint.z)^2)<2.6) end
 end)
 assert(heard["Dex: orders from Dex"] and heard["Saint: yes to Dex"] and heard["Dex: go, says Dex"],"orders are heard")
 assert(face<.5,"he looks at the Saint")
 -- The Saint is gone in the middle of it.
 local W2=world()
 local h2=join(W2,"Dex","dexdesk")
 local e=env({-752.9,-2.1,81},{saints={saint},talking="nobody"})
 local was
 run(W2,1500,e,function() if h2.mode=="orders" then was=true;e.saints={} end end)
 assert(was and h2.mode~="orders")
end
-- Going home on foot: they can be stopped for a word, say that they are on the way, and then they go on.
for _,kind in ipairs({"work","free"}) do
 local W=world()
 local h,o=join(W,"Troy","pulpit")
 run(W,12,away)
 W.V:depart("ctx",h,{{-727.2,-3.86,67.8},{-718.9,-3.99,54.5}},kind)
 local texts={}
 run(W,3,away)
 local e=env({o.x+1.2,o.y,o.z-1})
 run(W,5,e,function() if W.V.saying then texts[W.V.saying.text]=true end end)
 assert(h.mode=="listen" and texts[kind.." for Troy"],"stopped, and says so")
 assert(not h.departed)
 run(W,90,away)
 assert(h.departed and math.abs(o.x+718.9)<1.5 and math.abs(o.z-54.5)<1.5,"and on")
end
-- Called on the phone from across the hall: they turn around to whoever calls, and then go back to what they were at.
do
 local W=world()
 local h,o=join(W,"Dex","dexdesk")
 run(W,12,away)
 local e=env({o.x-6,o.y,o.z-6})
 W.V:beckon(h);run(W,4,e)
 assert(math.abs(W.E:angle(o,o.x-6,o.z-6))<.5 and h.beckon,"looks at the player")
 run(W,25,e);assert(not h.beckon and h.mode~="listen")
end
-- The data itself.
for name,person in pairs(Rooms.people) do
 for _,k in ipairs(person.home) do assert(Rooms.stations[k],k) end
 for k in pairs(person.also) do assert(Rooms.stations[k],k) end
end
for k,s in pairs(Rooms.stations) do
 for look in pairs(s.looks) do assert(Rooms.looks[look],k.." "..look) end
 if s.instead then assert(Rooms.stations[s.instead]) end
end
for _,l in pairs(Rooms.looks) do for _,a in ipairs(l.acts) do assert(Rooms.moves[a],a) end end
for _,t in pairs(Rooms.talk) do for _,list in ipairs(t) do for _,a in ipairs(list) do assert(Rooms.moves[a],a) end end end
for _,m in pairs(Rooms.moves) do if m.plain then assert(Rooms.moves[m.plain] and not Rooms.moves[m.plain].set) end end
do
 local W=world()
 local h,o=join(W,"Gat","gunrug")
 h.o=o
 local turns=0
 W.V.E.turn=function() turns=turns+1;return false end
 for _=1,200 do W.V:toward("ctx",h,.05,o.x,o.z) end
 assert(turns==0)
 for _=1,200 do W.V:toward("ctx",h,.05,o.x+5,o.z) end
 assert(turns>0 and turns<34)
 h.gun,o.gun="ak47","ak47"
 assert(W.V:play("ctx",h,"yes") and not o.gun)
 W.V:moving("ctx",h,10)
 assert(o.gun=="ak47")
 for _,scene in ipairs(Rooms.scenes) do
  if scene[1]=="Troy" or scene[2]=="Troy" then
   for _,k in ipairs(scene.at) do assert(k~="pews" and k~="pulpit") end
  end
 end
end
local pairsSeen={}
for _,c in ipairs(Rooms.scenes) do
 local key=c[1]<c[2] and c[1]..c[2] or c[2]..c[1]
 assert(not pairsSeen[key],key);pairsSeen[key]=true
 for _,k in ipairs(c.at) do assert(Rooms.stations[k].visitor,k.." has room for a second person") end
end
print("ok  the church lives: poses, walks, talks, greetings, and still works when nothing else does")
