-- Memories travel with the solo record. Nothing here can start a mission or grant currency.
local P=require("inner_progress")
local Facts=require("inner_facts")
local S={}
local function pack(name) return require("inner_road_"..name:lower()) end
local function ok(s,w,name,other,r)
 if not r or not P.allowed(s,w,name) or not P.allowed(s,w,other) then return false end
 for _,id in ipairs(r.after or {}) do if not (w.past or {})[id] then return false end end
 for _,id in ipairs(r.before or {}) do if (w.past or {})[id] or w[id] and w[id]~="unstarted" then return false end end
 return true
end
function S.trip(s,name,outcome)
 if outcome=="success" or outcome=="failure" then
  s.data.lastTrip={rough=(s.hits or 0)>=3,name=name,at=s.data.clock or 0,kind=outcome=="success" and "good" or "bad",heard={}}
 end
end
local function pick(words,name,key,list)
 if type(list)=="table" then return words:turn("social."..key,name,list) end
end
function S.layingLow(s,w)
 local b=s.data.pressBreak
 if not b then return false end
 if not b.day and w.calendar then b.day=w.calendar+b.days end
 return not w.calendar or not b.day or w.calendar<b.day
end
function S.back(s,w)
 local b=s.data.pressBreak
 if not b or S.layingLow(s,w) then return end
 s.data.pressBreak=nil
 local lv=s:level("Aisha")
 local mood=b.days==1 and 1 or lv>=3 and 2 or 3
 local lines={
  {"They spelled my name wrong. First time I've been grateful.","Turns out the six o'clock news had bigger problems.","Nobody called Mama. That's what I was worried about.","I watched it. Could've been anybody in that hat.","My sister said that girl on TV looked familiar."},
  {"You told me we'd lose 'em.","I thought I could count on you to watch the door.","You knew what that picture could cost me.","I had to let my mother's phone ring. You know how that feels?","You could've told me they were that close."},
  {"You ever hear of a side street?","I spent two days watching my own damn funeral again.","Next time I'm taking the bus.","You see that van again, you turn around.","The man had time to change tapes."}}
 local ending=({" Leave it alone."," Give me a minute."," I'm glad you came by."," Come sit with me."})[lv]
 return lines[mood][1+require("inner_replay").roll(s,"press."..b.day)%5]..ending
end
function S.greet(words,name)
 local s,w=words.s,words.w
 local d=s.data
 local now=d.clock or 0
 if s.phase~="idle" or (d.socialNext or 0)>now then return end
 local function speak(t)
  if t then d.socialNext=now+180 end
  return t
 end
 local trip=d.lastTrip
 if trip and trip.name==name and trip.rough and not trip.recalled
  and now-trip.at>=90 and now-trip.at<3600 and P.allowed(s,w,name) then
  local level=s:level(name)
  local t=pick(words,name,name..".repair."..level,require("inner_team_words")[name].repair[level])
  if t then trip.recalled=true;return speak(t) end
 end
 if trip and trip.name~=name and now-trip.at>=60 and now-trip.at<3600 and not trip.heard[name] then
  local r=pack(name).about[trip.name]
  if ok(s,w,name,trip.name,r) then
   local k=s:level(trip.name)>=3 and trip.kind=="good" and "close" or trip.kind
   local t=pick(words,name,name.."."..trip.name.."."..k,r[k])
   if t then trip.heard[name]=true;return speak(t) end
  end
 end
 local book=d.confidences or {}
 for _,r in ipairs(pack(name).secrets) do
  local id=name.."."..r.key
  local entry=book[id]
  if ok(s,w,name,r.wants,r) and s:level(name)>=3 then
   if entry and entry.answer and not entry.closed and now-entry.at>120 then
    local k=entry.answer==1 and "caught" or "kept"
    local t=pick(words,name,id..k,r[k])
    if t then entry.closed=true;return speak(t) end
   elseif not entry and words.random()<.2 then
    local t=pick(words,name,id,r.tell)
    if t then book[id]={at=now};d.confidences=book;return speak(t) end
   end
  end
 end
 -- Infrequent church aside. Only mention an available contact in the right story window.
 if words.random()<.24 then
  local n=s:level(name)
  local topic=({"go","like","like","doubt"})[n]
  if n>=3 and words.random()<.35 then topic=n==3 and "go" or "like" end
  local start=math.floor(words.random()*#P.names)
  for j=0,#P.names-1 do
   local other=P.names[1+(start+j)%#P.names]
   local r=pack(name).about[other]
   if other~=name and ok(s,w,name,other,r) and d.lastAside~=other then
    local t=pick(words,name,name.."."..other.."."..topic,r[topic])
    if t then d.lastAside=other;return speak(t) end
   end
  end
 end
end
-- A question stays on the visitor page until answered. The visitor and both story windows
-- must still be current when an answer is committed.
local function picture(s,w)
 if (w.rooms or {}).Dex~="planning" or w.lc03~="complete" or not w.calendar or s.data.photoEnd then return end
 if s.data.photoDay then return w.calendar>=s.data.photoDay+3 and 2 or nil end
 return 1
end
function S.rows(s,w,name,words,add)
 local beat=name=="Dex" and picture(s,w)
 if beat then
  local lv=s:level(name)
  local index=1+require("inner_replay").roll(s,"photo.red")%4
  local q=beat==2 and "Still got that picture up?" or ({"Who's in red?","She Carnales too?","How's she fit into the plan?","I see a lot of Carnales. Who's the lady in red?"})[lv]
  add(q,function()
   if picture(s,w)~=beat then return "Expired choice" end
   if beat==2 then s.data.photoEnd=true;return lv<3 and "You still looking at it?" or "Moved it twice. You found it both times." end
   s.data.photoDay=w.calendar
   return ({
    "The other pictures are work. I'm allowed a lunch break.",
    w.female and "Don't give me that look. You'd have noticed if I took it down, too." or "Man, I knew you'd find her before you found the guy I circled.",
    "Julius said put up something worth fighting for.",
    lv<3 and "She's got nothing to do with this. Keep looking." or "See that corner? Covers a hole Johnny put in the wall."})[index]
  end)
 end
 if not s.data.confidences or s.phase~="idle" then return end
 for _,from in ipairs(P.names) do
  for _,r in ipairs(pack(from).secrets) do
   local id=from.."."..r.key
   local e=s.data.confidences[id]
   if e and not e.answer and r.wants==name and (s.data.clock or 0)-e.at>60 and ok(s,w,name,from,r) then
    local asks=Facts.only(w,name,r.probe)
    -- Stable on redraw, varies with the campaign.
    local ask=#asks>0 and asks[1+require("inner_replay").roll(s,"probe."..id)%#asks]
    if ask then
     local level=s:level(name)
     for i,k in ipairs({"thanks","dodged","refused"}) do
      local label=r.say[i][level]
      if Facts.fits(w,"Playa",label) then
       add(label,function()
        if not s.data.confidences or s.data.confidences[id]~=e or s:level(name)~=level or e.answer or s.phase~="idle" or not ok(s,w,name,from,r) then return "Another time" end
        words:now(s,w)
        local t=pick(words,name,id..k,r[k])
        if not t then return "Another time" end
        e.answer,e.at=i,s.data.clock or 0
        return t
       end,ask)
      end
     end
     return
    end
   end
  end
 end
end
return S
