-- The last stretch with Lin and what comes after her (2.6.182). Words: inner_late_words.lua.
-- edge: "Merry Christmas, Mr. Sharp" is next and she is scared. Everybody notices.
-- secret: she and Troy talk about something nobody should hear. Whoever walks in on it is sent to somebody else.
-- After her: a goodbye to a number nobody answers (after "Burying Evidence" and "No Time to Mourn"), Gat at her grave,
-- a stone to stand at, Rollerz work while he is angry, and her list of cars.
-- Saved in s.data.late: done (talks by key), sought (who was looking for the player), asked (go back to Troy), first and
-- last (the two goodbyes: 1, 2 or 3 for none), text (Gat wrote), known and told (story events at the stone), turn.
-- Not saved: s.late (the talk that is on), s.lateAsk (the box), s.lateAct (what the player's body does).
local P=require("inner_progress")
local F=require("inner_facts")
local Words=require("inner_late_words")
local L={words=Words,quiet=45,wait=25,again=300,after=60,near=3.3,leave=4.5,crowd=3.2,pause=1.2,points=3,live=90}
-- Where Lin used to smoke, behind the church (inner_rooms.lua, linstone).
L.stone={-730.02,-3.76,113.52}
L.names={"Julius","Dex","Gat","Aisha"}
L.talk={}
for _,t in ipairs(Words.talks) do L.talk[t.key]=t end
-- Lines that say her name when nobody else may any more.
local function mark(v) if type(v)=="string" then F.late[v]=true elseif type(v)=="table" then for _,x in pairs(v) do mark(x) end end end
mark(Words.bye);mark(Words.angry);mark(Words.cars);mark(Words.stone);mark(Words.summon);mark(L.talk["grave.Gat"])

local function clock(s) return s.data.clock or 0 end
local function book(s) s.data.late=s.data.late or {};return s.data.late end
local function done(s,key) local d=book(s).done;return d~=nil and d[key]==true end
local function finish(s,key) local b=book(s);b.done=b.done or {};b.done[key]=true end
local function tier(level) return level>=3 and 2 or 1 end
local function over(w,id) return w~=nil and w[id]=="complete" end

-- ------------------------------------------------------------ where the story is
function L.edge(w) return require("inner_outing").edge(w) and P.story(w,"Lin") end
-- Her last night is behind her, that mission is not: she turns everything down.
function L.off(s,name) return name=="Lin" and s.data.linLast~=nil end
function L.dead(s,w) return s:unlocked() and over(w,"wr06") and w.known~=nil and w.known.Lin==true end
function L.angry(w) return over(w,"wr07") and not over(w,"wr08") end
function L.mourning(s,w) return L.dead(s,w) and over(w,"wr08") and done(s,"grave.Gat") end
-- Who looks after her cars now.
function L.heir(s,w) return L.mourning(s,w) and P.story(w,"Gat") end
-- Gat waits out there until the player has been.
function L.host(s,w)
 local b=s.data.late
 return b and b.text and not done(s,"grave.Gat") and L.dead(s,w) and over(w,"wr08") and "Gat" or nil
end

-- ------------------------------------------------------------ what they say
-- All of a list before one comes again. words: inner_words.lua, or nothing.
local function turn(s,key,list)
 s.data.rotations=s.data.rotations or {}
 local r=s.data.rotations
 local n=r["late."..key] or require("inner_replay").roll(s,"late."..key)
 r["late."..key]=n+1
 return list[1+n%#list]
end
-- Lin while she is on edge. kind: hi, again, bye, up, beside. Nil when she is not, or for anybody else.
function L.line(s,w,name,kind)
 if name=="Gat" and s and w and L.angry(w) then
  if kind=="beside" then return turn(s,"short.near",{"Put that down. You heard from Lin?","Right here. Tell me what you know.","Look at me. Did she call?"}) end
  return turn(s,"short."..kind,kind=="bye" and {"Watch your back.","Call if you hear anything."} or {"Tell me you found something.","I'm listening.","I need names. You got any?"})
 end
 if name=="Gat" and s and w and over(w,"wr08") and (not ((w.finished or {}).wr09 or (w.past or {}).wr09) or s.data.priceAt and clock(s)-s.data.priceAt<1800) then
  if kind=="beside" then return turn(s,"quiet.near",{"Put the phone away. Sit with me a minute.","I'm right here. What's up?","I'd rather talk face to face today."}) end
  if kind=="up" then return turn(s,"quiet.call",{"Yeah. Glad you called.","Been a long week. What's up?","I could use a little company."}) end
  return turn(s,"quiet."..kind,kind=="bye" and {"Stay in one piece, huh?","Call me when you get back."} or {"You still look like hell. Good to see you, though.","Been a long week. What's up?","I could use a little company."})
 end
 if name~="Lin" or not s or not w or not L.edge(w) then return end
 local list=Words.edge[kind]
 local level=s:level("Lin")
 if type(list[1])=="table" then list=#list==2 and list[tier(level)] or list[level] end
 return turn(s,"edge."..kind..level,list)
end
L.responses={
 call={"Can't talk. I'll call you back.","Bad time. Keep your phone on.","You got ten seconds. Actually, make that zero.","I'm waiting on another call. Don't tie up the line.","Hey. I'm fine. I gotta go.","I hear you. I just can't talk here.","Look, if I don't call right back, don't keep ringing."},
 ride={"Your shifting's fine. It's my schedule that sucks.","I'd love to see what you did to that clutch. Can't today.","Save me a seat some other time.","You're driving without a critic today. Enjoy it.","I got a ride already. Go easy on the tires.","You finally learn to downshift and I gotta work.","Ask Johnny. Tell him to put his damn seat belt on."},
 work={"Nothing. Unless you feel like doing laundry.","I'm fresh out. Hell, you got anything for me?","No leads. Bet that's the first time you've heard me shut up.","You got my last one. Don't spend it all in one place.","My hands are full. Yours don't have to be.","No jobs today. Try that thing people call a day off.","Nothing on my mind right now. Scares me too."}}
function L.busy(s,kind)
 kind=kind or "work"
 return turn(s,"busy."..kind,L.responses[kind])
end
-- Troy, with the player suddenly beside him. Somebody was looking for them, he says.
function L.caught(s,w)
 local open,new={},{}
 for _,n in ipairs(L.names) do
  if P.present(s,w,n) then open[#open+1]=n;if not done(s,"sought."..n) then new[#new+1]=n end end
 end
 local list=#new>0 and new or open
 if #list==0 then return end
 local who=list[1+math.floor(math.min((s.api.random or math.random)(),.9999)*#list)]
 local b=book(s)
 if not done(s,"sought."..who) then b.sought=who end
 return (turn(s,"caught",Words.caught):gsub("%%s",who)),who
end
function L.cool(s,name)
 s.data.calledOff=s.data.calledOff or {}
 s.data.calledOff[name]=clock(s)+300
end
function L.noRide(s,w,name)
 if clock(s)<((s.data.calledOff or {})[name] or 0) then
  return turn(s,"cancel."..name,{"You just called it off. Give me a minute.","I made other plans when you cancelled.","Now you want to go out? Not right now."})
 end
 if name=="Gat" and L.angry(w) then
  return turn(s,"notnow",{"No. I need a little time.","I can't sit in a car right now. I need to know who did this.","Unless we're going after the Rollerz, count me out.","I keep calling her. I don't know what the fuck else to do."})
 end
end
function L.follow(s) return turn(s,"follow",Words.follow) end

-- ------------------------------------------------------------ talks
local function now(s,w,name)
 local worry
 for _,t in ipairs(Words.talks) do
  if t.who==name and not done(s,t.key) then
   if t.when=="edge" and L.edge(w) then worry=t end
   -- Whoever sent the player here comes first.
   if t.when=="sought" and book(s).sought==name
    or t.when=="asked" and book(s).asked
    or t.when=="grave" and L.host(s,w) then return t end
  end
 end
 return worry
end
local function write(s,who,id,text,name)
 table.insert(s.data.history,{who=who,id=id,text=text,read=true,channel="in person",contact=who=="Playa" and name or nil})
 return text
end
-- Rows for whoever stands in front of the player: {label, fn, only}. only: nothing else can be said right now.
function L.rows(s,w,name)
 if s.phase~="idle" or s.result or not P.present(s,w,name) then return {} end
 local b=book(s)
 if b.shore and not b.checked and over(w,"wr06") and not over(w,"wr07") and name=="Gat" then
  return {{ "Any word?",function()
   if b.checked or over(w,"wr07") or not P.present(s,w,name) then return "Expired choice" end
   b.checked=true
   local line=b.shore=="garage" and "I told Troy where they had me. He's checking the garages. Nothing yet." or "I asked around the Row. Everybody heard the sirens. Nobody saw her."
   return write(s,name,"late.search",line,name)
  end}}
 end
 local t,level=now(s,w,name),s:level(name)
 local on=s.late
 if on and on.name~=name then on=nil end
 if on and (clock(s)-on.at>L.live or not t or t.key~=on.key) then s.late,on=nil,nil end
 if not t then return {} end
 if not on then
  local label=t.open[level]
  return {{label,function()
   if now(s,w,name)~=t or s.phase~="idle" then return "Expired choice" end
   s.late={name=name,key=t.key,step=1,at=clock(s)}
   write(s,"Playa","late."..t.key,label,name)
   local line=t.first[tier(level)]
   if t.key=="grave.Gat" and book(s).shore then
    line=book(s).shore=="garage" and "I got out of that garage thinking she'd be waiting to give me hell. I wish she was." or "I should've gone with you. I keep thinking about that damn phone."
   end
   return write(s,name,"late."..t.key..".first",line,name)
  end}}
 end
 local rows={}
 local step=t.steps[on.step]
 for i=1,2 do
  local label=step.say[i][level]
  rows[i]={label,function()
   if s.late~=on or t.steps[on.step]~=step or s.phase~="idle" then return "Expired choice" end
   write(s,"Playa","late."..t.key.."."..on.step.."."..i,label,name)
   local text=write(s,name,"late."..t.key.."."..on.step..".reply",step.back[i][tier(level)],name)
   on.step,on.at=on.step+1,clock(s)
   if on.step>#t.steps then
    s.late=nil
    finish(s,t.key)
    P.award(s,name,"late."..t.key,L.points)
    local b=book(s)
    if t.when=="sought" then b.sought=nil;b.asked=true elseif t.when=="asked" then b.asked=nil end

   end
   return text
  end,only=true}
 end
 return rows
end
-- What had already happened when she was buried. She knew about that.
function L.know(s,w,exact)
 local b=book(s)
 if b.timeline then return end
 b.timeline=exact and "rescue" or "loaded"
 b.linLevel=s:level("Lin")
 b.known={}
 for _,n in ipairs(Words.stone.news) do
  local id=n.after[1]
  if id~="all" and (w.past or {})[id] then b.known[id]=true end
 end
 if L.whole(w) then b.known.all=true end
end
function L.whole(w) local p=w.past or {};return p.vk09 and p.lc10 and p.wr09 and true or false end
local function news(s,w)
 local b=book(s)
 b.known,b.told=b.known or {},b.told or {}
 local level=b.linLevel or s:level("Lin")
 for _,n in ipairs(Words.stone.news) do
  local id=n.after[1]
  if not b.known[id] and not b.told[id] and (id=="all" and L.whole(w) or (w.past or {})[id]) then
   b.told[id]=true
   return n[1][level]
  end
 end
 if level>=3 and b.timeline=="rescue" and (b.visits or 0)%3==1 then
  for _,n in ipairs(Words.stone.news) do
   local id=n.after[1]
   if b.known[id] and Words.stone.memories[id] and not b.told[id] then
    b.told[id]=true
    return turn(s,"remember."..id,Words.stone.memories[id])
   end
  end
 end
 local whole=L.whole(w)
 local list=whole and Words.stone.whole or Words.stone.any
 local pool={}
 for i=1,({6,10,14,16})[level] do pool[i]=list[i] end
 return turn(s,whole and "whole" or "any",pool)
end
-- 1 nothing, 2 close the eyes, 3 pour one out, 4 talk to her. What is said, if anything.
function L.respects(s,w,pick)
 s.lateAct=({"stand","kneel","pour","stand"})[pick]
 book(s).visits=(book(s).visits or 0)+1
 if pick==4 then return news(s,w) end
end
local function say(s,text) if text and s.api.say then s.api.say("Playa",text) end end
function L.goodbye(s,w)
 if not s or not w or not w.known or not s.unlocked or not L.dead(s,w) then return end
 if s.data.late and (s.data.late.first or s.data.late.last) then return end
 local b=book(s)
 if L.angry(w) and not b.first then return "first",Words.bye.first end
 if over(w,"wr08") and not b.last then
  local sent=b.first==1 or b.first==2
  return "last",sent and Words.bye.second or Words.bye.whole
 end
end
-- at: where the player is. foot: on foot and standing free. crowd: somebody close enough to be talked to.
function L.search(s,w,dt)
 if not s.searchWait or not w.single or w.replay~=false then return end
 s.searchWait=s.searchWait-dt
 if s.searchWait>0 then return end
 s.searchWait=nil
 local b=book(s)
 if not b.replied or b.checked or not P.belongs(s,w,"Gat") then return end
 local lines={}
 if P.belongs(s,w,"Troy") then lines[#lines+1]="Troy checked with his guys. Nobody saw her get out. I'm still looking." end
 if P.belongs(s,w,"Dex") then lines[#lines+1]="Dex is checking the hospitals. I got the garages. You hear anything, call." end
 if P.belongs(s,w,"Julius") then lines[#lines+1]="Just talked to Julius. He hasn't heard from her either. Where the hell is she?" end
 if #lines==0 then return end
 b.checked=true
 local text=turn(s,"search",lines)
 table.insert(s.data.history,{who="Gat",channel="sms",id="late.search.result",text=text,read=false})
 return text
end
function L.shore(s,w)
 if not w.single or w.replay~=false or not P.belongs(s,w,"Gat") then return end
 local b=book(s)
 if b.shore then return true end
 local joined=s.data.linLast and s.data.linLast.gat
 local lines=joined and {
 "Woke up in a garage. Two guys asking questions. They're out cold. Lin?",
 "They got me too. Left me in a garage with two idiots. Where's Lin?",
 "Got my head split open. They tried questioning me in a garage. I walked out. You get Lin?",
 "Last thing I saw was you going down. Came to in a garage. They tried asking questions. I'm out. Where are you two?"
 } or {
 "Cops all over that meet. Where's Lin?",
 "Saw the cops heading over. You hear from Lin?",
 "Half the damn precinct went to that meet. You and Lin okay?",
 "I been calling both of you. Cops everywhere. Tell me you got her out."
 }
 b.shore=joined and "garage" or "meet"
 table.insert(s.data.history,{who="Gat",channel="sms",id="late.shore",read=false,text=lines[s:level("Gat")]})
 return true
end
function L.tick(s,w,dt,free,e)
 e=e or {}
 local q=s.lateAsk
 s.lateWorld=w
 if L.dead(s,w) and not book(s).timeline then L.know(s,w,false) end
 local last=s.data.linLast
 if free and last and last.at and not last.reminded and clock(s)-last.at>=180 and s.phase=="idle" and not s.task and not s.data.mail and L.edge(w) and P.allowed(s,w,"Lin") then
  last.reminded=true
  require("inner_rides").mail(s,"Lin","last.wait",({"Stick by the church. I got a call to make.","Hang around the church. I'll call. It's important.","Stay close to the church, kid. I'll call you soon.","Keep your phone on, okay? I'll call you at the church. Promise."})[s:level("Lin")])
 end
 if not free or s.phase~="idle" or s.result or s.task or not L.dead(s,w) then
  s.lateAsk=nil
  if not free then s.lateQuiet=0 end
  return
 end
 s.lateQuiet=(s.lateQuiet or 0)+dt
 local b=book(s)
 -- Gat writes when it is all over.
 if over(w,"wr08") and not b.text then
  s.lateSince=s.lateSince or clock(s)
  if clock(s)-s.lateSince>=L.after and P.present(s,w,"Gat") and not s.data.mail then
   b.text=true
   require("inner_rides").mail(s,"Gat","late.summon",turn(s,"summon",Words.summon))
  end
 end
 if L.host(s,w) and not s.late then
  b.waiting=(b.waiting or 0)+dt
  if b.waiting>=360 and not s.data.mail and P.present(s,w,"Gat") then
   require("inner_rides").mail(s,"Gat","late.handover","Couldn't wait out back all day. I got Lin's list. Call me about the cars from now on.")
   finish(s,"grave.Gat")
  end
 end
 if L.angry(w) and w.icMinute then
  if not b.sinceSharp or w.icMinute<b.sinceSharp then b.sinceSharp=w.icMinute end
  if w.icMinute-b.sinceSharp>=1440 and not b.price and not s.data.mail and P.present(s,w,"Gat") then
   b.price=true
   require("inner_rides").mail(s,"Gat","late.price","It's been a day. Price still has his boys out there. Let's go find the son of a bitch.")
  end
 end
 if L.angry(w) and not w.icMinute and not b.told0 and not s.data.mail and P.present(s,w,"Gat") and s.lateQuiet>=L.quiet*2 then
  b.told0=true
  require("inner_rides").mail(s,"Gat","late.angry",turn(s,"angry.text",Words.angry.text))
 end
 -- Her stone.
 local at=e.at
 local d=at and L.dead(s,w) and over(w,"wr08") and math.sqrt((at[1]-L.stone[1])^2+(at[3]-L.stone[3])^2+(at[2]-L.stone[2])^2) or 99
 if d>L.leave then s.lateStone=nil end
 local st=s.lateStone
 if st then st.rest=st.rest-dt end
 if d>L.near or e.foot==false or e.crowd or st and (st.shut or st.rest>0) then if q then s.lateAsk=nil end;return end
 if not q then
  s.lateStone=st or {n=0,rest=0}
  s.lateAsk={stone=true,who="Lin",text=Words.stone.prompt}
 end
end
-- For the box (inner_answers.lua), as in inner_outing.lua: what is asked, the rows, the time left.
function L.window(s)
 local q=s and s.lateAsk
 if not q then return end
 local w=s.lateWorld or L.w
 local rows={}
 if q.stone then
  for i,label in ipairs(Words.stone.say) do
   rows[i]={label=label,run=function()
    if s.lateAsk~=q then return end
    s.lateAsk=nil
    local st=s.lateStone or {n=0}
    s.lateStone=st
    if i==4 then st.n=st.n+1 end
    local text
    if i~=4 or st.n<3 then text=L.respects(s,w,i) else s.lateAct="stand" end
    -- Enough for one visit.
    if i==4 and st.n>=3 then text,st.shut=turn(s,"last",Words.stone.last),true end
    st.rest=text and 3+#text*.06 or 9
    say(s,text)
   end}
  end
  return q,rows
 end
end
return L
