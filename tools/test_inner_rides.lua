-- CRUISIN' with each of the six: ask, pick up, drive the way they like, annoy them, bring them
-- back, leave them, crash with them, get arrested with them.
package.path="SRTweakMenu/?.lua;"..package.path
local Core,P,Ride,Words=require("inner_circle"),require("inner_progress"),require("inner_rides"),require("inner_words")
local names=P.names
local function has(t,text) if type(t)=="table" then for _,v in pairs(t) do if has(v,text) then return true end end return false end return t==text end
local function world()
 local w={single=true,free=true,replay=false,forced=false,paused=false,loading=false,tss01="complete",tss02="complete",vk02="complete",
  known={},julius=true,arrested=false,epilogue=false,linIntroduced=true,wr06="unstarted",wr07="unstarted",wr08="unstarted",
  vk04a="unstarted",gatHeld=false,dexAvailable=true,troy="early",aishaPrivate=true,past={tss01=true,tss02=true,vk02=true},
  access=true,car=true,seat=true,actorSlot=true,modelSlot=true,unique=true,path=true,partySpace=true,vehicle=9,
  absent={},routes={},guests={},control=true,confirmed=true,driver=true,speed=0,travel=true}
 for _,n in ipairs(names) do w.known[n]=true;w.absent[n]=true;w.routes[n]={name="spot",at={0,0,0},pickup={0,0,0}} end
 return w
end
local released,wanted,farewells,follows
local function session(name,points)
 released,wanted,farewells,follows=0,nil,0,0
 local api={storySeed=31,random=function() return .99 end,release=function() released=released+1 end,valid=function() return true end,
  reserve=function(_,kind,n) wanted={kind,n};return "id" end,joined=function() return true end,transfer=function() end,
  farewell=function() farewells=farewells+1 end,follow=function() follows=follows+1 end}
 local s=Core.new("t","save",api)
 s.words=Words.new()
 s.data.seen.welcome,s.data.seen.invite=1,1
 if name=="Lin" then s.data.trust=points or 0 else s.data.contacts={[name]=points or 0} end
 return s,world()
