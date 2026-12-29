-- The special favors: what Julius, Johnny, Dex, Troy and Aisha ask for themselves. Lin's is Rim Jobs.
-- One is an outing like any other: asked for, picked up, driven, brought back (inner_circle and
-- inner_rides). In between, s.job says what it is and how far along:
--  go      drive to the place and stop
--  inside  somebody went in, or steps out to talk, until they are back in the car
--  look    standing still at a place on Dex's list
--  fight   Johnny against everybody, for a while. lose: then without anybody following
--  clear   Julius' corner, until nobody is left on it
--  home    bring them back. Also after it went wrong: that pays next to nothing and costs trust.
-- inner_job_field does what these need in the city and answers in w.job: near, cops' stars, van
-- (metres), vanGone, noPress, returned, left (rivals standing), hurt, far, crowd. loose on the job
-- means nobody has to sit in the car just now.
local P=require("inner_progress")
local File=require("inner_job_words")
local keyword=require("inner_screen").keyword
local Status=require("inner_status")
local J={sulk=1200,points=10,loss=4,share=.15,again=.6}
J.look=6            -- seconds at each of Dex's places
J.press=.4          -- how often the news finds her
J.van=25            -- metres from which they can film
J.film,J.fade=4.5,1.5 -- footage per second, near and further off
J.fight={75,90,105} -- seconds, for a peak of three, four and five stars
J.kinds={
 club={name="Dex",pay=50000,visit="alone",to="the strip club"},
 scout={name="Dex",pay=60000,scout=3},
 records={name="Aisha",pay=30000,visit="alone",to="Scratch That"},
 clothes={name="Aisha",pay=30000,visit="alone",to="Impressions"},
 jewelry={name="Aisha",pay=30000,visit="alone",to="On Thin Ice"},
 food={name="Aisha",pay=20000,visit="both",to="Freckle Bitch's",heal=true},
 liquor={name="Aisha",pay=20000,visit="both",to="the liquor store"},
 carnage={name="Gat",pay=100000,fight=true},
 burger={name="Gat",pay=20000,visit="both",to="Freckle Bitch's",heal=true},
 guns={name="Gat",pay=30000,visit="both",to="Friendly Fire"},
 sweep={name="Julius",pay=80000,sweep=true,limit=150},
 call={name="Troy",pay=30000,visit="call"}
}
local order={"club","scout","records","clothes","jewelry","food","liquor","carnage","burger","guns","sweep","call"}
local function Ride() return require("inner_rides") end
local function clock(s) return s.data.clock or 0 end
local function bag(s,key) s.data[key]=s.data[key] or {};return s.data[key] end
local function level(s,name) return math.max(1,s:level(name)-1) end
local function tier(s,name) return s:level(name)>=3 and 2 or 1 end
local function words(s) return File[s.job.name].kinds[s.job.kind] end
local function say(s,w,key,list)
 if not list or #list==0 then return end
 local text=Ride().line(s,w,s.job.name,"job."..s.job.kind.."."..key,list)
 Ride().speak(s,text)
 if text then s.job.said=s.elapsed end
 return text
end
local function tiered(s,w,key,list) list=list or words(s)[key];return say(s,w,key..tier(s,s.job.name),list[tier(s,s.job.name)]) end

-- ------------------------------------------------------------ asking
-- What they could ask for now, by the places the city has for it.
local function open(s,w,name)
 local out={}
 if name=="Lin" or not File[name] or s:level(name)<2 or not w.jobs then return out end
 if name=="Aisha" and w.vk02~="complete" then return out end
 for _,kind in ipairs(order) do
  local row=J.kinds[kind]
  local places=w.jobs[kind]
  if row.name==name and places and #places>=(row.scout or 1) then out[#out+1]=kind end
 end
 return out
