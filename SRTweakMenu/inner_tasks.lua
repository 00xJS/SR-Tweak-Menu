-- Work for the crew. Somebody at the church has a job, or the player cuts in while they are giving orders. Five kinds:
-- turf (put some rivals off a corner), hold (take an open stronghold with three Saints), rob (three safes on a clock),
-- check (a store in trouble), stash (steal a truck or a car and bring it to them). Saints come along, sometimes the one who
-- asked does, and nobody who falls gets up again: how many come back decides what is said and paid.
-- It runs beside everything else, like Lin's car jobs (inner_theft), but it is not saved: s.task and s.taskAsk.
-- The city's half is inner_task_field.lua. It offers in w.tasks: room (free places in the party), turf, stores, check, stash,
-- rivals (gangs that still have people), off. It reports in w.task: team and alive (Saints sent along), beside (the one who
-- asked is with the player), near, left (rivals standing), far, down (the player went down), got (id of the store whose
-- money was just picked up), inside, there, hot, wrecked, seated, arrived, noCar (true, or why: gone, out),
-- met (Troy stands where the car goes), handoff (done or unavailable).
local P=require("inner_progress")
local Words=require("inner_task_words")
local Late=require("inner_late")
local T={rest=900,ask=90,limit={fight=420,far=90,ride=240,car=25,handoff=30},ours=3,safe={40000,90000}} -- safe: cents from one that is opened at night
T.kinds={turf={pay=60000},hold={pay=100000,team=3},rob={pay=75000,bonus=50000},check={pay=70000},stash={pay=90000}}
T.points={best=5,solo=4,mid=3,low=1}
T.share={best=1.3,solo=1,mid=1,low=.7,none=.4}
T.gangs={[0]="Los Carnales",[1]="the Vice Kings",[2]="the Rollerz"}
-- How often they come along themselves. Lin only in the dark.
T.along={Gat=.5,Dex=.4,Troy=.08,Julius=.05,Lin=.15}
T.wheel=.35  -- and then drive
T.hunt=.5    -- how often a corner of Gat's is a hunt: he comes along, and there are three to seven of them
-- Where each of them wants a stash.
T.to={Gat={nav="saintsrow_church_gps",where="the church",key="church"},
 Dex={nav="shops_sr_city_$proj_cloth_out",where="the clothing store in the Projects",key="Projects"},
 Troy={nav="shops_sr_city_$docks_liq_out",where="the liquor store by the Docks",key="Docks"},
 Lin={nav="shops_sr_city_$arena_mech_out",where="Rim Jobs by the Ultor Dome",key="Rim Jobs"}}