end
local function pick(s,w,text) for _,c in ipairs(Ride.choices(s,w)) do if c[1]==text then c[2]();return true end end error("no choice "..text) end
local say=require("inner_playa").say
-- What they write a little while after they got out.
local function posted(s,w)
 local n=#s.data.history
 assert(not Ride.post(s,w) and #s.data.history==n,"nobody writes the moment the door closes")
 s.data.clock=(s.data.clock or 0)+9;assert(not Ride.post(s,w))
 s.data.clock=s.data.clock+22;assert(Ride.post(s,w) and #s.data.history==n+1 and not s.data.mail)
 return s.data.history[n+1]
end
local function last(s) return s.data.history[#s.data.history] end
local function drive(name,points)
 local s,w=session(name,points)
 local file=require("inner_words_"..name:lower()).ride
 local level=s:level(name)
 Ride.offer(s,w,name)
 assert(s.phase=="ride_offer" and s.rider==name,name)
 assert(s.data.history[#s.data.history-1].text==file.ask[level] and has(file.text[level],last(s).text))
 pick(s,w,say("details",level,name));assert(has(file.details[level],last(s).text))
 pick(s,w,say("accept",level))
 assert(s.phase=="pickup" and wanted[1]=="ride" and wanted[2]==name,name)
 w.seated="id";s:step(w,.1,s.token);assert(s.phase=="driving")
 assert(has(file.start[level],s.rideLine),name)
 return s,w,file,level
end
local go
-- Drives until they ask.
local function asked(s,w) for _=1,600 do if s.rideQ then return end;go(s,w,.1,15) end end
function go(s,w,seconds,speed,each)
 for _=1,seconds*10 do
  if s.phase~="driving" then return end
  w.speed=speed
  if each then each() end
  s:step(w,.1,s.token)
 end
end
for _,name in ipairs(names) do
 for _,points in ipairs({0,30,75}) do
  -- Their kind of driving wins them over.
  local s,w,file,level=drive(name,points)
  local good=({Lin=20,Gat=25,Julius=14,Dex=16,Troy=12,Aisha=14})[name]
  local lines={}
  local h=#s.data.history
  local open
  go(s,w,150,good,function() if s.rideLine then lines[s.rideLine]=true end;if s.rideQ and s.rideQ.done then open=true end end)
  assert(s.phase=="dropoff" and s.score>=50 and (s.score>=100)==(s.ending=="full"),name.." "..tostring(s.score))
  local said=require("inner_ride_words")[name]
  assert(has(s.ending=="full" and said.full or said.home,s.rideLine),name.." says where to")
  s.score=100
  local n=0;for t in pairs(lines) do n=n+1 end
  assert(n>=4,name.." talks on the way: "..n)
  -- A question that nobody answered: what they say to that is kept, like any answer.
  assert(#s.data.history==h+(open and 1 or 0),"chatter is not kept in the phone")
  w.atDrop,w.speed=true,0
  local before=P.pointsFor(s,name)
  s:step(w,.1,s.token)
  assert(s.phase=="idle" and farewells==1,name)
  assert(P.pointsFor(s,name)==(function() local g=require("inner_trust").gain;local a=before+g(name,before,5);return a+g(name,a,5) end)() and follows==(name=="Lin" and 1 or 0))
  assert(has(file.good[level],posted(s,w).text),name)
  -- Not again straight away: they say so. Later on they will, and it pays once.
  Ride.offer(s,w,name);assert(s.phase=="idle" and (has(file.no,last(s).text) or has(require("inner_status").lines[name].rest,last(s).text)),name)
  s.data.clock=(s.data.clock or 0)+2000
  before=P.pointsFor(s,name)
  Ride.offer(s,w,name);pick(s,w,say("accept",s:level(name)));w.seated,w.atDrop="id",false;s:step(w,.1,s.token)
  go(s,w,150,good);s.score=100;w.atDrop,w.speed=true,0;s:step(w,.1,s.token)
  assert(s.phase=="idle" and P.pointsFor(s,name)==before,"paid once: "..name)
 end
 -- Their question, answered at a stop.
 local s,w,file,level=drive(name,0)
 asked(s,w);assert(s.rideQ and not s.pausePoint,name)
 go(s,w,1,0);local list=Ride.choices(s,w);assert(#list==5 and list[4][1]=="Stay Quiet",#list)
 local q=require("inner_words_"..name:lower()).asks
 local before=P.pointsFor(s,name)
 list[1][2]();assert(P.pointsFor(s,name)>before and has(q,s.rideLine),name)
 assert(#Ride.choices(s,w)<5)
 -- Left behind, crashed, arrested: a word about it, and a check-in where there was harm.
 for _,how in ipairs({"abandoned","hospital","arrest","failure"}) do
  local s,w,file=drive(name,0)
  s:signal(s.token,how);assert(s.phase=="resolving")
  w.free=true;s:step(w,.1,s.token)
  assert(has(file[how=="failure" and "bad" or how],(how=="failure" or how=="abandoned") and posted(s,w).text or last(s).text),name.." "..how)
  if how=="hospital" or how=="arrest" then assert(s.phase=="checkin" and (s.checkin or "Lin")==name) else assert(s.phase=="idle") end
  assert(released==1 and P.pointsFor(s,name)==0)
 end
 -- The story closes in the middle: quietly over.
 local s,w=drive(name,0)
 if name=="Lin" then w.wr06="active" elseif name=="Gat" then w.gatHeld=true elseif name=="Julius" then w.arrested=true
 elseif name=="Dex" then w.dexAvailable=false elseif name=="Troy" then w.troy="remote" else w.aishaPrivate=false end
 local n=#s.data.history
 go(s,w,1,10);assert(s.phase=="idle" and #s.data.history==n,name)
end
-- What each of them cannot stand.
local function rate(name,speed,seconds,set)
 local s,w=drive(name,0)
 s.elapsed=1
 local a=s.score
 for k,v in pairs(set or {}) do w[k]=v end
 go(s,w,seconds,speed)
 return s.score-a,s
end
assert(rate("Julius",30,10)<0 and rate("Julius",14,10)>3 and rate("Julius",14,10,{gang=true})<0)
assert(rate("Troy",26,10)<0 and rate("Troy",12,10,{cops=true})<0)
assert(rate("Gat",0,10)<0 and rate("Gat",25,10)>rate("Gat",10,10) and rate("Gat",25,10,{cops=true})>rate("Gat",25,10))
assert(rate("Dex",16,10)>3 and rate("Dex",16,10,{cops=true})<0)
assert(rate("Aisha",12,10)>3 and rate("Aisha",30,10)<rate("Aisha",12,10))
-- Crashes cost from the first one on, and more after that. Gat enjoys the first two.
for _,name in ipairs(names) do
 local s,w,file=drive(name,0)
 s.score=60;s.elapsed=1
 local road=require("inner_road_"..name:lower()).ride
 local lines={}
 local function crash(n)
  w.impact=n
  local before=s.score
  s:step(w,.1,s.token)
  local change=s.score-before
  if s.rideLine then lines[#lines+1]=s.rideLine end
  go(s,w,30,15)
  return change
 end
 local a,b=crash(1),crash(2)
 assert(name=="Gat" and a>1 and b>1 or name~="Gat" and a<-3 and b<a-2,name.." "..a.." "..b)
 local jokes={file.hit,road.hit}
 assert(has(jokes,lines[1]) and has(jokes,lines[2]) and lines[1]~=lines[2],name)
 local close,cw=drive(name,0)
 cw.impact=1;close:step(cw,.1,close.token)
 local first=close.rideLine
 go(close,cw,3,12);cw.impact=2;close:step(cw,.1,close.token)
 assert(has(jokes,close.rideLine) and first~=close.rideLine,"second crash swallowed")
 s.score=60
 local c=crash(3)
 assert((name=="Gat" and c>1 or name~="Gat" and c<-3) and has(road.crash,lines[3]),name.." and the third "..c)
 -- One crash that goes on for a moment is one crash.
 local t,x=drive(name,0);t.elapsed=1
 x.impact=1;t:step(x,.1,t.token);x.impact=2;t:step(x,.1,t.token);x.impact=3;t:step(x,.1,t.token)
 assert(t.hits==1,name)
end
-- What counts as a powerslide: the handbrake (LT, or the space bar) and the back stepping out, also at the speed of a
-- street corner. Without it only a real slide. In the play test of 2.6.180 it took a minute of them.
do
 local D=require("inner_drive")
 assert(D.sliding(12,3,true) and D.sliding(7,2.5,true) and D.sliding(4,6,true) and D.sliding(-3,7,true),"with the handbrake")
 assert(not D.sliding(20,1,true),"the handbrake on a straight road is no slide")
 assert(D.sliding(14,6,false) and not D.sliding(20,3,false) and not D.sliding(3,1,false) and not D.sliding(0,15,false),"pushed sideways is no slide")
 -- Two short ones add up. A car that is hit starts over.
 local r,w={},{control=true};local n=0
 for i=1,12 do w.slide=i%3~=0;n=n+D.tick(r,w,.1,"Gat",function() return 0 end,12) end
 assert(n>=3,"short ones add up")
end
-- Good driving in a row adds up on the screen, fades in once, and the pause between two is short.
do
 local D=require("inner_drive")
 local r,w={},{control=true,slide=true}
 local got,seen=0,{}
 for i=1,120 do
  got=got+D.tick(r,w,.1,"Gat",function() return .1 end,14)
  if r.flash>0 then seen[r.bonus]=true end
 end
 assert(got>=6 and seen["Powerslide  +3"] and seen["Powerslide  +6  x2"],"a chain: "..got)
 w.slide=false;for _=1,60 do D.tick(r,w,.1,"Gat",math.random,14) end
 assert(r.flash==0,"nothing on, nothing shown")
 w.slide=true;for _=1,8 do D.tick(r,w,.1,"Gat",function() return .1 end,14) end
 assert(r.bonus=="Powerslide  +3","a new one starts over")
 -- Past another car at speed.
 r,w={},{control=true,near=1};D.tick(r,w,.1,"Lin",math.random,25)
 w.near=2;assert(D.tick(r,w,.1,"Lin",math.random,25)==2 and r.bonus=="Near miss  +2")
 r,w={},{control=true,near=1};D.tick(r,w,.1,"Troy",math.random,18);w.near=2
 assert(D.tick(r,w,.1,"Troy",math.random,18)<=0,"not his idea of fun")
end
-- The bar is empty: a stranger may want out right there, the others want to be taken back.
for _,name in ipairs(names) do
 local road=require("inner_road_"..name:lower()).ride
 local function empty(points,roll)
  local s,w=drive(name,points);s.api.random=function() return roll end
  w.shopOpen,w.rollerzShop=true,true
  s.elapsed=25;s.score=0;s.hits=3
  for _=1,45 do if s.phase~="driving" or s.out then break end;s.score=0;w.speed=12
   -- Nothing at all happens, that is what is worst for Johnny.
   if name=="Gat" then s.lines.dull=99 else w.cops=true;w.impact=100+_ end
   s:step(w,.1,s.token) end
  return s,w
 end
 local s,w=empty(0,.2)
 assert(s.phase=="driving" and s.out and has(road.curb,s.rideLine),name.." wants out")
 assert(require("inner_field").status({},s).goal=="Pull over and let "..name.." out")
 local far=farewells;w.speed=0;w.cops=false;for _=1,12 do if s.phase=="driving" then s:step(w,.1,s.token) end end
 assert(s.phase=="resolving" and farewells==far+1,name.." walks off")
 s:step(w,.1,s.token);assert(s.phase=="idle" and P.pointsFor(s,name)==0)
 for _,v in ipairs({{0,.9},{80,.2}}) do
  s,w=empty(v[1],v[2])
  assert(s.phase=="dropoff" and has(road.back,s.rideLine),name.." wants back")
  local t=require("inner_field").status({},s)
  local shop=name=="Lin" and v[2]<.5
  assert(t.goal=="Bring "..name.." back to "..(shop and "Rim Jobs" or Ride.tastes[name].where),t.goal)
  for _=1,100 do s:step(w,.1,s.token) end
  assert(not (s.rideLine and has(road.back,s.rideLine)) and s.phase=="dropoff","return request stuck on screen")
  w.atDrop,w.speed,w.cops=true,0,false;s:step(w,.1,s.token);s:step(w,.1,s.token)
  assert(s.phase=="idle" and posted(s,w).id:find("failure"),tostring(last(s).id))
 end
end
-- What there is to say about the way: a rival part of town, the drive-through, a tail shaken off, the car.
for _,name in ipairs(names) do
 local road=require("inner_road_"..name:lower()).ride
 local function hear(set,seconds,before)
  local s,w=drive(name,0);s.lines.next=999;s.elapsed=20
  for k,v in pairs(before or {}) do w[k]=v end
  go(s,w,6,12);s.rideLine=nil;s.lines.event={}
  for k,v in pairs(set) do w[k]=v end
  local out={}
  go(s,w,seconds,set.speed or 12,function() if s.rideLine then out[#out+1]=s.rideLine end end)
  return function(list) for _,t in ipairs(out) do if has(list,t) then return true end end end
 end
 assert(hear({rival=true},3)(road.rival),name.." rival")
 assert(hear({forgiven=2,cops=false},3,{forgiven=1,cops=true})(road.forgive),name.." forgive")
 assert(hear({cops=false},6,{cops=true})(road.calm),name.." calm")
 assert(hear({speed=0},36)(road.idle),name.." idle")
 for kind,car in pairs({own={own=name,kind="sedan"},taken={own=name,kind="sedan"},odd={kind="odd"},high={kind="sports",value="high"},truck={kind="truck",value="mid"}}) do
  local s,w=session(name,0);w.ride=car;s.api.random=function() return .1 end
  -- Their own car, taken before anybody gave the player a key to it, is no reason to be pleased.
  if kind=="own" then s.level=function() return 4 end end
  Ride.offer(s,w,name);pick(s,w,say("accept",s:level(name)));w.seated="id";local base=s.score;s:step(w,.1,s.token);base=base or 0
  assert(has(road.car[kind],s.rideLine) and (kind~="taken" or s.score==base),name.." "..kind.." "..tostring(s.rideLine))
 end
end
-- A guest at the church comes along as they are: nobody new is asked for.
do
 local s,w=session("Gat",0)
 w.guests.Gat="here";w.absent.Gat=false
 Ride.offer(s,w,"Gat",true)
 assert(s.phase=="ride_offer" and has(require("inner_words_gat").ride.yes[1],last(s).text))
 pick(s,w,say("accept_here",1))
 assert(s.phase=="pickup" and s.guest=="here" and wanted==nil and not s.owned)
 s:stop("x");assert(not s.guest and not s.rider and released==0)
end
-- No room, no car park to wait in, or somebody already about: they say no themselves, no ride, and nothing hangs.
for _,k in ipairs({"actorSlot","modelSlot","partySpace"}) do
 local s,w=session("Dex",0);w[k]=false
 assert(type(Ride.offer(s,w,"Dex"))=="string" and s.phase=="idle" and #s.data.history==2 and last(s).who=="Dex",k)
end
-- "On my way" is for the phone. Face to face, for a ride or a favor, the yes is another one.
do
 local Jobs=require("inner_jobs")
 for _,name in ipairs(names) do for _,points in ipairs({0,30,75}) do for _,face in ipairs({true,false}) do for _,kind in ipairs({"ride","favor"}) do
  local s,w=session(name,points)
  w.jobs={} for k in pairs(Jobs.kinds) do w.jobs[k]={{nav=k,label="Downtown"},{nav=k,label="Downtown"},{nav=k,label="Downtown"}} end
  local field=setmetatable({},{__index=require("inner_field")})
  local row for _,r in ipairs(field:rides(s,w,name,face)) do if r.does==kind then row=r end end
  if row then
   row[2]()
   local list=Ride.choices(s,w)
   assert(list[1][1]==say(face and "accept_here" or "accept",s:level(name)),name..": "..list[1][1])
   for _,c in ipairs(list) do assert(not face or not c[1]:find("on my way",1,true) and not c[1]:find("On my way",1,true) and not c[1]:find("be there",1,true),c[1]) end
   list[1][2]();assert(s.phase=="pickup" and last(s).text==list[1][1])
   s:stop("x");assert(not s.face)
  else assert(kind=="favor") end
 end end end end
end
-- The screen says a question is waiting, also when Lin's first one was already answered.
do
 local s,w=drive("Lin",0)
 s.choice="talk"
 asked(s,w);assert(s.rideQ);go(s,w,1,15)
 -- What there is to do stays the same while they wait for an answer.
 local text=require("inner_field").status({},s)
 assert(text.goal=="Keep Lin entertained" and text.key=="Lin",text.goal)
 -- The question stays under its answers after it was said.
 s.rideLine=nil
 local f=setmetatable({hall={saying=function() end}},{__index=require("inner_field")})
 local _,low=f:hud(s,require("inner_widths"),nil,.1,false,{device="xbox"},{})
 local shown="" for _,o in ipairs(low) do if o.text then shown=shown.." "..o.text end end
 assert(shown:find(s.rideQ.text:match("^%S+ %S+"),1,true),shown)
 -- Texting somebody else about a ride is their conversation, never Lin's old one.
 local s2,w2=session("Dex",0)
 s2:contact(w2,false,"Dex");assert(s2.phase=="ride_offer" and s2.rider=="Dex")
end
do
 local A=require("inner_answers")
 local function wide(_,t) return #t*10 end
 for i=1,4 do
  local s,w=drive("Lin",0)
  asked(s,w);go(s,w,1,0)
  local ui={}
  local function frame() ui.talk=nil;return A.frame(s,w,ui,wide,nil,.1,{device="xbox"}) end
  A.pad(0);assert(frame());assert(A.pad(0)==15,"the D-pad is ours, the rest drives the car")
  for _=2,i do A.pad(2);assert(frame());A.pad(0) end
  assert(A.box.cursor==i and not s.rideQ.done)
  if i==1 then A.pad(8);A.reset();assert(frame() and not s.rideQ.done,"a press from before does not count");A.pad(0) end
  A.pad(8);frame();assert(s.rideQ.done and s.choice==(i==4 and "quiet" or "talk"))
  assert(not ui.talk and A.pad(8)==8 and A.pad(0)==0)
 end
 -- On the keyboard every answer has its number.
 local s,w=drive("Dex",0)
 go(s,w,60,15);go(s,w,1,0)
 local down
 local function frame() return A.frame(s,w,{},wide,function(k) return k==down end,.1,{device="keys"}) end
 assert(frame());down="UP";assert(frame() and A.box.cursor==1,"the arrows stay with the car");down="2";frame();assert(s.rideQ.done)
 -- It is answered at any speed. Nobody has to stop for it, and it does not wait forever.
 local R=require("inner_rides")
 s,w=drive("Gat",0)
 for _=1,400 do go(s,w,.25,15);if s.rideQ then break end end
 assert(s.rideQ and not s.pausePoint and R.window(s)==s.rideQ);down=nil;assert(frame())
 go(s,w,12,30);if s.phase=="driving" then assert(R.window(s)==s.rideQ and frame(),"flat out") end
 down="1";frame();assert(s.rideQ.done and s.choice=="talk","answered at full speed");down=nil
 s,w=drive("Troy",0)
 for _=1,400 do go(s,w,.25,15);if s.rideQ then break end end
 local open=s.rideQ
 go(s,w,R.patience+2,15);assert(open.done and s.choice=="quiet" and not R.window(s) and not frame(),"left open")
 A.reset()
 -- A snap question has a clock, and no answer is an answer. The clock makes no sound. Out of the car it waits.
 local ticks=0
 local function heard() return A.frame(s,w,{sound=function() ticks=ticks+1 end},wide,nil,.25,{device="xbox"}) end
 s,w=drive("Lin",0)
 for _=1,400 do go(s,w,.25,15);if s.rideQ then break end end
 local q,left=R.window(s)
 assert(q.key=="brake" and left>.9 and left<=1)
 go(s,w,4,15);local _,later=R.window(s);assert(later<left-.3);assert(heard() and ticks==0)
 w.apart=true;for _=1,20 do s:step(w,.1,s.token) end;w.apart=nil
 if s.phase=="driving" then local _,same=R.window(s);assert(math.abs(same-later)<.001,"nobody in the car, no clock") end
 for _=1,60 do if not q.done then heard();go(s,w,.25,15) end end
 assert(P.pointsFor(s,"Lin")==0,"no answer earns nothing")
 assert(q.done and ticks==0 and s.choice=="quiet" and not heard() and #s.rideLine>0,ticks)
 local n=0 for _,who in ipairs(names) do for _,r in ipairs(require("inner_words_"..who:lower()).asks) do if r.quick then n=n+1 end end end
 assert(n==8,n)
 A.reset()
 -- The answer that hurts costs a good part of the bar, and then it is quiet in the car for a while.
 for _,who in ipairs(names) do
  local asks,row=require("inner_words_"..who:lower()).asks
  for _,r in ipairs(asks) do if r.sore then row=r end end
  local s,w=drive(who,40)
  for _=1,20 do go(s,w,.25,15) end
  local l=s:level(who)
  s.rideQ={key=row.key,level=l,best=row.best,sore=row.sore,text="?",at=s.elapsed,left=5,say={row.say[1][l],row.say[2][l],row.say[3][l]}}
  s.score=60
  Ride.choices(s,w)[row.sore][2]()
  assert(s.score==35 and s.phase=="driving" and s.lines.next>=s.elapsed+40,who.." "..s.score)
  assert(require("inner_trust").mad(s,who))
 end
end
-- The first ride that goes really well with Lin ends at the Dome. After that she may name one of her other places.
do
 for _,done in ipairs({false,true}) do
  local s,w=drive("Lin",0)
  s.api.random=function() return 0 end
  s.data.awards.dome=done or nil
  w.spots={Lin={}}
  for _,v in ipairs(require("inner_spots").list.Lin) do if v.drop and not v.when then w.spots.Lin[#w.spots.Lin+1]=v end end
  assert(#w.spots.Lin>0)
  for _=1,8 do go(s,w,.25,15) end
  s.score=100;go(s,w,.5,15)
  assert(s.phase=="dropoff" and s.ending=="full",s.phase)
  assert((s.drop~=nil)==done,"first time: the Dome")
 end
end
do
 local social=require("inner_social")
 for _,from in ipairs(names) do
  local s,w=session(from,80)
  s.words:now(s,w);s.words.random=function() return 0 end
  for _,r in ipairs(require("inner_road_"..from:lower()).secrets) do
   for _,id in ipairs(r.after or {}) do w.past[id]=true end
   for _,id in ipairs(r.before or {}) do w.past[id]=nil;w[id]="unstarted" end
   s.data.clock=(s.data.clock or 0)+200
   local text=social.greet(s.words,from)
   if text then
    s.data.clock=s.data.clock+90
    local rows={}
    social.rows(s,w,r.wants,s.words,function(label,fn) rows[#rows+1]=fn end)
    if #rows>0 then assert(rows[1]() and rows[1]()=="Another time") end
   end
  end
 end
 local s,w=session("Lin",80)
 s.words:now(s,w);s.words.random=function() return 0 end
 assert(social.greet(s.words,"Lin"));s.data.clock=181
 local list={}
 social.rows(s,w,"Dex",s.words,function(label,fn) list[#list+1]=fn end)
 assert(#list==3);w.wr06="active";assert(list[1]()=="Another time")
 w.wr06="unstarted";assert(list[3]()~="Another time")
 s.data.clock=400;assert(social.greet(s.words,"Lin"))
 assert(s.data.confidences["Lin.brakes"].closed)
 social.trip(s,"Gat","success");s.data.clock=700
 assert(social.greet(s.words,"Lin") and s.data.lastTrip.heard.Lin)
end
do
 local Social=require("inner_social")
 for _,name in ipairs(names) do
  for level=1,4 do
   local s,w=session(name,0)
   s.level=function() return level end
   s.words:now(s,w);s.words.random=function() return .99 end
   local pool=require("inner_team_words")[name].repair[level]
   local previous
   for i=1,2 do
    s.hits=3;Social.trip(s,name,"failure")
    s.data.clock=(s.data.clock or 0)+210
    local t=Social.greet(s.words,name)
    assert(has(pool,t) and t~=previous,name..level)
    previous=t
    s.data.clock=s.data.clock+210;assert(not Social.greet(s.words,name))
   end
   s.data.lastTrip=nil
   for _,why in ipairs({"hospital","arrest","abort"}) do Social.trip(s,name,why);assert(not s.data.lastTrip) end
   s.words.random=function() return .22 end
   assert(Social.greet(s.words,name) and s.data.lastAside,name.." aside")
  end
 end
end
-- Full stops the clock on the spot, and in between there are two more ways it can end.
for _,name in ipairs(names) do
 local said=require("inner_ride_words")[name]
 local s,w=drive(name,0);s.elapsed=40;s.score=99.9
 for _=1,60 do if s.phase=="driving" then s.score=math.max(s.score,99.9);go(s,w,.1,({Lin=20,Gat=25,Julius=14,Dex=16,Troy=12,Aisha=14})[name]) end end
 assert(s.phase=="dropoff" and s.ending=="full" and s.score==100 and s.elapsed<60 and has(said.full,s.rideLine),name)
 assert(require("inner_field").status({},s).timer==nil)
 for _,v in ipairs({{70,"fine",5},{30,"meh",0}}) do
  s,w=drive(name,0);s.elapsed=149.95;s.score=v[1];s.lines.next=999
  go(s,w,.2,12);assert(s.phase=="dropoff" and s.ending=="time" and has(said.home,s.rideLine),name)
  local kept=s.score
  s.rideLine=nil;w.hurt=1;s:step(w,.1,s.token)
  assert(s.score==kept and has(said.ped,s.rideLine),"it is settled, but they saw that")
  w.atDrop,w.speed=true,0;s:step(w,.1,s.token)
  assert(s.phase=="idle" and P.pointsFor(s,name)==require("inner_trust").gain(name,0,v[3]),name..P.pointsFor(s,name))
  assert(has(said[v[2]],posted(s,w).text),name)
  Ride.offer(s,w,name);assert(s.phase=="idle","not again right away")
  s.data.clock=s.data.clock+Ride.rest-60;Ride.offer(s,w,name);assert(s.phase=="idle","fifteen minutes")
 end
 -- Somebody under the wheels, whoever is chasing, and being left alone in the car.
 s,w=drive(name,0);s.elapsed=30;s.lines.next=999;s.score=60;go(s,w,1,12);s.rideLine=nil
 local before=s.score;w.hurt=1;s:step(w,.1,s.token)
 assert(has(said.ped,s.rideLine) and (name=="Gat")==(s.score>before),name.." ran somebody over")
 local file=require("inner_words_"..name:lower()).ride
 for _,kind in ipairs({"cops","gang"}) do
  s,w=drive(name,0);s.elapsed=30;s.lines.next=999;go(s,w,1,12);s.rideLine="Hm.";s.lineUntil=s.elapsed+2
  w[kind]=true
  local heard;go(s,w,4,12,function() heard=heard or has(file[kind],s.rideLine) end)
  assert(heard,name.." notices "..kind.." also while talking")
 end
 s,w=drive(name,0);s.elapsed=30;go(s,w,1,12);s.rideLine=nil
 w.apart=true;s:step(w,.1,s.token);assert(has(said.out,s.rideLine),name.." left in the car")
 w.apart=false;s:step(w,.1,s.token);assert(has(said.inn,s.rideLine),name.." back in the car")
end
-- A burst is fine, a habit is not.
for _,name in ipairs({"Julius","Troy","Aisha"}) do
 assert(rate(name,30,4)>=-.01 and rate(name,30,20)<-8,name.." "..rate(name,30,4).." "..rate(name,30,20))
end
-- With the phone in hand the question waits.
do
 local s,w=drive("Troy",0)
 for _=1,400 do go(s,w,.25,12);if s.rideQ then break end end
 local q=s.rideQ
 w.phone=true;go(s,w,40,12);assert(s.phase~="driving" or not q.done and Ride.window(s)==q,"reading a text is no answer")
 w.phone=nil;if s.phase=="driving" then go(s,w,Ride.patience+1,12);assert(q.done) end
end
-- One crash after the other: not a word on each of them, and nothing twice in the same ride.
for _,name in ipairs(names) do for _,points in ipairs({0,80}) do
 local s,w=drive(name,points);s.lines.next=999;w.speed=14
 local heard,n,lineNow={},0,nil
 for i=1,12 do
  s.score=60;w.impact=i;s:step(w,.1,s.token)
  for _=1,29 do
   if s.rideLine and s.rideLine~=lineNow then
    n=n+1;assert(not heard[s.rideLine],name.." says it again: "..s.rideLine);heard[s.rideLine]=true
   end
   lineNow=s.rideLine
   s.score=60;s:step(w,.1,s.token)
  end
 end
 assert(n>=3 and n<=6,name.." had "..n.." things to say about twelve crashes")
end end
-- Johnny: shooting and running people over is what he came for. Nice and steady is what puts him to sleep.
do
 local s,w=drive("Gat",0);s.elapsed=1;s.lines.next=999;w.counts={shots=100,kills=5}
 go(s,w,1,10);local a=s.score
 w.counts={shots=104,kills=5};s:step(w,.1,s.token);assert(s.score>a+.9,"a few shots")
 a=s.score;w.counts={shots=104,kills=6};s:step(w,.1,s.token);assert(s.score>a+1,"somebody went down")
 s,w=drive("Gat",0);s.elapsed=1;s.lines.next=999
 go(s,w,20,14);a=s.score;local bored
 go(s,w,25,14,function() bored=bored or has(require("inner_ride_more").Gat.bored,s.rideLine) end)
 assert(s.score<a and bored,"nobody chases us "..a.." "..s.score)
 a=s.score;w.impact=1;s:step(w,.1,s.token);go(s,w,10,14);assert(s.score>a,"awake again")
 s,w=drive("Dex",0);s.elapsed=1;go(s,w,20,14);a=s.score;go(s,w,20,14);assert(s.score>a,"Dex likes it that way")
end
-- The talk does not end with the bar or the clock: also on the way back there is something to say.
for _,name in ipairs(names) do for _,how in ipairs({"full","empty","time"}) do for _,points in ipairs({0,80}) do
 local s,w=drive(name,points);s.elapsed=30;s.lines.next=999
 w.shopOpen,w.rollerzShop=true,true
 if how=="full" then s.score=99.9 elseif how=="empty" then s.score=0;s.api.random=function() return .9 end else s.elapsed=149.95 end
 w.speed=12;if how=="empty" then w.impact=1 end
 for _=1,40 do if s.phase~="driving" then break end;if how=="empty" then s.score=0;if name=="Gat" then s.lines.dull=99;w.impact=nil else w.impact=w.impact+1 end end;s:step(w,.1,s.token) end
 assert(s.phase=="dropoff",name.." "..how)
 local heard,n,now,own={},0,s.rideLine,0
 for _=1,1200 do
  s:step(w,.1,s.token)
  if s.rideLine and s.rideLine~=now then n=n+1;assert(not heard[s.rideLine],s.rideLine);heard[s.rideLine]=true
   if has(require("inner_ride_more")[name].way[how],s.rideLine) then own=own+1 end end
  now=s.rideLine
 end
 assert(n>=(how=="empty" and 3 or 4) and n<=7 and own>=3,name.." "..how.." "..n.." "..own)
end end end
do
 local D=require("inner_drive")
 local t={ahead={},time=0,count=0,nextAt=0}
 D.pass(t,12,5,3,0);t.time=.25;D.pass(t,13,-4,3,0);assert(t.count==0)
 D.pass(t,12,-4,3,0);assert(t.count==1)
 for _,side in ipairs({3,-3,1,6}) do
  D.pass(t,5,4,3,0);t.time=t.time+.2;D.pass(t,5,-3,side,0);assert(t.count==1)
 end
 t.time=3;D.pass(t,12,5,3,0);t.time=5;D.pass(t,12,-4,3,0);assert(t.count==1)
end
print("six riders: offers, tastes, questions, endings, guests OK")
do
 local R=require("inner_race")
 for _,ending in ipairs({"text","farewell","retry","lost","timeout","mission","disabled"}) do
  local w={single=true,replay=false,eligible=true,loading=false,ready=true,actor="Lin.1",car="car.1",race="lc_racing01",
   session=1,attempt=1,phase="free",tipAccepted=true,safeSeat=true,unique=true}
  assert(not R.offer(w,0));w.enabled=true
  assert(not R.offer(w,.99))
  local r=assert(R.offer(w,0))
  local function advance(n) return R.step(r,w,1,n) end
  w.paused=true;advance();assert(r.left==120);w.paused=false
  w.accepted=true;assert(advance()=="seat_request")
  w.phase,w.seated,w.driver="race",w.actor,true
  assert(advance()=="started")
  if ending=="retry" then w.attempt=2
  elseif ending=="lost" then w.actor="Lin.2"
  elseif ending=="mission" then w.phase="mission"
  elseif ending=="timeout" then r.left=.5
  elseif ending=="disabled" then w.enabled=false
  else
   w.phase,w.finished,w.destinationVerified="free",true,true
   if ending=="text" then
    assert(advance(.9)=="exit_request");assert(not advance());w.exited,w.seated=w.actor,nil
   else
    assert(advance(0)=="dropoff");w.arrived=true;assert(not advance());w.stopped=true
   end
  end
  local expected=({text="text",farewell="farewell",timeout="timeout"})[ending] or "cancel"
  assert(advance()==expected and not advance())
 end
end
do
 local old=wml
 local car={handle=5,name="Lin",where="church",sample={32,1,18}}
 local data={[201]=10,[156]=0,[164]=1}
 wml={read_f32=function(k) return data[k] end,read_u32=function(k) return k==201 and data[k] or 0 end}
 local G={V={HP=101},P={VEHICLE=4},OBJECTS=2000,vec=function() return 32,1,18 end}
 local V=require("inner_voxel")
 local v=V.new{G=G,F={people={destroy=function(_,h) assert(h==5) end}},guard={allowed=function() return true end},hall={V={}},crew={list={{name="Lin",kind="guest",id=2}}}}
 v.object=function() return 100 end
 v.left={car};v:tidy(nil,10,{130,1,18},false)
 assert(#v.left==0 and v.saved["church.Lin"][1]==32)
 data[201]=0;v:remember(car,100,78,1,18);assert(v.saved["church.Lin"][1]==32)
 local parked=0
 v.clear=function(_,_,x,y,z) assert(x==32 and z==18);return nil end
 v.park=function() parked=parked+1 end
 v:tick(nil,10,{90,1,18},1,true);assert(parked==0)
 v.clear=function() return 1 end
 v:tick(nil,10,{90,1,18},1,true);assert(parked==1)
 v:drop();assert(not next(v.saved))
 v.object=function() return nil end;v.left={car};v:tidy(nil,10,{130,1,18},false)
 assert(#v.left==0 and not next(v.saved))
 wml=old
end
do
 local F=require("inner_field")
 local flags={}
 local field={world={flags=function(_,id) return flags[id]==true end}}
 local s,w=session("Gat",0)
 local function news(t) return F.carNews(field,s,w,t) end
 assert(not news(0))
 flags.vk09=true;w.replay=true;assert(not news(5));w.replay=false
 assert(news(6) and last(s).who=="Gat")
 assert(not news(7));assert(news(52) and last(s).who=="Aisha")
 flags.lc10=true;assert(news(100) and last(s).who=="Dex")
 flags.wr09=true;w.wr06="complete";assert(news(150) and last(s).who=="Julius")
 assert(not news(210) and #s.data.history==4)
 s,w=session("Gat",0);assert(not news(0) and not news(200) and #s.data.history==0)
end