end
function J.open(s,w,name) return Ride().open(s,w,name) and #open(s,w,name)>0 end
function J.ask(s,name) return File[name].ask[level(s,name)] end
local function choose(s,n) return 1+math.min(n-1,math.floor((s.api.random and s.api.random() or 0)*n)) end
local function make(s,w,name,want)
 local list=want and {want} or open(s,w,name)
 local before=(s.data.jobLast or {})[name]
 if #list>1 then for i,kind in ipairs(list) do if kind==before then table.remove(list,i);break end end end
 local kind=list[choose(s,#list)]
 local row,places=J.kinds[kind],{}
 for i,p in ipairs(w.jobs[kind]) do places[i]=p end
 local job={kind=kind,name=name,stage="go",nerve=100,time=0,footage=0,crowd=0,away=0,calm=0,leg=1,places={}}
 for _=1,row.scout or 1 do job.places[#job.places+1]=table.remove(places,choose(s,#places)) end
 job.place=job.places[1]
 if row.fight then job.peak=math.min(5,3+(bag(s,"jobDone")[name.."."..kind] or 0)) end
 if row.sweep then
  local r=s.api.random and s.api.random() or 0
  job.style=r<1/3 and "foot" or r<2/3 and "his" or "yours"
 end
 if name=="Aisha" and (s.api.random and s.api.random() or 1)<J.press then if kind=="records" then job.recognized=true else job.press="due" end end
 return job
end
-- face: standing in front of them.
-- want: that one and no other.
function J.offer(s,w,name,face,want)
 local R=Ride()
 local f,l=File[name],level(s,name)
 if s.phase~="idle" or s.result or not R.allowed(s,w,name) or #open(s,w,name)==0 then return Status.line(s,w,name,"away") end
 if not R.ready(s,w,name) then
  local gone=w.absent and w.absent[name]==false and not (w.guests and w.guests[name])
  return R.decline(s,w,name,face,not gone and not w.partySpace and "full" or "away",f.ask[l])
 end
 local refuse=(bag(s,"jobNext")[name] or 0)>clock(s)
 local job=make(s,w,name,want)
 local text=R.line(s,w,name,"job."..(refuse and "no" or job.kind..".offer")..l,refuse and f.no[l] or f.kinds[job.kind].offer[l])
 if not text then return R.decline(s,w,name,face,"away",f.ask[l]) end
 s:begin("ride_offer")
 s.rider,s.named,s.job,s.face=name,true,job,face or nil
 R.write(s,"Playa","job.ask",f.ask[l],name)
 R.write(s,name,"job."..name..(refuse and ".no" or ".offer"),text)
 if refuse then s:stop("not now") end
 return text
end
-- One the player has done before, asked for by its name and taken at once.
function J.can(s,w,name,kind)
 if not Ride().open(s,w,name) then return false end
 for _,k in ipairs(open(s,w,name)) do if k==kind then return true end end
 return false
end
function J.redo(s,w,name,kind)
 if not J.can(s,w,name,kind) then return end
 if not (w.vehicle and w.car and w.seat) then return "Get in a car with a free seat first." end
 local text=J.offer(s,w,name,nil,kind)
 if s.phase=="ride_offer" then J.choices(s,w)[1][2]() end
 return text
end
function J.choices(s,w)
 local R=Ride()
 local name,token=s.rider,s.token
 local lv=s:level(name)
 local say_=require("inner_playa").say
 local list={}
 local function add(label,fn)
  list[#list+1]={label,function()
   if token~=s.token or not s.job or not R.allowed(s,w,name) then return "Expired choice" end
   return fn()
  end}
 end
 if s.phase=="ride_offer" then
  local yes=R.yes(s,lv,w)
  add(yes,function()
   if s.phase~="ride_offer" then return "Expired choice" end
   R.write(s,"Playa",s.face and "job.here" or "job.accept",yes,name)
   s:reserve(w,"ride")
   if s.phase=="pickup" and not s.face and w.hasRide==false then
    return R.write(s,name,"job.wheels",require("inner_street").wheels(s,name))
   end
  end)
  if not s.asked then add(say_("details",lv),function()
   s.asked=true
   R.write(s,"Playa","job.what",say_("details",lv),name)
   local text=R.line(s,w,name,"job."..s.job.kind..".what",words(s).what)
   return text and R.write(s,name,"job."..name..".what",text)
  end) end
  add(say_("later",lv),function() R.write(s,"Playa","job.later",say_("later",lv),name);s:stop("deferred") end)
  return list,name.." | Favor"
 end
 list[1]=R.quit(s,w,name)
 return list,name.." | Favor"
end

-- ------------------------------------------------------------ trust and money
-- It went wrong. A few points go; once alone it never costs a level (inner_trust.lua).
function J.dock(s,name)
 local lost=require("inner_trust").lose(s,name,"bad",{points=J.loss,calm=true})
 if lost<=0 then return end
 local l=bag(s,"jobLost")
 l[name]=(l[name] or 0)+lost
end
local function pay(s,amount) require("inner_gifts").money(s,s.job.name,amount) end
local function later(s,name,seconds) Ride().later(s,name,seconds) end
-- The outing ended on its own: the hospital, an arrest, or left behind.
function J.broken(s) J.dock(s,s.job.name);later(s,s.job.name,J.sulk) end
-- They were shot down. Or they went off by themselves, and then it is a ride that was left.
function J.lost(s,w)
 if w.fell~=s.owned then s:signal(s.token,"abandoned");return end
 local name=s.job.name
 J.broken(s)
 require("inner_hospital").fell(s,w,name)
 s:stop("lost actor")
end
local function finish(s,w)
 local R,job=Ride(),s.job
 local name,l,row=job.name,level(s,job.name),J.kinds[job.kind]
 local text,id
 if job.failed then
  J.dock(s,name);later(s,name,J.sulk)
  pay(s,row.pay*J.share)
  text,id=R.line(s,w,name,"job.sour"..l,File[name].sour[l]),"sour"
 else
  local key=name.."."..job.kind
  local done=bag(s,"jobDone")
  local first=not done[key]
  require("inner_ledger").out(s,name)
  if first then require("inner_gifts").thank(s,w,name) end
  done[key]=(done[key] or 0)+1
  bag(s,"jobLast")[name]=job.kind
  P.award(s,name,"job."..key,J.points)
  -- Half of what an earlier one cost comes back.
  local lost=bag(s,"jobLost")
  if lost[name] then
   P.set(s,name,P.pointsFor(s,name)+lost[name]//2)
   lost[name]=nil
  end
  require("inner_trust").ease(s,name,2)
  later(s,name,Ride().rest)
  pay(s,row.pay*(first and 1 or J.again)*(job.empty and .5 or 1))
  text,id=R.line(s,w,name,"job."..job.kind..".done"..l,words(s).done[l]),"done"
 end
 if job.filmed then
  local days=choose(s,2)
  s.data.pressBreak={day=w.calendar and w.calendar+days,days=days}
  text="I'm laying low. Don't come looking for me at the church."
 end
 if s.api.farewell then s.api.farewell(s.owned) end
 R.mail(s,name,"job."..name.."."..id,text)
 s:stop(id)
end

-- ------------------------------------------------------------ on the way
local function stage(s,name,loose)
 local job=s.job
 job.stage,job.time,job.loose,job.calm,job.away=name,0,loose or nil,0,0
 -- Whoever is still on foot gets the time to climb in first.
 if name=="home" then s.phase,job.loose="dropoff",true end
end
-- It went wrong, for good. They still want to go home.
local function sour(s,w,list)
 local job=s.job
 if job.failed then return end
 job.failed,job.press=true,nil
 if list then say(s,w,"press.fail",list) else tiered(s,w,"fail") end
end
local function warn(s,w,key,list)
 local job=s.job
 job.warned=job.warned or {}
 if job.warned[key] then return end
 job.warned[key]=true
 say(s,w,key,list)
end
-- How much of this driving they will put up with.
local function nerves(s,w,dt)
 local job=s.job
 local cost=0
 local hit=w.impact and w.impact~=job.impact
 job.impact=w.impact
 if job.name=="Gat" then
  job.slow=w.speed<5 and not w.apart and (job.slow or 0)+dt or 0
  if job.slow>8 then cost=2.2*dt end
 else
  if job.kind=="scout" then
   -- A dent is not a witness. Sustained speeding and drifting draw eyes.
   local speed=w.speed or 0
   cost=dt*(math.min(4,math.max(0,speed-21)*.24)+(w.slide and speed>10 and 1.2 or 0))
   if w.cops then cost=cost+((w.job.stars==1 and .55 or 2.5)*dt) end
   if w.job.tooClose then cost=cost+dt*2 end
  else
   if hit then cost=9 end
   if w.cops then cost=cost+dt end
  end
  if w.gang then cost=cost+.6*dt end
 end
 job.nerve=math.max(0,math.min(100,job.nerve-cost+(cost==0 and .35*dt or 0)))
 if job.nerve<=0 then sour(s,w);return true end
 if job.nerve<45 then warn(s,w,"close",words(s).close) end
 if job.kind~="scout" and cost>0 and job.nerve<75 then
  local i=job.nerve<20 and 3 or job.nerve<45 and 2 or 1
  if i~=2 and (job.warning or 0)<i then
   job.warning=i
   local line=require("inner_weather").warning(s,w,job.name,i)
   if line then Ride().speak(s,line) end
  end
 end
end
-- The news van. It is asked for a little way into the drive and does the rest by itself.
local function press(s,w,dt)
 local job=s.job
 if not job.press or job.press=="lost" or job.failed then return end
 if job.kind=="records" and w.job.safeDistance then job.press=nil;return end
 if job.press=="tip" then
  job.lead=(job.lead or 0)+dt
  if job.lead>=5 then job.press="on" end
  return
 end
 if w.job.noPress then job.press=nil;return end
 if job.press=="due" then
  if w.speed>8 then job.lead=(job.lead or 0)+dt end
  if (job.lead or 0)>=12 then job.press="on" end
  return
 end
 local file=File.Aisha.press
 if w.job.vanGone then
  job.press="lost"
  if job.seen then say(s,w,"press.lost",file.lost) end
  return
 end
 local d=w.job.van
 if not d then return end
 if not job.seen then
  if d>70 then return end
  job.seen=true
  say(s,w,"press.start",file.start)
 end
 job.footage=math.max(0,math.min(100,job.footage+(d<J.van and J.film or -J.fade)*dt))
 if job.footage>=100 and job.kind=="records" then
  job.filmed,job.press=true,nil
  say(s,w,"records.caught",{"They got my face. Just take me back.","There goes my cover. I need a couple days."})
  return
 end
 if job.footage>=100 then sour(s,w,file.fail);return true end
 if job.footage>=65 then warn(s,w,"press.close",file.close) end
end
local function chatter(s,w,key,list,gap)
 if s.elapsed-(s.job.said or 0)<gap or s.rideLine then return end
 local job=s.job
 job.said=s.elapsed
 -- On the road there is always something else to talk about.
 if not say(s,w,key,list) and w.driver and not job.loose and not job.failed then Ride().speak(s,Ride().chat(s,w,job.name)) end
end
function J.start(s,w) tiered(s,w,"go") end
local function wanted(w) return w.cops or (w.job.stars or 0)>0 end
local function together(s,w) return w.driver and w.seated==s.owned and not w.apart end

function J.step(s,w,dt)
 local job=s.job
 local row=J.kinds[job.kind]
 local name=job.name
 w.job=w.job or {}
 local c=w.job
 s.wait,s.elapsed,job.time=0,s.elapsed+dt,job.time+dt
 if s.rideLine and s.elapsed>=(s.lineUntil or 0) then s.rideLine=nil end
 -- Too far from each other: a word about it, then they make their own way.
 if job.loose then
  job.away=c.far and job.away+dt or 0
  if job.away>=20 then s:signal(s.token,"abandoned");return end
 elseif w.separated then s:signal(s.token,"abandoned");return end
 local st=job.stage
 local with=together(s,w)
 if st=="home" and with then job.loose=nil end
 if (st=="go" or st=="home") and with then
  if press(s,w,dt) then stage(s,"home");return end
  if not job.failed and job.press=="due" and st=="home" then job.press=nil end
 end
 if st=="go" or st=="look" then
  if not job.failed and with and nerves(s,w,dt) then stage(s,"home");return end
 end
 if st=="go" then
  -- On his corner it starts when the player gets there, whoever sits where: the rivals have eyes.
  local there=row.sweep and (job.style~="foot" or w.speed==0 or not with) or (w.speed==0 or row.scout and w.speed<=2) and with
  if c.near and there and (not wanted(w) or row.fight or row.sweep) then
   job.press=job.press~="due" and job.press or nil
   if row.fight then stage(s,"fight",true);tiered(s,w,"arrive")
   elseif row.sweep then stage(s,"clear",true);tiered(s,w,job.style)
   elseif row.scout then stage(s,"look");tiered(s,w,"arrive")
   else stage(s,"inside",true);tiered(s,w,"arrive") end
   return
  end
  if not s.rideLine and job.time>10 and job.nerve>75 then
   local text=require("inner_weather").flurry(s,w,name,3)
   if text then Ride().speak(s,text) end
  end
  chatter(s,w,"go"..tier(s,name),words(s).go[tier(s,name)],18)
 elseif st=="look" then
  if not c.near or not with then stage(s,"go");return end
  if w.speed>2 then job.time=math.max(0,job.time-dt);return end
  if job.time<J.look then return end
  if job.leg>=row.scout then
   if c.safe and not wanted(w) and (s.api.random or math.random)()<.14 then
    stage(s,"bonus",true)
    say(s,w,"bonus",{"Change of plans. Let's go in and crack that safe.","They're wide open. You get the safe, I'll watch the door."})
   else stage(s,"home");tiered(s,w,"back") end
   return
  end
  job.leg=job.leg+1
  job.place=job.places[job.leg]
  stage(s,"go")
  tiered(s,w,"back")
 elseif st=="bonus" then
  if c.opened then
   stage(s,"home");say(s,w,"safe",{"That's it. Let's get out of here.","We're done here. Get the car."})
  elseif job.time>90 or c.safe==nil or c.safe==false or wanted(w) then
   stage(s,"home");say(s,w,"leave",{"Forget it. We got what we came for.","Too late. Get us out of here."})
  end
 elseif st=="inside" then
  if row.visit=="call" and not job.failed then
   job.crowd=c.crowd and job.crowd+dt or math.max(0,job.crowd-dt*.25)
   if job.crowd>=2 then warn(s,w,"close",words(s).close) end
   if job.crowd>=10 then sour(s,w)
   elseif job.time>6 then chatter(s,w,"wait",words(s).wait,9) end
  end
  if c.returned then
   stage(s,"home")
   if not job.failed and job.recognized then
    job.press="tip"
    say(s,w,"records.tip",{"The cashier called me by my name. Let's get out of here.","That girl by the door knew who I was. She's on the phone now."})
   elseif not job.failed then tiered(s,w,"back") end
  end
 elseif st=="fight" then
  if c.hurt then warn(s,w,"close",words(s).close) end
  if job.time>=J.fight[job.peak-2] then stage(s,"lose",true);tiered(s,w,"lose",File.Gat.lose);return end
  chatter(s,w,"fight"..tier(s,name),File.Gat.fight[tier(s,name)],13)
 elseif st=="lose" then
  if c.hurt then warn(s,w,"close",words(s).close) end
  job.calm=not wanted(w) and not w.gang and job.calm+dt or 0
  if job.calm>=3 then stage(s,"home");tiered(s,w,"back") end
 elseif st=="clear" then
  -- Nobody could be put there: a quiet corner is good news too.
  if not c.left then
   if job.time>=25 then job.empty=true;stage(s,"home");say(s,w,"empty",words(s).empty) end
   return
  end
  if c.left==0 then stage(s,"home");tiered(s,w,"back");return end
  if job.time>=row.limit then stage(s,"home");sour(s,w);return end
  if job.time>=row.limit-35 then warn(s,w,"close",words(s).close) end
  chatter(s,w,"shout",words(s).shout,14)
 elseif st=="home" then
  if w.atDrop and w.speed==0 and with then finish(s,w);return end
  if with then
   local list=job.failed and require("inner_ride_more")[name].way.empty[tier(s,name)] or nil
   if list or not job.failed then chatter(s,w,"home",list or {},20) end
  end
 end
end

-- ------------------------------------------------------------ the panel
-- What there is to do and what is counted (inner_field.lua shows it): goal and key for the notice,
-- part and label for a meter, timer for a clock, count for a counter.
function J.status(s,w)
 local job=s.job
 local row,name,st=J.kinds[job.kind],job.name,job.stage
 local c=w and w.job or {}
 local clock_=require("inner_screen").clock
 local function out(goal,key,more)
  local o=more or {}
  o.goal,o.key=goal,key
  return o
 end
 if job.loose and c.far then return out("Get back to "..name,name) end
 if job.press=="on" and job.seen and (st=="go" or st=="home") then
  return out("Lose the news van","news van",{part=job.footage/100,label="Footage"})
 end
 if st=="go" then
  if c.near and wanted(w) and not row.fight and not row.sweep then return out("Lose the police first","police") end
  local area=job.place.label
  if row.scout then
   return out(c.tooClose and "Back up so Dex can watch from across the street" or "Pull over 10 to 35 metres away for Dex","Dex",{part=1-job.nerve/100,label="Heat",count=string.format("Places  %d/%d",job.leg-1,row.scout)})
  end
  local more=job.nerve<70 and {part=job.nerve/100,label="Patience"} or nil
  if row.to then return out("Take "..name.." to "..row.to,keyword(row.to),more) end
  if row.fight then return out("Take Gat to "..area,keyword(area),more) end
  if row.sweep then return out("Drive Julius to "..area,keyword(area),more) end
  return out("Find Troy a quiet spot","quiet spot",more)
 elseif st=="look" then
  return out("Stay nearby while Dex watches","Dex",{part=1-job.nerve/100,label="Heat",timer=clock_(J.look-job.time),count=string.format("Places  %d/%d",job.leg-1,row.scout)})
 elseif st=="bonus" then
  return out("Go inside and open the safe with Dex","safe",{timer=clock_(90-job.time)})
 elseif st=="inside" then
  if c.back then return out("Get back in the car with "..name,name) end
  if row.visit=="both" then return out("Walk in with "..name,name) end
  if job.failed then return out("Wait for "..name.." at the car",name) end
  if row.visit=="call" then return out("Stay by the car and give Troy room","Troy") end
  return out("Wait in the car for "..name,name)
 elseif st=="fight" then
  return out("Keep Gat alive","Gat",{timer=clock_(J.fight[job.peak-2]-job.time)})
 elseif st=="lose" then return out("Lose the heat or find a Forgive and Forget","Forgive and Forget")
 elseif st=="clear" then
  local more={timer=clock_(row.limit-job.time)}
  if not c.left or c.left==0 then return out("Check the corner","corner",more) end
  more.count=c.left.." left"
  if job.style=="foot" then return out("Get out and clear the corner","corner",more) end
  if job.style=="his" then return out("Drive past and let Julius shoot","Julius",more) end
  return out("Clear the corner from the car","corner",more)
 end
 if job.loose then return out("Get back in the car with "..name,name) end
 local where=Ride().tastes[name].where
 return out("Bring "..name.." back to "..where,keyword(where))
end
return J
