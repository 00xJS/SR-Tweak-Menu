-- What somebody feels like while they are out for a ride: a place to go to, trouble to look for, or how to drive.
-- One wish a ride at most, and the player can say no. s.wish says what it is and how far along:
--  ask     it was said, and waits for an answer (s.rideQ)
--  go      on the way there
--  inside  there: both get out, black, a while later, both in the car again
--  act     no place to go to: who to take out, or how to drive
-- The field (inner_wish_field.lua) answers in w: wishes (places by kind), turf (gang corners), hour, tally (what the
-- game counts by gang), wishNear, wishBack, wishFar. loose means nobody has to sit in the car just now.
local P=require("inner_progress")
local Words=require("inner_wish_words")
local W={
 first={45,85},   -- seconds into the ride before they bring it up
 chance={Dex=.75,Gat=.75,Lin=.65,Aisha=.55,Julius=.5,Troy=.5},
 patience=240,    -- seconds to get there
 nudge=20,        -- seconds without the slide, the speed or the crash they asked for
 near=120,far=1300, -- metres: not where the car already is, and not across the whole city
 lost=25,call=5,   -- seconds apart until they give up on the player, and until they shout after them
 joy=15,left=30   -- what it is worth on the bar, and the least that is left of the ride afterwards
}
-- what: what the panel calls it, key: the word that matters. hours: from, to (over midnight). minutes: how much later it
-- is when they come out. heal: it does some good.
W.kinds={
 food={what="Freckle Bitch's",key="Freckle Bitch's",minutes={20,35},heal=true},
 liquor={what="the liquor store",key="liquor store",minutes={8,15}},
 movie={what="the movie theater",key="movie theater",minutes={100,125},hours={11,24}},
 bar={what="the bar",key="bar",minutes={50,80},hours={15,3}},
 strip={what="the strip club",key="strip club",minutes={50,80},hours={13,4}},
 club={what="the nightclub",key="nightclub",minutes={90,140},hours={20,3}},
 show={what="the Ultor Dome",key="Ultor Dome",minutes={110,150},hours={17,23}}
}
-- The game's own points at the curb. Most are where its Escort activity sends the player with a client in the car.
local e,sh="escort_sr_city_$n_","shops_sr_city_$"
W.places={
 food={{nav=e.."food001",at={534,17.9,-1628.3}},{nav=e.."food002",at={-1011.6,-4,-155.5}},
  {nav=e.."food003",at={-968.9,21.4,-1280.4}},{nav=e.."food004",at={668.9,-4,641.7}}},
 liquor={{nav=sh.."apart_liq_out",at={590.9,-4,590.6}},{nav=sh.."condo_liq_out",at={9.3,26.1,-1735.7}},
  {nav=sh.."docks_liq_out",at={-392.2,3.6,1283.3}},{nav=sh.."proj_liq_out",at={316.2,-3.9,-9.4}},
  {nav=sh.."truck_liq_out",at={-246.3,-4,407.6}},{nav=sh.."sr_liquor_out",at={-710.2,-3.8,26.1}}},
 movie={{nav=e.."theater001",at={71.7,-4,-240.7}},{nav=e.."theater002",at={-944.8,23.5,-1699.7}},
  {nav=e.."theater003",at={669,-4,-23.5}},{nav=e.."theater004",at={1.2,-4,1065.4}}},
 strip={{nav=e.."strip_club001",at={406,20.2,-1735.7}},{nav=e.."strip_club002",at={373.6,-3.8,1295}},
  {nav=e.."strip_club003",at={-18.1,-4,-249.8}}},
 -- The bar in the Projects, and the pool hall where the game sends the player to meet Lin.
 bar={{nav="vk_pimp01_L20_car001",at={369.3,-4,-128.1}},{nav="wr06_pool_gps",at={581.8,-4,-606.9}}},
 club={{nav="lc_escort01_pickup_1",at={123.2,-3.9,553.9}},{nav="parking_a$parking026",at={-325.3,29.8,-1583.3}},
  {nav="parking_a$parking009",at={535.4,21.6,-1706.7}}},
 show={{nav="demo_derby_$activate",at={815.4,-3.6,-340.3}}}
}
W.gangs={[0]="Los Carnales","Vice Kings","Rollerz"}
-- No place: need = how many, limit = seconds. goal gets the name.
W.acts={
 -- (2.6.183: a fight has no clock. The 210 seconds ran out while the player was still shooting.)
 gang={goal="Take out %s with %s",need={{3,5},{4,8}},label="Down",loose=true},
 cops={goal="Take out %s with %s",need={{3,6},{4,10}},label="Cops",loose=true},
 slide={goal="Powerslide for %s",key="Powerslide",limit=45,hold=.4,adds=true},
 fast={goal="Go flat out for %s",key="flat out",limit=45,hold=4,speed=30},
 crash={goal="Hit something for %s",key="Hit something",limit=45}
}
-- How much somebody is in the mood for it.
W.tastes={
 Julius={food=4,liquor=4,bar=2,gang=2},
 Gat={gang=5,cops=3,strip=4,food=3,liquor=2,bar=2,slide=2,crash=2,fast=2},
 Dex={strip=6,food=2,liquor=1,bar=2,gang=1,slide=2,fast=2,crash=1},
 Troy={bar=4,food=3,liquor=2,movie=2},
 Lin={club=4,bar=3,show=4,food=1,fast=2,slide=2},
 Aisha={movie=4,food=3,club=3,liquor=1}
}
-- She is supposed to be dead: nowhere with a crowd. And nobody has to say why.
local function hidden(w) return w.vk02=="complete" or type(w.past)=="table" and w.past.vk02==true end
local function fits(w,name,kind)
 if name=="Aisha" and hidden(w) then return kind~="club" end
 return true