T.cars={{"truck","truck_2dr_mover01"},{"car","car_4dr_luxury01"},{"truck","truck_2dr_mail01"},{"car","car_4dr_lowrider01"}}
-- Whose strongholds they are. The police station is Troy's business and nobody else's.
local holds={saintsrow=0,barrio=0,docks=0,factory=0,downtown=1,projects=1,redlight=1,vksuburb=1,wrsuburb=2,racetrack=2,truckyard=2}
local function clock(s) return s.data.clock or 0 end
local function dice(s) return math.min((s.api.random or math.random)(),.9999) end
local function any(s,list) return list[1+math.floor(dice(s)*#list)] end
local function dark(w) return w.hour~=nil and (w.hour>=22 or w.hour<6) end
local function cap(text) return (text:gsub("^%l",string.upper):gsub("([%.%?!] )(%l)",function(a,b) return a..b:upper() end)) end
function T.fill(t,text)
 if t.kind=="rob" and t.stores and #t.stores>3 then
  local number=({[4]="four",[5]="five",[6]="six"})[#t.stores]
  text=text:gsub("%f[%a]three%f[%A]",number):gsub("%f[%a]Three%f[%A]",cap(number))
 end
 local to=type(t.to)=="table" and t.to.where or t.to or ""
 return cap((text:gsub("%%(%a)",{p=t.where or "",g=T.gangs[t.foe] or "somebody",c=t.car or "",d=to})))
end
-- One of their lines, not the one from last time.
local function line(s,w,name,key,list)
 if s.words then
  s.words:now(s,w)
  return s.words:turn("task."..key.."."..name,name,list) or list[1]
 end
 return any(s,list)
end
local function told(s,who,id,text,name)
 table.insert(s.data.history,{who=who,id=id,text=text,read=true,contact=who=="Playa" and name or nil,channel="in person"})
 return text
end

-- ------------------------------------------------------------ what there is
local function rival(c,name,foe)
 if name=="Lin" and foe==2 then return false end
 -- Between Sharp and the nephew there is only one gang he wants to hear about (inner_late.lua).
 if c.angry and name=="Gat" and foe~=2 then return false end
 for _,v in ipairs(c.rivals or {}) do if v==foe then return true end end
 return false
end
-- Everything of one kind that could be asked for now. No dice in here.
function T.options(s,w,name,kind)
 local c,out=w.tasks,{}
 if not c or c.off or not Words[name] or not Words[name].kinds[kind] or require("inner_late").off(s,name) then return out end
 c.angry=Late.angry(w) or nil
 if kind=="turf" then
  if name=="Lin" and not dark(w) then return out end
  local held={}
  for _,v in ipairs(c.turf or {}) do held[v.owner]=true;if rival(c,name,v.owner) then out[#out+1]=v end end
  -- Johnny also goes after what is left of a gang that has no streets any more, where it used to have them.
  if name=="Gat" and not c.angry and (c.room or 0)>0 then
   for _,v in ipairs(c.former or {}) do
    if not held[v.former] then out[#out+1]={nav=v.nav,at=v.at,label=v.label,owner=v.former,left=true} end
   end
  end
 elseif kind=="hold" then
  if (c.room or 0)<3 then return out end
  for id,v in pairs(w.open or {}) do
   local foe=holds[id:match("^%a+")]
   if v.actionable and foe and rival(c,name,foe) and (id:find("stronghold",1,true) or id:find("_sh_",1,true)) then out[#out+1]={id=id,owner=foe} end
  end
  table.sort(out,function(a,b) return a.id<b.id end)
 elseif kind=="rob" then
  local by={}
  for _,v in ipairs(c.stores or {}) do
   if v.owner=="ours" and not (c.angry and name=="Gat") or rival(c,name,v.owner) then by[v.owner]=by[v.owner] or {};table.insert(by[v.owner],v) end
  end
  for _,k in ipairs({"ours",0,1,2}) do if by[k] and #by[k]>=3 then out[#out+1]={owner=k,list=by[k]} end end
 elseif kind=="check" then
  for _,v in ipairs(c.check or {}) do
   for _,foe in ipairs(c.rivals or {}) do if foe~=v.owner and rival(c,name,foe) then out[#out+1]=v;break end end
  end
 elseif kind=="stash" then
  for _,v in ipairs(c.stash or {}) do
   if (v.police==true)==(name=="Troy") and (v.police or rival(c,name,v.foe)) then out[#out+1]=v end
  end
 end
 return out
end
local function kinds(s,w,name)
 local out={}
 for _,k in ipairs({"turf","hold","rob","check","stash"}) do
  if (not T.want or T.want==k) and #T.options(s,w,name,k)>0 then out[#out+1]=k end
 end
 return out
end
local function hood(v) return tostring(v.id):match("^(%a+)_") end
-- Three stores near each other, the nearest first.
local function round(s,list,count)
 local rest={table.unpack(list)}
 table.sort(rest,function(a,b) return (a.d or 0)<(b.d or 0) end)
 local first=table.remove(rest,1+math.floor(dice(s)*math.min(3,#rest)))
 local out,way={first},first.d or 0
 for _=2,count do
  local best,d
  for i,v in ipairs(rest) do
   local e=math.sqrt((v.at[1]-out[#out].at[1])^2+(v.at[3]-out[#out].at[3])^2)
   -- One neighborhood at a time: whoever starts on the Row stays there as long as it has stores.
   if hood(v)~=hood(first) then e=e+1e5 end
   if not d or e<d then best,d=i,e end
  end
  d=d%1e5
  out[#out+1]=table.remove(rest,best)
  way=way+d
 end
 return out,way
end
-- One job, or nil. boss: cut in on orders, so the ones who were getting them go along.
function T.pick(s,w,name,boss)
 local can=kinds(s,w,name)
 if #can==0 then return end
 local kind=any(s,can)
 local v=any(s,T.options(s,w,name,kind))
 local t={name=name,kind=kind,stage="go",time=0,team=0}
 local room=math.max(0,math.min(3,w.tasks.room or 0))
 if kind=="turf" then
  t.place,t.foe=v,v.owner
  t.where=v.where or v.label=="Downtown" and v.label or v.label=="the Row" and "on the Row" or "in "..v.label
  -- He comes along himself, and nobody knows how many there are.
  if name=="Gat" and room>0 and not w.tasks.angry and (v.left or dice(s)<T.hunt) then
   t.hunt,t.want=v.left and "left" or "turf",3+math.floor(dice(s)*5)
  end
 elseif kind=="hold" then t.id,t.foe,t.team=v.id,v.owner,3
 elseif kind=="rob" then
  local way
  local count=3
  if #v.list>=4 and s:level(name)>=3 and dice(s)<.35 then
   count=4+math.floor(dice(s)*math.min(3,#v.list-3)*.99999)
  end
  t.stores,way=round(s,v.list,count)
  t.high=count>3
  t.next,t.dark=1,0
  t.left=math.max(240,math.min(900+(count-3)*90,math.floor(210+(count-3)*75+way/9)))
  t.owes=v.owner=="ours"
  t.foe=not t.owes and v.owner or nil
 elseif kind=="check" then
  local foes={}
  for _,f in ipairs(w.tasks.rivals) do if f~=v.owner and rival(w.tasks,name,f) then foes[#foes+1]=f end end
  t.place,t.foe,t.where,t.scene=v,any(s,foes),v.where,any(s,{"outside","inside","dead"})
 else
  local c=any(s,T.cars)
  t.place,t.foe,t.where,t.police=v,v.foe,v.where,v.police
  t.car,t.model,t.to=c[1],c[2],T.to[name]
 end
 if t.police then
  t.ride,t.leaves=true,true
  t.to=any(s,{T.to.Gat,{nav="shops_sr_city_$sr_mech_out",where="Rim Jobs on the Row",key="Rim Jobs"},{nav="shops_sr_city_$sr_fb",where="Freckle Bitch's on the Row",key="Freckle Bitch's"}})
 elseif t.hunt then
  t.with=true
  if dice(s)<T.wheel then t.ride=true end
 elseif boss and kind~="hold" then t.team=room
 elseif kind~="hold" then
  if room>0 and dice(s)<(name=="Lin" and not dark(w) and 0 or T.along[name]) then
   t.with=true
   if dice(s)<T.wheel then t.ride=true end
  elseif room>0 and dice(s)<.5 then t.team=math.min(room,2) end
 end
 if t.ride then t.stage="car" end
 return t
end

-- ------------------------------------------------------------ the talk
function T.busy(s) return s.task~=nil end
T.route,T.holds=round,holds
local function free(s,w,name)
 local d=s.data
 return s.phase=="idle" and not s.result and not s.task and P.present(s,w,name) and not require("inner_theft").busy(s) and not d.tagJob
end
local function rest(s,name,time)
 s.data.taskNext=s.data.taskNext or {}
 s.data.taskNext[name]=clock(s)+(time or T.rest)
end
local function accept(s,w,a)
 s.taskAsk=nil
 s.task=a.task
 local t,v=a.task,Words[a.name]
 if t.kind=="hold" then s.wantRoute=t.id end
 if t.hunt then return line(s,w,a.name,"hunt.yes",v.hunt.yes) end
 local key=t.with and "along" or t.team>0 and "team" or "alone"
 return line(s,w,a.name,key,v[key])
end
-- The rows on their page. o.boss: they are giving orders right now.
function T.rows(s,w,name,o)
 if not require("inner_progress").work(w,name) then return {} end
 o=o or {}
 local v=Words[name]
 if not v then return {} end
 local say,lv=require("inner_playa").say,s:level(name)
 local a=s.taskAsk
 if a and (a.name~=name or s.task or clock(s)-a.at>T.ask) then s.taskAsk,a=nil,nil end
 if not free(s,w,name) then return {} end
 if a then
  local rows={}
  local function add(key,fn)
   local label=say(key,lv,name)
   rows[#rows+1]={label,function()
    if s.taskAsk~=a or not free(s,w,name) then return "Expired choice" end
    told(s,"Playa","task."..key,label,name)
    return told(s,name,"task."..key..".answer",fn(),name)
   end,work=true,only=true}
  end
  add("work_yes",function() return accept(s,w,a) end)
  if not a.told then
   add("job_more",function() a.told,a.at=true,clock(s);return T.fill(a.task,a.task.hunt and v.hunt.more or v.kinds[a.kind].more) end)
  end
  add("work_drop",function()
   s.taskAsk=nil
   rest(s,name)
   return line(s,w,name,"no",v.no)
  end)
  return rows
 end
 if not o.boss and lv<2 or clock(s)<((s.data.taskNext or {})[name] or 0) or #kinds(s,w,name)==0 then return {} end
 local label=say(o.boss and "task_cut" or "task_ask",lv)
 return {{label,function()
  local t=free(s,w,name) and T.pick(s,w,name,o.boss)
  if not t then return "Expired choice" end
  s.taskAsk={name=name,kind=t.kind,task=t,where=t.where,foe=t.foe,car=t.car,to=t.to,at=clock(s)}
  told(s,"Playa","task.ask",label,name)
  local k=v.kinds[t.kind]
  local angry=name=="Gat" and Late.angry(w) and t.foe==2 and Late.words.angry[t.kind]
  t.angry=angry and true or nil
  local text=T.fill(t,angry and line(s,w,name,"angry."..t.kind,angry[lv>=3 and 2 or 1]) or line(s,w,name,t.kind..(t.foe and t.kind=="rob" and ".supply" or ""),(t.foe and k.supply or k.offer)[lv>=3 and 2 or 1]))
  if t.hunt then text=T.fill(t,line(s,w,name,"hunt."..t.hunt,v.hunt[t.hunt][lv>=3 and 2 or 1])) end
  if o.boss then text=line(s,w,name,"cut",v.cut).." "..text end
  return told(s,name,"task."..t.kind,text,name)
 end,work=true}}
end
-- Calling it off: in person, or by phone.
function T.off(s,w,name)
 local t=s.task
 if t and t.duo and name=="Aisha" then name="Gat" end
 if t and t.outing then return require("inner_outing").off(s,w,name) end
 if not t or t.name~=name or s.phase~="idle" then return {} end
 local label=require("inner_playa").say("task_off",s:level(name))
 return {{label,function()
  if s.task~=t then return "Expired choice" end
  t.cancelled=true
  require("inner_late").cool(s,name)
  s.task=nil
  rest(s,name)
  table.insert(s.data.history,{who="Playa",id="task.off",text=label,contact=name})
  local text=line(s,w,name,"off",Words[name].off)
  table.insert(s.data.history,{who=name,id="task.off.answer",text=text,read=true})
  return text
 end,work=true}}
end

-- ------------------------------------------------------------ how it goes
local function speak(s,w,t,key,list)
 local text=line(s,w,t.name,key,list)
 if w.task and w.task.beside and s.api.say then s.api.say(t.name,text)
 else require("inner_rides").mail(s,t.name,"task."..key,text) end
end
local function fail(s,w,t)
 s.task=nil
 rest(s,t.name)
 speak(s,w,t,"fail",Words[t.name].fail)
end
local function win(s,w,t)
 if t.duo then
  local d=s.data.duo
  if not d or d.done[t.duo] or not t.joined or not P.present(s,w,"Aisha") or not P.present(s,w,"Gat") then s.task=nil;return end
 end
 local v,c,k=Words[t.name],w.task or {},T.kinds[t.kind]
 local n,alive=c.team or 0,c.alive or 0
 local grade=n==0 and "solo" or alive>=n and "best" or alive==0 and "none" or alive==n-1 and "mid" or "low"
 T.graded=grade
 s.task=nil
 rest(s,t.name)
 local cents=math.floor(k.pay*T.share[grade])
 local night=t.dark and t.dark>=2
 if night then cents=cents+k.bonus end
 if t.kind=="rob" then
  cents=cents+math.max(0,#t.stores-3)*25000
  -- Split only our own completion fee. The game owns cash lifted from a safe.
  if t.with and c.beside then cents=cents//2;t.splitFee=true end
 end
 require("inner_gifts").money(s,t.name,cents)
 if grade=="none" then require("inner_trust").lose(s,t.name,"mild",{quiet=true})
 else
  -- The first few of each kind say something about the player. After that it is work.
  s.data.jobDone=s.data.jobDone or {}
  local key="task."..t.name.."."..t.kind
  local done=(s.data.jobDone[key] or 0)+1
  s.data.jobDone[key]=done
  if done<=T.ours then P.award(s,t.name,key.."."..done,T.points[grade]) end
 end
 if t.duo then return require("inner_duo").complete(s,w,t) end
 local key=night and (grade=="solo" or grade=="best") and "night" or grade
 if t.angry and (grade=="best" or grade=="solo") then return speak(s,w,t,"angry.done",Late.words.angry.done) end
 if t.splitFee then
  local lines={Julius={"Half for you, half for me. We straight.","There's your half, playa. Count it."},
   Dex={"Split it down the middle. I counted twice.","Your half. Don't spend it all on rims."},
   Gat={"Fifty-fifty. You get to keep the receipts.","Here's your half. Drinks are on you."}}
  if lines[t.name] then return speak(s,w,t,"split",lines[t.name]) end
 end
 -- Whoever was there the whole time does not ask how it went.
 if key=="solo" and t.with and c.beside and v.together then return speak(s,w,t,"together",v.together) end
 speak(s,w,t,key,v[key])
end
function T.step(s,w,dt)
 local a=s.taskAsk
 if a and clock(s)-a.at>T.ask then s.taskAsk=nil end
 local t=s.task
 if not t then
  require("inner_shore").tick(s,w)
  return require("inner_duo").tick(s,w)
 end
 if t.special and not w.loading then return require("inner_shore").step(s,w,t,dt) end
 if w.loading then return end
 if t.duo then
  if w.paused or s.phase~="idle" then return end
  if not P.story(w,"Aisha") or not P.story(w,"Gat") or w.replay or not w.single then s.task=nil;return end
  if not w.free or w.forced then return end
  local c=w.task or {}
  if c.down or w.down or t.fell then return fail(s,w,t) end
  if t.kind=="hold" and t.joined and (w.finished or {})[t.id] then if c.pair and not c.lost then return win(s,w,t) end;s.task=nil;return end
  if c.lost then s.task=nil;return end
  if not c.pair then
   t.wait=(t.wait or 0)+dt
   if t.wait>=45 then s.task=nil end
   return
  end
  if not t.joined then
   if t.kind=="hold" then
    if not (w.open and w.open[t.id] and w.open[t.id].actionable) then s.task=nil;return end
    s.wantRoute=t.id
   end
   t.joined=true
  end
  if t.kind=="rob" and (not w.hour or dark(w) or c.goods) then return fail(s,w,t) end
  if t.kind=="turf" then
   t.left=t.left-dt
   if t.left<=0 then return fail(s,w,t) end
   if c.near and c.left==0 and c.confirmed and c.confirmed>0 then
    if not t.sites then return win(s,w,t) end
    t.count=t.count+c.confirmed
    if t.count>=20 then
     if t.foe==2 then return win(s,w,t) end
     t.foe,t.count=t.foe+1,0
     t.place=t.sites[t.foe]
    end
    t.round,t.time,t.stage,t.away=t.round+1,0,"go",0
    return
   end
   if c.left==0 then return end
  end
 end
 -- Three of them out together have their own way of going (inner_outing.lua). The story can still take one of them.
 if t.outing then
  for _,n in ipairs(t.crew) do if not (t.gone and t.gone[n]) and w.tss01=="complete" and w.known and w.known[n]==true and not P.story(w,n) then s.task=nil;return end end
  return require("inner_outing").step(s,w,dt)
 end
 -- The story takes them out of reach for good.
 if w.tss01=="complete" and w.known and w.known[t.name]==true and not P.story(w,t.name) then s.task=nil;return end
 if not t.duo and t.kind=="hold" and w.finished and w.finished[t.id] and s.phase=="idle" then return win(s,w,t) end
 if s.phase~="idle" or w.paused then return end
 local c,v=w.task or {},Words[t.name]
 if c.down or t.fell then return fail(s,w,t) end
 t.time=t.time+dt
 local function to(stage) t.stage,t.time=stage,0 end
 local function say(list,key) if s.api.say then s.api.say(t.name,line(s,w,t.name,key,list)) end end
 if t.stage=="car" then
  if c.seated then to("riding");say(v.drive,"drive")
  elseif c.noCar or t.time>T.limit.car then
   to("go")
   -- Out loud: the player would wait for a ride that is not coming.
   local list=t.leaves and v.noride_alone or v.noride
   if list and (c.noCar==true or not c.noCar) then say(list,"noride") end
  end
  return
 elseif t.stage=="riding" then
  if not c.seated then to("go")
  elseif c.driveFailed or t.time>T.limit.ride then
   to("out")
   if s.api.say then s.api.say(t.name,"We're stuck. You'll have to get there on your own.") end
  elseif c.arrived then
   -- They speak first. Then the player gets out.
   to("out")
   if t.police and t.name=="Troy" then
    local level=s:level("Troy")
    local pool={}
    for i=level*5-4,level*5 do pool[#pool+1]=v.leave[i] end
    say(pool,"leave"..level)
   elseif t.leaves then say(v.leave,"leave") else say(v.here,"here") end
  end
  return
 elseif t.stage=="out" then
  if not c.seated then to("go");t.left_=t.leaves or nil end
  return
 end
 if t.kind=="hold" then return end
 if t.kind=="rob" then
  if t.stage=="switch" then
   if not (c.switched or c.unavailable or t.time>300) then return end
   if c.churchAvailable and (t.owes or (c.alive or 0)>0) then to("return");return end
   return win(s,w,t)
  end
  if t.stage=="return" then
   if c.atChurch or (not t.owes and (c.alive or 0)==0) then return win(s,w,t) end
   return
  end
  t.left=t.left-dt
  -- In whatever order the player likes.
  for i=t.next+1,c.got and #t.stores or 0 do
   if t.stores[i].id==c.got then t.stores[i],t.stores[t.next]=t.stores[t.next],t.stores[i];break end
  end
  if c.got and c.got==t.stores[t.next].id then
   if dark(w) then t.dark=t.dark+1 end
   -- What would have been in the safe by day.
   if c.goods and s.api.pay then s.api.pay(T.safe[1]+math.floor(dice(s)*(T.safe[2]-T.safe[1])/100)*100) end
   if t.next==#t.stores then
    if t.high and w.cops and c.getaway then
     t.getaway=c.getaway
     t.model=(c.passengers or 0)>1 and "car_4dr_sports01" or "car_2dr_sports03"
     to("switch");return
    end
    if c.churchAvailable and (t.owes or (c.alive or 0)>0) then to("return");return end
    return win(s,w,t)
   end
   t.next=t.next+1
  elseif t.left<=0 then return fail(s,w,t) end
  return
 end
 if t.kind=="stash" then
  if t.stage=="handoff" then
   if c.handoff or t.time>=T.limit.handoff then return win(s,w,t) end
   return
  end
  if t.stage=="go" then
   if c.inside and not c.wrecked then to("bring") end
   return
  end
  if c.wrecked then return fail(s,w,t) end
  t.away=c.far and (t.away or 0)+dt or 0
  if t.away>=T.limit.far then return fail(s,w,t) end
  if c.there and not c.inside and not c.hot then
   -- Only to his face. Without him the car is left there, as it is for everybody else.
   if t.police and c.met then
    to("handoff")
    local level=s:level("Troy")
    local choices={
     {"Leave it running. I'll take it.","Anybody follow you? Okay. Give me the keys."},
     {"I've got it from here. You were never in this car.","Okay, hop out. I know a garage nobody looks in."},
     {"You actually did it. Go on, I'll get rid of it.","Nice work, kid. I'll lose it before they run the plates."},
     {"I owe you one. Go home, I'll handle this.","I was pacing out here the whole time. Go. I've got it."}
    }
    say(choices[level],"handoff"..level)
    return
   end
   return win(s,w,t)
  end
  return
 end
 -- Turf, and a store in trouble.
 if t.stage=="go" then
  if c.near and (c.left or 0)>0 then to("fight") end
  return
 end
 if c.near and c.left==0 then return win(s,w,t) end
 t.away=c.far and (t.away or 0)+dt or 0
 if t.away>=T.limit.far or t.time>=T.limit.fight then return fail(s,w,t) end
end
-- What there is to do now, in the words of the game's own objectives.
function T.status(s,w)
 local t=s.task
 if not t or s.phase~="idle" then return end
 if t.special then return require("inner_shore").status(t,w and w.task or {}) end
 if t.outing then return require("inner_outing").status(s,w) end
 local c=w and w.task or {}
 local clock_=require("inner_screen").clock
 if t.duo and not t.joined then return {goal="Wait for Johnny and Aisha",key="Johnny"} end
 if t.duo and t.kind=="turf" then
  return {goal="Take on "..T.gangs[t.foe].." near "..t.place.label,key=t.place.label,timer=clock_(math.max(0,t.left)),
   count=t.sites and ("Gang "..(t.foe+1).."/3   "..t.count.."/20") or nil}
 end
 if t.stage=="car" then return {goal="Get in the car with "..t.name,key=t.name} end
 if t.stage=="riding" then return {goal="Ride with "..t.name,key=t.name} end
 if t.stage=="out" then return {goal="Get out of the car",key="car"} end
 if t.stage=="handoff" then return {goal="Leave the car with Troy",key="Troy"} end
 if c.waiting then return {goal="Meet the crew outside",key="crew"} end
 if t.kind=="hold" then return {goal="Take the stronghold from "..T.gangs[t.foe],key="stronghold"} end
 if t.kind=="rob" then
  if t.stage=="switch" then return {goal="Switch to the getaway car",key="getaway car"} end
  if t.stage=="return" then
   return {goal=t.owes and "Bring the money to the church" or "Take the Saints back to the church",key="church"}
  end
  local v=t.stores[t.next]
  return {goal="Rob "..v.name,key=v.key or v.name,timer=clock_(math.max(0,t.left)),count=string.format("Safes  %d/%d",t.next-1,#t.stores)}
 end
 if t.kind=="stash" then
  if t.stage=="go" then return {goal="Steal the "..t.car.." "..t.where,key=t.car} end
  if c.hot then return {goal="Lose the cops",key="cops"} end
  if not c.inside then return {goal="Get back in the "..t.car,key=t.car} end
  if c.there then return {goal="Get out of the "..t.car,key=t.car} end
  return {goal="Bring the "..t.car.." to "..t.to.where,key=t.to.key}
 end
 local gang=T.gangs[t.foe]
 if t.stage=="go" then
  if t.kind=="check" then return {goal="Check on "..t.place.name,key=t.place.key or t.place.name} end
  return {goal="Find "..gang.." "..t.where,key=(gang:gsub("^the ",""))}
 end
 local left=c.left and c.left>0 and c.left.." left" or nil
 if t.kind=="check" then return {goal="Run "..gang.." out of the store",key="store",count=left} end
 return {goal="Take out "..gang,key=(gang:gsub("^the ","")),count=left}
end
return T
