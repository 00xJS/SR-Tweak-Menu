-- Lin's two car jobs. She writes that there is something, the player comes to the church, she says face to face what it
-- is and hands over the tool: a lockpick the first time, a Slim Jim for the nicer car. The car stands locked somewhere
-- in the city and goes to Rim Jobs by the Ultor Dome. With Locked Cars switched off nobody talks about locks.
-- It runs beside everything else, like the tagging (inner_tags): state in s.data.theftJob, called off by phone.
-- What the city says comes in w.theft (inner_theft_field): here, inside, shop, hurt, wrecked, far, hot (the police are
-- after the player), near (the player is at the church), off (no car can be put anywhere in this session).
local P=require("inner_progress")
local T={first=600,rest=2700,away=60,points=8,order={"pick","jim"}}
local function clock(s) return s.data.clock or 0 end
-- Only models the game has no open version of: there is always a door to open. pay in cents.
-- Places: the game's own parking spots, a few beside each other, in case something stands there already.
T.kinds={
 pick={pay=75000,cars={{"car_2dr_compact01","Jackrabbit"},{"car_2dr_compact06","Slingshot"},{"car_2dr_muscle02","Bootlegger"}},
  places={
   {name="in the Barrio",at={224.58,-4,992.76,.005},more={{188.31,-4,992.39,-.016},{199.5,-4,968.65,-3.105}}},
   {name="by the factories",at={-1017.73,.83,850.23,-1.113},more={{-1024.76,.97,838.16,-1.059},{-988.84,.97,849.04,2.146},{-1007.01,.97,816.21,2.077}}},
   {name="in the Red Light",at={-66.76,-4,-204.12,-2.255},more={{-73.48,-4,-194.41,-2.221},{-57.79,-4,-216.42,-2.208}}}}},
 jim={pay=150000,cars={{"car_2dr_exoticsports02","Fer de Lance"},{"car_4dr_luxury05","Socialite"},{"car_4dr_standard02","Zircon"}},
  places={
   {name="in the High End",at={-419.82,32.47,-1687.96,1.572},more={{-419.62,32.46,-1700.11,1.566},{-375.73,31.92,-1724.09,-.009},{-341.85,31.92,-1724.05,-.031}}},
   {name="in the suburbs",at={490.8,17.83,-1617.66,1.653},more={{527.02,17.71,-1603.37,1.718},{441.11,17.65,-1617.65,-1.513}}},
   {name="Downtown",at={-989.86,14.98,-1007.19,1.376},more={{-994.76,15.14,-995.85,1.398},{-996.14,15.13,-991.9,1.397},{-986.09,14.55,-1014.98,1.4}}}}}
}
-- %s: the car, %p: where. Two of each for the first two levels, two for the rest.
T.words={
 more="It's parked, and it's too good for whoever owns it. You take it, you park it at Rim Jobs. Done.",
 pick={
  call={{"Come by the church. I've got a job, and it's not one for the phone.","I'm at the church. Get over here. I've got something for those hands."},
   {"Church. Soon. I've got a present for you, and no, it's not wrapped.","I'm at the church, bored to death. Come save me. There's money in it."}},
  locked={{"There's a %s parked %p. It's locked, I want it, and you're getting it.","Some guy %p has a %s he doesn't deserve. He even locks it. Go take it."},
   {"There's a %s %p I can't stop thinking about. Locked. Go get it for me.","Some idiot left a %s %p and locked it, like that's going to help him."}},
  open={{"There's a %s parked %p. I want it, so go get it.","Some guy %p has a %s he doesn't deserve. Go take it off his hands."},
   {"There's a %s %p I can't stop thinking about. Go get it for me.","Some idiot left a %s %p like it was a shopping cart. Go rescue it."}},
  tool={{"Here. That's a lockpick. Go slow, feel for the click, then bring it to Rim Jobs.","Take this pick. Force it and you'll snap it. Then Rim Jobs, by the Dome."},
   {"Take my lockpick. Yes, mine. Be nice to it. Then bring the car to Rim Jobs.","Here's a lockpick. You turn, you listen. It's like dating. Then Rim Jobs."}},
  yes={{"Good. Drive it to Rim Jobs, by the Dome. Don't scratch it.","Then go. Rim Jobs, by the Ultor Dome. In one piece."},
   {"You're the best. Rim Jobs, by the Dome. And warm it up before you floor it.","Good. Take it to Rim Jobs, park it, and walk away like it was never yours."}},
  no={{"Fine. I'll ask somebody with a pulse.","Your loss. It had nice wheels."},{"Okay. It's not going anywhere. I hope.","Fine, be busy. I'll sulk about it quietly."}},
  done={{"My guy at Rim Jobs says it showed up clean. So you do listen.","It's here and it runs. You're hired. Don't celebrate."},
   {"It's in the shop and I've already got the hood up. Thank you.","It's perfect. I drove it around the block. Okay, five times."}},
  hurt={{"It got here. Most of the paint did, too. The rest came out of your money.","What did you hit? Never mind. Half pay."},
   {"You brought me a dent with a car around it. Half pay, and I'm still smiling.","It's a little shorter than it was. Half pay. I'll straighten it out."}}},
 jim={
  call={{"Remember that car? I found a better one. I'm at the church.","Come by the church. This one's expensive, so wash your hands."},
   {"I found a prettier one. Church, whenever you're done being a menace.","I need my favorite thief. That's you. I'm at the church."}},
  locked={{"There's a %s %p. That lock hates picks, so you're getting something better.","I want a %s. There's one %p, locked, worth more than this church."},
   {"There's a %s %p that makes me want to be a better person. Or just steal it.","The %s %p. Locked, polished, spoiled. Get it before I do something dumb."}},
  open={{"There's a %s %p. It's worth more than everything you own. Bring it to me.","I want a %s. There's one %p, all alone, worth more than this church."},
   {"There's a %s %p. I'd sell a kidney for it. Not mine. Go get it.","The %s %p. Polished, spoiled, all alone. Get it before I do something dumb."}},
  tool={{"Here, a Slim Jim. Slide it down the window and pull. Then Rim Jobs, by the Dome.","This is a Slim Jim. No, you don't eat it. Down the glass, pull, and off to Rim Jobs."},
   {"Slim Jim. Gets you in without a scratch, so I don't want to see one. Rim Jobs.","Take my Slim Jim. One pull and you're in. Rim Jobs, and no joyriding. Okay, a little."}},
  yes={{"Take it to Rim Jobs, by the Dome. Every dent comes out of your money.","Go. Rim Jobs. And keep your feet off the seats."},
   {"Drive it to Rim Jobs like there's a baby in the back. A fast baby.","Rim Jobs, by the Dome. I'm trusting you with something pretty. Don't get used to it."}},
  no={{"Okay. I'll just go look at pictures of it.","Suit yourself. Some of us have taste."},{"You're killing me. Fine. Another day.","Fine. But if somebody else gets it, I'm blaming you out loud."}},
  done={{"It's here. I'm just sitting in it. Don't talk to me.","Clean. Okay, you've got hands. I take back some of what I said."},
   {"I'm in it right now with the radio off, listening to the engine. Thank you.","You did that perfectly and I'm annoyed about it. Thank you."}},
  hurt={{"That was a %s. Now it's a repair bill. Half pay.","There's a dent in it. I found it in the dark, that's how big. Half pay."},
   {"You hurt it. I forgive you. The money doesn't. Half.","I'm not mad. I'm holding its mirror in my hand, but I'm not mad. Half pay."}}},
 wrecked={{"You wrecked it? I asked for a car, not a campfire.","So no car. Great. I'll be over here, being calm."},
  {"It's gone? Are you okay? Good. Now I can be mad.","It had one job. You had one job. Forget it. I'll find another one."}},
 left={{"My guy waited. No car. Did you get lost, or bored?","You left it somewhere? It's not a gum wrapper."},
  {"You walked away from it? Who are you?","Somebody's towing my car right now, and it's your fault."}},
 off={{"You're bailing? Fine. Keep your hands clean.","Okay. I'll remember that. Not for long, but I will."},
  {"Fine. You owe me one with a spoiler on it.","You're lucky you're fun to have around."}},
 moved={{"He moved it. It's %p now. I changed your map.","Change of plans. It's %p now."},
  {"He moved it on us. %p now. Smart guy. Not smart enough.","It's %p now. Somebody's nervous. I like it."}},
 gone={{"Forget the car. Somebody beat us to it.","The car's gone. Not your fault. This time."},
  {"Somebody else took it. I need a minute. Forget the car.","It's gone, and it wasn't even you. Forget it. We'll find a better one."}},
 again={{"You want another one? Okay. Church.","Back for more? I'm at the church."},
  {"I knew you'd miss it. Church. I've already got one picked out.","You and me are going to get arrested. Church."}}
}
local function fill(j,text)
 local where=T.place(j).name
 return (text:gsub("%%s",j.car):gsub("^%%p",(where:gsub("^%l",string.upper))):gsub("%. %%p",". "..where:gsub("^%l",string.upper)):gsub("%%p",where))
