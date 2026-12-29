-- One optional favor per contact, level two and up. Lin's is in inner_lin.
-- Evidence is a rise in a counter the stock game keeps. No deadline, no penalty.
-- counts[stat] must be a verified reading; without it the favor is not offered.
-- tell: seconds in which the player can say first that it is done. After that they notice by themselves.
local M={points=15,tell=60}
local Tags=require("inner_tags")
M.jobs={
 Julius={goal="Put up tags",stat="tags",need=3,max=75,ask="Need anything done?",
  offer={{"Three walls out there got nothin' on 'em. Put our name up.","Go throw our tag up in three spots. I'm tired of readin' everybody else's."},
   {"I need three tags up. I'd do it, but I don't climb shit no more.","Hit three walls for me. Put 'em where it'll piss somebody off."},
   {"Three walls, your pick. I want 'em to look out the window and lose their appetite.","Tag three spots. Do it big. I wanna see that shit from the bus."}},
  yes="Good. And spell it right. I've seen some things.",no="Fine. Walls ain't goin' nowhere.",again="Them three walls still need our name on 'em. Unless you're scared of paint.",
  done={{"Saw your three. Clean work. Ain't nobody gonna miss that.","Three up. I already heard somebody cussin' about it. Good."},
   {"Took the long way home to look at 'em. Don't tell nobody.","Fella asked me who did them walls. I said I ain't see shit."},
   {"I stood lookin' at one so long a cop asked if I was lost.","Years I been readin' other people's names on my street. Now I'm readin' ours."}}},
 Gat={more="There's a guy with a stopwatch. You break things till he can't count that high. That's it.",
  goal="Beat every level of a Mayhem",stat="vandalism",need=1,ask="You need a hand with anything?",
  offer={{"There's a guy who pays people to wreck a street. Go wreck one. All of it.","You ever break stuff for money? Do it till the guy runs out of money."},
   {"Go tear up a neighborhood. Don't stop when it's fun. Stop when it's gone.","I got twenty bucks says you can't flatten a whole street. Prove me wrong."},
   {"I can't sleep when it's quiet. Go break a street for me. Start with the windows.","Go cause some fucking mayhem. Save the expensive shit for last."}},
  yes="Fuck yeah. Make it loud.",no="Weak. Fine.",again="Still no sirens. I'm sitting here by the window like an asshole.",
  done={{"Heard it from here. I won twenty bucks. You get none of it.","That's how you wreck a street. I got a tear in my eye. Might be smoke."},
   {"Car alarms went for an hour. I slept like a baby.","Nice fuckin' job. I'm so jealous I could shoot somebody."},
   {"Okay, start over. What blew up first? Go slow. Don't skip the glass.","Next time I'm coming with you. You drive, I break shit, we both run."}}},
 Dex={more="You take a truck, you drop it where the guy says, you go get the next one. All of them.",
  goal="Beat every level of a Hijacking",stat="hijacking",need=1,ask="You need something picked up?",
  offer={{"I've got buyers, and nothing to sell them. Go take some trucks. The whole list.","There's a guy paying for hijacked trucks. Get him every one he wants."},
   {"Trucks go missing in this town all the time. I need them going missing to us.","Take a hijacking job and see it through. Half a list is worth nothing to me."},
   {"I'd trust two people with this, and I'm busy. Get every truck on the list.","Your route, your call. Just bring in the whole list. I'll handle the buyers."}},
  yes="My man. Call me when it's done. Not during.",no="Cool. I'll just sit here and lose money.",again="Those trucks are still out there. My buyer called twice today.",
  done={{"Run's in the books. You're making me look smart.","Nothing on fire, nobody following you. I'm almost suspicious."},
   {"I'd have gone around the other way. I'd have been wrong. That's off the record.","Everything showed up on time. You know how long I waited to say that?"},
   {"I used to sweat these. Tonight I sat down and ate.","Keep this up and I'm out of a job. Don't tell Julius I said that."}}},
 Troy={more="You wait for a car, you step out, you roll. Some doctor signs something. Then you do it again.",
  goal="Beat every level of an Insurance Fraud",stat="fraud",need=1,ask="You want me to handle something?",
  offer={{"There's a doctor paying people to get hit by cars. We could use the money. Wear padding.","You know that insurance scam? Somebody's gotta go fall on a car. Not me."},
   {"The insurance thing. Get hit, roll, collect. Do it till they stop paying.","I hate asking this. We need the insurance money. Watch the big trucks, alright?"},
   {"Only you could make money getting run over. Get all of it, and land on your side.","Go see about that insurance scam. Stay off your head, okay? I mean it."}},
  yes="Cover your neck. I'm not kidding.",no="Good. That's the first smart answer I heard all day.",again="That insurance job's still there. I'm not in a hurry for you to do it, either.",
  done={{"You did it? How are you walking?","I heard you bounced twice. People were clapping."},
   {"I wrote it all down. In my head. Thanks, kid.","I bought you aspirin. The big bottle. I took four on the way here."},
   {"Somebody told me how high you went. I had to go outside.","You're alive. Great. That's the last favor I'm ever asking anybody."}}},
 Aisha={more="They're just lying around out there. Alleys, rooftops, behind things. Nobody ever looks up.",
  goal="Find lost CDs",stat="cds",need=3,max=60,ask="Can I bring you anything?",
  offer={{"People drop CDs all over this city. Bring me three? I'm begging.","If I hear the same album again I'll lose it. Find me three CDs, any three."},
   {"Find me three of those lost CDs. I've played everything in here to death.","I need three CDs. Johnny keeps bringing me the same two."},
   {"Bring me three discs. We'll make fun of the covers.","Three lost CDs. I want to see what you think I'd like. Choose carefully."}},
  yes="You're an angel. Don't scratch them.",no="Fine. I'll go back to the radio. They keep playing my old stuff.",again="Still no new music in here. I'm going a little crazy, honestly.",
  done={{"Three CDs! I haven't heard one of these since I was fifteen.","Two good ones, and one I'm using for a coaster. Thank you."},
   {"I know every word already. I also fixed two of the choruses.","One's got a love letter in the case. I'm keeping it. It's not very good."},
   {"I saved the worst one for you. We're going to laugh till it hurts.","You picked exactly what I'd have picked. I'm a little annoyed, honestly."}}}
}
-- off: what they say when the player calls it off. alone: he did, and then it was done anyway (inner_tags).
M.words={
 Julius={off={"Aight. Them walls been dirty this long.","Fine. Don't make a habit of it."},
  alone={"Thought you was off that. Drove by, and there's our name. Good.","I ain't say nothin', and you went and did it anyway. I like that."}},
 Gat={off={"You're calling it off? Boo.","Fine. I'll go hit something myself."},
  alone={"You quit, and then you did it anyway? That's the most me thing you ever did.","Somebody finished those walls. If it wasn't you, I owe a stranger a drink."}},
 Dex={off={"Noted. I'll move things around.","Okay. Tell me sooner next time."},
  alone={"You told me no and then did it anyway. I can work with that.","I'd crossed that off. I put it back on just to cross it off again."}},
 Troy={off={"Good. I mean, okay. Good.","That's alright. Stay in one piece."},
  alone={"You went back for those walls? You didn't have to do that. Thanks.","I saw the walls. I thought we were done with that. I'm not complaining."}},
 Aisha={off={"You're breaking my heart. Slightly.","Okay. You still owe me one, though."},
  alone={"You said no, and then I hear it's done. Look at you.","You finished my walls without telling me? I love a surprise."}},
 Lin={off={"Seriously? Fine.","Whatever. I had other plans for you anyway."},
  alone={"You bailed, and then you did it anyway. Show-off.","Saw those walls got finished. Took you long enough."}}}
