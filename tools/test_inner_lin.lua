package.path="SRTweakMenu/?.lua;"..package.path
local C=require("inner_circle")
local P=require("inner_progress")
local L=require("inner_lin")
local owned=0
local api={reserve=function(id) owned=owned+1;return id end,
 release=function() owned=owned-1 end,valid=function() return true end}
local function setup()
 local s=C.new("demo","campaign",api)
 local w={known={Julius=true,Lin=true},julius=true,arrested=false,epilogue=false,free=true,single=true,replay=false,forced=false,tss01="complete",
  wr06="unstarted",wr07="unstarted",linIntroduced=true,shopOpen=true,rollerzShop=true,access=true,
  car=true,vehicle="slow",seat=true,paintable=true,rims=true,atShop=true,actorSlot=true,
  modelSlot=true,partySpace=true,unique=true,path=true,control=true}
 s:sync(w)
 assert(not L.offer(s,w))
 w.wr01="complete"
 assert(L.offer(s,w))
 local t=s.token
 assert(L.act(s,w,t,"ask"))
 assert(L.act(s,w,t,"accept"))
 assert(L.act(s,w,t,"arrive"))
 w.cost,w.paintDone,w.rimsDone=50,true,true
 L.act(s,w,t,"checkout")
 assert(s.phase=="rim_shop" and not s.owned)
 w.cost=0
 L.act(s,w,t,"checkout")
 assert(s.phase=="rim_pickup")
 L.step(s,w,t,1)
 assert(s.rim.time==0)
 w.atDome,w.driver,w.seated=true,true,s.owned
 L.step(s,w,t,0)
 assert(s.phase=="rim_drive")
 return s,w,t
end
for _,fps in ipairs({1,15,120}) do
 for _,speed in ipairs({0,11,18}) do
  local s,w,t=setup()
  w.paused=true
  L.step(s,w,t,1)
  assert(s.rim.time==0)
  w.paused=false
  w.speed=speed
  for i=1,180*fps do L.step(s,w,t,1/fps) end
  assert(s.phase=="rim_drop")
  w.speed=0
  assert(L.step(s,w,t,0))
  assert(s.data.trust==(speed==0 and 6 or 18))
  assert(s.data.rimEnding==(speed==0 and "mocked" or "impressed"))
  assert(not L.step(s,w,t,0) and not L.offer(s,w) and owned==0)
 end
end
for _,event in ipairs({"hospital","arrest","cancel","abort","wr06","car","impact"}) do
 local s,w,t=setup()
 w.speed=17
 if event=="wr06" then P.start(s,w,"wr06")
 elseif event=="car" then w.vehicle="different";L.step(s,w,t,1)
 elseif event=="impact" then
  for i=1,30 do L.step(s,w,t,1) end
  local before=s.rim.score
  w.impact=1;L.step(s,w,t,1);L.step(s,w,t,1)
  assert(s.rim.score>before-10 and s.rim.score<before-8)
  s:stop("test")
 else
  s:signal(t,"failure");s:signal(t,event);s:signal(t,event)
  w.confirmed=true;s:step(w,0,t)
  if event=="hospital" or event=="arrest" then assert(s.data.seen[event]==1 and not s.data.seen.failure) end
 end
 assert(owned==0 and not s.data.awards.rim)
end
local variants={}
for i,trust in ipairs({0,30,75,100}) do
 local s=C.new("voice","campaign",api)
 s.data.trust=trust
 s.data.finale=i==4
 for _,event in ipairs({"hospital","arrest","failure","success","abandoned"}) do
  for n=1,2 do
   local text=L.voice(s,event,n)
   assert(text and not variants[text])
   variants[text]=true
  end
 end
end
-- What the player says to get to it sounds like the player: next to nothing at first, more to a friend.
do
 local say=require("inner_playa").say
 local seen={}
 for level,most in ipairs({3,6,14,99}) do
  local t=say("rim_ask",level);assert(t and not seen[t] and select(2,t:gsub("%S+",""))<=most and #t<=70,level.." "..tostring(t));seen[t]=true
 end
 local f=io.open("SRTweakMenu/inner_field.lua","rb");local t=f:read("a");f:close()
 assert(t:find('say("rim_ask",',1,true) and not t:find("Tell me about that guy",1,true))
end
print("IC Lin: both endings, timing, custody, impacts, release, 40 outcome lines OK")
local demo,fixture=setup()
demo:stop("reset")
fixture.car=true
local function click(label)
 local actions={}
 require("inner_rim_menu").rows(demo,fixture,function(name,fn) actions[name]=fn end,{{}})
 assert(actions[label],label)
 actions[label]()
end
assert(L.offer(demo,fixture))
click("Free?")
click("Where?")
click("Simulate Bringing Sports Car")
click("Purple Paint (Demo)")
click("Chrome Rims (Demo)")
click("Nitrous (Demo)")
click("Confirm Changes")
click("Simulate Ultor Dome Pickup")
for i=1,6 do click("30s at 40 mph") end
click("Park by the Ultor Dome")
assert(demo.data.rimEnding=="impressed" and owned==0)
