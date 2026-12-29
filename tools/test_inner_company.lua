-- Company at the church (2.6.180): two who talk never move alike, whoever is not spoken to goes on with their own
-- business, both have a word when the player walks into their talk, and walking off is answered at once.
-- The pretend church comes from test_inner_visit.lua.
package.path="SRTweakMenu/?.lua;"..package.path
local f=assert(io.open("tools/test_inner_visit.lua","rb"))
local text=f:read("a");f:close()
local head=text:sub(1,assert(text:find("-- A quarter of an hour",1,true))-1)
local world,words,join,run,env,away,Rooms=assert(load(head.."\nreturn world,words,join,run,env,away,Rooms"))()
local function clip(name) return name and (Rooms.clips[name] or name) end
function words:walkin(name,kind) return kind.." "..name end
function words:interrupt(name,kind) return kind.." "..name end
function words:resume(name) return "resume "..name end
local moods,turn={"warm","joke","friction","business"},0
function words:banter(a,b)
 turn=turn+1
 return {mood=moods[turn%4+1],id="b"..turn,lines={{1,"one line from "..a},{2,"an answer from "..b},{1,"another from "..a},{2,"the last from "..b}}}
end
local function facing(W,o,x,z) return math.abs(W.E:angle(o,x,z)) end
local function pair(W,one,two)
 local c=Rooms.scene(one,two)
 one,two=c[1],c[2]
 local spot=c.first or {{-756.88,-2.05,94.43},{-755.82,-2.05,95.18}}
 local a,ao=join(W,one,{x=spot[1][1],y=spot[1][2],z=spot[1][3]})
 local b,bo=join(W,two,{x=spot[2][1],y=spot[2][2],z=spot[2][3]})
 return a,b,ao,bo,c
end

-- Half a minute with every pair, several times over: never the same pose, never the same move at the same time.
do
 local held,moved={}, {}
 for _,c in ipairs(Rooms.scenes) do
  for round=1,4 do
   local W=world()
   local a,b,ao,bo=pair(W,c[1],c[2])
   W.V:pair(a,b,c)
   run(W,26,away,function()
    local s=W.V.scene
    if not s or s.step~="talk" then return end
    if (ao.left or 0)>0 and (bo.left or 0)>0 then
     assert(clip(ao.act)~=clip(bo.act),c[1].." and "..c[2].." both do "..tostring(ao.act))
    end
    assert(not (ao.state==bo.state),c[1].." and "..c[2].." both stand like "..tostring(ao.state))
    held[ao.state or "stand"],held[bo.state or "stand"]=true,true
    for _,o in ipairs({ao,bo}) do
     if (o.left or 0)>0 then moved[clip(o.act)]=true end
     if o.state and o.state:find("^talking") then moved[clip(o.state)]=true end
    end
   end)
  end
 end
 assert(held["stand b"] and held["stand c"] and held["stand d"] and held["blunt smoking"] and held["forty drinking"],"the poses are shuffled")
 local n=0;for _ in pairs(moved) do n=n+1 end
 assert(n>=11,"they talk with their hands: "..n)
end

-- The idle moves that are one and the same clip count as one.
do
 local clips={}
 for _,key in ipairs(Rooms.looks.stand.acts) do
  local k=clip(Rooms.moves[key].act);assert(not clips[k],key.." is the same clip again");clips[k]=true
 end
end

-- The player talks to one of two who stand together: the other one turns back to what they were doing.
do
 local W=world()
 local a,ao=join(W,"Gat",{x=-757,y=-2.05,z=94,yaw=0})
 local b,bo=join(W,"Dex",{x=-755.6,y=-2.05,z=94,yaw=0})
 run(W,3,away)
 local at={-756.3,-2.05,92.9}
 local e=env(at);run(W,7,e)
 assert(a.mode=="listen" and b.mode=="listen","both look up")
 e.talking,e.open=a.id,true
 local spoke
 run(W,5,e,function() if W.V.saying and W.V.saying.who=="Dex" then spoke=W.V.saying.text end end)
 assert(a.mode=="listen" and facing(W,ao,at[1],at[3])<.5,"the one spoken to stays with the player")
 assert(b.mode~="listen" and math.abs(W.E:yaw(bo)-0)<.4,"the other one does not, "..b.mode.." "..W.E:yaw(bo))
 assert(not spoke,"and says nothing about it: "..tostring(spoke))
 -- Right in their face changes nothing while the talk is on.
 e.at={bo.x,bo.y,bo.z-1};run(W,3,e);assert(b.mode~="listen")
end