-- Asked what it is, exactly, when it is about walls.
M.walls={
 Julius="Find a wall with somebody else's name on it. Put ours over it. That's the whole job.",
 Gat="Spray can, wall, shake it, done. If somebody yells at you, that's a bonus.",
 Dex="Walls tell people who runs the block. Right now some of those walls are lying.",
 Troy="Spray paint and a wall. Just don't let a patrol car roll up on you while you do it, okay?",
 Aisha="You know the walls I mean. They've got some other crew's name all over them.",
 Lin="You shake the can, you paint the wall, you leave. I believe in you."}
-- What there is to say about the thing they just asked for, or nil.
function M.more(s,name)
 if require("inner_theft").host(s)==name then return require("inner_theft").book(s).more end
 local job=M.jobs[name]
 if s.tagOffer and s.tagOffer[name] or job and job.stat=="tags" then return M.walls[name] end
 return job and job.more
end
-- What the player says, by trust (2 to 4).
M.say={off={"Can't do it. Call it off.","I gotta call it off.","Call it off. I've got bigger problems right now."},
 done={"It's done.","That thing's done.","All done. You can say thank you whenever."}}
local function count(w,job)
 local n=type(w.counts)=="table" and w.counts[job.stat]
 if type(n)=="number" and n>=0 and n%1==0 then return n end
