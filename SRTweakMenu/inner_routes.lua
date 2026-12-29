-- Work they know about: the player asks, they name one of the game's own activities on their streets, and the map leads
-- there. Where to go is always the start marker itself: it has to stand there right now, switched on (World:spot).
local L=require("inner_leads")
local P=require("inner_progress")
local R={points=3,most=3,enough=240} -- most: how often they name something else, enough: seconds after that until they can be asked again
local byId={}
for _,r in ipairs(L.list) do byId[r[1]]=r end
local function able(field,s,w,name)
 return s.phase=="idle" and not s.result and not require("inner_theft").busy(s) and not s.task and w.single==true and w.replay==false and not w.loading and not w.recovering
  and L.turf[name] and P.allowed(s,w,name) and field.world and field.world.spot and true or false
end
-- Everything this person could send the player to now.
function R.open(field,s,w,name)
 local out={}
 if not able(field,s,w,name) then return out end
 for _,r in ipairs(L.list) do if L.knows(name,r[1]) and field.world:spot(r[1]) then out[#out+1]=r end end
 return out
end
local function say(s,name,key) return require("inner_playa").say(key,s:level(name),name) end
local function line(s,w,name,key,list)
 if not s.words then return list[1] end
 s.words:now(s,w)
 return s.words:turn("lead."..key.."."..name,name,list) or list[1]
end
-- face: they are standing here, so it is no text (set while one of the rows below runs).
local face
local function told(s,who,id,text,name)
 table.insert(s.data.history,{who=who,id=id,text=text,read=true,contact=who=="Playa" and name or nil,channel=(s.thread or face) and "in person" or nil})
 return text
end
-- One of them, never the last one again while there is another, and not what they were just sent to do.
local function pick(field,s,w,name)
 local list=R.open(field,s,w,name)
 if #list==0 then return end
 local d=s.data
 d.leadLast=d.leadLast or {}
 local fresh={}
 for _,r in ipairs(list) do if r[1]~=d.leadLast[name] then fresh[#fresh+1]=r end end
 if #fresh==0 then fresh=list end
 local roll=(s.api.random or math.random)()
 local r=fresh[1+math.floor(math.min(roll,.999)*#fresh)]
 d.leadLast[name]=r[1]
 return r
end
local function name_one(field,s,w,name,n)
 local r=pick(field,s,w,name)
 if not r then field.lead=nil;return told(s,name,"lead.none",line(s,w,name,"none",L.words[name].none)) end
 field.lead={owner=s,name=name,id=r[1],n=n or 0}
 return told(s,name,"lead."..r[1],(line(s,w,name,r[2],L.words[name][r[2]]):gsub("%%s",r[3])))
end
-- Something they named that still waits for an answer.
function R.pending(field,s,w,name)
 local lead=field.lead
 return lead and lead.owner==s and lead.name==name and able(field,s,w,name) and field.world:spot(lead.id) and lead or nil
end
-- Keep the displayed choice stable when the phone rebuilds a page.
local another={
 {"Anything closer?","And besides that?","Something different?"},
 {"Anything on this block?","Who else needs something?","You got anything quicker?"},
 {"What if I got all afternoon?","Anybody else been asking for help?","What else is going on around here?"},
 {"Anything else you need somebody to take care of?","I'm listening. Just give me another one.","Last time I asked, you had a whole list."}}
local decline={
 {"Forget it.","I'm good."},{"Never mind. Thanks anyway.","I'll sit this one out."},
 {"Thought I had time. I don't.","Yeah, I better leave that one alone."},
 {"You know what? I talked myself out of working today.","I owe you a beer for making you go through all that."}}
local pass={{"I'm out.","Another time."},{"Not today. Sorry.","Some other time."},{"I shouldn't have kept you. I'll pass.","I'll let somebody else take it."},{"You know what? Give it to somebody who actually wants it.","I made you run through the whole list. My bad."}}
local other={
 Julius={"Don't keep people waiting.","Next time I'll start at the bottom.","I could use a straight answer, playa.","Come sit with me next time. You don't need an excuse."},
 Lin={"I'm going back to work.","Pick one before I get old.","I could've changed my oil by now.","Next time you wanna hear my voice, just call."},
 Gat={"Get the fuck outta here.","Man, you got me all excited.","Fine. More for me.","You're lucky I like you. Who else gets to waste this much of my time?"},
 Dex={"I got calls to make.","I'll cross you off for today.","Want me to start over? I'm kidding.","I should charge you for the consultation."},
 Troy={"Okay. We're done.","I just burned through half a pack.","Next time I'll give you the short version.","I could've walked to the bar and back. Come on, you owe me one."},
 Aisha={"I'm busy too.","Next time, just say no.","You could've told me that ten minutes ago.","All that just to get me alone?"}}
local wasted={
 Aisha={"Then why ask me?","Baby, make up your mind.","I got a whole other list. Kidding.","Next time take me out to eat first."},
 Julius={"Next time, ask when you're ready to work.","You got somewhere to be, say so.","I could've sent three people out by now.","Buy me lunch next time you want to sit and talk."},
 Lin={"You keeping me here for a reason?","You looking for work or a ride home?","Next time, just tell me you're bored.","You could've just asked me to hang out, dumbass."},
 Dex={"That was time I could've used.","You want me to write all that down too?","You got a better idea, I'm listening.","I could've done the first one while we were talking."},
 Gat={"The fuck did you ask for?","Shit, I forgot what the first one was.","So you just wanted to hear my voice?","Next time I get to say no four times. Deal?"},
 Troy={"Then why'd you ask?","You could've led with that.","All right. I'll tell 'em you're busy.","Fine. You're buying the next round."}}
-- What the player can say about it. All of it is about work; what answers an offer comes alone (only).
function R.rows(field,s,w,name,rows,near)
 if not able(field,s,w,name) then return end
 local lead,route=R.pending(field,s,w,name),field.tipRoute
 local first=#rows
 local function done()
  for i=first+1,#rows do
   local fn=rows[i][2]
   rows[i].work,rows[i].only=true,lead~=nil or nil
   rows[i][2]=function() face=near;local ok,text=pcall(fn);face=nil;if not ok then error(text,0) end;return text end
  end
 end
 if route and route.owner==s and route.name==name then
  rows[#rows+1]={say(s,name,"work_drop"),function()
   if field.tipRoute~=route then return "Expired choice" end
   told(s,"Playa","lead.drop",say(s,name,"work_drop"),name)
   field.tipRoute,s.data.lead=nil,nil
   return told(s,name,"lead.off",line(s,w,name,"later",require("inner_road_"..name:lower()).talk.later[s:level(name)>=3 and 2 or 1]))
  end}
  return done()
 end
 if not lead then
  local wait=(s.data.leadRest or {})[name]
  if wait and (s.data.clock or 0)<wait or #R.open(field,s,w,name)==0 then return end
  rows[#rows+1]={say(s,name,"work_ask"),function()
   if not able(field,s,w,name) then return "Expired choice" end
   told(s,"Playa","lead.ask",say(s,name,"work_ask"),name)
   return name_one(field,s,w,name)
  end}
  return done()
 end
 rows[#rows+1]={say(s,name,"work_yes"),function()
  local at=able(field,s,w,name) and field.world:spot(lead.id)
  if field.lead~=lead or not at then return "Expired choice" end
  field.lead=nil
  told(s,"Playa","lead.yes",say(s,name,"work_yes"),name)
  field.tipRoute={owner=s,name=name,id=lead.id,dest="@"..lead.id,left=900,age=0}
  local kind=byId[lead.id][2]
  s.data.lead={who=name,id=lead.id,kind=kind,base=field.world:stat(L.stat[kind])}
  return told(s,name,"lead.go",line(s,w,name,"go",L.words[name].go))
 end}
 local more=L.more[name][byId[lead.id][2]]
 if more and not lead.more then
  rows[#rows+1]={say(s,name,"job_more"),function()
   if field.lead~=lead then return "Expired choice" end
   lead.more=true
   told(s,"Playa","lead.what",say(s,name,"job_more"),name)
   return told(s,name,"lead.more",more)
  end}
 end
 if #R.open(field,s,w,name)>1 and not lead.last then
  local label=(lead.n or 0)>0 and another[s:level(name)][1+(lead.n-1)%3] or say(s,name,"work_else")
  rows[#rows+1]={label,function()
   if field.lead~=lead then return "Expired choice" end
   told(s,"Playa","lead.else",label,name)
   -- They are no menu. After a few it is this one or none.
   if (lead.n or 0)>=R.most then
    lead.last=true
    s.data.leadRest=s.data.leadRest or {}
    s.data.leadRest[name]=(s.data.clock or 0)+R.enough
    return told(s,name,"lead.enough",line(s,w,name,"enough",L.enough[name]))
   end
   return name_one(field,s,w,name,(lead.n or 0)+1)
  end,choice="work_else"}
 end
 local lv=s:level(name)
 local times=(s.data.passesByName or {})[name] or 0
 local label=(lead.n or 0)>0 and (times%3==0 and decline[lv][lead.last and 2 or 1] or pass[lv][times%3]) or say(s,name,"work_drop")
 rows[#rows+1]={label,function()
  if field.lead~=lead then return "Expired choice" end
  field.lead=nil
  s.data.passCount=(s.data.passCount or 0)+1;s.data.passesByName=s.data.passesByName or {};s.data.passesByName[name]=times+1
  told(s,"Playa","lead.drop",label,name)
  if lead.last and wasted[name] then return told(s,name,"lead.wasted",require("inner_street").turn(s,"pass"..name..lv,{wasted[name][lv],other[name][lv]})) end
  return told(s,name,"lead.off",line(s,w,name,"later",require("inner_road_"..name:lower()).talk.later[s:level(name)>=3 and 2 or 1]))
 end,choice="work_drop"}
 done()
end
-- Did the player do it? The game counts every level that is won. The one who sent them hears about it, once per place.
function R.watch(field,s,w,free)
 local d=s.data.lead
 if not d or not field.world or not field.world.stat then return end
 local running=field.world.running and field.world:running()
 if running and running==d.id then d.on=true end
 local n=field.world:stat(L.stat[d.kind])
 if d.base==nil then d.base=n end
 if running or not free or s.phase~="idle" or s.result or not n or not d.base then return end
 if n<=d.base then return end
 if not d.on then d.base=n;return end
 s.data.lead=nil
 s.data.acts=s.data.acts or {}
 local mine=s.data.acts[d.who] or {}
 s.data.acts[d.who]=mine
 mine[d.id]=(mine[d.id] or 0)+n-d.base
 if not P.story(w,d.who) then return end
 P.award(s,d.who,"act."..d.id,R.points)
 require("inner_rides").mail(s,d.who,"lead.done",line(s,w,d.who,"done",L.words[d.who].done[s:level(d.who)>=3 and 2 or 1]))
end
-- The way there. It ends at the marker, when a mission or an activity begins, or when the player draws a route of their own.
function R.tick(field,s,w,at,dt,idle,free)
 R.watch(field,s,w,free and idle)
 -- A mission they told the player about, and the player said yes (inner_briefs.lua): the same way there.
 if s.wantRoute then
  local id=s.wantRoute
  s.wantRoute=nil
  if field.world and field.world.spot and field.world:spot(id) then field.tipRoute={owner=s,name="mission",id=id,dest="@"..id,left=900,age=0} end
 end
 local r=field.tipRoute
 if not r then return end
 local gps=package.loaded.waypoint
 if not idle or r.owner~=s or s.phase~="idle" or w.loading or w.replay~=false or not gps or not gps.routeBusy then
  field.tipRoute=nil;return
 end
 if not free or w.paused then field.bare=r.point;return r.point and r.dest end
 r.left,r.age=r.left-dt,(r.age or 0)+dt
 r.point=field.world:spot(r.id)
 local p=r.point
 -- The old route is still there for a moment. After that, one the player draws wins over ours.
 if r.left<=0 or r.age>3 and gps.routeBusy(true) or not p or not (math.abs(p[2])<2000)
  or (p[1]-at[1])^2+(p[3]-at[3])^2<36 and math.abs(p[2]-at[2])<5 then
  field.tipRoute=nil;return
 end
 field.bare=p
 return r.dest
end
return R