end
local function tier(level) return level>=3 and 2 or 1 end
local function dice(s) return (s.api.random or math.random)() end
local function between(s,t) return t[1]+(t[2]-t[1])*dice(s) end
local function open(kind,hour)
 local h=W.kinds[kind].hours
 if not h or not hour then return true end
 if h[1]<h[2] then return hour>=h[1] and hour<h[2] end
 return hour>=h[1] or hour<h[2]
end
local function distance(a,b) return math.sqrt((a[1]-b[1])^2+(a[3]-b[3])^2) end
local function nearest(list,here)
 local best,d
 for _,v in ipairs(list or {}) do
  local e=here and distance(v.at,here) or W.near
  if e>=W.near and e<=W.far and (not d or e<d) then best,d=v,e end
 end
 return best
end
-- What they could ask for here and now: {[kind]=place or true}.
function W.open(s,w,name)
 local out={}
 for kind in pairs(W.tastes[name]) do
  if fits(w,name,kind) then
   if W.kinds[kind] then
    if open(kind,w.hour) then out[kind]=nearest(w.wishes and w.wishes[kind],w.here) end
   elseif kind=="gang" then
    local v=nearest(w.turf,w.here)
    if v and W.gangs[v.owner] and w.tally and w.tally[v.owner] then out[kind]=v end
   elseif kind=="cops" then out[kind]=w.tally and w.tally.cops and true or nil
   else out[kind]=true end
  end
 end
 return out