end
function M.state(s,name) return (s.data.favors or {})[name] end
-- Tagging again, for whoever wants it done this time (inner_tags). Their own favor goes first.
local function tagging(s,w,name) return (not M.jobs[name] or M.state(s,name)~=nil) and Tags.available(s,w,name) end
function M.available(s,w,name)
 if not require("inner_progress").work(w,name) then return false end
 -- Lin's car comes before anything else she could want.
 if require("inner_theft").host(s)==name and require("inner_theft").available(s,w) then return true end
 if require("inner_late").off(s,name) then return false end
 local job=M.jobs[name]
 -- (Kept for the talk that is on: a new half hour must not cut it off.)
 s.tagOffer=s.tagOffer or {}
 local t=s.phase=="conversation" and s.thread
 if t and t.name==name and t.index=="favor" and s.tagOffer[name] then return true end
 s.tagOffer[name]=tagging(s,w,name) or nil
 if s.tagOffer[name] then return true end
 if not job or M.state(s,name) or s:level(name)<2 or job.stat=="tags" and Tags.open(s,w) then return false end
 local n=count(w,job)
 return n~=nil and (not job.max or n+job.need<=job.max)
end
function M.topic(s,name)
 if require("inner_theft").host(s)==name then return require("inner_theft").topic(s) end
 local j=M.jobs[name]
 if s.tagOffer and s.tagOffer[name] then return Tags.topic(s,name) end
 if not j or s:level(name)<2 then return end
 local pair=j.offer[s:level(name)-1]
 return {"favor",j.ask,pair[1],pair[1],{"I'll do it.",j.yes,j.yes},{"Not right now.",j.no,j.again},pair[2],{j.yes,j.no}}
end
function M.answered(s,w,name,choice)
 if require("inner_theft").host(s)==name then return require("inner_theft").answered(s,w,choice) end
 if s.tagOffer and s.tagOffer[name] then s.tagOffer[name]=nil;return Tags.answered(s,w,name,choice) end
 if choice~=1 then return end
 s.data.favors=s.data.favors or {}
 s.data.favors[name]={base=M.jobs[name].stat=="tags" and Tags.base(s,w,name) or count(w,M.jobs[name])}
end
-- Once more, because the player wants to.
function M.can(s,w,name)
 local job,f=M.jobs[name],M.state(s,name)
 if not job or not f or not f.done or s.phase~="idle" or job.stat=="tags" and Tags.open(s,w) then return false end
 local n=count(w,job)
 return n~=nil and (not job.max or n+job.need<=job.max)
end
function M.again(s,w,name)
 if not M.can(s,w,name) then return end
 local job,f=M.jobs[name],M.state(s,name)
 f.done,f.at,f.count=nil,nil,f.count or 1
 f.base=job.stat=="tags" and Tags.base(s,w,name) or count(w,job)
 return job.yes
end
-- Whether they have had time to notice. Asked the first time when it is done.
local function ripe(s,f)
 local now=s.data.clock or 0
 f.at=f.at or now
 return now-f.at>=M.tell