end
-- Whose list it is: hers, and Gat's once she is buried and he has talked about it (inner_late.lua).
function T.who(s,w)
 local j=s.data.theftJob
 if j then return j.who or "Lin" end
 return w and require("inner_late").heir(s,w) and "Gat" or "Lin"
end
function T.book(s,w) return T.who(s,w)=="Gat" and require("inner_late_words").cars or T.words end
local function pair(s,list,w) return list[s:level(T.who(s,w))>=3 and 2 or 1] end
local function turn(s,w,key,list)
 local who=T.who(s,w)
 local text=require("inner_facts").pick(s,w,who,"theft."..(who=="Lin" and "" or who..".")..key..(s:level(who)>=3 and 2 or 1),pair(s,list,w))
 return text
end
local function said(s,who,id,text,read,to)
 s.data.seen[id]=(s.data.seen[id] or 0)+1
 table.insert(s.data.history,{who=who,id=id,text=text,read=read,contact=who=="Playa" and (to or T.who(s)) or nil,attempt=s.token})
 return text
end
local function done(s,kind,w) return (s.data.jobDone or {})[T.who(s,w).."."..kind] or 0 end
local function rest(s) s.data.theftNext=clock(s)+T.rest end
local function roll(s,n) return 1+math.floor(math.min((s.api.random or math.random)(),.999)*n) end
function T.place(j) return require("inner_pursuit").lots[j.dealer] or T.kinds[j.kind].places[j.place] end
-- She waits at the church as long as she has something to say.
function T.host(s) local j=s.data.theftJob;return j and j.stage=="meet" and (j.who or "Lin") or nil end
function T.busy(s) local j=s.data.theftJob;return j~=nil and j.stage~="meet" end
local function free(s,w)
 local d=s.data
 return s.phase=="idle" and not s.result and not d.theftJob and not d.tagJob and not d.lead and P.present(s,w,T.who(s,w)) and not require("inner_late").off(s,T.who(s,w))
  and clock(s)>=(d.theftNext or 0) and not d.mail
