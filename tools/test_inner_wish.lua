-- What somebody feels like on the way: a place to go to, trouble to look for, or how to drive. The real ride, no game.
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P,Ride=require("inner_circle"),require("inner_progress"),require("inner_rides")
local Wish,Words=require("inner_wish"),require("inner_wish_words")
local say=require("inner_playa").say
local function world()
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",vk02="unstarted",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true,tss02=true},
  access=true,car=true,seat=true,actorSlot=true,modelSlot=true,unique=true,path=true,partySpace=true,vehicle=9,
  absent={},routes={},guests={},control=true,confirmed=true,driver=true,speed=0,travel=true,here={0,0,0},hour=21,tally={}}
 for _,n in ipairs(P.names) do w.known[n]=true;w.absent[n]=true;w.routes[n]={name="spot",at={0,0,0},pickup={0,0,0}} end
 w.wishes={}
 for kind,list in pairs(Wish.places) do w.wishes[kind]={{name=list[1].nav,at={300,0,0}},{name="far",at={2900,0,0}}} end
 return w
end
-- roll: what the dice say from now on.
local roll
local function ride(name,points)
 roll=.99
 local api={storySeed=31,random=function() return roll end,release=function() end,valid=function() return true end,
  reserve=function() return "id" end,joined=function() return true end,transfer=function() end,farewell=function() end,follow=function() end}
 local s,w=Core.new("t","save",api),world()
 s.words=require("inner_words").new()
 s.data.seen.welcome,s.data.seen.invite=1,1
 if name=="Lin" then s.data.trust=points or 0 else s.data.contacts={[name]=points or 0} end
 if name=="Aisha" then w.vk02="unstarted" end
 Ride.offer(s,w,name);assert(s.phase=="ride_offer",name)
 for _,c in ipairs(Ride.choices(s,w)) do if c[1]==say("accept",s:level(name)) then c[2]();break end end
 w.seated="id";s:step(w,.1,s.token);assert(s.phase=="driving",name)
 return s,w
end
local function go(s,w,seconds,speed,each)
 for _=1,seconds*10 do if speed then w.speed=speed end;if each then each() end;s:step(w,.1,s.token);if s.phase=="idle" then return end end
end
local function choose(s,w,text) for _,c in ipairs(Ride.choices(s,w)) do if c[1]==text then return c[2]() end end error("no answer "..text) end
local function within(list,text) for _,v in ipairs(list) do if v==text then return true end end return false end
-- Until they ask for something. kind: make it that one.
local function asked(s,w,kind)
 roll=0;Wish.force=kind
 for _=1,1300 do
  if s.wish then break end
  if s.rideQ and not s.rideQ.wish and not s.rideQ.done then s.rideQ.done=true end
  go(s,w,.1,15)
 end
 Wish.force=nil;roll=.99
 return s.wish
end