end
-- What the player can say about something they asked for: that it is done, or that nothing will come of it.
-- face: standing in front of them. That is for good news only.
function M.rows(s,w,name,award,face)
 local job,f=M.jobs[name],M.state(s,name)
 local own=job and f and not f.done and f.base and f or nil
 local tag=s.data.tagJob and s.data.tagJob.who==name and s.data.tagJob or nil
 if s.phase~="idle" or not own and not tag then return {} end
 local n=own and count(w,job) or tag and count(w,{stat="tags"})
 if not n then return {} end
 local lv=math.max(1,math.min(3,s:level(name)-1))
 local done=n-(own or tag).base>=(own and job.need or Tags.need)
 if face and not done then return {} end
 local label=(done and M.say.done or M.say.off)[lv]
 local function write(who,id,text)
  s.data.seen[id]=(s.data.seen[id] or 0)+1
  table.insert(s.data.history,{who=who,id=id,text=text,contact=who=="Playa" and name or nil,channel=face and "in person" or nil,read=who~="Playa" or nil})
  return text
 end
 return {{label,function()
  if s.phase~="idle" or M.state(s,name)~=f or own and own.done or tag and s.data.tagJob~=tag then return "Expired choice" end
  if done then
   (own or tag).at=-M.tell
   local who,id,text=M.check(s,w,award,name)
   if not text then return "Another time" end
   write("Playa","favor.told",label)
   return write(who,id,text)
  end
  local text=require("inner_facts").pick(s,w,name,"favor.off."..name,M.words[name].off)
  if own then
   s.data.favors[name]=nil
   -- They ask again whenever the player comes back to it.
   s.data.memory=s.data.memory or {}
   s.data.memory[name..".favor"]=6
   s.data.topicLevels=s.data.topicLevels or s.data.linLevels or {}
   s.data.topicLevels[name..".favor"]=s:level(name)
  end
  if tag or job.stat=="tags" then Tags.cancel(s,name,own~=nil) end
  write("Playa","favor.off",label)
  return text and write(name,"favor."..name..".off",text) or "Called off"
 end}}
end
-- How far along it is: done, needed, and the line for the screen.
function M.progress(s,w,name)
 local f,job=M.state(s,name),M.jobs[name]
 local n=f and not f.done and f.base and count(w,job)
 if not n then return end
 n=math.max(0,math.min(job.need,n-f.base))
 return n,job.need,job.goal.."  "..n.."/"..job.need
end
-- What the panel shows: a favor just taken, or its counter just moved. {name,text} or nil.
-- What was already there when a save is loaded is not news.
M.shown=8
local T={}
T.__index=T
function M.tracker() return setmetatable({},T) end
function T:tick(s,w,dt)
 if self.id~=s then
  self.id,self.last,self.now=s,{},nil
  if next(s.data.favors or {})==nil then self.fresh=true else self.fresh=false end
  if not self.fresh then for name in pairs(M.jobs) do self.last[name]=M.progress(s,w,name) end;self.last.tags=Tags.progress(s,w) end
 end
 if self.now then
  self.now.left=self.now.left-dt
  if self.now.left<=0 then self.now=nil end
 end
 local T0=Tags.progress(s,w)
 if T0 and (self.last.tags==nil or T0>self.last.tags) then
  local _,_,text=Tags.progress(s,w)
  self.now={name=s.data.tagJob.who,text=text,left=M.shown}
 end
 self.last.tags=T0
 for name in pairs(M.jobs) do
  local n,_,text=M.progress(s,w,name)
  if n and (self.last[name]==nil or n>self.last[name]) then self.now={name=name,text=text,left=M.shown} end
  if n then self.last[name]=n end
 end
 return self.now
end
-- At most one thank-you per call. It waits while the contact cannot be reached. only: just this one.
function M.check(s,w,award,only)
 local P=require("inner_progress")
 if s.phase~="idle" or s.result or w.recovering then return end
 local job=s.data.tagJob
 if not only or job and job.who==only then
  local who,id,text=Tags.check(s,w,award,ripe)
  if who then return who,id,text end
 end
 for _,name in ipairs(P.names) do
  local f=M.state(s,name)
  if f and not f.done and (not only or only==name) then
   local job=M.jobs[name]
   local n=count(w,job)
   if n and n-f.base>=job.need and P.allowed(s,w,name) and ripe(s,f) then
    local pair=job.done[math.max(1,s:level(name)-1)]
    local text=require("inner_facts").pick(s,w,name,"favor."..name,pair)
    if not text then return end
    f.done,f.count=true,(f.count or 0)+1
    if job.stat=="tags" then Tags.rested(s,name) end
    award(s,name,"favor."..name,M.points)
    require("inner_gifts").thank(s,w,name,f.count>1)
    return name,"favor."..name..".done",text
   end
  end
 end
end
return M
