-- The story by text. Whoever has the next mission writes once that they want the player for it. When it is done,
-- one of the others has something to say about it, a while later. And the player can ask what is next.
-- w.open: what can be started now (inner_world.lua, facts), w.finished: what is behind the player.
-- s.data.brief: done (known to be finished), told (written about), open (since when), next (not before that).
local P=require("inner_progress")
local Words=require("inner_brief_words")
local B={wait=200,gap=420,after=90}   -- seconds: before the first word, between two of them, and before the others speak
local function clock(s) return s.data.clock or 0 end
local function Ride() return require("inner_rides") end
local function World() return require("inner_world") end
local function giver(id) return World().jobs[id] or "Julius" end
local order
local function ids()
 if not order then
  order={}
  for id in pairs(World().jobs) do order[#order+1]=id end
  table.sort(order)
  for _,id in ipairs(World().strongholds) do order[#order+1]=id end
 end
 return order
end
local function line(s,w,who,key,list) return Ride().line(s,w,who,key,list) end
local function state(s,w)
 local b=s.data.brief
 if not b then
  -- What was done before this was here is no news.
  b={done={},told={},open={},next=0}
  for id in pairs(w.finished) do b.done[id]=1 end
  s.data.brief=b
 end
 return b
end
-- Only the people who actually joined. Pair each location with the speaker,
-- or use their existing authored follow-up if the story already provides one.
local jobs={
 tss02="that mess at the docks",lc01="the Carnales supply run",lc02="that plant",lc03="that truck job",
 lc04="the delivery",lc05="the meeting at the docks",lc06="that business with Manuel",lc07="the trouble at the church",
 lc08="the sit-down",lc09="the trip to Angelo's",lc10="the airport",
 vk01="the run against the Kings",vk02="the record company",vk03a="Prawn Court",vk04a="that old police station",
 vk05="the limo",vk06a="the heat we took",vk06b="the payoff",vk07="the Kings turning on each other",vk08="the ride with King",vk09="the penthouse",
 wr01="the car carrier",wr02="those cars",wr03="that little scare",wr04="the meeting",wr05="the suburbs",
 -- None for wr06 to wr08: Lin dies there, and these lines joke. Gat has his own words for it (inner_late.lua).
 wr09="the last of the Rollerz",
 saintsrow_stronghold="the liquor store",barrio_stronghold="the power plant",docks_sh_peninsula="the shipment",
 docks_stronghold_ware="that warehouse",factory_sh_oil="the refinery",factory_sh_steel="that steel mill",
 downtown_sh_parking="the parking garage",projects_police="the basement",projects_sh_loft="the loft",
 redlight_sh_rooftop="that rooftop party",vksuburb_sh_grocery="the grocery store",wrsuburb_stronghold_price="the mansion",
 wrsuburb_stronghold_apart="the apartments",racetrack_stronghold_store="those race cars",truckyard_stronghold="the truck yard"}
local voices={
 Julius={"You know what I remember about %s? You called for help. Keep doin' that.","After %s, I want you to get some rest. We both earned it."},
 Gat={"Been thinkin' about %s. Fuck, that was fun.","Next time you call about %s, give me a minute to find my shotgun."},
 Dex={"I wrote down what we spent on %s. You don't wanna know.","I keep going over %s. We needed another way out."},
 Troy={"I had a whole excuse ready for %s. Nobody even asked.","I'm still picking glass out of my shoes after %s."},
 Lin={"I come out for %s and you don't even offer me gas money?","After %s, you owe me a drive. Just us. No work."},
 Aisha={"I missed two calls helping you with %s. You can buy me dinner.","After %s, I'm taking my shoes off and turning off my phone."}}
-- What is coming up, for somebody who only sends the player on.
local ahead={lc01="a Carnales supply run",lc02="one of the Carnales' plants",lc03="some Carnales trucks",lc04="a delivery",
 lc05="a meeting down at the docks",lc06="a man named Manuel",lc08="a sit-down",lc09="Angelo",lc10="the airport",
 vk02="that record company",vk03a="Prawn Court",vk04a="an old police station",vk05="a limo",vk06b="a payoff",
 wr01="a truck full of cars",wr02="some cars the Rollerz love",wr04="a meeting at Price's house",wr05="the suburbs",wr09="Price"}
function B.companions(s,w,id)
 local a=s.backupWitness
 if not a or a.id~=id then return false end
 s.backupWitness=nil
 local sent=false
 for _,name in ipairs(P.names) do
  if a.names[name] and P.allowed(s,w,name) and jobs[id] then
   local pool={}
   local own=(require("inner_backup_words")[id] or {})[name]
   if own then pool[1]=own else for _,fmt in ipairs(voices[name]) do pool[#pool+1]=fmt:format(jobs[id]) end end
   if id=="vk09" and name=="Aisha" then
    pool={"That view from the penthouse? I don't ever need to see it again.","After all that, I thought I'd feel better about Tanya. I just feel tired."}
   end
   local text=line(s,w,name,"backup."..id,pool)
   if text then Ride().mail(s,name,"after.backup."..id,text,B.after);sent=true end
  end
 end
 return sent
end
-- One of the others, whoever may talk now and has a line that fits.
local function comment(s,w,id)
 local rows={}
 for _,r in ipairs(Words.after[id] or {}) do if P.story(w,r[1]) then rows[#rows+1]=r end end
 while #rows>0 do
  local n=1+math.floor(math.min((s.api.random or math.random)(),.999)*#rows)
  local r=table.remove(rows,n)
  local text=line(s,w,r[1],"after."..id,{table.unpack(r,2)})
  if text then Ride().mail(s,r[1],"after."..id,text,B.after);return end
 end
end
function B.tick(s,w)
 if not w.finished or s.phase=="mission" or s.result then return end
 local b=state(s,w)
 for id in pairs(w.finished) do
  if not b.done[id] then b.done[id]=1;b.open[id]=nil;if not B.companions(s,w,id) then comment(s,w,id) end end
 end
 local now=clock(s)
 local ready
 for _,id in ipairs(ids()) do
  local f=(w.open or {})[id]
  if not f or not f.actionable or b.done[id] then b.open[id]=nil
  elseif not b.told[id] then
   b.open[id]=b.open[id] or now
   if not ready and now-b.open[id]>=B.wait and P.allowed(s,w,giver(id)) then ready=id end
  end
 end
 if not ready or now<b.next or s.data.mail or s.phase~="idle" or w.recovering then return end
 local who=giver(ready)
 local text=line(s,w,who,"brief."..ready,Words.brief[ready])
 b.told[ready]=1
 if not text then return end
 b.next=now+B.gap
 Ride().mail(s,who,"brief."..ready,text)
 require("inner_host").sent(s,who,ready,text)
end
-- Whose gang is behind the player.
local gang={Dex="lc",Gat="vk"}
local function through(w,name)
 for id,who in pairs(World().jobs) do
  if (name=="Julius" or id:sub(1,2)==gang[name]) and not w.finished[id] then return false end
 end
 if name=="Julius" then for _,id in ipairs(World().strongholds) do if not w.finished[id] then return false end end end
 return gang[name]~=nil or name=="Julius"
end
-- What somebody has to say to "What's next?": what they want done themselves, or who to see.
local function answer(s,w,name)
 local open=w.open or {}
 local short
 for _,id in ipairs(ids()) do
  if open[id] and giver(id)==name then
   if open[id].actionable then
    local b=state(s,w);b.told[id]=1
    s.briefAsk={name=name,id=id}
    return line(s,w,name,"brief."..id,Words.brief[id])
   end
   short=true
  end
 end
 if Words.point[name] then
  for _,who in ipairs({"Dex","Gat","Lin","Julius"}) do
   local list=Words.point[name][who]
   if list and P.allowed(s,w,who) then
    for _,id in ipairs(ids()) do
     if open[id] and open[id].actionable and giver(id)==who then
      local text=line(s,w,name,"point."..who,list)
      if text then return text end
     end
    end
   end
  end
 end
 if gang[name] and through(w,name) then
  for _,id in ipairs(ids()) do
   local who=giver(id)
   if who~=name and open[id] and open[id].actionable and P.allowed(s,w,who) then
    local job=({Dex="the Carnales",Lin="the Rollerz",Gat="the Vice Kings"})[who]
    local other=who=="Gat" and "Johnny" or who
    local what=job and ahead[id]
    if what then return line(s,w,name,"next."..id,{"Go see "..other..". It's about "..what..".",other.."'s got something going. "..what:sub(1,1):upper()..what:sub(2)..", last I heard."}) end
    return line(s,w,name,"next."..who,job and {"Go see "..other..". There's still trouble with "..job..".",other.." could use a hand with "..job.."."} or {"Check with Julius. He's got work.","Talk to Julius while you're here."})
   end
  end
 end
 if short then return line(s,w,name,"short",Words.short[name]) end
 if Words.through[name] and through(w,name) then return line(s,w,name,"through",Words.through[name]) end
 return Words.quiet[name] and line(s,w,name,"quiet",Words.quiet[name])
end
-- They told the player about a job: yes, what is it exactly, no. Nothing else is said until then.
-- How the mission starts decides what fits as a yes: at the church, on the way with them, somewhere else, or alone.
function B.kind(id,face)
 local k=Words.start[id] or World().jobs[id] and "church" or "solo"
 return k=="church" and face and "here" or k
end
local function yes(s,id,kind)
 local list=Words.yes[id] or Words.yes[kind]
 local n=0;for i=1,#id do n=n+id:byte(i) end
 list=list[s:level(World().jobs[id] or "Julius")]
 return list[1+n%#list]
end
function B.pending(s,w,name,face)
 local a=s.briefAsk
 local f=a and (w.open or {})[a.id]
 if not a or a.name~=name then return end
 if not f or not f.actionable then s.briefAsk=nil;return end
 local say=require("inner_playa").say
 local h=s.data.history
 local out={}
 local function add(key,id,fn,label)
  label=label or say(key,s:level(name),name)
  out[#out+1]={label,function()
   if s.briefAsk~=a or s.phase~="idle" then return "Expired choice" end
   local channel=face and "in person" or nil
   h[#h+1]={who="Playa",id="brief."..id,text=label,contact=name,channel=channel}
   local text=fn()
   if text then h[#h+1]={who=name,id="brief."..id..".answer",text=text,read=true,channel=channel} end
   return text
  end,work=true,only=true}
 end
 local kind=B.kind(a.id,face)
 add("work_yes","yes",function()
  s.briefAsk,s.wantRoute=nil,a.id
  require("inner_host").answered(s,a.id)
  local own=Words.go[a.id] and a.id
  return line(s,w,name,"brief.go."..(own or kind),own and Words.go[own] or Words.go[name][kind])
 end,yes(s,a.id,kind))
 if not a.more and Words.more[a.id] then add("job_more","what",function() a.more=true;return Words.more[a.id] end) end
 add("later","no",function()
  s.briefAsk=nil
  require("inner_host").answered(s,a.id)
  return line(s,w,name,"brief.no",require("inner_road_"..name:lower()).talk.later[s:level(name)>=3 and 2 or 1])
 end)
 return out
end
function B.rows(s,w,name)
 if s.phase~="idle" or s.result or not w.finished or not (Words.quiet[name] or Words.point[name]) then return {} end
 local waiting=B.pending(s,w,name)
 if waiting then return waiting end
 -- Troy only knows who to ask.
 if not Words.quiet[name] then
  local any
  for _,f in pairs(w.open or {}) do any=any or f.actionable end
  if not any then return {} end
 end
 local label=require("inner_playa").say("next_ask",s:level(name))
 return {{label,function()
  if s.phase~="idle" then return "Expired choice" end
  local text=answer(s,w,name)
  if not text then return "Another time" end
  local h=s.data.history
  s.data.seen["next.ask"]=(s.data.seen["next.ask"] or 0)+1
  h[#h+1]={who="Playa",id="next.ask",text=label,contact=name}
  h[#h+1]={who=name,id="next.answer",text=text,read=true}
  return text
 end,work=true}}
end
return B