end
local function begin(s,kind,w)
 local k=T.kinds[kind]
 local car=k.cars[roll(s,#k.cars)]
 s.data.theftJob={kind=kind,stage="meet",model=car[1],car=car[2],place=roll(s,#k.places),who=T.who(s,w)=="Gat" and "Gat" or nil}
 return s.data.theftJob
end
-- She writes by herself once for each of the two, when they have been out together before.
function T.news(s,w)
 local a=s.data.awards
 local who=T.who(s,w)
 if not free(s,w) or not w.theft or w.theft.off or w.theft.near or who=="Lin" and not (a.dome or a["dome.half"] or a.rim) then return end
 -- Not right after they got out of the car.
 if not s.data.theftNext then s.data.theftNext=clock(s)+T.first;return end
 for _,kind in ipairs(T.order) do
  if done(s,kind,w)==0 then
   local text=turn(s,w,kind..".call",T.book(s,w)[kind].call)
   if not text then return end
   begin(s,kind,w)
   return said(s,who,"theft."..kind..".call",text)
  end
 end
end
-- Another one, because the player wants to.
function T.can(s,w,kind) return free(s,w) and not (w.theft and w.theft.off) and done(s,kind,w)>0 end
function T.again(s,w,kind)
 if not free(s,w) or w.theft and w.theft.off or done(s,kind,w)==0 then return end
 local j=begin(s,kind,w)
 if not j.who and s:level("Lin")>=2 then
  local pick=roll(s,5)
  if pick==2 then j.variant="rush"
  elseif pick==3 then j.variant="wreck";j.targets=1+roll(s,3);j.left=j.targets
  elseif pick==4 and kind=="jim" then j.variant="wired" end
 end
 require("inner_pursuit").plan(s,j)
 return turn(s,w,"again",T.book(s,w).again)
end
function T.available(s,w)
 local who=T.host(s)
 return who~=nil and w.guests~=nil and w.guests[who]~=nil and P.present(s,w,who)
end
local function locked(s) return s.api.locked~=nil and s.api.locked()==true end
function T.topic(s)
 local j=s.data.theftJob
 local v,lv,say=T.book(s)[j.kind],s:level(T.who(s)),require("inner_playa").say
 local lock=locked(s)
 local a=pair(s,lock and v.locked or v.open)
 local y,n=pair(s,lock and v.tool or v.yes),pair(s,v.no)
 local one,two=fill(j,a[1]),fill(j,a[2])
 if j.variant=="wreck" then
  one="The Rollerz want "..j.targets.." cars. Start with the "..j.car.." "..T.place(j).name.."."
  two="Wreck every one. Once you spot the first, you're on the clock."
  y={"Good. I'll give you the next one when that one's scrap.","Leave 'em nothing they can race."}
 elseif j.variant=="rush" then
  two="Once you're in, you've got four minutes to get it to Rim Jobs."
 elseif j.variant=="wired" then
  two="There's a bomb in it. Five minutes to Rim Jobs. Keep it smooth."
  y={"Watch the bumps. I want you back in one piece.","Easy on the corners. I mean it."}
  if lock then y[1]=(j.kind=="jim" and "Here's a Slim Jim" or "Here's a lockpick")..". Watch the bumps." end
 end
 local drop=require("inner_pursuit").drops[j.delivery]
 if j.dealer or drop then
  local dest=drop and drop[2] or "Rim Jobs"
  one="There's a "..j.car.." "..T.place(j).name..". I need it at "..dest.."."
  two=j.who and "They'll miss it pretty quick. Get moving." or "Don't get comfortable. Somebody's gonna want it back."
  y={"Leave it at "..dest..".","I'll take it from there."}
  -- The tool changes hands here, so it is named here.
  if lock then y[1]=(j.kind=="jim" and "Here's a Slim Jim" or "Here's a lockpick")..". Leave the car at "..dest.."." end
 end
 local ask=say("theft_ask",lv)
 return {"theft",ask,one,one,{say("theft_yes",lv),y[1],y[1]},{say("theft_no",lv),n[1],n[1]},two,{y[2],n[2]},ask,one,two}
end
-- Now and then whoever asked comes along: j.with, for as long as they do. t.with: they are next to the player.
T.tag=.22
local Along=require("inner_theft_words")
local function aside(s,who,key)
 local text=Along[who] and Along[who][key][s:level(who)]
 if text and s.api.say then
  s.api.say(who,text)
  table.insert(s.data.history,{who=who,id="theft.with."..key,text=text,read=true})
  return true
 end
end
T.aside=aside
function T.answered(s,w,choice)
 local j=s.data.theftJob
 if not j then return end
 if choice~=1 then s.data.theftJob=nil;rest(s);return end
 j.stage,j.locked="go",locked(s) or nil
 if j.variant=="wreck" then j.locked=nil end
 local who=T.who(s)
 if w.partySpace and w.guests and w.guests[who] and (s.api.random or math.random)()<T.tag then j.with=who end
 if j.locked and s.api.tool then
  s.api.tool(j.kind)
  local Gifts=require("inner_gifts")
  Gifts.log(s,T.who(s),Gifts.label[j.kind])
 end
end
-- Something stands where it should have been: the same car, somewhere else.
function T.move(s,w)
 local j=s.data.theftJob
 if not j or j.stage~="go" then return end
 j.dealer=nil
 j.place=j.place%#T.kinds[j.kind].places+1
 local text=turn(s,w,"moved",T.book(s).moved)
 return text and said(s,T.who(s),"theft.moved",fill(j,text))
end
-- It cannot be put anywhere at all.
function T.gone(s,w)
 local j=s.data.theftJob
 if not j then return end
 local who,text=T.who(s),turn(s,w,"gone",T.book(s).gone)
 s.data.theftJob=nil
 rest(s)
 return text and said(s,who,"theft.gone",text)
end
local function over(s,w,key,list,j)
 local who,text=T.who(s),turn(s,w,key,list)
 s.data.theftJob,s.theftAway=nil,nil
 rest(s)
 local with=j.with and (w.theft or {}).with
 if with then
  s.theftHome={who=with,level=s:level(with)}
  local own=key=="wrecked" and "wrecked" or key:find("%.hurt$") and "hurt" or (key=="delivery" or key:find("%.done$")) and "done"
  if own and aside(s,with,own) then return end
 end
 if text then require("inner_rides").mail(s,who,"theft."..key,fill(j,text)) end
end
local late={{"Forget it. They got there first.","Too late. Get out of there."},{"Time ran out. Leave it alone.","Forget the car. Just get back safe."}}
local rough={{"I said smooth. Get clear of that thing.","Get out. That car is done."},{"Leave the damn thing. I need you in one piece.","Get clear. Call me when you're safe."}}
local scrap={{"That's the last one. Let 'em walk.","Good. No race for those assholes."},{"That's all of 'em. You owe me a ride home now.","You just made a whole lot of people late for work."}}
function T.step(s,w,dt)
 local j=s.data.theftJob
 if not j or w.loading then return end
 -- The story takes her out of reach for good.
 if w.tss01=="complete" and w.known and w.known[T.who(s)]==true and not P.story(w,T.who(s)) then s.data.theftJob=nil;return end
 if j.stage=="meet" or s.phase~="idle" or w.paused then return end
 local t=w.theft or {}
 if w.recovering then return end
 -- What they have to say on the way. Once each.
 if j.with and t.with then
  if not j.began then j.began=true;aside(s,j.with,"start")
  elseif not j.spoke and j.stage=="bring" and t.inside and t.withCar and not t.shop then
   s.theftRoad=(s.theftRoad or 0)+dt
   if t.hot and s.theftRoad>3 or s.theftRoad>14 then j.spoke,s.theftRoad=true,nil;aside(s,j.with,t.hot and "hot" or "road") end
  end
 end
 if j.variant then
  if j.variant=="wreck" and t.here then j.seconds=j.seconds or j.targets*135 end
  if j.seconds and (t.here or j.variant=="wreck") then
   j.seconds=j.seconds-dt
   if j.seconds<=0 then return over(s,w,"late",late,j) end
  end
  if j.variant=="wreck" then
   if not t.here or not t.wrecked or not t.confirmed then return end
   t.confirmed=nil
   j.left=j.left-1
   if j.left==0 then
    require("inner_gifts").money(s,"Lin",T.kinds[j.kind].pay)
    return over(s,w,"scrap",scrap,j)
   end
   local k=T.kinds[j.kind]
   j.place=j.place%#k.places+1
   for i,car in ipairs(k.cars) do
    if car[1]==j.model then local nextCar=k.cars[i%#k.cars+1];j.model,j.car=nextCar[1],nextCar[2];break end
   end
   return
  end
  if j.variant=="wired" and j.stage=="bring" and t.inside then
   j.strain=math.max(0,(j.strain or 0)+(w.slide and dt*12 or -dt*2))
   if t.damage then j.strain=j.strain+t.damage*180;t.damage=nil end
   if j.strain>=100 then return over(s,w,"rough",rough,j) end
  end
 end
 if j.stage=="go" then
  if t.here and t.inside and not t.wrecked then
   j.stage="bring"
   if j.variant then j.seconds=j.seconds or (j.variant=="rush" and 240 or 300) end
  end
  return
 end
 if not t.here then j.stage="go";return end
 if t.wrecked then return over(s,w,"wrecked",T.book(s).wrecked,j) end
 s.theftAway=t.far and (s.theftAway or 0)+dt or 0
 if s.theftAway>=T.away then return over(s,w,"left",T.book(s).left,j) end
 if not t.shop or t.inside or t.hot then return end
 local who=T.who(s)
 local k,v,before=T.kinds[j.kind],T.book(s)[j.kind],done(s,j.kind)
 s.data.jobDone=s.data.jobDone or {}
 s.data.jobDone[who.."."..j.kind]=before+1
 -- The first time pays best, and only that one says something about the player.
 local cents=k.pay//(before>0 and 2 or 1)//(t.hurt and 2 or 1)
 require("inner_gifts").money(s,who,cents)
 if before==0 then P.award(s,who,"job."..who.."."..j.kind,T.points) end
 t.done=true
 local drop=require("inner_pursuit").drops[j.delivery]
 if drop then
  local text=who=="Gat" and ("Next time you're over by "..drop[2]..", ask "..drop[3].." about work.") or ("Got it. "..drop[3].." called me from "..drop[2]..".")
  over(s,w,"delivery",{{text,"Ask "..drop[3].." about the next one."},{text,"Swing by "..drop[2].." sometime. "..drop[3].." could use you."}},j)
  return
 end
 over(s,w,j.kind..(t.hurt and ".hurt" or ".done"),t.hurt and v.hurt or v.done,j)
end
-- What there is to do now: goal and the word that matters.
function T.status(s,w)
 local j=s.data.theftJob
 if not j or j.stage=="meet" or s.phase~="idle" then return end
 local t=w.theft or {}
 if w.recovering then return end
 if j.variant=="wreck" then return {goal="Destroy the "..j.car.." ("..j.left.." left)",key=j.car,timer=j.seconds} end
 if j.stage=="go" then return {goal="Steal the "..j.car,key=j.car} end
 local dest=(require("inner_pursuit").drops[j.delivery] or {})[2] or "Rim Jobs"
 if t.shop and t.hot then return {goal="Lose the cops first",key="cops"} end
 if t.shop and t.inside then return {goal="Leave the car at "..dest,key=dest} end
 if not t.inside then return {goal="Get back in the "..j.car,key=j.car} end
 return {goal="Take the "..j.car.." to "..dest,key=dest,timer=j.seconds}
end
-- By phone: it is off, or they do another one.
function T.rows(s,w)
 local who=T.who(s,w)
 local j,say,lv=s.data.theftJob,require("inner_playa").say,s:level(who)
 if s.phase~="idle" then return {} end
 if j then
  local label=say("theft_off",lv)
  return {{label,function()
   if s.data.theftJob~=j or s.phase~="idle" then return "Expired choice" end
   said(s,"Playa","theft.off",label)
   local text=turn(s,w,"off",T.book(s).off)
   s.data.theftJob=nil
   rest(s)
   return text and said(s,who,"theft.off.answer",text,true)
  end}}
 end
 if not free(s,w) then return {} end
 local kinds={}
 for _,kind in ipairs(T.order) do if done(s,kind,w)==0 then return {} end;kinds[#kinds+1]=kind end
 local label=say("theft_again",lv)
 return {{label,function()
  if not free(s,w) then return "Expired choice" end
  said(s,"Playa","theft.again",label,nil,who)
  local text=T.again(s,w,kinds[roll(s,#kinds)])
  return text and said(s,who,"theft.again.answer",text,true)
 end}}
end
return T