-- Everybody has several things they may feel like, and words for all of it at both ends of the friendship.
for _,name in ipairs(P.names) do
 local n=0
 for kind,weight in pairs(Wish.tastes[name]) do
  n=n+1
  assert(weight>0 and (Wish.places[kind] or Wish.acts[kind]),name.." "..kind)
  local t=Words[name][kind];assert(t,name.." has no words for "..kind)
  for _,key in ipairs({"ask","done"}) do for tier=1,2 do assert(#t[key][tier]>=2,name.." "..kind.." "..key..tier) end end
 end
 assert(n>=4,name.." only knows "..n.." wishes")
 for _,key in ipairs({"no","late"}) do for tier=1,2 do assert(#Words[name][key][tier]>=2,name.." "..key) end end
end
-- Every line fits the box, is there once, and is said nowhere else in the mod.
do
 local seen,count={},0
 local function check(name,where,t)
  if type(t)=="string" then
   count=count+1
   assert(#t<=100 and not t:find("[^\32-\126]") and t:find("[%.%?!]$"),name.." "..where.." "..#t..": "..t)
   assert(not seen[t:lower()],"twice: "..t);seen[t:lower()]=true
   assert(not t:find("Boss") and not t:find("%f[%a]Lin%f[%A]") and not (name=="Gat" and (t:find("Eesh") or t:find("Aisha"))),t)
  else for k,v in pairs(t) do check(name,where.."."..k,v) end end
 end
 for _,name in ipairs(P.names) do check(name,"",Words[name]) end
 assert(count>250,count)
 for _,m in ipairs({"dialogue","talks","tags","spots","calls","ride_words","ride_more","stories","banter","words_julius","words_gat","words_dex","words_troy","words_aisha","words_lin",
  "road_julius","road_gat","road_dex","road_troy","road_aisha","road_lin","job_words","hospital","favors","playa","replay","moments","status","leads"}) do
  local h=assert(io.open("SRTweakMenu/inner_"..m..".lua","rb"),m);local t=h:read("a");h:close()
  for q in t:gmatch('"([^"\n]+)"') do if #q>14 then assert(not seen[q:lower()],m..": "..q) end end
 end
end
-- Whose thing it is: Dex first for the strip club, then Johnny. Lin wants a club, a bar or the Dome.
assert(Wish.tastes.Dex.strip>Wish.tastes.Gat.strip)
for _,n in ipairs({"Julius","Troy","Lin","Aisha"}) do assert(not Wish.tastes[n].strip,n) end
assert(Wish.tastes.Lin.club and Wish.tastes.Lin.bar and Wish.tastes.Lin.show)
assert(Wish.tastes.Dex.slide and Wish.tastes.Dex.crash and Wish.tastes.Dex.fast and Wish.tastes.Gat.cops and Wish.tastes.Gat.gang)
assert(not Wish.tastes.Troy.cops,"he is one")

-- Asked, answered while driving, driven there, gone in, and the ride goes on.
do
 local s,w=ride("Dex",40)
 local q=asked(s,w,"strip")
 assert(q and q.stage=="ask" and q.kind=="strip" and s.phase=="driving" and w.speed==15,"asked at full speed")
 assert(s.elapsed>=45 and s.elapsed<125,"not right away and not at the very end: "..s.elapsed)
 local level=s:level("Dex")
 assert(within(Words.Dex.strip.ask[1],s.rideLine) or within(Words.Dex.strip.ask[2],s.rideLine),s.rideLine)
 local rows=Ride.choices(s,w);assert(rows[1][1]==say("wish_yes",level) and rows[2][1]==say("wish_no",level),"yes or no")
 choose(s,w,say("wish_yes",level))
 assert(s.wish.stage=="go" and s.wish.place.at[1]==300,"the near one, not one across the city")
 local t=Wish.status(s,w);assert(t.goal=="Take Dex to the strip club" and t.key=="strip club",t.goal)
 -- The clock of the ride waits, and a full bar does not end it here.
 local left=Core.duration+(s.extra or 0)-s.elapsed
 s.score=100;go(s,w,40,15)
 assert(s.phase=="driving" and s.wish,"still on the way there")
 assert(math.abs(Core.duration+s.extra-s.elapsed-left)<.2,"the clock waits")
 -- There, but still rolling: nothing. Standing: they go in.
 w.wishNear=true;go(s,w,1,6);assert(s.wish.stage=="go")
 go(s,w,.3,0);assert(s.wish.stage=="inside" and s.wish.loose)
 t=Wish.status(s,w);assert(t.goal=="Go in with Dex" and t.key=="Dex",t.goal)
 -- Nobody in the car now is no reason to call it off.
 w.driver,w.seated,w.car,w.vehicle=false,nil,false,"on foot";go(s,w,20,0)
 assert(s.phase=="driving" and s.wish,"on foot together")
 w.driver,w.seated,w.car,w.vehicle,w.wishBack=true,"id",true,9,true;go(s,w,.2,0)
 assert(not s.wish and s.phase=="driving","and on with it")
 assert(within(Words.Dex.strip.done[1],s.rideLine) or within(Words.Dex.strip.done[2],s.rideLine),tostring(s.rideLine))
 assert(s.data.went.Dex.strip==1,"it is remembered for later")
 local text=s.rideLine;go(s,w,2,15);assert(s.phase=="driving" and s.rideLine==text,"he gets to say it")
 go(s,w,10,15);assert(s.phase=="dropoff","then the full bar counts")
end
do
 local s,w=ride("Dex",40);asked(s,w,"slide");choose(s,w,say("wish_no",s:level("Dex")))
 assert(not asked(s,w),"one wish on a ride")
end
-- No, or no answer: they live with it.
for _,quiet in ipairs({false,true}) do
 local s,w=ride("Lin",40)
 assert(asked(s,w,"bar"))
 local score=s.score
 if quiet then go(s,w,Ride.patience+1,15) else choose(s,w,say("wish_no",s:level("Lin"))) end
 assert(not s.wish and s.phase=="driving" and s.score>=score-6,"no hard feelings")
 if not quiet then assert(within(Words.Lin.no[1],s.rideLine) or within(Words.Lin.no[2],s.rideLine),s.rideLine) end
 assert(not (s.data.went or {}).Lin)
end
-- They had enough of the driving on the way there: the ride ends like any other.
do
 local s,w=ride("Julius",40);asked(s,w,"food");choose(s,w,say("wish_yes",s:level("Julius")))
 s.score,w.impact=1,1;go(s,w,.2,15);assert(not s.wish and (s.out or s.phase=="dropoff"),"no lunch for that")
end
-- Too long on the way: forget it.
do
 local s,w=ride("Troy",40);asked(s,w,"movie");choose(s,w,say("wish_yes",s:level("Troy")))
 for _=1,Wish.patience+5 do s.score=50;go(s,w,1,15) end
 assert(not s.wish and s.phase~="idle","the movie has started without them")
end
-- They get out and the player drives off: that is leaving somebody behind.
do
 local s,w=ride("Gat",40);asked(s,w,"food");choose(s,w,say("wish_yes",s:level("Gat")))
 w.wishNear=true;go(s,w,.3,0);assert(s.wish.stage=="inside")
 w.wishFar,w.seated=true,nil;go(s,w,12,20);assert(s.phase~="driving","left standing there")
end
-- Trouble: whoever they feel like, counted by the game itself, and nobody minds who is after the car meanwhile.
do
 local s,w=ride("Gat",40);w.tally={[0]=10,[1]=20,[2]=5,cops=7}
 w.turf={{name="hood",at={200,0,0},owner=1}}
 local q=asked(s,w,"gang");assert(q and q.foe==1,"whose street is near")
 choose(s,w,say("wish_yes",s:level("Gat")));assert(s.wish.stage=="act" and s.wish.loose)
 local t=Wish.status(s,w);assert(t.goal=="Take out Vice Kings with Gat" and t.key=="Vice Kings" and t.count=="Down  0/"..s.wish.need and not t.timer,t.goal.." "..tostring(t.count))
 w.tally[2]=15;go(s,w,.5,5);assert(s.wish.got==0,"those were Rollerz")
 w.tally[1]=22;go(s,w,.5,5);assert(s.wish.got==2 and Wish.status(s,w).count=="Down  2/"..s.wish.need)
 -- Ten minutes of it, and he is still there (2.6.182: over after 210 seconds, and the ride with it).
 for _=1,60 do s.score=50;go(s,w,10,5) end;assert(s.wish and s.phase=="driving","a fight has no clock")
 -- On foot, a bit apart: he shouts, and waits. In another car together: the ride goes on in that one.
 w.driver,w.seated,w.car,w.vehicle,w.wishFar=false,nil,false,"on foot",true;go(s,w,10,0)
 assert(s.wish and s.phase=="driving" and Wish.status(s,w).goal=="Get back to Gat")
 w.driver,w.seated,w.car,w.vehicle,w.wishFar=true,"id",true,77,false;go(s,w,1,5);assert(s.phase=="driving" and s.vehicle==77,"another car")
 w.tally[1]=20+s.wish.need;go(s,w,.5,5);assert(not s.wish,"that will do")
 assert(within(Words.Gat.gang.done[1],s.rideLine) or within(Words.Gat.gang.done[2],s.rideLine),tostring(s.rideLine))
 assert(s.data.went.Gat.gang==1)
end
do
 local s,w=ride("Dex",40);w.tally={[1]=0};w.turf={}
 assert(not asked(s,w,"gang"),"nobody around to roll on")
end
-- How to drive, for once: what they usually hate costs nothing while it is what they asked for.
do
 local s,w=ride("Dex",40);asked(s,w,"slide");choose(s,w,say("wish_yes",s:level("Dex")))
 local t=Wish.status(s,w);assert(t.goal=="Powerslide for Dex" and t.key=="Powerslide",t.goal)
 -- In short bursts, the way corners come.
 for _=1,4 do w.slide=true;go(s,w,.2,12);w.slide=false;go(s,w,.4,12) end
 assert(not s.wish and s.data.went.Dex.slide==1)
 s,w=ride("Dex",40);asked(s,w,"crash");choose(s,w,say("wish_yes",s:level("Dex")))
 s.score=50;w.impact=1;go(s,w,.2,20);assert(not s.wish and s.score>=50,"he asked for it")
 s,w=ride("Dex",40);asked(s,w,"fast");choose(s,w,say("wish_yes",s:level("Dex")))
 s.score=50;go(s,w,8,33);assert(not s.wish and s.score>=50,"he asked for that, too")
 s,w=ride("Dex",40);asked(s,w,"fast");choose(s,w,say("wish_yes",s:level("Dex")))
 go(s,w,Wish.acts.fast.limit+2,12);assert(not s.wish and s.phase=="driving","never mind, then")
end
-- Only what is open, and only what fits who they are right now.
do
 local s,w=ride("Lin",40)
 w.hour=10
 local open=Wish.open(s,w,"Lin");assert(not open.club and not open.bar and open.food,"ten in the morning")
 w.hour=23;open=Wish.open(s,w,"Lin");assert(open.club and open.bar,"eleven at night")
 w.hour=nil;assert(Wish.open(s,w,"Lin").club,"a clock that cannot be read closes nothing")
 s,w=ride("Aisha",40);assert(Wish.open(s,w,"Aisha").club)
 w.vk02="complete";w.past.vk02=true;open=Wish.open(s,w,"Aisha")
 assert(not open.club and open.movie,"she is supposed to be dead: somewhere dark, not somewhere full")
 w.wishes={};assert(next(Wish.open(s,w,"Aisha"))==nil or not Wish.open(s,w,"Aisha").movie,"no place, no wish")
end
-- Not the same thing twice in a row.
do
 local s,w=ride("Julius",40);s.data.wished={Julius="food"}
 for i=0,19 do roll=i/20;local kind=Wish.pick(s,w,"Julius");assert(kind and kind~="food",tostring(kind)) end
end
-- Real places: the game's own points, apart from each other, and how long they are in there.
for kind,list in pairs(Wish.places) do
 local k=Wish.kinds[kind];assert(k and k.what and k.minutes[1]<=k.minutes[2] and k.minutes[2]<=150,kind)
 for i,v in ipairs(list) do
  assert(type(v.nav)=="string" and #v.at==3,kind)
  for j=1,i-1 do local o=list[j];assert(math.sqrt((o.at[1]-v.at[1])^2+(o.at[3]-v.at[3])^2)>100,kind.." twice") end
 end
end
print("ok  wishes on the way: places, trouble, how to drive; yes, no, too late, left behind")
