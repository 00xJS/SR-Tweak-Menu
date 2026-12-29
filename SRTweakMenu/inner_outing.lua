-- Three of them out together: the player and two others, in one car. Four kinds:
-- houses (Gat and Aisha look at places in the suburbs), roll (Gat and Lin against a corner), hang (Gat and Lin, an hour off)
-- and last (Lin's last night with them, before "Merry Christmas, Mr. Sharp"; once).
-- It is crew work as far as the rest of the mod can tell (s.task with outing=true), so it runs where that runs and blocks
-- what that blocks. inner_tasks.lua hands every step over to here. The city's half is inner_outing_field.lua. It reports in
-- w.task: all (everybody sits in the car), short (somebody finds no seat), near, back (after a visit, everybody in the car
-- again), here (all three stand at the spot), left (rivals), far, van, vanGone, noPress, home, dropped, lost, down.
local P=require("inner_progress")
local F=require("inner_facts")
local Words=require("inner_outing_words")
local O={rest=1500,ask=90,patience=20,limit={gather=300,drive=600,fight=420,far=110,scene=60},
 -- apart, in meters: from mute on nobody talks, past gone for wait seconds it is over, past lost nobody waits.
 apart={mute=25,lost=40,gone=60,wait=10,off=150,soon=2},gap={5,10},first=6,
 press=.35,ambush=.4,johnny=.4,pay={lessons=30000,houses=60000,roll=80000,hang=20000,last=0},points=4}
O.kinds={lessons={"Lin","Aisha"},houses={"Gat","Aisha"},roll={"Gat","Lin"},hang={"Gat","Lin"},last={"Lin","Gat"}}
O.gives={Gat={"houses","roll","hang"},Aisha={"houses","lessons"},Lin={"roll","hang","last","lessons"}}
-- World Viewer, sr_chunk40. Street edge paired with the actual E29/E30/E34 entrance.
O.houses={
 {447.8,22.7,-2029.1,door={432.4,24.2,-2020.9}},
 {335.4,21,-1773.1,door={319.6,21.9,-1762.8}},
 {302.7,22.3,-1855.9,door={286.8,23.6,-1845}},
 {251.8,18.4,-1800,door={268.8,19.7,-1808.5}},
 {315.6,22.2,-1904.6,door={310,23.2,-1895.9}},
 {308.3,26,-1973.5,door={305,26.9,-1983.4}},
 {433.7,22.4,-1965.4,door={449.8,23.2,-1969.6}},
 {218,20.2,-1881,door={204,21.6,-1881.5}},
 {319.4,22.2,-1816.6,door={306.1,23.4,-1813.1}},
 {235.1,19.6,-1838.9,door={246.8,20.4,-1842.1}}}
-- Where an evening can go. walk: nothing goes black, they stand there and drink.
O.places={
 {kind="food",what="Freckle Bitch's",key="Freckle Bitch's",minutes={25,40}},
 {kind="club",what="the nightclub",key="nightclub",minutes={90,140},hours={20,3}},
 {kind="show",what="the Ultor Dome",key="Ultor Dome",minutes={100,140},hours={17,23}},
 {kind="gun",what="Friendly Fire",key="Friendly Fire",minutes={25,40},hours={8,22},only="last",
  list={{nav="shops_sr_city_$sr_gun_out",at={-685,-3.9,113.1}},{nav="shops_sr_city_$apart_gun_out",at={644.3,-3.9,457.6}}}},
 -- The empty lot next to the dome. The wall around it has a hole on the water side: that is where they stand.
 {kind="park",what="the water by the Ultor Dome",key="water",only="last",walk=true,
  list={{at={1113.4,3.8,-820},stand={1113.7,3.8,-832.5},look={1113.7,3.8,-860}}}}}
O.rim={nav="shops_sr_city_$arena_mech_out",at={820.7,-3.9,-237.4}}
local function clock(s) return s.data.clock or 0 end
local function dice(s) return math.min((s.api.random or math.random)(),.9999) end
local function any(s,list) return list[1+math.floor(dice(s)*#list)] end
local function between(s,v) return v[1]+(v[2]-v[1])*dice(s) end
local function flat(a,b) return math.sqrt((a[1]-b[1])^2+(a[3]-b[3])^2) end
local function tier(l) return l>=3 and 2 or 1 end
local function past(w,id) return w[id]=="complete" or type(w.past)=="table" and w.past[id]==true end
local function fresh(w,id) return (w[id]==nil or w[id]=="unstarted") and not (type(w.past)=="table" and w.past[id]) end
-- "Merry Christmas, Mr. Sharp" is the next one with Lin.
function O.edge(w) return past(w,"wr05") and w.wr06=="unstarted" and fresh(w,"wr06") end
-- Her last night is over: from here to that mission she is busy.
function O.busy(s) return s.data.linLast~=nil end

-- ------------------------------------------------------------ what is said
function O.timed(t,w,text)
 if t.kind~="last" or not text then return text end
 local h=w and w.hour
 local period=not h and "today" or h<5 and "this late" or h<12 and "this morning" or h<17 and "this afternoon" or h<21 and "this evening" or "tonight"
 if h and (h<5 or h>=21) then
  if h<5 then return (text:gsub("Tonight%?","Right now?"):gsub("Keep your phone on tonight","Keep your phone on till sunrise")) end
  return text
 end
 local cap=period:sub(1,1):upper()..period:sub(2)
 return (text:gsub("Good night, Johnny","See you, Johnny"):gsub("Good night","Good time"):gsub("a free night","a few hours"):gsub("a night out","a few hours out")
 :gsub("In the middle of the night","On this short notice"):gsub("the first night in months","the first time in months"):gsub("other night","other time")
 :gsub("all night","the whole time"):gsub("one night","one day"):gsub("best night","best day"):gsub("good night","good time")
 :gsub("Go get some sleep. I'm gonna sit up a while.","Go on. I'm gonna hang around a while."):gsub("At this hour%?","Now?"):gsub("Not tonight","Not now"):gsub("Tonight",cap):gsub("tonight",period))
end
local function fill(t,text) return (text:gsub("%%g",require("inner_tasks").gangs[t.foe] or "somebody")) end
local function fits(w,rows)
 for _,l in ipairs(rows) do if not F.fits(w,l[1],l[2]) then return false end end
 return true
end
local function open(s,w,v)
 for _,id in ipairs(v.after or {}) do if not past(w,id) then return false end end
 return true
end
local function heard(s) s.data.outHeard=s.data.outHeard or {};return s.data.outHeard end
-- Of a list, the one that was heard least. Which of those is up to chance. Counted at once.
local function deal(s,w,t,key,list,level)
 local h,best,least=heard(s),{},nil
 for i,v in ipairs(list) do
  local rows=v.text and {{v.who,v.text}} or type(v[1])=="table" and v or {v}
  local n=h[key.."."..i] or 0
  if open(s,w,v) and (v.level or 1)<=(level or 1) and fits(w,rows) and not (t.used and t.used[key.."."..i]) then
   if not least or n<least then best,least={},n end
   if n==least then best[#best+1]=i end
  end
 end
 if #best==0 then return end
 local i=any(s,best)
 h[key.."."..i]=least+1
 t.used=t.used or {};t.used[key.."."..i]=true
 local v=list[i]
 return v.text and v or type(v[1])=="table" and v or {v}
end
O.deal=deal
local function level(s,t)
 if t.kind=="last" then return s:level("Lin") end
 return math.min(s:level(t.crew[1]),s:level(t.crew[2]))
end
local function start(t,rows) if rows then t.lines,t.i=rows,0;t.hold=math.min(t.hold or 0,.4) end end
O.start=start
-- One line after the other. True while somebody talks or an answer is waited for.
local function talk(s,w,t,dt,quiet)
 -- Too far away to hear any of it. What was being said waits, a question does not.
 if t.mute then t.q=nil return true end
 t.hold=(t.hold or 0)-dt
 local q=t.q
 if q then
  if quiet then t.q=nil return false end
  q.left=q.left-dt
  if q.left<=0 then O.answer(s,w,nil) end
  return true
 end
 if t.hold>0 then return t.lines~=nil end
 if t.lines then
  t.i=t.i+1
  local l=t.lines[t.i]
  while l and t.gone and t.gone[l[1]] do t.i=t.i+1;l=t.lines[t.i] end
  if l then
   if s.api.say then s.api.say(l[1],O.timed(t,w,fill(t,l[2]))) end
   t.hold=2.2+#l[2]*.055
   return true
  end
  t.lines,t.hold=nil,between(s,O.gap)
  if t.after then local f=t.after;t.after=nil;f() end
  return true
 end
 return false
end
local function ask(s,w,t,v)
 local lv=s:level(v.who)
 t.q={who=v.who,text=O.timed(t,w,v.text),say={O.timed(t,w,v.say[1][lv]),O.timed(t,w,v.say[2][lv])},back=v.back,late=v.late,left=v.quick or O.patience,most=v.quick}
end
-- pick: 1 or 2, or nil for nothing said.
function O.answer(s,w,pick)
 local t=s.task
 local q=t and t.q
 if not q then return end
 t.q=nil
 t.answers=t.answers or {}
 t.answers[#t.answers+1]=pick or 0
 t.hold=pick and .5 or 0
 start(t,pick and q.back[pick] or {q.late})
 return true
end
-- For the box at the wheel (inner_answers.lua): who asks, what can be said, how much time is left.
function O.window(s)
 local t=s and s.task
 local q=t and t.outing and t.q
 if not q then return end
 local rows={}
 for i,label in ipairs(q.say) do rows[i]={label=label,run=function() if t.q==q then O.answer(s,O.w,i) end end} end
 rows[3]={label="Stay Quiet",run=function() if t.q==q then O.answer(s,O.w,nil) end end}
 return q,rows,q.most and math.max(0,q.left/q.most) or nil
end
-- What two people in a car find to say, and every third time something for the player.
local function chat(s,w,t,dt,key,list)
 if talk(s,w,t,dt) or t.hold>0 then return end
 t.turn=(t.turn or 0)+1
 local W=Words[t.kind]
 if t.turn%2==0 and W.questions and not t.homely then
  local v=deal(s,w,t,t.kind..".q",W.questions,level(s,t))
  if v then ask(s,w,t,v);return end
 end
 local rows=deal(s,w,t,t.kind.."."..key,list,level(s,t))
 if rows then start(t,rows) else t.hold=30 end
end

-- ------------------------------------------------------------ getting it started
-- Somebody can come along: at the church, or nowhere in particular.
local function reach(s,w,name)
 if not P.present(s,w,name) then return false end
 if w.leaving and w.leaving[name]=="work" then return false end
 return w.guests and w.guests[name]~=nil or w.absent and w.absent[name]==true
end
local function corner(s,w)
 local out={}
 for _,v in ipairs(w.tasks and w.tasks.turf or {}) do
  if v.owner==0 or v.owner==1 then
   for _,foe in ipairs(w.tasks.rivals or {}) do if foe==v.owner then out[#out+1]=v end end
  end
 end
 return out
end
local function hours(w,h)
 if not h or not w.hour then return true end
 if h[1]<h[2] then return w.hour>=h[1] and w.hour<h[2] end
 return w.hour>=h[1] or w.hour<h[2]
end
function O.spots(s,w,kind)
 local Wish,out=require("inner_wish"),{}
 for _,v in ipairs(O.places) do
  if (not v.only or v.only==kind) and hours(w,v.hours) then
   local best,d
   for _,x in ipairs(v.list or w.wishes and w.wishes[v.kind] or Wish.places[v.kind] or {}) do
    local e=w.here and flat(w.here,x.at) or 0
    if not d or e<d then best,d=x,e end
   end
   if best then out[#out+1]={nav=best.nav,at=best.at,what=v.what,key=v.key,minutes=v.minutes,walk=v.walk,kind=v.kind,stand=best.stand,look=best.look} end
  end
 end
 return out
end
function O.can(s,w,name)
 if not require("inner_progress").work(w,name) then return {} end
 local out={}
 if (w.tasks and w.tasks.room or 0)<2 then return out end
 for _,kind in ipairs(O.gives[name] or {}) do
  local c=O.kinds[kind]
  local ok=reach(s,w,c[1]) and reach(s,w,c[2])
  for j=1,2 do
   local n=c[j]
   if n=="Gat" and require("inner_late").angry(w) or ((s.data.calledOff or {})[n] or 0)>clock(s) then ok=false end
  end
  if kind=="lessons" then
   ok=ok and not O.edge(w) and not O.busy(s) and s:level("Lin")>=2 and s:level("Aisha")>=2 and ((s.data.outDone or {}).lessons or 0)<3
  elseif kind=="houses" then ok=ok and past(w,"vk02")
  elseif kind=="roll" then ok=ok and #corner(s,w)>0
  elseif kind=="last" then ok=ok and O.edge(w) and not O.busy(s) end
  -- Once it is that late, she asks for one thing.
  if kind~="last" and c[2]=="Lin" and (O.edge(w) or O.busy(s)) then ok=false end
  if ok and (not O.want or O.want==kind) then out[#out+1]=kind end
 end
 return out
end
local function shuffled(s,list)
 local rest,out={table.unpack(list)},{}
 while #rest>0 do out[#out+1]=table.remove(rest,1+math.floor(dice(s)*#rest)) end
 return out
end
function O.make(s,w,name)
 local can=O.can(s,w,name)
 if #can==0 then return end
 local before=s.data.outBefore
 if #can>1 then for i,k in ipairs(can) do if k==before then table.remove(can,i);break end end end
 local kind=any(s,can)
 local t={outing=true,name=name,kind=kind,crew=O.kinds[kind],stage="gather",time=0,team=0,n=1,stops={}}
 if kind=="lessons" then
  t.lesson=((s.data.outDone or {}).lessons or 0)+1
  t.stops[1]=({{at={490.8,17.83,-1617.66},what="the suburbs",key="suburbs"},
   {at={-419.82,32.47,-1687.96},what="the High End",key="High End"},
   {at={-994.76,15.14,-995.85},what="Downtown",key="Downtown"}})[t.lesson]
 elseif kind=="houses" then
  -- Not two next door to each other, and not the ones from last time first.
  local seen=s.data.housesSeen or {}
  local list=shuffled(s,O.houses)
  table.sort(list,function(a,b) return (seen[a[1]..""] or 0)<(seen[b[1]..""] or 0) end)
  for _,at in ipairs(list) do
   local far=true
   for _,v in ipairs(t.stops) do if flat(v.at,at)<70 then far=false end end
   if far and #t.stops<(O.count or 2+math.floor(dice(s)*2)) then t.stops[#t.stops+1]={at=at,what=#t.stops==0 and "the first house" or "the next house",key="house",minutes={8,20}} end
  end
  local kings
  for _,foe in ipairs(w.tasks.rivals or {}) do kings=kings or foe==1 end
  local n=dice(s)
  t.twist=n<O.press and "press" or kings and n<O.press+O.ambush and "ambush" or nil
  if t.twist=="ambush" then t.foe=1 end
  t.johnny=t.twist=="ambush" and dice(s)<O.johnny or nil
 elseif kind=="roll" then
  local v=any(s,corner(s,w))
  t.place,t.foe=v,v.owner
  t.stops[1]={at=v.at,nav=v.nav,what=v.label,key=v.label,fight=true}
 else
  local spots=O.spots(s,w,kind)
  if #spots==0 then return end
  t.stops[1]=any(s,spots)
 end
 return t
end
local function say(s,w,name,key,list)
 if s.words then s.words:now(s,w);return s.words:turn("out."..key.."."..name,name,list) or list[1] end
 return any(s,list)
end
local function told(s,who,id,text,name)
 table.insert(s.data.history,{who=who,id=id,text=text,read=true,contact=who=="Playa" and name or nil,channel="in person"})
 return text
end
local function rest(s,name,time) s.data.outNext=s.data.outNext or {};s.data.outNext[name]=clock(s)+(time or O.rest) end
local function free(s,w,name)
 return s.phase=="idle" and not s.result and not s.task and not s.taskAsk and P.present(s,w,name) and not require("inner_theft").busy(s) and not s.data.tagJob
end
function O.phone(s,w,name)
 if name~="Lin" or not O.edge(w) or O.busy(s) or not free(s,w,name) then return {} end
 local a=s.outAsk
 if a and clock(s)-a.at<=O.ask and (a.name~=name or a.task.kind~="last") then return {} end
 local out=O.rows(s,w,name)
 for _,r in ipairs(out) do
  local run=r[2]
  r[2]=function()
   if not O.edge(w) or O.busy(s) then return "Expired choice" end
   local n=#s.data.history
   local text=run()
   for i=n+1,#s.data.history do s.data.history[i].channel="sms" end
   return text
  end
 end
 return out
end
function O.rows(s,w,name)
 if not require("inner_progress").work(w,name) then return {} end
 if not O.gives[name] then return {} end
 local Say,lv=require("inner_playa").say,s:level(name)
 local a=s.outAsk
 if a and (a.name~=name or s.task or clock(s)-a.at>O.ask) then s.outAsk,a=nil,nil end
 if not free(s,w,name) then return {} end
 if a then
  local v=Words[a.task.kind]
  local function add(key,fn)
   local label=Say(key,lv)
   return {label,function()
    if s.outAsk~=a or not free(s,w,name) then return "Expired choice" end
    s.outAsk=nil
    told(s,"Playa","out."..key,label,name)
    return told(s,name,"out."..key..".answer",fn(),name)
   end,work=true,only=true}
  end
  local function lines(key) return v[key][name] or v[key] end
  return {add("out_yes",function()
    local valid=false
    for _,k in ipairs(O.can(s,w,name)) do if k==a.task.kind then valid=true end end
    if not valid then return "Expired choice" end
    s.task=a.task
    s.data.outBefore=a.task.kind
    return say(s,w,name,a.task.kind..".yes",lines("yes"))
   end),
   add("out_no",function() rest(s,name,a.task.kind=="last" and 300 or nil);return O.timed(a.task,w,say(s,w,name,a.task.kind..".no",lines("no"))) end)}
 end
 if lv<2 and not O.edge(w) or clock(s)<((s.data.outNext or {})[name] or 0) or #O.can(s,w,name)==0 then return {} end
 local label=name=="Lin" and O.edge(w) and "You, me, Johnny?" or Say("out_ask",lv)
 return {{label,function()
  local t=free(s,w,name) and O.make(s,w,name)
  if not t then return "Expired choice" end
  s.outAsk={name=name,task=t,at=clock(s)}
  told(s,"Playa","out.ask",label,name)
  local v=Words[t.kind].ask
  local list=t.kind=="last" and v[lv] or v[name][tier(lv)]
  return told(s,name,"out."..t.kind,O.timed(t,w,fill(t,say(s,w,name,t.kind..".ask"..lv,list))),name)
 end,work=true}}
end

-- ------------------------------------------------------------ how it goes
local function to(t,stage) t.stage,t.time=stage,0 end
local function finish(s,w,t)
 s.task=nil
 if t.kind=="last" then
  require("inner_rides").mail(s,"Lin","last.soon","I'll see you at the church soon. You can bet on it.")
 end
 for _,n in ipairs(t.crew) do
  rest(s,n)
  P.award(s,n,"out."..t.kind.."."..n.."."..(((s.data.outDone or {})[t.kind] or 0)+1),O.points)
 end
 s.data.outDone=s.data.outDone or {}
 s.data.outDone[t.kind]=(s.data.outDone[t.kind] or 0)+1
 if O.pay[t.kind]>0 then require("inner_gifts").money(s,t.name,O.pay[t.kind]) end
 local l=deal(s,w,{gone=t.gone},t.kind..".done",Words[t.kind].done)
 if l and s.api.say then s.api.say(l[1][1],O.timed(t,w,l[1][2])) end
end
-- apart: the player left them behind, and that is what they text about.
function O.fail(s,w,t,apart)
 s.task=nil
 s.outOver=clock(s)
 for _,n in ipairs(t.crew) do rest(s,n,O.rest/2) end
 -- Her last night was not that, then. She asks again.
 if t.busted then
  if t.released then
   local lines=t.name=="Gat" and {"They let you out? Good. Next time we're takin' my car.","You good? Eesh had me callin' every station in town."}
    or {"Johnny wanted to come get you. I told him one arrest was enough.","Baby, call me when you get home. Forget the houses."}
   require("inner_rides").mail(s,t.name,"out.houses.busted",say(s,w,t.name,"houses.busted",lines))
   if t.kind=="houses" then
    local other=t.name=="Gat" and "Aisha" or "Gat"
    s.data.houseCheck={who=other,untilAt=clock(s)+3600}
   end
  end
  return
 end
 local key=apart and "apart" or "fail"
 local list=Words[t.kind][key][t.name]
 require("inner_rides").mail(s,t.name,"out."..t.kind.."."..key,O.timed(t,w,say(s,w,t.name,t.kind.."."..key,list)))
end
-- After her last night: from now on she is on her own over there.
local function over(s,t)
 s.data.linLast={at=clock(s),level=s:level("Lin"),where=t.stops[1].kind}

end
function O.step(s,w,dt)
 local t=s.task
 local W,c=Words[t.kind],w.task or {}
 if s.phase~="idle" or w.paused then return end
 O.w=w
 if t.busted then
  t.releaseWait=(t.releaseWait or 0)+dt
  if t.released or t.releaseWait>90 then return O.fail(s,w,t,false) end
  return
 end
 local gap,A=c.gap or 0,O.apart
 if c.down or c.lost then return O.fail(s,w,t,c.lost and gap>A.lost) end
 local fights=t.stage=="ambush" or t.stage=="fight"
 if t.stage~="gather" and not fights then
  t.split=gap>A.gone and (t.split or 0)+dt or 0
  if t.split>A.wait or gap>A.off and t.split>A.soon then return O.fail(s,w,t,true) end
  t.mute=gap>A.mute or nil
 else t.split,t.mute=0,nil end
 t.time=t.time+dt
 local stop=t.stops[t.n]
 local function line(key,list,after) start(t,deal(s,w,t,t.kind.."."..key,list,level(s,t)));t.after=after end
 if t.stage=="gather" then
  talk(s,w,t,dt)
  if c.short and not t.told and not t.lines then t.told=true;line("room",W.room) end
  if not c.short then t.told=nil end
  if c.all then to(t,"drive");t.hold=O.first;t.lastImpact=w.impact
  elseif t.time>O.limit.gather then return O.fail(s,w,t) end
  return
 end
 if t.stage=="drive" then
  if t.time>O.limit.drive then return O.fail(s,w,t) end
  if t.kind=="lessons" then
   local n=t.lesson
   local hit=w.impact and w.impact~=t.lastImpact
   t.lastImpact=w.impact
   if (t.clean or 0)<3+n then
    if c.all and w.control and w.driver~=false and (w.speed or 0)>=14+n*3 and not hit and not w.bump then t.clean=(t.clean or 0)+dt
    else t.clean=0 end
   end
   if not t.lessonStarted then t.lessonStarted=true;start(t,W.first[n]) end
   if c.near and c.all and (t.clean or 0)>=3+n then
    start(t,W.turn[n]);to(t,"home");return
   end
   chat(s,w,t,dt,"drive",W.drive)
   return
  end
  -- Nobody goes to look at a kitchen with a camera behind them.
  if t.press=="on" then
   talk(s,w,t,dt,true)
   if c.noPress then t.press="off"
   elseif c.vanGone then t.press="off";if t.shown then start(t,W.pressed) end
   elseif c.van and c.van<70 and not t.shown then t.shown=true;start(t,W.press);t.next=t.time+16
   elseif t.shown and not t.lines and t.time>(t.next or 0) then t.next=t.time+18;line("pressing",W.pressing) end
   if t.shown and t.press=="on" then return end
  end
  if stop.fight then
   if c.near and (c.left or 0)>0 then
    t.q=nil
    start(t,dice(s)<.5 and W.fight or deal(s,w,t,"roll.fights",W.fights))
    to(t,"fight");return
   end
   if c.near and c.left==0 then to(t,"home");return end
  -- Whoever talks finishes the sentence, not the whole story.
  elseif c.near and (not t.lines or t.hold<=dt) then
   t.q,t.lines,t.after=nil,nil,nil
   if t.n==1 and stop.kind==nil and W.stop then start(t,{W.stop}) else line("stops",W.stops) end
   to(t,stop.walk and "spot" or "visit")
   return
  end
  if c.all then chat(s,w,t,dt,"drive",W.drive) else talk(s,w,t,dt) end
  return
 end
 if t.stage=="visit" then
  talk(s,w,t,dt)
  if c.walking and W.walk and not t.walked then t.walked=true;line("walk",W.walk) end
  if not c.back then if t.time>O.limit.scene*3 then O.fail(s,w,t) end return end
  t.walked=nil
  if t.kind=="houses" then local h=s.data.housesSeen or {};s.data.housesSeen=h;h[stop.at[1]..""]=(h[stop.at[1]..""] or 0)+1 end
  if t.twist=="ambush" and t.n==#t.stops then t.lines=nil;start(t,W.ambush);to(t,"ambush");return end
  start(t,deal(s,w,t,t.kind..".seen",W.seen,level(s,t)))
  if t.n<#t.stops then
   t.n=t.n+1
   if t.twist=="press" and t.n==#t.stops then t.press="on" end
   if t.johnny and t.n==#t.stops then t.wheel=true;local l=t.lines;t.after=function() start(t,W.wheel) end end
   to(t,"drive")
  else to(t,"home") end
  return
 end
 -- Nothing goes black here: they stand around, and it is a good evening.
 if t.stage=="spot" then
  if not c.here then
   talk(s,w,t,dt)
   if t.time>O.limit.scene*3 then O.fail(s,w,t) end
   return
  end
  if talk(s,w,t,dt) or t.hold>0 then return end
  t.round=(t.round or 0)+1
  local rows=t.round<=5 and t.round~=3 and deal(s,w,t,"last.park",W.park,level(s,t))
  if t.round==3 then ask(s,w,t,W.parkAsk)
  elseif rows then start(t,rows)
  else start(t,deal(s,w,t,"last.parkEnd",W.parkEnd));to(t,"rise") end
  return
 end
 if t.stage=="rise" then
  talk(s,w,t,dt)
  if c.all then to(t,"home") end
  if t.time>O.limit.gather then return O.fail(s,w,t) end
  return
 end
 if t.stage=="ambush" or t.stage=="fight" then
  talk(s,w,t,dt,true)
  t.away=c.far and (t.away or 0)+dt or 0
  if c.left==0 and t.time>2 then start(t,t.stage=="fight" and deal(s,w,t,"roll.won",W.won,4) or W.won);to(t,"home")
  elseif t.away>3 then
   if t.stage=="fight" then return O.fail(s,w,t,true) end
   start(t,W.ran);to(t,"home")
  elseif t.time>O.limit.fight then return O.fail(s,w,t) end
  return
 end
 -- The way back. With Lin, on her last night, it ends somewhere else first.
 if t.stage=="home" then
  if t.kind=="last" and not t.called then
   if talk(s,w,t,dt) or not c.all then return end
   t.called=true
   local lv=s:level("Lin")
   if lv>=4 then start(t,W.call);t.after=function() t.rim=true;to(t,"drop") end
   else start(t,W.text[lv]);t.after=function() t.leave=true;to(t,"drop") end end
   to(t,"call")
   return
  end
  if t.kind=="last" and not t.asked and c.all then
   if talk(s,w,t,dt) then return end
   if not t.said then t.said=true;start(t,W.after[math.min(4,s.data.linLast and s.data.linLast.level or s:level("Lin"))][1]);return end
   t.asked=true
   ask(s,w,t,W.afterAsk)
   return
  end
  if c.home and (t.kind~="lessons" or c.all) and not t.lines and not t.q then return finish(s,w,t) end
  t.homely=true
  if c.all and t.kind~="last" then chat(s,w,t,dt,"home",W.home) else talk(s,w,t,dt) end
  if t.time>O.limit.drive*1.5 then return O.fail(s,w,t) end
  return
 end
 if t.stage=="call" then talk(s,w,t,dt);return end
 if t.stage=="drop" then
  if talk(s,w,t,dt) then return end
  if t.rim and not t.leave then
   if c.near then
    start(t,deal(s,w,t,"last.rimEnd",W.rimEnd))
    t.after=function() t.leave=true end
   elseif c.all and t.hold<=0 then local r=deal(s,w,t,"last.rim",W.rim,4);if r then start(t,r) else t.hold=20 end end
   return
  end
  if c.dropped then
   t.gone={Lin=true}
   over(s,t)
   to(t,"home");t.hold=3
  end
 end
end
-- Calling it off, in person or by phone.
function O.off(s,w,name)
 local t=s.task
 local with=false
 for _,n in ipairs(t.crew) do with=with or n==name and not (t.gone and t.gone[n]) end
 if not with or s.phase~="idle" then return {} end
 local label=require("inner_playa").say("out_off",s:level(name))
 return {{label,function()
  if s.task~=t then return "Expired choice" end
  t.cancelled=true
  s.task=nil
  for _,n in ipairs(t.crew) do require("inner_late").cool(s,n);rest(s,n,O.rest/2) end
  local list=Words[t.kind].fail[name] or Words[t.kind].fail[t.name]
  table.insert(s.data.history,{who="Playa",id="out.off",text=label,contact=name})
  local text=say(s,w,name,t.kind..".fail",list)
  table.insert(s.data.history,{who=name,id="out.off.answer",text=text,read=true})
  return text
 end,work=true}}
end
-- What there is to do, in the words of the game's own objectives.
function O.status(s,w)
 local t,c=s.task,w and w.task or {}
 local a,b=t.crew[1],t.crew[2]
 local two=a.." and "..b
 local stop=t.stops[t.n]
 if t.mute then local who=t.gone and "Gat" or two;return {goal="Get back to "..who,key=who} end
 if t.stage=="gather" then
  if c.short then return {goal="Get a car with room for three",key="room for three"} end
  if c.coming then return {goal="Wait for "..(c.coming==2 and two or c.coming==a and a or b),key=c.coming==2 and two or c.coming} end
  return {goal="Get in a car with "..two,key=two}
 end
 if t.stage=="drive" then
  if t.press=="on" and t.shown then return {goal="Lose the news van",key="news van"} end
  if t.wheel and c.riding then return {goal="Ride with Gat",key="Gat"} end
  if not c.all then return {goal="Get back in the car with "..two,key=two} end
  if t.kind=="lessons" and (t.clean or 0)<3+t.lesson then
   return {goal="Hold "..math.ceil((14+t.lesson*3)*2.237).." mph without crashing",key="mph",count=math.floor(t.clean or 0).."/"..(3+t.lesson).." sec"}
  end
  if stop.fight then return {goal="Find "..require("inner_tasks").gangs[t.foe].." "..(stop.what=="Downtown" and stop.what or stop.what=="the Row" and "on the Row" or "in "..stop.what),key=(require("inner_tasks").gangs[t.foe]:gsub("^the ",""))} end
  return {goal="Drive to "..stop.what,key=stop.key,count=#t.stops>1 and string.format("Houses  %d/%d",t.n-1,#t.stops) or nil}
 end
 if t.stage=="visit" and c.exitCar then return {goal="Get out of the car with "..two,key=two} end
 if t.stage=="visit" then return {goal=t.kind=="houses" and "Look at the house with "..two or "Go in with "..two,key=two} end
 if t.stage=="spot" then return not c.here and {goal="Get out and walk with "..two,key=two} or nil end
 if t.stage=="rise" then return {goal="Get back in the car with "..two,key=two} end
 if t.stage=="fight" or t.stage=="ambush" then
  local gang=require("inner_tasks").gangs[t.foe]
  return {goal="Take out "..gang,key=(gang:gsub("^the ","")),count=(c.left or 0)>0 and c.left.." left" or nil}
 end
 if t.stage=="call" then return end
 if t.stage=="drop" then
  if t.leave then return {goal="Pull over and let Lin out",key="Lin"} end
  return {goal="Take Lin to Rim Jobs",key="Rim Jobs"}
 end
 local who=t.gone and "Gat" or two
 if not c.all then return {goal="Get back in the car with "..who,key=who} end
 return {goal="Bring "..who.." back to the church",key="church"}
end
return O