end
-- Which of them it is. Not what it was the last time.
function W.pick(s,w,name)
 local can,list,sum=W.open(s,w,name),{},0
 for kind in pairs(can) do list[#list+1]=kind end
 table.sort(list)
 local before=(s.data.wished or {})[name]
 if W.force then list=can[W.force] and {W.force} or {}
 elseif #list>1 then for i,k in ipairs(list) do if k==before then table.remove(list,i);break end end end
 for _,k in ipairs(list) do sum=sum+W.tastes[name][k] end
 local n=dice(s)*sum
 for _,k in ipairs(list) do
  n=n-W.tastes[name][k]
  if n<0 then return k,can[k] end
 end
 local k=list[#list]
 return k,k and can[k]
end
local function speak(s,w,key,list)
 local Ride=require("inner_rides")
 local text=Ride.line(s,w,s.rider,"wish."..key..tier(s:level(s.rider)),list[tier(s:level(s.rider))])
 Ride.speak(s,text)
 return text
end
local function close(s,happy)
 local v=s.wish
 s.wish=nil
 if s.rideQ and s.rideQ.wish then s.rideQ=nil end
 if v.stage~="ask" then
  -- The ride is not over the moment they are back in the car.
  local left=require("inner_circle").duration+(s.extra or 0)-s.elapsed
  if left<W.left then s.extra=(s.extra or 0)+W.left-left end
 end
 if happy then
  local went=s.data.went or {};s.data.went=went
  went[s.rider]=went[s.rider] or {}
  went[s.rider][v.kind]=(went[s.rider][v.kind] or 0)+1
  s.score=math.min(100,s.score+W.joy)
 end
end
-- Now and then somebody brings something up. True when they just did.
function W.ask(s,w)
 local L,name=s.lines,s.rider
 if s.wished or s.wish or w.apart or w.cops or w.gang or s.score<20 or not W.tastes[name] then return false end
 L.wishAt=L.wishAt or between(s,W.first)
 if s.elapsed<L.wishAt then return false end
 s.wished=true
 if dice(s)>=(W.chance[name] or .5) then return false end
 local kind,place=W.pick(s,w,name)
 if not kind then return false end
 local text=speak(s,w,kind..".ask",Words[name][kind].ask)
 if not text then return false end
 s.data.wished=s.data.wished or {}
 s.data.wished[name]=kind
 s.wish={kind=kind,stage="ask",time=0,place=type(place)=="table" and place or nil,foe=kind=="gang" and place.owner or kind=="cops" and "cops" or nil}
 local say=require("inner_playa").say
 s.rideQ={wish=true,key="wish."..kind,text=text,at=s.elapsed,level=s:level(name),say={say("wish_yes",s:level(name)),say("wish_no",s:level(name))}}
 L.next=s.elapsed+18
 return true
end
-- The answer. yes=nil: none came.
function W.answer(s,w,yes)
 local v,q=s.wish,s.rideQ
 if not v or v.stage~="ask" then return end
 if q then q.done=true end
 if not yes then
  local text=speak(s,w,"no",Words[s.rider].no)
  close(s);s.score=math.max(1,s.score-3)
  return text
 end
 v.time,s.rideQ,s.rideLine=0,nil,nil
 local act=W.acts[v.kind]
 v.stage=act and "act" or "go"
 if act then
  v.loose=act.loose
  if act.need then v.need,v.got,v.from=math.floor(between(s,act.need[tier(s:level(s.rider))])+.5),0,w.tally and w.tally[v.foe] or 0 end
  v.hit=w.impact
 else v.minutes=math.floor(between(s,W.kinds[v.kind].minutes)+.5) end
 return true
end
-- True while the way they are driven is what they asked for.
function W.wild(s) local v=s.wish;return v~=nil and v.stage=="act" end
-- One step of it. True: the ride itself has nothing to add (nobody is in the car).
function W.step(s,w,dt)
 local v=s.wish
 if not v then return end
 local name=s.rider
 v.time=v.time+dt
 if v.stage=="ask" then return end
 s.extra=(s.extra or 0)+dt
 local together=w.driver and w.seated==s.owned and not w.apart
 if v.loose then
  v.away=not together and w.wishFar and (v.away or 0)+dt or 0
  if v.away>=W.call and not v.called and v.need then
   v.called=true
   local Ride=require("inner_rides")
   Ride.speak(s,require("inner_homie").line(s,w,name,"far"))
  elseif v.away==0 then v.called=nil end
  if v.away>(v.need and W.lost or 8) then s:signal(s.token,"abandoned");return true end
  -- Whatever the two of them drive now is the car of this ride.
  if together and w.vehicle then s.vehicle=w.vehicle end
 end
 local function give()
  speak(s,w,"late",Words[name].late);close(s)
  return not together
 end
 if v.stage=="go" then
  if w.wishNear and (w.speed or 0)<.5 and w.control and not w.cops and not w.gang then v.stage,v.time,v.loose="inside",0,true
  elseif v.time>W.patience then return give() end
  return
 end
 local function done()
  local kind=v.kind
  close(s,true)
  s.impact,s.hurt=w.impact,w.hurt
  speak(s,w,kind..".done",Words[name][kind].done)
  require("inner_cruise").been(s,kind)
  -- They get to say that before a full bar ends the ride.
  if s.lines then s.lines.hold=(s.lineUntil or s.elapsed)+1;s.lines.next=s.lines.hold+12 end
 end
 if v.stage=="inside" then
  if together then
   if w.vehicle then s.vehicle=w.vehicle end
   if w.wishBack then done();return end
  end
  if v.time>120 then return give() end
  return not together
 end
 local act=W.acts[v.kind]
 if act.need then
  local n=w.tally and w.tally[v.foe]
  if n then v.got=math.max(v.got,n-v.from) end
  if v.got>=v.need and together then done();return end
 elseif v.kind=="crash" then
  if w.impact and w.impact~=v.hit then done();return end
 else
  local good=w.control and together and (v.kind=="slide" and w.slide or v.kind=="fast" and (w.speed or 0)>=act.speed)
  -- (corners are short: slides add up)
  v.held=good and (v.held or 0)+dt or act.adds and v.held or 0
  if v.held>=act.hold then done();return end
 end
 -- They wait, and say so.
 local list=not act.need and v.time>=W.nudge and not v.nudged and require("inner_cruise_more")[name].nudge
 if list then v.nudged=true;speak(s,w,"nudge",list) end
 if act.limit and v.time>act.limit and not (v.got and v.got>=v.need) then return give() end
 return not together
end
-- What the panel asks for, or nil while the ride's own panel says it all.
function W.status(s,w)
 local v,name=s.wish,s.rider
 if not v or v.stage=="ask" then return end
 local part=(s.score or 0)/100
 if v.stage=="go" then
  local k=W.kinds[v.kind]
  if w and w.cops then return {goal="Lose the cops first",key="cops",part=part} end
  return {goal="Take "..name.." to "..k.what,key=k.key,part=part}
 end
 if v.stage=="inside" then
  if v.back then return {goal="Get back in the car with "..name,key=name,part=part} end
  return {goal="Go in with "..name,key=name,part=part}
 end
 local act=W.acts[v.kind]
 if act.need then
  if v.got>=v.need then return {goal="Get back in the car with "..name,key=name,part=part} end
  if (v.away or 0)>=W.call then return {goal="Get back to "..name,key=name,part=part,count=act.label.."  "..v.got.."/"..v.need} end
  local who=v.foe=="cops" and "cops" or W.gangs[v.foe]
  return {goal=act.goal:format(who,name),key=who,part=part,count=act.label.."  "..v.got.."/"..v.need}
 end
 return {goal=act.goal:format(name),key=act.key,part=part,timer=require("inner_screen").clock(act.limit-v.time)}
end
return W