-- What is said under the box is said with the hands, too, but not every line of it (2.6.181: "it's very animated").
do
 local W=world()
 local h,o=join(W,"Dex",{x=-757,y=-2.05,z=94,yaw=0})
 run(W,3,away)
 local e=env({-757,-2.05,96});run(W,4,e)
 e.talking,e.open=h.id,true;run(W,.2,e);o.left,h.move=0,nil
 local acts,last,twice,still,longest={},nil,0,0,0
 for i=1,12 do
  e.line="Line number "..i..", and it is about as long as most of them are."
  o.act=nil;run(W,.4,e)
  run(W,9,e,function()
   if (o.left or 0)>0 and o.act~=last then last=o.act end
   if (o.left or 0)>0 or h.move then still=0 else still=still+1/30;longest=math.max(longest,still) end
  end)
  if o.act then acts[#acts+1]=o.act end
 end
 assert(longest<40,"nobody stands frozen: "..longest)
 assert(#acts>=3 and #acts<=10,"some lines with a move, some without: "..#acts)
 for i=2,#acts do if acts[i]==acts[i-1] then twice=twice+1 end end
 local kinds={};for _,k in ipairs(acts) do kinds[k]=true end
 local n=0;for _ in pairs(kinds) do n=n+1 end
 assert(n>=3 and twice<=1,"not the same move over and over: "..n.." "..twice)
end
-- Nobody talks to the player with a phone at the ear or a shoulder on the wall.
do
 local W=world()
 local h,o=join(W,"Lin","path")
 run(W,3,away)
 W.V:look("ctx",h,"phone");assert(o.state=="cell stand")
 local e=env({o.x+1.4,o.y,o.z+1});run(W,2,e);assert(o.state~="cell stand","the phone goes away")
 local W2=world()
 local j,jo=join(W2,"Julius","doorway")
 run(W2,8,away);assert(jo.state=="Lean")
 local yaw=j.spot.yaw
 local at=env({jo.x+1.8*math.sin(yaw),jo.y,jo.z+1.8*math.cos(yaw)});run(W2,3,at);assert(jo.state=="Lean")
 at.talking,at.open=j.id,true;run(W2,4,at);assert(jo.state~="Lean","comes off the wall to talk")
end

-- Walking into a talk: the one who is closer says so, and then the other one.
do
 local W=world()
 local a,b,ao,bo,c=pair(W,"Gat","Aisha")
 W.V:pair(a,b,c);run(W,8,away);assert(W.V.scene.step=="talk")
 local heard,now={},nil
 run(W,9,env({ao.x-1.5,ao.y,ao.z}),function()
  local s=W.V.saying
  if s and s.text~=now then heard[#heard+1]=s.text end
  now=s and s.text
 end)
 assert(heard[1]=="mid Gat" and heard[2]=="follow Aisha",table.concat(heard,", "))
 for _,t in ipairs(heard) do assert(not t:find("hello"),"that was the hello: "..t) end
end
-- They got to the end of it with the player listening: then one of them notices.
do
 local W=world()
 local a,b,ao,bo,c=pair(W,"Gat","Aisha")
 W.V:pair(a,b,c);W.V.scene.rounds=1
 local at={ao.x-3.6,ao.y,ao.z-1.5}
 local heard,now={},nil
 run(W,40,env(at),function() local s=W.V.saying;if s and s.text~=now then heard[#heard+1]=s.text end;now=s and s.text end)
 local after=0
 for _,t in ipairs(heard) do if t:find("^after ") then after=after+1 end end
 assert(after==1,"one of them says something about it: "..table.concat(heard,", "))
 -- With nobody there, nobody says anything.
 local W2=world();local a2,b2,_,_,c2=pair(W2,"Gat","Aisha");W2.V:pair(a2,b2,c2);W2.V.scene.rounds=1
 run(W2,40,away,function() assert(not W2.V.saying) end)
end

-- Walking off in the middle: said at once and loud enough, and once.
do
 for _,asked in ipairs({true,false}) do
  local W=world()
  local h,o=join(W,"Dex",{x=-757,y=-2.05,z=94,yaw=0})
  run(W,3,away)
  local e=env({-757,-2.05,96});run(W,5,e)
  e.talking,e.open,e.question=h.id,true,asked and "Dex" or nil;run(W,2,e)
  local far=env({-757,-2.05,99.2});far.walked=h.id
  run(W,.2,far)
  local want=asked and "leave Dex" or "walk Dex"
  assert(W.V.saying and W.V.saying.text==want,want.." but "..tostring(W.V.saying and W.V.saying.text))
  far.walked=nil;far.at={-757,-2.05,112}
  local n,now=0,want
  run(W,8,far,function() local s=W.V.saying;if s and s.text~=now then n=n+1 end;now=s and s.text end)
  assert(n==0,"and nothing after it")
  local back,heard=env({-757,-2.05,96}),nil
  run(W,2,back,function() heard=heard or W.V.saying and W.V.saying.text end)
  if asked then assert(heard=="resume Dex",tostring(heard)) end
 end
end

-- The words for it: everybody has them, for somebody new and for a friend, and never the same twice in a row.
do
 local W=require("inner_words")
 local names=require("inner_progress").names
 local Lines=require("inner_walkin")
 for _,n in ipairs(names) do
  for _,kind in ipairs({"mid","follow","after"}) do
   for t=1,2 do assert(#Lines[n][kind][t]>=3,n.." "..kind) end
  end
  local road=require("inner_road_"..n:lower()).talk
  for _,kind in ipairs({"leave","walk"}) do for t=1,2 do assert(#road[kind][t]>=4,n.." "..kind.." "..t) end end
 end
 local seen={}
 local function check(v) if type(v)=="table" then for _,x in pairs(v) do check(x) end else
  assert(#v<=100 and not v:find("[\128-\255]") and not seen[v],v);seen[v]=true end end
 check(Lines)
 assert(W.walkin,"inner_words says them")
end
print("ok  company: no twins, no onlookers, a word from both, and one for walking off")
