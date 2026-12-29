-- CRUISIN' with any of the six. The outing itself is inner_circle's: offer, pickup, driving,
-- dropoff. Here is what makes each of them different: where they wait, what they like behind the
-- wheel, what they say on the way, and how it ends. rider on the session says whose ride it is.
local P=require("inner_progress")
local F=require("inner_facts")
-- rest, sulk: seconds of play before the same person can be asked again, for a ride or a favor.
-- gap: how long after they got out they write about it.
local R={rest=900,sulk=1200,near=8,cruise=6,gap={10,30}}
-- What a ride is worth when it is over: everything they wanted, most of it, not much of it, nothing.
local HALF,TRUST,PART=50,10,5
local said=require("inner_ride_words")
local more=require("inner_ride_more")
local Status=require("inner_status")
local Spots=require("inner_spots")
local Wish=require("inner_wish")
local Radio=require("inner_radio")
-- per second: like(speed,world). hit: score for a crash. still: {seconds, per second}. fast: what
-- they would call fast. shot, kill: the player shoots, and somebody drops. bored: {seconds, per second} when
-- nothing happens for that long. ped: the car hit somebody walking. limit: {speed, seconds}: a burst up to that
-- long is let go, after that every second over it costs.
local function band(rate,low,high) return function(v) return v>=low and v<=high and rate or 0 end end
R.tastes={
 Lin={where="the Ultor Dome",ped=-4,hit=-7,still={6,-.55},fast=22,up=1.22,
  like=function(v,w) return v>=5 and .23+math.min(v,24)*.008+(w.sports and .04 or 0) or 0 end},
 Gat={where="the church",ped=2,hit=1.75,rest=4,still={4,-.8},fast=22,cops=.1,gang=.1,shot=.3,kill=1.5,bored={22,-.4},
  like=function(v) return v>=5 and .18+math.min(v,28)*.009 or 0 end},
 Julius={where="the church",ped=-12,limit={24,6},hit=-10,still={10,-.2},fast=24,cops=-.5,gang=-.5,
  like=function(v) return v>=8 and v<=24 and .42 or 0 end},
 Dex={where="the church",ped=-7,limit={27,8},hit=-8,still={10,-.2},fast=22,cops=-.6,gang=-.2,like=band(.38,6,27)},
 Troy={where="the church",ped=-10,limit={23,6},hit=-8,still={10,-.2},fast=22,cops=-1,gang=-1,
  like=function(v) return v>=6 and v<=23 and .4 or 0 end},
 Aisha={where="the side of the church",ped=-10,limit={23,6},hit=-9,still={10,-.2},fast=20,cops=-.4,gang=-.4,like=band(.4,5,23)}
}
local Cruise,Town=require("inner_cruise"),require("inner_town")
local roads={}
for _,n in ipairs(P.names) do roads[n]=require("inner_road_"..n:lower()).ride end
local files={}
for _,n in ipairs(P.names) do files[n]=require("inner_words_"..n:lower()).ride end
local function tier(level) return level>=3 and 2 or 1 end
-- More of the same (inner_cruise_more.lua), put behind what is there. Once, however often this file is loaded.
for n,extra in pairs(require("inner_cruise_more")) do
 local function add(list,from)
  if list[#list]~=from[#from] then for _,text in ipairs(from) do list[#list+1]=text end end
 end
 for level=1,4 do add(files[n].start[level],extra.start[tier(level)]) end
 for i=1,2 do add(said[n].full[i],extra.full[i]);add(said[n].home[i],extra.home[i]) end
end
local function words(s) s.words=s.words or require("inner_words").new();return s.words end
-- Nothing is said twice on the same way. nil: all of it was said already.
local function line(s,w,name,key,list)
 local W=words(s)
 W:now(s,w)
 for _=1,list and #list or 1 do
  local text=W:turn("ride."..key.."."..name,name,list)
  if not text then return end
  if not s.heard then return text end
  if not s.heard[text] then s.heard[text]=true;return text end
 end
end
local function write(s,who,id,text,contact)
 s.data.seen[id]=(s.data.seen[id] or 0)+1
 -- Said in person, it is no text on the phone.
 table.insert(s.data.history,{who=who,id=id,text=text,channel=s.face and "in person" or nil,attempt=s.token,contact=contact})
 return text
end
-- The special favors (inner_jobs) speak and write the same way.
R.line,R.write=line,write
local function clock(s) return s.data.clock or 0 end
-- A ride and a favor share one wait: either way they were just out with the player.
-- What it is about: they had a good time and there is work to do (out), or they did not (sour).
local function later(s,name,seconds)
 s.data.restKind=s.data.restKind or {}
 s.data.restKind[name]=seconds<=R.rest and "out" or "sour"
 for _,key in ipairs({"rideNext","jobNext"}) do
  s.data[key]=s.data[key] or {}
  s.data[key][name]=math.max(s.data[key][name] or 0,clock(s)+seconds)
 end
end
R.later=later
-- A text about the time spent does not come the moment the door closes. One at a time; it is kept
-- in the save, so it also arrives after loading.
function R.mail(s,who,id,text,wait)
 if not text then return end
 local roll=(s.api.random or math.random)()
 local box=s.data.mail or {}
 s.data.mail=box
 box[#box+1]={at=clock(s)+(wait or 0)+R.gap[1]+(R.gap[2]-R.gap[1])*roll,who=who,id=id,text=text,attempt=s.token}
end
-- What somebody can just as well say to the player's face.
R.aloud={out=true,brief=true,after=true,task=true,lead=true,theft=true}
R.talkRange=3.65   -- metres: this near they say it. In the same building, further off, it waits.
-- True when one arrived.
function R.post(s,w)
 local box=s.data.mail
 -- Whichever is due first, whatever order they were written in.
 local i=1
 for j=2,box and #box or 0 do if box[j].at<box[i].at then i=j end end
 local m=box and box[i]
 if not m or s.phase~="idle" or s.result or clock(s)<m.at then return false end
 -- (w.close: how far off the ones are who are around right now, inner_field)
 local near=w.close and w.close[m.who]
 local face=require("inner_street").near(w,m.who) and s.api.say and not m.gift and not m.bed
 if (w.blockedTalk or {})[m.who] or near and near<=R.talkRange and not face then m.at=clock(s)+20;return false end
 table.remove(box,i)
 if #box==0 then s.data.mail=nil end
 if not P.allowed(s,w,m.who) or not F.fits(w,m.who,m.text) then return false end
 s.data.seen[m.id]=(s.data.seen[m.id] or 0)+1
 table.insert(s.data.history,{who=m.who,id=m.id,text=m.text,attempt=m.attempt,read=face and true or nil,channel=face and "in person" or nil})
 if face then s.data.history[#s.data.history].saidHere=true;s.api.say(m.who,m.text) end
 if m.gift then require("inner_gifts").hand(s,m.who,m.gift) end
 if m.bed then s.data.bed={who=m.who,till=clock(s)+require("inner_hospital").wait} end
 return true
end

function R.clear(s)
 s.out,s.back,s.shopBack,s.hits,s.heard=nil,nil,nil,0,nil
 s.rider,s.guest,s.withGuest,s.walkOut,s.named,s.asked,s.face=nil,nil,nil,nil,nil,nil,nil
 s.rideQ,s.rideLine,s.lineUntil,s.lines,s.job,s.ending=nil,nil,nil,nil,nil,nil
 s.spot,s.drop,s.bed=nil,nil,nil
 s.wish,s.wished,s.extra=nil,nil,nil
end
-- Rides are for people who can be out on the street.
function R.allowed(s,w,name) return P.present(s,w,name) end
function R.ready(s,w,name)
 if not (w.access and w.car and w.seat and w.partySpace and w.vehicle) then return false end
 if w.guests and w.guests[name] then return true end
 if not (w.actorSlot and w.modelSlot) then return false end
 if w.routes then return w.routes[name]~=nil and w.absent~=nil and w.absent[name]==true end
 return name=="Lin" and w.unique and w.path and true or false
end
-- Whether the row is worth showing at all.
function R.open(s,w,name)
 if not require("inner_progress").work(w,name) then return false end
 return s.phase=="idle" and not s.result and not s.task and R.allowed(s,w,name) and w.access==true and w.car==true
  and (w.routes~=nil and w.routes[name]~=nil or w.guests~=nil and w.guests[name]~=nil)
end
-- What the place is called where they wait, or where they want to go now.
function R.where(s)
 local v=(s.phase=="driving" or s.phase=="dropoff") and s.drop or s.phase~="driving" and s.phase~="dropoff" and s.spot
 return v and v.where or R.tastes[s.rider or "Lin"].where
end
local function dice(s) return function() return (s.api.random or math.random)() end end
-- Where they want to be let out. Mostly where they live; sometimes somewhere of their own.
local function homeward(s,w,key,list)
 local name=s.rider
 local level=s:level(name)
 s.drop=Spots.pick(w.spots,name,nil,Spots.dropChance(name),dice(s),"drop",w)
 -- The first good one with her leads straight on to Rim Jobs from the Dome.
 if s.drop and name=="Lin" and key=="full" and not s.data.awards.dome then s.drop=nil end
 -- They were just there.
 if s.drop and (s.spot and s.drop.nav==s.spot.nav or s.withGuest and s.drop.where=="the church") then s.drop=nil end
 if s.drop then R.speak(s,line(s,w,name,"drop."..s.drop.nav..tier(level),Spots.words(s.drop,"drop",level)))
 else R.speak(s,line(s,w,name,key,list)) end
end
function R.ask(s,name) return files[name].ask[s:level(name)] end
-- The player asks. face: standing in front of them.
-- The player asked, and they can't: in their own words (inner_status.lua).
function R.decline(s,w,name,face,kind,ask)
 s.face=face or nil
 write(s,"Playa",ask and "job.ask" or "ride.ask",ask or files[name].ask[s:level(name)],name)
 local text=write(s,name,"status."..name.."."..kind,Status.line(s,w,name,kind,kind=="rest" and files[name].no[s:level(name)]))
 s.face=nil
 return text
end
-- Calling it off is said, too. In the car they get out there and then.
function R.quit(s,w,name)
 local driving=s.phase=="driving" or s.phase=="dropoff"
 -- A job that is under way is given up. Before that, and on the way home, it is just the ride.
 local how=not driving and "calloff" or s.job and s.job.stage~="home" and "scrap" or "letout"
 local token,label=s.token,require("inner_playa").say(how,s:level(name))
 return {label,function()
  if token~=s.token then return "Expired choice" end
  s.face=driving or nil
  write(s,"Playa","ride.off",label,name)
  local text=driving and Status.line(s,w,name,how) or line(s,w,name,"decline.later",require("inner_road_"..name:lower()).talk.later[tier(s:level(name))])
  if text then write(s,name,"ride."..name..".off",text) end
  if s.job and s.job.failed then require("inner_jobs").broken(s)
  elseif s.phase=="driving" and not s.job then require("inner_trust").lose(s,name,"mild") end
  require("inner_late").cool(s,name)
  if not driving and s.owned and s.api.cancelWaiting then s.api.cancelWaiting(s.owned) end
  s:stop("called off")
  return text or "Done"
 end}
end
function R.offer(s,w,name,face)
 local reason=require("inner_late").noRide(s,w,name)
 if reason then return reason end
 if s.phase~="idle" or s.result or not R.allowed(s,w,name) then return Status.line(s,w,name,"away") end
 if not R.ready(s,w,name) then
  local gone=w.absent and w.absent[name]==false and not (w.guests and w.guests[name])
  return R.decline(s,w,name,face,not gone and not w.partySpace and "full" or "away")
 end
 local level,file=s:level(name),files[name]
 local refuse=((s.data.rideNext or {})[name] or 0)>clock(s)
 local key=refuse and "no" or (face or w.guests and w.guests[name]) and "yes" or "text"
 -- By phone they may be somewhere else than at the church.
 local spot=key=="text" and not (w.guests and w.guests[name]) and Spots.pick(w.spots,name,w.here,Spots.chance,dice(s),"come",w) or nil
 -- Just back from the last one: there is work to be done, or there is not.
 if refuse and (s.data.restKind or {})[name]~="sour" and (s.data.restKind or {})[name]~="asked" then
  return R.decline(s,w,name,face,(s.api.random or math.random)()<.75 and Status.left(w) or "rest")
 end
 local text=line(s,w,name,spot and "come."..spot.nav..tier(level) or key..level,spot and Spots.words(spot,"come",level) or file[key][level])
 if not text then return R.decline(s,w,name,face,"away") end
 s:begin("ride_offer")
 s.spot=spot
 s.rider,s.named,s.face=name,true,face or nil
 write(s,"Playa","ride.ask",file.ask[level],name)
 write(s,name,"ride."..name.."."..key,text)
 if refuse then s:stop("not now") end
 return text
end
-- What the player can say or do: {label, run} rows, and whose page it is.
-- What waits for an answer now, at any speed. They wait for it a while, and then they take it for a no. Only a question
-- that wants a snap answer (quick in inner_words_*.lua) shows its clock: then there is also how much time is left, 0 to 1.
R.patience=25
R.quick=12
function R.window(s)
 local q=s.rideQ
 if q then
  if q.done then return end
  if q.left then return q,math.max(0,q.left/R.quick) end
  if q.at and s.elapsed-q.at<R.patience then return q end
 end
end
-- Agreed: "on my way" is for the phone.
function R.yes(s,level,w)
 if not s.face and w and w.hasRide~=nil then
  if not w.hasRide then return ({"I'll find one.","I'll find a car.","Give me a minute to get us a car.","I'll get us some wheels. You pick the music."})[level] end
  return ({"Got wheels.","I got a ride.","I got a car. Where do I pull up?","I've got the car. You got anywhere in mind?"})[level]
 end
 return require("inner_playa").say(s.face and "accept_here" or "accept",level) end
function R.choices(s,w)
 if s.job then return require("inner_jobs").choices(s,w) end
 local name=s.rider
 local level,token=s:level(name),s.token
 local say=require("inner_playa").say
 local function add(list,label,fn)
  list[#list+1]={label,function()
   if token~=s.token or not R.allowed(s,w,name) then return "Expired choice" end
   return fn()
  end}
 end
 local list={}
 if s.phase=="ride_offer" then
  local yes=R.yes(s,level,w)

  add(list,yes,function()
   if s.phase~="ride_offer" then return "Expired choice" end
   write(s,"Playa",s.face and "ride.here" or "ride.accept",yes,name)
   s:reserve(w,"ride")
   if s.phase=="pickup" then
    local offer=require("inner_keys").invite(s,w,name)
    if offer then return write(s,name,"ride.keys",offer) end
   end
   if s.phase=="pickup" and not s.face and w.hasRide==false then
    return write(s,name,"ride.wheels",require("inner_street").wheels(s,name))
   end
  end)
  if not s.asked then add(list,say("details",level,name),function()
   if s.phase~="ride_offer" or s.asked then return "Expired choice" end
   s.asked=true
   write(s,"Playa","ride.what",say("details",level,name),name)
   local text=line(s,w,name,"details"..level,files[name].details[level])
   return text and write(s,name,"ride."..name..".details",text)
  end) end
  add(list,say("later",level),function()
   if s.phase~="ride_offer" then return "Expired choice" end
   write(s,"Playa","ride.later",say("later",level),name)
   local wait=name=="Gat" or name=="Lin" or name=="Dex"
   if wait then s.data.rideNext=s.data.rideNext or {};s.data.rideNext[name]=clock(s)+120
   s.data.restKind=s.data.restKind or {};s.data.restKind[name]="asked" end
   local kind="later"
   local t=line(s,w,name,"decline."..kind,require("inner_road_"..name:lower()).talk[kind][tier(level)])
   if t then write(s,name,"ride."..name..".later",t) end
   s:stop("deferred")
   return t
  end)
  return list,name
 end
 local q=s.rideQ
 if q and q.wish and R.window(s) then
  for i,label in ipairs(q.say) do add(list,label,function()
   if s.phase~="driving" or s.rideQ~=q or q.done or not R.window(s) then return "Expired choice" end
   local text=Wish.answer(s,w,i==1)
   return type(text)=="string" and text or nil
  end) end
 elseif q and q.yarn and R.window(s) then
  for i=1,3 do add(list,i==3 and "Stay Quiet" or q.say[i],function()
   if s.phase~="driving" or s.rideQ~=q or s.out or w.apart or q.done or not R.window(s) then return "Expired choice" end
   return Cruise.answer(s,w,i<3 and i or nil)
  end) end
 elseif q and R.window(s) then
  for i=1,4 do
   add(list,i==4 and "Stay Quiet" or q.say[i],function()
    if s.phase~="driving" or s.rideQ~=q or s.out or w.apart or q.done or not R.window(s) then return "Expired choice" end
    q.done=true
    s.choice=i==4 and "quiet" or "talk"
    local text=words(s):settle(s,w,name,q.key,q.level,i,"in the car")
    if text then
     R.speak(s,text)
     s.score=math.min(100,s.score+(i==4 and 0 or i==q.sore and -25 or i==q.best and 6 or 2))
     -- Hurt: nobody makes small talk after that.
     if i==q.sore and s.lines then s.lines.next=s.elapsed+40 end
    end
    return text
   end)
  end
 end
 list[#list+1]=R.quit(s,w,name)
 return list,name.." | Ride"
end
-- Said in the car: on the screen for a moment, never in the phone.
function R.speak(s,text)
 if not text then return end
 s.rideLine,s.lineUntil=text,(s.elapsed or 0)+1.8+#text*.055
end
function R.start(s,w)
 s.heard={}
 if s.job then return require("inner_jobs").start(s,w) end
 if s.bed then return require("inner_hospital").start(s,w) end
 s.impact,s.hurt=w.impact,w.hurt
 s.lines={next=14,event={}}
 local car=w.ride
 if car then
 -- Theirs, and driven by the player: with a key of their own (all the way up), or just taken.
  local mine=car.own==s.rider and (s:level(s.rider)>=4 and "own" or "taken")
  local tag=mine or car.kind=="odd" and "odd" or car.value=="high" and "high" or car.value=="low" and "low" or car.kind
  local group=roads[s.rider].car[tag]
  if tag=="own" then s.score=math.min(100,s.score+3) end
  if group and (tag=="taken" or (s.api.random or math.random)()<.5) then
   R.speak(s,line(s,w,s.rider,"car."..tag,group[tag=="taken" and 1 or tier(s:level(s.rider))]));return end
 end
 R.speak(s,line(s,w,s.rider,"start"..s:level(s.rider),files[s.rider].start[s:level(s.rider)]))
end
-- One second-by-second step of the ride: score, bonus, question, chatter.
function R.drive(s,w,dt)
 local name=s.rider
 local t=R.tastes[name]
 local v=w.speed
 s.lines=s.lines or {next=14,event={}}
 local L=s.lines
 s.elapsed=s.elapsed+dt
 Radio.sense(s,w,dt)
 Town.sense(L,w,dt)
 s.stopped=v<1 and not w.apart and s.stopped+dt or 0
 if s.out then
  if s.stopped>=.65 and not w.apart then R.finish(s,w)
  elseif not L.reminded and s.elapsed-L.requested>12 then
   L.reminded=true
   R.speak(s,line(s,w,name,"wait",roads[name].wait[tier(s:level(name))]))
  end
  return
 end
 -- The player got out, and the player is back.
 if not s.rideLine or s.elapsed>=(s.lineUntil or 0) then
  if w.apart and not L.apart and s.elapsed>=(L.outAt or 0) then
   L.apart,L.outAt=true,s.elapsed+40
   R.speak(s,line(s,w,name,"out",said[name].out[tier(s:level(name))]))
  end
 end
 if L.apart and not w.apart then
  L.apart=nil
  R.speak(s,line(s,w,name,"inn",said[name].inn[tier(s:level(name))]))
 end
 if w.war and not w.apart and not w.phone and s.elapsed>=8 and (not s.rideLine or s.elapsed>=(s.lineUntil or 0)) and not (s.rideQ and not s.rideQ.done) then
  local text=Town.fight(s,w,name,L)
  if text then R.speak(s,text) end
 end
 s.pausePoint=s.elapsed>=15 and v<3 and not w.apart
 local q=s.rideQ
 if q and w.phone then q.at=q.at+dt
 elseif q and q.left and not q.done and not w.apart and w.control then
  q.left=q.left-dt
 end
 if q and not q.done and not w.apart and w.control then
  if q.wish then if s.elapsed-q.at>=R.patience then Wish.answer(s,w) end
  elseif q.yarn then if s.elapsed-q.at>=R.patience then Cruise.answer(s,w) end
  elseif q.left and q.left<=0 or not q.left and s.elapsed-q.at>=R.patience then
   q.done,s.choice=true,"quiet"
   R.speak(s,words(s):settle(s,w,name,q.key,q.level,4,"in the car",true))
  end
 end
 if s.wish and not s.wish.loose then Wish.step(s,w,dt) end
 -- What they asked for themselves costs nothing while it lasts.
 local wild=Wish.wild(s)
 local waiting=q and not q.done and s.stopped<R.patience
 local trained=name=="Aisha" and ((s.data.outDone or {}).lessons or 0)>=3
 local rate=w.control and not w.apart and (trained and v>=20 and .51 or t.like(v,w)) or 0
 if not w.apart and not wild then
  if w.cops then rate=rate+(t.cops or 0) end
  if w.gang then rate=rate+(t.gang or 0) end
 end
 if s.stopped>t.still[1] and not waiting then rate=t.still[2] end
 -- Too fast for them: a burst is fine, a habit is not.
 -- With cruise control on, a steady speed a little above it counts as calm driving.
 if t.limit and not trained and not w.apart and not wild then
  local limit=t.limit[1]+(w.cruise and R.cruise or 0)
  if w.cruise and v<=limit then rate=math.max(rate,.25) end
  L.over=math.max(0,(L.over or 0)+(v>limit and dt or -2*dt))
  if v>limit and L.over>t.limit[2] then rate=-.8;L.over=math.min(L.over,t.limit[2]+3) end
 end
 -- Somebody new is after the car: that costs once, and the time it lasts costs too.
 local chased=w.cops and not L.copsNow and "cops" or w.gang and not L.gangNow and "gang"
 L.copsNow,L.gangNow=w.cops,w.gang
 if chased and (t[chased] or 0)<0 and not wild then s.score=s.score-4 end
 local hit=w.impact and w.impact~=s.impact
 if hit then
  s.impact=w.impact
  hit=s.elapsed>=(L.hitAt or -99)+2
  if hit then
   L.hitAt=s.elapsed
   s.hits=(s.hits or 0)+1
   -- The first one costs half. From the third on it is a habit. Johnny never gets enough of it.
   if not wild then s.score=s.score+(t.hit>0 and t.hit or s.hits>2 and math.min(-7,t.hit) or s.hits==1 and t.hit/2 or t.hit) end
  end
 end
 local ped=w.hurt and w.hurt~=s.hurt
 if ped then
  s.hurt=w.hurt
  ped=s.elapsed>=(L.pedAt or -99)+2
  if ped then L.pedAt=s.elapsed;if not wild then s.score=s.score+t.ped end end
 end
 -- The game's own counters: shots fired, and everybody the player put down.
 local c=w.counts or {}
 local shots=L.shots and c.shots and c.shots-L.shots or 0
 local kills=L.kills and c.kills and c.kills-L.kills or 0
 L.shots,L.kills=c.shots,c.kills
 if t.shot and shots>0 and shots<100 then s.score=s.score+math.min(shots,5)*t.shot end
 if t.kill and kills>0 and kills<100 then s.score=s.score+math.min(kills,3)*t.kill end
 local flash=s.flash or 0
 local bonus=require("inner_drive").tick(s,w,dt,name,s.api.random,v,trained)
 local slid=(s.flash or 0)>flash and (s.bonus or ""):find("Powerslide")~=nil
 if t.bored then
  local fun=hit or ped or shots>0 or kills>0 or w.cops or w.gang or v>=t.fast or bonus>0 or w.apart or v<3
  L.dull=fun and 0 or (L.dull or 0)+dt
  if L.dull>t.bored[1] then rate=t.bored[2] end
 end
 if wild then rate,bonus=math.max(0,rate),math.max(0,bonus) end
 s.score=math.max(0,math.min(100,s.score+rate*dt*(rate>0 and t.up or 1)+bonus))
 -- What is worth a word right now, most urgent first.
 L.fast=v>=t.fast and (L.fast or 0)+dt or 0
 L.slow=v<3 and not waiting and not w.apart and (L.slow or 0)+dt or 0
 local busy=s.rideLine and s.elapsed<(s.lineUntil or 0)
 if not busy then s.rideLine=nil end
 local level=s:level(name)
 local file=files[name]
 local road=roads[name]
 local function say(key)
  L.next=s.elapsed+15
  R.speak(s,line(s,w,name,"road."..key,road[key][tier(level)]))
 end
 -- All of it or none of it: the clock stops there and they want to go back.
 if s.score<=0 and not w.apart then
  s.wish=nil
  local roll=(s.api.random or math.random)()
  s.rideQ,s.ending=nil,"empty"
  if level==1 and roll<.5 then s.out=true;L.requested=s.elapsed;say("curb")
  else
   s.phase,s.wait,s.back="dropoff",0,true
   s.shopBack=name=="Lin" and w.shopOpen and w.rollerzShop and roll<.5
   say("back")
  end
  return
 end
 if s.score>=100 and not w.apart and not s.wish and s.elapsed>=(L.hold or 0) then
  s.rideQ,s.ending=nil,"full"
  s.phase,s.wait="dropoff",0
  homeward(s,w,"full",said[name].full[tier(level)])
  return
 end
 local forgive=w.forgiven and L.forgiven and w.forgiven~=L.forgiven
 local calm=L.cops and not w.cops
 L.cops,L.forgiven=w.cops,w.forgiven
 if wild then return end
 if ped then
  L.next=s.elapsed+15
  R.speak(s,line(s,w,name,"ped",said[name].ped[tier(level)]));return
 end
 local function event(kind,on)
  if not on or s.elapsed<(L.event[kind] or 0) then return false end
  L.event[kind]=s.elapsed+22
  L.next=s.elapsed+12
  R.speak(s,line(s,w,name,kind..tier(level),file[kind][tier(level)]))
  return true
 end
 -- A word about the first two at once. After that not about every one of them.
 if hit and (s.hits<=2 or s.elapsed>=(L.crashAt or 0)) then
  local text
  if name=="Lin" and w.ride and w.ride.own=="Lin" then
   text=line(s,w,name,"voxel.hit",level>=3 and {"Hey. I trust you with that wheel. Don't make me regret it.","Pull over if you're rattled. I can fix the fender. You, I can't.","Easy. I spent all Sunday getting that door straight."}
    or {"My Voxel. My rules. Keep it off the wall.","That's my car you're tearing up. Watch it.","Hear that scrape? You're sanding it out."})
  elseif s.hits>2 then
   L.crashed=(L.crashed or 0)+1
   L.crashAt=s.elapsed+11*L.crashed
   text=line(s,w,name,"road.crash",road.crash[tier(level)])
  end
  if not text then
   local pool={}
   for _,set in ipairs({file.hit,road.hit}) do
    for _,text in ipairs(set[tier(level)]) do pool[#pool+1]=text end
   end
   text=line(s,w,name,"hit"..tier(level),pool)
  end
  L.next=s.elapsed+15
  R.speak(s,text);return
 end
 -- Whoever waits for a quick answer does not talk about something else meanwhile.
 if chased then L.event[chased]=0;L.owed=chased end
 if busy or q and q.left and not q.done then return end
 if L.owed then
  local kind=L.owed
  L.owed=nil
  if w[kind] and event(kind,true) then return end
 end
 if forgive then say("forgive");return end
 if calm then say("calm");return end
 local extra=w.rival and "rival" or s.stopped>=30 and "idle" or bonus==2 and s.bonus and s.bonus:find("Near miss") and "near"
 if extra and s.elapsed>=(L.event[extra] or 0) then
  local delay=90
  if extra=="idle" then
   local roll=(s.api.random or math.random)()
   delay=roll<.08 and 60 or 120+60*roll
  end
  L.event[extra]=s.elapsed+delay;say(extra);return
 end
 if event("slide",slid) or event("fast",not trained and t.limit and L.over>t.limit[2]*.6 and v>t.limit[1] or not t.limit and L.fast>=3) or event("slow",L.slow>=8) then return end
 if t.bored and L.dull>t.bored[1] and s.elapsed>=(L.event.bored or 0) then
  L.event.bored=s.elapsed+24
  L.next=s.elapsed+12
  R.speak(s,line(s,w,name,"bored",more[name].bored[tier(level)]));return
 end
 -- What is on the radio: some of it cannot wait, the rest takes the place of small talk now and then.
 if not (q and not q.done) and Radio.say(s,w,s.elapsed>=L.next) then
  L.next=math.max(L.next,s.elapsed)+16+(s.api.random or math.random)()*8
  return
 end
 if not (q and not q.done) and Wish.ask(s,w) then return end
 -- Something they want to know, about forty seconds in.
 if not q and s.elapsed>=40 and not L.asked then
  L.asked=true
  local r=words(s):pick(s,w,name,"car")
  local text=r and line(s,w,name,"q."..r.key..level,r.ask[level])
  if text then
   s.rideQ={key=r.key,level=level,best=r.best,sore=r.sore,text=text,at=s.elapsed,left=r.quick and R.quick or nil,say={r.say[1][level],r.say[2][level],r.say[3][level]}}
   L.next=s.elapsed+18
   R.speak(s,text)
   return
  end
 end
 -- Nobody talks over their own question.
 if q and not q.done then return end
 if Cruise.start(s,w,name) then return end
 if s.elapsed>=L.next then
  L.next=s.elapsed+18+(s.api.random and s.api.random() or .5)*9
  R.speak(s,Cruise.beat(s,w,name))
 end
end
-- Time is up with the bar somewhere in between.
function R.over(s,w)
 local name=s.rider
 s.phase,s.wait,s.rideQ,s.ending="dropoff",0,nil,"time"
 homeward(s,w,"home",said[name].home[tier(s:level(name))])
end
-- One more thing to say, that was not said yet on this way.
function R.chat(s,w,name)
 return Cruise.chat(s,w,name)
end
-- The way back: how it went is settled, but they still notice what the car runs into, and they do not fall silent.
function R.homeward(s,w,dt)
 local name,L=s.rider,s.lines or {event={}}
 s.lines=L
 Radio.sense(s,w,dt or 0)
 local list,key
 if w.hurt and w.hurt~=s.hurt then list,key=said[name].ped,"ped"
 elseif w.impact and w.impact~=s.impact then list,key=files[name].hit,"hit" end
 s.hurt,s.impact=w.hurt,w.impact
 if list and not s.rideLine and (s.wait or 0)>=(L.homeAt or 0) then
  L.homeAt=(s.wait or 0)+12
  L.wayAt=math.max(L.wayAt or 0,L.homeAt)
  R.speak(s,line(s,w,name,key..(key=="hit" and tier(s:level(name)) or ""),list[tier(s:level(name))]))
  return
 end
 if s.bed or s.rideLine or w.apart then return end
 L.wayAt=L.wayAt or 7
 local beat=(s.wait or 0)>=L.wayAt
 local radio=(s.wait or 0)>=3 and Radio.say(s,w,beat)
 if not beat and not radio then return end
 L.wayAt=s.wait+11+6*(s.api.random or math.random)()
 if radio then return end
 local how=s.ending or "time"
 R.speak(s,how~="empty" and Cruise.ending(s,w,name,true) or line(s,w,name,"way."..how,more[name].way[how][tier(s:level(name))]) or how~="empty" and R.chat(s,w,name) or nil)
end
-- Back where they got in, standing still.
function R.finish(s,w)
 if s.bed then return require("inner_hospital").finish(s,w) end
 local name=s.rider
 if s.api.farewell then s.api.farewell(s.owned) end
 if name=="Lin" then s.data.linOut=clock(s) end
 if s.score<=0 then require("inner_trust").lose(s,name,"bad",{calm=true});s:signal(s.token,"failure");return end
 local level=s:level(name)
 local full,half=s.score>=100,s.score>=HALF
 local key=name=="Lin" and "dome" or "ride."..name
 require("inner_ledger").out(s,name)
 local first=not s.data.awards[key]
 -- The award is for the best ride so far: a better one later pays what was missing.
 if full then P.award(s,name,key..".half",PART);P.award(s,name,key,TRUST-PART)
 elseif half then P.award(s,name,key..".half",PART) end
 local list=full and files[name].good[level] or said[name][half and "fine" or "meh"][tier(level)]
 local text=line(s,w,name,full and "good"..level or half and "fine" or "meh",list)
 local outcome=half and "success" or "failure"
 R.mail(s,name,"ride."..name.."."..(full and "success" or half and "fine" or "meh"),text)
 require("inner_social").trip(s,name,outcome)
 if half then require("inner_trust").ease(s,name,2) end
 later(s,name,half and R.rest or R.sulk)
 s:stop(outcome)
 -- Lin's first good ride leads straight to Rim Jobs.
 if name=="Lin" and full and first and s.api.follow then s.api.follow(s.id,w.vehicle) end
end
-- It ended badly. True when they had something to say about it.
function R.outcome(s,w,result)
 local name=s.rider
 if s.job then require("inner_jobs").broken(s) else later(s,name,R.sulk) end
 if not P.allowed(s,w,name) then return false end
 if not s.job then require("inner_social").trip(s,name,result) end
 local kind=result=="failure" and "bad" or result
 local list=files[name][kind]
 local text=list and line(s,w,name,kind..tier(s:level(name)),list[tier(s:level(name))])
 local id="ride."..name.."."..result
 -- Left standing somewhere. A friend asks what happened, anybody else does not want to talk for a while.
 if result=="abandoned" and not s.job then require("inner_trust").lose(s,name,"bad",{calm=s:level(name)>=3,quiet=true}) end
 -- From a hospital bed or a cell they write at once: the player is asked how it is going.
 if text and (result=="hospital" or result=="arrest") then s.face=nil;write(s,name,id,text)
 else R.mail(s,name,id,text) end
 return text~=nil
end
-- A guest at the church walks out with the player instead of a second copy being made.
function R.take(field,ctx,p,s,w)
 local id=s.guest
 local crew,hall=field.crew,field.hall
 local h=hall.V:get(id)
 local obj=crew:object(id)
 if not h or not obj then
  -- They left before the player got there: then they wait where everybody else would.
  if crew:absent(s.rider) and w.actorSlot and w.modelSlot then
   local owned=field.api.reserve(s.token,"ride",s.rider)
   if owned then s.guest,s.withGuest,s.owned=nil,nil,owned else s:stop("reservation failed") end
  end
  return
 end
 local x,y,z=field.G.vec(p+20)
 local u,v,q=field.G.vec(obj+20)
 if not w.partySpace or math.sqrt((x-u)^2+(z-q)^2)>R.near or math.abs(y-v)>3 then return end
 field.body.who=s.rider
 field.body:halt(ctx,obj)
 h.o=obj
 hall.V:ready(ctx,h)
 hall:take(id)
 local a=crew:get(id)
 a.kind="ride"
 crew:pickup(id)
 s.owned,s.guest,s.walkOut=id,nil,true
end
return R
